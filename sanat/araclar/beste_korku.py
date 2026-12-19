"""Katran: orkestral korku müzikleri (gerçek orkestra örnekleri + kusursuz döngü).

Dünya karardı: renkler çekildi, ışık tehlike. Bütün parçalar aynı dili konuşur:
  - zemin: kontrbas ve çellodan uzun, alttan alta kabaran notalar; üstünde yarım sesli sürtüşmeler
  - hava: yüksek keman tremolosu, çok kısık (korkunun "nefesi")
  - nabız: timpaninin kalp atışı
  - leitmotif: "Boya" motifi (Re minör: Re-Fa-Mi-Re-La). Menüde bozuk müzik kutusunda, çatışmada
    kornolarda, bölümlerde parça parça uzaktan duyulur
Çalgılar orneklem.py ile VSCO 2 CE (CC0) örneklerinden çalınır; müzik kutusu orkestra.py sentezidir.
Örnekler repoda yok (bkz. orneklem.py). Çıktı MP3, Godot'da döngüde çalar.

    python sanat/araclar/beste_korku.py              # hepsi
    python sanat/araclar/beste_korku.py menu catisma # seçilenler
"""
import os, sys
import numpy as np
from scipy.signal import butter, sosfilt

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from ses_uret import SR, MUZIK, Parca, hz, can, kaydet  # noqa: E402
import orneklem as o  # noqa: E402
import orkestra as k  # noqa: E402

# "Boya" motifi: (sekizlik, nota, sekizlik süre, vurgu); 4 ölçü, çağrı ve cevap
MOTIF = [
    [(0, "D5", 2, 1.0), (2, "F5", 1, 0.8), (3, "E5", 1, 0.7), (4, "D5", 1, 0.85), (6, "A4", 2, 0.9)],
    [(4, "Bb4", 2, 0.8), (6, "A4", 2, 0.65)],
    [(0, "G4", 1, 0.9), (2, "Bb4", 1, 0.8), (3, "D5", 1, 0.85), (4, "Eb5", 2, 1.0), (6, "D5", 2, 0.7)],
    [(0, "C#5", 2, 0.95), (2, "E5", 2, 0.85), (4, "G5", 2, 1.0), (6, "F5", 1, 0.7), (7, "E5", 1, 0.6)],
]
AKOR = [  # i - VI - iv - V, kararmış (eklenmiş sürtüşme sesleriyle)
    ("D", ["D2", "A2", "F3", "A3", "E4"]),
    ("Bb", ["Bb1", "F2", "D3", "A3", "C4"]),
    ("G", ["G1", "D2", "Bb2", "D3", "A3"]),
    ("A", ["A1", "E2", "C#3", "G3", "Bb3"]),
]


def f_(nota):
    return hz(nota) if isinstance(nota, str) else float(nota)


def ton(nota, yari):
    return f_(nota) * 2 ** (yari / 12)


# ------------------------------------------------------------------ ortak dokular

def _tepe(f0, db, q):
    """tepe/çukur EQ biquad (RBJ) -> sos"""
    A = 10 ** (db / 40)
    w = 2 * np.pi * f0 / SR
    al = np.sin(w) / (2 * q)
    b = [1 + al * A, -2 * np.cos(w), 1 - al * A]
    a = [1 + al / A, -2 * np.cos(w), 1 - al / A]
    return np.array([[*(np.array(b) / a[0]), 1.0, a[1] / a[0], a[2] / a[0]]])


def temizle(x, camur_db=-4.0, tiz_db=-2.5):
    """son karışım: 32 Hz altı kesilir, 300 Hz çamuru ve 3.5 kHz sertliği alınır. Döngü bozulmasın diye
    süzgeç iki kat uzunlukta çalıştırılır, ikinci yarı alınır."""
    sos = np.vstack([butter(2, 32, "highpass", fs=SR, output="sos"), _tepe(300, camur_db, 0.9), _tepe(3500, tiz_db, 1.0)])
    L = x.shape[-1]
    y = sosfilt(sos, np.concatenate([x, x], axis=-1), axis=-1)[..., L:]
    return y * (np.abs(x).max() / max(np.abs(y).max(), 1e-9))


