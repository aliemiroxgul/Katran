"""Sentez efektlerin yerine gerçek kayıtlar (hepsi CC0) + aksiyon sesleri.

    python sanat/araclar/ses_gercek.py <paketlerin_acildigi_klasor>

Gerekenler (OpenGameArt, CC0; klasöre olduğu gibi açılmış hâlde):
  sfx_100_v2.zip -> x_sfx_100_v2/          100-CC0-SFX_0.zip -> x_100-CC0-SFX_0/
  sci-fi-sfx.zip -> x_sci-fi-sfx/          sfx_breaking_and_falling.zip -> x_sfx_breaking_and_falling/
  sfx_loops.zip -> x_sfx_loops/            buzz-grid-sounds-wav.zip -> x_buzz-grid-sounds-wav/
  fire-1_0.ogg, rain-thunder.ogg, wind woosh loop.ogg, buzz_0.ogg,
  wave_0{1,2,3}_cc0-11505__transitking__wavesound.flac
Kaynak bağlantıları: ses/KAYNAKLAR.md

Yalnız numpy + ffmpeg kullanır. Döngüler çapraz geçişle dikişsiz yapılır.
"""
import os, subprocess, sys, tempfile
import numpy as np

KOK = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
SR = 44100
P = ""   # paket klasörü


def oku(yol, bas=0.0, sure=None):
    y = os.path.join(P, yol)
    arg = ["ffmpeg", "-v", "quiet", "-ss", str(bas)]
    if sure:
        arg += ["-t", str(sure)]
    arg += ["-i", y, "-f", "f32le", "-ac", "2", "-ar", str(SR), "-"]
    raw = subprocess.run(arg, capture_output=True, check=True).stdout
    x = np.frombuffer(raw, np.float32).reshape(-1, 2).T.copy()
    assert x.shape[1] > 0, yol
    return x


def yaz(x, grup, ad):
    hedef = os.path.join(KOK, "ses", grup, ad + ".ogg")
    os.makedirs(os.path.dirname(hedef), exist_ok=True)
    with tempfile.TemporaryDirectory() as d:
        w = os.path.join(d, "a.raw")
        np.clip(x.T, -1, 1).astype(np.float32).tofile(w)
        subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ac", "2", "-ar", str(SR), "-i", w,
                        "-c:a", "libvorbis", "-q:a", "5", hedef], check=True)
    print("  ", os.path.relpath(hedef, KOK), f"{x.shape[1] / SR:.2f} sn")


def filtre(x, lo=None, hi=None):
    """FFT ile yumuşak kenarlı bant geçiren (scipy gerekmez)."""
    n = x.shape[1]
    X = np.fft.rfft(x, axis=1)
    f = np.fft.rfftfreq(n, 1 / SR)
    g = np.ones_like(f)
    if lo:
        g *= 1 / (1 + (lo / np.maximum(f, 1e-3)) ** 4)
    if hi:
        g *= 1 / (1 + (f / hi) ** 4)
    return np.fft.irfft(X * g, n, axis=1)


def tepe(x, v=0.9):
    return x * (v / max(np.abs(x).max(), 1e-9))


def rms(x, db=-24.0):
    return np.clip(x * (10 ** (db / 20) / max(np.sqrt((x ** 2).mean()), 1e-9)), -0.95, 0.95)


def sonum(x, gir=0.005, cik=0.05):
    n = x.shape[1]
    a, b = int(gir * SR), int(cik * SR)
    e = np.ones(n)
    if a:
        e[:a] = np.linspace(0, 1, a)
    if b:
        e[-b:] *= np.linspace(1, 0, b)
    return x * e


