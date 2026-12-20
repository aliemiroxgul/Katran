"""Önsöz (Ak / yansıma) sesleri: gerçek CC0 kayıtlardan, AGY'nin dinleyip seçtiği adaylar ve işleme tarifleri.

    python sanat/araclar/ses_zit.py <paketlerin_acildigi_klasor>

Gerekenler (OpenGameArt, CC0), klasöre açılmış hâlde:
  icespells.zip       -> x_icespells/coldsnap.wav           (Ak donma çatırtısı)
  sfx_100_v2.zip      -> x_sfx_100_v2/ (footstep_01/02: Ak adımı)
  IceShatters_0.zip   -> x_IceShatters_0/ (LedasLuzta2: adımdaki kırağı)
  100-CC0-SFX_0.zip   -> x_100-CC0-SFX_0/                   (glass_04: yansıma, paper_02: güve kanadı)
  ses/efekt/eri_1.ogg (Katran'ın erimesi; yansımanın dip katmanı)

AGY seçimi (2026-12-19): don_1, adim_2, yansima_3, guve_2. Kaynaklar: ses/KAYNAKLAR.md
"""
import os, subprocess, sys, tempfile
import numpy as np

KOK = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
SR = 44100
P = ""


def oku(yol, filtre="anull"):
    arg = ["ffmpeg", "-v", "quiet", "-i", yol, "-af", filtre, "-f", "f32le", "-ac", "2", "-ar", str(SR), "-"]
    raw = subprocess.run(arg, capture_output=True, check=True).stdout
    return np.frombuffer(raw, np.float32).reshape(-1, 2).T.copy()


def yaz(x, grup, ad, tepe=0.9):
    x = x / max(1e-6, np.abs(x).max()) * tepe
    hedef = os.path.join(KOK, "ses", grup, ad + ".ogg")
    with tempfile.TemporaryDirectory() as d:
        w = os.path.join(d, "a.raw")
        np.clip(x.T, -1, 1).astype(np.float32).tofile(w)
        subprocess.run(["ffmpeg", "-v", "quiet", "-y", "-f", "f32le", "-ar", str(SR), "-ac", "2", "-i", w,
                        "-c:a", "libvorbis", "-q:a", "5", hedef], check=True)
    print("yazildi", hedef, "%.2f sn" % (x.shape[1] / SR))


def perde(st):
    """yarım ton kaydırma (hız da değişir: kısa efektlerde doğal)"""
    return "asetrate=%d,aresample=%d" % (SR * 2 ** (st / 12.0), SR)


