"""Katran: atmosfer müziği (sentez).

Her parça tam döngü olacak şekilde "dairesel" üretilir: notaların ve yankının
kuyruğu başa sarılır, tüm sürekli frekanslar döngü uzunluğunun katına yuvarlanır.
Böylece Godot'da loop açıkken dikiş duyulmaz.

    python sanat/araclar/ses_uret.py            # hepsini üret
    python sanat/araclar/ses_uret.py menu       # tek parça

Çıktı: ses/muzik/*.ogg  (ffmpeg + libvorbis gerekir)
Efektler artık sentez değil, gerçek kayıt: sanat/araclar/ses_gercek.py
"""
import os, subprocess, sys, tempfile
import numpy as np
from scipy.signal import butter, lfilter, sosfilt
from scipy.io import wavfile

SR = 44100
KOK = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
MUZIK = os.path.join(KOK, "ses", "muzik")
EFEKT = os.path.join(KOK, "ses", "efekt")
DONGU = os.path.join(KOK, "ses", "dongu")
ORTAM = os.path.join(KOK, "ses", "ortam")


def hz(nota):
    """'A1', 'D#3', 'Bb4' -> Hz"""
    ad = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}
    n = ad[nota[0]]
    i = 1
    if nota[i] in "#b":
        n += 1 if nota[i] == "#" else -1
        i += 1
    okt = int(nota[i:])
    return 440.0 * 2 ** ((n + 12 * (okt + 1) - 69) / 12)


class Parca:
    def __init__(self, sure, tohum):
        self.L = int(sure * SR)
        self.sure = self.L / SR
        self.buf = np.zeros((2, self.L))
        self.islak = np.zeros((2, self.L))   # yankıya gidecek kanal
        self.rng = np.random.default_rng(tohum)
        self.t = np.arange(self.L) / SR

    # --- döngü güvenli yardımcılar
    def q(self, f):
        """frekansı döngüye tam oturt"""
        return round(f * self.sure) / self.sure

    def ekle(self, x, bas, pan=0.0, kuru=1.0, yanki=0.5):
        x = np.asarray(x)
        n = x.shape[-1]
        idx = (np.arange(n) + int(bas * SR)) % self.L
        sol = np.cos((pan + 1) * np.pi / 4)
        sag = np.sin((pan + 1) * np.pi / 4)
        if x.ndim == 1:
            x = np.stack([x * sol, x * sag])
        else:
            x = x * np.array([[sol], [sag]]) * 1.414
        np.add.at(self.buf, (slice(None), idx), x * kuru)
        np.add.at(self.islak, (slice(None), idx), x * yanki)

    def surekli(self, x, kuru=1.0, yanki=0.5):
        if x.ndim == 1:
            x = np.stack([x, x])
        self.buf += x * kuru
        self.islak += x * yanki

    def dairesel_filtre(self, sos, x):
        y = sosfilt(sos, np.concatenate([x, x], axis=-1), axis=-1)
        return y[..., self.L:]

    def lfo(self, devir, faz=0.0):
        """döngüde tam 'devir' kez dönen 0..1 sinüs"""
        return 0.5 + 0.5 * np.sin(2 * np.pi * devir * self.t / self.sure + faz)

    def bitir(self, yanki_sn=5.0, karanlik=0.6, hedef_db=-20.0, yanki_seviye=0.55):
        ir = yanki_ir(yanki_sn, karanlik, self.rng)
        if ir.shape[1] > self.L:
            ir = ir[:, : self.L]
        W = np.fft.rfft(self.islak, axis=-1) * np.fft.rfft(ir, n=self.L, axis=-1)
        islak = np.fft.irfft(W, n=self.L, axis=-1)
        islak *= np.sqrt((self.islak ** 2).mean() / max((islak ** 2).mean(), 1e-12))
        x = self.buf + islak * yanki_seviye
        # çok düşükleri ve DC'yi at
        x = self.dairesel_filtre(butter(2, 28, "highpass", fs=SR, output="sos"), x)
        rms = np.sqrt((x ** 2).mean())
        x *= 10 ** (hedef_db / 20) / max(rms, 1e-9)
        return np.tanh(x * 1.1) / np.tanh(1.1) * 0.89


