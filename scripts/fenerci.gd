extends Lamp
class_name Fenerci
## Fenerci: Ak'ın solgun bekçisi. Sırığının ucundaki fener önündeki zemini aydınlatır; ışık Katran'ı eritir.
##
## Davranış:
##   DEVRIYE  iki sınır arasında yürür; uçurum ya da duvarda durup fenerini sallayarak döner.
##   SUPHE    ışığında katı Katran'ı görür ya da arkasında adım / iniş sesi duyar: durur, o yana döner,
##            başının üstündeki "?" dolar. Dolarsa FARK; gölgeye kaçarsan ya da sıvılaşırsan söner.
##   FARK     irkilir, fenerini kaldırıp çevredeki düşmanları çağırır (DusmanOrtak.cagir): kaçma payı.
##   TAKIP    fenerini Katran'a çevirip peşine düşer (uçurum ve duvarda durur).
##   ARAMA    izini kaybedince son gördüğü yere yürür, iki yana bakınır, sonra devriyeye döner.
##   SILME    önden boyanınca fenerin camı kapanır: ışık söner, fenerci camı siler (koruma sn).
##            Silerken bir damla daha yerse yığılır; bitirirse fener kekeleyip yeniden yanar.
##   BAYGIN   yığılır, damlayı geri bırakır; bir daha kalkmaz.
## Arkasından gelen damla tek vuruşta yığar (SİNSİ VURUŞ).
## Düğümün konumu fenerdir (ışığın kaynağı); ayaklar `_ayak` (global) ve fener her karede elin yerine gider.

@export var patrol := Vector2(-160, 160)
@export var walk_speed := 42.0
@export var chase_speed := 82.0
@export var lose_time := 1.4
@export var yon := 1.0
## Cam silme süresi: bu sürede fener sönük ve bir damla daha fenerciyi yığar.
@export var koruma := 4.5

const BOY := 70.0
const SC := BOY / 306.0
const KARE_ADIM := 15.0
## Fenerin karedeki yeri (kare pikseli, ayak ortasına göre, sağa bakarken). kes_dusman.py ile ölçüldü.
const FENER_PX := {
	"fenerci_0": Vector2(204, -117), "fenerci_1": Vector2(198, -102), "fenerci_2": Vector2(199, -117), "fenerci_3": Vector2(208, -125),
	"fenerf_0": Vector2(163, -270), "fenerf_1": Vector2(197, -151), "fenerf_2": Vector2(222, -212), "fenerf_3": Vector2(142, -362),
	"fenersil_0": Vector2(150, -179), "fenersil_1": Vector2(142, -151), "fenersil_2": Vector2(149, -131), "fenersil_3": Vector2(249, -165),
	"fenerv_0": Vector2(178, -164), "fenerv_1": Vector2(131, -54), "fenerv_2": Vector2(131, -54),
}

enum { DEVRIYE, DUR, SUPHE, FARK, TAKIP, ARAMA, SILME, BAYGIN }
var _durum := DEVRIYE
var _st := 0.0
var _suphe := 0.0
var _gorme := 0.0
var _home_x := 0.0
var _ayak := Vector2.ZERO
var _adim := 0.0
var _hiz := 0.0
var _pl: Creature
var _son := Vector2.ZERO
var _kulak := {}
var _boya := Color.WHITE
var _cam := Color.WHITE
var _benek: Array = []
var _damlalar: Array = []
var _vur_t := -1.0
var _geri := 0.0
var _vur_yon := 1.0
var _kare := "fenerci_0"
var _gecis := 1.0          # poz ailesi değişince kısa bir ezilip toparlanma (sert sıçrama yumuşasın)
var _onceki_yon := 1.0
var _aile := "fenerci"     # gösterilen kare ailesi
var _ara_t := 0.0          # yürüme <-> öne eğilme arasında fenercig_0 ara karesi süresi
const ARA_SURE := 0.1
var _isaret := ""           # "?"/"!" en az ISARET_EN_AZ saniye görünür, tek karelik yanıp sönme olmaz
var _isaret_t := -10.0
const GECIS_SURE := 0.12
const ISARET_EN_AZ := 0.35
var _bak := 0.0
var _hazir := false

var boya_yaricap := 30.0

