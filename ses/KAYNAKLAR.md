# Ses kaynakları

Hepsi CC0 (kamu malı); isim vermek zorunlu değil, yine de teşekkür:

| Paket | Yazar | Bağlantı |
|---|---|---|
| 40 CC0 water / splash / slime SFX | rubberduck | https://opengameart.org/content/40-cc0-water-splash-slime-sfx |
| 25 CC0 mud SFX | rubberduck | https://opengameart.org/content/25-cc0-mud-sfx |
| 100 CC0 SFX, 100 CC0 SFX #2 | rubberduck | https://opengameart.org/content/100-cc0-sfx , https://opengameart.org/content/100-cc0-sfx-2 |
| 50 CC0 Sci-Fi SFX | rubberduck | https://opengameart.org/content/50-cc0-sci-fi-sfx |
| Sci-Fi Sounds | Kenney | https://opengameart.org/content/sci-fi-sounds |
| Interface Sounds | Kenney | https://opengameart.org/content/interface-sounds |
| Rain (loopable) | — | https://opengameart.org/content/rain-loopable |
| 75 CC0 breaking / falling / hit SFX | rubberduck | https://opengameart.org/content/75-cc0-breaking-falling-hit-sfx |
| 30 CC0 SFX loops | rubberduck | https://opengameart.org/content/30-cc0-sfx-loops |
| Rain + Long Thunder | WuxiaScrub | https://opengameart.org/content/rain-long-thunder |
| Fire Crackling | — | https://opengameart.org/content/fire-crackling |
| Wind Whoosh Loop | — | https://opengameart.org/content/wind-whoosh-loop |
| Water Waves (transitking) | — | https://opengameart.org/content/water-waves |
| Electric Buzz | — | https://opengameart.org/content/electric-buzz |
| Buzz Grid Sounds | — | https://opengameart.org/content/buzz-grid-sounds |

Müzikler (`ses/muzik`) sentezdir: `python sanat/araclar/ses_uret.py`.
Bütün efektler, döngüler ve ortam sesleri gerçek kayıttır (sentez yok):
- ilk paketlerden seçim: `sanat/araclar/ses_yerlestir.py`
- şimşek, kıvılcım, kepenk, vardiya, yükseliş, tren, ocak, bant, buhar, lamba, rüzgâr, dalga ve
  aksiyon sesleri (alarm, gözcü, fark, kayıp, çatırtı, çökme, dalga, sel): `sanat/araclar/ses_gercek.py`
