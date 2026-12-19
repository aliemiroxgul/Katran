extends Lamp
class_name AmpulGuve
## Ampul güvesi: karnı eski bir ampul olan solgun güve. Yuvasının çevresinde süzülür, ampulü aşağıya
## titrek bir ışık döker; ışık Katran'ı eritir. Katı Katran yaklaşınca üstüne doğru süzülür ve tepesinde
## dolanır; Katran eriyip sızarsa ya da uzaklaşırsa yuvasına döner.
## Bir damla boya (F) ampulü boyar: ışık söner, güve yere düşer ve damlayı geri bırakır.
## Düğümün konumu ampuldür (ışığın kaynağı).

## Yuvanın çevresinde süzülme genişliği (yatay, piksel).
@export var gezinti := 120.0
## Katran bu kadar yakına gelirse peşine düşer (yatay).
@export var fark_mesafe := 360.0
@export var hiz := 85.0
## Yuvasından en çok bu kadar uzaklaşır.
@export var tasma := 420.0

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
	add_to_group("boya_hedef")
	_home = position
	_dongu = randf() * TAU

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
	remove_from_group("boya_hedef")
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
	var hedef := _home + Vector2(sin(_t * 0.6 + _dongu) * gezinti, sin(_t * 1.3 + _dongu) * 14.0)
	var takip := false
	if _pl and not _pl.finished and _pl.form == Creature.Form.SOLID:
		var dx := _pl.global_position.x - global_position.x
		if absf(dx) < fark_mesafe and absf(_pl.global_position.x - _home.x) < tasma and absf(_pl.global_position.y - _home.y) < 520.0:
			takip = true
			# oyuncunun tepesinde, yuva yüksekliğinde dolanır
			hedef = Vector2(_pl.global_position.x + sin(_t * 1.7) * 40.0, _home.y + sin(_t * 2.3) * 10.0)
	if takip and not _takip:
		Ses.cal("fark", global_position, -8.0, 0.2)
	_takip = takip
	var istek := (hedef - global_position)
	var hz := hiz * (1.0 if takip else 0.6)
	var hedef_v := istek.limit_length(hz) if istek.length() > 4.0 else Vector2.ZERO
	_v = _v.lerp(hedef_v, 1.0 - exp(-2.5 * delta))
	position += _v * delta
	if absf(_v.x) > 8.0:
		_yon = signf(_v.x)
	direction_deg = 90.0 + clampf(-_v.x * 0.12, -18.0, 18.0)
	super._physics_process(delta)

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
	var ad := "ampul_%d" % (int(_t * CIRPMA_FPS) % 4)
	var aci := 0.0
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
		Ciz.daire(self, Vector2.ZERO, 12.0, Pal.g(1.5 * gl, 0.22))
		Ciz.daire(self, Vector2.ZERO, 5.0, Pal.g(2.6 * gl, 0.9))
	_draw_sonme()
