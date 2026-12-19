"""Katran: "Boya" — düşmanlarla çatışma ve final için ritmik tema (sentez, kusursuz döngü).

Re minör, 100 vuruş/dk, 16 ölçü (38.4 sn). Akorlar: Rem | Si bemol | Solm | La (i-VI-iv-V).
Döngü enerjiyle başlar (kovalamaca başlayınca müzik hemen vurur):
  ölçü 1-4   ana motif: 2 ölçü çağrı, 2 ölçü cevap (tel, yumuşak ataklı, yankılı)
  ölçü 5-8   doruk: motif çanla oktav yukarıda + altında açılan filtreli çift testere ezgi
  ölçü 9-12  nefes: yarım zamanlı davul, boya damlası arpejleri, motifin kısa cevabı
  ölçü 13-16 yükseliş: bas ve nabız sıklaşır, filtreli gürültü kabarır, son ölçüde davul dolgusu
             ve ilk ölçüye bağlanır
Bütün olaylar ses_uret.Parca ile döngüye sarılır (yankı kuyruğu başa taşar): dikiş duyulmaz.
AGY dinleme eleştirisinden sonra (2026-12-19): giriş başa değil sona alındı, pad'in altı açıldı,
vuruş öne çıktı, tel ezgi yumuşatıldı, doruktaki org tınısı yerine filtreli testere kondu.

    python sanat/araclar/beste_catisma.py     # ses/muzik/catisma.ogg
"""
import os, sys
import numpy as np
from scipy.signal import butter, sosfilt

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from ses_uret import SR, MUZIK, Parca, hz, drone, can, damla, cekic, gurultu_kabarma, kaydet  # noqa: E402

BPM = 100
VURUS = 60.0 / BPM          # 0.6 sn
OLCU = VURUS * 4            # 2.4 sn
OLCU_SAYISI = 16
S8 = VURUS / 2

AKOR = [  # (kök, pad notaları)
    ("D2", ["D3", "F3", "A3", "E4"]),
    ("Bb1", ["Bb2", "D3", "F3", "C4"]),
    ("G1", ["G2", "Bb2", "D3", "A3"]),
    ("A1", ["A2", "C#3", "E3", "G3"]),
]
BAS_DESEN = [0, 0, 12, 0, 7, 0, 10, 12]

# ana motif: (sekizlik, nota, sekizlik süre, vurgu). Çağrı (1-2) ve cevap (3-4), aralarda nefes.
MOTIF = [
    [(0, "D5", 2, 1.0), (2, "F5", 1, 0.8), (3, "E5", 1, 0.7), (4, "D5", 1, 0.85), (6, "A4", 2, 0.9)],
    [(4, "Bb4", 2, 0.8), (6, "A4", 2, 0.65)],
    [(0, "G4", 1, 0.9), (2, "Bb4", 1, 0.8), (3, "D5", 1, 0.85), (4, "Eb5", 2, 1.0), (6, "D5", 2, 0.7)],
    [(0, "C#5", 2, 0.95), (2, "E5", 2, 0.85), (4, "G5", 2, 1.0), (6, "F5", 1, 0.7), (7, "E5", 1, 0.6)],
]
DORUK = [  # doruktaki testere ezgi (uzun notalar, filtre açılır)
    [(0, "A3", 4), (4, "F3", 4)], [(0, "F3", 4), (4, "D3", 4)], [(0, "D3", 4), (4, "Eb3", 4)], [(0, "E3", 4), (4, "C#3", 4)],
]
CEVAP = [
    [(2, "A4"), (3, "F4"), (4, "D4")], [(2, "D5"), (3, "Bb4"), (4, "F4")],
    [(1, "Bb4"), (2, "G4"), (4, "D5"), (6, "C5")], [(0, "C#5"), (2, "E5"), (4, "A5"), (6, "G5")],
]


def yari(nota, ton):
    return hz(nota) * 2 ** (ton / 12)


def lp(x, f):
    return sosfilt(butter(2, f, fs=SR, output="sos"), x)


def hp(x, f):
    return sosfilt(butter(2, f, "highpass", fs=SR, output="sos"), x)


def pad(p, notalar, bas, uzun, seviye, parlaklik=1000):
    """altı açık pad (140 Hz altı kesik): bas ve vuruşla çamurlaşmasın"""
    n = int(uzun * SR)
    t = np.arange(n) / SR
    zarf = np.sin(np.pi * np.clip(t / uzun, 0, 1)) ** 2
    for i, nt in enumerate(notalar):
        f = hz(nt)
        x = np.zeros(n)
        for d in (-0.13, 0.0, 0.11):
            ff = f * (1 + d / 100)
            for k in range(1, 12):
                if ff * k > 8000:
                    break
                x += np.sin(2 * np.pi * ff * k * t + p.rng.uniform(0, 6.28)) / (k ** 1.15)
        x = hp(lp(x, parlaklik), 140) * zarf * seviye / len(notalar)
        p.ekle(x, bas, (i / max(len(notalar) - 1, 1) - 0.5) * 1.2, kuru=0.5, yanki=0.9)


