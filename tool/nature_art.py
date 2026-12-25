"""Adds natural detail to the generated scenery PNGs, before pack_art.py.

Fractal trees and palms, displacement-mapped rocks, alpha-masked foliage,
procedural texture, soft shadows, ambient occlusion and the water flow map.
Usage: python3 tool/nature_art.py <art folder>
"""
import math, pathlib, random, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

OUT = pathlib.Path(sys.argv[1]); ENV = OUT / "environments"
INK = np.array([53, 75, 102], float)
LIGHT = np.array([.52, -.62, .59])  # the sun sits upper right in every sky

def noise(h, w, cells, seed, octaves=4, tile=False):
    r = np.random.default_rng(seed); out = np.zeros((h, w)); amp, tot = 1., 0.
    for o in range(octaves):
        ny, nx = max(2, int(cells * h / max(h, w)) << o), max(2, int(cells * w / max(h, w)) << o)
        g = r.random((ny, nx)).astype(np.float32)
        if tile:
            g = np.tile(g, (3, 3)); im = Image.fromarray(g).resize((w * 3, h * 3), Image.BICUBIC)
            a = np.asarray(im)[h:2 * h, w:2 * w]
        else:
            a = np.asarray(Image.fromarray(g).resize((w, h), Image.BICUBIC))
        out += a * amp; tot += amp; amp *= .5
    return out / tot

def blur(a, r):
    """Gaussian blur for float images, which Pillow cannot do itself."""
    n = max(1, int(r * 2.5)); k = np.exp(-.5 * (np.arange(-n, n + 1) / r) ** 2); k /= k.sum()
    out = a.astype(np.float32)
    for axis in (0, 1):
        pad = [(0, 0), (0, 0)]; pad[axis] = (n, n); p = np.pad(out, pad, mode="edge"); acc = np.zeros_like(out)
        for i, w in enumerate(k): acc += w * (p[i:i + out.shape[0]] if axis == 0 else p[:, i:i + out.shape[1]])
        out = acc
    return out
def sample(a, y, x):
    h, w = a.shape[:2]
    return a[np.clip(y, 0, h - 1).astype(int), np.clip(x, 0, w - 1).astype(int)]
def smooth(a, b, x): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)

def relief(mask, height, albedo, bump=1., ao=1., line=3.2):
    """Lights a height field, darkens its hollows and inks its silhouette."""
    gy, gx = np.gradient(height * 14 * bump)
    n = np.dstack([-gx, -gy, np.ones_like(gx)]); n /= np.linalg.norm(n, axis=2, keepdims=True)
    lit = np.clip((n * LIGHT).sum(2), 0, 1)
    hollow = np.clip((blur(height, 9) - height) * 3.2, 0, .5) * ao
    tone = .66 + .52 * lit - hollow
    rgb = albedo * tone[..., None]
    rgb = np.where(tone[..., None] > 1, 255 - (255 - albedo) * (2 - tone[..., None]), rgb)
    grown = np.asarray(Image.fromarray((mask * 255).astype(np.uint8)).filter(ImageFilter.MaxFilter(int(line) * 2 + 1)).filter(ImageFilter.GaussianBlur(1))) / 255
    a = np.maximum(grown, mask)
    rgb = rgb * mask[..., None] + INK * (1 - mask[..., None])
    return np.dstack([np.clip(rgb, 0, 255), a * 255]), n

def image(a): return Image.fromarray(np.clip(a, 0, 255).astype(np.uint8))

def shrink(im, w, h):
    a = np.asarray(im).astype(np.float32); a[..., :3] *= a[..., 3:] / 255
    s = np.dstack([np.asarray(Image.fromarray(a[..., i]).resize((w, h), Image.LANCZOS)) for i in range(4)])
    s[..., :3] /= np.maximum(s[..., 3:], 1) / 255
    return image(s)