func _ready() -> void:
	length = 240.0 if length == 320.0 else length
	spread_deg = 46.0
	burn = 0.85
	super._ready()
	fixture = 2
	if Engine.is_editor_hint():
		return
	add_to_group("boya_hedef")
	add_to_group("dusman")
	_ayak = global_position
	_zemine_otur.call_deferred()

func _zemine_otur() -> void:
	var uzay := get_world_2d().direct_space_state
	var h := uzay.intersect_ray(PhysicsRayQueryParameters2D.create(global_position + Vector2(0, -20), global_position + Vector2(0, 600), 1 | 2))
	_ayak = Vector2(global_position.x, h["position"].y if h else global_position.y)
	_home_x = _ayak.x
	global_position = _fener_hedef()
	_hazir = true

## fenerf kareleri eski çizimden geldiği için fenerciden ~%10 küçük çizilmiş; aynı boyda görünsün.
const FENERF_OLCEK := 1.1

func _kare_olcek() -> float:
	return FENERF_OLCEK if _kare.begins_with("fenerf") else 1.0

func _fener_hedef() -> Vector2:
	var fp: Vector2 = Pal.ara_px(FENER_PX, _kare, FENER_PX["fenerci_0"]) * SC * _kare_olcek()
	return _ayak + Vector2(fp.x * yon, fp.y)

# ------------------------------------------------------------------ boya arayüzü

func boya_acik() -> bool:
	return _durum != BAYGIN
func boya_nokta() -> Vector2:
	return _ayak + Vector2(0, -BOY * 0.55)
func boya_hiz() -> Vector2:
	return Vector2(_hiz * yon, 0)

func boya_vur(renk: Color, v: Vector2) -> void:
	if _durum == BAYGIN:
		return
	_vur_t = 0.0
	_vur_yon = signf(v.x) if absf(v.x) > 0.01 else -yon
	_boya = renk
	var arkadan := absf(v.x) > 0.05 and signf(v.x) == yon
	if _durum == SILME or arkadan:
		_bayil(arkadan and _durum != SILME)
		return
	# önden: camı boyanır, fener söner, fenerci silmeye başlar
	_durum = SILME
	_st = 0.0
	_geri = 0.6
	_cam = renk
	set_power(false)
	melts = false
	remove_from_group("alarm")
	Ses.cal("catirti", global_position, -6.0, 0.2)
	Oyun.ogret_uyar("fenerci", "FENERİ BOYANDI · SİLERKEN BİR DAMLA DAHA", 1.8, "FENERİ BOYANDI")

func _bayil(sinsi: bool) -> void:
	_durum = BAYGIN
	_st = 0.0
	_geri = 1.0
	set_power(false)
	melts = false
	remove_from_group("boya_hedef")
	remove_from_group("alarm")
	remove_from_group("dusman")
	for i in 6:
		_benek.append({"p": Vector2(randf_range(-0.35, 0.3), randf_range(-0.95, -0.25)), "r": randf_range(0.05, 0.1)})
	Ses.cal("catirti", global_position, -2.0, 0.15)
	if sinsi:
		Hud.uyar("SİNSİ VURUŞ", 1.2)

## Başka bir düşman çağırdı: o yere bakmaya gider.
func uyar(poz: Vector2) -> void:
	if _durum in [DEVRIYE, DUR, ARAMA, SUPHE]:
		_son = poz
		_durum = ARAMA
		_st = 0.0
		_bak = 0.0

# ------------------------------------------------------------------ akış

func _gorunur() -> bool:
	if _pl == null or not is_instance_valid(_pl):
		_pl = get_tree().get_first_node_in_group("player")
		if _pl == null:
			return false
	if _pl.finished or _pl.form != Creature.Form.SOLID or not lit() or fan.size() < 3:
		return false
	# ışık önündeki zemini tarar: ayaklar ya da gövde ışıktaysa görür
	return Geometry2D.is_point_in_polygon(_pl.global_position + Vector2(0, -6), fan) \
		or Geometry2D.is_point_in_polygon(_pl.global_position + Vector2(0, -26), fan)

