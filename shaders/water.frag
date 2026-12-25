#version 460 core
#include <flutter/runtime_effect.glsl>
precision highp float;

// Storybook water: a planar reflection of the painted hills, bent by a flow
// map. Coordinates are world units.
uniform float uTime;
uniform float uTop;      // Waterline.
uniform float uBottom;
uniform float uMirror;   // World height reflected right at the waterline.
uniform float uFarX;
uniform float uMidX;
uniform float uMidAmount;
uniform float uShore;    // Height of the uneven bank, 0 for a straight horizon.
uniform vec3 uShallow;
uniform vec3 uDeep;
uniform sampler2D uFar;
uniform sampler2D uMid;
uniform sampler2D uFlow; // rg: direction, b: ripple height.

out vec4 fragColor;

// 1 inside the picture, 0 outside.
float inside(vec2 uv) {
  vec2 k = step(vec2(0.0), uv) * step(uv, vec2(1.0));
  return k.x * k.y;
}

void main() {
  vec2 p = FlutterFragCoord().xy;
  float bank = uShore * (0.5 + 0.3 * sin(p.x * 0.013) + 0.2 * sin(p.x * 0.037 + 1.0));
  float depth = p.y - uTop - bank;
  float t = clamp(depth / max(uBottom - uTop, 1.0), 0.0, 1.0);

  // Two half-cycles are blended, so the flow never visibly restarts.
  vec2 q = vec2(p.x, p.y * 2.6);
  vec2 flow = texture(uFlow, fract(q / 900.0)).rg * 2.0 - 1.0 + vec2(0.35, 0.0);
  float a = fract(uTime * 0.16), b = fract(uTime * 0.16 + 0.5);
  float ha = texture(uFlow, fract(q / 300.0 - flow * a * 0.35)).b;
  float hb = texture(uFlow, fract(q / 300.0 + 0.37 - flow * b * 0.35)).b;
  float h = mix(ha, hb, abs(a - 0.5) * 2.0);

  vec2 bend = vec2((h - 0.5) * 46.0, (h - 0.5) * 26.0) * (0.35 + t);
  vec2 r = vec2(p.x + bend.x, uMirror - depth * 1.25 + bend.y);
  vec2 farAt = vec2((r.x - uFarX) / 2400.0, (r.y - 110.0) / 360.0);
  vec2 midAt = vec2((r.x - uMidX) / 2400.0, (r.y - 170.0) / 380.0);
  vec4 hills = texture(uFar, clamp(farAt, 0.0, 1.0)) * inside(farAt);
  vec4 houses = texture(uMid, clamp(midAt, 0.0, 1.0)) * inside(midAt) * uMidAmount;
  vec4 mirrored = hills * (1.0 - houses.a) + houses;

  vec3 color = mix(uShallow, uDeep, t);
  color = mix(color, mirrored.rgb + color * (1.0 - mirrored.a), 0.5 * (1.0 - t * 0.6));

  // Hand-drawn glints along the ripple crests, and foam at the bank.
  float line = smoothstep(0.035, 0.0, abs(fract(h * 3.0) - 0.5)) * smoothstep(0.5, 0.62, h);
  color = mix(color, vec3(0.97, 0.99, 1.0), line * 0.6);
  float foam = smoothstep(11.0, 5.0, depth + (h - 0.5) * 16.0) * step(0.5, uShore);
  color = mix(color, vec3(1.0, 1.0, 0.98), foam * 0.85);

  float alpha = uShore > 0.5 ? smoothstep(0.0, 2.5, depth) : 1.0;
  fragColor = vec4(color * alpha, alpha);
}
