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
