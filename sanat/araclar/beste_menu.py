"""Katran: ana menü teması "Renk Kutusu" (sentez, kusursuz döngü).

Çatışma temasının ("Boya", beste_catisma.py) motifini yavaş, hüzünlü bir vals olarak söyler: rengini
yitirmiş şehirde eski bir müzik kutusu. Son bölümde akorlar majöre açılır (renk geri gelir), sonra
Re minöre döner ve döngü başa bağlanır.

Re minör, 3/4, 72 vuruş/dk, 24 ölçü (60 sn).
  ölçü 1-8    müzik kutusu motifi söyler, altında sıcak pad ve tek tük piyano
  ölçü 9-16   piyano vals eşliği (kök + iki akor vuruşu), viyolonsel karşı ezgi, kutu cevap verir
  ölçü 17-24  renk: Si bemol - Fa - Do majör akorlar, motif bir oktav yukarıda, ışıltılı damlalar;
              son iki ölçü La'da bekleyip başa (Rem) çözülür
Bütün olaylar ses_uret.Parca ile döngüye sarılır (yankı kuyruğu başa taşar).

    python sanat/araclar/beste_menu.py     # ses/muzik/menu.ogg
"""
import os, sys
import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from scipy.signal import butter, sosfilt
from ses_uret import SR, MUZIK, Parca, hz, drone, damla, gurultu_kabarma, kaydet  # noqa: E402
from beste_catisma import lp, hp, pad  # noqa: E402

BPM = 72
VURUS = 60.0 / BPM          # 0.833 sn
OLCU = VURUS * 3            # 2.5 sn
OLCU_SAYISI = 24

# (kök, pad notaları) her ölçü için
AKOR = (
    [("D2", ["D3", "F3", "A3"]), ("Bb1", ["Bb2", "D3", "F3"]), ("G1", ["G2", "Bb2", "D3"]), ("A1", ["A2", "C#3", "E3"]),
     ("D2", ["D3", "F3", "A3"]), ("F1", ["F2", "A2", "C3"]), ("G1", ["G2", "Bb2", "D3"]), ("A1", ["A2", "C#3", "E3"])] * 2
    + [("Bb1", ["Bb2", "D3", "F3", "C4"]), ("F1", ["F2", "A2", "C3", "E3"]), ("C2", ["C3", "E3", "G3", "D4"]), ("D2", ["D3", "F3", "A3", "E4"]),
       ("Bb1", ["Bb2", "D3", "F3", "A3"]), ("C2", ["C3", "E3", "G3", "Bb3"]), ("A1", ["A2", "C#3", "E3", "G3"]), ("A1", ["A2", "C#3", "E3", "G3"])]
)

# motif (Boya temasının çağrısı vals ritmine): (vuruş, nota, vuruş süresi, vurgu)
MOTIF = [
    [(0, "D5", 1.5, 1.0), (1.5, "F5", 0.5, 0.75), (2, "E5", 1, 0.7)],
    [(0, "D5", 2, 0.85), (2, "A4", 1, 0.7)],
    [(0, "Bb4", 1.5, 0.85), (1.5, "D5", 0.5, 0.7), (2, "G5", 1, 0.8)],
    [(0, "E5", 2.5, 0.9)],
    [(0, "F5", 1.5, 0.95), (1.5, "E5", 0.5, 0.7), (2, "D5", 1, 0.75)],
    [(0, "C5", 2, 0.8), (2, "A4", 1, 0.65)],
    [(0, "Bb4", 1, 0.8), (1, "D5", 1, 0.75), (2, "C#5", 1, 0.8)],
    [(0, "D5", 3, 0.9)],
]
# viyolonsel karşı ezgisi (ölçü 9-16): ölçü başına (vuruş, nota, süre)
CELLO = [
    [(0, "A3", 3)], [(0, "F3", 2), (2, "G3", 1)], [(0, "Bb3", 3)], [(0, "A3", 1.5), (1.5, "G3", 1.5)],
    [(0, "F3", 3)], [(0, "A3", 2), (2, "C4", 1)], [(0, "D4", 1.5), (1.5, "Bb3", 1.5)], [(0, "A3", 3)],
]


def kutu(p, nota, bas, seviye, pan, oktav=1.0):
    """müzik kutusu dili: parlak atak, uyumsuz üst kısmilerle kısa ışıltı, uzun sinüs kuyruğu"""
    f = hz(nota) * oktav
    n = int(3.2 * SR)
    t = np.arange(n) / SR
    x = np.sin(2 * np.pi * f * t) * np.exp(-t * 1.4)
    x += 0.35 * np.sin(2 * np.pi * f * 2.0 * t) * np.exp(-t * 3.0)
    x += 0.22 * np.sin(2 * np.pi * f * 5.4 * t) * np.exp(-t * 6.0)
    x += 0.12 * np.sin(2 * np.pi * f * 8.9 * t) * np.exp(-t * 11.0)
    x *= (1 - np.exp(-t / 0.002)) * (1 + 0.04 * np.sin(2 * np.pi * 5.5 * t))
    tik = hp(p.rng.standard_normal(n), 4000) * np.exp(-t / 0.003) * 0.25   # tarağın metalik tıkı
    p.ekle(lp(x + tik, 11000) * seviye * 1.4, bas, pan, kuru=0.85, yanki=0.55)


