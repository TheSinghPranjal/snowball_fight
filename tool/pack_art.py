"""Converts generated PNGs to WebP assets and platform launcher icons."""
import pathlib, sys
from concurrent.futures import ThreadPoolExecutor
from PIL import Image

src = pathlib.Path(sys.argv[1])
dst = pathlib.Path("assets/images")

def convert(p):
    rel = p.relative_to(src)
    out = (dst / rel).with_suffix(".webp")
    out.parent.mkdir(parents=True, exist_ok=True)
    im = Image.open(p)
    if "_sky" in p.name: im = im.convert("RGB")
    im.save(out, quality=86, method=4)
    return out.stat().st_size

files = [p for p in src.rglob("*.png") if p.relative_to(src).parts[0] != "app"]
with ThreadPoolExecutor(6) as ex: total = sum(ex.map(convert, files))
print(f"{len(files)} images, {total/1e6:.1f} MB")

icon = Image.open(src / "app/icon.png").convert("RGB")
for f in pathlib.Path("ios/Runner/Assets.xcassets/AppIcon.appiconset").glob("*.png"):
    icon.resize(Image.open(f).size, Image.LANCZOS).save(f)
res = pathlib.Path("android/app/src/main/res")
for name, k in dict(mdpi=1, hdpi=1.5, xhdpi=2, xxhdpi=3, xxxhdpi=4).items():
    d = res / f"mipmap-{name}"; d.mkdir(exist_ok=True)
    icon.resize((int(48*k),)*2, Image.LANCZOS).save(d / "ic_launcher.png")
    for layer in ("background", "foreground"):
        im = Image.open(src / f"app/icon_{layer}.png")
        im.resize((int(108*k),)*2, Image.LANCZOS).save(d / f"ic_launcher_{layer}.png")
