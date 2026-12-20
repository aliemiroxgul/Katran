"""Biten panelleri oyuna alır: <ad>/<ad>.png -> panel/<ad>.jpg (1536 genişlik, kalite 90).
Çalışma klasörlerine .gdignore koyar (Godot ham PNG'leri içe aktarmasın)."""
import os, sys
from PIL import Image
H = os.path.dirname(os.path.abspath(__file__))
os.makedirs(os.path.join(H, 'panel'), exist_ok=True)
for ad in sorted(os.listdir(H)):
    d = os.path.join(H, ad)
    if not os.path.isdir(d) or ad == 'panel':
        continue
    open(os.path.join(d, '.gdignore'), 'w').close()
    for f in os.listdir(d):
        if f.endswith('.import'):
            os.remove(os.path.join(d, f))
    kaynak = os.path.join(d, ad + '.png')
    hedef = os.path.join(H, 'panel', ad + '.jpg')
    if not os.path.exists(kaynak) or ad.startswith('sheet_'):
        continue
    if os.path.exists(hedef) and os.path.getmtime(hedef) >= os.path.getmtime(kaynak):
        continue
    im = Image.open(kaynak).convert('RGB')
    if im.width > 1536:
        im = im.resize((1536, round(im.height * 1536 / im.width)), Image.LANCZOS)
    im.save(hedef, quality=90)
    print('panel', ad, im.size)