def yanki_ir(sn, karanlik, rng):
    n = int(sn * SR)
    t = np.arange(n) / SR
    ir = np.zeros((2, n))
    bantlar = [(30, 300, 1.0), (300, 1500, 0.85), (1500, 5000, 0.6 * (1 - karanlik) + 0.15), (5000, 14000, 0.35 * (1 - karanlik) + 0.05)]
    for lo, hi, uz in bantlar:
        sos = butter(2, [lo, hi], "bandpass", fs=SR, output="sos")
        g = sosfilt(sos, rng.standard_normal((2, n)), axis=-1)
        ir += g * np.exp(-t * 6.9 / (sn * uz))
    ir[:, : int(0.012 * SR)] *= np.linspace(0, 1, int(0.012 * SR))   # ön gecikme yumuşat
    return ir / np.abs(ir).max()


# ------------------------------------------------------------------ sesler

def testere(p, f, n_harm=24, faz=None):
    """bant sınırlı testere, döngüye oturmuş frekansla"""
    f = p.q(f)
    x = np.zeros(p.L)
    for k in range(1, n_harm + 1):
        if f * k > SR * 0.45:
            break
        x += np.sin(2 * np.pi * f * k * p.t + (faz or 0) * k) / k
    return x


def drone(p, f, seviye, parlaklik=700, devir=(1, 2, 3)):
    x = np.zeros(p.L)
    for i, d in enumerate([0.0, -0.6, 0.6]):
        x += testere(p, f + d / p.sure * 3, 18, faz=i * 1.3)
    karanlik = p.dairesel_filtre(butter(2, parlaklik * 0.45, fs=SR, output="sos"), x)
    parlak = p.dairesel_filtre(butter(2, parlaklik * 1.6, fs=SR, output="sos"), x)
    m = p.lfo(devir[0], 0.3) * 0.6 + p.lfo(devir[1], 2.1) * 0.4
    y = karanlik * (1 - m) + parlak * m
    return y * seviye * (0.75 + 0.25 * p.lfo(devir[2], 1.0))


def pad_akor(p, notalar, bas, uzun, seviye, parlaklik=1200, pan_gen=0.6):
    """ortası dolgun, yumuşak giren-çıkan akor; döngüye sarılır"""
    n = int(uzun * SR)
    t = np.arange(n) / SR
    zarf = np.sin(np.pi * np.clip(t / uzun, 0, 1)) ** 2
    for i, nt in enumerate(notalar):
        f = hz(nt) if isinstance(nt, str) else nt
        x = np.zeros(n)
        for d in (-0.13, 0.0, 0.11):
            ff = f * (1 + d / 100)
            for k in range(1, 12):
                if ff * k > 9000:
                    break
                x += np.sin(2 * np.pi * ff * k * t + p.rng.uniform(0, 6.28)) / (k ** 1.15)
        sos = butter(2, parlaklik, fs=SR, output="sos")
        x = sosfilt(sos, x) * zarf * seviye / len(notalar)
        pan = (i / max(len(notalar) - 1, 1) - 0.5) * 2 * pan_gen
        p.ekle(x, bas, pan, kuru=0.55, yanki=0.9)


def can(p, f, bas, seviye, pan=0.0, uzun=4.0, oran=1.41, indeks=2.2):
    """FM çan: soğuk, metalik"""
    n = int(uzun * SR)
    t = np.arange(n) / SR
    env = np.exp(-t * 2.2) * (1 - np.exp(-t * 600))
    mod = np.sin(2 * np.pi * f * oran * t) * indeks * np.exp(-t * 3.0)
    x = np.sin(2 * np.pi * f * t + mod) * env
    x += 0.3 * np.sin(2 * np.pi * f * 2.76 * t) * np.exp(-t * 5)
    p.ekle(x * seviye, bas, pan, kuru=0.45, yanki=1.0)


def damla(p, f, bas, seviye, pan=0.0):
    """akortlu su damlası: hızlı yükselen sinüs"""
    n = int(0.16 * SR)
    t = np.arange(n) / SR
    fr = f * (1 + 0.9 * (1 - np.exp(-t * 55)))
    x = np.sin(2 * np.pi * np.cumsum(fr) / SR) * np.exp(-t * 32) * (1 - np.exp(-t * 3000))
    p.ekle(x * seviye, bas, pan, kuru=0.5, yanki=1.0)


def cekic(p, f, bas, seviye, pan=0.0, uzun=1.2):
    """Karplus-Strong tel/boru tıngırtısı"""
    n = int(uzun * SR)
    per = int(SR / f)
    tel = p.rng.uniform(-1, 1, per)
    x = np.zeros(n)
    for i in range(n):
        j = i % per
        x[i] = tel[j]
        tel[j] = 0.5 * (tel[j] + tel[(j + 1) % per]) * 0.996
    x = sosfilt(butter(2, f * 6, fs=SR, output="sos"), x)
    p.ekle(x * seviye, bas, pan, kuru=0.6, yanki=0.8)


