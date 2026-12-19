"""Katran: sentez orkestra (korku dili). Örnek/soundfont yok; her çalgı numpy ile üretilir.

Bütün çalgılar ses_uret.Parca'ya yazar (döngüye sarılır). Ortak fikir: tek ses yerine TOPLULUK.
Bir yaylı notası 6-10 ayrı "çalgıcıdan" oluşur: her biri biraz akortsuz, kendi vibratosu ve kendi
başlama anıyla; gövde rezonansları süzgeçle verilir. Korkuda yaylı kümeleri, sul ponticello ve
glissando sentetikliği en iyi örten dokudur.

  yayli(...)      topluluk yaylılar: legato, tremolo, ponticello (camsı), flautando (havalı), glissando
  pizz(...)       pizzicato / col legno (tahta vuruş)
  bakir(...)      kornolar / tromboncular: yumuşak şişme ya da sforzando "braam"
  koro(...)       sözsüz koro (a / o / u), nefesli
  timpani(...)    timpani vuruşu ya da rulosu
  taiko(...)      büyük davul
  kutu(...)       müzik kutusu (isteğe bağlı bozuk akort ve yavaşlayan yay)
  piyano_dip(...) piyanonun dibinde küme vuruşu
  ciglik(...)     yüksek yaylılardan rastgele kayan küme (korku vurgusu)
  braam(...)      bakır + alt bas + gürültü darbesi
"""
import numpy as np
from scipy.signal import butter, sosfilt

from ses_uret import SR, hz

GOVDE = {   # gövde rezonansları (Hz, kazanç): viyolin ailesi kabaca
    "viyolin": [(290, 0.5), (480, 0.6), (1150, 0.4), (2900, 0.35)],
    "viyola": [(230, 0.55), (420, 0.5), (1000, 0.4), (2400, 0.3)],
    "cello": [(110, 0.4), (220, 0.6), (600, 0.45), (1600, 0.25)],
    "kontrbas": [(70, 0.5), (140, 0.5), (380, 0.35), (900, 0.2)],
}
SESLI = {"a": [(750, 1.0, 90), (1150, 0.6, 110), (2800, 0.25, 170)],
         "o": [(450, 1.0, 70), (800, 0.55, 90), (2700, 0.18, 160)],
         "u": [(320, 1.0, 60), (720, 0.35, 80), (2600, 0.1, 150)]}


def _lp(x, f, o=2):
    return sosfilt(butter(o, min(f, SR * 0.45), fs=SR, output="sos"), x, axis=-1)


def _hp(x, f, o=2):
    return sosfilt(butter(o, f, "highpass", fs=SR, output="sos"), x, axis=-1)


def _bp(x, lo, hi, o=2):
    return sosfilt(butter(o, [lo, min(hi, SR * 0.45)], "bandpass", fs=SR, output="sos"), x, axis=-1)


def _govde(x, ad):
    y = x * 0.55
    for f, g in GOVDE[ad]:
        y += _bp(x, f * 0.8, f * 1.25) * g
    return y


def _stereo(x, pan):
    sol = np.cos((pan + 1) * np.pi / 4)
    sag = np.sin((pan + 1) * np.pi / 4)
    return np.stack([x * sol, x * sag]) * 1.414


def _f(nota):
    return hz(nota) if isinstance(nota, str) else float(nota)


def _zarf(n, atak, sure, birak):
    t = np.arange(n) / SR
    a = np.clip(t / max(atak, 1e-3), 0, 1)
    a = a * a * (3 - 2 * a)
    r = np.exp(-np.maximum(t - sure, 0) / max(birak, 1e-3) * 3.0)
    return a * r


