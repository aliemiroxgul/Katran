# Katran — prototip

Işıkta eriyen siyah yaratık. Godot 4.7, tek renk (gri) palet, pixel art yok: her şey vektör/prosedürel çizim + HDR glow.

## Kurallar
- Işık konisinde ısı dolar (1.3 sn) -> sıvıya dönüşür.
- Sıvı: yavaş, zıplayamaz; ızgara/logar (fizik katmanı 2) ve dar deliklerden geçer.
- Sıvılık 5 sn, sadece karanlıkta sayar. Bitince üstte yer varsa katılaşır.
- Kapı kolunu sadece katı beden çeker (E).
- Işınlar raycast ile kırpılır: kasa/duvar arkası gerçek gölge.

## Dosyalar
- scripts/creature.gd — oyuncu (katı/sıvı, ısı, çizim)
- scripts/lamp.gd — ışık (sokak lambası, ampul, sallanan ampul, ay ışığı)
- scripts/grate.gd — ızgara / logar / duvar menfezi
- scripts/block.gd, door.gd, lever.gd, zones.gd, sign.gd, neon_sign.gd, city.gd, sewer_back.gd
- scripts/pal.gd — palet
- scenes/level_01.tscn — bölüm 1 (sokak -> kanalizasyon -> logar çıkışı)
- referans/ — Gemini taslakları

Hata ayıklama: `-- --spawn=1700,480` başlangıç noktası, `-- --demo` otomatik sağa yürür.

## Sanat hattı (2026-12-18)
Codex (GPT görüntü) yeşil fonda çizer, `sanat/araclar/kes.py` keyler ve böler.
- `sanat/codex_*/istem.txt` — her görselin istemi; ortak stil bloğu: mürekkep-guaş noir, tam gri, pixel art yok.
- `sanat/kare/` — sprite'lar: yaratık kareleri (yurume_0-5, ziplama_0-2, erime_0-5, surunme_0-3), prop'lar.
- `sanat/doku/` — yatayda dikişsiz döşenen dokular: beton, taş, tuğla, tahta, kanal_duvar, sehir.
- `shaders/katran.gdshader` — yaratığa titreşim, ısınınca akma, iç kenar ışığı ve parlayan gözler.
- Yeni görsel: `powershell -File sanat/araclar/codex_tek.ps1 <klasör>` (yedek koşucu yok, çift kota harcamaz).
Hata ayıklama: `-- --shot=D:/x.png` 2 sn sonra tek ekran görüntüsü alıp çıkar.