def rock(w, h, seed, base, cap):
    W, H = w * 2, h * 2; y, x = np.mgrid[0:H, 0:W].astype(float)
    wx, wy = noise(H, W, 5, seed) - .5, noise(H, W, 5, seed + 1) - .5   # displacement
    u = (x + wx * W * .16 - W / 2) / (W * .45); v = (y + wy * H * .18 - H * .98) / (H * .88)
    ang = np.arctan2(v, u); lump = 1 + .1 * np.sin(ang * 3 + seed) + .05 * np.sin(ang * 7 + seed * 2)
    r = np.sqrt(np.abs(u) ** 2.4 + np.abs(v) ** 2.4) / lump
    mask = smooth(1.015, .985, r) * (y < H * .965)
    f = noise(H, W, 5, seed + 2, 3); rr = np.random.default_rng(seed)
    best = np.full((H, W), 1e9); facet = np.zeros((H, W))   # flat broken faces
    for _ in range(11):
        cx, cy = rr.random() * W, rr.random() * H; dx, dy = x - cx + wx * 60, y - cy + wy * 60; dd = dx * dx + dy * dy
        near = dd < best; best = np.where(near, dd, best)
        facet = np.where(near, (dx * rr.uniform(-1, 1) + dy * rr.uniform(-1, 1)) / W * 5 + rr.uniform(0, .5), facet)
    height = blur(np.sqrt(np.clip(1 - r, 0, 1)) * 3.4 + facet + f * .8, 2.5)
    alb = np.array(base, float) * (.86 + .28 * noise(H, W, 26, seed + 3, 3))[..., None]
    _, n = relief(mask, height, alb)
    top = smooth(.30, .55, -blur(n[..., 1], 5) + (f - .5) * .5) * smooth(H * .8, H * .45, y)
    alb = alb * (1 - top[..., None]) + np.array(cap, float) * top[..., None]
    out, _ = relief(mask, height + top * .8, alb)
    return shrink(image(out), w, h)

def limbs(segments, W, H, seed, wobble=5):
    """Bark: round limbs whose outline and surface are pushed about by noise."""
    height = np.zeros((H, W), np.float32)
    for k in range(7):
        im = Image.new("L", (W, H)); d = ImageDraw.Draw(im); f = 1 - k / 7
        for x0, y0, x1, y1, w0, w1 in segments:
            a = math.atan2(y1 - y0, x1 - x0) + math.pi / 2; c, s = math.cos(a), math.sin(a)
            q, p = w0 * f / 2, w1 * f / 2
            d.polygon([(x0 + c * q, y0 + s * q), (x1 + c * p, y1 + s * p), (x1 - c * p, y1 - s * p), (x0 - c * q, y0 - s * q)], fill=255)
            d.ellipse([x1 - p, y1 - p, x1 + p, y1 + p], fill=255)
        height += np.asarray(im) / 255 * (1 - k / 7)
    y, x = np.mgrid[0:H, 0:W]; a, b = noise(H, W, 40, seed) - .5, noise(H, W, 40, seed + 1) - .5
    height = sample(height, y + a * wobble * 2, x + b * wobble * 2)
    mask = blur((height > .1).astype(float), .8)
    bark = noise(H, W, 90, seed + 2, 2); bark = sample(bark, y * .25, x)  # stretched along the trunk
    return mask, height * 1.3 + bark * .9

def branch(rnd, x, y, ang, length, width, depth, segs, tips, spread, lift=0.):
    """One recursive rule draws the whole tree."""
    x1, y1 = x + math.cos(ang) * length, y + math.sin(ang) * length
    segs.append((x, y, x1, y1, width, width * .7)); 
    if depth == 0: tips.append((x1, y1, length)); return
    if depth <= 2: tips.append((x1, y1, length))
    for k in ([-1, 1] if depth % 2 else [-1, .12, 1]):
        a = ang + k * spread * rnd.uniform(.75, 1.2); a += (-math.pi / 2 - a) * lift
        branch(rnd, x1, y1, a, length * rnd.uniform(.68, .82), width * (.68 if k else .6), depth - 1, segs, tips, spread, lift)

def snow_top(mask, amount, seed, H, W):
    """Snow lies wherever a surface has open sky just above it."""
    up = np.vstack([np.zeros((amount, W)), mask[:-amount]])
    return blur(np.clip(mask - up, 0, 1) * (noise(H, W, 30, seed) > .4), 1.5)