def zemin(p, notalar, bas, sure, seviye, atak=3.0, parlak=2400):
    """aşağıdan kabaran yaylı kümesi. Uzun sürelerde tek düz nota yerine her ses kendi zamanında nefes
    alan, üst üste binen yay çekişlerine bölünür (örneğin doğal gövdesi kullanılır, duvar gibi durmaz)."""
    if sure <= 9.0:
        o.yaylilar(p, notalar, bas, sure, seviye, atak=atak, birak=2.5, kuru=0.45, yanki=1.1, parlak=parlak)
        return
    for nt in notalar:
        t = bas + p.rng.uniform(0, 1.5)
        ilk = True
        while t < bas + sure - 2.0:
            uz = p.rng.uniform(6.0, 8.5)
            v = seviye * p.rng.uniform(0.7, 1.0) * (0.85 if not ilk else 1.0)
            o.yaylilar(p, [nt], t, min(uz, bas + sure - t), v / np.sqrt(len(notalar)), atak=atak if ilk else p.rng.uniform(2.0, 3.5),
                       birak=3.0, kuru=0.45, yanki=1.1, parlak=parlak * p.rng.uniform(0.8, 1.1))
            t += uz - p.rng.uniform(2.5, 3.5)
            ilk = False


def hava(p, notalar, bas, sure, seviye, pan=0.0):
    """yüksek, kısık keman/viyola tremolosu"""
    for i, nt in enumerate(notalar):
        c = "keman_trem" if f_(nt) > 392 else "viyola_trem"
        o.cal(p, c, nt, bas + i * 0.4, sure, seviye / np.sqrt(len(notalar)), pan + (i - 0.5) * 0.6,
              atak=sure * 0.4, birak=2.0, kuru=0.35, yanki=1.2, parlak=3800)


def kalp(p, bas, seviye, nota="D2"):
    o.cal(p, "timpani", nota, bas, 1.6, seviye, -0.15, kuru=0.7, yanki=0.7, birak=0.6)
    o.cal(p, "timpani", nota, bas + 0.36, 1.6, seviye * 0.6, -0.15, kuru=0.7, yanki=0.7, birak=0.6)


def kutu_motif(p, bas, sekizlik, seviye, bozuk=0.7, oktav=1.0, olculer=range(4), pan=0.25):
    """müzik kutusunda Boya motifi; sekizlik: bir sekizliğin saniyesi (bir motif ölçüsü = 8 sekizlik)"""
    for i, ol in enumerate(olculer):
        for s, nt, sr, v in MOTIF[ol % 4]:
            gec = p.rng.uniform(-0.02, 0.035) * bozuk          # yay gevşemiş: notalar hafif geç düşer
            k.kutu(p, nt, bas + (i * 8 + s) * sekizlik + gec, seviye * v * p.rng.uniform(0.75, 1.05), pan, oktav=oktav, bozuk=bozuk)


def korno_motif(p, bas, sekizlik, seviye, olculer=range(4), oktav=-1, pan=-0.2, calgi="korno", katla=True):
    """kornolar legato söyler; altında viyolalar aynı ezgiyi yumuşakça katlar (bakırın çıplak kalmaması için)"""
    for i, ol in enumerate(olculer):
        for s, nt, sr, v in MOTIF[ol % 4]:
            b = bas + (i * 8 + s) * sekizlik + p.rng.uniform(-0.012, 0.012)
            v = v * p.rng.uniform(0.85, 1.05)
            o.cal(p, calgi, ton(nt, 12 * oktav), b, sr * sekizlik * 1.25, seviye * v, pan,
                  atak=0.12, birak=0.9, kuru=0.4, yanki=1.1, parlak=2600)
            if katla:
                o.cal(p, "viyola", ton(nt, 12 * oktav), b, sr * sekizlik * 1.25, seviye * v * 0.7, -pan,
                      atak=0.1, birak=0.8, kuru=0.45, yanki=1.0)


