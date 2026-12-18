"""İndirilen CC0 ses paketlerinden seçilenleri oyundaki adlarıyla ses/ altına yerleştirir.

    python sanat/araclar/ses_yerlestir.py <paketlerin_acildigi_klasor>

Kısa efektler tepe 0.9'a, döngüler ortalama -24 dB'ye eşitlenir.
Kaynaklar ve lisanslar: ses/KAYNAKLAR.md
"""
import os, subprocess, sys, tempfile
import numpy as np
from scipy.io import wavfile
from scipy.signal import butter, sosfilt

KOK = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
SR = 44100

# hedef -> kaynak (paket klasörüne göre)
EFEKT = {
    "adim_1": "x_25-CC0-mud-sfx/mud_06.ogg",
    "adim_2": "x_25-CC0-mud-sfx/mud_11.ogg",
    "adim_3": "x_25-CC0-mud-sfx/mud_24.ogg",
    "adim_4": "x_25-CC0-mud-sfx/mud_25.ogg",
    "sivi_adim_1": "x_water-splash-slime-sfx/slime_04.ogg",
    "sivi_adim_2": "x_water-splash-slime-sfx/slime_06.ogg",
    "sivi_adim_3": "x_water-splash-slime-sfx/slime_12.ogg",
    "zipla_1": "x_water-splash-slime-sfx/slime_16.ogg",
    "zipla_2": "x_water-splash-slime-sfx/slime_02.ogg",
    "inis_1": "x_25-CC0-mud-sfx/mud_08.ogg",
    "inis_2": "x_25-CC0-mud-sfx/mud_13.ogg",
    "inis_3": "x_25-CC0-mud-sfx/mud_18.ogg",
    "inis_sivi_1": "x_water-splash-slime-sfx/splash_09.ogg",
    "inis_sivi_2": "x_water-splash-slime-sfx/splash_10.ogg",
    "eri_1": "x_water-splash-slime-sfx/slime_15.ogg",
    "eri_2": "x_water-splash-slime-sfx/slime_09.ogg",
    "katilas_1": "x_25-CC0-mud-sfx/mud_19.ogg",
    "katilas_2": "x_25-CC0-mud-sfx/mud_04.ogg",
    "gaz_1": "x_sfx_100_v2/sfx100v2_air_02.ogg",
    "gaz_2": ("x_sfx_100_v2/sfx100v2_air_01.ogg", 1.6),
    "yogus_1": "x_water-splash-slime-sfx/bubble_02.ogg",
    "damla_1": "x_100-CC0-SFX_0/plop_01.ogg",
    "damla_2": "x_100-CC0-SFX_0/plop_02.ogg",
    "kol_1": "x_100-CC0-SFX_0/switch_02.ogg",
    "salter_1": "x_sci-fi_sounds/Audio/forceField_000.ogg",
    "kapi_1": "x_sfx_100_v2/sfx100v2_door_03.ogg",
    "pres_1": "x_sci-fi_sounds/Audio/impactMetal_001.ogg",
    "pres_2": "x_sci-fi_sounds/Audio/impactMetal_003.ogg",
    "kontrol_1": "x_kenney_interfaceSounds/Audio/bong_001.ogg",
    "geri_1": "x_sci-fi_sounds/Audio/slime_000.ogg",
    "menu_gez_1": "x_kenney_interfaceSounds/Audio/tick_002.ogg",
    "menu_onay_1": "x_kenney_interfaceSounds/Audio/confirmation_001.ogg",
    "menu_geri_1": "x_kenney_interfaceSounds/Audio/back_001.ogg",
    "gok_gurultu_1": "x_sfx_100_v2/sfx100v2_thunder_01.ogg",
}
# sahne adıyla başlayan dosyalar o sahnede ortam sesi olarak çalar
ORTAM = {
    "level_01_yagmur": "x_Rain_OGG/3.ogg",
    "level_01_kanal": "x_sfx_100_v2/sfx100v2_loop_water_02.ogg",
    "level_02_metro": "x_sci-fi-sfx/loop_ambient_01.ogg",
    "level_02_makine": "x_sfx_100_v2/sfx100v2_loop_machine_01.ogg",
    "menu_yagmur": "x_Rain_OGG/4.ogg",
    "level_03_fabrika": "x_sci-fi-sfx/loop_machine_01.ogg",
    "level_03_derin": "x_sfx_100_v2/sfx100v2_loop_ambient_03.ogg",
    "level_04_yagmur": "x_Rain_OGG/2.ogg",
}
# nesnelere bağlanan konumlu döngüler
DONGU = {
    "trafo": "x_sci-fi-sfx/loop_machine_02.ogg",
    "cozucu": "x_water-splash-slime-sfx/loop_bubbles_02.ogg",
}


def oku(yol):
    raw = subprocess.run(["ffmpeg", "-v", "quiet", "-i", yol, "-f", "f32le", "-ac", "2", "-ar", str(SR), "-"],
                         capture_output=True, check=True).stdout
    return np.frombuffer(raw, np.float32).reshape(-1, 2).T.copy()


def yaz(x, hedef):
    os.makedirs(os.path.dirname(hedef), exist_ok=True)
    with tempfile.TemporaryDirectory() as d:
        w = os.path.join(d, "a.wav")
        wavfile.write(w, SR, (np.clip(x.T, -1, 1) * 32767).astype(np.int16))
        subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", w, "-c:a", "libvorbis", "-q:a", "5", hedef], check=True)
    print("  ", os.path.relpath(hedef, KOK), f"{x.shape[1] / SR:.2f} sn")


def buhar_dongu():
    """buhar borusu tıslaması: 4 sn dairesel gürültü"""
    n = 4 * SR
    rng = np.random.default_rng(2)
    g = rng.standard_normal((2, n))
    sos = butter(2, [1500, 7000], "bandpass", fs=SR, output="sos")
    g = sosfilt(sos, np.concatenate([g, g], axis=1), axis=1)[:, n:]
    t = np.arange(n) / SR
    g *= 0.8 + 0.2 * np.sin(2 * np.pi * t / 2.0)
    return g * 10 ** (-24 / 20) / np.sqrt((g ** 2).mean())


def main(kaynak):
    for ad, k in EFEKT.items():
        kes = None
        if isinstance(k, tuple):
            k, kes = k
        x = oku(os.path.join(kaynak, k))
        if kes:
            n = int(kes * SR)
            x = x[:, :n]
            f = int(0.3 * SR)
            x[:, -f:] *= np.linspace(1, 0, f)
        x *= 0.9 / max(np.abs(x).max(), 1e-9)
        yaz(x, os.path.join(KOK, "ses", "efekt", ad + ".ogg"))
    for grup, tablo in (("ortam", ORTAM), ("dongu", DONGU)):
        for ad, k in tablo.items():
            x = oku(os.path.join(kaynak, k))
            x *= 10 ** (-24 / 20) / max(np.sqrt((x ** 2).mean()), 1e-9)
            x = np.clip(x, -0.95, 0.95)
            yaz(x, os.path.join(KOK, "ses", grup, ad + ".ogg"))
    yaz(buhar_dongu(), os.path.join(KOK, "ses", "dongu", "buhar.ogg"))


if __name__ == "__main__":
    main(sys.argv[1])
