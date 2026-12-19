extends Lamp
class_name Fenerci
## Fenerci: Ak'ın solgun bekçisi. Sırığın ucundaki fenerle önündeki zemini aydınlatarak devriye gezer;
## fenerin ışığı Katran'ı eritir. Katı Katran'ı ışığında görürse bir an durur, sonra fenerini ona çevirip
## peşine düşer; göremezse (gölgede kalırsan, eriyip sızarsan) bir süre sonra devriyesine döner.
## Bir damla boya (F) fenerin camını boyar: ışık söner, fenerci yere yığılır ve damlayı geri bırakır.
## Düğümün konumu fenerdir (ışığın kaynağı); gövde arkada çizilir. Sahneye zemine yakın bir yere konur,
## açılışta fener yüksekliğine oturur.

## Devriye sınırları (başlangıç x'ine göre).
@export var patrol := Vector2(-160, 160)
@export var walk_speed := 42.0
@export var chase_speed := 80.0
## Görmeden bu kadar geçerse peşini bırakır.
@export var lose_time := 1.3
## Başlangıçta baktığı yön (1 sağ, -1 sol).
@export var yon := 1.0

## Gövdenin dünya boyu (piksel) ve fenerin ayaklara göre yeri (sağa bakarken).
const BOY := 62.0
const FENER := Vector2(25.0, -23.0)
const KARE_ADIM := 15.0   # yürüme karesinin değiştiği yol (px)

enum { YURU, DUR, FARK, TAKIP, BOYALI }
var _durum := YURU
var _st := 0.0
var _gorme := 0.0
var _home := Vector2.ZERO
var _ayak_y := 0.0
var _adim := 0.0
var _hiz := 0.0
var _pl: Creature
var _boya := Color.WHITE
var _benek: Array = []     # boyalıyken gövdedeki lekeler {p (birim), r}
var _vur_yon := 1.0
var _geri := 0.0           # vurulunca geri savrulma

func _ready() -> void:
	length = 230.0 if length == 320.0 else length
	spread_deg = 44.0 if spread_deg == 46.0 else spread_deg
	burn = 0.85
	super._ready()
	fixture = 2
	add_to_group("boya_hedef")
	if Engine.is_editor_hint():
		return
	_home = position
	_ayak_y = global_position.y
	_zemine_otur.call_deferred()

## Aşağıdaki zemini bulur: ayaklar zemine, fener FENER yüksekliğine.
func _zemine_otur() -> void:
	var uzay := get_world_2d().direct_space_state
	var q := PhysicsRayQueryParameters2D.create(global_position + Vector2(0, -20), global_position + Vector2(0, 600), 1 | 2)
	var h := uzay.intersect_ray(q)
	if h:
		_ayak_y = h["position"].y
	global_position.y = _ayak_y + FENER.y
	_home = position

func _ayak() -> Vector2:
	return Vector2(global_position.x - yon * FENER.x, _ayak_y)

func boya_acik() -> bool:
	return _durum != BOYALI
func boya_nokta() -> Vector2:
	return _ayak() + Vector2(0, -BOY * 0.55)
var boya_yaricap := 30.0
func boya_hiz() -> Vector2:
	return Vector2(_hiz * yon, 0)

func boya_vur(renk: Color, v: Vector2) -> void:
	if _durum == BOYALI:
		return
	_durum = BOYALI
	_st = 0.0
	_boya = renk
	_vur_yon = signf(v.x) if absf(v.x) > 0.01 else -yon
	_geri = 1.0
	melts = false
	set_power(false)
	remove_from_group("boya_hedef")
	for i in 9:
		_benek.append({"p": Vector2(randf_range(-0.35, 0.3), randf_range(-0.95, -0.25)), "r": randf_range(0.07, 0.15)})
	Ses.cal("catirti", global_position, -4.0, 0.15)

func _gorunur() -> bool:
	if _pl == null or not is_instance_valid(_pl):
		_pl = get_tree().get_first_node_in_group("player")
		if _pl == null:
			return false
	if _pl.finished or _pl.form != Creature.Form.SOLID or off or fan.size() < 3:
		return false
	return Geometry2D.is_point_in_polygon(_pl.global_position + Vector2(0, -26), fan)

## Önü duvar ya da uçurum mu?
func _onu_kapali() -> bool:
	var uzay := get_world_2d().direct_space_state
	var ayak := _ayak()
	var on := ayak + Vector2(yon * 26.0, 0)
	var q := PhysicsRayQueryParameters2D.create(ayak + Vector2(0, -20), on + Vector2(yon * 10.0, -20), 1 | 2)
	if uzay.intersect_ray(q):
		return true
	q = PhysicsRayQueryParameters2D.create(on + Vector2(0, -8), on + Vector2(0, 30), 1 | 2)
	return uzay.intersect_ray(q).is_empty()

