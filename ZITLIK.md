# Jam teması: ZITLIK — "zıtın zıtını göster"

## Sorun
Mentorların notu: oyunun zıtlığı (ışık = tehlike) ancak oyuncu önce **normali** görürse okunur.
Bugün oyun doğrudan Katran'la başlıyor. Oyuncu "ışık iyidir" kuralını yaşamadan ters kurala atılıyor.
Zıtlık hissedilmiyor, sadece "garip bir kural" gibi duruyor.

## Fikir: AK ve KATRAN — aynı sokak, iki kural
**Önsöz bölümü (level_00, "Yansıma")** oyunun ilk iki dakikası.

1. **Normal (Ak).** Oyuncu önce *Ak* olarak başlar: Katran'ın yansıması, beyaz, ışıkla yaşayan bir şey.
   Bir güve gibi lambadan lambaya koşar.
   - Işık onu korur, karanlıkta soğur ve donmaya başlar. Bu, herkesin bildiği normal kural.
   - Güveler lambaların etrafında döner.
   - Duvarda tek bir cümle: **"Işık iyidir. Herkes böyle bilir."**
   - Bu kısım kısa ve kolay. Oyuncu kuralı düşünmeden öğrenir: ışığa koş, karanlıktan kaç.
2. **Kırılma (yansıma).** Son lambanın altında yerde bir su birikintisi var.
   - Ak eğilince suda kendi yansımasını değil, **Katran'ı** görür: aynı şekil, ters renk.
   - Görüntü bir an negatife döner, ses ters akar. Artık oyuncu Katran'dır.
3. **Zıt (Katran).** Oyuncu **aynı sokağı geri yürür**, ama kurallar tersine dönmüştür:
   - Az önce sığındığı lambalar şimdi onu eritir.
   - Kaçtığı karanlık artık tek güvenli yer.
   - Duvardaki cümlenin altında yeni satır belirir: **"Senin için değil."**
   - Güveler hâlâ ışığa uçar. Normal dünya devam ediyor, sadece oyuncu artık onun zıttı.
4. Logara iner, Bölüm 1 başlar. Oyunun geri kalanı zıt dünyada geçer.

## Final: zıtın zıtı
Bölüm 5'te son şalter fener dahil bütün ışıkları söndürür. Ardından kısa bir kapanış sahnesi gelir:

- Katran denize bakar, suda yine Ak'ı görür. Karanlıkta Ak donuk ve sönük.
- Tek bir lamba yanar. Ak suda ısınır, Katran kıyıda erimeye başlar.
- Oyuncu iki yoldan birini seçer:
  - **Geri çekilmek:** karanlık Katran'ın olur.
  - **Işığa adım atmak:** Ak yaşar, Katran erir.

İki son da aynı cümleyle biter: "İkisi aynı anda yaşayamaz." Zıtlık bir kural olmaktan çıkar, bir seçim olur.

## Neden "zıtın zıtı"
- Ak = normal (ışık iyi). Katran = zıt (ışık kötü). Oyuncu ikisini **aynı mekânda, peş peşe** yaşar.
  Karşılaştırma için hiçbir şey anlatmaya gerek kalmaz.
- Ak, Katran'ın negatifi. Görseller ve animasyonlar **aynı kareler, ters çevrilmiş**.
  Bu kopya değil, temanın kendisi: yansıma = zıt.
- Aynı sokak, aynı lambalar, iki zıt anlam. Jam jürisi zıtlığı ilk iki dakikada görür.

## Teknik
- `Pal.ters` (statik): ters kuralı açar. Yaratık ışık yerine karanlıkta ısınır.
  HUD yazıları da döner ("Karanlıktasın, donuyorsun").
- Ak görseli: yaratık karelerine ters renk shader'ı uygulanır, üstüne soğuk beyaz bir parıltı.
- Birikinti (`ayna.gd`): üstündekinin ters renkli yansımasını çizer. Üstüne basınca dünya döner.
- Yeni sanat (Codex gpt-6.3-astra):
  - Su birikintisi
  - Kırık vitrin aynası
  - Güve kareleri
  - Önsöz sokak süsleri
  - Final için sönük deniz kıyısı
- Yeni sesler (AGY dinleyip seçer):
  - Yansımaya geçiş
  - Ak'ın adımları ve donması
  - Güve kanadı
  - Final lambası