def main():
    global P
    P = sys.argv[1]
    # Ak donma: kırağı tutması (0.10-0.85 sn), alt gövde temiz, kısa soğuk yankı
    for i, st in enumerate((1.0, 2.0), 1):
        x = oku(os.path.join(P, "x_icespells/coldsnap.wav"),
                "atrim=0.10:0.85,asetpts=N/SR/TB,highpass=f=300,%s,afade=t=out:st=0.6:d=0.12,aecho=0.8:0.4:60|140:0.12|0.07" % perde(st))
        yaz(x, "efekt", "ak_don_%d" % i)
    # Ak adımı: Katran'ın ıslak şapırtısının zıttı, KURU taş adımı + çok ince kırağı çıtırtısı.
    # (AGY 2. tur: tick tabanlı ilk sürüm UI tıkı gibiydi; kuru ayak sesine geçildi)
    buz = os.path.join(P, "x_IceShatters_0/IceShatters/LedasLuzta2.ogg")
    for i, (kay, st, eq) in enumerate((("sfx100v2_footstep_01.ogg", -2.0, 250), ("sfx100v2_footstep_02.ogg", -3.5, 220),
                                       ("sfx100v2_footstep_01.ogg", -0.5, 300)), 1):
        x = oku(os.path.join(P, "x_sfx_100_v2", kay),
                "%s,afade=t=in:d=0.004,equalizer=f=%d:width_type=o:w=1.2:g=3,equalizer=f=550:width_type=q:w=3:g=-5,atrim=0:0.15,afade=t=out:st=0.11:d=0.04" % (perde(st), eq))
        k = oku(buz, "atrim=%.2f:%.2f,asetpts=N/SR/TB,highpass=f=2500,afade=t=in:d=0.003,afade=t=out:st=0.03:d=0.05" % (0.05 + i * 0.07, 0.13 + i * 0.07))
        x = x / max(1e-6, np.abs(x).max())
        m = min(k.shape[1], x.shape[1])
        x[:, :m] += k[:, :m] / max(1e-6, np.abs(k).max()) * 0.12
        yaz(x, "efekt", "ak_adim_%d" % i, 0.7)
    # Güve kanadı: kuru kağıt pırpırı, 0.03-0.28 sn, yakın ve yankısız
    for i, st in enumerate((10.2, 9.0, 11.4), 1):
        x = oku(os.path.join(P, "x_100-CC0-SFX_0/paper_02.ogg"),
                "%s,atrim=0.03:0.28,asetpts=N/SR/TB,highpass=f=400,lowpass=f=9000,afade=t=in:d=0.035,afade=t=out:st=0.215:d=0.035" % perde(st))
        yaz(x, "efekt", "guve_%d" % i, 0.6)
    # Yansıma: ters cam armoniği yükselir, kopuşta derin katran darbesi, koyu uzun kuyruk.
    # (AGY 2. tur: baştaki boşluk kırpıldı, 1.5-4.5 kHz ıslığı yumuşatıldı, sub darbe + 5.5 sn kuyruk)
    cam = oku(os.path.join(P, "x_100-CC0-SFX_0/glass_04.ogg"),
              "areverse,%s,atrim=start=0.3,asetpts=N/SR/TB,equalizer=f=2800:width_type=o:w=1.6:g=-4" % perde(-7.8))
    kop = cam.shape[1]
    katran = oku(os.path.join(KOK, "ses/efekt/eri_1.ogg"), "areverse,%s,lowpass=f=500,equalizer=f=300:width_type=o:w=1:g=-4,afade=t=in:d=0.05" % perde(-12.0))
    kuyruk = oku(os.path.join(KOK, "ses/efekt/eri_1.ogg"), "%s,lowpass=f=220,aecho=0.8:0.7:300|620|1100:0.45|0.35|0.25" % perde(-19.0))
    n = kop + int(5.6 * SR)
    t = np.arange(n - kop) / SR
    sub = (np.sin(2 * np.pi * (70.0 - 25.0 * np.minimum(t, 0.6)) * t) * np.exp(-t * 3.2)).astype(np.float32)
    x = np.zeros((2, n), np.float32)
    x[:, :kop] += cam / max(1e-6, np.abs(cam).max())
    d0 = max(0, kop - int(0.06 * SR))
    for kat, g, bas in ((katran, 0.9, d0), (kuyruk, 0.5, kop + int(0.15 * SR))):
        kat = kat / max(1e-6, np.abs(kat).max())
        m = min(kat.shape[1], n - bas)
        x[:, bas:bas + m] += kat[:, :m] * g
    # AGY 3. tur: sub -1.5 dB, küçük hoparlör için hafif doygunluk (100-160 Hz harmonik)
    x[:, kop:] += sub * 0.68 + np.tanh(sub * 3.0) * 0.12
    # koyu yankı kuyruğu, sonra 5.5 sn'ye yumuşak iniş
    with tempfile.TemporaryDirectory() as d:
        w = os.path.join(d, "a.raw")
        x.T.astype(np.float32).tofile(w)
        raw = subprocess.run(["ffmpeg", "-v", "quiet", "-f", "f32le", "-ar", str(SR), "-ac", "2", "-i", w, "-af",
                              "aecho=0.8:0.6:240|470|810|1300:0.4|0.3|0.22|0.15,lowpass=f=5500,afade=t=out:st=%.2f:d=%.2f,atrim=0:%.2f"
                              % (kop / SR + 1.0, 2.4, kop / SR + 3.4),
                              "-f", "f32le", "-ac", "2", "-ar", str(SR), "-"], capture_output=True, check=True).stdout
    x = np.frombuffer(raw, np.float32).reshape(-1, 2).T
    yaz(x, "efekt", "yansima_1")
    print("kopus", round(kop / SR, 2), "sn")

if __name__ == "__main__":
    main()