def fractal_tree(seed, bark, leaf, depth=5, leafy=True, w=380, h=540):
    W, H = w * 2, h * 2; rnd = random.Random(seed); segs, tips = [], []
    branch(rnd, W / 2, H * .965, -math.pi / 2 + .03, H * .26, W * .1, depth, segs, tips, .4, .1)
    xs = [t[0] for t in tips]; ys = [t[1] for t in tips]
    k = min(1, W * .39 / max(W / 2 - min(xs), max(xs) - W / 2), H * .85 / (H * .965 - min(ys)))
    fx, fy = lambda v: W / 2 + (v - W / 2) * k, lambda v: H * .965 + (v - H * .965) * k
    segs = [(fx(a), fy(b), fx(c), fy(d), e * k, f * k) for a, b, c, d, e, f in segs]; tips = [(fx(a), fy(b), l * k) for a, b, l in tips]
    mask, height = limbs(segs, W, H, seed)
    alb = np.ones((H, W, 3)) * bark
    s = snow_top(mask, 9, seed, H, W)[..., None]; alb = alb * (1 - s) + 252 * s
    out, _ = relief(mask, height, alb, line=3); tree = image(out)
    if leafy:
        y, x = np.mgrid[0:H, 0:W].astype(np.float32)
        rag = noise(H, W, 70, seed + 7, 3) - .5
        for layer in (0, 1):
            hh = np.zeros((H, W), np.float32)
            for i, (tx, ty, l) in enumerate(tips):
                if i % 2 != layer: continue
                R = W * rnd.uniform(.062, .088)
                y0, y1, x0, x1 = [int(v) for v in (max(0, ty - R * 1.2), min(H, ty + R * 1.2), max(0, tx - R * 1.3), min(W, tx + R * 1.3))]
                dd = 1 - ((x[y0:y1, x0:x1] - tx) / (R * 1.15)) ** 2 - ((y[y0:y1, x0:x1] - ty) / R) ** 2
                hh[y0:y1, x0:x1] = np.maximum(hh[y0:y1, x0:x1], np.sqrt(np.clip(dd, 0, 1)) * (1 + i % 5 * .06))
            m = blur((hh + rag * .75 * (hh > .02) > .34).astype(float), 1)      # leafy alpha mask
            tone = np.array(leaf, float) * ((.84, 1.04)[layer] + .22 * rag[..., None])
            cap = (snow_top(m, 24, seed + 9 + layer, H, W) * smooth(.25, .6, hh))[..., None]
            tone = tone * (1 - cap) + 252 * cap
            out, _ = relief(m, blur(hh * 2.6 + rag * 1.4, 1.2), tone, line=3)
            tree.alpha_composite(image(out))
    return shrink(tree, w, h)

def palm(seed, w=380, h=540, lean=.16):
    W, H = w * 2, h * 2; rnd = random.Random(seed); segs = []; n = 16
    x0, y0, x1, y1 = W * (.5 - lean * .6), H * .965, W * (.5 + lean * .35), H * .36
    def at(t): return x0 + (x1 - x0) * t ** 1.7, y0 + (y1 - y0) * t
    for i in range(n):
        a, b = at(i / n), at((i + 1) / n); r = W * (.085 - .042 * i / n) * (1.12 if i % 2 else .96); segs.append((*a, *b, r, r * .88))
    mask, height = limbs(segs, W, H, seed, 4); y = np.mgrid[0:H, 0:W][0]
    alb = np.ones((H, W, 3)) * (196, 150, 108) * (.9 + .16 * (np.sin(y / 11) > 0))[..., None]
    out, _ = relief(mask, height, alb, line=3); tree = image(out)
    def frond(ang, length, tone):
        """A frond is a stem of leaflets, and each leaflet repeats the frond."""
        im = Image.new("L", (W, H)); d = ImageDraw.Draw(im); im2 = Image.new("L", (W, H)); ribs = ImageDraw.Draw(im2)
        px, py, a = x1, y1, ang; m = 26; side0 = math.cos(ang) > 0; pts = [(px, py)]
        for i in range(m):
            t = i / m; a += ((math.pi / 2 if side0 else -math.pi * 1.5) - a) * .05 * (.4 + t)
            px += math.cos(a) * length / m; py += math.sin(a) * length / m; pts.append((px, py))
            size = length * .34 * math.sin(math.pi * min(1, t * .88 + .14)) ** .7
            for side in (-1, 1):
                la = a + side * (1.05 - t * .5); ex, ey = px + math.cos(la) * size, py + math.sin(la) * size + size * .22
                d.polygon([(px - math.cos(a) * 9, py - math.sin(a) * 9), (px + math.cos(a) * 9, py + math.sin(a) * 9), (ex, ey)], fill=255)
                ribs.line([(px, py), (ex, ey)], fill=150, width=2)
                for q in (.4, .65):
                    qx, qy = px + (ex - px) * q, py + (ey - py) * q; sz = size * .24
                    d.polygon([(qx - 4, qy), (qx + 4, qy), (qx + math.cos(la - side * .7) * sz, qy + math.sin(la - side * .7) * sz)], fill=255)
        ribs.line(pts, fill=255, width=7)
        mk = blur(np.asarray(im) / 255, .8); rb = blur(np.asarray(im2) / 255, 1.2)
        out, _ = relief(mk, blur(mk, 3) * 1.4 + rb * .8, np.ones((H, W, 3)) * tone + rb[..., None] * 34, line=2)
        tree.alpha_composite(image(out))
    order = [(-2.95, .9), (-.2, .9), (-2.55, 1), (-.6, 1), (-2.1, .95), (-1.05, .95), (-1.6, .8), (-3.3, .75), (.16, .75)]
    for i, (a, l) in enumerate(order):
        frond(a + rnd.uniform(-.1, .1), W * .42 * l, np.array([(88, 176, 128), (116, 200, 140), (70, 158, 122)][i % 3], float))
    d = ImageDraw.Draw(tree)
    for dx, dy in ((-20, 12), (16, 16), (-2, 26)):
        d.ellipse([x1 + dx - 19, y1 + dy - 19, x1 + dx + 19, y1 + dy + 19], fill=(150, 104, 76, 255), outline=(53, 75, 102, 255), width=5)
        d.ellipse([x1 + dx + 1, y1 + dy - 12, x1 + dx + 9, y1 + dy - 4], fill=(214, 172, 136, 255))
    return shrink(tree, w, h)