func _onu_kapali() -> bool:
	var uzay := get_world_2d().direct_space_state
	var on := _ayak + Vector2(yon * 30.0, 0)
	if uzay.intersect_ray(PhysicsRayQueryParameters2D.create(_ayak + Vector2(0, -20), on + Vector2(yon * 10.0, -20), 1 | 2)):
		return true
	return uzay.intersect_ray(PhysicsRayQueryParameters2D.create(on + Vector2(0, -8), on + Vector2(0, 30), 1 | 2)).is_empty()

## Işık yalnız önündeki yarım dairede döner.
func _yonlu(ac: float) -> float:
	if yon > 0.0:
		return clampf(wrapf(ac, -180.0, 180.0), -70.0, 85.0)
	return clampf(wrapf(ac, 0.0, 360.0), 95.0, 250.0)

func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint() or not _hazir:
		super._physics_process(delta)
		return
	_st += delta
	if _vur_t >= 0.0:
		_vur_t += delta
	var gor := _gorunur()
	if gor:
		_son = _pl.global_position
	var duydu := DusmanOrtak.duydu(_ayak + Vector2(0, -30), _pl, _kulak) if _pl else false
	_hiz = 0.0
	var hedef := 90.0 - yon * 58.0 + sin(_t * 3.0) * 3.0
	match _durum:
		DEVRIYE:
			_hiz = walk_speed
			var sinir := (yon > 0.0 and _ayak.x >= _home_x + patrol.y) or (yon < 0.0 and _ayak.x <= _home_x + patrol.x)
			if sinir or _onu_kapali():
				_durum = DUR
				_st = 0.0
				_hiz = 0.0
			_algila(gor, duydu)
		DUR:
			hedef = 90.0 - yon * (58.0 - 40.0 * sin(clampf(_st / 0.9, 0.0, 1.0) * PI))
			if _st > 0.9:
				yon = -yon
				_durum = DEVRIYE
			_algila(gor, duydu)
		SUPHE:
			var d := _son + Vector2(0, -24) - global_position
			if absf(d.x) > 12.0 and signf(d.x) != yon and _st > 0.2:
				yon = signf(d.x)
			hedef = _yonlu(rad_to_deg(d.angle()))
			if gor:
				_suphe += delta * (3.2 if d.length() < 170.0 else 2.0)
			else:
				_suphe -= delta * 0.4
				if duydu:
					_son = _pl.global_position
					_suphe = maxf(_suphe, 0.3)
			if _suphe >= 1.0:
				_fark()
			elif _suphe <= 0.0 and _st > 1.0:
				_suphe = 0.0
				_durum = DEVRIYE
		FARK:
			hedef = 90.0 - yon * 82.0
			if _st > 0.7:
				_durum = TAKIP
				_st = 0.0
				add_to_group("alarm")
		TAKIP:
			if _pl and is_instance_valid(_pl):
				var d := _pl.global_position + Vector2(0, -24) - global_position
				var dx := _pl.global_position.x - _ayak.x
				if absf(dx) > 18.0 and signf(dx) != yon:
					yon = signf(dx)
				hedef = _yonlu(rad_to_deg(d.angle()))
				if absf(dx) > 80.0 and not _onu_kapali():
					_hiz = chase_speed
			_gorme = 0.0 if gor else _gorme + delta
			if _gorme > lose_time or (_pl and (_pl.finished or _pl.form != Creature.Form.SOLID) and _gorme > 0.35):
				_durum = ARAMA
				_st = 0.0
				_bak = 0.0
				remove_from_group("alarm")
				Ses.cal("kayip", global_position, -6.0)
		ARAMA:
			var dx := _son.x - _ayak.x
			if absf(dx) > 30.0 and _st < 4.0 and _bak == 0.0 and not _onu_kapali():
				yon = signf(dx)
				_hiz = walk_speed * 1.25
			else:
				var once := _bak
				_bak += delta
				if int(once / 1.3) != int(_bak / 1.3):
					yon = -yon
				hedef = 90.0 - yon * (40.0 + 22.0 * sin(_bak * 2.6))
				if _bak > 4.0:
					_durum = DEVRIYE
					_st = 0.0
			_algila(gor, duydu)
		SILME:
			hedef = 90.0
			_geri = move_toward(_geri, 0.0, delta * 2.0)
			_ayak.x += _vur_yon * 60.0 * _geri * delta
			if _st > koruma:
				set_power(true)
				melts = true
				_durum = ARAMA
				_st = 0.0
				_bak = 0.0
				_son = _pl.global_position if _pl else _ayak
		BAYGIN:
			_geri = move_toward(_geri, 0.0, delta * 2.5)
			_ayak.x += _vur_yon * 70.0 * _geri * delta
			hedef = 90.0
	_ayak.x += yon * _hiz * delta
	_adim += _hiz * delta / KARE_ADIM
	var yeni := _kare_sec()
	var aile := yeni.rsplit("_", true, 1)[0]
	if aile != _aile:
		if (aile == "fenerf" and _aile == "fenerci") or (aile == "fenerci" and _aile == "fenerf"):
			_ara_t = ARA_SURE   # Codex'in çizdiği yarı eğilmiş ara poz
		else:
			_gecis = 0.0
		_aile = aile
	_gecis = minf(_gecis + delta / GECIS_SURE, 1.0)
	_ara_t = maxf(_ara_t - delta, 0.0)
	_kare = "fenercig_0" if _ara_t > 0.0 else yeni
	if yon != _onceki_yon:
		# dönüş: gövde bir an ezilip toparlanır, fener ışığı gövdenin içinden süzülmeden hızlıca yeni yanına geçer
		_gecis = 0.0
		_onceki_yon = yon
	global_position = global_position.lerp(_fener_hedef(), 1.0 - exp(-(40.0 if _gecis < 1.0 else 16.0) * delta))
	direction_deg = rad_to_deg(lerp_angle(deg_to_rad(direction_deg), deg_to_rad(hedef), 1.0 - exp(-6.0 * delta)))
	if _durum in [SILME, BAYGIN]:
		DusmanOrtak.damlat(_damlalar, _ayak + Vector2(0, -BOY * 0.5), BOY * 0.22, _ayak.y, delta, BoyaAtici.mat(_boya, 0.7), 3.0 if _st < 2.5 else 0.5)
	super._physics_process(delta)

