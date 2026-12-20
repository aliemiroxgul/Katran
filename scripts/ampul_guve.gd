extends Lamp
class_name AmpulGuve
## Ampul güvesi: karnı eski bir ampul olan solgun güve. Yuvasının çevresinde süzülür, ampulü aşağıya
## titrek bir ışık döker; ışık Katran'ı eritir. Katı Katran yaklaşınca üstüne doğru süzülür ve tepesinde
## dolanır; Katran eriyip sızarsa ya da uzaklaşırsa yuvasına döner.
## Katran'ın tepesinde bir süre dolandıktan sonra DALIŞ yapar: önce ampulü kekeleyerek parlar (şarj, ~0.8 sn;
## kaçma işareti), sonra Katran'ın üstüne pike yapıp geniş bir ışık patlaması saçar. Patlamadan sonra
## yorgun düşer: ampulü birkaç saniye söner ve yavaşça yükselir (vurmak için en iyi an).
## Çevredeki bir düşman Katran'ı fark edip çağırınca o yere doğru süzülür.
## Bir damla boya (F) ampulü boyar: ışık söner, güve yere düşer ve damlayı geri bırakır.
## `top_atar` (varsayılan, bütün güveler): ışığı yoktur ve dalmaz; Katran'ı görünce gerilip renksiz boya
## topu atar (ak_top.gd). Düşeceği yer işaretlenir, kaçılır. Üst üste iki isabet eritir (`top_isi`).
## Yukarıdaki ışık ve dalış davranışı yalnız `top_atar = false` iken geçerlidir.
## Düğümün konumu ampuldür (ışığın kaynağı).

## Yuvanın çevresinde süzülme genişliği (yatay, piksel).
@export var gezinti := 120.0
## Katran bu kadar yakına gelirse peşine düşer (yatay).
@export var fark_mesafe := 360.0
@export var hiz := 85.0
## Yuvasından en çok bu kadar uzaklaşır.
@export var tasma := 420.0
## Işık ve dalış yerine renksiz boya topu atar.
@export var top_atar := true
## Bir topun ısısı (1: tek topta erir).
@export var top_isi := 0.8

const Top := preload("res://scripts/ak_top.gd")
const TOP_ARA := 3.4       # iki top arası (sn)
const TOP_RENK := Color(0.62, 0.62, 0.62)

const OLCEK := 0.16        # sheet pikseli -> dünya
const CIRPMA_FPS := 16.0

var _home := Vector2.ZERO
var _pl: Creature
var _takip := false
var _v := Vector2.ZERO
var _yon := 1.0
var _boyali := false
var _dus_v := 0.0
var _yerde := false
var _st := 0.0
var _boya := Color.WHITE
var _benek: Array = []
var _dongu := 0.0
enum { SUZ, SARJ, DALIS, PARLAMA, YORGUN }
var _evre := SUZ
var _et := 0.0             # evre süresi
var _ust_t := 0.0          # Katran'ın tepesinde geçen süre (dalış için)
var _bekleme := 1.5        # iki dalış arası
var _dalis_hedef := Vector2.ZERO
var _cagri := Vector2.ZERO
var _cagri_t := 0.0
var _isaret_t := 0.0
var _boy0 := 250.0
var _yay0 := 64.0

var boya_yaricap := 26.0

func _ready() -> void:
	if length == 320.0:
		length = 250.0
	if spread_deg == 46.0:
		spread_deg = 64.0
	direction_deg = 90.0
	flicker = true
	burn = 0.8
	super._ready()
	fixture = 2
	_boy0 = length
	_yay0 = spread_deg
	if Engine.is_editor_hint():
		return
	add_to_group("boya_hedef")
	add_to_group("dusman")
	_home = position
	_dongu = randf() * TAU
	if top_atar:
		off = true
		melts = false
		_flick = 0.0
		_bekleme = 2.0

func boya_acik() -> bool:
	return not _boyali
func boya_nokta() -> Vector2:
	return global_position + Vector2(_yon * 10.0, -6.0)
func boya_hiz() -> Vector2:
	return _v