def uzak_can(p, nota, bas, seviye, pan=0.0):
    can(p, hz(nota), bas, seviye, pan, 6.0, oran=2.76, indeks=1.6)


# ------------------------------------------------------------------ menü: "Solgun Kutu"

def p_menu():
    """72 vuruş/dk, 3/4, 24 ölçü (60 sn). Bozuk müzik kutusu motifi söyler, altta karanlık yaylılar;
    3. bölümde kutu susar, kümeler ve kornolar kabarır, sonra kutu uzaktan geri gelir."""
    VUR = 60 / 72
    OL = VUR * 3
    p = Parca(OL * 24, 101)
    o.cal(p, "kontrbas", "D1", 0.0, OL * 24, 0.30, 0.0, atak=0.0, birak=0.1, kuru=0.5, yanki=0.6, parlak=500)
    for blok in range(6):                     # 4 ölçülük bloklar
        b0 = blok * 4 * OL
        for i in range(4):
            kok, nt = AKOR[i]
            sev = (0.55, 0.6, 0.62, 0.62, 0.65, 0.55)[blok]
            zemin(p, nt[1:], b0 + i * OL - 0.4, OL + 0.6, sev * p.rng.uniform(0.85, 1.0), atak=1.4, parlak=2000 if blok == 3 else 2600)
            # vals: harp kökte, pizz 2. ve 3. vuruşta
            o.cal(p, "arp", nt[0] if f_(nt[0]) > 50 else ton(nt[0], 12), b0 + i * OL, 3.0, 0.42, -0.35, birak=2.0, kuru=0.6)
            if blok not in (3,):
                for v in (1, 2):
                    o.cal(p, "cello_pizz", nt[2], b0 + i * OL + v * VUR, 0.6, 0.18, 0.3, birak=0.6, cesit=2)
        sekiz = OL * 4 / 32                       # motif dört ölçüye yayılır
        if blok == 0:
            kutu_motif(p, b0, sekiz, 0.16, bozuk=0.6)
        elif blok == 1:
            kutu_motif(p, b0, sekiz, 0.15, bozuk=0.8)
            kutu_motif(p, b0 + sekiz, sekiz, 0.07, bozuk=1.0, oktav=0.5, pan=-0.3)   # bir sekizlik geriden, oktav altta yankı
        elif blok == 2:
            kutu_motif(p, b0, sekiz, 0.13, bozuk=1.0)
            o.cal(p, "cello", "D3", b0 + 2 * OL, OL * 2, 0.3, -0.3, atak=1.0, birak=1.5)
        elif blok == 3:                           # karanlık doruk
            korno_motif(p, b0, sekiz, 0.3, olculer=(0, 2))
            o.cal(p, "tuba", "D1", b0, OL * 4, 0.45, 0.0, atak=2.0, birak=2.0)
            hava(p, ["D6", "Eb6"], b0, OL * 4, 0.35)
            kalp(p, b0, 0.5)
            kalp(p, b0 + 2 * OL, 0.4)
        elif blok == 4:
            o.cal(p, "cello", "A3", b0, OL * 1.5, 0.35, -0.3, atak=0.6, birak=1.5)
            o.cal(p, "cello", "Bb3", b0 + OL * 1.5, OL * 1.5, 0.35, -0.3, atak=0.4, birak=1.5)
            o.cal(p, "cello", "A3", b0 + OL * 3, OL, 0.32, -0.3, atak=0.4, birak=2.0)
            kutu_motif(p, b0 + OL * 2, sekiz, 0.09, bozuk=1.2, olculer=(0,))
        else:                                     # kapanış: motifin ilk ölçüsü tempoda, sönerek; ilk bloğa bağlanır
            kutu_motif(p, b0 + OL, sekiz, 0.10, bozuk=1.2, olculer=(0,))
            kutu_motif(p, b0 + OL * 3, sekiz, 0.06, bozuk=1.4, olculer=(1,))
            hava(p, ["A5", "Bb5"], b0, OL * 4, 0.2)
    for b in (0.0, OL * 12):
        uzak_can(p, "D3", b + 1.0, 0.035, 0.6)
    return p.bitir(5.0, 0.65, -21.0, 0.55)