func _algila(gor: bool, duydu: bool) -> void:
	if not (gor or duydu):
		return
	_durum = SUPHE
	_st = 0.0
	_suphe = maxf(_suphe, 0.3 if duydu and not gor else 0.1)
	_son = _pl.global_position
	Ses.cal("fark", global_position, -14.0, 0.3)

func _fark() -> void:
	_durum = FARK
	_st = 0.0
	_gorme = 0.0
	_suphe = 1.0
	Ses.cal("fark", global_position, -4.0)
	Pal.add_shake(1.5)
	DusmanOrtak.cagir(self, _son)

func _kare_sec() -> String:
	match _durum:
		BAYGIN:
			return Pal.ak("fenerv", clampf(_st / 0.25, 0.0, 2.0))
		SILME:
			if _st < 0.45:
				return Pal.ak("fenersil", clampf(_st / 0.3, 0.0, 0.5))
			if _st > koruma - 0.5:
				return Pal.ak("fenersil", 3.0 - clampf((koruma - _st) / 0.5, 0.0, 0.5))
			var f := fmod(_st * 4.0, 2.0)
			return Pal.ak("fenersil", 1.0 + (f if f < 1.5 else 0.5))
		SUPHE:
			# öne eğilip bakar (fenerciye en yakın poz); dik "ileri bakış" pozu oyunda kullanılmıyor
			return Pal.ak("fenerf", 2.0)
		FARK:
			# öne eğilip görür (fenerf_4). Eski pozdan gelen fener kaldırma kareleri (fenerf_5-6) fenerci
			# modelinden kopuk olduğu için kullanılmıyor; alarmı "!" işareti ve sarsıntı veriyor.
			return Pal.ak("fenerf", 2.0)
		ARAMA:
			if _hiz == 0.0:
				# öne eğilip bakar; sağa sola dönüşü yön değişimi verir
				return Pal.ak("fenerf", 2.0)
	if _hiz > 0.0:
		return Pal.ak("fenerci", _adim)
	# kovalarken ya da ararken durdu: yürüme karesinde (topuk havada) donmasın, öne eğilip baksın
	if _durum in [TAKIP, ARAMA]:
		return Pal.ak("fenerf", 2.0)
	return "fenerci_0"