func boya_vur(renk: Color, v: Vector2) -> void:
	if _boyali:
		return
	_boyali = true
	_st = 0.0
	_boya = renk
	_dus_v = -120.0
	_v = Vector2(signf(v.x) * 90.0, 0)
	melts = false
	set_power(false)
	intensity = 1.0
	remove_from_group("boya_hedef")
	remove_from_group("alarm")
	remove_from_group("dusman")
	if not top_atar and _evre in [SARJ, DALIS]:
		Hud.uyar("DALIŞTA VURDUN", 1.0)
	for i in 7:
		_benek.append({"p": Vector2(randf_range(-14, 22), randf_range(-14, 8)), "r": randf_range(2.5, 5.5)})
	Ses.cal("catirti", global_position, -4.0, 0.2)

func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		super._physics_process(delta)
		return
	_st += delta
	if _boyali:
		_dus(delta)
		super._physics_process(delta)
		return
	if _pl == null or not is_instance_valid(_pl):
		_pl = get_tree().get_first_node_in_group("player")
	_et += delta
	_bekleme -= delta
	_cagri_t -= delta
	_isaret_t -= delta
	var pl_ok := _pl != null and not _pl.finished and _pl.form == Creature.Form.SOLID
	match _evre:
		SARJ:
			# ampul kekeleyerek parlar, güve hafifçe geri çekilir: kaçma işareti
			_v = _v.lerp(Vector2(0, -30), 1.0 - exp(-4.0 * delta))
			intensity = 1.0 + 0.8 * (_et / 0.8)
			_flick_on = 1.0 if fmod(_et * (8.0 + _et * 14.0), 1.0) < 0.6 else 0.35
			direction_deg = rad_to_deg((_dalis_hedef - global_position).angle())
			if pl_ok:
				_dalis_hedef = _dalis_hedef.lerp(_pl.global_position + Vector2(0, -20), 1.0 - exp(-3.0 * delta))
			if _et > 0.8 and top_atar:
				if pl_ok:
					_top_at()
				_evre_gec(SUZ)
				_bekleme = TOP_ARA
			elif _et > 0.8:
				_evre_gec(DALIS)
				intensity = 1.3
				Ses.cal("fark", global_position, -6.0, 0.4)
			position += _v * delta
		DALIS:
			var d := _dalis_hedef + Vector2(0, -34) - global_position
			_v = d.normalized() * 430.0
			direction_deg = rad_to_deg(_v.angle())
			var adim := _v * delta
			if adim.length() >= d.length():
				adim = d
			var h := get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(global_position, global_position + adim + adim.normalized() * 24.0, 1 | 2))
			if h:
				adim = (h["position"] - global_position) - adim.normalized() * 24.0
			position += adim
			if h or d.length() < 6.0 or _et > 0.7:
				_evre_gec(PARLAMA)
				_v = Vector2.ZERO
				Pal.add_shake(2.5)
				Ses.cal("kivilcim", global_position, -2.0, 0.2)
		PARLAMA:
			var u := clampf(_et / 0.55, 0.0, 1.0)
			intensity = lerpf(2.2, 1.0, u)
			spread_deg = lerpf(130.0, _yay0, u * u)
			length = lerpf(_boy0 * 0.75, _boy0, u)
			direction_deg = 90.0
			if _et > 0.55:
				_evre_gec(YORGUN)
				spread_deg = _yay0
				length = _boy0
				intensity = 1.0
				melts = false
				_flick_on = 0.12
		YORGUN:
			_flick_on = 0.12 if _et < 2.0 else (1.0 if fmod(_et * 10.0, 1.0) < 0.5 else 0.12)
			_v = _v.lerp(Vector2(0, -26), 1.0 - exp(-2.0 * delta))
			if global_position.y < _home.y:
				_v.y = maxf(_v.y, 0.0)
			position += _v * delta
			if _et > 2.6:
				melts = true
				_flick_on = 1.0
				_evre_gec(SUZ)
				_bekleme = 2.2
		SUZ:
			_suz(delta, pl_ok)
	super._physics_process(delta)

func _evre_gec(e: int) -> void:
	_evre = e
	_et = 0.0
	# Lamp'ın kendi kekelemesi evrelerin ışık oyununu ezmesin
	flicker = e == SUZ