def gurultu_kabarma(p, bas, uzun, lo, hi, seviye, pan=0.0, egri=2.0):
    n = int(uzun * SR)
    t = np.arange(n) / SR
    zarf = np.sin(np.pi * t / uzun) ** egri
    g = p.rng.standard_normal(n)
    g = sosfilt(butter(2, [lo, hi], "bandpass", fs=SR, output="sos"), g)
    p.ekle(g * zarf * seviye, bas, pan, kuru=0.6, yanki=0.7)


def nabiz(p, f, bas, seviye):
    n = int(0.9 * SR)
    t = np.arange(n) / SR
    fr = f * (1 + 1.5 * np.exp(-t * 30))
    x = np.sin(2 * np.pi * np.cumsum(fr) / SR) * np.exp(-t * 5.5) * (1 - np.exp(-t * 400))
    p.ekle(x * seviye, bas, 0.0, kuru=1.0, yanki=0.25)


def ugultu(p, temel, seviye):
    """elektrik şebeke uğultusu: temel + tek harmonikler, hafif dalgalanma"""
    f = p.q(temel)
    x = np.zeros(p.L)
    for k, a in [(1, 1.0), (2, 0.55), (3, 0.5), (4, 0.18), (5, 0.3), (7, 0.16), (9, 0.08)]:
        x += a * np.sin(2 * np.pi * f * k * p.t + k)
    return x * seviye * (0.8 + 0.2 * p.lfo(6, 0.4))


# ------------------------------------------------------------------ parçalar

def p_menu():
    p = Parca(64, 11)
    p.surekli(drone(p, hz("D1"), 0.55, 500, (1, 2, 4)), 0.8, 0.3)
    p.surekli(drone(p, hz("A1"), 0.25, 650, (2, 3, 1)), 0.7, 0.4)
    akorlar = [["D3", "F3", "A3", "E4"], ["Bb2", "D3", "F3", "A3"], ["G2", "Bb2", "D3", "A3"], ["A2", "D3", "E3", "G3"]]
    for i, a in enumerate(akorlar):
        pad_akor(p, a, i * 16 - 4, 24, 0.5, 900)
    olcek = ["D5", "F5", "A5", "C6", "E5", "G5"]
    zaman = 1.5
    while zaman < 62:
        can(p, hz(olcek[p.rng.integers(len(olcek))]) * 0.5, zaman, 0.16, p.rng.uniform(-0.7, 0.7), 5.0)
        zaman += p.rng.uniform(3.0, 6.5)
    for b in (8, 40):
        gurultu_kabarma(p, b, 14, 200, 900, 0.05, p.rng.uniform(-0.5, 0.5))
    return p.bitir(6.5, 0.65, -21)


def p_bolum1():
    p = Parca(96, 23)
    p.surekli(drone(p, hz("A0"), 0.6, 380, (1, 3, 2)), 0.85, 0.25)
    p.surekli(drone(p, hz("E1"), 0.22, 520, (2, 1, 3)), 0.7, 0.4)
    akorlar = [["A2", "C3", "E3", "B3"], ["F2", "A2", "C3", "E3"], ["D2", "F2", "A2", "C3"], ["E2", "G#2", "B2", "F3"]]
    for i, a in enumerate(akorlar):
        pad_akor(p, a, i * 24 - 5, 34, 0.42, 700)
    olcek = ["A5", "C6", "D6", "E6", "G6", "A6"]
    z = 0.7
    while z < 95:
        damla(p, hz(olcek[p.rng.integers(len(olcek))]) * 0.5, z, 0.13, p.rng.uniform(-0.85, 0.85))
        z += p.rng.exponential(1.6) + 0.35
    # paslı boru tıngırtıları, çok seyrek
    for b in (13.0, 37.5, 61.0, 83.0):
        cekic(p, hz(["A2", "E2", "C3", "B1"][int(b) % 4]), b, 0.22, p.rng.uniform(-0.6, 0.6), 2.0)
    # uzaktan kalp atışı gibi gümleme
    for b in np.arange(0, 96, 12.0):
        nabiz(p, 46, b + 0.0, 0.35)
        nabiz(p, 46, b + 0.42, 0.22)
    for b in (20, 68):
        gurultu_kabarma(p, b, 16, 120, 420, 0.07)
    return p.bitir(5.5, 0.75, -21)


