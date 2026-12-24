extends RefCounted
class_name Hikaye
## Hikâye: çizgi roman ara sahnelerinin senaryosu ve bölüm geçişlerine bağlanışı.
##
## Bir bölüme önceki bölümden (ya da Yeni Oyun'dan) geçilirken, o bölümün önünde bir ara sahne varsa
## önce o oynar (Oyun.git bunu kendisi yapar). Aynı bölümü yeniden başlatmak, menüden "Bölümler" ya da
## "Devam et" ile girmek ara sahneyi oynatmaz.
##
## Sayfa: panellerden oluşur. Paneller sırayla belirir (Boşluk / Enter / tık: sıradaki, Esc: hepsini geç).
## Panel alanları:
##   r     : sayfa içindeki yeri, 0..1 (x, y, genişlik, yükseklik)
##   img   : sanat/hikaye/panel/<img>.jpg (1536x1024)
##   hiza  : kareye sığmayan resmin hangi kısmı görünsün (0..1). Kareyi 3:2'ye yakın tut, yüzü kesme;
##           1080p'de en çok 0.802 x 1.0 sayfa: daha büyüğü çizimi büyütüp bulandırır
##   yazi  : anlatı kutusu (üst sol köşe). "yazi_alt": true ise alt sağ köşe.
##   konus : [konuşan, metin, balonun panel içindeki yeri (0..1), kuyruğun gösterdiği yer (0..1)]
##   ses   : panel belirince çalan efekt
##   efekt : "renk_sil" (renkler kulenin olduğu noktadan dalga gibi silinir), "renk_ac" (tersi)
##   odak  : renk_sil dalgasının çıktığı nokta (resim içinde 0..1)
##   sure  : kendi kendine ilerleme süresi (sn)
##   yanki : panelin üstüne çizilen ses yazısı (çizgi roman SFX'i)

const SAHNE := "res://scenes/ara_sahne.tscn"

## Bölüm -> önünde oynayan ara sahne.
const ONCE := {
	"level_01": "giris",
	"level_02": "metro",
	"level_03": "dokum",
	"level_04": "firtina",
	"level_05": "fener",
	"level_06": "dusus",
	"level_11": "derin",
	"level_21": "boss",
	"ek_01": "ek_giris",
	"ek_02": "ek_kapilar",
	"ek_03": "ek_buhar",
	"ek_04": "ek_kale",
}

