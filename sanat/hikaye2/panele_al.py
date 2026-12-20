"""hikaye2/<ad>/<ad>.png -> hikaye/panel/<ad>.jpg (uzun kenar 1536, kalite 90). Eski jpg revize/panel_eski'ye yedeklenir.
Kullanım: python -I panele_al.py [ad ...]   (ad verilmezse bitmiş hepsi)"""
import pathlib, shutil, sys
from PIL import Image
H = pathlib.Path(__file__).resolve().parent
PANEL = H.parent / "hikaye" / "panel"
YEDEK = H.parent / "revize" / "panel_eski"
YEDEK.mkdir(parents=True, exist_ok=True)
adlar = sys.argv[1:] or [d.name for d in H.iterdir() if d.is_dir() and not d.name.startswith("sheet_")]
for ad in adlar:
    k = H / ad / f"{ad}.png"
    if not k.exists():
        continue
    h = PANEL / f"{ad}.jpg"
    if h.exists() and not (YEDEK / h.name).exists():
        shutil.copy2(h, YEDEK / h.name)
    im = Image.open(k).convert("RGB")
    k = 1536 / max(im.size)   # uzun kenar 1536 (yatay 1536x1024, dikey 1024x1536)
    if abs(k - 1) > 1e-3:
        im = im.resize((round(im.width * k), round(im.height * k)), Image.LANCZOS)
    im.save(h, quality=90)
    print("panel", ad, im.size)
