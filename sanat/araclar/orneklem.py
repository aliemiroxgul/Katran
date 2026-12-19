"""Katran: gerçek orkestra örnekleriyle çalıcı (VSCO 2 Community Edition, CC0).

Örnekler repoya girmez: D:\\Katran_ses_kutuphane\\vsco altında mono OGG (KATRAN_SES_KUTUPHANE ortam
değişkeniyle değiştirilebilir; indirme: orneklem_indir.py). Yalnız üretilen müzik dosyaları
oyuna girer.

  cal(p, "cello", "D3", bas, sure, seviye, pan)   en yakın örneği perde kaydırarak çalar
  Uzun notada örneğin ortası çapraz geçişle döngülenir; bırakışta sönümlenir.

Perde: dosya adındaki nota VSCO'da Yamaha düzenindedir (orta Do = C3), bilimsel düzene +1 oktav.
Adında nota olmayanlarda (piyano, timpani) perde örnekten ölçülür. Ölçümler dizin.json'da saklanır.
"""
import json, os, re, subprocess
import numpy as np
from scipy.signal import butter, sosfilt

from ses_uret import SR, hz

KUTUP = os.environ.get("KATRAN_SES_KUTUPHANE", r"D:\Katran_ses_kutuphane\vsco")
CALGI = {   # ad -> (klasör, perdeli mi)
    "kontrbas": ("Strings/Solo Contrabass/SusVib", True),
    "kontrbas_trem": ("Strings/Solo Contrabass/Trem", True),
    "cello": ("Strings/Cello Section/susvib", True),
    "cello_trem": ("Strings/Cello Section/trem", True),
    "cello_spic": ("Strings/Cello Section/spic", True),
    "cello_pizz": ("Strings/Cello Section/pizzT", True),
    "viyola": ("Strings/Viola Section/susvib", True),
    "viyola_trem": ("Strings/Viola Section/trem", True),
    "keman": ("Strings/Violin Section/susVib", True),
    "keman_trem": ("Strings/Violin Section/Trem", True),
    "keman_spic": ("Strings/Violin Section/Spic", True),
    "arp": ("Strings/Harp", True),
    "korno": ("Brass/F Horn/sus", True),
    "trombon": ("Brass/Tenor Trombone/sus", True),
    "tuba": ("Brass/Tuba/sus", True),
    "timpani": ("Percussion/Timpani", True),
    "timpani_rulo": ("Percussion/Timpani/Rolls", False),
    "davul": ("VSCO 1 Percussion/drums/bass", False),
}
NOTA = re.compile(r"(?<![A-Za-z])([A-G])(#|b)?(-?\d)(?!\d)")
_onbellek: dict = {}
_dizin: dict | None = None


def _oku(yol):
    if yol not in _onbellek:
        ham = subprocess.run(["ffmpeg", "-v", "error", "-i", yol, "-f", "f32le", "-ac", "1", "-ar", str(SR), "-"],
                             capture_output=True, check=True).stdout
        x = np.frombuffer(ham, dtype=np.float32).astype(np.float64)
        # baştaki sessizliği at
        bas = np.argmax(np.abs(x) > 0.003 * np.abs(x).max())
        _onbellek[yol] = x[max(bas - 32, 0):]
    return _onbellek[yol]


def _perde_olc(x):
    seg = x[int(0.15 * SR):int(0.15 * SR) + 16384]
    if len(seg) < 4096:
        seg = x[:16384]
    seg = seg * np.hanning(len(seg))
    S = np.abs(np.fft.rfft(seg, 65536))
    f = np.fft.rfftfreq(65536, 1 / SR)
    hps = S.copy()
    for k in (2, 3):
        hps[: len(S) // k] *= S[::k][: len(S) // k]
    alt = (f > 30) & (f < 2000)
    return float(f[alt][np.argmax(hps[alt])])


def _dizin_yukle():
    global _dizin
    if _dizin is not None:
        return _dizin
    yol = os.path.join(KUTUP, "dizin.json")
    _dizin = json.load(open(yol, encoding="utf-8")) if os.path.exists(yol) else {}
    degisti = False
    for ad, (klas, perdeli) in CALGI.items():
        if ad in _dizin:
            continue
        liste = []
        tam = os.path.join(KUTUP, klas)
        for d in sorted(os.listdir(tam)) if os.path.isdir(tam) else []:
            if not d.endswith(".ogg"):
                continue
            f = None
            if perdeli:
                m = NOTA.search(d)
                if m and ad != "timpani":
                    n = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}[m.group(1)] + {"#": 1, "b": -1, None: 0}[m.group(2)]
                    # VSCO çoğunlukla Yamaha düzeni (C3 = 60); arp bilimsel düzende (C4 = 60)
                    midi = n + 12 * (int(m.group(3)) + (1 if ad == "arp" else 2))
                    f = 440.0 * 2 ** ((midi - 69) / 12)
                else:
                    f = _perde_olc(_oku(os.path.join(tam, d)))
            liste.append([d, f])
        _dizin[ad] = liste
        degisti = True
    if degisti:
        json.dump(_dizin, open(yol, "w", encoding="utf-8"), ensure_ascii=False, indent=0)
    return _dizin


