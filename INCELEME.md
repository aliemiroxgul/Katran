# Katran — oyun incelemesi (2026-12-19)

Üç model oyunu ayrı ayrı inceledi, sonra birbirinin raporunu tartıştı: AGY (Gemini 4 Neon), GPT (Codex gpt-6.3-astra) ve Claude.
İnceleme statik: kod, sahneler ve ekran görüntüleri. Oyun baştan sona oynanmadı.
"Doğrulandı" yazan maddeler kodda tekrar kontrol edildi. Satır numaraları bu commit'teki dosyalara aittir.

## 1. Düzeltilmesi gereken hatalar (öncelik sırasıyla)

**2026-12-19 gece: 12 hatanın hepsi `zitlik` dalında düzeltildi.** Duraklatma, vinç lambası, gömülme, müzik ve şimşek düzeltmeleri `_inceleme/test_duzeltme.gd` ile sınandı. Fare okları, P tuşu ve yazılar elle denenmedi.

| # | Hata | Kaynak | Düzeltme | Durum |
|---|---|---|---|---|
| 1 | Duraklatılmışken bölüm geçişi ve final zamanlayıcıları işlemeye devam ediyor: yükselişte Esc'e basılırsa sonraki bölüm menü açıkken yüklenir. | `zones.gd:37`, `lever.gd:67-70` | `create_timer(süre, false)` kullan; geçiş ve final boyunca duraklatmayı kapat. | Doğrulandı, iki model de katılıyor |
| 2 | Yükseliş veya final sırasında "Son noktaya dön": çarpışma kapalı kalıyor ve `ascending`/`finished` sıfırlanmıyor, bitiş kartı ekranda kalıyor. | `oyun.gd:193-197`, `creature.gd:423-461` | Geçiş, yükseliş ve final boyunca respawn komutlarını kilitle. | Doğrulandı |
| 3 | Sıvı ve gaza dönüşte yeni gövdenin sığıp sığmadığına bakılmıyor (28 px'ten 54 px'e büyüyor); duvar dibinde eriyen yaratık duvara gömülebilir. | `creature.gd:265-269, 305-310` | Dönüşümden önce çarpışma sorgusu yap, gerekirse yaratığı boşluğa doğru it. | İki model de katılıyor; oyunda denenmedi |
| 4 | Gaz ızgaradan çıkarken süresi biterse yoğuşma yalnız aşağıda yer arıyor; yaratık ızgaranın altına düşebilir. | `creature.gd:280-299` | Yukarıdaki konumları da dene (negatif `dy`). | İki model de katılıyor |
| 5 | Menü ile bölüm arasında 2,5 saniyeden kısa sürede gidip gelince müzik tamamen susabiliyor: eski geçişin `stop()` çağrısı yeni parçayı kesiyor. | `ses.gd:165-183` | Her oynatıcının önceki tween'ini `kill()` ile iptal et. | Doğrulandı |
| 6 | `City.flash` ve `City.warn` statik değişkenler; şimşekli olmayan sahnede sıfırlanmıyor. Şimşek anında sahne değişirse Bölüm 2, 3 ve 5'te pencereler beyaz kalabilir. | `city.gd:34-38, 50-53` | Her sahne değişiminde sıfırla. | Doğrulandı |
| 7 | Duvar ipuçları, HUD ve alttaki tuş şeridi okunmuyor; Bölüm 3'te ipucu pencerenin üstünde, Bölüm 4'te `S0` ISI çubuğuna yapışık, Bölüm 1'de boru `S5` yazısını örtüyor; AYARLAR başlığı çizgiye biniyor. | `sign.gd:14-21`, `hud.gd:51-77`, `menu.gd:139-145`, `level_01.tscn:346`, `level_04.tscn:165` | Parlaklığı artır, ince siyah gölge ekle, çakışan yazıları taşı. | Ekran görüntüleriyle doğrulandı |
| 8 | `respawn()` düşme hızını, zemin durumunu ve sıvı/gaz sayaçlarını sıfırlamıyor; düşüp doğunca sahte sert iniş sesi çıkıyor. Bölüm 4'te kamera sınırı 420 px, ölüm sınırı 1400 px; ekran bir süre boş kalıyor. | `creature.gd:216, 423-439`, `level_04.tscn:497` | Sayaçları sıfırla; ölüm sınırını kamera sınırına yaklaştır. | İki model de katılıyor |
| 9 | Bölüm 3 vinç lambası yerde duran yaratığa ulaşmıyor: ışın −410'da bitiyor, yaratığın merkezi −405. Yalnız zıplayınca değiyor. | `level_03.tscn:318-326`, `creature.gd:229-235` | `length` değerini ~380 yap; ışık kontrolünü tek nokta yerine 2–3 noktadan yap. | Doğrulandı |
| 10 | Fareyle ayar değerine tıklamak her zaman `+1` gönderiyor, ses fareyle kısılamıyor. `P` duraklatmayı açıyor ama kapatmıyor. | `menu_liste.gd:47-56, 87-91` | Sol ve sağ oka ayrı tıklama bölgesi ver; P'yi de geri tuşu yap. | Doğrulandı |
| 11 | Sonraki sahne yoksa (ad değişirse, pakete girmezse) `next_title` dolu olduğu için kart yerine siyah ekran kalıyor ve R çalışmıyor. | `zones.gd:30-31`, `hud.gd:40-43, 85` | Geçiş siyahını yalnız `ascending` iken çiz. | İki model de katılıyor; şu an beş sahne de var |
| 12 | Bölüm sonundaki ışık sütununa (`fixture=2`) elektrik vızıltısı bağlanıyor. | `ses.gd:239-242` | `fixture == 2` olan lambaları bu sesten çıkar. | Doğrulandı |

