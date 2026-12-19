# Üretilecek sanat (Bölüm 2 revizesi → Bölüm 5)

Oyun bu dosyaları **bulamazsa kendi prosedürel çizimine döner**: hepsi isteğe bağlı, oyun şu an onlarsız çalışır.
Bir dosya doğru adla `sanat/` altına konduğu an oyun onu kullanır (kod değişikliği gerekmez).

Ortak kurallar (mevcut hattın aynısı, bkz. `sanat/codex_metro/istem.txt`):
- Codex / GPT görüntü, **düz #00FF00 yeşil fon**, `sanat/araclar/kes.py` ile keylenip kesilir.
- Mürekkep-guaş film-noir, **tam gri** (renk yok), pixel art değil, 3D değil, yazı/logo yok.
- Düz yan görünüş (ortografik), sahnede gölge yok.
- Her klasördeki `istem.txt` hazır istemdir: `powershell -File sanat/araclar/codex_tek.ps1 sanat/<klasör>`.

Sütunlar: **Dosya** = `sanat/` altındaki yol · **Oran** = genişlik:yükseklik (oyun genişliğe göre ölçekler) ·
**Kullanıldığı yer** = hangi script/düğüm okuyor.

## Bölüm 2 revizesi — `sanat/codex_bolum2/`

| Dosya | Oran | Ne | Kullanıldığı yer |
|---|---|---|---|
| `kare/metro_vagon.png` | 3:1 | Boş eski metro vagonu, yan görünüş, kapılar kapalı, pencereler **boş/şeffaf değil koyu gri** (oyun ışığı kendisi ekler) | `metro_train.gd` (Train) |
| `doku/tunel.png` | yatay dikişsiz, ~2:1 | Tünel oyuğunun iç duvarı: islenmiş beton kemer kaburgaları, kablo rafı | `metro_train.gd` |

## Bölüm 3 — döküm fabrikası — `sanat/codex_bolum3/` (prop) + `sanat/codex_bolum3_doku/` (doku)

| Dosya | Oran | Ne | Kullanıldığı yer |
|---|---|---|---|
| `kare/ocak.png` | 4:3 | Döküm ocağı: tuğla kaplı çelik gövde, **ağzı üst ortada** (açık, kor rengi yok, gri), önde dökme kapak | `lamp.gd` fixture 5 (Furnace) |
| `kare/disli.png` | 1:1 | Büyük çelik dişli çark, **tam ortalı** (oyun döndürür), 5 kollu | `decor.gd` spin (Gear1-3) |
| `kare/pota.png` | 1:0.9 | Erimiş metal potası (askı kulplu kova), üstte açık ağız | `decor.gd` smoke (Ladle) |
| `kare/kalip.png` | 1:0.6 | Döküm kalıbı / külçe kasası, içinde soğuyan metal | `decor.gd` (Mold1-2) |
| `kare/zincir.png` | 1:4 | Dikey sarkan vinç zinciri | `decor.gd` (Chain1-2) |
| `kare/kanca.png` | 1:1.6 | Vinç kancası ve makara bloğu | `decor.gd` (Hook1-2) |
| `kare/fabrika_pencere.png` | 1:1 | Kemerli, çelik kayıtlı yüksek fabrika penceresi, bazı camlar kırık, dışarısı karanlık gece + uzak baca siluetleri | `factory_back.gd` |
| `doku/fabrika_duvar.png` | yatay dikişsiz ~2:1 | İsli fabrika tuğla duvarı, perçinli çelik kolon izleri | `factory_back.gd` |
| `doku/celik.png` | yatay dikişsiz ~4:1 | Perçinli çelik sac zemin / kat döşemesi (kenarı açık) | `block.gd` style 8 "Celik" |
| `doku/bant.png` | yatay dikişsiz ~8:1 | Taşıyıcı bandın lastik paletleri (yan görünüş, ince şerit) | `block.gd` style 7 "Bant" (kayarak akar) |

## Bölüm 4 — fırtınalı çatılar — `sanat/codex_bolum4/`

