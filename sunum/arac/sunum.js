// Katran — jam sunumu v2, Apple tasarım dili (theme-pro-obsidian). node sunum.js
// Eski sürüm: sunum_v1.js
const pptxgen = require("pptxgenjs");
const { applyTheme } = require("C:/Users/OZGUL/AppData/Roaming/Claude/local-agent-mode-sessions/skills-plugin/1b6a9c71-4988-407c-a576-0c043b61e326/46da8559-315a-4636-acb9-a726171eddcd/skills/pptx/scripts/apply_theme.js");
const { execFileSync } = require("child_process");
const fs = require("fs");

const K = "D:/Katran_sunum/kare/sunum/";              // oyundan alınmış kareler
const P = "D:/Katran_dal/sunum/sanat/hikaye/panel/";  // çizgi roman panelleri
const KART = "D:/Katran_sunum/kare/kart/";            // yuvarlatılmış kart görselleri
const OUT = "D:/Katran_sunum/Katran_sunum.pptx";

// Apple: SF Pro yerine Windows'ta her yerde olan Segoe UI. 500 ağırlığı yok: Light 300, Regular 400, Semibold 600.
const F_BASLIK = "Segoe UI Semibold", F_GOVDE = "Segoe UI", F_INCE = "Segoe UI Light";

const THEME = {
  name: "Katran Obsidian",
  headFontFace: F_BASLIK,
  bodyFontFace: F_GOVDE,
  colors: {
    dk1: "000000",     // surface-black
    lt1: "FFFFFF",     // body-on-dark
    dk2: "272729",     // surface-tile-1
    lt2: "CCCCCC",     // body-muted
    accent1: "2997FF", // primary-on-dark
    accent2: "0066CC", // primary (pill)
    accent3: "7A7A7A", // ink-muted-48
    accent4: "2A2A2C", // surface-tile-2
    accent5: "E5484D", accent6: "3FBF6B",
    hlink: "2997FF", folHlink: "2997FF",
  },
};

const pres = new pptxgen();
pres.layout = "LAYOUT_WIDE"; // 13.333 x 7.5
pres.title = "Katran";
pres.author = "Katran ekibi";
pres.theme = { headFontFace: THEME.headFontFace, bodyFontFace: THEME.bodyFontFace };
const C = pres.SchemeColor;
const W = 13.333, H = 7.5, M = 0.9;
const R = 0.17;            // rounded.lg (18px)
const IW = W - 2 * M;      // içerik genişliği

pres.defineSlideMaster({ title: "KAPAK", background: { color: THEME.colors.dk1 }, objects: [] });
pres.defineSlideMaster({
  title: "ICERIK",
  background: { color: THEME.colors.dk1 },
  objects: [
    { placeholder: { options: { name: "title", type: "title", x: M, y: 0.7, w: IW, h: 0.75,
        fontFace: F_BASLIK, fontSize: 40, color: C.background1, charSpacing: -0.4, align: "left", valign: "top", margin: 0 }, text: "" } },
  ],
  slideNumber: { x: W - M - 0.5, y: H - 0.55, w: 0.5, h: 0.3, fontFace: F_GOVDE, fontSize: 10, color: C.accent3, align: "right" },
});

// ---------------------------------------------------------------- yardımcılar
const kartlar = [];
function kart(s, src, x, y, w, h, ad, odak, r = R) {
  const out = KART + String(kartlar.length).padStart(2, "0") + ".png";
  kartlar.push({ src, out, w, h, r, odak });
  s.addImage({ path: out, x, y, w, h, objectName: ad, altText: ad });
}
function yazi(s, text, x, y, w, h, o = {}) {
  s.addText(text, { x, y, w, h, fontFace: F_GOVDE, fontSize: 16, color: C.background2, margin: 0, valign: "top",
    isTextBox: true, lineSpacingMultiple: 1.15, ...o });
}
function alt(s, text, w = 9.5) {   // başlık altı tek cümle
  yazi(s, text, M, 1.5, w, 0.7, { fontFace: F_INCE, fontSize: 20, color: C.background2 });
}
function ad(s, text, x, y, w, o = {}) {
  yazi(s, text, x, y, w, 0.4, { fontFace: F_BASLIK, fontSize: 18, color: C.background1, ...o });
}
function hap(s, text, x, y, w) {
  const h = 0.4;
  s.addShape(pres.shapes.ROUNDED_RECTANGLE, { x, y, w, h, rectRadius: h / 2, fill: { color: THEME.colors.accent2 }, line: { type: "none" } });
  s.addText(text, { x, y, w, h, fontFace: F_BASLIK, fontSize: 12, color: C.background1, align: "center", valign: "middle", margin: 0, isTextBox: true });
}