def bas_tel(p, f, bas, seviye, uzun=0.32):
    n = int(uzun * SR)
    t = np.arange(n) / SR
    x = np.zeros(n)
    for k in range(1, 20):
        if f * k > 6000:
            break
        x += np.sin(2 * np.pi * f * k * t) / k
    x += 0.5 * np.sin(2 * np.pi * f * 0.5 * t)
    env = np.exp(-t * 8.0) * (1 - np.exp(-t * 900))
    m = np.exp(-t * 14)
    y = lp(x, 1300) * m + lp(x, 240) * (1 - m)
    # vuruşa yer aç: ilk 25 ms biraz geri
    y *= 0.65 + 0.35 * (1 - np.exp(-t * 40))
    p.ekle(y * env * seviye, bas, 0.0, kuru=1.0, yanki=0.1)


def vurus(p, bas, seviye):
    """tok davul: hızlı perde düşüşü (165 -> 50 Hz) + ince tık + hafif doygunluk"""
    n = int(0.5 * SR)
    t = np.arange(n) / SR
    fr = 50 + 115 * np.exp(-t * 55)
    x = np.sin(2 * np.pi * np.cumsum(fr) / SR) * np.exp(-t * 7.0)
    tik = hp(p.rng.standard_normal(n), 2500) * np.exp(-t * 320) * 0.35
    y = np.tanh((x + tik) * 1.6) / np.tanh(1.6)
    p.ekle(y * seviye, bas, 0.0, kuru=1.0, yanki=0.15)


def tom(p, f, bas, seviye, pan=0.0):
    n = int(0.4 * SR)
    t = np.arange(n) / SR
    fr = f * (1 + 0.6 * np.exp(-t * 25))
    x = np.sin(2 * np.pi * np.cumsum(fr) / SR) * np.exp(-t * 9)
    x += lp(p.rng.standard_normal(n), 1200) * np.exp(-t * 30) * 0.3
    p.ekle(x * seviye, bas, pan, kuru=0.9, yanki=0.5)


def hihat(p, bas, seviye, uzun=0.045, pan=0.25):
    n = int(uzun * SR)
    t = np.arange(n) / SR
    g = hp(p.rng.standard_normal(n), 7000)
    p.ekle(g * np.exp(-t * 90) * seviye, bas, pan, kuru=0.9, yanki=0.25)


def firca(p, bas, seviye):
    n = int(0.24 * SR)
    t = np.arange(n) / SR
    g = sosfilt(butter(2, [700, 6000], "bandpass", fs=SR, output="sos"), p.rng.standard_normal(n))
    govde = np.sin(2 * np.pi * 185 * t) * np.exp(-t * 26)
    x = np.tanh((g * np.exp(-t * 20) + govde * 0.7) * 1.4)
    p.ekle(x * seviye, bas, -0.1, kuru=0.8, yanki=0.6)


def tel_nota(p, nota, bas, seviye, pan, sure=1.0):
    """ezgi teli: yumuşak atak (10 ms), 3.2 kHz alçak geçiren, bol yankı"""
    f = hz(nota)
    n = int((0.6 + sure * S8) * SR)
    t = np.arange(n) / SR
    x = np.zeros(n)
    for k in range(1, 9):
        x += np.sin(2 * np.pi * f * k * t + k * 0.7) / (k ** 1.6)
    atak = 1 - np.exp(-t / 0.01)
    kuyruk = np.exp(-np.maximum(t - sure * S8, 0) * 5.5) * np.exp(-t * 1.2)
    x = lp(x, 3200) * atak * kuyruk
    p.ekle(x * seviye, bas, pan, kuru=0.55, yanki=1.0)


def testere_ezgi(p, nota, bas, sure_s8, seviye, f0=650, f1=2000):
    """±10 sent ayarlı çift testere, notada filtre f0 -> f1 açılır"""
    f = hz(nota)
    n = int((sure_s8 * S8 + 0.5) * SR)
    t = np.arange(n) / SR
    x = np.zeros(n)
    for d in (-0.1, 0.1):
        ff = f * 2 ** (d / 12)
        for k in range(1, 24):
            if ff * k > 9000:
                break
            x += np.sin(2 * np.pi * ff * k * t + d * k) / k
    u = np.clip(t / (sure_s8 * S8), 0, 1)
    acik, kapali = lp(x, f1), lp(x, f0)
    y = kapali * (1 - u) + acik * u
    zarf = (1 - np.exp(-t / 0.03)) * np.exp(-np.maximum(t - sure_s8 * S8, 0) * 7)
    p.ekle(hp(y, 120) * zarf * seviye, bas, 0.1, kuru=0.6, yanki=0.8)