| Dosya | Oran | Ne | Kullanıldığı yer |
|---|---|---|---|
| `kare/su_deposu.png` | 2:3 | Ahşap su deposu: konik çatılı fıçı, 4 çelik ayak + çapraz destek, **ayakların arası boş** (oyuncu altına sığınır; tank gövdesi dokunun üst ~%55'i) | `decor.gd` (Tank, Tank2) |
| `kare/tente.png` | 3:1 | Çizgili kumaş sundurma, fistolu ön kenar | `decor.gd` (Tente1-6) — çarpışmayı altındaki ince çelik blok verir |
| `kare/klima.png` | 1:0.7 | Çatı klima ünitesi, yuvarlak pervane ızgarası | `decor.gd` (Ac1-2) |
| `kare/anten.png` | 1:2.6 | TV anteni direği, 4 yatay kol | `decor.gd` (Ant1) |
| `kare/paratoner.png` | 1:4 | Paratoner: ince sivri çubuk, küçük taban, iki gergi teli | `decor.gd` (Rod, pano direkleri) |
| `kare/baca.png` | 1:2.2 | Tuğla baca, metal şapka, tepesi isli | `decor.gd` smoke (Chim1-3) |

Not: tabelalar (`OTEL`) yazı olarak çizilir, görsel gerekmez. Arka plan şehir `doku/sehir` mevcut.

## Bölüm 5 — deniz feneri — `sanat/codex_bolum5/`

| Dosya | Oran | Ne | Kullanıldığı yer |
|---|---|---|---|
| `kare/fener_mercek.png` | 1:1.6 | Fresnel mercek: prizma halkalı cam silindir, pirinç çerçeve, ortada sönük ampul (**ampul dokunun ~%55 yüksekliğinde**) | `lamp.gd` fixture 6 (Lighthouse) |
| `kare/fener_kubbe.png` | ~2:1 | Fener odası: dökme demir çerçeveli cam paneller + kubbe + havalandırma topu; **camlar boş (yeşil)**, mercek arkadan görünsün | `tower_back.gd` |
| `kare/fener_pencere.png` | 1:1.8 | Kalın taşta küçük kemerli pencere, demir parmaklık, dışarısı gece | `tower_back.gd` (8 pencere, ışın geçince parlar) |
| `doku/fener_tas.png` | kare, 4 yönde dikişsiz | Fener kulesinin kavisli taş örgüsü | `tower_back.gd` (yoksa `doku/tas`) |
| `kare/liman_direk.png` | 1:12 | İnce çelik kafes liman direği, tepede küçük platform (lamba yok, projektör oyunda) | `decor.gd` (Mast) |
| `kare/baba.png` | 1:1 | Dökme demir iskele babası | `decor.gd` (Bollard1-2) |
| `kare/can_simidi.png` | 1:1 | Can simidi, halat ilmekli, tam karşıdan | `decor.gd` (Ring) |
| `kare/halat.png` | 4:1 | Yerde kangal halat | `decor.gd` (Rope) |
| `kare/kaya.png` | ~2:1 | Islak, koyu deniz kayası, düz taban | `decor.gd` (Rock1-2) |

Deniz (`sea.gd`), dalgalar ve yansımalar prosedüreldir; görsel gerekmez.

---

## Aksiyon — gözcü dron ve helikopter (isteğe bağlı) — `sanat/codex_aksiyon/`

Şimdilik oyun bunları kodla çiziyor; dosya gelince otomatik onu kullanır.

| Dosya | Oran | Ne | Kullanıldığı yer |
|---|---|---|---|
| `kare/gozcu.png` | 2:1 | Küçük gözetleme dronu, yandan, dört pervaneli yassı gövde, **altta ortada yuvarlak far** (sönük gri; ışığı oyun ekler) | `gozcu.gd` (Bölüm 2 ve 3, Drone) |
| `kare/helikopter.png` | 3:1 | Polis helikopteri, yandan, **sağa bakıyor**, altında projektör (sönük gri), pervane ince çizgi | `gozcu.gd` heli (Bölüm 4, Heli) |

## Özet: toplam 29 dosya

| Bölüm | Prop (`kare/`) | Doku (`doku/`) |
|---|---|---|
| 2 revize | metro_vagon | tunel |
| 3 | ocak, disli, pota, kalip, zincir, kanca, fabrika_pencere | fabrika_duvar, celik, bant |
| 4 | su_deposu, tente, klima, anten, paratoner, baca | — |
| 5 | fener_mercek, fener_kubbe, fener_pencere, liman_direk, baba, can_simidi, halat, kaya | fener_tas |
| aksiyon (isteğe bağlı) | gozcu, helikopter | — |

İçe aktarma: Codex çıktısını `python -I sanat/araclar/kes.py ...` ile kes, dosyayı tablodaki yola koy,
Godot'yu bir kez aç (içe aktarır). Ölçü/oran farklı olursa oyun genişliğe göre ölçekler; dönen dişli ve
fener merceği **ortalı**, ocağın ağzı **üst ortada** olmalı.


## Döküm mekaniği (sıcak oda + döküm kalıbı) — `sanat/codex_dokum/`

Mekanik: kol ve şalter çevresindeki **sıcak odada** (tavan borusundan beyaz buhar fışkırır) katı Katran 1.4 sn'de erir,
sıvı beklemekle katılaşamaz. Tek çıkış **döküm kalıbı**: Katran ağzına girer, kapak iner, pres basar, su ve buhar
fışkırır, katı döküm olarak dışarı itilir ve 4 sn tüterek serin kalır. Kod: `scripts/sicak_oda.gd`, `scripts/kalip.gd`.
Kapak, lombarın içi, pres başı, gösterge ışığı, buhar ve "SICAK" yazısı kodla çizilir; görseller yalnız gövdeleri değiştirir.

Üretim: `powershell -File sanat/araclar/codex_tek.ps1 sanat/codex_dokum` → `dokum.png`, sonra
`python -I sanat/araclar/kes.py parca sanat/codex_dokum/dokum.png dokum_kalip,dokum_silindir,buhar_boru,sicak_levha`

| Dosya | Oran | Ne | Kullanıldığı yer |
|---|---|---|---|
| `kare/dokum_kalip.png` | 1.3:1 | Perçinli dökme demir kalıp kutusu; **lombar genişliğin %30'unda, yüksekliğin %45'inde**, **açık ağız sağ altta** (genişliğin sağ %30'u, alt yarı, içi koyu boş), üst ortada piston yuvası | `kalip.gd` gövde (yon -1'de aynalanır) |
| `kare/dokum_silindir.png` | 1:1.3 | Kısa, kalın, perçinli hidrolik silindir gövdesi; üstte flanş, altta mil çıkış bileziği, mil yok | `kalip.gd` silindir |
| `kare/buhar_boru.png` | yatay dikişsiz ~8:1 | Tavan buhar borusu, ortada cıvatalı flanş ve aşağı bakan küçük meme | `sicak_oda.gd` (döşenerek) |
| `kare/sicak_levha.png` | 2.8:1 | Köşeleri vidalı, kenarı kırık emaye uyarı levhası; sol üçte birde termometre simgesi, **sağ üçte ikisi boş** (yazıyı oyun ekler) | `sicak_oda.gd` levha |


## Elle (kodla) çizilen asset'ler — Bölüm 1–5 yeni kısımlar

Bunlar şu an oyunda **kodla çiziliyor**. Dosya doğru adla `sanat/kare/` altına konunca oyun onu kullanır,
yoksa kod çizimi aynen sürer (`Pal.kare` / `Pal.kare_anim`). Kayıp Damlalar (ek bölümler) bu listede yok.

Her klasörde hazır `istem.txt` + `refs.txt` (stil referansı `kasa.png`, `durak.png`) var:
`powershell -File sanat/araclar/codex_tek.ps1 sanat/<klasör>` → çıktıyı aşağıdaki komutla kes.

### 1. Yolcular (Bölüm 2 peron) — `sanat/codex_yolcu/`
Kesme: `python -I sanat/araclar/kes.py sira sanat/codex_yolcu/yolcu.png yolcu0:6,yolcu1:6,yolcu2:6,yolcu3:6`

| Dosya | Ne | Oyunda |
|---|---|---|
| `kare/yolcu0_0..5` | Paltolu, fötr şapkalı adam, yürüyüş (6 kare) | `yolcu.gd` tip 0 |
| `kare/yolcu1_0..5` | Trençkotlu kadın, kapalı şemsiye baston gibi | tip 1 |
| `kare/yolcu2_0..5` | Ceketli genç, çapraz omuz çantası | tip 2 |
| `kare/yolcu3_0..5` | Paltolu fötrlü yaşlı adam, evrak çantası | tip 3 |
| `kare/yolcu<tip>_dur` (isteğe bağlı) | Dururken (saatine bakıyor) tek kare | bekleme anı; yoksa yürüyüş karesi |

Bekleme kareleri: `sanat/codex_yolcu_dur/` (referans: yürüyüş sayfası) →
`python -I sanat/araclar/kes.py parca sanat/codex_yolcu_dur/yolcu_dur.png yolcu0_dur,yolcu1_dur,yolcu2_dur,yolcu3_dur`

Oyun boyu 134 px (ayak tabanı = zemin), sağa bakar; sola giderken aynalanır. Işığı kesen çarpışma şekli değişmez.

### 2. Sıçan (Bölüm 1 tünel) — `sanat/codex_sican/`
Kesme: `python -I sanat/araclar/kes.py sira sanat/codex_sican/sican.png sican:6`

| Dosya | Ne | Oyunda |
|---|---|---|
| `kare/sican_0..5` | Kambur kanal sıçanı koşusu, kuyruk dahil ~2.8:1, sağa bakar | `sican.gd`; 18 px boy, gözün parıltısını oyun ekler |

### 3. Metro / kanal / fener propları — `sanat/codex_elcizim_metro/`
Kesme: `python -I sanat/araclar/kes.py parca sanat/codex_elcizim_metro/metro_proplar.png kablo_uc,sinyal_direk,metro_nis,vana_govde,vana_cark`

| Dosya | Oran | Ne | Oyunda |
|---|---|---|---|
| `kare/kablo_uc` | 1:2.5 | Aşağı sarkan kopuk kablo ucu, soyulmuş teller | `kivilcim_kablo.gd` (B1), kıvılcımı oyun çizer |
| `kare/sinyal_direk` | 1:5.3 | Sinyal direği: **mercek üstten %13.5'te**, sağda **%67–78 arası şalter kutusu** (kolsuz) | `sinyal_hatti.gd` (B2), ışığı ve kolu oyun çizer |
| `kare/metro_nis` | 0.53:1 | Tünel duvarında kemerli boş güvenlik nişi, iki yanda tehlike şeridi | `sinyal_hatti.gd` nişler |
| `kare/vana_govde` | 0.39:1 | Dikey boru + vana gövdesi, **çark yuvası üstten %25'te**, çarksız | `vana.gd` (B5 kule) |
| `kare/vana_cark` | 1:1 | Dört kollu el çarkı, tam ortalı (oyun döndürür) | `vana.gd` |

### 4. Döküm propları (Bölüm 3) — `sanat/codex_elcizim_dokum/`
Kesme: `python -I sanat/araclar/kes.py parca sanat/codex_elcizim_dokum/dokum_proplar.png vinc_araba,vinc_plaka,ince_pres_kafa,ince_pres_mil,kilit,anahtar`

| Dosya | Oran | Ne | Oyunda |
|---|---|---|---|
| `kare/vinc_araba` | 1.85:1 | Tavan vinci arabası, üstte iki tekerlek | `vinc_kancasi.gd` |
| `kare/vinc_plaka` | 5.4:1 | Vince asılı çelik taşıma plakası (üstüne basılır) | `vinc_kancasi.gd` |
| `kare/ince_pres_kafa` | 2.5:1 | İnce pres başı, ortada boş gösterge yuvası (ışığı oyun çizer) | `ince_pres.gd` (zamana karşı parkur) |
| `kare/ince_pres_mil` | 1:16 | Parlak piston mili, dikey esnetilir | `ince_pres.gd` |
| `kare/kilit` | 0.6:1 | Perçinli kilit plakası, büyük anahtar deliği | `kilit.gd` (anahtar kapısı) |
| `kare/anahtar` | 2.2:1 | Katrandan dökülmüş siyah anahtar, halka solda | `anahtar_iz.gd` (oyuncunun üstünde) |

Zaten var olan kareler de kullanılıyor: pota (`kare/pota`) ve vinç kancası (`kare/kanca`).
Işık, su, sel, fırtına, rüzgâr, erimiş metal, karanlık ve kıvılcım **efekt** olduğu için kodda kalır, görsel gerekmez.
