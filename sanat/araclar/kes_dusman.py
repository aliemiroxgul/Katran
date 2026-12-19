"""Boya düşmanlarının Codex sheet'lerini oyun karelerine keser.

  python -I kes_dusman.py

Yürüyen düşmanlar (fenerci, gardiyan): her sıradaki figürler yakın parçaları birleştirilerek bulunur
(sırık, fener, sıçrayan boya figüre katılır); kare AYAK bandının (alt %18) kütle merkezine hizalanır,
tabanı hücrenin altındadır. Böylece aynı yaratığın bütün aileleri (yürüme, fark, silme, yığılma) aynı
ayak noktasına oturur, geçişte gövde zıplamaz.

Ampul güvesi: ampul merkezi hücrenin ortasında (uçarken gövde zıplamasın); dalış kareleri ampulü
kendisi bulur.
"""
import pathlib, sys
import numpy as np
import cv2
from PIL import Image

sys.path.insert(0, str(pathlib.Path(__file__).parent))
from kes import key, OUT  # noqa: E402

KOK = pathlib.Path(__file__).resolve().parents[1]


def sira_bul(img, n_sira):
    """Sheet'i sıralara böl: alfa satır profilindeki boşluklar."""
    dolu = (img[..., 3] > 20).sum(1) > 3
    bantlar, bas = [], None
    for y, d in enumerate(dolu):
        if d and bas is None:
            bas = y
        if not d and bas is not None:
            if y - bas > 40:
                bantlar.append((bas, y))
            bas = None
    if bas is not None:
        bantlar.append((bas, len(dolu)))
    while len(bantlar) > n_sira:   # sıçrayan boya ayrı bant olmuş: en yakın komşuya kat
        i = min(range(len(bantlar) - 1), key=lambda k: bantlar[k + 1][0] - bantlar[k][1])
        bantlar[i] = (bantlar[i][0], bantlar[i + 1][1])
        del bantlar[i + 1]
    return [(max(a - 6, 0), min(b + 6, img.shape[0])) for a, b in bantlar]


def figurler(img, satir, bosluk=45, min_alan=900):
    """satir=(y0, y1) bandındaki figürler, x sırasıyla; yatayda yakın parçalar tek figür."""
    y0, y1 = satir
    band = img[y0:y1]
    m = (band[..., 3] > 20).astype(np.uint8)
    n, lab, st, _ = cv2.connectedComponentsWithStats(cv2.dilate(m, np.ones((7, 7), np.uint8)))
    kutular = sorted([list(st[i][:4]) for i in range(1, n) if st[i][4] >= 40], key=lambda b: b[0])
    gruplar = []
    for x, y, w, h in kutular:
        if gruplar and x - (gruplar[-1][0] + gruplar[-1][2]) < bosluk:
            g = gruplar[-1]
            x1, yy1 = max(g[0] + g[2], x + w), max(g[1] + g[3], y + h)
            g[0], g[1] = min(g[0], x), min(g[1], y)
            g[2], g[3] = x1 - g[0], yy1 - g[1]
        else:
            gruplar.append([x, y, w, h])
    out = []
    for x, y, w, h in gruplar:
        p = band[y:y + h, x:x + w].copy()
        if (p[..., 3] > 20).sum() >= min_alan:
            out.append(p)
    return out