def p_bolum2():
    p = Parca(96, 37)
    p.surekli(ugultu(p, hz("G1"), 0.08), 0.8, 0.2)
    p.surekli(drone(p, hz("G0"), 0.5, 330, (1, 2, 3)), 0.85, 0.2)
    p.surekli(drone(p, hz("D1"), 0.2, 600, (3, 1, 2)), 0.7, 0.4)
    akorlar = [["G2", "Bb2", "D3", "A3"], ["Eb2", "G2", "Bb2", "D3"], ["C2", "Eb2", "G2", "Bb2"], ["D2", "F#2", "A2", "C3"]]
    for i, a in enumerate(akorlar):
        pad_akor(p, a, i * 24 - 5, 34, 0.38, 800)
    # sabit nabız: metro rayı gibi
    for b in np.arange(0, 96, 2.0):
        nabiz(p, 41, b, 0.32 if int(b) % 8 == 0 else 0.2)
    # ostinato: ortada yükselir, sonda söner (döngü başı/sonu sessiz)
    seri = ["G3", "Bb3", "D4", "F#4", "D4", "Bb3"]
    for i, b in enumerate(np.arange(16, 80, 0.5)):
        yog = np.sin(np.pi * (b - 16) / 64) ** 1.5
        if p.rng.random() < 0.85:
            cekic(p, hz(seri[i % len(seri)]), b, 0.09 * yog, (-0.4, 0.4)[i % 2], 0.9)
    # elektrik kıpırtısı
    for _ in range(40):
        gurultu_kabarma(p, p.rng.uniform(0, 96), p.rng.uniform(0.05, 0.25), 3000, 9000, 0.035, p.rng.uniform(-0.9, 0.9), 0.5)
    # uzaktan geçen tren
    gurultu_kabarma(p, 38, 12, 40, 160, 0.22, -0.3, 1.5)
    gurultu_kabarma(p, 39, 10, 300, 1200, 0.05, 0.3, 2.0)
    return p.bitir(4.5, 0.7, -21)


def p_bolum3():
    """döküm fabrikası: ağır, örs vuruşları, sıcak buhar"""
    p = Parca(96, 41)
    p.surekli(drone(p, hz("C1"), 0.6, 360, (1, 2, 3)), 0.85, 0.25)
    p.surekli(drone(p, hz("G1"), 0.22, 520, (3, 1, 2)), 0.7, 0.4)
    akorlar = [["C3", "Eb3", "G3", "D4"], ["Ab2", "C3", "Eb3", "G3"], ["F2", "Ab2", "C3", "Eb3"], ["G2", "B2", "D3", "Ab3"]]
    for i, a in enumerate(akorlar):
        pad_akor(p, a, i * 24 - 5, 34, 0.36, 650)
    # örs: her 4 sn ağır metal vuruş, arada hafif yankılı çınlama
    for b in np.arange(0, 96, 4.0):
        nabiz(p, 38, b, 0.42)
        can(p, hz("C3"), b + 0.01, 0.07, -0.2, 2.5, oran=3.51, indeks=3.5)
    for b in np.arange(2, 96, 8.0):
        can(p, hz("G3"), b, 0.05, 0.4, 2.0, oran=2.76, indeks=2.0)
    # uzak zincir / makine tıngırtısı
    z = 3.0
    while z < 94:
        cekic(p, hz(["C4", "Eb4", "G4", "Bb4"][p.rng.integers(4)]), z, 0.05, p.rng.uniform(-0.8, 0.8), 0.7)
        z += p.rng.uniform(2.5, 6.0)
    for b in (10, 34, 58, 82):
        gurultu_kabarma(p, b, 5, 1500, 6000, 0.035, p.rng.uniform(-0.6, 0.6), 1.2)
    return p.bitir(5.0, 0.7, -21)