## Başka bir düşman çağırdı: o yere doğru süzülür (yuvasından taşma sınırı içinde).
func uyar(poz: Vector2) -> void:
	if _boyali:
		return
	_cagri = Vector2(clampf(poz.x, _home.x - tasma, _home.x + tasma), _home.y)
	_cagri_t = 3.5

func _suz(delta: float, pl_ok: bool) -> void:
	var hedef := _home + Vector2(sin(_t * 0.6 + _dongu) * gezinti, sin(_t * 1.3 + _dongu) * 14.0)
	if _cagri_t > 0.0:
		hedef = _cagri + Vector2(sin(_t * 1.1) * 50.0, sin(_t * 2.0) * 10.0)
	var takip := false
	if pl_ok:
		var dx := _pl.global_position.x - global_position.x
		if absf(dx) < fark_mesafe and absf(_pl.global_position.x - _home.x) < tasma and absf(_pl.global_position.y - _home.y) < 520.0:
			takip = true
			hedef = Vector2(_pl.global_position.x + sin(_t * 1.7) * 40.0, _home.y + sin(_t * 2.3) * 10.0)
			_ust_t = _ust_t + delta if absf(dx) < 90.0 else maxf(_ust_t - delta * 0.5, 0.0)
			if top_atar:
				if _bekleme <= 0.0 and absf(dx) < 380.0 and _goruyor():
					_evre_gec(SARJ)
					_isaret_t = 0.9
			elif _ust_t > 1.1 and _bekleme <= 0.0 and _pl.global_position.y > global_position.y + 40.0:
				_ust_t = 0.0
				_dalis_hedef = _pl.global_position + Vector2(0, -20)
				_evre_gec(SARJ)
				_isaret_t = 0.9
	if takip and not _takip:
		Ses.cal("fark", global_position, -8.0, 0.2)
		_isaret_t = 0.9
		DusmanOrtak.cagir(self, _pl.global_position)
		add_to_group("alarm")
	elif not takip and _takip:
		remove_from_group("alarm")
	_takip = takip
	var istek := (hedef - global_position)
	var hz := hiz * (1.0 if takip else 0.6)
	var hedef_v := istek.limit_length(hz) if istek.length() > 4.0 else Vector2.ZERO
	_v = _v.lerp(hedef_v, 1.0 - exp(-2.5 * delta))
	position += _v * delta
	if absf(_v.x) > 8.0:
		_yon = signf(_v.x)
	direction_deg = 90.0 + clampf(-_v.x * 0.12, -18.0, 18.0)

## Arada duvar ya da platform yok mu?
func _goruyor() -> bool:
	return get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(global_position, _pl.global_position + Vector2(0, -30), 1)).is_empty()

## Renksiz top: Katran'ın şu anki yerine.
func _top_at() -> void:
	var hedef := _pl.global_position + Vector2(0, -20)
	var bas := global_position + Vector2(0, 14)
	Top.at(get_parent(), bas, hedef, clampf(bas.distance_to(hedef) / 420.0, 1.0, 1.5), TOP_RENK, top_isi, 11.0)
	Ses.cal("zipla", bas, -4.0, 0.2)
	_v.y = -60.0   # geri tepme

## Boyalı güve: savrulup düşer, zemine konunca yatar.
func _dus(delta: float) -> void:
	if _yerde:
		return
	_dus_v += 900.0 * delta
	_v.x = move_toward(_v.x, 0.0, delta * 60.0)
	var adim := Vector2(_v.x, _dus_v) * delta
	var q := PhysicsRayQueryParameters2D.create(global_position, global_position + adim + Vector2(0, 8), 1 | 2)
	var h := get_world_2d().direct_space_state.intersect_ray(q)
	if h:
		global_position = h["position"] - Vector2(0, 8)
		_yerde = true
		Ses.cal("damla", global_position, 4.0, 0.2)
	else:
		position += adim
		if _st > 6.0:
			_yerde = true

func _process(delta: float) -> void:
	super._process(delta)
	if not Engine.is_editor_hint() and Rect2(global_position - Vector2(120, 120), Vector2(240, 240)).intersects(Pal.view_rect(self)):
		queue_redraw()

