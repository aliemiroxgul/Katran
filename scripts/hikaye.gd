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
##   img   : sanat/hikaye/panel/<img>.jpg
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
	"level_06": "boss",
}

const SAHNELER := {
	"giris": [
		{"paneller": [
			{"r": [0.0, 0.0, 1.0, 0.56], "img": "g1_renkli_sehir", "sure": 4.5, "hiza": [0.5, 0.18],
				"yazi": "Bir zamanlar her şey renkliydi."},
			{"r": [0.0, 0.58, 0.54, 0.42], "img": "g2_katran_mutlu", "sure": 4.5, "hiza": [0.5, 0.75],
				"yazi": "Katran gölgelerde yaşardı. Işık o zamanlar ılıktı, kimseyi yakmazdı."},
			{"r": [0.56, 0.58, 0.44, 0.42], "img": "g3_ak_lab", "sure": 5.0,
				"yazi": "Şehrin ucundaki beyaz fenerde ise Ak yaşardı.\nRenklere hiç tahammülü yoktu."},
		]},
		{"paneller": [
			{"r": [0.0, 0.0, 0.38, 1.0], "img": "g4_salter", "sure": 3.6, "ses": "salter",
				"konus": ["Ak", "Bu kadar renk\nfazla.", [0.5, 0.14], [0.62, 0.42]]},
			{"r": [0.40, 0.0, 0.60, 1.0], "img": "g1_renkli_sehir", "sure": 7.0, "ses": "yansima",
				"efekt": "renk_sil", "odak": [0.37, 0.17], "hiza": [0.38, 0.5], "yanki": "ŞAK!",
				"yazi": "Ak şalteri indirdi. Ve renkler söndü.", "yazi_alt": true},
		]},
		{"paneller": [
			{"r": [0.0, 0.0, 0.49, 0.5], "img": "g6_katran_eriyor", "sure": 4.5, "ses": "eri",
				"yazi": "Renk gidince ışık bembeyaz kesildi. Artık yakıyordu."},
			{"r": [0.51, 0.0, 0.49, 0.5], "img": "g7_damla", "sure": 4.5, "ses": "damla",
				"yazi": "Ama suya sinen renk sönmemişti."},
			{"r": [0.0, 0.52, 1.0, 0.48], "img": "g8_yola_cik", "sure": 5.5,
				"yazi": "Makine fenerin tepesindeydi. Katran yol boyu renk damlalarını toplayıp\noraya gidecek, makineyi kendi renkleriyle boğacaktı."},
		]},
	],
	"metro": [{"paneller": [
		{"r": [0.06, 0.04, 0.88, 0.92], "img": "a2_metro", "sure": 5.0,
			"yazi": "Logarın öbür ucu eski metroya çıkıyordu.\nKaranlıkta bir renk damlası parladı."},
	]}],
	"dokum": [{"paneller": [
		{"r": [0.06, 0.04, 0.88, 0.92], "img": "a3_dokum", "sure": 5.0,
			"yazi": "Döküm fabrikasının ocakları da artık beyaz yanıyordu."},
	]}],
	"firtina": [{"paneller": [
		{"r": [0.06, 0.04, 0.88, 0.92], "img": "a4_firtina", "sure": 5.0, "ses": "gok_gurultu",
			"yazi": "Limana fırtına çökmüştü. Fenerin ışığı yağmuru yarıyordu."},
	]}],
	"fener": [{"paneller": [
		{"r": [0.06, 0.04, 0.88, 0.92], "img": "a5_fener", "sure": 5.0,
			"yazi": "Sonunda fener. Ak, tepedeki camın ardından onu izliyordu."},
	]}],
	"boss": [{"paneller": [
		{"r": [0.0, 0.0, 1.0, 0.72], "img": "b1_boss", "sure": 5.0,
			"konus": ["Ak", "Renkleri geri mi istiyorsun?\nGel de al!", [0.3, 0.14], [0.42, 0.34]]},
		{"r": [0.18, 0.75, 0.64, 0.25], "renk": true, "sure": 5.0,
			"yazi": "Topladığın damlaları makinenin cam depolarına fırlat.\nF  fırlat   ·   ışık seni eritir, gölgede kal"},
	]}],
	"son": [
		{"paneller": [
			{"r": [0.04, 0.03, 0.92, 0.94], "img": "b2_patlama", "sure": 5.0, "ses": "catirti", "yanki": "ÇATIRT!",
				"yazi": "Depolar çatladı. Hapsolan bütün renkler fenerden taştı."},
		]},
		{"paneller": [
			{"r": [0.04, 0.03, 0.92, 0.94], "img": "s2_renkler_dondu", "sure": 7.0,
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