const SAHNELER := {
	"giris": [
		{"paneller": [
			{"r": [0.0, 0.0, 0.64, 1.0], "img": "g1_renkli_sehir", "sure": 4.5, "hiza": [0.4, 0.5],
				"yazi": "Bir zamanlar her şey renkliydi."},
			{"r": [0.64, 0.0, 0.36, 0.5], "img": "g2_katran_mutlu", "sure": 4.5, "hiza": [0.3, 1.0],
				"yazi": "Katran gölgelerde yaşardı. Işık ılıktı, kimseyi yakmazdı."},
			{"r": [0.64, 0.5, 0.36, 0.5], "img": "g3_ak_lab", "sure": 5.0, "hiza": [0.0, 0.5], "yazi_alt": true,
				"yazi": "Beyaz fenerde ise Ak yaşardı. Renklere hiç tahammülü yoktu."},
		]},
		{"paneller": [
			{"r": [0.0, 0.0, 0.47, 1.0], "img": "g4_salter", "sure": 3.6, "ses": "salter", "hiza": [0.42, 0.5],
				"konus": ["Ak", "Bu kadar renk\nfazla.", [0.2, 0.1], [0.4, 0.2]]},
			{"r": [0.47, 0.0, 0.53, 1.0], "img": "g1_renkli_sehir", "sure": 7.0, "ses": "yansima",
				"efekt": "renk_sil", "odak": [0.25, 0.26], "hiza": [0.38, 0.5], "yanki": "ŞAK!",
				"yazi": "Ak şalteri indirdi. Ve renkler söndü.", "yazi_alt": true},
		]},
		{"paneller": [
			{"r": [0.0, 0.0, 0.36, 0.5], "img": "g6_katran_eriyor", "sure": 4.5, "ses": "eri", "yazi_alt": true,
				"yazi": "Renk gidince ışık bembeyaz kesildi. Artık yakıyordu."},
			{"r": [0.0, 0.5, 0.36, 0.5], "img": "g7_damla", "sure": 4.5, "ses": "damla", "hiza": [0.5, 1.0], "yazi_alt": true,
				"yazi": "Ama suya sinen renk sönmemişti."},
			{"r": [0.36, 0.0, 0.64, 1.0], "img": "g8_yola_cik", "sure": 5.5, "hiza": [0.75, 0.5],
				"yazi": "Makine fenerin tepesindeydi.\nKatran yol boyu renk damlası toplayıp oraya gidecekti."},
		]},
	],
	"metro": [{"paneller": [
		{"r": [0.099, 0.0, 0.802, 1.0], "img": "a2_metro", "sure": 5.0,
			"yazi": "Logarın öbür ucu eski metroya çıkıyordu.\nKaranlıkta bir renk damlası parladı."},
	]}],
	"dokum": [{"paneller": [
		{"r": [0.099, 0.0, 0.802, 1.0], "img": "a3_dokum", "sure": 5.0,
			"yazi": "Döküm fabrikasının ocakları da artık beyaz yanıyordu."},
	]}],
	"firtina": [{"paneller": [
		{"r": [0.099, 0.0, 0.802, 1.0], "img": "a4_firtina", "sure": 5.0, "ses": "gok_gurultu",
			"yazi": "Limana fırtına çökmüştü. Fenerin ışığı yağmuru yarıyordu."},
	]}],
	"fener": [{"paneller": [
		{"r": [0.099, 0.0, 0.802, 1.0], "img": "a5_fener", "sure": 5.0, "yazi_alt": true,
			"yazi": "Sonunda fener. Ak, tepedeki camın ardından onu izliyordu."},
	]}],
	"dusus": [{"paneller": [
		{"r": [0.0, 0.0, 0.5, 1.0], "img": "a5_fener", "sure": 5.0, "hiza": [0.5, 0.5], "ses": "salter",
			"yazi": "Fener söndü. Ama tepeye bir adım kala Ak yerdeki kapağı açtı."},
		{"r": [0.5, 0.0, 0.5, 1.0], "img": "a3_dokum", "sure": 5.5, "hiza": [0.5, 0.5], "yazi_alt": true,
			"yazi": "Katran, fenerin altındaki dev fabrikaya düştü.\nYukarı çıkan yol bütün makinelerin içinden geçiyordu."},
	]}],
	"derin": [{"paneller": [
		{"r": [0.0, 0.0, 0.4, 1.0], "img": "c1_ak_salter", "sure": 4.5, "hiza": [0.62, 0.5], "ses": "salter",
			"konus": ["Ak", "Ocaklar yetmediyse\nsana yeni makinelerim var.", [0.2, 0.84], [0.21, 0.42]]},
		{"r": [0.4, 0.0, 0.6, 1.0], "img": "g8_yola_cik", "sure": 5.0, "hiza": [0.75, 0.5], "yazi_alt": true,
			"yazi": "Mıknatıslar, bıçaklar, yıldırımlar...\nHer katta başka bir makine onu bekliyordu."},
	]}],
	"boss": [{"paneller": [
		{"r": [0.0, 0.0, 0.72, 1.0], "img": "b1_boss", "sure": 5.0, "hiza": [0.4, 0.5],
			"konus": ["Ak", "Renkleri geri mi istiyorsun?\nGel de al!", [0.24, 0.17], [0.47, 0.1]]},
		{"r": [0.72, 0.0, 0.28, 1.0], "img": "b1_damla", "renk": true, "sure": 5.0, "yazi_alt": true,
			"yazi": "Topladığın damlaları makinenin cam depolarına fırlat.\n\nF tuşu: fırlat.\nIşık seni eritir,\ngölgede kal."},
	]}],
	# --- Kayıp Damlalar (yan hikâye, ek_01..ek_04)
	"ek_giris": [{"paneller": [
		{"r": [0.0, 0.0, 0.64, 1.0], "img": "e1_tahliye", "sure": 5.0, "yazi_alt": true,
			"yazi": "Renkler söndüğü gece birkaç damla yağmura karışıp şehrin altına sızdı."},
		{"r": [0.64, 0.0, 0.36, 0.5], "img": "a2_metro", "sure": 4.5, "ses": "damla", "hiza": [0.5, 1.0],
			"yazi": "Eski tahliye tünellerinde sıkışıp kaldılar."},
		{"r": [0.64, 0.5, 0.36, 0.5], "img": "g7_damla", "sure": 6.0, "hiza": [0.5, 1.0], "yazi_alt": true,
			"yazi": "Katran peşlerinden indi.\nAğır kasayı it, gölgesine sığın."},
	]}],
	"ek_kapilar": [{"paneller": [
		{"r": [0.099, 0.0, 0.802, 1.0], "img": "e2_kapilar", "sure": 5.5,
			"yazi": "Tünelin sonunda üç kapı vardı.\nİkisi yalan söylüyordu."},
	]}],
	"ek_buhar": [{"paneller": [
		{"r": [0.099, 0.0, 0.802, 1.0], "img": "e3_buhar", "sure": 5.5, "ses": "gaz",
			"yazi": "Buhar kuyusu. Sıcak yükseltir, soğuk düşürür.\nGazken W yukarı, S aşağı süzülür."},
	]}],
	"ek_kale": [{"paneller": [
		{"r": [0.099, 0.0, 0.802, 1.0], "img": "e4_kale", "sure": 5.5,
			"yazi": "Son damlalar Ak'ın terk ettiği eski kalede, üç mührün arkasındaydı."},
	]}],
	"ek_son": [{"paneller": [
		{"r": [0.0, 0.0, 0.64, 1.0], "img": "g2_katran_mutlu", "sure": 5.0, "hiza": [0.3, 0.5], "ses": "yansima",
			"yazi": "Katran ışığa teslim olmadı. Gölgesini kabul etti."},
		{"r": [0.64, 0.0, 0.36, 0.5], "img": "g7_damla", "sure": 4.5, "ses": "damla", "hiza": [0.5, 1.0], "yazi_alt": true,
			"yazi": "Kayıp damlalar artık onunla."},
		{"r": [0.64, 0.5, 0.36, 0.5], "img": "g8_yola_cik", "sure": 5.0, "hiza": [0.4, 1.0],
			"yazi": "Yukarıda, şehirde, her birinin dönecek bir yeri vardı."},
	]}],
	"son": [
		{"paneller": [
			{"r": [0.099, 0.0, 0.802, 1.0], "img": "b2_patlama", "sure": 5.0, "ses": "catirti", "yanki": "ÇATIRT!",
				"yazi": "Depolar patladı. Hapsolan bütün renkler fenerden taştı."},
		]},
		{"paneller": [
			{"r": [0.099, 0.0, 0.802, 1.0], "img": "s2_renkler_dondu", "sure": 7.0,
				"yazi": "Şehir sabaha renkleriyle uyandı.\nAk bile bir tanesini kabul etti."},
		]},
	],
}

## Oynamayı bekleyen ara sahne ve ardından gidilecek yer.
static var bekleyen := ""
static var sonra := ""

## yol'a giderken önce oynaması gereken ara sahne (yoksa "").
static func once(yol: String) -> String:
	return ONCE.get(yol.get_file().get_basename(), "")

static func sayfalar(id: String) -> Array:
	return SAHNELER.get(id, [])

## Ara sahnenin bütün resimleri hazır mı? Eksik resimli panel düz renk kutuyla çizilir; hiç resim yoksa atla.
static func hazir(id: String) -> bool:
	for s in sayfalar(id):
		for p in s["paneller"]:
			if p.has("img") and ResourceLoader.exists("res://sanat/hikaye/panel/%s.jpg" % p["img"]):
				return true
	return false
