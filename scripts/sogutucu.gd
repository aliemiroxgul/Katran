@tool
extends Area2D
class_name Sogutucu
## Soğutucu: duvara asılı dondurucu ünite, altına soğuk sis üfler. Sisin içine giren her hâlde
## katılaşır ve bir süre sıcak odaya karşı serin kalır. Yalnız sıcak odalara konur.
## Konum = zemin; ünite yukseklik kadar yukarıda.

@export var yukseklik := 150.0:
	set(v):
		yukseklik = v
		_sync()
## Verdiği serinlik (sn): bu sürede sıcak oda katıyı eritemez.
@export var koruma := 4.0

var _col: CollisionShape2D
var _t := 0.0
var _icerde := false
var _puf := -10.0          # son katılaştırma anı (buz patlaması)
var _taneler := []         # düşen kar taneleri
static var _sis: Texture2D

const BUZ := Color(0.72, 0.9, 1.0)

func _ready() -> void:
	set_meta("ses_dongu", "buhar")
	collision_layer = 0
	collision_mask = 4
	z_index = -1
	_col = CollisionShape2D.new()
	_col.shape = RectangleShape2D.new()
	add_child(_col)
	_sync()
	for i in 18:
		_taneler.append(_yeni_tane(randf()))

func _sync() -> void:
	if _col:
		(_col.shape as RectangleShape2D).size = Vector2(64, yukseklik)
		_col.position = Vector2(0.0, -yukseklik * 0.5)
	queue_redraw()

func _yeni_tane(u := 0.0) -> Dictionary:
	return {"x": randf_range(-14, 14), "u": u, "h": randf_range(0.35, 0.6), "r": randf_range(0.8, 1.8), "f": randf() * TAU}

## Yukarıdan aşağı sönen soğuk sis (tek dörtgen).
static func _sis_doku() -> Texture2D:
	if _sis == null:
		var gr := Gradient.new()
		gr.offsets = PackedFloat32Array([0.0, 0.25, 1.0])
		gr.colors = PackedColorArray([Color(1, 1, 1, 0.9), Color(1, 1, 1, 0.5), Color(1, 1, 1, 0.08)])
		var t := GradientTexture2D.new()
		t.gradient = gr
		t.fill_from = Vector2(0, 0)
		t.fill_to = Vector2(0, 1)
		t.width = 4
		t.height = 64
		_sis = t
	return _sis

func _physics_process(delta: float) -> void:
	_t += delta
	for k in _taneler:
		k.u += delta * k.h
		if k.u >= 1.0:
			k.merge(_yeni_tane(), true)
	if Engine.is_editor_hint():
		queue_redraw()
		return
	var var_mi := false
	for b in get_overlapping_bodies():
		if b is Creature:
			var_mi = true
			var once: int = b.form
			var serin_once: float = b.serin
			if b.sogut(koruma) and (once != Creature.Form.SOLID or serin_once < koruma - 1.0 or not _icerde):
				_puf = _t
				Ses.cal("katilas", global_position)
	_icerde = var_mi
	if Rect2(global_position + Vector2(-90, -yukseklik - 70), Vector2(180, yukseklik + 90)).intersects(Pal.view_rect(self)):
		queue_redraw()

func _buz(a: float, k := 1.0) -> Color:
	return Color(BUZ.r * k, BUZ.g * k, BUZ.b * k, a)