def _stereo(x, pan):
    return np.stack([x * np.cos((pan + 1) * np.pi / 4), x * np.sin((pan + 1) * np.pi / 4)]) * 1.414


def ornek(calgi, f=None, rng=None, cesit=1):
    """(dalga, oran): istenen frekansa en yakın örnek ve perde kaydırma oranı.
    cesit>1: en yakın 'cesit' örnekten rastgele biri (aynı notanın makineli tüfek gibi tekrarını kırar)"""
    liste = _dizin_yukle()[calgi]
    klas = CALGI[calgi][0]
    if f is None or liste[0][1] is None:
        d = liste[rng.integers(len(liste))][0] if rng is not None else liste[0][0]
        return _oku(os.path.join(KUTUP, klas, d)), 1.0
    sira = sorted(liste, key=lambda e: abs(np.log2(f / e[1])))
    sira = [e for e in sira[:cesit] if abs(np.log2(f / e[1])) < 0.5] or sira[:1]
    d, f0 = sira[rng.integers(len(sira))] if (rng is not None and len(sira) > 1) else sira[0]
    return _oku(os.path.join(KUTUP, klas, d)), f / f0


def _uzat(xs, n, rng, tane=1.4):
    """örnek kısa kalırsa: baş kısmı aynen, sonra örneğin gövdesinden rastgele seçilen, eşit güçlü
    pencerelerle üst üste binen tanelerle sürdür (tıkırtısız, hafif canlı uzun nota)"""
    if len(xs) >= n:
        return xs[:n].copy()
    G = int(tane * SR)
    H = G // 2
    bas = int(len(xs) * 0.45)
    if bas < G:
        return np.pad(xs, (0, n - len(xs)))
    y = np.zeros(n + G)
    w = np.sin(np.pi * np.arange(G) / G)                       # eşit güç: sin
    kafa = xs[:bas].copy()
    kafa[bas - H:] *= np.cos(np.pi / 2 * np.arange(H) / H)
    y[:bas] += kafa
    lo, hi = int(len(xs) * 0.3), int(len(xs) * 0.85) - G
    k = bas - H
    while k < n:
        s0 = rng.integers(lo, max(hi, lo + 1))
        y[k:k + G] += xs[s0:s0 + G] * w
        k += H
    return y[:n]


def cal(p, calgi, nota, bas, sure, seviye, pan=0.0, kuru=0.6, yanki=0.9, atak=0.0, birak=0.5, cesit=1, parlak=None):
    """örneği çalar. nota: 'D3' ya da Hz ya da None (perdesiz). parlak: Hz, alçak geçiren (şiddet hissi)"""
    f = None if nota is None else (hz(nota) if isinstance(nota, str) else float(nota))
    x, oran = ornek(calgi, f, p.rng, cesit)
    n = int((sure + birak) * SR)
    m = int(len(x) / oran) - 2
    xs = np.interp(np.arange(m) * oran, np.arange(len(x)), x)
    y = _uzat(xs, n, p.rng)
    t = np.arange(n) / SR
    z = np.ones(n)
    if atak > 0:
        u = np.clip(t / atak, 0, 1)
        z *= u * u * (3 - 2 * u)
    z *= np.exp(-np.maximum(t - sure, 0) / max(birak, 1e-3) * 4.0)
    z[-int(0.01 * SR):] *= np.linspace(1, 0, int(0.01 * SR))
    y = y * z
    if parlak:
        y = sosfilt(butter(2, min(parlak, SR * 0.45), fs=SR, output="sos"), y)
    p.ekle(_stereo(y, pan) * seviye, bas, 0.0, kuru=kuru, yanki=yanki)


def akor(p, calgi, notalar, bas, sure, seviye, gen=0.7, **kw):
    for i, nt in enumerate(notalar):
        cal(p, calgi, nt, bas + p.rng.uniform(0, 0.03), sure, seviye / np.sqrt(len(notalar)),
            pan=(i / max(len(notalar) - 1, 1) - 0.5) * gen, **kw)


def yaylilar(p, notalar, bas, sure, seviye, teknik="", **kw):
    """notayı aralığına göre kontrbas / cello / viyola / keman grubuna verir. teknik: '' | '_trem' | '_spic'"""
    for i, nt in enumerate(notalar):
        f = hz(nt) if isinstance(nt, str) else nt
        if f < 98:
            c = "kontrbas"
        elif f < 196:
            c = "cello"
        elif f < 392:
            c = "viyola"
        else:
            c = "keman"
        ad = c + teknik
        if ad not in CALGI:
            ad = c
        cal(p, ad, f, bas + p.rng.uniform(0, 0.03), sure, seviye / np.sqrt(len(notalar)),
            pan=(i / max(len(notalar) - 1, 1) - 0.5) * 0.9, **kw)