// ---------------------------------------------------------------- 1 kapak
{
  const s = pres.addSlide({ masterName: "KAPAK" });
  hap(s, "Game Jam · Tema: Zıtlık", M, 1.75, 2.75);
  s.addText("Katran", { x: M, y: 2.35, w: 4.6, h: 1.3, fontFace: F_BASLIK, fontSize: 80, charSpacing: -1, color: C.background1, margin: 0, isTextBox: true });
  yazi(s, "Işıkta kalınca eriyen bir karakterle oynanan bulmaca platform oyunu.", M, 3.75, 4.1, 1.1, { fontFace: F_INCE, fontSize: 20 });
  yazi(s, "Mehmet Uğuz\nAli Emir Özgül\nMehmet Azman", M, 5.25, 4, 1.0, { fontSize: 14, color: C.accent3 });
  kart(s, K + "kapak.jpg", 5.6, 1.75, W - 5.6 - M, (W - 5.6 - M) * 9 / 16, "Bölüm 1 sokağı");
  s.addNotes(
`Merhaba, biz Mehmet Uğuz, Ali Emir Özgül ve Mehmet Azman.
Game jam için Katran diye bir oyun yaptık. Jam'in teması zıtlıktı, biz de bunu ışık ve karanlık üzerinden düşündük.`);
}

// ---------------------------------------------------------------- 2 fikir
{
  const s = pres.addSlide({ masterName: "ICERIK" });
  s.addText("Ana fikir", { placeholder: "title" });
  yazi(s, "Çoğu oyunda ışık güvenli yerdir.\n\nKatran'da ışıkta birkaç saniye kalırsan eriyorsun. O yüzden oyun boyunca gölgede ilerlemen gerekiyor.",
    M, 1.65, 4.2, 3.0, { fontFace: F_INCE, fontSize: 20 });
  const w = W - 5.6 - M;
  kart(s, K + "fikir.jpg", 5.6, 1.65, w, w * 9 / 16, "Katran ışıkta eriyor");
  s.addNotes(
`Çoğu oyunda karanlık tehlikeli, ışık da güvenli yer oluyor. Biz bunu ters çevirdik.
Katran bir lambanın altında birkaç saniye durursa eriyor. Bu yüzden oyunun çoğunda gölgede kalmaya, bir gölgeden ötekine geçmeye çalışıyorsunuz.`);
}

// ---------------------------------------------------------------- 3 önsöz
{
  const s = pres.addSlide({ masterName: "ICERIK" });
  s.addText("Önce Ak, sonra Katran", { placeholder: "title" });
  alt(s, "Önsözde önce Ak'la oynuyorsun. Sonra Katran'a dönüşüp aynı yoldan geri dönüyorsun.", 11);
  const g = 0.4, w = (IW - g) / 2, h = w * 9 / 16, y = 2.45;
  [["Ak", "D:/Katran_sunum/kare/temiz/ak_kart.jpg", "Işıkta güvende, karanlıkta donuyor."],
   ["Katran", K + "katran_ayni.jpg", "Aynı sokak. Bu sefer lamba eritiyor."]].forEach((c, i) => {
    const x = M + i * (w + g);
    kart(s, c[1], x, y, w, h, c[0]);
    ad(s, c[0], x, y + h + 0.25, w);
    yazi(s, c[2], x, y + h + 0.65, w, 0.5);
  });
  s.addNotes(
`İlk sürümde oyun direkt Katran'la başlıyordu. Mentorlarımız, oyuncu normal kuralı görmeden ters kuralın pek anlaşılmadığını söyledi.
Biz de başa kısa bir önsöz ekledik. Önce Ak'la oynuyorsunuz. Ak için ışık iyi, karanlıkta ise donuyor.
Sonra bir su birikintisine bakınca Katran'a dönüşüyorsunuz ve aynı sokaktan geri dönüyorsunuz. Bu sefer az önce altında durduğunuz lamba sizi eritiyor.
Bunu ekranda yazıyla anlatmıyoruz, oyuncu oynarken fark ediyor.`);
}

