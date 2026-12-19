"""Boya düşmanlarının Codex sheet'lerini elle verilen pencerelerle keser (kes.py'nin otomatik bölmesi
fener sırığı / kopan fener ve uçan güvenin kanat çırpışı için uygun değil).

  python -I kes_dusman.py

fenerv_*: sheet'teki 2. sıra (boyanıp yığılma), ayak tabanı ortak, yatayda gövdeye hizalı.
ampul_*, ampulv_0: ampul merkezi hücrenin tam ortasında (uçarken gövde zıplamasın).
ampulv_1: yerde yatan, taban hizalı.
"""
import pathlib, sys
import numpy as np
from PIL import Image

sys.path.insert(0, str(pathlib.Path(__file__).parent))
from kes import key, OUT  # noqa: E402

KOK = pathlib.Path(__file__).resolve().parents[1]


def pencere(img, x0, y0, x1, y1):
    p = img[y0:y1, x0:x1].copy()
    return p


def taban_hizali(parcalar, ad, govde_x):
    """parcalar: (dizi, gövde_x_pencerede). Ortak taban, gövde x'i hücre ortasında."""
    kirp = []
    for p, gx in parcalar:
        ys, xs = np.where(p[..., 3] > 8)
        kirp.append((p[: ys.max() + 1], gx))
    sol = max(gx for _, gx in kirp)
    sag = max(p.shape[1] - gx for p, gx in kirp)
    w = int(2 * max(sol, sag)) + 8
    h = max(p.shape[0] for p, _ in kirp) + 4
    for i, (p, gx) in enumerate(kirp):
        cell = np.zeros((h, w, 4), np.uint8)
        ox = w // 2 - gx
        oy = h - 4 - p.shape[0]
        cell[oy:oy + p.shape[0], ox:ox + p.shape[1]] = p
        Image.fromarray(cell).save(OUT / f"{ad}_{i}.png")
    print(ad, len(kirp), "kare", w, "x", h)


def merkezli(img, merkezler, ad, yari=(250, 270)):
    """Her kare: verilen merkez (sheet pikseli) hücrenin ortasında, sabit boy."""
    hx, hy = yari
    for i, (cx, cy) in enumerate(merkezler):
        cell = np.zeros((hy * 2, hx * 2, 4), np.uint8)
        x0, y0 = cx - hx, cy - hy
        # komşu kareye taşmasın: ampulün solunda 120, sağında 250 piksel alınır (güve sağa bakar)
        sx0, sy0 = max(cx - 120, 0), max(y0, 0)
        sx1, sy1 = min(cx + 250, img.shape[1]), min(cy + hy, img.shape[0])
        cell[sy0 - y0:sy1 - y0, sx0 - x0:sx1 - x0] = img[sy0:sy1, sx0:sx1]
        Image.fromarray(cell).save(OUT / f"{ad}_{i}.png")
    print(ad, len(merkezler), "kare", hx * 2, "x", hy * 2)


def main():
    f = key(KOK / "codex_fenerci" / "fenerci.png")
    # 2. sıra: (pencere, gövde x'i sheet'te)
    wins = [((20, 540, 480, 912), 250), ((570, 600, 940, 912), 690), ((1000, 670, 1490, 912), 1130)]
    taban_hizali([(pencere(f, *w), gx - w[0]) for w, gx in wins], "fenerv", None)

    a = key(KOK / "codex_parilti" / "parilti.png")
    # ampul merkezleri (sheet pikseli), 1. sıra kanat çırpışı
    merkezli(a, [(106, 293), (491, 297), (868, 290), (1256, 295)], "ampul")
    merkezli(a, [(318, 790)], "ampulv")
    ys, xs = np.where(a[700:910, 990:1300, 3] > 8)
    p = a[700:700 + ys.max() + 1, 990:1300]
    taban_hizali([(p, 1050 - 990)], "ampulyat", None)


if __name__ == "__main__":
    main()
