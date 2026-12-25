# Hikâye: renkler ve makine

## Öykü
1. **Renkli dünya.** Şehir renkliydi; ışık ılıktı, Katran'ı yakmazdı.
2. **Ak.** Şehrin ucundaki beyaz fenerde Katran'ın renk zıttı Ak yaşar (porselen beyazı gövde, siyah gözler, alet kemeri).
   Renklerden nefret eder ve fenerin tepesine renk söndürme makinesini kurar.
3. **Şalter.** Ak şalteri indirir. Renkler fenerden yayılan bir dalgayla silinir (`shaders/renk_sil.gdshader`),
   şehir oyunun gri dünyasına döner. Renk gidince ışık bembeyaz kesilir ve Katran'ı eritmeye başlar.
4. **Damlalar.** Suya sinen renk kurtulmuştur: gri dünyadaki tek renkli şey **renk damlalarıdır**.
   Katran yol boyu damla toplayıp fenere gider (Bölüm 1–5).
5. **Final.** Fenerin tepesinde Ak ve makine. Katran damlaları makinenin üç cam deposuna fırlatır; depolar patlar,
   hapsolan renkler şehre geri döner. Ak bir çiçeği, kabul ettiği ilk rengi alır.

Önsöz "Yansıma" (Ak'la oynanan bölüm) menüde ayrı bölüm olarak durur; Yeni Oyun hikâyeyi Bölüm 1'den, giriş ara sahnesiyle başlatır.

## Ara sahneler (`scripts/hikaye.gd`, `scripts/ara_sahne.gd`)
- Stil (2026-12-20): noir foto-roman (Max Payne ara sahnelerindeki gibi boyanmış fotoğraf hissi, sert tek kaynaklı ışık,
  derin siyahlar, hafif grain). Sayfa düz siyah, paneller ince açık çerçeveli ve vinyetli; anlatı kutusu yarı saydam
  siyah üstüne daktilo yazısı (Courier New, yoksa oyunun yazısı) ve yazarken imleç.
- Foto-roman sayfaları: paneller sırayla belirir, anlatı kutusu daktilo gibi akar, Ak konuşma balonuyla konuşur
  (Katran'ın ağzı yok, konuşmaz). Boşluk/Enter/tık sıradaki, Esc ara sahneyi geçer.
- Bir bölüme önceki bölümden ya da Yeni Oyun'dan girilirken önündeki ara sahne oynar (`Hikaye.ONCE`).
  Aynı bölümü yeniden başlatmak, menüden Devam / Bölümler girişi oynatmaz.
- Sahneler: `giris` (Bölüm 1 önü, 3 sayfa), `metro`, `dokum`, `firtina`, `fener` (bölüm araları), `boss` (final önü), `son`.
- Paneller 1536x1024; sayfada bundan büyük gösterme (en çok 0.802 x 1.0), kareyi 3:2'ye yakın tut, yüzü kesme.
- Kayıp Damlalar kareleri (`e1`..`e4`) oyunun dokularından kurulur: `sanat/araclar/ek_panel.gd`.
- Oyun bitince ana menüdeki şehir renklenir: `doku/sehir_renkli.png` (`sanat/araclar/sehir_renkli.gd` üretir).
- Panel sanatı `sanat/hikaye/panel/*.jpg` (uzun kenar 1536; `b1_damla` dikey 1024x1536). Bütün paneller Codex
  gpt-6.3-astra ile `sanat/hikaye2` altında üretildi: istemler ve ortak stil `hikaye2/hazirla.py` içinde, karakter sheet'leri
  `sheet_katran2` ve `sheet_ak2`. Üretim: `python -I hazirla.py`, sonra `sanat/araclar/kuyruk2.sh <klasör> <ad>.png ...`;
  oyuna alma: `python -I sanat/hikaye2/panele_al.py [ad...]`. Eski çizgi roman istemleri `sanat/hikaye` altında duruyor.
- Panel yeniden üretilince `hikaye.gd`'deki `hiza`, `odak` (renk_sil), konuşma balonu yeri ve `yazi_alt` yeni kadraja göre
  ayarlanmalı: yazı kutusu ve balon yüzü kapatmasın.
- Hata ayıklama: `godot --path . res://scenes/ara_sahne.tscn -- --ara=giris --shot=D:/x.png --shot_at=20`.

## Renk damlaları (`scripts/renk_damlasi.gd`)
- Bölüm 1–5'te her kontrol noktasının biraz ilerisinde bir damla (toplam 35). Açılışta zemine oturur.
- Toplanan damla kayda yazılır (`ayar.cfg [damla]`), Yeni Oyun sıfırlar. Sağ üstte sayaç (`Oyun.cephane`).

## Bölüm 6–20: fenerin altındaki fabrika
- Bölüm 5'in sonunda Ak kapağı açar, Katran fenerin altındaki fabrikaya düşer; Bölüm 20'den tekrar tepeye çıkar.
- 6–20 bulmaca bölümleridir: her oda tek ekran, her bölümün kendi mekaniği var, koridor yok.
  6 Bölünme (Q: parça bırak / geri çağır), 7 Terazi, 8 Taşkın (su seviyesi), 9 Karanlık Depo (raylı fener, ışık gözü),
  10 Büyük Ocak (parçayı kütüğe çeviren kalıp), 11 Vinç (mıknatıs kütüğü, parçayı ve Katran'ı taşır), 12 Vakum (makaslı boru),
  13 Donma (buz, su çekilse de asılı kalır), 14 Dönen Oda, 15 Mancınık (açısı ayarlanır), 16 Sigorta (sayılı, elde taşınır),
  17 Yankı (hareketini kaydedip tekrarlayan gölge), 18 Akım (devreyi sıvı katran ya da kütük kapatır), 19 Ayna (huzme),
  20 Fenere Çıkış (hepsinin birleşimi).
- Odalar `araclar/bolum/b/bNN.py` dosyalarındadır: `python araclar/bolum/yap.py 11` sahneyi ve bot planını yeniden yazar.
- Çözüm botu: `bash araclar/bolum/tek.sh level_11` (tüm bölüm) ya da `tek.sh level_11 0 2` (yalnız o odalar).
  Kestirme araması (rastgele oyuncu): `bash araclar/bolum/maymun.sh "6 7" 400 1`. Resimler: `bash araclar/bolum/bak.sh 11 cikti.jpg`.
- `bolumler.py` / `odalar.py` eski koridor bölümlerinin üreticisidir, artık kullanılmaz.

## Final (`scenes/level_21.tscn`, `scripts/boss.gd`)
- Bölüm 20'nin çıkışı finale geçer.
- **F** (ya da J / sol tık) basılı: nişan, bırakınca atış. Açı W/S ya da fare; güç çubuğu dolup boşalır. Yalnız katıyken.
- Her depo 3 damlada kırılır; kapağı inik depoya damla işlemez.
- **Ak** Katran'ın durduğu yere renkli boya topu atar (`scripts/ak_top.gd`). Düşeceği yer yerde işaretlenir.
  Kırılan her depoda dizideki top sayısı artar (1, 2, 3). Ayarlar: `boss.gd` `TOP_*`.
- Ampul güveleri (bütün bölümlerde) ışık yerine **renksiz** top atar (`ampul_guve.gd top_atar`); boyanınca damla bırakır.
- Top Katran'ı ısıtır; iki isabet üst üste gelirse eritir. Kasa ve platformlar topu keser.
- Tavan lambaları ilk depo kırılınca devreye girer (uyarıyla kekeler).
- Damla biterse odanın köşelerinde yedek damla belirir; final hiç kilitlenmez.
- Üç depo kırılınca makine patlar, ekranı renk dalgası kaplar, `son` ara sahnesi oynar, sonra ana menü.
- Makine sanatı: `sanat/codex_makine` (Codex), `sanat/kare/makine_govde`, `depo`, `depo_catlak`, `depo_kirik`.
- Testler (yerel `_inceleme/`): `test_boss.gd`, `test_hikaye.gd`, `test_damla.gd`.
