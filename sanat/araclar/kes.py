"""Katran sanat hattı: Codex'in yeşil fonlu çizimlerini keyler ve oyun karelerine böler.

Kullanım:
  python -I kes.py tek   <girdi.png> <cikti.png>             # tek nesne, kırp
  python -I kes.py seri  <girdi.png> <ad> <kare_sayisi>       # tek sıra animasyon: eşit hücre, ortak taban
  python -I kes.py parca <girdi.png> <ad1,ad2,...>            # prop sheet: bağlı bileşenler, okuma sırası
  python -I kes.py sira  <girdi.png> <ad:n,ad:n,...> [olcu]   # çok sıralı animasyon: sıra başına bir ad,
                                                              # kütle merkezine hizalı, ortak taban; olcu.json'a boy yazar
Çıktılar bu repodaki sanat/kare altına yazılır.
"""
import sys, pathlib
import numpy as np, cv2
from PIL import Image

OUT = pathlib.Path(__file__).resolve().parents[1] / "kare"   # bu repo (ya da worktree) içindeki sanat/kare
OUT.mkdir(parents=True, exist_ok=True)

def key(path):
    rgb = np.array(Image.open(path).convert("RGB")).astype(np.float32)
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    gx = g - np.maximum(r, b)
    alpha = np.clip(1 - (gx - 30) / (100 - 30), 0, 1)
    # yeşil taşmasını sil ve tek renk kuralını zorla: her pikseli griye çevir
    gray = 0.3 * r + 0.59 * np.minimum(g, np.maximum(r, b)) + 0.11 * b
    gray = gray / 1.0
    a8 = (alpha * 255).astype(np.uint8)
    a8 = cv2.erode(a8, np.ones((2, 2), np.uint8))
    a8 = cv2.GaussianBlur(a8, (3, 3), 0)
    return np.dstack([gray, gray, gray, a8]).clip(0, 255).astype(np.uint8)

def crop(img, pad=4):
    ys, xs = np.where(img[..., 3] > 8)
    if len(xs) == 0:
        return img
    y0, y1 = max(ys.min() - pad, 0), min(ys.max() + pad + 1, img.shape[0])
    x0, x1 = max(xs.min() - pad, 0), min(xs.max() + pad + 1, img.shape[1])
    return img[y0:y1, x0:x1]

def blobs(img, min_area=1500):
    m = (img[..., 3] > 20).astype(np.uint8)
    m = cv2.dilate(m, np.ones((15, 15), np.uint8))
    n, lab, st, _ = cv2.connectedComponentsWithStats(m)
    out = []
    for i in range(1, n):
        x, y, w, h, a = st[i]
        if a >= min_area:
            out.append((x, y, w, h))
    return out

def cmd_tek(src, dst):
    Image.fromarray(crop(key(src))).save(OUT / dst)
    print("tek", dst)

def cmd_seri(src, name, count):
    img = key(src)
    bs = sorted(blobs(img), key=lambda b: b[0])
    if len(bs) != count:
        print(f"UYARI: {len(bs)} parça bulundu, {count} bekleniyordu"); 
    bs = bs[:count]
    cw = max(b[2] for b in bs) + 8
    ch = max(b[3] for b in bs) + 8
    for i, (x, y, w, h) in enumerate(bs):
        cell = np.zeros((ch, cw, 4), np.uint8)
        part = img[y:y + h, x:x + w]
        ox = (cw - w) // 2
        oy = ch - h - 4  # tabanlar aynı çizgide
        cell[oy:oy + h, ox:ox + w] = part
        Image.fromarray(cell).save(OUT / f"{name}_{i}.png")
    print("seri", name, len(bs), "kare", cw, "x", ch)

def cmd_parca(src, names):
    img = key(src)
    bs = blobs(img)
    # okuma sırası: satırlara grupla
    bs.sort(key=lambda b: b[1] + b[3] / 2)
    rows, cur = [], []
    for b in bs:
        if cur and (b[1] + b[3] / 2) - (cur[-1][1] + cur[-1][3] / 2) > 120:
            rows.append(cur); cur = []
        cur.append(b)
    if cur: rows.append(cur)
    ordered = [b for r in rows for b in sorted(r, key=lambda b: b[0])]
    print("bulunan", len(ordered), "beklenen", len(names))
    for n, (x, y, w, h) in zip(names, ordered):
        Image.fromarray(crop(img[y:y + h, x:x + w])).save(OUT / f"{n}.png")
        print(" ", n, w, h)

