extends Lamp
class_name Gardiyan
## Gardiyan: Ak'ın iri, ağır bekçisi. Önünde ortası ampullü yuvarlak bir kalkan taşır; kalkanın ışığı önündeki
## yolu tarar ve Katran'ı eritir. Yavaş yürür, ağır döner; sırtı korumasızdır.
##
##   DEVRIYE / DUR  iki sınır arasında ağır ağır yürür.
##   DONUS          yarım saniyelik ağır dönüş (arkasındaki sesi duyunca da döner: sessiz yaklaş).
##   SUPHE / TAKIP  ışığında görürse durup bakar, sonra kalkanını sana çevirip itmeye gelir.
##   BLOK           önden gelen damla kalkanda patlar: ampulün camı boyanır, ışık söner, gardiyan sendeler.
##                  Bu sırada başına yukarıdan bir damla (lob) ya da sırtına bir damla onu yıkar.
##   BAYGIN         yıkılır, kalkanı yere düşer.
## Uyanık bir gardiyana önden atılan damla hep kalkana gelir: önce kalkanı boya, sonra başına at,
## ya da arkasına sız. Habersiz (devriyedeki) gardiyanın başına lob tek atışta yeter.
## Düğümün konumu kalkandaki ampuldür (ışığın kaynağı); ayaklar `_ayak`.

@export var patrol := Vector2(-140, 140)
@export var walk_speed := 30.0
@export var chase_speed := 52.0
@export var lose_time := 1.8
@export var yon := 1.0
## Kalkan boyanınca sendeleme süresi.
@export var sersem := 3.2

const BOY := 92.0
const SC := BOY / 338.0
const KARE_ADIM := 18.0
const AMPUL_PX := {
	"gardiyan_0": Vector2(133, -185), "gardiyan_1": Vector2(138, -130), "gardiyan_2": Vector2(191, -194), "gardiyan_3": Vector2(135, -187),
	"gardv_0": Vector2(189, -177), "gardv_1": Vector2(178, -165), "gardv_2": Vector2(230, -40),
}

enum { DEVRIYE, DUR, DONUS, SUPHE, TAKIP, BLOK, BAYGIN }
var _durum := DEVRIYE
var _st := 0.0
var _suphe := 0.0
var _gorme := 0.0
var _home_x := 0.0
var _ayak := Vector2.ZERO
var _adim := 0.0
var _nefes := 0.0          # dururken hafif nefes (donuk görünmesin)
var _hiz := 0.0
var _pl: Creature
var _son := Vector2.ZERO
var _kulak := {}
var _boya := Color.WHITE
var _benek: Array = []
var _damlalar: Array = []
var _vur_t := -1.0
var _geri := 0.0
var _vur_yon := 1.0
var _kare := "gardiyan_0"
var _donus_sonra := DEVRIYE
var _hazir := false
var _isaret_t := 0.0

var boya_yaricap := 40.0

func _ready() -> void:
	length = 290.0 if length == 320.0 else length
	spread_deg = 56.0
	burn = 0.9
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
	global_position = _ampul_hedef()
	direction_deg = 90.0 - yon * 75.0
	_hazir = true

func _ampul_hedef() -> Vector2:
	var fp: Vector2 = Pal.ara_px(AMPUL_PX, _kare, AMPUL_PX["gardiyan_0"]) * SC
	return _ayak + Vector2(fp.x * yon, fp.y)

# ------------------------------------------------------------------ boya arayüzü

func boya_acik() -> bool:
	return _durum != BAYGIN
func boya_nokta() -> Vector2:
	return _ayak + Vector2(-yon * 6.0, -BOY * 0.62)
func boya_hiz() -> Vector2:
	return Vector2(_hiz * yon, 0)

## Atıcı sorar: bu hedefe lob mu atılsın? Kalkanı boyalıyken ya da habersizken başı açıktır.
func boya_lob(atan: Vector2) -> bool:
	var onunde := signf(atan.x - _ayak.x) == yon
	return onunde and _durum in [BLOK, DEVRIYE, DUR]