def p_bolum4():
    """fırtınalı çatılar: gergin, açık, rüzgârlı"""
    p = Parca(96, 53)
    p.surekli(drone(p, hz("E1"), 0.5, 420, (1, 3, 2)), 0.85, 0.25)
    p.surekli(drone(p, hz("B1"), 0.2, 700, (2, 1, 4)), 0.7, 0.45)
    akorlar = [["E3", "G3", "B3", "F#4"], ["C3", "E3", "G3", "B3"], ["A2", "C3", "E3", "G3"], ["B2", "D#3", "F#3", "C4"]]
    for i, a in enumerate(akorlar):
        pad_akor(p, a, i * 24 - 5, 34, 0.42, 1100)
    # titrek yüksek tel: tremolo
    tr = np.zeros(p.L)
    for nt, a in (("B4", 0.5), ("E5", 0.35)):
        tr += a * np.sin(2 * np.pi * p.q(hz(nt)) * p.t)
    tr *= (0.5 + 0.5 * np.sin(2 * np.pi * p.q(7.0) * p.t)) * (p.lfo(2, 0.5) ** 2)
    p.surekli(tr * 0.035, 0.6, 0.9)
    # hızlı kalp atışı, ortada yoğunlaşır
    for b in np.arange(0, 96, 1.5):
        yog = 0.4 + 0.6 * np.sin(np.pi * b / 96) ** 2
        nabiz(p, 44, b, 0.26 * yog)
    olcek = ["E5", "G5", "B5", "D6", "F#5"]
    z = 2.0
    while z < 94:
        can(p, hz(olcek[p.rng.integers(len(olcek))]) * 0.5, z, 0.11, p.rng.uniform(-0.8, 0.8), 4.0)
        z += p.rng.uniform(4.0, 9.0)
    for b in (6, 30, 54, 78):
        gurultu_kabarma(p, b, 12, 250, 1400, 0.06, p.rng.uniform(-0.7, 0.7), 1.5)
    return p.bitir(6.0, 0.55, -21)








def p_bolum5():
    """deniz feneri, son bölüm: geniş, yavaş, umutla karışık hüzün; fener dönüşü gibi döngü"""
    p = Parca(96, 71)
    p.surekli(drone(p, hz("D1"), 0.5, 450, (1, 2, 3)), 0.85, 0.3)
    p.surekli(drone(p, hz("A1"), 0.22, 800, (2, 3, 1)), 0.7, 0.5)
    akorlar = [["D3", "F#3", "A3", "E4"], ["B2", "D3", "F#3", "A3"], ["G2", "B2", "D3", "F#3"], ["A2", "C#3", "E3", "G3"]]
    for i, a in enumerate(akorlar):
        pad_akor(p, a, i * 24 - 5, 34, 0.45, 1300)
    # fener: 12 sn'de bir dönen ışık gibi yükselip sönen yüksek ses
    for b in np.arange(0, 96, 12.0):
        gurultu_kabarma(p, b, 6, 2500, 7000, 0.02, 0.0, 2.0)
        can(p, hz("A5") * 0.5, b + 3.0, 0.1, 0.5, 6.0, oran=2.0, indeks=1.2)
    # sakin melodi: çanlar
    seri = ["F#5", "E5", "D5", "A4", "B4", "D5", "E5", "A4"]
    for i, b in enumerate(np.arange(6, 90, 10.5)):
        can(p, hz(seri[i % len(seri)]) * 0.5, b, 0.13, (-0.5, 0.5)[i % 2], 5.0, oran=1.0, indeks=0.8)
    # uzaktan sis düdüğü
    for b in (20, 68):
        n = int(5 * SR); t = np.arange(n) / SR
        x = (np.sin(2 * np.pi * 73.4 * t) + 0.5 * np.sin(2 * np.pi * 146.8 * t) + 0.25 * np.sin(2 * np.pi * 220.2 * t))
        x *= np.sin(np.pi * t / 5) ** 2
        p.ekle(x * 0.12, b, -0.4, kuru=0.3, yanki=1.0)
    return p.bitir(7.0, 0.6, -21)



def kaydet(ad, x, klasor, q=5):
    os.makedirs(klasor, exist_ok=True)
    x = np.atleast_2d(x)
    if x.shape[0] == 1:
        x = np.vstack([x, x])
    with tempfile.TemporaryDirectory() as d:
        w = os.path.join(d, "a.wav")
        wavfile.write(w, SR, (np.clip(x.T, -1, 1) * 32767).astype(np.int16))
        hedef = os.path.join(klasor, ad + ".ogg")
        subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", w, "-c:a", "libvorbis", "-q:a", str(q), hedef], check=True)
    print("yazildi", os.path.relpath(hedef, KOK), f"{x.shape[1] / SR:.1f} sn")






def hepsi(sec=None):
    isler = {
        "menu": lambda: kaydet("menu", __import__("beste_menu").p_menu(), MUZIK),   # eski p_menu yerine "Renk Kutusu" valsi
        "level_01": lambda: kaydet("level_01", p_bolum1(), MUZIK),
        "level_02": lambda: kaydet("level_02", p_bolum2(), MUZIK),
        "level_03": lambda: kaydet("level_03", p_bolum3(), MUZIK),
        "level_04": lambda: kaydet("level_04", p_bolum4(), MUZIK),
        "level_05": lambda: kaydet("level_05", p_bolum5(), MUZIK),
    }
    for ad, f in isler.items():
        if sec is None or ad in sec:
            f()


if __name__ == "__main__":
    hepsi(sys.argv[1:] or None)
