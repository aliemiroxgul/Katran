# Görselleri kart oranına kırpar, köşelerini yuvarlar (şeffaf PNG). python kart_yap.py manifest.json
import json, sys, os
from PIL import Image, ImageDraw
DPI = 200
for k in json.load(open(sys.argv[1], encoding="utf-8")):
    im = Image.open(k["src"]).convert("RGB")
    pw, ph = int(k["w"] * DPI), int(k["h"] * DPI)
    s = max(pw / im.width, ph / im.height)
    im = im.resize((max(pw, round(im.width * s)), max(ph, round(im.height * s))), Image.LANCZOS)
    fx, fy = k.get("odak", [0.5, 0.5])
    x = int((im.width - pw) * fx); y = int((im.height - ph) * fy)
    im = im.crop((x, y, x + pw, y + ph)).convert("RGBA")
    r = int(k["r"] * DPI)
    if r > 0:
        big = Image.new("L", (pw * 4, ph * 4), 0)
        ImageDraw.Draw(big).rounded_rectangle((0, 0, pw * 4 - 1, ph * 4 - 1), r * 4, fill=255)
        im.putalpha(big.resize((pw, ph), Image.LANCZOS))
    os.makedirs(os.path.dirname(k["out"]), exist_ok=True)
    im.save(k["out"])
print("kart", len(json.load(open(sys.argv[1], encoding="utf-8"))))