def frames_by_row(img, min_area=1500):
    """Büyük bileşenler kare olur; kopan küçük damlalar en yakın kareye katılır."""
    m = (img[..., 3] > 20).astype(np.uint8)
    m = cv2.dilate(m, np.ones((15, 15), np.uint8))
    n, lab, st, cen = cv2.connectedComponentsWithStats(m)
    big = [i for i in range(1, n) if st[i][4] >= min_area]
    small = [i for i in range(1, n) if st[i][4] < min_area and st[i][4] > 30]
    big.sort(key=lambda i: cen[i][1])
    rows, cur = [], []
    for i in big:
        if cur and cen[i][1] - np.mean([cen[k][1] for k in cur]) > 160:
            rows.append(cur); cur = []
        cur.append(i)
    if cur: rows.append(cur)
    rows = [sorted(r, key=lambda i: cen[i][0]) for r in rows]
    owner = {i: [i] for i in big}
    for i in small:
        j = min(big, key=lambda k: np.hypot(cen[k][0] - cen[i][0], (cen[k][1] - cen[i][1]) * 2))
        owner[j].append(i)
    out = []
    for r in rows:
        fr = []
        for i in r:
            mask = np.isin(lab, owner[i]) & (img[..., 3] > 0)
            ys, xs = np.where(mask)
            part = img.copy(); part[~mask] = 0
            fr.append((part, xs.min(), ys.min(), xs.max() + 1, ys.max() + 1))
        out.append(fr)
    return out

def cmd_sira(src, spec, olcu=None):
    import json
    img = key(src)
    rows = frames_by_row(img)
    want = [(a.split(":")[0], int(a.split(":")[1])) for a in spec.split(",")]
    print("sıralar:", [len(r) for r in rows], "beklenen:", [n for _, n in want])
    meta = {}
    for (name, cnt), fr in zip(want, rows):
        if len(fr) != cnt:
            print(f"UYARI {name}: {len(fr)} kare bulundu, {cnt} bekleniyordu")
        fr = fr[:cnt]
        # yatay çapa: gövdenin (alt %70) alfa kütle merkezi; kollar/damlalar az oynatsın
        anc = []
        for part, x0, y0, x1, y1 in fr:
            a = part[y0:y1, x0:x1, 3].astype(np.float32)
            a[: int((y1 - y0) * 0.0)] = 0
            col = a.sum(0); anc.append(x0 + (col * np.arange(len(col))).sum() / max(col.sum(), 1))
        left = max(a - f[1] for a, f in zip(anc, fr)); right = max(f[3] - a for a, f in zip(anc, fr))
        top = max(f[4] - f[2] for f in fr)
        cw, ch = int(np.ceil(left + right)) + 8, top + 8
        for k, ((part, x0, y0, x1, y1), a) in enumerate(zip(fr, anc)):
            cell = np.zeros((ch, cw, 4), np.uint8)
            ox = int(round(4 + left - (a - x0))); oy = ch - 4 - (y1 - y0)
            cell[oy:oy + y1 - y0, ox:ox + x1 - x0] = part[y0:y1, x0:x1]
            Image.fromarray(cell).save(OUT / f"{name}_{k}.png")
        meta[name] = {"kare": len(fr), "hucre": [int(cw), int(ch)], "boy": [int(f[4] - f[2]) for f in fr]}
        print(" ", name, len(fr), "kare", cw, "x", ch, "boylar", meta[name]["boy"])
    if olcu:
        pth = pathlib.Path(olcu); old = json.loads(pth.read_text()) if pth.exists() else {}
        old.update(meta); pth.write_text(json.dumps(old, indent=1))

if __name__ == "__main__":
    c = sys.argv[1]
    if c == "tek": cmd_tek(sys.argv[2], sys.argv[3])
    elif c == "seri": cmd_seri(sys.argv[2], sys.argv[3], int(sys.argv[4]))
    elif c == "sira": cmd_sira(sys.argv[2], sys.argv[3], sys.argv[4] if len(sys.argv) > 4 else None)
    elif c == "parca": cmd_parca(sys.argv[2], sys.argv[3].split(","))