func boya_vur(renk: Color, v: Vector2) -> void:
	if _durum == BAYGIN:
		return
	_vur_t = 0.0
	_boya = renk
	_vur_yon = signf(v.x) if absf(v.x) > 0.01 else -yon
	var arkadan := absf(v.x) > 0.05 and signf(v.x) == yon and _durum != DONUS
	var ustten := v.y > 0.35
	if arkadan:
		_bayil("SİNSİ VURUŞ")
	elif ustten and _durum == BLOK:
		_bayil("KAFASINA!")
	elif ustten and _durum in [DEVRIYE, DUR]:
		_bayil("HABERSİZ YAKALADIN")
	else:
		_blok()

func _blok() -> void:
	var ilk := _durum != BLOK
	_durum = BLOK
	_st = 0.0
	_geri = 0.7
	set_power(false)
	melts = false
	remove_from_group("alarm")
	Pal.add_shake(1.5)
	Ses.cal("catirti", global_position, -5.0, 0.25)
	if ilk:
		Oyun.ogret_uyar("gardiyan", "KALKANDA PATLADI · ŞİMDİ BAŞINA AT YA DA ARKASINA GEÇ", 2.2, "KALKANDA PATLADI")

func _bayil(yazi: String) -> void:
	_durum = BAYGIN
	_st = 0.0
	_geri = 1.0
	set_power(false)
	melts = false
	remove_from_group("boya_hedef")
	remove_from_group("alarm")
	remove_from_group("dusman")
	for i in 6:
		_benek.append({"p": Vector2(randf_range(-0.45, 0.25), randf_range(-0.95, -0.35)), "r": randf_range(0.05, 0.1)})
	Pal.add_shake(3.0)
	Ses.cal("catirti", global_position, 0.0, 0.1)
	Ses.cal("cokme", global_position, -6.0, 0.1)
	Hud.uyar(yazi, 1.3)

func uyar(poz: Vector2) -> void:
	if _durum in [DEVRIYE, DUR]:
		_son = poz
		if signf(poz.x - _ayak.x) != yon:
			_don(SUPHE)
		else:
			_durum = SUPHE
			_st = 0.0
			_suphe = 0.4

# ------------------------------------------------------------------ akış

func _gorunur() -> bool:
	if _pl == null or not is_instance_valid(_pl):
		_pl = get_tree().get_first_node_in_group("player")
		if _pl == null:
			return false
	if _pl.finished or _pl.form != Creature.Form.SOLID or not lit() or fan.size() < 3:
		return false
	return Geometry2D.is_point_in_polygon(_pl.global_position + Vector2(0, -6), fan) \
		or Geometry2D.is_point_in_polygon(_pl.global_position + Vector2(0, -26), fan)

func _onu_kapali() -> bool:
	var uzay := get_world_2d().direct_space_state
	var on := _ayak + Vector2(yon * 46.0, 0)
	if uzay.intersect_ray(PhysicsRayQueryParameters2D.create(_ayak + Vector2(0, -24), on + Vector2(yon * 10.0, -24), 1 | 2)):
		return true
	return uzay.intersect_ray(PhysicsRayQueryParameters2D.create(on + Vector2(0, -8), on + Vector2(0, 30), 1 | 2)).is_empty()

func _don(sonra: int) -> void:
	_durum = DONUS
	_st = 0.0
	_donus_sonra = sonra

func _yonlu(ac: float) -> float:
	if yon > 0.0:
		return clampf(wrapf(ac, -180.0, 180.0), -35.0, 45.0)
	return clampf(wrapf(ac, 0.0, 360.0), 135.0, 215.0)

