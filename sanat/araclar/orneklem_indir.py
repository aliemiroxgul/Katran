"""VSCO 2 Community Edition (CC0, github.com/sgossner/VSCO-2-CE) örneklerinden beste_korku.py'nin
kullandığı alt kümeyi indirir (vsco_liste.json, ~430 MB WAV). Her WAV bellekte ffmpeg'e verilip mono OGG
olarak yazılır: diskte ~21 MB kalır. Hedef: KATRAN_SES_KUTUPHANE ya da D:\\Katran_ses_kutuphane\\vsco.

    python sanat/araclar/orneklem_indir.py
"""
import json, os, subprocess, sys, urllib.parse, urllib.request
from concurrent.futures import ThreadPoolExecutor
HEDEF = os.environ.get("KATRAN_SES_KUTUPHANE", r"D:\Katran_ses_kutuphane\vsco")
sec = json.load(open(sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(os.path.abspath(__file__)), "vsco_liste.json"), encoding="utf-8"))
def is_(p):
    hedef = os.path.join(HEDEF, os.path.splitext(p)[0] + ".ogg")
    if os.path.exists(hedef):
        return 0
    os.makedirs(os.path.dirname(hedef), exist_ok=True)
    veri = None
    for taban in ("https://raw.githubusercontent.com/sgossner/VSCO-2-CE/master/", "https://media.githubusercontent.com/media/sgossner/VSCO-2-CE/master/"):
        try:
            veri = urllib.request.urlopen(taban + urllib.parse.quote(p), timeout=120).read()
            break
        except Exception as e:
            hata = e
    if veri is None:
        print("ATLANDI", p, hata)
        return 0
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", "pipe:0", "-ac", "1", "-ar", "44100", "-c:a", "libvorbis", "-q:a", "6", hedef], input=veri, check=True)
    return len(veri)
with ThreadPoolExecutor(8) as ex:
    top = sum(ex.map(is_, sec))
print("indirildi", round(top / 1e6), "MB")