func _draw() -> void:
	var h := yukseklik
	var nefes := 0.5 + 0.5 * sin(_t * 2.0)
	var pf := _t - _puf
	var patla := clampf(1.0 - pf / 0.6, 0.0, 1.0) if pf >= 0.0 else 0.0
	# sis sütunu: memeden yere genişleyen
	var sis := _sis_doku()
	var ust := -h + 4.0
	for k in 3:
		var w := 30.0 + k * 22.0 + 6.0 * sin(_t * 1.3 + k)
		draw_texture_rect(sis, Rect2(-w * 0.5, ust, w, h - 4.0), false, _buz((0.13 - k * 0.03) * (1.0 + 1.5 * patla), 1.1))
	# düşen kar taneleri
	for k in _taneler:
		var y: float = lerpf(ust, -2.0, k.u)
		var x: float = k.x * (1.0 + k.u * 1.4) + sin(_t * 2.0 + k.f) * 3.0
		var a: float = sin(k.u * PI) * 0.8
		Ciz.daire(self, Vector2(x, y), k.r, _buz(a, 1.4))
	# yerde kırağı: buzlu leke ve kristaller
	draw_rect(Rect2(-40, -2, 80, 2), _buz(0.7 + 0.2 * nefes, 1.3))
	var rng := RandomNumberGenerator.new()
	rng.seed = int(global_position.x * 7.0) if is_inside_tree() else 5
	for i in 9:
		var x := rng.randf_range(-36, 36)
		var bo := rng.randf_range(3, 9) * (1.0 - absf(x) / 46.0)
		var e := rng.randf_range(-0.5, 0.5)
		draw_line(Vector2(x, -1), Vector2(x + e * bo, -1 - bo), _buz(0.75, 1.3), 1.0)
		draw_line(Vector2(x, -1), Vector2(x + 2.0 + e * bo, -1 - bo * 0.5), _buz(0.5, 1.2), 1.0)
	# ünite gövdesi
	var g := Rect2(-30, -h - 46, 60, 46)
	draw_rect(g.grow(2), Pal.g(0.03))
	draw_rect(g, Pal.g(0.13))
	draw_rect(Rect2(g.position, Vector2(g.size.x, 6)), Pal.g(0.2))
	Ciz.cerceve(self, g, Pal.g(0.38), 1.2)
	# pervane ızgarası
	var pc := g.position + Vector2(22, 26)
	Ciz.daire(self, pc, 14.0, Pal.g(0.04))
	var don := _t * 9.0
	for k in 4:
		var a := don + k * TAU / 4.0
		draw_line(pc, pc + Vector2.from_angle(a) * 11.5, Pal.g(0.32), 3.0)
	Ciz.yay(self, pc, 14.0, 0.0, TAU, 24, Pal.g(0.42), 1.5)
	for k in 3:
		draw_line(pc + Vector2(-13, -6 + k * 6), pc + Vector2(13, -6 + k * 6), Pal.g(0.22, 0.7), 1.0)
	Ciz.daire(self, pc, 2.5, Pal.g(0.5))
	# gösterge: soğuk mavi ışık ve sıcaklık çubuğu
	var gl := g.position + Vector2(47, 12)
	Ciz.daire(self, gl, 7.0, _buz(0.18 + 0.1 * nefes + 0.4 * patla, 1.2))
	Ciz.daire(self, gl, 2.6, _buz(1.0, 1.6 + 0.8 * nefes + 2.0 * patla))
	draw_rect(Rect2(g.position + Vector2(44, 22), Vector2(6, 18)), Pal.g(0.05))
	draw_rect(Rect2(g.position + Vector2(45, 31), Vector2(4, 8)), _buz(0.9, 1.3))
	# kenarlarda kırağı benekleri
	var r2 := RandomNumberGenerator.new()
	r2.seed = 77
	for i in 14:
		var bp := Vector2(r2.randf_range(g.position.x, g.end.x), g.end.y - r2.randf_range(0, 5)) if i < 9 else Vector2(g.position.x + r2.randf_range(0, 4), r2.randf_range(g.position.y, g.end.y))
		Ciz.daire(self, bp, r2.randf_range(0.8, 1.8), _buz(0.7, 1.2))
	# meme
	draw_colored_polygon(PackedVector2Array([Vector2(-12, -h), Vector2(12, -h), Vector2(16, ust), Vector2(-16, ust)]), Pal.g(0.18))
	draw_line(Vector2(-16, ust), Vector2(16, ust), _buz(0.8, 1.2), 1.5)
	# taşıyıcı kollar
	draw_line(g.position + Vector2(6, 0), g.position + Vector2(6, -14), Pal.g(0.2), 2.0)
	draw_line(Vector2(g.end.x - 6, g.position.y), Vector2(g.end.x - 6, g.position.y - 14), Pal.g(0.2), 2.0)
	# katılaştırma anı: buz patlaması
	if patla > 0.0:
		var u := 1.0 - patla
		var e := 1.0 - pow(1.0 - u, 3.0)
		Ciz.yay(self, Vector2(0, -22), 10.0 + e * 46.0, 0.0, TAU, 32, _buz(0.7 * patla, 1.6), 2.0)
		for i in 10:
			var a := i * TAU / 10.0 + 0.3
			var p := Vector2(0, -22) + Vector2.from_angle(a) * (8.0 + e * 38.0)
			draw_line(p, p + Vector2.from_angle(a) * 5.0, _buz(patla, 1.8), 1.2)