// ---------------------------------------------------------------- 4 üç hal
{
  const s = pres.addSlide({ masterName: "ICERIK" });
  s.addText("Katı, sıvı, gaz", { placeholder: "title" });
  alt(s, "Erimek her zaman kötü değil, bazı yerlerde işine yarıyor.");
  const g = 0.4, w = (IW - 2 * g) / 3, h = w * 9 / 16, y = 2.45;
  [["Katı", K + "kati.jpg", "Kapı açar, kol çeker."],
   ["Sıvı", "D:/Katran_sunum/kare/temiz/sivi_kart.jpg", "Izgaralardan geçer. 5 saniye sürer."],
   ["Gaz", K + "gaz.jpg", "Işıkta uzun kalınca olur, yukarı çıkar."]].forEach((c, i) => {
    const x = M + i * (w + g);
    kart(s, c[1], x, y, w, h, c[0]);
    ad(s, c[0], x, y + h + 0.25, w);
    yazi(s, c[2], x, y + h + 0.65, w, 0.8);
  });
  s.addNotes(
`Katran üç halde olabiliyor.
Katıyken kapı açabiliyor, kol çekebiliyor. Işıkta eriyince sıvı oluyor, ızgaralardan ve dar yerlerden geçebiliyor ama bu beş saniye sürüyor.
Işıkta daha uzun kalırsa gaz oluyor ve yukarı çıkıyor.
Bulmacaların çoğu bunun üzerine kurulu: o an hangi halde olman gerektiğini bulup ona göre ışığa girip çıkıyorsun.`);
}

// ---------------------------------------------------------------- 5 hikâye
{
  const s = pres.addSlide({ masterName: "ICERIK" });
  s.addText("Hikâye", { placeholder: "title" });
  alt(s, "Çizgi roman sayfalarıyla anlatılıyor.");
  const g = 0.4, w = (IW - 2 * g) / 3, h = w * 2 / 3, y = 2.45;
  [[P + "g1_renkli_sehir.jpg", "Şehir eskiden renkliydi."],
   [P + "g4_salter.jpg", "Ak bir makineyle renkleri sildi."],
   [P + "g7_damla.jpg", "Kalan renkler damlalarda. Katran onları topluyor."]].forEach((c, i) => {
    const x = M + i * (w + g);
    kart(s, c[0], x, y, w, h, "Hikâye paneli " + (i + 1));
    yazi(s, c[1], x, y + h + 0.25, w, 0.8, { color: C.background1 });
  });
  s.addNotes(
`Oyunun kısa bir hikâyesi var, çizgi roman sayfalarıyla anlatılıyor.
Şehir eskiden renkliymiş. Ak renkleri sevmiyor, fenerin tepesine bir makine kuruyor ve renkleri siliyor. Işık da o andan sonra Katran'ı yakmaya başlıyor.
Geriye kalan renkler su damlalarında. Katran yol boyunca bu damlaları topluyor.`);
}