def ayak_hizali(parcalar, ad):
    kirp = []
    for p in parcalar:
        ys, xs = np.where(p[..., 3] > 8)
        p = p[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
        a = p[..., 3].astype(np.float32)
        alt = a[int(p.shape[0] * 0.82):]
        col = alt.sum(0)
        ax = (col * np.arange(len(col))).sum() / max(col.sum(), 1)
        kirp.append((p, ax))
    sol = max(ax for _, ax in kirp)
    sag = max(p.shape[1] - ax for p, ax in kirp)
    w = int(np.ceil(2 * max(sol, sag))) + 8
    h = max(p.shape[0] for p, _ in kirp) + 4
    for i, (p, ax) in enumerate(kirp):
        cell = np.zeros((h, w, 4), np.uint8)
        ox = int(round(w / 2 - ax))
        oy = h - 4 - p.shape[0]
        cell[oy:oy + p.shape[0], ox:ox + p.shape[1]] = p
        Image.fromarray(cell).save(OUT / f"{ad}_{i}.png")
    print(ad, len(kirp), "kare", w, "x", h, "boylar", [p.shape[0] for p, _ in kirp])


def yuruyen(dosya, adlar, n_kare):
    img = key(KOK / dosya)
    for (ad, n), s in zip(zip(adlar, n_kare), sira_bul(img, len(adlar))):
        fr = figurler(img, s)
        if len(fr) != n:
            print(f"UYARI {ad}: {len(fr)} figür, {n} bekleniyordu")
        ayak_hizali(fr[:n], ad)


def merkezli(img, merkezler, ad, yari=(250, 270), sol=120, sag=250):
    """Her kare: verilen merkez (sheet pikseli) hücrenin ortasında, sabit boy.
    Komşu kareye taşmasın diye merkezin solundan `sol`, sağından `sag` piksel alınır."""
    hx, hy = yari
    for i, (cx, cy) in enumerate(merkezler):
        cell = np.zeros((hy * 2, hx * 2, 4), np.uint8)
        x0, y0 = cx - hx, cy - hy
        sx0, sy0 = max(cx - sol, 0), max(y0, 0)
        sx1, sy1 = min(cx + sag, img.shape[1]), min(cy + hy, img.shape[0])
        cell[sy0 - y0:sy1 - y0, sx0 - x0:sx1 - x0] = img[sy0:sy1, sx0:sx1]
        Image.fromarray(cell).save(OUT / f"{ad}_{i}.png")
    print(ad, len(merkezler), "kare", hx * 2, "x", hy * 2)


def ampul_merkezi(img, kutu):
    """kutu içindeki ampul: en büyük açık gri, yuvarlağa yakın bölge."""
    x0, y0, x1, y1 = kutu
    p = img[y0:y1, x0:x1]
    m = ((p[..., 0] > 150) & (p[..., 3] > 200)).astype(np.uint8)
    m = cv2.morphologyEx(m, cv2.MORPH_OPEN, np.ones((9, 9), np.uint8))
    n, lab, st, cen = cv2.connectedComponentsWithStats(m)
    best = None
    for i in range(1, n):
        x, y, w, h, a = st[i]
        if a > 1500 and 0.6 < w / max(h, 1) < 1.7 and a / max(w * h, 1) > 0.55 and (best is None or a > st[best][4]):
            best = i
    return None if best is None else (int(cen[best][0] + x0), int(cen[best][1] + y0))


def main():
    yuruyen("codex_fenerci/fenerci.png", ["fenerci", "fenerv"], [4, 3])
    yuruyen("codex_fenerci2/fenerci2.png", ["fenerf", "fenersil"], [4, 4])
    yuruyen("codex_gardiyan/gardiyan.png", ["gardiyan", "gardv"], [4, 3])

    a = key(KOK / "codex_parilti" / "parilti.png")
    merkezli(a, [(106, 293), (491, 297), (868, 290), (1256, 295)], "ampul")
    merkezli(a, [(318, 790)], "ampulv")
    ys, xs = np.where(a[700:910, 990:1300, 3] > 8)
    p = a[700:700 + ys.max() + 1, 990:1300]
    w = 2 * max(60, p.shape[1] - 60) + 8
    cell = np.zeros((p.shape[0] + 4, w, 4), np.uint8)
    ox = w // 2 - 60   # ampul (sheet x=1050) hücre ortasında
    cell[4 - 4:p.shape[0], ox:ox + p.shape[1]] = p
    Image.fromarray(cell).save(OUT / "ampulyat_0.png")

    b = key(KOK / "codex_parilti2" / "parilti2.png")
    s0, s1 = sira_bul(b, 1)[0]
    m = (b[s0:s1, :, 3] > 20).astype(np.uint8)
    n, lab, st, _ = cv2.connectedComponentsWithStats(cv2.dilate(m, np.ones((25, 25), np.uint8)))
    kutular = [(st[i][0], st[i][1] + s0, st[i][0] + st[i][2], st[i][1] + st[i][3] + s0)
               for i in sorted(range(1, n), key=lambda i: st[i][0]) if st[i][4] > 4000]
    merk = [ampul_merkezi(b, k) for k in kutular]
    print("dalış ampul merkezleri", merk)
    # her karede kutunun tamamı alınsın (dalışta ampul üstte kalıyor)
    for i, (k, c) in enumerate(zip(kutular, merk)):
        if c:
            merkezli(b, [c], f"ampuld{i}", yari=(250, 270), sol=c[0] - k[0] + 4, sag=k[2] - c[0] + 4)
    for i in range(len(kutular)):
        src = OUT / f"ampuld{i}_0.png"
        if src.exists():
            src.replace(OUT / f"ampuld_{i}.png")


if __name__ == "__main__":
    main()