# ------------------------------------------------------------------ çatışma: "Boya"

def p_catisma():
    """100 vuruş/dk, 4/4, 16 ölçü (38.4 sn). Kovalamaca başlayınca hemen vurur.
    1-4 spiccato ostinato + kornolarda motif, 5-8 doruk (kemanlar oktav yukarı, bakır darbeleri),
    9-12 nefes (tremolo, arp, kalp), 13-16 yükseliş (timpani rulosu, kümeler, davul dolgusu)."""
    VUR = 0.6
    OL = VUR * 4
    S8 = VUR / 2
    p = Parca(OL * 16, 161)
    OST = [0, 0, 3, 0, 1, 0, -1, 0]     # kök etrafında: Re Re Fa Re Mi Re Do# Re
    for ol in range(16):
        b0 = ol * OL
        bolum = ol // 4
        kok, nt = AKOR[ol % 4]
        kok_n = {"D": "D3", "Bb": "Bb2", "G": "G2", "A": "A2"}[kok]
        # zemin: her ölçü yaylı akoru (nefeste ve yükselişte kabarır)
        sev = (0.45, 0.5, 0.55, 0.45 + 0.12 * (ol - 12))[bolum]
        zemin(p, nt[2:], b0 - 0.1, OL + 0.2, sev * (0.7 if bolum == 2 else 1.0), atak=0.25 if bolum != 2 else 1.0)
        o.cal(p, "kontrbas", ton(kok_n, -12), b0, OL, 0.34, 0.0, atak=0.04, birak=0.4, parlak=700)
        # ostinato: çello spiccato sekizlikler (nefeste susar)
        if True:
            krs = (0.6 + 0.15 * (ol - 12)) if bolum == 3 else ((0.62 if ol in (8, 9) else 0.5) if bolum == 2 else 1.0)
            for i, d in enumerate(OST):
                adim = {0: 0, 3: 3 if kok in ("D", "G") else 4, 1: 2, -1: -1 if kok in ("D", "A") else -2}[d]
                o.cal(p, "cello_spic", ton(kok_n, adim), b0 + i * S8 + p.rng.uniform(-0.01, 0.01), 0.22,
                      (0.5 if i % 2 == 0 else 0.36) * krs * p.rng.uniform(0.8, 1.05), -0.25, birak=0.2, cesit=3)
        if bolum == 1:
            for i, d in enumerate(OST):
                o.cal(p, "keman_spic", ton(kok_n, 24 + d * (1 if d >= 0 else 1)), b0 + i * S8, 0.18, 0.22, 0.35, birak=0.2, cesit=2)
        # vurmalılar
        if bolum == 2:
            kalp(p, b0, 0.5, kok_n if kok != "Bb" else "Bb1")
            o.cal(p, "davul", None, b0 + 2 * VUR, 0.8, 0.3, 0.0, kuru=0.7, yanki=0.8)
            for i in (1, 3, 5, 7):    # col legno yerine: kısa keman spiccato vurguları
                o.cal(p, "keman_spic", ton(kok_n, 12), b0 + i * S8, 0.12, 0.12, 0.4, birak=0.12, cesit=2)
        else:
            o.cal(p, "davul", None, b0, 1.0, 0.55, 0.0, kuru=0.7, yanki=0.8)
            o.cal(p, "davul", None, b0 + 2 * VUR, 1.0, 0.42, 0.0, kuru=0.7, yanki=0.8)
            if ol % 2 == 1 or bolum == 3:
                o.cal(p, "davul", None, b0 + 3.5 * VUR, 0.8, 0.32, 0.1, kuru=0.7, yanki=0.8)
            o.cal(p, "timpani", ton(kok_n, -12), b0, 1.2, 0.35, -0.2, birak=0.6)
        # ezgiler
        if bolum == 0:
            korno_motif(p, b0, S8, 0.32, olculer=(ol % 4,), oktav=-1)
        elif bolum == 1:
            for s, n_, sr, v in MOTIF[ol % 4]:
                o.cal(p, "keman", n_, b0 + s * S8, sr * S8 * 1.05, 0.3 * v, 0.2, atak=0.04, birak=0.5)
            korno_motif(p, b0, S8, 0.22, olculer=(ol % 4,), oktav=-1)
            if ol % 2 == 0:
                o.cal(p, "trombon", ton(kok_n, -12), b0, OL * 0.9, 0.38, -0.1, atak=0.02, birak=0.8)
                o.cal(p, "tuba", ton(kok_n, -24), b0, OL * 0.9, 0.35, 0.0, atak=0.02, birak=0.8)
        elif bolum == 2:
            hava(p, [ton(kok_n, 24 + 7), ton(kok_n, 24 + 8)], b0, OL, 0.32)
            for j, n_ in enumerate(nt[2:]):
                o.cal(p, "arp", ton(n_, 12), b0 + (1 + 2 * j) * S8, 1.5, 0.22, 0.4, birak=1.5)
            s, n_, sr, v = MOTIF[ol % 4][0]
            o.cal(p, "cello", ton(n_, -12), b0 + s * S8, OL * 0.8, 0.3, -0.3, atak=0.3, birak=1.0)
        else:
            if ol == 13:
                o.cal(p, "timpani_rulo", None, b0, OL * 3, 0.45, 0.0, atak=OL * 2.5, birak=0.3)
            o.cal(p, "korno", ton(("D4", "Bb3", "G3", "A3")[ol % 4], -12), b0, OL, 0.25 + 0.06 * (ol - 12), -0.1, atak=0.4, birak=0.5)
            hava(p, [ton(kok_n, 24), ton(kok_n, 25)], b0, OL, 0.2 + 0.08 * (ol - 12))
            if ol == 15:
                for j in range(6):
                    o.cal(p, "davul", None, b0 + (2 + j * 0.5) * VUR, 0.8, 0.28 + 0.05 * j, (j % 2 - 0.5) * 0.5, kuru=0.7)
    # döngü başı darbe: bakır + tuba + davul
    o.cal(p, "trombon", "D2", 0.0, OL * 0.8, 0.45, -0.15, atak=0.01, birak=1.0)
    o.cal(p, "tuba", "D1", 0.0, OL * 0.8, 0.45, 0.0, atak=0.01, birak=1.0)
    o.cal(p, "korno", "D3", 0.0, OL * 0.8, 0.35, 0.15, atak=0.01, birak=1.0)
    return p.bitir(3.0, 0.6, -20.0, 0.4)