def dongu(x, xf=0.4):
    """sonu başa çapraz geçişle bindirir: dikişsiz döngü"""
    n = int(xf * SR)
    n = min(n, x.shape[1] // 3)
    t = np.linspace(0, np.pi / 2, n)
    bas = x[:, :n] * np.sin(t) + x[:, -n:] * np.cos(t)
    return np.concatenate([bas, x[:, n:-n]], axis=1)


def tekrar(x, sure):
    k = int(np.ceil(sure * SR / x.shape[1])) + 1
    return np.tile(x, k)[:, :int(sure * SR)]


def karistir(uzun, *parcalar):
    """parcalar: (ses, baslangic_sn, kazanc). Dairesel: taşan kuyruk başa sarılır."""
    out = uzun.copy()
    L = out.shape[1]
    for s, b, g in parcalar:
        i = (np.arange(s.shape[1]) + int(b * SR)) % L
        np.add.at(out, (slice(None), i), s * g)
    return out


def perde(x, oran):
    """basit yeniden örnekleme (oran>1 tiz ve kısa)"""
    n = x.shape[1]
    m = int(n / oran)
    t = np.linspace(0, n - 1, m)
    return np.stack([np.interp(t, np.arange(n), x[c]) for c in range(2)])


# ------------------------------------------------------------------ efektler
def efektler():
    E = "efekt"
    # şimşek: yakına düşen çatırtı + uzun gök gürültüsü (iki farklı gerçek kayıt)
    g = oku("rain-thunder.ogg", 21.6, 9.0)
    g = filtre(g, lo=30)
    yaz(tepe(sonum(g, 0.01, 2.5)), E, "yildirim_1")
    cat = oku("x_buzz-grid-sounds-wav/crash.wav")
    gur = oku("x_sfx_100_v2/sfx100v2_thunder_01.ogg")
    y2 = np.zeros((2, gur.shape[1] + int(0.1 * SR)))
    y2[:, :cat.shape[1]] += tepe(cat, 0.8)
    y2[:, int(0.06 * SR):int(0.06 * SR) + gur.shape[1]] += tepe(gur, 0.9)
    yaz(tepe(sonum(y2, 0.002, 1.0)), E, "yildirim_2")
    # kıvılcım: elektrik vızıltısı / çıtırtı
    b = oku("buzz_0.ogg")
    yaz(tepe(sonum(b[:, :int(0.55 * SR)], 0.003, 0.12)), E, "kivilcim_1")
    yaz(tepe(sonum(oku("x_buzz-grid-sounds-wav/bzzzt.wav"), 0.003, 0.1)), E, "kivilcim_2")
    yaz(tepe(sonum(b[:, int(0.45 * SR):], 0.01, 0.15)), E, "kivilcim_3")
    # kepenk: metal düşüş tıkırtısı
    yaz(tepe(sonum(oku("x_sfx_breaking_and_falling/bfh1_metal_falling_01.ogg"), 0.002, 0.2)), E, "kepenk_1")
    # vardiya: kontaktör çarpması
    k = oku("x_sfx_100_v2/sfx100v2_metal_hit_01.ogg")
    s = oku("x_sfx_100_v2/sfx100v2_switch_01.ogg")
    v = np.zeros((2, max(k.shape[1], s.shape[1]) + 100))
    v[:, :s.shape[1]] += tepe(s, 0.6)
    v[:, :k.shape[1]] += tepe(filtre(k, hi=4000), 0.8)
    yaz(tepe(sonum(v, 0.001, 0.15)), E, "vardiya_1")
    # yükseliş: hava süpürmesi + yükselen vızıltı
    z = oku("x_buzz-grid-sounds-wav/zoom3.wav")
    a = oku("x_sfx_100_v2/sfx100v2_air_01.ogg")
    y = np.zeros((2, max(z.shape[1], a.shape[1])))
    y[:, :a.shape[1]] += tepe(filtre(a, lo=200), 0.7)
    y[:, :z.shape[1]] += tepe(filtre(z, hi=6000), 0.5)
    yaz(tepe(sonum(y, 0.08, 0.6)), E, "yukselis_1")

    # --- aksiyon: gözcü fark etti / izini kaybetti / çatırtı / çökme / dalga
    yaz(tepe(sonum(oku("x_sfx_loops/alarm_02.ogg"), 0.002, 0.08)), E, "fark_1")
    yaz(tepe(sonum(oku("x_sci-fi-sfx/terminal_03.ogg"), 0.002, 0.08)), E, "kayip_1")
    for i, f in enumerate(["bfh1_wood_breaking_01", "bfh1_wood_breaking_03"]):
        yaz(tepe(sonum(oku(f"x_sfx_breaking_and_falling/{f}.ogg"), 0.002, 0.1)), E, f"catirti_{i + 1}")
    for i, f in enumerate(["bfh1_rock_breaking_01", "bfh1_rock_breaking_02", "bfh1_rock_falling_02"]):
        yaz(tepe(sonum(oku(f"x_sfx_breaking_and_falling/{f}.ogg"), 0.002, 0.2)), E, f"cokme_{i + 1}")
    for i, f in enumerate(["wave_02", "wave_03"]):
        yaz(tepe(sonum(oku(f"{f}_cc0-11505__transitking__wavesound.flac"), 0.02, 0.4)), E, f"dalga_{i + 1}")


# ------------------------------------------------------------------ döngüler
def donguler():
    D = "dongu"
    # tren: tekerlek tıkırtısı (gerçek yuvarlanma kaydı) + alçak motor gürlemesi
    rol = oku("x_sfx_loops/rolling.ogg")
    gur = tekrar(filtre(oku("x_sfx_100_v2/sfx100v2_loop_machine_01.ogg"), hi=450), 6.3)
    tik = tekrar(filtre(rol, lo=120, hi=5000), 6.3)
    yaz(rms(dongu(gur * 1.4 + tik * 0.9, 0.3), -14), D, "tren")
    # ocak: ateş çıtırtısı + alçak alev uğultusu
    ates = oku("fire-1_0.ogg")
    ates = dongu(np.concatenate([ates, perde(ates, 0.92)], axis=1), 0.3)   # 7 sn, tekrar belli olmasın
    ug = tekrar(dongu(filtre(oku("x_sfx_loops/ambient_01.ogg"), hi=260), 0.5), ates.shape[1] / SR)
    yaz(rms(tepe(ates) * 0.8 + tepe(ug) * 0.6, -22), D, "ocak")
    # bant: ritmik makine
    yaz(rms(dongu(oku("x_sfx_loops/machine_08.ogg"), 0.25), -24), D, "bant")
    # buhar: sürekli tıslama (gerçek gürültü kaydı, tiz bant)
    yaz(rms(dongu(filtre(oku("x_sfx_loops/noise_02.ogg"), lo=1400, hi=9000), 0.4), -24), D, "buhar")
    # lamba vızıltısı: sabit makine uğultusu, kısık
    yaz(rms(dongu(filtre(oku("x_sfx_loops/machine_05.ogg"), lo=90, hi=3000), 0.2), -24), D, "lamba_vizilti")
    # aksiyon döngüleri
    yaz(rms(oku("x_sfx_loops/alarm_01.ogg"), -18), D, "alarm")
    yaz(rms(dongu(filtre(oku("x_sfx_100_v2/sfx100v2_loop_machine_03.ogg"), lo=150), 0.2), -22), D, "gozcu")
    yaz(rms(dongu(filtre(oku("x_sfx_loops/water_flowing.ogg"), hi=3500), 0.3), -20), D, "sel")


def ortam():
    O = "ortam"
    yaz(rms(dongu(oku("wind woosh loop.ogg"), 0.8), -24), O, "level_04_ruzgar")
    # dalga: kıyıya vuran üç gerçek dalga, akan su yatağının üstünde; 15 sn dairesel
    yatak = tekrar(dongu(filtre(oku("x_sfx_loops/water_flowing.ogg"), hi=1200), 0.3), 15.0)
    w = [tepe(oku(f"wave_0{i}_cc0-11505__transitking__wavesound.flac"), 0.8) for i in (2, 3, 1)]
    x = karistir(yatak * 0.5, (w[0], 0.4, 1.0), (w[1], 5.6, 0.85), (w[2], 10.3, 0.7))
    yaz(rms(x, -24), O, "level_05_dalga")


if __name__ == "__main__":
    P = sys.argv[1]
    efektler()
    donguler()
    ortam()
    # artık kullanılmayan sentez efekt dosyaları
    for f in ["efekt/lamba_vizilti_1.ogg", "efekt/kivilcim_4.ogg"]:
        y = os.path.join(KOK, "ses", f)
        for z in (y, y + ".import"):
            if os.path.exists(z):
                os.remove(z)
                print("   silindi", f)