Küçük hatalar:
- Kapalı lambalar ekrandayken her güncellemede 49 ışın sorgusu atıyor (`lamp.gd:122-128`).
- `neon_sign.gd:32` titremesi kare hızına bağlı.
- `hud.gd:26-33` komut satırını her karede okuyor.
- Yaratık hareketi `physical_keycode`, menü `keycode` okuyor; klavye düzenine göre tuşlar uyuşmayabilir.
- Bölüm 2'deki "ışık yine yakar" yazısı yanlış, çünkü Bölüm 1'de ışık yakmıyor (`level_02.tscn:347`). Öneri: "ışık eritir / sönükken geç".
- README tutarsızlıkları:
  - Sıvı süresi ışıkta durmuyor, 5 saniyeye geri doluyor (`creature.gd:245-247`).
  - Paratoner yalnız işaret; şimşek açıkta olan her noktada aynı etkiyi yapıyor.

Tartışılıp elenen maddeler:
- Bölüm 1 ızgarası dar değil: yaratık o noktada durabiliyor ve düşerken yan duvar onu deliğe yönlendiriyor.
- Bölüm 2'deki `LampG2` toleransı yeterli.
- Bölüm 1 lambalarının kapalı olması bilinçli karar.
- Ocak ışığının kaynağı gövdenin içinde, ama parıltı ağızda doğru yerde çiziliyor.
- Bölüm 1 sonundaki dünya kesintisinin kamera ofsetinden geldiği kesin değil; ayrıca bakılmalı.

## 2. Eksikler

1. **Baştan sona oyuncu testi:** oyunu hiç görmemiş biri beş bölümü yanlış formla girme, ölme ve duraklatma denemeleriyle oynamalı. Özellikle şunlar denenmeli:
   - Bölüm 1: ilk ızgara ve pres.
   - Bölüm 2: gaz merdiveni.
   - Bölüm 3: bant ile pres.
   - Bölüm 4: iki şimşek bekleme.
   - Bölüm 5: projektör ve kule.
2. **Oyun sonu akışı:** Bölüm 5 "FENER SÖNDÜ" kartında kalıyor. Şunlar eksik:
   - Ana menüye dönüş.
   - Jenerik ve emekçi listesi (sesler CC0 da olsa).
   - Oyunun bitirildiğini kaydeden bayrak.
   - YENİ OYUN'un açılmış bölümleri sıfırlaması.
3. **Geri bildirim:**
   - Kontrol noktasına gelince yalnız ses çalıyor, görsel işaret yok.
   - HUD buharlaşma ilerlemesini göstermiyor.
   - Yağmurda ya da tavan altında katılaşamamanın sebebi söylenmiyor.
4. **Kalıcı kontrol noktası:** oyundan çıkıp dönen oyuncu bölüm başına gidiyor.
5. **Kontrol:** gamepad yok, `project.godot`'ta girdi haritası yok, tuş değiştirme yok. Alt+Tab'da oyun duraklamıyor; yaratık ışıkta eriyebilir.
6. **Erişilebilirlik ve görüntü:**
   - Şimşek ve titremeyi azaltma (ışığa duyarlı oyuncular için).
   - Kamera sarsıntısını kapatma.
   - Parlaklık ve gama ayarı.
   - V-Sync ve ana ses seviyesi.
7. **Dağıtım:**
   - `export_presets.cfg` yok; exe çıkarılamıyor.
   - Uygulama ikonu ve açılış ekranı yok.
   - `project.godot` açıklaması hâlâ "prototip".
   - Debug bayrakları (`--shot`, `--spawn`) sürümden ayrılmamış.
   - Font Godot'nun varsayılanı.

## 3. Eklenebilirler (iki modelin ortak sıralaması)

| # | Fikir | Zorluk |
|---|---|---|
| 1 | **İtilebilir kasa:** katı yaratık kasayı itip projektörün önüne kendi gölge koridorunu kurar. Mevcut ışın izlemeli gölgeyi bulmacanın merkezine koyar. | Orta |
| 2 | **Hareketli gölgeler:** geçen metro treninin, vinçteki potanın ya da bulutun gölgesiyle aydınlık koridoru geçmek. Bölüm 4'teki pasif beklemeyi zamanlamaya çevirir. | Orta |
| 3 | **Soğuk menfez / yoğuşma borusu:** gazı ya da sıvıyı anında katılaştırır; ısı-erime-gaz üçgenine karşı mekanik. | Kolay |
| 4 | **Sesle dönüşüm:** ısı yükseldikçe uğultu incelir, gazlaşma yaklaşınca kaynama sesi gelir; HUD'a bakmadan zamanlama. | Kolay |
| 5 | **Ayna / çelik levha:** ışığı çevirip yolu temizlemek ya da uzak bir ızgaranın altına gaz merdiveni kurmak. | Zor |
| 6 | **Final panoraması ve sözsüz hikâye:** son şalterde kamera kuleden uzaklaşır, önceki bölgeler sırayla söner. Sönen her büyük ışıktan sonra uzak pencerelerde başka katran siluetleri belirir. | Orta–Zor |

Diğer fikirler:
- Kırılabilir ampul (katı halde sert inişle).
- Fan veya hava akımıyla gazı yatay taşıma.
- Tavandan sarkıp doğru anda bırakma.
- Projeksiyon odası bölümü.
- Her bölümde gizli bir "sönmüş ampul" koleksiyonu.

## Ortak karar

İki model de altıncı bölümden önce şu sırayı öneriyor:
1. Geçiş güvenliği: 1, 2 ve 11. hatalar.
2. Form fiziği: 3, 4 ve 8. hatalar.
3. Okunabilirlik: 7. hata.
4. Gerçek bir oyuncu testi.

En güçlü yeni mekanik: itilebilir kasa.