# ------------------------------------------------------------------ bölümler (96 sn)

def p_bolum1():
    """Kanalizasyon: La minör. Dipten kabaran kontrbas, damla gibi arp notaları, uzak kalp."""
    p = Parca(96, 211)
    o.cal(p, "kontrbas", "A1", 0.0, 96, 0.28, 0.0, birak=0.1, kuru=0.5, yanki=0.6, parlak=450)
    kumeler = [["A2", "E3", "C4", "B3"], ["F2", "C3", "A3", "E4"], ["D2", "A2", "F3", "E3"], ["E2", "B2", "G#3", "F4"]]
    for i, km in enumerate(kumeler):
        zemin(p, km, i * 24 - 4, 26, 0.36, atak=6.0, parlak=1800)
    for b in (8, 56):
        hava(p, ["E5", "F5"], b, 20, 0.13, pan=0.3)
    olcek = ["A5", "C6", "E6", "B5", "G6", "A6"]
    z = 1.0
    while z < 94:
        o.cal(p, "arp", olcek[p.rng.integers(len(olcek))], z, 2.0, p.rng.uniform(0.08, 0.16), p.rng.uniform(-0.8, 0.8), birak=1.5, kuru=0.4, yanki=1.3)
        z += p.rng.exponential(2.2) + 0.6
    for b in np.arange(0, 96, 12.0):
        kalp(p, b + 0.2, 0.32, "A1")
    for b in (20.0, 76.0):        # motif, uzaktan çellolarda
        for ol in (0, 1):
            for s, nt, sr, v in MOTIF[ol]:
                o.cal(p, "cello", ton(nt, -12), b + (ol * 8 + s) * 0.55, sr * 0.65, 0.26 * v, -0.4, atak=0.2, birak=1.5, kuru=0.3, yanki=1.4)
    for b in (20.0, 68.0):
        o.cal(p, "korno", "E2", b, 6.0, 0.22, 0.4, atak=3.0, birak=3.0, kuru=0.3, yanki=1.3)
    return p.bitir(5.5, 0.72, -21.0, 0.6)