def yayli(p, nota, bas, sure, seviye, pan=0.0, aile="viyolin", teknik="legato", ses=6, kayma=0.0,
          atak=None, birak=0.6, genis=0.6, kuru=0.55, yanki=1.0, parlak=1.0):
    """topluluk yaylı. teknik: legato | tremolo | ponticello | flautando | spiccato.
    kayma: notanın sonuna dek yarım ses cinsinden glissando (eksi aşağı)."""
    f0 = _f(nota)
    atak = atak if atak is not None else {"legato": 0.25, "tremolo": 0.08, "ponticello": 0.35, "flautando": 0.4, "spiccato": 0.006}[teknik]
    if teknik == "spiccato":
        sure, birak = min(sure, 0.09), 0.12
    n = int((sure + birak * 1.5 + 0.05) * SR)
    t = np.arange(n) / SR
    out = np.zeros((2, n))
    tavan = {"legato": 6500, "tremolo": 7000, "ponticello": 11000, "flautando": 3000, "spiccato": 6000}[teknik] * parlak
    egim = {"legato": 1.05, "tremolo": 1.0, "ponticello": 0.65, "flautando": 2.2, "spiccato": 1.0}[teknik]
    kay = 2 ** (kayma / 12 * np.clip(t / max(sure, 0.01), 0, 1) ** 1.6) if kayma else 1.0
    for v in range(ses):
        sap = p.rng.normal(0, 6.0) / 1200.0          # sent cinsinden akortsuzluk
        vr = p.rng.uniform(4.6, 6.0)
        vd = (0.0035 if teknik in ("legato", "tremolo") else 0.0015) * p.rng.uniform(0.6, 1.2)
        vib = 1 + vd * np.sin(2 * np.pi * vr * t + p.rng.uniform(0, 6.28)) * np.clip((t - 0.25) / 0.5, 0, 1)
        ff = f0 * (2 ** sap) * vib * kay
        faz = 2 * np.pi * np.cumsum(ff) / SR + p.rng.uniform(0, 6.28)
        x = np.zeros(n)
        kmax = int(min(28, tavan / f0))
        for k in range(1, max(kmax, 1) + 1):
            x += np.sin(k * faz) / (k ** egim)
        gec = int(abs(p.rng.normal(0, 0.012)) * SR)   # çalgıcılar aynı anda başlamaz
        x = np.roll(x, gec)
        x[:gec] = 0
        z = _zarf(n, atak * p.rng.uniform(0.8, 1.3), sure, birak)
        if teknik == "tremolo":
            tr = p.rng.uniform(11, 15)
            z = z * (0.55 + 0.45 * np.abs(np.sin(np.pi * tr * t + p.rng.uniform(0, 3))))
        if teknik == "spiccato":
            z = z * np.exp(-t * 18)
        out += _stereo(x * z, pan + (v / max(ses - 1, 1) - 0.5) * genis)
    # yay gürültüsü (ponticello'da daha çok)
    gurultu = _bp(p.rng.standard_normal(n), f0 * 2, min(f0 * 12, 12000)) * (0.25 if teknik == "ponticello" else 0.06)
    out += _stereo(gurultu * _zarf(n, atak, sure, birak), pan)
    out = _govde(out, aile)
    out = _lp(out, tavan)
    if aile in ("viyolin", "viyola"):
        out = _hp(out, 160)
    p.ekle(out * seviye / np.sqrt(ses) * 0.5, bas, 0.0, kuru=kuru, yanki=yanki)


def aile_sec(f):
    return "kontrbas" if f < 90 else ("cello" if f < 180 else ("viyola" if f < 330 else "viyolin"))


def akor_yayli(p, notalar, bas, sure, seviye, **kw):
    """her notayı kendi aralığına uygun yaylı grubuna verir, sahnede soldan sağa dizer"""
    for i, nt in enumerate(notalar):
        yayli(p, nt, bas, sure, seviye / np.sqrt(len(notalar)), pan=(i / max(len(notalar) - 1, 1) - 0.5) * 0.9,
              aile=aile_sec(_f(nt)), **kw)


def pizz(p, nota, bas, seviye, pan=0.0, legno=False):
    f = _f(nota)
    n = int(1.4 * SR)
    t = np.arange(n) / SR
    x = np.zeros(n)
    for k in range(1, int(min(30, 6000 / f)) + 1):
        x += np.sin(2 * np.pi * f * k * t * (1 + 0.0003 * k)) * np.exp(-t * (3.0 + 2.2 * k)) / k
    if legno:
        x = x * 0.4 + _bp(p.rng.standard_normal(n), 800, 4000) * np.exp(-t * 90) * 0.8
    x *= 1 - np.exp(-t / 0.0015)
    aile = "cello" if f < 200 else "viyolin"
    p.ekle(_govde(_stereo(x, pan), aile) * seviye, bas, 0.0, kuru=0.7, yanki=0.7)


