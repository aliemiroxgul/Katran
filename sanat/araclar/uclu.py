"""İşaretli ara kareleri komşularıyla (önceki, ara, sonraki) yan yana gösterir.
python -I uclu.py cikti.png aile:k,k aile:k ..."""
import sys, pathlib
from PIL import Image, ImageDraw
K = pathlib.Path(__file__).resolve().parents[1] / "kare"
import re
satirlar = []
for arg in sys.argv[2:]:
    a, ks = arg.split(":")
    n = len([p for p in K.glob(f"{a}_*.png") if re.fullmatch(rf"{a}_\d+", p.stem)])
    for k in map(int, ks.split(",")):
        ims = [Image.open(K / f"{a}_{i % n}.png").convert("RGBA") for i in (k - 1, k, k + 1)]
        H = 220
        ims = [im.resize((int(im.width * H / im.height), H)) for im in ims]
        r = Image.new("RGB", (sum(i.width for i in ims) + 40 + 150, H + 10), (90, 140, 90))
        d = ImageDraw.Draw(r); d.text((4, 100), f"{a}_{k}", fill=(255, 255, 255))
        x = 150
        for j, im in enumerate(ims):
            bg = Image.new("RGB", im.size, (60, 100, 60) if j == 1 else (90, 140, 90)); bg.paste(im, (0, 0), im)
            r.paste(bg, (x, 5)); x += im.width + 20
        satirlar.append(r)
W = max(r.width for r in satirlar)
S = Image.new("RGB", (W, sum(r.height for r in satirlar)))
y = 0
for r in satirlar: S.paste(r, (0, y)); y += r.height
S.save(sys.argv[1])