def p_bolum2():
    """Metro: Sol minör. Raylar gibi alçak çello spiccato nabzı, kontrbas tremolosu, geçen tren gibi kabaran kümeler."""
    p = Parca(96, 223)
    o.cal(p, "kontrbas_trem", "G1", 0.0, 96, 0.22, 0.0, birak=0.1, kuru=0.5, yanki=0.6, parlak=600)
    kumeler = [["G2", "D3", "Bb3", "A3"], ["Eb2", "Bb2", "G3", "D4"], ["C2", "G2", "Eb3", "D3"], ["D2", "A2", "F#3", "Eb4"]]
    for i, km in enumerate(kumeler):
        zemin(p, km, i * 24 - 4, 26, 0.34, atak=5.0, parlak=2000)
    for b in np.arange(0, 96, 2.0):          # ray: "da-dak ... da-dak", ortada güçlenir, döngü kenarında kısılır
        yog = 0.35 + 0.65 * np.sin(np.pi * b / 96) ** 2
        for d, vur in ((0.0, 1.0), (0.21, 0.7), (1.0, 0.55), (1.19, 0.45)):
            if p.rng.random() < 0.9:
                nt = "G2" if p.rng.random() < 0.8 else "Ab2"
                o.cal(p, "cello_spic", nt, b + d + p.rng.uniform(-0.015, 0.015), 0.2, 0.2 * yog * vur * p.rng.uniform(0.75, 1.1), -0.3, birak=0.15, cesit=3)
    for b in np.arange(0, 96, 8.0):
        o.cal(p, "davul", None, b + p.rng.uniform(-0.05, 0.05), 0.8, 0.2 * p.rng.uniform(0.7, 1.1), 0.0, kuru=0.5, yanki=1.2)
    for b in (36.0, 40.0):                    # geçen tren: viyola tremolo kümesi kabarır
        hava(p, ["D4", "Eb4", "A4"], b, 9.0, 0.35, pan=-0.6 if b == 36 else 0.6)
    o.cal(p, "trombon", "G1", 38.0, 6.0, 0.3, 0.0, atak=3.0, birak=2.0)
    hava(p, ["Bb4", "A4"], 50.0, 18.0, 0.2, pan=0.2)
    for b in (60.0, 84.0):
        korno_motif(p, b, 0.5, 0.16, olculer=(2,), oktav=-1, pan=0.5)
    return p.bitir(4.5, 0.7, -21.0, 0.55)