### Animasyon seti 2 (Codex gpt-6.3-astra)
`sanat/anim_*` klasörleri: bekleme+iniş, 8 kare yürüme, 6 kare zıplama, sıvı sürünme+düşen damla, kol çekme+ışıktan irkilme.
Kesim: `python -I sanat/araclar/kes.py sira <sheet> "ad:n,ad:n" sanat/olcu.json` (sıra başına bir ad, kütle merkezine hizalı).
`codex_tek.ps1` artık masaüstü Codex'in codex.exe'sini kullanır (npm CLI 0.165 gpt-6.3-astra'yı açmıyor).
`yurumeb_0` ve `surunmeb_0` yoksa oyun ilk sete döner.


## Bölüm 2: metro / trafo (`scenes/level_02.tscn`)

- Bölüm 1'de lambalar ölü (`off = true`); yalnız logar ağzındaki dar, yanıp sönen ışık sütunu
  (`beam_width`) yanar. Çıkışa girince yaratık o sütunda kendiliğinden yükselir, ekran kararır,
  bölüm 2 açılır (`zones.gd`: `next_scene`, `beam_path`).
- Işık yine eritir. Işıkta kalan sıvı **buharlaşır** (`vapor_time`): gaz yükselir, ızgaralardan
  yukarı süzülür (sıvı aşağı süzülür). Işıkta gaz sayacı dolu kalır; karanlıkta `gas_duration`
  bitince yoğuşup katılaşır.
- Şalter (`lever.gd`, `look = "salter"`, `lamp_paths`) kepengi açar, projektörü söndürür.
- Işık merdiveni: üst üste ızgaralar, her birinin altında kafesli lamba; gaz sütun boyunca çıkar.
- Yeni sanat (Codex gpt-6.3-astra): `sanat/codex_metro` (kafes lamba, projektör, şalter, kepenk,
  trafo), `sanat/anim_gaz` (6 karelik gaz bulutu). Referanslar: `referans/level2*`.

### Bölüm 2 revizesi
- Alt kattaki şalter bölümünde arka duvarda tünel oyuğu: arada bir boş metro treni geçer
  (`metro_train.gd`), kamera hafifçe sarsılır (`Pal.add_shake`), tavandan toz dökülür.
- Tavandaki düz siyah dolgu tuğla oldu; trafolardan buhar, alt katta tavan damlaları.
- Çıkış: tavandaki ızgaradan inen yanıp sönen ışık sütunu yaratığı Bölüm 3'e taşır
  (sonraki sahne yoksa `zones.gd` bölüm sonu kartına döner).
- Üretilecek sanat: `sanat/GEREKEN_ASSETLER.md`.

## Bölüm 3: döküm fabrikası (`scenes/level_03.tscn`)
- **Vardiya lambaları** (`lamp.gd`: `cycle_on`, `cycle_off`, `cycle_phase`): düzenli yanar/söner;
  yanmadan önce sönük kekeleyerek uyarır (uyarı eritmez).
- **Taşıyıcı bant** (`block.gd` style 7, `belt_speed`): üstündeki katıyı ve sıvıyı taşır.
- Pres sırası bandın üstünde: pres eritir, bant sıvıyı dar geçitten (24 px) geçirir.
- **Ocak** (`lamp.gd` fixture 5, yukarı bakan ışık): ağzında eriyip buharlaşan gaz ızgaradan üst kata çıkar.
- Üst kat: ters akan bant + vardiya lambaları, şalter projektörü söndürüp kepengi açar, çatı penceresinden ışık sütunu.
- Yeni arka plan `factory_back.gd`; süslerde dönen dişli ve tüten pota (`decor.gd`: `spin`, `smoke`).
  Sanatı gelmemiş süsler prosedürel yedek siluetle çizilir.

## Bölüm 4: fırtınalı çatılar (`scenes/level_04.tscn`)
- **Fırtına** (`storm.gd`): şimşek çakınca başının üstü açık yaratık KATI ise erir, SIVI ise buharlaşır.
  Vurunca `simsek_carpma_*` sesi çalar, müzik ve yağmur bir an kısılır (`ses.gd`).
  Dallı yıldırım (`simsek.gd`) gökten yaratığa iner; siperdeyse onu koruyan tentenin üstüne düşer.
  Üstü kapalılık yukarı ışın atılarak bulunur (sundurma, su deposu, pano korur; ızgara korumaz).
- Yağmur altında açıkta kalan sıvı kurumaz (katılaşmaz).
- Şimşekten önce gök gürler (`city.gd`: `warn_time`, `strike_min/max`, `first_strike`): yer titrer,
  bulutlarda sönük çakmalar, açıktaysan gövdende kıvılcım. `City.strike_id` her çakmada artar.
- Bulmaca: paratonerin dibinde iki çakma bekle (eri, buharlaş), gaz balkon ızgarasından yüksek çatıya çıkar.
- Pano altında sallanan ampul, yanıp sönen çatı lambaları, bulut aralığından inen ay ışığı -> Bölüm 5.

## Bölüm 5: deniz feneri (`scenes/level_05.tscn`) — son
- İskele: dönen liman projektörü (`lamp.gd`: `spin_speed`, `burn` = ısıtma gücü) açıkta kalanı hızla eritir;
  kasaların ışın izlemeli gölgesine sığın. Suya düşen (`sea.gd`) kontrol noktasına döner.
- Kule kesiti (`tower_back.gd`): basamaklar, kafes lamba + ızgara gaz merdiveni, çözücüyle eriyip
  alttan sızılan bölme, sallanan lambalar.
- Son şalter (`lever.gd`: `finish_level`, `cascade`): fener dahil tüm ışıklar sırayla söner, oyun biter.
- Kule tepesindeki fener gökyüzünü tarar (eritmez); kule pencereleri ışın geçerken parlar.

Sıra: Bölüm 1 → 2 → 3 → 4 → 5 (her çıkış `next_scene` ile bir sonrakine bağlı).
Üretilecek sanatın tam listesi: **`sanat/GEREKEN_ASSETLER.md`**.
## Başlatma
`KATRAN-OYNA.bat` dosyasına çift tıkla (görüntü sorunluysa: `KATRAN-OYNA.bat uyumlu`).

## Performans
- Daire, yay ve eğriler `scripts/ciz.gd` ile çizilir (`Ciz.daire`, `Ciz.yay`, `Ciz.egri`). Godot'un
  `draw_circle` / `draw_arc` / `draw_polyline` çağrıları her karede yeni ekran kartı tamponu açıp oyunu donduruyordu.
- Ayarlar → GÖRÜNTÜ KALİTESİ: Düşük (720p), Normal, Yüksek (4x kenar yumuşatma).

## Kayıp Damlalar (yan hikâye, `scenes/ek_01..ek_04.tscn`)
- Yerel sürümün itilebilir kasa, basınç plakası, asansör, boru, lazer, soğuk hava ve buhar bulmacaları.
- Ana menüden hep açıktır, hikâye bölümlerinin kilidini etkilemez. Gazken W yukarı, S aşağı.

## Kontrol noktası kaydı ve jenerik
- "Devam et" son kontrol noktasından açar; çekilmiş kollar hatırlanır (`oyun.gd`: `nokta_kaydet`).
- Final → SON → `scenes/jenerik.tscn` → menü. Ekip adları `scripts/jenerik.gd` içindeki `SATIRLAR` listesinde.

## Ana menü, duraklatma, ilerleme
- Oyun `scenes/menu.tscn` ile açılır: Devam / Yeni oyun / Bölümler / Ayarlar / Çıkış.
- **Bölümler kendiliğinden bulunur:** `scenes/level_NN.tscn` adlı her sahne listeye girer, sırası addan gelir.
  Yeni bölüm için sahne dosyası eklemek yeter. Açılan en ileri bölüm `user://ayar.cfg` içinde tutulur.
- Bölüm içinde **Esc / P**: duraklatma (devam, son noktaya dön, yeniden başlat, ayarlar, ana menü).
- `scripts/oyun.gd` (autoload `OyunSistemi`): `Oyun.git(yol)` kararıp sahne değiştirir.

## Ses (`scripts/ses.gd`, autoload `SesSistemi`)
Kod değişmeden yeni bölümde çalışır, dosya adı yeter:
- `ses/muzik/<sahne>.mp3` (ya da `.ogg`): sahne dosyasıyla aynı ad (`level_05.tscn` -> `level_05.mp3`). Yoksa önceki müzik sürer. Müzikler `sanat/araclar/beste_korku.py` ile gerçek orkestra örneklerinden (VSCO 2 CE, CC0) üretilir; örnekler repoda yok, `python sanat/araclar/orneklem_indir.py` indirir (~21 MB).
- `ses/ortam/<sahne>_*.ogg`: o sahnede döngüde çalan ortam sesleri (yağmur, makine...).
  Adında `yagmur` geçen varsa şimşekten sonra gök gürler.
- Konumlu döngüler kendiliğinden bağlanır: yanan lamba vızıltısı, `fixture 5` ocak, `art` içinde `trafo` olan Decor,
  SteamVent buhar, Solvent kaynama, `style 7` bant, MetroTrain tren. Başka bir düğüme döngü için
  meta ekle: `ses_dongu = "trafo"` (dosya `ses/dongu/<ad>.ogg`).
- Efekt: `Ses.cal("ad", global_position)` -> `ses/efekt/ad_1.ogg, ad_2.ogg...` içinden rastgele biri.
  Editörde ve @tool scriptlerde güvenli. Taban seviyeler `Ses.VAR_DB`.
- Vardiya lambası yanınca kontaktör sesi; fırtına uyarısında uzak gürleme, çakınca yakın yıldırım.
- Müzik ve sentez efektler Python ile üretilir (dikişsiz döngü): `python sanat/araclar/ses_uret.py [level_05 ...]`.
  Yeni bölüm müziği için `ses_uret.py`'ye bir `p_bolumN()` ekle. İndirilen CC0 sesler: `ses/KAYNAKLAR.md`.

## Aksiyon, ışık ve yazı güncellemesi (2026-12-19)

- **Gözcü dron** (`scripts/gozcu.gd`, Lamp'tan türer): iki sınır arasında devriye gezer, ışığı yakmaz.
  Katı Katran'ı görünce "FARK EDİLDİN" der, kısa kilitlenmeden sonra ışığı yakmaya başlar ve kovalar.
  Gölgeye saklanırsan izini kaybeder; eriyen Katran'ı bırakır (kovalamaca sonsuz sürmez).
  Bölüm 2 (şalter salonu), Bölüm 3 (ocak salonu), Bölüm 4'te `heli = true` ile helikopter (çıkış koşusu).
- **Çöken zemin** (`scripts/cokme.gd`, Block'tan türer): basınca çatırdar, titrer, düşer, sonra yeniden belirir.
  Bölüm 2 üst kat, Bölüm 4 ara sokak kalası, Bölüm 5 iskele aralıkları.
- **Yükselen sel** (`scripts/sel.gd`): Bölüm 5 kulesinde oyuncu her kata çıktıkça su arkadan yükselir.
  Su kontrol noktasını asla basmaz; düşen son noktaya döner.
- **Uyarı şeridi**: `Hud.uyar("METİN", sn)` her yerden ekranın üstünde kısa uyarı gösterir.
- **Işıklar**: koniye sıcak çekirdek katmanı, kayan ışık hüzmeleri, ışığın değdiği yüzeylerde parlak çizgi,
  kaynakta ince yatay parlama, parlayan toz; bütün bölümlerde daha geniş bloom (glow seviye 2/4/6).
- **Yazı tipi**: `Pal.font(kalınlık, aralık)`. Sıra: `sanat/font/SF-Pro-Display-*.otf` → bilgisayarda kurulu
  "SF Pro Display" → depodaki Inter (OFL, SF Pro'ya en yakın açık yazı tipi). SF Pro'nun Apple lisansı dağıtıma
  izin vermediği için depoya konmaz; SF Pro Display kurulu olan bilgisayarda oyun kendiliğinden onu kullanır.
- **Yazılar** sadeleşti: kısa cümleler, büyük harf/küçük harf düzgün, HUD'da tek satır durum
  ("Işıktasın, eriyorsun", "Katılaşmana 2.7 sn"), kontroller ilk 10 sn görünür.
- **Sesler**: sentez efektlerin hepsi gerçek CC0 kayıtlarla değişti (`sanat/araclar/ses_gercek.py`,
  kaynaklar `ses/KAYNAKLAR.md`). Müzik sentez olarak kaldı.

## Dal takibi ve asset istekleri
- Yeni bölüm dalında üretilecek sanat `sanat/GEREKEN_ASSETLER.md` tablosuna yazılır
  (ilk sütun `kare/ad.png` gibi `sanat/` altındaki yol) ve her klasöre `istem.txt` + `refs.txt` konur.
- `python sanat/araclar/dal_kontrol.py`: yeni/güncellenen dalları ve dalda dosyası henüz olmayan istekleri listeler.
  Dosya dala girince istek kendiliğinden kapanır.

## Animasyon güncellemesi (2026-12-19)

- **Katran:** yürürken zemine sönen katran izleri (katıyken ayak izi, sıvıyken sürünme lekesi); sert inişte toz halkası ve sıçrayan katran; yeniden doğarken etraftan toplanan damlalar; boşta beklerken etrafa bakınma ve silkinme; ısınınca başının üstünde titreyen sıcak hava; büyük sarsıntılarda tavandan toz dökülmesi.
- **Kontrol noktası:** duvarda katran damlası işareti; etkinken nefes alır gibi parlar, ilk değişte halka ve kıvılcım.
- **Lambalar:** sönerken ampul patlaması, kıvılcım ve soğuyan tel; yanarken kekeleme.
- **Kapı / kol / pres:** kapı açılırken toz ve yanıp sönen durum lambası; kol çekilince kıvılcım; pres inince metal kıvılcımı.
- **Bölüm 4:** fırtınada takla atarak uçuşan gazete, kâğıt ve yapraklar (`ucusan.gd`).
- **Bölüm 5:** fenerin etrafında süzülen, ışık üstlerinden geçince parlayan martılar (`martilar.gd`).

## Hata düzeltmeleri (2026-12-19)

Her bölüm botla parça parça baştan sona oynatıldı (17 parça); bulunan hatalar:

- **Bölüm 1:** Çözücü birikintisi koşarak geçen Katran'ı eritmiyordu, kanalizasyona inilemiyordu; artık değince eritir. Havalandırma ızgarası duvardan 4 piksel taşıyordu, katı Katran pres ile duvar arasında oraya tünüp sıkışıyordu.
- **Bütün bölümler:** Katran bir kasanın ya da duvarın dibinde eriyince yeni gövde zemine gömülüyordu; biçim değişince en yakın boş yere kayar.
- **Bölüm 3:** Ocakta eriyip gaz olan Katran ızgaranın köşesine takılıp asılı kalıyordu; yükselirken köşeye takılınca yana kayar (köşe düzeltmesi, zıplamada da).
- **Bölüm 5:** Deniz çizimi kamera kuleye çıkınca bozuluyordu (her karede hata). Sel çok inceyken çizimi bozuluyordu. Son kontrol noktası sallanan lambanın altındaydı; doğar doğmaz eritiyordu, merdivene taşındı. Bölüm sonunda ana menüye dönüş yoktu (Enter).
- **Dron:** Yeniden doğunca kontrol noktasında kovalamaya devam edebiliyordu; artık bırakıp devriyeye döner.
- **Çıkış:** Bölüm geçişi kararmadan ani oluyordu ve iki kez tetiklenebiliyordu; yükselişte Esc menüsü açılıp "son noktaya dön" Katran'ı kilitliyordu.
- **Kontrol noktası işareti:** Damla çokgeni yinelenen nokta yüzünden bazen çizilemiyordu.

## Uzun bölümler, gaz, yazılar (2026-12-19)

Her bölüm 2–3 dakikalık olsun diye bölümlerin sonuna yeni kısımlar eklendi. Var olan mekanikler kullanıldı. Botla hatasız en hızlı geçiş süreleri ve yeni kısımlar:

- **Bölüm 1 (~50 sn):** Pres + duvar altından akma, çözücü, yanıp sönen ampul, raf üstündeki kolu pres inmeden çekme, ardından katı kalarak geçilen üç presli koridor ve üçüncü kapı.
- **Bölüm 2 (~58 sn):** Sırayla yanan üç lambalı koridor, asma kata ışıkla buhar olup çıkma ve şalter, kasaların arasında devriye gezen ikinci dron.
- **Bölüm 3 (~53 sn):** Çürük zemin (çöker, alt kata düşersin), ileri taşıyan bant ve iki pres, kanal altından sızma, ikinci ocakla yükselme. Son şalter yeni kısmın sonunda.
- **Bölüm 4 (~58 sn, yıldırıma bağlı):** Tenteli alçak çatı, çürük tahta, yıldırımla erime ve buharlaşarak yüksek çatıya çıkma, tentelerin altında saklanılan ikinci helikopter.
- **Bölüm 5 (~52 sn):** İkinci dönen projektör ve gölge veren kasalar, çözücüde eriyip iki duvarın altından sızılan depo, bekçi dronu, çatısına çıkılıp kepengi açılan depo, durmadan koşulması gereken çürük tahtalı iskele ve sallanan vinç lambası.

Bir insan oyuncu tabelaları okuyup ölerek öğrendiği için bu süreler aşağı yukarı 2–3 katına çıkar.

Diğer değişiklikler:

- **Gaz:** Tek bir yumuşak bulut yerine 16 yumuşak öbekten oluşan duman. Yükselirken öbekler aşağıdan yukarı dalga gibi kabarır, üstteki tümsekler belirginleşir ve uzar. Arkasında duman kuyrukları kalır. Işıkta kenarları aydınlanır. Yoğunlaşmaya yakın küçülür ve damlalar düşürür.
- **Yazılar:** Tabelalar, HUD, menü ve duraklatma yazıları daha parlak. Tabelaların arkasında yumuşak koyu bir zemin ve kalın siyah bir kontur var. HUD yazılarında çift kontur var.
- `bolum_ac` aracı (geliştirme sırasında kullanıldı): bir x noktasından sonraki her şeyi sağa kaydırır; kamera sınırını, arka planları, sisi, yağmuru ve denizi genişletir.

## Öğretici yazı sınırı
- Bir mekanik en çok **iki kez** anlatılır (`oyun.gd`: `OGRET_SINIR`, `ogret_izin`, `ogret_uyar`). Üçüncü karşılaşmada yazı çıkmaz.
- Tabelada `konu = "pres"` gibi mekanik adı verilir. `konu` boşsa yazı hep görünür (çıkış, hedef, hikâye yazısı).
- Sayaç kayıttadır (`user://ayar.cfg`, `[ogretici]`); **Yeni oyun** sıfırlar.

## Hikâye, ara sahneler ve final
Çizgi roman ara sahneleri, renk damlaları ve renk makinesi finali: `HIKAYE.md`.

## Animasyon ara kareleri (2026-12-20)
Karakter ve düşman animasyonlarının ara kareleri Codex gpt-6.3-astra ile çizildi (`sanat/araclar/ara_kare.py`,
işler `sanat/codex_ara`). Ara kareli ailelerde eski k. kare artık `2k`, `2k+1` aradaki pozdur. Kod kareleri eski
indeksle ister: `Pal.ak(aile, k)` (kesirli k yarım adımda akar), `_play` listeleri `Pal.seri`, kare başına nokta
tabloları `Pal.ara_px`. Aile listesi `Pal.ARA`. Yeni bir aile eklerken tabloya da yaz; dosyalar yoksa eski düzen çalışır.
