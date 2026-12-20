# Jam teması: ZITLIK — "zıtın zıtını göster"

## Sorun
Mentorların notu: oyunun zıtlığı (ışık = tehlike) ancak oyuncu önce **normali** görürse okunur.
Eskiden oyun doğrudan Katran'la başlıyordu. Oyuncu "ışık iyidir" kuralını yaşamadan ters kurala atılıyordu,
bu yüzden zıtlık hissedilmiyor, yalnızca garip bir kural gibi duruyordu.

## Fikir: AK ve KATRAN — aynı sokak, iki kural
**Önsöz (scenes/level_00.tscn, "Yansıma")** oyunun ilk iki dakikası.
Ekranda hiç yazı yok: kural mekânla ve sesle anlatılır.

1. **Normal (Ak).** Oyuncu Katran'ın beyaz negatifi *Ak* olarak başlar.
   Sıradan bir mahalle gecesi: yanık pencereler, bank, uyuyan kedi, bisiklet, fırın vitrini.
   - Işık Ak'ı korur. Karanlıkta Ak soğur, yavaşlar, zıplayamaz hâle gelir.
     Tam donunca (yaklaşık 2.6 sn) son lambada uyanır. Herkesin bildiği normal kural budur.
   - Güveler lambaların etrafında döner. Normal dünya ışığı sever.
   - L1 lambasının altında bir ızgara var. Ak onun üstünden yürüyüp geçer, ızgara onun için yalnızca zemindir.
2. **Kırılma (yansıma).** Son lambanın altında bir su birikintisi var.
   - Suda Ak'ın değil, **Katran'ın** yansıması durur.
   - Ak ışıkta birikintinin üstünde durunca kontrol kilitlenir ve kamera yaklaşır.
     Ters cam sesi yükselir, kopuş anında (1.33 sn) ekran bir an negatife döner.
   - Artık oyuncu Katran'dır, hem de aynı lambanın altında.
3. **Zıt (Katran).** Az önce sığındığı lamba şimdi onu eritir.
   Oyuncu **aynı sokağı geri yürür**: kasaların gölgesinden gölgesine.
   Güveler hâlâ ışığa uçar. Dünya aynı, yalnızca oyuncu onun zıttı.
4. **Aynı engel, iki çözüm.** Ak'ın üstünden geçtiği ızgaraya Katran ışıkta bilerek eriyip sızar.
   Logardan iner, Bölüm 1 başlar. Oyunun geri kalanı zıt dünyada geçer.

Bölüm 1'in başında da bir birikinti var. Katran'ın sudaki yansıması Ak'tır, motif oyun boyunca sürer.

## Final: zıtın zıtı (sözsüz)
Bölüm 5'te son şalter fener dahil bütün ışıkları söndürür.
- Şalterin dibindeki birikintide Ak'ın yansıması 3 sn içinde söner.
- Kulenin dışındaki karanlıkta pencere pencere gözler açılır, ara sıra kırpışırlar.
  Karanlık artık Katran'ındır ve Katran orada yalnız değildir.
- Ardından bölüm sonu kartı gelir: "FENER SÖNDÜ".

Seçim ya da slogan yok. Eleştirmen turunda (GPT + AGY) iki taraf da tek, sözsüz bir son önerdi.

## Neden "zıtın zıtı"
- Ak normaldir (ışık iyi), Katran zıttır (ışık kötü). Oyuncu ikisini **aynı mekânda, peş peşe** yaşar.
  Karşılaştırma için anlatıma gerek kalmaz.
- Ak, Katran'ın negatifi: aynı kareler, shader'da ters renk.
  Bu bir kopya değil, temanın kendisidir: yansıma zıttır.

## Teknik
- `Pal.ters` (statik): zıt kural. Sahne kökündeki `metadata/ters_baslar` ile açılır.
  `Oyun` her sahne değişiminde bu değeri sahneden yeniden okur.
- `creature.gd` `_update_ak`: Ak hep katıdır. `heat` burada donma anlamına gelir: ışıkta 0.5 sn'de ısınır,
  karanlıkta `don_time` sürede donar. 0.8'in üstünde zıplayamaz, 1'de 0.9 sn kaskatı kalıp son noktaya döner.
- `shaders/katran.gdshader`:
  - `ak` uniform'u negatif gövde verir (porselen beyazı, koyu kontur ve gözler).
  - `don` uniform'u kırağı parıltısı ve grileşme ekler.
- `birikinti.gd`:
  - Üstündekinin zıddını yansıtır. Oyuncu Ak ise suda Katran, Katran ise suda Ak görünür.
  - `donusum` (önsöz) dönüşümü yapar, `son` (final) yansımayı söndürür.
- `guve.gd`: lamba çevresinde yörünge çizen güveler. Lamba sönünce dağılırlar, rastgele aralıklarla kanat sesi çıkar.
- `gozler.gd`: final gözleri.
- `zones.gd` `yukselerek=false`: ışıkta yükselmeden, kararıp sonraki sahneye geçen çıkış (önsöz logarı).
- Menü `level_00` bölümünü "ÖNSÖZ" diye gösterir, diğer bölümler dosya numarasıyla adlanır.
- Sanat (Codex gpt-6.3-astra, `sanat/codex_onsoz`, `sanat/codex_guve`):
  birikinti, bank, fırın, bisiklet, posta kutusu, durak, saksı, kedi, bahçe duvarı ve 6 karelik güve.
- Ses (`sanat/araclar/ses_zit.py`, CC0 kayıtlar; AGY 3 turda dinleyip seçti ve düzeltti):
  - `ak_don`: kırağı tutması.
  - `ak_adim`: kuru taş adımı ve ince kırağı. Katran'ın ıslak şapırtısının zıttı.
  - `guve`: kâğıtsı kanat sesi.
  - `yansima`: ters cam armoniği, ardından katran darbesi ve koyu kuyruk.
- Sahne üretimi: `python sanat/araclar/onsoz_uret.py`. Akış testi: `_inceleme/test_onsoz.gd` (yerel).