func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		super._physics_process(delta)
		return
	_st += delta
	var gor := _gorunur()
	_hiz = 0.0
	var hedef_aci := 90.0 - yon * 58.0 + sin(_t * 3.0) * 3.0
	match _durum:
		YURU:
			_hiz = walk_speed
			var sinir_disi := (yon > 0.0 and position.x >= _home.x + patrol.y) or (yon < 0.0 and position.x <= _home.x + patrol.x)
			if sinir_disi or _onu_kapali():
				_durum = DUR
				_st = 0.0
				_hiz = 0.0
			if gor:
				_fark()
		DUR:
			# fenerini iki yana sallayıp döner
			hedef_aci = 90.0 - yon * (58.0 - 40.0 * sin(clampf(_st / 0.9, 0.0, 1.0) * PI))
			if _st > 0.9:
				_don()
				_durum = YURU
			if gor:
				_fark()
		FARK:
			# irkilir, feneri kaldırır: kaçma payı
			hedef_aci = 90.0 - yon * 75.0
			if _st > 0.45:
				_durum = TAKIP
				_st = 0.0
		TAKIP:
			if _pl and is_instance_valid(_pl):
				var d := _pl.global_position + Vector2(0, -24) - global_position
				if absf(d.x) > 14.0 and signf(d.x) != yon:
					_don()
				var ac := rad_to_deg(d.angle())
				# fener önündeki yarım daireden çıkamaz
				hedef_aci = clampf(ac, -20.0, 80.0) if yon > 0.0 else (clampf(ac if ac > 0.0 else ac + 360.0, 100.0, 200.0))
				if absf(d.x) > 70.0 and not _onu_kapali():
					_hiz = chase_speed
			_gorme = 0.0 if gor else _gorme + delta
			if _gorme > lose_time or (_pl and (_pl.finished or _pl.form != Creature.Form.SOLID)):
				_durum = DUR
				_st = 0.0
				Ses.cal("kayip", global_position, -6.0)
		BOYALI:
			_geri = move_toward(_geri, 0.0, delta * 2.5)
			position.x += _vur_yon * 70.0 * _geri * delta
			hedef_aci = 90.0
	position.x += yon * _hiz * delta
	_adim += _hiz * delta / KARE_ADIM
	direction_deg = rad_to_deg(lerp_angle(deg_to_rad(direction_deg), deg_to_rad(hedef_aci), 1.0 - exp(-6.0 * delta)))
	super._physics_process(delta)

func _fark() -> void:
	_durum = FARK
	_st = 0.0
	_gorme = 0.0
	Ses.cal("fark", global_position, -4.0)
	Pal.add_shake(1.5)

func _don() -> void:
	yon = -yon
	position.x += yon * FENER.x * 2.0   # fener gövdenin öbür yanına geçer, gövde yerinde kalır

func _process(delta: float) -> void:
	super._process(delta)
	if not Engine.is_editor_hint() and Rect2(global_position - Vector2(120, 120), Vector2(240, 240)).intersects(Pal.view_rect(self)):
		queue_redraw()

func _kare() -> String:
	if _durum == BOYALI:
		return "fenerv_%d" % (0 if _st < 0.18 else (1 if _st < 0.45 else 2))
	if _hiz > 0.0:
		return "fenerci_%d" % (int(_adim) % 4)
	return "fenerci_0"

func _draw() -> void:
	var ayak := to_local(_ayak())
	var tx0 := Pal.tex("kare/fenerci_0")
	var ad := _kare()
	var tx := Pal.tex("kare/" + ad)
	if tx and tx0:
		var sc := BOY / tx0.get_height()
		var sz := tx.get_size() * sc
		var bob := 0.0 if _durum == BOYALI else absf(sin(_adim * PI)) * -1.5
		draw_set_transform(ayak + Vector2(0, bob), 0.0, Vector2(yon, 1.0))
		# boyalıyken sheet'teki koyu lekeler boyanın rengini alır
		var mod := Color.WHITE.lerp(BoyaAtici.mat(_boya), 0.5) if _durum == BOYALI else Color.WHITE
		draw_texture_rect(tx, Rect2(-sz.x * 0.5, -sz.y, sz.x, sz.y), false, mod)
		draw_set_transform(Vector2.ZERO)
	else:
		# yedek çizim: solgun mum gövde, sırık, fener
		draw_set_transform(ayak, 0.0, Vector2(yon, 1.0))
		draw_colored_polygon(PackedVector2Array([Vector2(-14, 0), Vector2(-16, -30), Vector2(-8, -52), Vector2(8, -54), Vector2(14, -34), Vector2(12, 0)]), Pal.g(0.72))
		Ciz.daire(self, Vector2(4, -44), 2.0, Pal.g(0.02))
		draw_line(Vector2(6, -32), FENER + Vector2(0, -8), Pal.g(0.35), 2.0, true)
		draw_set_transform(Vector2.ZERO)
	# boya lekeleri gövdede
	if _durum == BOYALI:
		var u := clampf(_st / 0.12, 0.0, 1.0)
		for b in _benek:
			var p: Vector2 = ayak + Vector2(b["p"].x * BOY * yon, b["p"].y * BOY * (0.75 if _st > 0.45 else 1.0))
			Ciz.daire(self, p, b["r"] * BOY * u * 0.6, Color(BoyaAtici.mat(_boya, 0.7), 0.85))
		draw_set_transform(ayak, 0.0, Vector2(1.0, 0.25))
		Ciz.daire(self, Vector2.ZERO, BOY * 0.5 * u, Color(BoyaAtici.mat(_boya, 0.5), 0.3))
		draw_set_transform(Vector2.ZERO)
	elif lit():
		# fener camı: yanan çekirdek
		var gl := _flick * _hum
		Ciz.daire(self, Vector2.ZERO, 9.0, Pal.g(1.6 * gl, 0.25))
		Ciz.daire(self, Vector2.ZERO, 4.0, Pal.g(2.8 * gl))
	_draw_sonme()