def p_bolum3():
    """Dökümhane: Do minör. Timpani örs gibi döver, trombon ve tuba sıcak buhar gibi şişer, çello tremolosu."""
    p = Parca(96, 233)
    o.cal(p, "tuba", "C1", 0.0, 96, 0.22, 0.0, birak=0.1, kuru=0.5, yanki=0.7, parlak=400)
    kumeler = [["C2", "G2", "Eb3", "D3"], ["Ab1", "Eb2", "C3", "G3"], ["F1", "C2", "Ab2", "G2"], ["G1", "D2", "B2", "Ab3"]]
    for i, km in enumerate(kumeler):
        zemin(p, km, i * 24 - 4, 26, 0.34, atak=5.0, parlak=1600)
        o.cal(p, "cello_trem", km[2], i * 24 + 4, 14, 0.18, 0.35, atak=6.0, birak=3.0, parlak=2200)
    for b in np.arange(0, 96, 4.0):           # örs
        o.cal(p, "timpani", "C2", b, 1.5, 0.5, -0.1, birak=0.5)
        o.cal(p, "davul", None, b, 0.8, 0.25, 0.0, kuru=0.7)
        can(p, hz("C4"), b + 0.01, 0.03, 0.3, 2.0, oran=3.51, indeks=3.0)
    for b in np.arange(2, 96, 8.0):
        o.cal(p, "timpani", "G1", b, 1.2, 0.25, 0.2, birak=0.5)
    for b in (12.0, 36.0, 60.0, 84.0):        # buhar: bakır şişmesi
        o.cal(p, "trombon", ("C2", "Ab1", "F1", "G1")[int(b) // 24], b, 7.0, 0.32, -0.3, atak=4.0, birak=2.0)
        o.cal(p, "korno", ("G2", "Eb2", "C2", "D2")[int(b) // 24], b + 0.5, 6.5, 0.22, 0.3, atak=4.0, birak=2.0)
    korno_motif(p, 46.0, 0.55, 0.2, olculer=(0, 1), oktav=-1)
    korno_motif(p, 74.0, 0.6, 0.22, olculer=(2, 3), oktav=-2, calgi="trombon", katla=False)
    return p.bitir(5.0, 0.7, -21.0, 0.55)


def p_bolum4():
    """Fırtınalı çatılar: Mi minör. Rüzgâr gibi yüksek tremololar, gök gürültüsü timpani rulosu, hızlı kalp."""
    p = Parca(96, 241)
    o.cal(p, "kontrbas", "E1", 0.0, 96, 0.25, 0.0, birak=0.1, kuru=0.5, yanki=0.6, parlak=500)
    kumeler = [["E2", "B2", "G3", "F#4"], ["C2", "G2", "E3", "B3"], ["A1", "E2", "C3", "B2"], ["B1", "F#2", "D#3", "C4"]]
    for i, km in enumerate(kumeler):
        zemin(p, km, i * 24 - 4, 26, 0.36, atak=4.0, parlak=2000)
        hava(p, [ton(km[2], 12), ton(km[3], 12)], i * 24 + 2, 20, 0.16, pan=(-0.4, 0.4)[i % 2])
    for b in np.arange(0, 96, 0.75):           # hızlı kalp: ortada yoğun
        yog = 0.4 + 0.6 * np.sin(np.pi * b / 96) ** 2
        o.cal(p, "cello_spic", "E2", b, 0.2, 0.2 * yog * (1.0 if int(b / 0.75) % 2 == 0 else 0.6), -0.2, birak=0.15, cesit=3)
    for b in (14.0, 50.0, 80.0):               # gök gürültüsü
        o.cal(p, "timpani_rulo", None, b, 4.0, 0.4, p.rng.uniform(-0.4, 0.4), atak=2.5, birak=1.0)
        o.cal(p, "davul", None, b + 4.0, 1.5, 0.4, 0.0, kuru=0.5, yanki=1.2)
    for b in (30.0, 66.0):
        for s, nt, sr, v in MOTIF[3]:
            o.cal(p, "korno", ton(nt, -12 - 2), b + s * 0.45, sr * 0.5, 0.22 * v, 0.3, atak=0.1, birak=1.0)
    for b in (6, 30, 42, 60, 72):
        k.nefes_dokusu(p, b, 16, 0.05, 300, 900, p.rng.uniform(-0.5, 0.5))
    o.cal(p, "cello_trem", "E3", 44.0, 12.0, 0.18, -0.3, atak=5.0, birak=3.0, parlak=1800)
    return p.bitir(6.0, 0.6, -21.0, 0.6)


def p_bolum5():
    """Deniz feneri, son bölüm: Re minör, geniş ve ağır; umut kırıntısı. Fener dönüşü gibi 12 sn'de bir arp
    dönüşü, sisin içinden tuba ve trombon düdüğü, kornolarda motifin tamamı."""
    p = Parca(96, 251)
    o.cal(p, "kontrbas", "D1", 0.0, 96, 0.25, 0.0, birak=0.1, kuru=0.5, yanki=0.6, parlak=500)
    akorlar = [["D2", "A2", "F3", "E4"], ["Bb1", "F2", "D3", "A3"], ["G1", "D2", "Bb2", "F3"], ["A1", "E2", "C#3", "G3"]]
    for i, ak in enumerate(akorlar):
        zemin(p, ak, i * 24 - 4, 26, 0.4, atak=6.0, parlak=1800)
    for b in np.arange(0, 96, 12.0):           # fener dönüşü
        ak = akorlar[int(b) // 24]
        for j, nt in enumerate(ak[1:] + [ton(ak[1], 12)]):
            o.cal(p, "arp", ton(nt, 12), b + 2.0 + j * 0.28, 3.0, 0.16, -0.5 + j * 0.33, birak=2.5, kuru=0.4, yanki=1.3)
    for b in (20.0, 68.0):                    # sis düdüğü
        o.cal(p, "tuba", "D1", b, 5.0, 0.4, -0.3, atak=1.0, birak=2.0, kuru=0.3, yanki=1.4)
        o.cal(p, "trombon", "D2", b, 5.0, 0.25, -0.3, atak=1.0, birak=2.0, kuru=0.3, yanki=1.4)
    korno_motif(p, 30.0, 0.7, 0.22, olculer=(0, 1), oktav=-1, pan=0.1)
    for b in np.arange(52.0, 88.0, 2.0):     # fenere tırmanış: ağır nabız, ortada güçlenip sönen
        yog = np.sin(np.pi * (b - 50) / 40) ** 1.5
        kalp(p, b, 0.32 * yog, ("D2", "Bb1", "G1", "A1")[int(b) // 24])
        o.cal(p, "cello_spic", ("D2", "Bb1", "G2", "A1")[int(b) // 24], b + 1.0, 0.2, 0.2 * yog, -0.2, birak=0.2, cesit=3)
    korno_motif(p, 62.0, 0.62, 0.3, olculer=range(4), oktav=-1, pan=-0.1)
    o.cal(p, "trombon", "D2", 62.0, 4.0, 0.25, 0.2, atak=1.5, birak=2.0)
    for b in (8.0, 80.0):
        o.cal(p, "cello", "F3", b, 6.0, 0.3, -0.4, atak=2.0, birak=2.0)
        o.cal(p, "cello", "E3", b + 6.0, 5.0, 0.28, -0.4, atak=1.0, birak=2.5)
    return p.bitir(6.5, 0.62, -21.0, 0.6)


ISLER = {"menu": p_menu, "catisma": p_catisma, "level_01": p_bolum1, "level_02": p_bolum2,
         "level_03": p_bolum3, "level_04": p_bolum4, "level_05": p_bolum5}


def uret(sec=None, klasor=MUZIK):
    for ad, f in ISLER.items():
        if sec is None or ad in sec:
            kaydet(ad, temizle(f()), klasor, bicim="mp3")


if __name__ == "__main__":
    uret(sys.argv[1:] or None)