func _process(delta: float) -> void:
	super._process(delta)
	if not Engine.is_editor_hint() and Rect2(global_position - Vector2(160, 160), Vector2(320, 320)).intersects(Pal.view_rect(self)):
		queue_redraw()

func _draw() -> void:
	if Engine.is_editor_hint() or not _hazir:
		_draw_sonme()
		return
	var ay := to_local(_ayak)
	DusmanOrtak.golge(self, ay + Vector2(0, 1), BOY * 0.42, 0.55)
	var tx := Pal.tex("kare/" + _kare)
	var flas := clampf(1.0 - _vur_t / 0.12, 0.0, 1.0) if _vur_t >= 0.0 else 0.0
	if tx:
		var sz := tx.get_size() * SC * _kare_olcek()
		var bob := absf(sin(_adim * PI)) * -1.5 if _hiz > 0.0 else 0.0
		var mod := Color.WHITE.lerp(BoyaAtici.mat(_boya), 0.5) if _durum == BAYGIN else Color.WHITE
		mod = mod.lerp(Color(2.5, 2.5, 2.5), flas)
		# poz değişimi: ayaklar yerde, gövde bir an ezilip toparlanır; dönüş: x ölçeği -1..1 arası kayar
		var ez := sin(_gecis * PI) * 0.07
		draw_set_transform(ay + Vector2(0, bob), 0.0, Vector2(yon * (1.0 + ez), 1.0 - ez))
		draw_texture_rect(tx, Rect2(-sz.x * 0.5, -sz.y + 4.0 * SC, sz.x, sz.y), false, mod)
		draw_set_transform(Vector2.ZERO)
	if _durum == SILME:
		# boyalı cam: silindikçe temizlenir, yanmadan hemen önce kekeler
		var temiz := clampf((_st - 0.45) / maxf(koruma - 1.0, 0.1), 0.0, 1.0)
		Ciz.daire(self, Vector2.ZERO, 6.5, Color(BoyaAtici.mat(_cam, 0.85), 0.95 - temiz * 0.75))
		if _st > koruma - 0.7 and fmod(_st * 12.0, 1.0) < 0.5:
			Ciz.daire(self, Vector2.ZERO, 5.0, Pal.g(2.2, 0.85))
	elif lit():
		var gl := _flick * _hum
		Ciz.daire(self, Vector2.ZERO, 13.0, Pal.g(1.3 * gl, 0.16))
		Ciz.daire(self, Vector2.ZERO, 8.0, Pal.g(1.7 * gl, 0.25))
		Ciz.daire(self, Vector2.ZERO, 4.0, Pal.g(2.8 * gl))
	if _durum == BAYGIN:
		var u := clampf(_st / 0.12, 0.0, 1.0)
		for b in _benek:
			var p: Vector2 = ay + Vector2(b["p"].x * BOY * yon, b["p"].y * BOY * (0.6 if _st > 0.5 else 1.0))
			Ciz.daire(self, p, b["r"] * BOY * u * 0.6, Color(BoyaAtici.mat(_boya, 0.6), 0.55))
		draw_set_transform(ay, 0.0, Vector2(1.0, 0.25))
		Ciz.daire(self, Vector2.ZERO, BOY * 0.55 * u, Color(BoyaAtici.mat(_boya, 0.5), 0.3))
		draw_set_transform(Vector2.ZERO)
	DusmanOrtak.damla_ciz(self, _damlalar.map(func(d): return {"p": to_local(d["p"]), "v": d["v"], "renk": d["renk"], "l": d["l"]}))
	var isaret := ""
	if _durum == SUPHE or (_durum == ARAMA and _hiz == 0.0):
		isaret = "?"
	elif _durum == FARK or (_durum == TAKIP and _st < 0.8):
		isaret = "!"
	if isaret != "":
		_isaret = isaret
		_isaret_t = _t
	elif _t - _isaret_t < ISARET_EN_AZ:
		isaret = _isaret
	DusmanOrtak.isaret(self, ay + Vector2(-yon * 4.0, -BOY - 16.0), isaret, _suphe if _durum == SUPHE else 1.0, _t)
	_draw_sonme()
