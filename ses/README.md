# Katran — Ses Efektleri (`res://ses/`)

`scripts/sfx.gd` aşağıdaki dosya adlarını `.ogg`, `.wav` veya `.mp3` olarak otomatik yükler. Dosya henüz yoksa oyun sessizce devam eder.

## Gerekli Ses Slotları ve Atmosfer Kılavuzu

| Dosya | Nerede Çalar | Önerilen Stok Karakteri (Sırıtmayan / Noir) |
| :--- | :--- | :--- |
| `ortam.ogg` | Bölüm boyu döngü | Hafif gece yağmuru + uzaktan kanalizasyon damlaması / düşük uğultu (loop) |
| `adim.ogg` | Katı yürüme adımı | Islak taş/beton üzerinde kısa, boğuk adım (pitch jitter ile tekdüze olmaz) |
| `sivi_hareket.ogg` | Sıvı sürünme | Hafif yapışkan katran/çamur kayma sesi (çok kısık, boğuk) |
| `zipla.ogg` | Zıplama | Kısa yumuşak hava/kütle hareketi (arcade "boing" değil) |
| `inis.ogg` | Yere iniş | Düşüş hızına göre şiddeti artan tok darbe |
| `cizirti.ogg` | Işık altında ısınma | İnce, giderek artan sıcak yüzey/buhar cızırtısı (loop) |
| `erime.ogg` | Sıvıya dönüşme & sıvı inişi | Yoğun sıvı yayılması / boğuk sıçrama |
| `katilasma.ogg` | Tekrar katılaşma | Düşük frekanslı yoğunlaşma / tok kapanma |
| `kol.ogg` | Duvar kolu çekme | Ağır paslı metal şalter/kol mekanizması ("klank") |
| `kapi.ogg` | Çelik bölme kapısı | Ağır sürgülü demir kapı sürtünmesi |
| `kivilcim.ogg` | Kopuk kablo kıvılcımı | Kısa elektrik arkı / cızırtı (oyuncu mesafesine göre kısılır) |
| `lamba.ogg` | Titreyen ampul | Kısa floresan / ark lambası vızıltısı (oyuncu mesafesine göre kısılır) |
| `kontrol.ogg` | Kontrol noktası | Çok hafif, düşük tonlu karanlık yankı |
| `cikis.ogg` | Logar / bölüm çıkışı | Ağır metal kapak sesi + kısa atmosferik yankı |

## Önerilen Ücretsiz CC0 Kaynaklar
- **Kenney.nl (CC0):** `https://kenney.nl/assets` — özellikle *Impact Sounds* (`inis`, `kol`, `kapi`), *RPG Audio* (`adim`, `sivi_hareket`, `erime`), *Sci-Fi Sounds* / *Digital Audio* (`cizirti`, `kivilcim`, `lamba`).
- **OpenGameArt.org (CC0 / Public Domain):** `water drip`, `sewer`, `slime`, `metal door`, `electricity` aramaları.
- **Freesound.org (CC0 filtresi ile):** `rain sewer ambience loop`, `tar slime`, `heavy metal shutter`.