func _draw() -> void:
	if not Engine.is_editor_hint() and not _boyali:
		_golge_ciz()
	var fps := CIRPMA_FPS * (0.45 if _evre == YORGUN else 1.0)
	var ad := Pal.ak("ampul", _t * fps)
	var aci := 0.0
	if _evre == SARJ and Pal.tex("kare/ampuld_0"):
		ad = Pal.ak("ampuld", fmod(_et * 10.0, 2.0) if fmod(_et * 10.0, 2.0) < 1.5 else 0.5)
	elif _evre == DALIS and Pal.tex("kare/ampuld_2"):
		ad = Pal.ak("ampuld", 2)
		aci = clampf(_v.angle() - PI * 0.5, -0.9, 0.9) * (1.0 if _yon > 0.0 else -1.0) * 0.5
	elif _evre == PARLAMA and Pal.tex("kare/ampuld_3"):
		ad = Pal.ak("ampuld", 3)
	if _boyali:
		ad = "ampulyat_0" if _yerde else "ampulv_0"
		aci = 0.0 if _yerde else _st * 7.0 * -signf(_v.x + 0.01)
	var tx := Pal.tex("kare/" + ad)
	if tx:
		var sz := tx.get_size() * OLCEK
		draw_set_transform(Vector2.ZERO, aci, Vector2(_yon, 1.0))
		var mod := Color.WHITE.lerp(BoyaAtici.mat(_boya), 0.45) if _boyali else Color.WHITE
		if _yerde:
			# taban hizalı yatış karesi: ampul merkezi hücrenin sol tarafında
			draw_texture_rect(tx, Rect2(-sz.x * 0.5, -sz.y + 8.0, sz.x, sz.y), false, mod)
		else:
			draw_texture_rect(tx, Rect2(-sz * 0.5, sz), false, mod)
		draw_set_transform(Vector2.ZERO)
	else:
		Ciz.daire(self, Vector2.ZERO, 7.0, Pal.g(0.8))
		draw_line(Vector2(-14, -14), Vector2(14, -6), Pal.g(0.7), 3.0)
	if _boyali:
		var u := clampf(_st / 0.1, 0.0, 1.0)
		for b in _benek:
			var p: Vector2 = b["p"]
			Ciz.daire(self, Vector2(p.x * _yon, p.y + (6.0 if _yerde else 0.0)).rotated(aci), b["r"] * u * 0.7, Color(BoyaAtici.mat(_boya, 0.7), 0.85))
	elif lit():
		var gl := _flick * _hum
		var fazla := clampf(intensity - 1.0, 0.0, 1.5)
		Ciz.daire(self, Vector2.ZERO, 12.0 + 7.0 * fazla, Pal.g(1.3 * gl, 0.18 + 0.06 * fazla))
		Ciz.daire(self, Vector2.ZERO, 5.0, Pal.g((2.4 + 0.6 * fazla) * gl, 0.9))
	if top_atar and _evre == SARJ and not _boyali:
		var tb := 11.0 * clampf(_et / 0.8, 0.0, 1.0)
		Ciz.daire(self, Vector2(0, 14), tb + 2.5, Color(0, 0, 0, 0.9))
		Ciz.daire(self, Vector2(0, 14), tb, TOP_RENK)
	if _evre == PARLAMA:
		# patlama halkası
		var u := clampf(_et / 0.55, 0.0, 1.0)
		Ciz.yay(self, Vector2.ZERO, 14.0 + 90.0 * u, 0.0, TAU, 40, Pal.g(2.2, (1.0 - u) * 0.7), 3.0 * (1.0 - u) + 0.5)
	if _isaret_t > 0.0 and not _boyali:
		DusmanOrtak.isaret(self, Vector2(0, -34), "!", 1.0, _t)
	_draw_sonme()

## Zemindeki gölge: yükseklik arttıkça küçülür ve solar.
func _golge_ciz() -> void:
	var h := get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(global_position, global_position + Vector2(0, 500), 1 | 2))
	if h:
		var yuk: float = h["position"].y - global_position.y
		var k := clampf(1.0 - yuk / 500.0, 0.15, 1.0)
		DusmanOrtak.golge(self, to_local(h["position"]), 22.0 * (0.5 + 0.5 * k), 0.45 * k)