// ---------------------------------------------------------------- 6 bölümler
{
  const s = pres.addSlide({ masterName: "ICERIK" });
  s.addText("Beş bölüm", { placeholder: "title" });
  alt(s, "Her bölümde ışık farklı bir şekilde karşına çıkıyor.");
  const n = 5, g = 0.3, w = (IW - g * (n - 1)) / n, h = 2.75, y = 2.45;
  [["Kanalizasyon", K + "b1.jpg", "Presler, ızgaralar"],
   ["Metro", K + "b2.jpg", "Gaz olup yukarı çıkma, trenler"],
   ["Döküm", K + "b3.jpg", "Yanıp sönen lambalar, bant"],
   ["Fırtına", K + "b4.jpg", "Şimşek, helikopter"],
   ["Deniz feneri", K + "b5.jpg", "Dönen projektör, yükselen su"]].forEach((c, i) => {
    const x = M + i * (w + g);
    kart(s, c[1], x, y, w, h, c[0]);
    ad(s, c[0], x, y + h + 0.25, w, { fontSize: 17 });
    yazi(s, c[2], x, y + h + 0.63, w, 0.7, { fontSize: 14 });
  });
  s.addNotes(
`Önsözden sonra beş bölüm var.
Kanalizasyonda presler ve ızgaralar var. Metroda ışıkta gaz olup yukarı çıkıyorsunuz, arkadan da trenler geçiyor.
Döküm fabrikasında lambalar sırayla yanıp sönüyor, bir bant sizi preslerin altına taşıyor.
Fırtınada şimşek çaktığında açıktaysanız eriyorsunuz, bir şeyin altına saklanmanız lazım.
Son bölüm deniz feneri. Orada dönen bir projektör var ve arkadan su yükseliyor.`);
}

// ---------------------------------------------------------------- 7 düşmanlar
{
  const s = pres.addSlide({ masterName: "ICERIK" });
  s.addText("Düşmanlar", { placeholder: "title" });
  alt(s, "Bazı düşmanlar ışığı üstünde taşıyor.");
  const w = 3.1, h = w * 9 / 16, g = 0.3, y0 = 2.3;
  [["Fenerci", K + "fenerci.jpg"], ["Ampul güvesi", K + "guve.jpg"], ["Gardiyan", K + "gardiyan.jpg"], ["Dron", K + "dron.jpg"]].forEach((c, i) => {
    const x = M + (i % 2) * (w + g), y = y0 + Math.floor(i / 2) * (h + 0.65);
    kart(s, c[1], x, y, w, h, c[0]);
    yazi(s, c[0], x, y + h + 0.12, w, 0.4, { color: C.background1, fontSize: 15 });
  });
  const rx = M + 2 * w + g + 0.9, rw = W - rx - M;
  yazi(s, "Katran'ın silahı", rx, y0, rw, 0.35, { fontSize: 14, color: C.accent3 });
  s.addText("Boya", { x: rx, y: y0 + 0.35, w: rw, h: 0.8, fontFace: F_BASLIK, fontSize: 40, charSpacing: -0.4, color: C.background1, margin: 0, isTextBox: true });
  yazi(s, [
    { text: "Topladığın renk damlasını fırlatıyorsun.", options: { breakLine: true } },
    { text: "Fenercinin camına atarsan ışığı sönüyor.", options: { breakLine: true } },
    { text: "Gardiyanı önden vuramıyorsun, kafasına atman lazım.", options: { breakLine: true } },
    { text: "Dron seni görürse peşine düşüyor." },
  ], rx, y0 + 1.35, rw, 3.0, { paraSpaceAfter: 10 });
  s.addNotes(
`Işık sadece lambalardan gelmiyor, bazı düşmanlar da ışık taşıyor.
Fenerci elinde fenerle dolaşıyor. Ampul güvesi yukarıdan top atıyor. Gardiyanın önünde kalkan var. Dron sizi görünce ışığını yakıp peşinize düşüyor.
Katran'ın tek silahı topladığı renk damlaları. Fenercinin camına atınca ışığı sönüyor. Gardiyana önden atarsanız kalkana çarpıyor, kafasına doğru atmanız gerekiyor.`);
}

// ---------------------------------------------------------------- 8 final
{
  const s = pres.addSlide({ masterName: "ICERIK" });
  s.addText("Final", { placeholder: "title" });
  alt(s, "Fenerin tepesinde Ak'la karşılaşıyorsun. Üç cam depoyu kırınca renkler şehre geri dönüyor.", 11.5);
  const h = 4.3, w = h * 16 / 9;
  kart(s, K + "boss.jpg", M, 2.45, w, h, "Final: renk makinesi");
  s.addNotes(
`Final fenerin tepesinde, Ak'la ve renk makinesiyle geçiyor.
Makinenin üstünde renkleri tutan üç cam depo var. Nişanı siz alıyorsunuz, depoların kapakları da belli aralıklarla kapanıyor.
Bu sırada Ak üstünüze boya topları atıyor. Nereye düşeceği önceden belli oluyor, kaçmak size kalmış.
Üç depoyu da kırınca renkler şehre geri dönüyor.`);
}