def zil(p, bas, seviye):
    """döngü başındaki darbe: koyu zil + alçak gümleme (yükselişin vardığı yer)"""
    n = int(2.6 * SR)
    t = np.arange(n) / SR
    g = hp(p.rng.standard_normal(n), 3500)
    g = lp(g, 9000) * (np.exp(-t * 2.2) * 0.7 + np.exp(-t * 30) * 0.6)
    gum = np.sin(2 * np.pi * (42 + 30 * np.exp(-t * 12)) * t) * np.exp(-t * 3.5)
    p.ekle(np.stack([g * 0.9 + gum, g * 1.0 + gum]) * seviye, bas, 0.0, kuru=0.8, yanki=0.7)


def p_catisma():
    p = Parca(OLCU * OLCU_SAYISI, 61)
    p.surekli(drone(p, hz("D1"), 0.3, 400, (1, 2, 4)), 0.8, 0.25)
    p.surekli(drone(p, hz("A1"), 0.1, 560, (2, 4, 1)), 0.6, 0.4)

    for o in range(OLCU_SAYISI):
        b0 = o * OLCU
        kok, notalar = AKOR[o % 4]
        bolum = o // 4
        pad_sev = (0.36 if o == 0 else 0.3, 0.38, 0.28, 0.3)[bolum]
        pad(p, notalar, b0 - 0.3, OLCU + 0.9, pad_sev, (1100 if o == 0 else 1000, 1300, 850, 900 + 150 * (o - 12))[bolum])
        if o == 0:
            zil(p, 0.0, 0.2)
        # bas: nefeste seyrek, yükselişte sıklaşır
        for i, ton in enumerate(BAS_DESEN):
            if bolum == 2 and i % 2:
                continue
            vurgu = 1.0 if i in (0, 4) else 0.7
            bas_tel(p, yari(kok, ton), b0 + i * S8, 0.27 * vurgu * (1.1 if bolum == 3 else 1.0))
        # davul
        if bolum == 2:   # yarım zaman, altında gizli nabız sürer
            vurus(p, b0, 0.5)
            vurus(p, b0 + VURUS, 0.16)
            vurus(p, b0 + 3 * VURUS, 0.16)
            firca(p, b0 + 2 * VURUS, 0.17)
            for k, f in enumerate((78, 70, 78, 92)):
                tom(p, f, b0 + (0.5 + k) * VURUS, 0.07, (k % 2 - 0.5) * 0.5)
            for i in range(16):
                hihat(p, b0 + i * S8 / 2, 0.018 if i % 4 else 0.03, uzun=0.03, pan=0.35)
        else:
            vurus(p, b0, 0.55)
            vurus(p, b0 + 2 * VURUS, 0.45)
            if o % 2 == 1 or bolum == 3:
                vurus(p, b0 + 3.5 * VURUS, 0.3)
            firca(p, b0 + VURUS, 0.15)
            firca(p, b0 + 3 * VURUS, 0.17)
        for i in range(8):
            if bolum == 2:
                break
            hihat(p, b0 + i * S8, (0.05 if i % 2 else 0.028) * (1.2 if bolum == 3 else 1.0), pan=0.3 if i % 2 else -0.2)
        # ezgiler
        if bolum == 0:
            for s, nt, sr, v in MOTIF[o % 4]:
                tel_nota(p, nt, b0 + s * S8, 0.24 * v, 0.15, sr)
        elif bolum == 1:
            for s, nt, sr, v in MOTIF[o % 4]:
                tel_nota(p, nt, b0 + s * S8, 0.14 * v, -0.15, sr)
                can(p, hz(nt) * 2, b0 + s * S8, 0.05 * v, 0.35, 2.5, oran=2.0, indeks=1.2)
            for s, nt, sr in DORUK[o % 4]:
                testere_ezgi(p, nt, b0 + s * S8, sr, 0.09)
        elif bolum == 2:
            for s, nt in CEVAP[o % 4]:
                tel_nota(p, nt, b0 + s * S8, 0.15, 0.25)
            for i, nt in enumerate(notalar):
                damla(p, hz(nt) * 4, b0 + (1 + i * 2) * S8, 0.055, (-0.6, 0.6)[i % 2])
        else:
            # yükseliş: motifin ilk iki notası yankı gibi, kabaran gürültü, son ölçüde dolgu
            tel_nota(p, ("D5", "Bb4", "G4", "A4")[o % 4], b0, 0.12, -0.3, 2)
            if o == 13:
                gurultu_kabarma(p, b0, OLCU * 3, 300, 2000, 0.033, 0.0, 1.2)
            if o == 15:
                for k, f in enumerate([120, 105, 92, 80, 70, 62]):
                    tom(p, f, b0 + (2 + k * 0.5) * VURUS, 0.16 + 0.02 * k, (k % 2 - 0.5) * 0.6)
    return p.bitir(3.2, 0.6, -20.5, 0.42)


if __name__ == "__main__":
    kaydet("catisma", p_catisma(), MUZIK)