def surface(name, strength=.5):
    """Relief, hollows and a grounded base for an already painted prop."""
    im = Image.open(ENV / name).convert("RGBA"); a = np.asarray(im).astype(float); H, W = a.shape[:2]; m = a[..., 3] / 255
    lum = a[..., :3].mean(2) / 255
    height = blur(m, 7) * 2.2 + blur(lum, 1.5) * 1.2 + noise(H, W, 18, len(name)) * .55
    gy, gx = np.gradient(height * 9); n = np.dstack([-gx, -gy, np.ones_like(gx)]); n /= np.linalg.norm(n, axis=2, keepdims=True)
    tone = 1 + ((n * LIGHT).sum(2) - .59) * strength - np.clip(blur(height, 8) - height, 0, .5) * .35
    y = np.mgrid[0:H, 0:W][0] / H; tone -= smooth(.72, 1, y) * .16
    a[..., :3] *= np.clip(tone, .6, 1.25)[..., None]
    image(a).save(ENV / name)

def soft_shadow(size, box, alpha=70, r=10):
    im = Image.new("RGBA", size, (40, 66, 104, 0)); m = Image.new("L", size); ImageDraw.Draw(m).ellipse(box, fill=alpha)
    im.putalpha(m.filter(ImageFilter.GaussianBlur(r))); return im

def lagoon_far():
    W, H, sea = 2400, 360, 334; r = np.random.default_rng(8); x = np.arange(W); out = Image.new("RGBA", (W, H))
    y = np.mgrid[0:H, 0:W][0]
    for k, (col, lo, hi, num) in enumerate([((176, 208, 226), 120, 210, 7), ((142, 198, 190), 70, 150, 9)]):
        top = np.zeros(W)
        for i in range(num):
            c, half, p = (i + .5 + r.uniform(-.3, .3)) * W / num, r.uniform(120, 230), r.uniform(lo, hi)
            top = np.maximum(top, p * np.clip(1 - np.abs((x - c) / half), 0, 1) ** (.62 if i % 3 else 1.05))
        top += (noise(8, W, 60, 30 + k)[4] - .5) * 16 * (top > 4)
        mask = smooth(-1, 1, y - (sea - top)[None, :]) * (y < sea)
        f = noise(H, W, 60, 40 + k, 5)
        haze = smooth(sea - 130, sea, y)[..., None] * .6
        alb = (np.array(col, float) * (.9 + .2 * f)[..., None]) * (1 - haze) + np.array([240, 246, 240.]) * haze
        a, _ = relief(mask, blur(f, 3) * 1.5 + blur(mask, 6), alb, bump=.5, ao=.25, line=1.2); out.alpha_composite(image(a))
    out.save(ENV / "bay_far.png")

