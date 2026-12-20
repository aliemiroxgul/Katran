"""Model dışı kalmış asıl kareleri başka bir ailenin tasarımıyla yeniden çizdirir.
Örnek: fenerf (eski, kel çizim) karelerini fenerci tasarımına uydurmak.

  python -I model_uyar.py hazirla fenerf fenerci_0,fenerci_4
  (kuyruk2.sh ile codex_ara/uyar_fenerf_<k>/ işleri çalıştırılır)
  python -I model_uyar.py kes fenerf

Her asıl kare için bir iş: model.png (tasarım referansı) + poz.png (korunacak poz).
Kesimde yeni çizim asıl karenin sınır kutusuna oturtulur (alt orta hizası), böylece
fenerin yeri ve kare başına nokta tabloları (FENER_PX) geçerli kalır.
"""
import sys, json, pathlib
import numpy as np
import cv2
from PIL import Image
sys.path.insert(0, str(pathlib.Path(__file__).parent))
import ara_kare as ak

TARIF = {
    "ampuld": ("model.png shows the correct design of a 2D game enemy: a grey patterned moth whose abdomen ends in a glass light bulb "
               "screwed onto the REAR END of its body (the bulb continues the body line behind the moth, it does not hang). "
               "poz.png shows an older drawing of the same moth in a specific pose where the bulb wrongly hangs straight down "
               "under the chest. Redraw the pose of poz.png EXACTLY (same wing positions and angles, same body angle, same facing "
               "direction, same size) but with the bulb attached at the rear end of the body like in model.png, and the "
               "design, texture and brush style of model.png. "),
}

def hazirla(aile, modeller, secili=None):
    n = len([p for p in ak.YEDEK.glob(f"{aile}_*.png") if p.stem.rsplit("_", 1)[1].isdigit()])
    for k in range(n):
        if secili is not None and k not in secili:
            continue
        d = ak.ISLER / f"uyar_{aile}_{k}"; d.mkdir(exist_ok=True)
        eski = ak.YEDEK / f"{aile}_{k}_eskimodel.png"
        poz = Image.open(eski if eski.exists() else ak.YEDEK / f"{aile}_{k}.png").convert("RGBA")
        bg = Image.new("RGB", poz.size, (0, 255, 0)); bg.paste(poz, (0, 0), poz); bg.save(d / "poz.png")
        ms = [Image.open(ak.KARE / f"{m}.png").convert("RGBA") for m in modeller]
        W = sum(m.width for m in ms) + 40 * (len(ms) + 1); H = max(m.height for m in ms) + 80
        mp = Image.new("RGB", (W, H), (0, 255, 0)); x = 40
        for m in ms: mp.paste(m, (x, 40), m); x += m.width + 40
        mp.save(d / "model.png")
        (d / "refs.txt").write_text("model.png\nposz.png\n".replace("posz", "poz"), encoding="utf-8")
        if aile in TARIF:
            (d / "istem.txt").write_text(
                "Using your image generation tool, create one image and save it as ara.png in the current directory. "
                + TARIF[aile] + "One single complete figure centered with wide empty green space around it, nothing cut off. "
                "STRICTLY MONOCHROME grayscale hand-painted 2D game art like model.png; no text, no numbers. Background: one flat "
                "uniform pure chroma green (#00FF00), no shadow; the sprite contains no green.", encoding="utf-8")
            print("is", d.name); continue
        (d / "istem.txt").write_text(
            "Using your image generation tool, create one image and save it as ara.png in the current directory. "
            "model.png shows the correct character design of a 2D game enemy: a hunched pale wax-like lantern keeper with a BIG "
            "smooth glossy bald dome-shaped head (completely smooth on top and around the face, no hair, no mane), two small dark "
            "eyes, wax dripping from the chin, and long melted wax strands flowing from the BACK of the head down over the back "
            "like a cloak; thin limbs, holding a lantern on a stick. poz.png shows an older drawing of the same enemy in a "
            "specific pose that is missing the wax cloak on the back. "
            "Redraw the pose of poz.png EXACTLY (same body posture, same arm positions, same lantern position and stick angle, "
            "same facing direction, same head size and overall proportions of the silhouette) but with the design, surface "
            "texture, back wax strands and brush style of model.png. The head stays big, bald and smooth like in model.png, seen in side profile; NO wax strands around the face, forehead or cheeks: the strands start only at the back of the skull. "
            "One single complete figure centered with wide empty green space around it, nothing "
            "cut off. STRICTLY MONOCHROME grayscale hand-painted 2D game art like model.png; no text, no numbers. Background: one "
            "flat uniform pure chroma green (#00FF00), no shadow, no floor line; the sprite contains no green.", encoding="utf-8")
        print("is", d.name)

def bbox(a):
    ys, xs = np.where(a[..., 3] > 8)
    return xs.min(), ys.min(), xs.max() + 1, ys.max() + 1

def kes(aile):
    ak.YEDEK
    for k in range(64):
        d = ak.ISLER / f"uyar_{aile}_{k}"
        if not d.exists() or not (d / "ara.png").exists():
            continue
        eski = ak.YEDEK / f"{aile}_{k}_eskimodel.png"
        o = np.array(Image.open(eski if eski.exists() else ak.YEDEK / f"{aile}_{k}.png").convert("RGBA"))
        p = ak.parcalar(ak.key(d / "ara.png"), 1)[0]
        x0, y0, x1, y1 = bbox(o); px0, py0, px1, py1 = bbox(p)
        s = min((x1 - x0) / (px1 - px0), (y1 - y0) / (py1 - py0))
        p = cv2.resize(p[py0:py1, px0:px1], (max(1, round((px1 - px0) * s)), max(1, round((py1 - py0) * s))), interpolation=cv2.INTER_AREA)
        ch, cw = o.shape[:2]; cell = np.zeros_like(o)
        ox = round((x0 + x1) / 2 - p.shape[1] / 2); oy = y1 - p.shape[0]
        a0, b0 = max(0, ox), max(0, oy); a1, b1 = min(cw, ox + p.shape[1]), min(ch, oy + p.shape[0])
        cell[b0:b1, a0:a1] = p[b0 - oy:b1 - oy, a0 - ox:a1 - ox]
        Image.fromarray(cell).save(d / "yeni.png")
        # yeni asıl kare: yedekteki asıl yerine geçer (ara_kare kes yedekten okur)
        if not (ak.YEDEK / f"{aile}_{k}_eskimodel.png").exists():
            Image.fromarray(o).save(ak.YEDEK / f"{aile}_{k}_eskimodel.png")
        Image.fromarray(cell).save(ak.YEDEK / f"{aile}_{k}.png")
        print("uyar", aile, k, "olcek", round(s, 3))

if __name__ == "__main__":
    {"hazirla": lambda: hazirla(sys.argv[2], sys.argv[3].split(","), [int(x) for x in sys.argv[4].split(",")] if len(sys.argv) > 4 else None), "kes": lambda: kes(sys.argv[2])}[sys.argv[1]]()