def piyano(p, nota, bas, seviye, pan=0.0, uzun=2.6, parlak=2600, oktav=1.0, kuru=0.6):
    """yumuşak keçeli piyano: hafif ayarsız kısmiler, keçe vuruşu, filtreli"""
    f = hz(nota) * oktav
    n = int(uzun * SR)
    t = np.arange(n) / SR
    x = np.zeros(n)
    for k in range(1, 10):
        fk = f * k * (1 + 0.0004 * k * k)
        if fk > 9000:
            break
        x += np.sin(2 * np.pi * fk * t + k) * np.exp(-t * (0.9 + 0.55 * k)) / (k ** 1.3)
    kece = lp(p.rng.standard_normal(n), 900) * np.exp(-t * 60) * 0.15
    x = (x + kece) * (1 - np.exp(-t / 0.004)) * np.exp(-np.maximum(t - uzun + 0.4, 0) * 8)
    p.ekle(lp(x, parlak) * seviye, bas, pan, kuru=kuru, yanki=0.85 * (1.4 - kuru))


def cello(p, nota, bas, sure, seviye, pan=-0.2):
    """yaylı: yavaş atak, vibrato, testere kısmileri, koyu filtre"""
    f = hz(nota)
    n = int((sure + 0.9) * SR)
    t = np.arange(n) / SR
    vib = 1 + 0.0035 * np.sin(2 * np.pi * 5.0 * t + p.rng.uniform(0, 6)) * np.clip((t - 0.3) / 0.4, 0, 1)
    faz = 2 * np.pi * np.cumsum(f * vib) / SR
    x = np.zeros(n)
    for k in range(1, 11):
        if f * k > 4000:
            break
        x += np.sin(k * faz) / (k ** 1.45)
    # yay sürtünmesi: notanın başında biraz daha belirgin, hafif nefes
    yay = sosfilt(butter(2, [300, 1600], "bandpass", fs=SR, output="sos"), p.rng.standard_normal(n))
    x += yay * (0.05 + 0.1 * np.exp(-t * 6))
    zarf = np.clip(t / 0.22, 0, 1) ** 1.5 * np.exp(-np.maximum(t - sure, 0) * 4.5)
    u = np.clip(t / max(sure, 0.1), 0, 1) ** 0.7
    y = lp(x, 600) * (1 - u) + lp(x, 1300) * u      # yay bastıkça tını açılır (sıcak, genizsiz)
    p.ekle(hp(y, 180) * zarf * seviye, bas, pan, kuru=0.35, yanki=1.1)


def p_menu():
    p = Parca(OLCU * OLCU_SAYISI, 23)
    p.surekli(drone(p, hz("D1"), 0.045, 380, (1, 2, 3)), 0.7, 0.35)
    p.surekli(drone(p, hz("A1"), 0.025, 500, (2, 3, 1)), 0.6, 0.45)
    for o in range(OLCU_SAYISI):
        b0 = o * OLCU
        kok, notalar = AKOR[o]
        bolum = o // 8
        renk = bolum == 2
        pad(p, notalar, b0 - 0.4, OLCU + 1.2, 0.11 if bolum == 0 else (0.1 if bolum == 1 else 0.14), 1500 if renk else 1100)
        # motif: kutu; 2. bölümde kutu cevap (seyrek), 3. bölümde bir oktav yukarıda + ışıltı
        m = MOTIF[o % 8]
        if bolum == 0:
            for v, nt, s, vg in m:
                kutu(p, nt, b0 + v * VURUS, 0.16 * vg, 0.2)
        elif bolum == 1:
            for v, nt, s, vg in m:
                kutu(p, nt, b0 + v * VURUS, (0.12 if o % 2 else 0.07) * vg, 0.35)
            for v, nt, s in CELLO[o % 8]:
                cello(p, nt, b0 + v * VURUS, s * VURUS - 0.12, 0.065)
        else:
            if o < 22:
                for v, nt, s, vg in m:
                    kutu(p, nt, b0 + v * VURUS, 0.13 * vg, 0.15, oktav=2.0 if vg > 0.8 else 1.0)
                    piyano(p, nt, b0 + v * VURUS, 0.07 * vg, -0.15, uzun=1.8, parlak=3200)
            for i, nt in enumerate(notalar[1:]):
                damla(p, hz(nt) * 4, b0 + (0.5 + i) * VURUS, 0.04, (-0.6, 0.0, 0.6)[i % 3])
        # piyano eşliği: 1. bölümde ölçü başında tek kök; sonra vals (kök, akor, akor)
        kok2 = kok.replace("1", "2") if kok.endswith("1") else kok
        acik = 0.75 if bolum == 0 else (1.15 if bolum == 1 else 1.0)
        piyano(p, kok2, b0, 0.15 * acik, -0.15, uzun=1.8)
        for k in (1, 2):
            for nt in notalar[:3]:
                piyano(p, nt, b0 + k * VURUS, 0.06 * acik * (1.0 if k == 1 else 0.8), 0.15, uzun=0.45, parlak=3000, oktav=2.0, kuru=0.85)
        # son ölçü: başa bağlayan alçalan kutu sesleri (La -> Re)
        if o == 23:
            for k, nt in enumerate(["A5", "G5", "E5", "C#5"]):
                kutu(p, nt, b0 + (0.5 + k * 0.6) * VURUS, 0.07, (k % 2 - 0.5) * 0.8)
        if o in (4, 16):
            gurultu_kabarma(p, b0, OLCU * 4, 300, 1400, 0.025, (-0.4, 0.4)[o == 16], 2.0)
    return p.bitir(5.5, 0.62, -21.5, 0.5)


if __name__ == "__main__":
    kaydet("menu", p_menu(), MUZIK)