// ---------------------------------------------------------------- 9 görüntü ve ses
{
  const s = pres.addSlide({ masterName: "ICERIK" });
  s.addText("Görüntü ve ses", { placeholder: "title" });
  alt(s, "Oyunda renkli olan tek şey damlalar, geri kalan her şey gri.", 11);
  const w = 6.6, h = w * 9 / 16, y = 2.45;
  kart(s, K + "gri.jpg", M, y, w, h, "Gri dünyada renkli damla");
  const rx = M + w + 0.8, rw = W - rx - M;
  [["7", "müzik parçası", "Orkestra örnekleriyle yazdık. Kovalanınca müzik değişiyor."],
   ["66", "ses efekti", "Hepsi gerçek kayıt: adımlar, lambalar, şimşek."]].forEach((c, i) => {
    const yy = y + i * 1.85;
    s.addText(c[0], { x: rx, y: yy, w: rw, h: 0.85, fontFace: F_BASLIK, fontSize: 48, charSpacing: -0.5, color: C.background1, margin: 0, isTextBox: true });
    yazi(s, c[1], rx, yy + 0.85, rw, 0.35, { color: C.background1, fontFace: F_BASLIK, fontSize: 16 });
    yazi(s, c[2], rx, yy + 1.2, rw, 0.6, { fontSize: 14 });
  });
  s.addNotes(
`Görsellerde her şeyi gri tuttuk. Pixel art değil, elle boyanmış gibi duran bir tarz.
Ekranda renkli olan tek şey renk damlaları, böylece oyuncu onları hemen fark ediyor.
Müziği orkestra örnekleriyle yazdık, yedi parça var. Bir düşman sizi kovalamaya başlayınca müzik değişiyor.
Ses efektlerinin hepsi gerçek kayıt: ıslak adımlar, lamba sesi, şimşek gibi.`);
}

// ---------------------------------------------------------------- 10 nasıl yaptık
{
  const s = pres.addSlide({ masterName: "ICERIK" });
  s.addText("Nasıl yaptık", { placeholder: "title" });
  const n = 4, g = 0.3, w = (IW - g * (n - 1)) / n, y = 1.85, h = 1.55;
  [["76", "commit"], ["87", "oyun betiği"], ["15.000", "satır kod"], ["222", "animasyon karesi"]].forEach((c, i) => {
    const x = M + i * (w + g);
    s.addShape(pres.shapes.ROUNDED_RECTANGLE, { x, y, w, h, rectRadius: R, fill: { color: THEME.colors.dk2 }, line: { type: "none" } });
    s.addText(c[0], { x: x + 0.3, y: y + 0.25, w: w - 0.6, h: 0.75, fontFace: F_BASLIK, fontSize: 36, charSpacing: -0.4, color: C.background1, margin: 0, isTextBox: true });
    yazi(s, c[1], x + 0.3, y + 1.0, w - 0.6, 0.35, { fontSize: 14 });
  });
  [["Godot 4.7", "Işıklar raycast ile hesaplanıyor. Bir kasanın arkasına geçince orası gerçekten gölge oluyor."],
   ["Ayrı dallar", "Her bölümü ayrı bir dalda yaptık, sonra birleştirdik. Üç kişi aynı anda çalışabildi."],
   ["Görseller", "Yapay zekâ araçlarıyla ürettik. Kesip, hizalayıp animasyona biz çevirdik."],
   ["Test", "Her bölümü bir botla baştan sona oynattık, takıldığı yerleri düzelttik."]].forEach((r, i) => {
    const yy = 3.95 + i * 0.7;
    yazi(s, r[0], M, yy, 2.6, 0.4, { fontFace: F_BASLIK, color: C.background1 });
    yazi(s, r[1], M + 2.7, yy, IW - 2.7, 0.6);
  });
  s.addNotes(
`Oyunu Godot 4.7 ile yaptık. Işıklar raycast ile hesaplanıyor, yani bir kasanın arkasına geçince orası gerçekten gölge sayılıyor.
Üç kişi aynı anda çalışabilmek için her bölümü ayrı bir dalda yaptık, sonra birleştirdik.
Görselleri yapay zekâ araçlarıyla ürettik. Ama doğrudan oyuna koymadık; kesmek, hizalamak ve kare kare animasyona çevirmek bize kaldı.
Her bölümü bir bota baştan sona oynattık, takıldığı yerleri bulup düzelttik.`);
}