func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint() or not _hazir:
		super._physics_process(delta)
		return
	_st += delta
	_isaret_t -= delta
	if _vur_t >= 0.0:
		_vur_t += delta
	var gor := _gorunur()
	if gor:
		_son = _pl.global_position
	var duydu := DusmanOrtak.duydu(_ayak + Vector2(0, -40), _pl, _kulak) if _pl else false
	_hiz = 0.0
	var hedef := 90.0 - yon * 75.0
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
			if _st > 1.2:
				_don(DEVRIYE)
			_algila(gor, duydu)
		DONUS:
			# ağır dönüş: ışık yere iner, yarıda yön değişir
			hedef = 90.0
			if _st >= 0.55:
				yon = -yon
				_durum = _donus_sonra
				_st = 0.0
				direction_deg = 90.0 - yon * 60.0
		SUPHE:
			var d := _son + Vector2(0, -24) - global_position
			if signf(_son.x - _ayak.x) != yon and absf(_son.x - _ayak.x) > 20.0:
				_don(SUPHE)
			hedef = _yonlu(rad_to_deg(d.angle()))
			if gor:
				_suphe += delta * 2.6
			else:
				_suphe -= delta * 0.35
				if duydu:
					_son = _pl.global_position
			if _suphe >= 1.0:
				_durum = TAKIP
				_st = 0.0
				_gorme = 0.0
				_isaret_t = 1.0
				add_to_group("alarm")
				Ses.cal("fark", global_position, -3.0, 0.1)
				Pal.add_shake(2.0)
				DusmanOrtak.cagir(self, _son)
			elif _suphe <= 0.0 and _st > 1.4:
				_suphe = 0.0
				_durum = DEVRIYE
		TAKIP:
			if _pl and is_instance_valid(_pl):
				var dx := _pl.global_position.x - _ayak.x
				hedef = _yonlu(rad_to_deg((_pl.global_position + Vector2(0, -24) - global_position).angle()))
				if signf(dx) != yon and absf(dx) > 30.0:
					_don(TAKIP)
				elif absf(dx) > 60.0 and not _onu_kapali():
					_hiz = chase_speed
			_gorme = 0.0 if gor else _gorme + delta
			if _gorme > lose_time or (_pl and (_pl.finished or _pl.form != Creature.Form.SOLID) and _gorme > 0.5):
				_durum = SUPHE
				_st = 0.0
				_suphe = 0.6
				remove_from_group("alarm")
				Ses.cal("kayip", global_position, -6.0)
		BLOK:
			hedef = 90.0 - yon * 40.0
			_geri = move_toward(_geri, 0.0, delta * 1.8)
			_ayak.x -= yon * 40.0 * _geri * delta
			if _st > sersem:
				set_power(true)
				melts = true
				_durum = SUPHE
				_st = 0.0
				_suphe = 0.7
				if _pl:
					_son = _pl.global_position
		BAYGIN:
			_geri = move_toward(_geri, 0.0, delta * 2.0)
			_ayak.x += _vur_yon * 50.0 * _geri * delta
			hedef = 90.0
	_ayak.x += yon * _hiz * delta
	_adim += _hiz * delta / KARE_ADIM
	if _hiz == 0.0 and _durum not in [BAYGIN, BLOK, DONUS]:
		# durunca adım ortasında donmasın: yürüme hızında en yakın tam poza (ayaklar yerde) otursun
		_adim = move_toward(_adim, ceilf(_adim - 0.001), walk_speed * delta / KARE_ADIM)
		_nefes += delta
	_kare = _kare_sec()
	global_position = global_position.lerp(_ampul_hedef(), 1.0 - exp(-14.0 * delta))
	direction_deg = rad_to_deg(lerp_angle(deg_to_rad(direction_deg), deg_to_rad(hedef), 1.0 - exp(-4.0 * delta)))
	if _durum in [BLOK, BAYGIN]:
		var kaynak := global_position if _durum == BLOK else _ayak + Vector2(-yon * 10.0, -BOY * 0.75)
		DusmanOrtak.damlat(_damlalar, kaynak, 8.0 if _durum == BLOK else BOY * 0.25, _ayak.y, delta, BoyaAtici.mat(_boya, 0.7), 4.0 if _st < 2.0 else 0.8)
	super._physics_process(delta)

func _algila(gor: bool, duydu: bool) -> void:
	if gor:
		_durum = SUPHE
		_st = 0.0
		_suphe = maxf(_suphe, 0.15)
		Ses.cal("fark", global_position, -14.0, 0.3)
	elif duydu:
		_son = _pl.global_position
		_suphe = 0.35
		if signf(_son.x - _ayak.x) != yon:
			_don(SUPHE)
		else:
			_durum = SUPHE
			_st = 0.0
		Ses.cal("fark", global_position, -14.0, 0.3)