def bakir(p, nota, bas, sure, seviye, pan=0.0, sforzando=False, ses=4, kuru=0.45, yanki=1.0, atak=None):
    """kornolar / tromboncular: parlaklık şiddetle artar; sforzando = sert atak, hızlı sönüp yeniden şişme"""
    f0 = _f(nota)
    atak = atak if atak is not None else (0.02 if sforzando else 0.5)
    n = int((sure + 1.2) * SR)
    t = np.arange(n) / SR
    z = _zarf(n, atak, sure, 0.5)
    if sforzando:
        z = z * (0.35 + 0.65 * np.exp(-t * 6)) + 0.3 * z * np.clip((t - 0.4) / max(sure - 0.4, 0.1), 0, 1)
    out = np.zeros((2, n))
    for v in range(ses):
        ff = f0 * 2 ** (p.rng.normal(0, 4.0) / 1200) * (1 + 0.002 * np.sin(2 * np.pi * 4.8 * t + v))
        faz = 2 * np.pi * np.cumsum(ff) / SR + p.rng.uniform(0, 6.28)
        x = np.zeros(n)
        for k in range(1, int(min(30, 5000 / f0)) + 1):
            x += np.sin(k * faz) / k
        out += _stereo(x, pan + (v / max(ses - 1, 1) - 0.5) * 0.4)
    # şiddete bağlı parlaklık: kapalı ve açık süzgeç arası
    kapali, acik = _lp(out, f0 * 2.2), _lp(out, f0 * (9 if sforzando else 6))
    y = (kapali * (1 - z) + acik * z) * z
    if sforzando:
        y = np.tanh(y * 1.8) / 1.8
    p.ekle(_hp(y, 45) * seviye / np.sqrt(ses) * 0.55, bas, 0.0, kuru=kuru, yanki=yanki)


def koro(p, nota, bas, sure, seviye, pan=0.0, sesli="u", ses=8, kuru=0.35, yanki=1.2, atak=0.8):
    f0 = _f(nota)
    n = int((sure + 2.0) * SR)
    t = np.arange(n) / SR
    kaynak = np.zeros((2, n))
    for v in range(ses):
        ff = f0 * 2 ** (p.rng.normal(0, 9.0) / 1200) * (1 + 0.004 * np.sin(2 * np.pi * p.rng.uniform(4.5, 5.8) * t + v))
        faz = 2 * np.pi * np.cumsum(ff) / SR + p.rng.uniform(0, 6.28)
        x = np.zeros(n)
        for k in range(1, int(min(40, 5500 / f0)) + 1):
            x += np.sin(k * faz) / k
        kaynak += _stereo(x, pan + (v / max(ses - 1, 1) - 0.5) * 0.8)
    kaynak += _stereo(p.rng.standard_normal(n) * 0.25, pan)    # nefes
    y = np.zeros_like(kaynak)
    for fr, g, bw in SESLI[sesli]:
        y += _bp(kaynak, fr - bw, fr + bw) * g
    y *= _zarf(n, atak, sure, 1.2)
    p.ekle(y * seviye / np.sqrt(ses) * 1.6, bas, 0.0, kuru=kuru, yanki=yanki)


def timpani(p, nota, bas, seviye, pan=0.0, rulo=0.0):
    f = _f(nota)
    def vurus(sev, uz=3.0):
        n = int(uz * SR)
        t = np.arange(n) / SR
        fr = f * (1 + 0.08 * np.exp(-t * 20))
        x = np.sin(2 * np.pi * np.cumsum(fr) / SR) * np.exp(-t * 1.6)
        x += 0.5 * np.sin(2 * np.pi * np.cumsum(fr * 1.5) / SR) * np.exp(-t * 2.5)
        x += 0.25 * np.sin(2 * np.pi * np.cumsum(fr * 1.99) / SR) * np.exp(-t * 3.5)
        x += _bp(p.rng.standard_normal(n), 100, 900) * np.exp(-t * 40) * 0.6
        return x * sev
    if rulo > 0:
        n_v = int(rulo * 14)
        for i in range(n_v):
            u = i / max(n_v - 1, 1)
            p.ekle(_stereo(vurus(0.3 + 0.7 * u * u, 1.2), pan) * seviye * 0.5, bas + i / 14 + p.rng.uniform(-0.005, 0.005), 0.0, kuru=0.7, yanki=0.8)
    else:
        p.ekle(_stereo(vurus(1.0), pan) * seviye, bas, 0.0, kuru=0.7, yanki=0.8)