// ---------------------------------------------------------------- 11 öğrendiklerimiz
{
  const s = pres.addSlide({ masterName: "ICERIK" });
  s.addText("Ne öğrendik", { placeholder: "title" });
  const lw = 5.9;
  [["Önce normal kuralı göster", "Oyuncu normali görmeden ters kural pek anlaşılmıyor. Önsözü bu yüzden ekledik."],
   ["Az yazı", "Tabelaları kısalttık. Oyuncu ne yapacağını lambaya ve sese bakarak anlıyor."],
   ["İnsanlara oynat", "Bot bölümü bitirebiliyor. Zor mu, eğlenceli mi, bunu ancak oynayan biri söyleyebiliyor."]].forEach((r, i) => {
    const y = 1.9 + i * 1.5;
    ad(s, r[0], M, y, lw, { fontSize: 20 });
    yazi(s, r[1], M, y + 0.45, lw, 0.8);
  });
  const ix = M + lw + 0.7, iw = W - ix - M, ih = iw * 9 / 16;
  kart(s, K + "ogrendik.jpg", ix, 1.95, iw, ih, "Önsözde dönüşüm anı");
  yazi(s, "Önsözde Katran'a dönüşme anı", ix, 1.95 + ih + 0.15, iw, 0.35, { fontSize: 12, color: C.accent3 });
  s.addNotes(
`Bu süreçten üç şey çıkardık.
Birincisi, ters bir kural koyacaksanız önce normal halini göstermek gerekiyor. Önsözü bu yüzden ekledik.
İkincisi, uzun yazılar işe yaramıyor. Tabelaları kısalttık, oyuncu ne yapacağını lambalara ve seslere bakarak anlıyor.
Üçüncüsü, bot bir bölümü bitirebiliyor ama zor mu, eğlenceli mi, onu ancak oynayan biri söyleyebiliyor. O yüzden sizin yorumlarınız bizim için önemli.`);
}

// ---------------------------------------------------------------- 12 kapanış
{
  const s = pres.addSlide({ masterName: "KAPAK" });
  s.addText("Teşekkürler", { x: 0, y: 1.2, w: W, h: 1.1, fontFace: F_BASLIK, fontSize: 64, charSpacing: -0.8, color: C.background1, align: "center", margin: 0, isTextBox: true });
  yazi(s, "Sorularınızı alalım.", 0, 2.3, W, 0.5, { fontFace: F_INCE, fontSize: 22, align: "center" });
  const w = 6.4, h = w * 9 / 16;
  kart(s, K + "son.jpg", (W - w) / 2, 3.05, w, h, "Final: karanlıkta açılan gözler");
  s.addText("github.com/aliemiroxgul/Katran", { x: 0, y: 3.05 + h + 0.2, w: W, h: 0.35, fontFace: F_GOVDE, fontSize: 14, color: C.accent1, align: "center", margin: 0, isTextBox: true,
    hyperlink: { url: "https://github.com/aliemiroxgul/Katran" } });
  s.addNotes(
`Oyunun sonunda son şalteri indiriyorsunuz ve fener dahil bütün ışıklar sönüyor.
Dinlediğiniz için teşekkürler. Oyunu deneyip ne düşündüğünüzü söylerseniz çok seviniriz. Sorunuz varsa alalım.`);
}

(async () => {
  fs.mkdirSync(KART, { recursive: true });
  const man = KART + "manifest.json";
  fs.writeFileSync(man, JSON.stringify(kartlar));
  console.log(execFileSync("python", ["D:/Katran_sunum/arac/kart_yap.py", man]).toString().trim());
  await pres.writeFile({ fileName: OUT });
  await applyTheme(OUT, THEME);
  console.log("yazıldı:", OUT);
})();