func _kare_sec() -> String:
	match _durum:
		BAYGIN:
			return Pal.ak("gardv", clampf(1.0 + (_st - 0.25) / 0.2, 1.0, 2.0))
		BLOK:
			return "gardv_0"
		DONUS:
			return "gardiyan_1"
	return Pal.ak("gardiyan", _adim)

func _process(delta: float) -> void:
	super._process(delta)
	if not Engine.is_editor_hint() and Rect2(global_position - Vector2(200, 200), Vector2(400, 400)).intersects(Pal.view_rect(self)):
		queue_redraw()

func _draw() -> void:
	if Engine.is_editor_hint() or not _hazir:
		_draw_sonme()
		return
	var ay := to_local(_ayak)
	DusmanOrtak.golge(self, ay + Vector2(0, 1), BOY * 0.5, 0.6)
	var tx := Pal.tex("kare/" + _kare)
	var flas := clampf(1.0 - _vur_t / 0.12, 0.0, 1.0) if _vur_t >= 0.0 else 0.0
	if tx:
		var sz := tx.get_size() * SC
		var bob := absf(sin(_adim * PI)) * -2.0 if _hiz > 0.0 else sin(_nefes * 2.4) * 1.2
		var sars := sin(_st * 40.0) * 2.0 * _geri if _durum == BLOK else 0.0
		# dönüşte yarı yolda gövde incelir (ağır dönüş hissi)
		var sx := yon
		if _durum == DONUS:
			sx = yon * maxf(absf(cos(_st / 0.55 * PI)), 0.25) * (1.0 if _st < 0.275 else -1.0)
		var mod := Color.WHITE.lerp(BoyaAtici.mat(_boya), 0.45) if _durum == BAYGIN else Color.WHITE
		mod = mod.lerp(Color(2.5, 2.5, 2.5), flas)
		draw_set_transform(ay + Vector2(sars, bob), 0.0, Vector2(sx, 1.0))
		draw_texture_rect(tx, Rect2(-sz.x * 0.5, -sz.y + 4.0 * SC, sz.x, sz.y), false, mod)
		draw_set_transform(Vector2.ZERO)
	if _durum == BLOK:
		var temiz := clampf((_st - 0.5) / maxf(sersem - 0.8, 0.1), 0.0, 1.0)
		Ciz.daire(self, Vector2.ZERO, 8.0, Color(BoyaAtici.mat(_boya, 0.85), 0.95 - 0.6 * temiz))
		if _st > sersem - 0.6 and fmod(_st * 12.0, 1.0) < 0.5:
			Ciz.daire(self, Vector2.ZERO, 6.0, Pal.g(2.2, 0.8))
	elif lit():
		var gl := _flick * _hum
		Ciz.daire(self, Vector2.ZERO, 16.0, Pal.g(1.3 * gl, 0.15))
		Ciz.daire(self, Vector2.ZERO, 9.0, Pal.g(1.8 * gl, 0.3))
		Ciz.daire(self, Vector2.ZERO, 4.5, Pal.g(2.8 * gl))
	if _durum == BAYGIN:
		var u := clampf(_st / 0.15, 0.0, 1.0)
		for b in _benek:
			var p: Vector2 = ay + Vector2(b["p"].x * BOY * yon, b["p"].y * BOY * (0.7 if _st > 0.35 else 1.0))
			Ciz.daire(self, p, b["r"] * BOY * u * 0.6, Color(BoyaAtici.mat(_boya, 0.6), 0.55))
	DusmanOrtak.damla_ciz(self, _damlalar.map(func(d): return {"p": to_local(d["p"]), "v": d["v"], "renk": d["renk"], "l": d["l"]}))
	var isaret := ""
	if _durum == SUPHE:
		isaret = "?"
	elif _isaret_t > 0.0 and _durum == TAKIP:
		isaret = "!"
	DusmanOrtak.isaret(self, ay + Vector2(-yon * 10.0, -BOY - 14.0), isaret, _suphe if _durum == SUPHE else 1.0, _t)
	_draw_sonme()