def taiko(p, bas, seviye, pan=0.0, perde=55.0):
    n = int(2.2 * SR)
    t = np.arange(n) / SR
    fr = perde * (1 + 1.2 * np.exp(-t * 30))
    x = np.sin(2 * np.pi * np.cumsum(fr) / SR) * np.exp(-t * 3.2)
    x += _lp(p.rng.standard_normal(n), 400) * np.exp(-t * 14) * 0.8
    x += _bp(p.rng.standard_normal(n), 1500, 5000) * np.exp(-t * 120) * 0.25
    p.ekle(_stereo(np.tanh(x * 1.5), pan) * seviye, bas, 0.0, kuru=0.75, yanki=0.9)


def kutu(p, nota, bas, seviye, pan=0.0, oktav=1.0, bozuk=0.0):
    """müzik kutusu; bozuk>0 akortu kaydırır, titreşimi açar (eskimiş, ürkütücü)"""
    f = _f(nota) * oktav * 2 ** (p.rng.normal(0, 18 * bozuk) / 1200)
    n = int(3.2 * SR)
    t = np.arange(n) / SR
    wob = 1 + bozuk * 0.006 * np.sin(2 * np.pi * 0.8 * t)
    fz = 2 * np.pi * np.cumsum(f * wob) / SR
    x = np.sin(fz) * np.exp(-t * 1.4) + 0.35 * np.sin(2 * fz) * np.exp(-t * 3.0)
    x += 0.22 * np.sin(5.4 * fz) * np.exp(-t * 6.0) + 0.12 * np.sin(8.9 * fz) * np.exp(-t * 11.0)
    x *= (1 - np.exp(-t / 0.002))
    x += _hp(p.rng.standard_normal(n), 4000) * np.exp(-t / 0.003) * 0.25
    p.ekle(_stereo(_lp(x, 10000), pan) * seviye, bas, 0.0, kuru=0.75, yanki=0.7)


def piyano_dip(p, notalar, bas, seviye, pan=-0.2):
    n = int(6 * SR)
    t = np.arange(n) / SR
    x = np.zeros(n)
    for nt in notalar:
        f = _f(nt)
        for k in range(1, 14):
            fk = f * k * (1 + 0.0006 * k * k)
            x += np.sin(2 * np.pi * fk * t + k) * np.exp(-t * (0.5 + 0.35 * k)) / k ** 1.1
    x += _lp(p.rng.standard_normal(n), 600) * np.exp(-t * 50) * 0.4
    x *= 1 - np.exp(-t / 0.003)
    p.ekle(_stereo(_lp(x, 2500), pan) * seviye / np.sqrt(len(notalar)), bas, 0.0, kuru=0.6, yanki=1.0)


def ciglik(p, bas, sure, seviye, merkez="E6", aralik=7, ses=6, yon=1.0):
    """yüksek ponticello yaylılardan dağınık kayan küme: her ses rastgele yöne kayar"""
    f0 = _f(merkez)
    for v in range(ses):
        nt = f0 * 2 ** (p.rng.uniform(-aralik, aralik) / 12)
        yayli(p, nt, bas + p.rng.uniform(0, 0.4), sure, seviye / np.sqrt(ses), pan=p.rng.uniform(-0.8, 0.8),
              aile="viyolin", teknik="ponticello", ses=2, kayma=yon * p.rng.uniform(1, 6), atak=0.3, birak=0.8)


def braam(p, bas, seviye, kok="D1"):
    bakir(p, kok, bas, 2.2, seviye, sforzando=True, ses=5)
    bakir(p, hz(kok) * 2, bas, 2.2, seviye * 0.7, sforzando=True, ses=4)
    bakir(p, hz(kok) * 3, bas, 2.0, seviye * 0.35, sforzando=True, ses=3)
    taiko(p, bas, seviye * 0.9, perde=48)
    n = int(2.5 * SR)
    t = np.arange(n) / SR
    g = _lp(p.rng.standard_normal(n), 300) * np.exp(-t * 2.5)
    p.ekle(_stereo(g, 0.0) * seviye * 0.3, bas, 0.0, kuru=0.6, yanki=1.0)


def nefes_dokusu(p, bas, sure, seviye, lo=200, hi=1200, pan=0.0):
    """uzaktan rüzgâr / nefes: süzgeçli gürültü kabarması"""
    n = int(sure * SR)
    t = np.arange(n) / SR
    z = np.sin(np.pi * t / sure) ** 2
    g = _bp(p.rng.standard_normal((2, n)), lo, hi)
    p.ekle(g * z * seviye, bas, pan, kuru=0.5, yanki=1.0)