def lagoon_mid():
    mid = Image.open(ENV / "bay_mid.png").convert("RGBA"); W, H = mid.size; k = 1.5; out = Image.new("RGBA", (W, H))
    rnd = random.Random(4)
    islets = [(370, 210), (640, 120), (890, 170), (1160, 120), (1450, 210), (1720, 110), (1980, 180), (2250, 130), (60, 110)]
    for i, (cx, half) in enumerate(islets):   # snowy sand islands
        w, h = int(half * 2 * k), 130; top = 345 * k - 22
        r = rock(w, h, 60 + i, (238, 214, 172), (253, 252, 246)); at = (int(cx * k - w / 2), int(top))
        s = soft_shadow((w + 80, 90), (30, 30, w + 50, 66), 90); pos = (at[0] - 40, at[1] + 60)
        out.alpha_composite(s, (max(0, pos[0]), pos[1]), (max(0, -pos[0]), 0)); out.alpha_composite(r, (max(0, at[0]), at[1]), (max(0, -at[0]), 0))
    palms = [palm(11, lean=.2), palm(12, lean=-.2), palm(13, lean=.08)]
    def place(im, cx, base, sc):
        im = shrink(im, int(im.width * sc), int(im.height * sc)); x, y = int(cx * k - im.width / 2), int(base * k - im.height * .965)
        out.alpha_composite(im, (max(0, x), max(0, y)), (max(0, -x), max(0, -y)))
    for i, (cx, sc) in enumerate([(210, .86), (1130, .9), (1700, .84), (2245, .92), (45, .8), (705, .62)]): place(palms[i % 3], cx, 366, sc)
    out.alpha_composite(mid)
    for i, (cx, sc) in enumerate([(520, .7), (1010, .62), (1610, .74), (1195, .6)]): place(palms[(i + 1) % 3], cx, 374, sc)
    for i, cx in enumerate([470, 745, 1070, 1245, 1575, 1775, 2130, 2330, 130]):
        w = rnd.randint(70, 130); r = rock(w, int(w * .62), 90 + i, (150, 164, 178), (142, 196, 140) if i % 2 else (252, 252, 248))
        s = soft_shadow((w + 60, 50), (16, 18, w + 40, 36), 90, 7); x = int(cx * k)
        out.alpha_composite(s, (x - 34, int(372 * k) - 28)); out.alpha_composite(r, (x, int(372 * k) - r.height))
    out.save(ENV / "bay_mid.png")

def lantern(w=128, h=320):
    W, H = w * 2, h * 2; im = Image.new("L", (W, H)); d = ImageDraw.Draw(im); c = W // 2
    d.rounded_rectangle([c - 13, 150, c + 13, H - 14], 9, fill=255); d.rounded_rectangle([c - 34, H - 46, c + 34, H - 12], 10, fill=255)
    d.polygon([(c - 62, 62), (c, 14), (c + 62, 62)], fill=255); d.rounded_rectangle([c - 48, 146, c + 48, 166], 8, fill=255)
    m = np.asarray(im) / 255.; out, _ = relief(m, blur(m, 6) * 2 + noise(H, W, 40, 77) * .5, np.ones((H, W, 3)) * (122, 98, 104), line=4)
    lamp = Image.new("RGBA", (W, H)); d = ImageDraw.Draw(lamp)
    d.rounded_rectangle([c - 42, 60, c + 42, 150], 14, fill=(255, 226, 138, 255), outline=(53, 75, 102, 255), width=8)
    d.ellipse([c - 15, 84, c + 15, 138], fill=(255, 250, 224, 255))
    lamp.alpha_composite(image(out)); d = ImageDraw.Draw(lamp)
    d.polygon([(c - 58, 58), (c, 12), (c + 58, 58), (c + 30, 50), (c + 8, 58), (c - 18, 50)], fill=(253, 253, 249, 255))
    shrink(lamp, w, h).save(ENV / "lantern.png")

def flow_map():
    n = 256; psi = noise(n, n, 4, 21, 3, tile=True); gy = np.roll(psi, -1, 0) - np.roll(psi, 1, 0); gx = np.roll(psi, -1, 1) - np.roll(psi, 1, 1)
    s = max(abs(gx).max(), abs(gy).max()); h = noise(n, n, 10, 22, 4, tile=True); h = (h - h.min()) / (h.max() - h.min())
    a = np.dstack([gy / s * .5 + .5, -gx / s * .5 + .5, h, np.ones((n, n))]) * 255
    image(a).save(OUT / "effects/flow.png")

def soft_dot():
    y, x = np.mgrid[0:128, 0:128]; r = np.hypot(x - 63.5, y - 63.5) / 63.5; a = np.clip(1 - r, 0, 1); a = a * a * (3 - 2 * a)
    image(np.dstack([np.full((128, 128, 3), 255.), a * 255])).save(OUT / "effects/soft.png")

if __name__ == "__main__":
    flow_map(); soft_dot(); lantern(); lagoon_far(); lagoon_mid()
    palm(31).save(ENV / "bay_tree.png")
    fractal_tree(3, (150, 112, 92), (112, 184, 150)).save(ENV / "village_tree.png")
    fractal_tree(8, (134, 100, 84), (84, 164, 132)).save(ENV / "forest_tree.png")
    fractal_tree(5, (172, 198, 236), None, depth=6, leafy=False).save(ENV / "castle_tree.png")
    for f in ENV.glob("prop_*.png"): surface(f.name)
    rock(300, 190, 5, (150, 162, 184), (253, 253, 249)).save(ENV / "rock_snow.png")
    rock(300, 190, 9, (150, 160, 170), (134, 190, 134)).save(ENV / "rock_moss.png")
