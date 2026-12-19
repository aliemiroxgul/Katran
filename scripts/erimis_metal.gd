@tool
extends Node2D
class_name ErimisMetal
## Erimiş metal kanalı: akkor yüzey, kabarcıklar, sıçrayan kıvılcımlar, üstünde ısı dalgası.
## Düşen her hâl yanar ve son kontrol noktasına döner. Düğüm konumu = yüzeyin sol ucu.

@export var size := Vector2(800, 200)
@export var akis := 40.0

var _t := 0.0
var _pl: Creature
var _kiv: Array = []
var _kab: Array = []
var _yanma := -10.0
var _yanma_p := Vector2.ZERO

func _ready() -> void:
	z_index = 5
	set_meta("ses_dongu", "ocak")

func glow_level() -> float:
	return 0.8

func lit() -> bool:
	return true

func _yuzey(x: float) -> float:
	return sin(x * 0.03 + _t * 1.8) * 3.0 + sin(x * 0.011 - _t * 1.1) * 4.0

func _physics_process(delta: float) -> void:
	_t += delta
	if Engine.is_editor_hint():
		queue_redraw()
		return
	if _pl == null or not is_instance_valid(_pl):
		_pl = get_tree().get_first_node_in_group("player")
	if _pl and not _pl.finished and not _pl.kilitli:
		var lp := to_local(_pl.global_position)
		if lp.x > 0.0 and lp.x < size.x and lp.y > _yuzey(lp.x) + 4.0:
			_yanma = _t
			_yanma_p = Vector2(lp.x, 0)
			Ses.cal("eri", _pl.global_position, 3.0)
			Ses.cal("inis_sivi", _pl.global_position, 0.0)
			Pal.add_shake(3.0)
			for i in 18:
				_kiv.append([Vector2(lp.x, 0), Vector2(randf_range(-160, 160), randf_range(-420, -160)), 0.0, randf_range(0.5, 1.0)])
			_pl.respawn()
	if randf() < 6.0 * delta:
		_kab.append([randf_range(10, size.x - 10), 0.0, randf_range(0.5, 1.1), randf_range(3, 8)])
	if randf() < 4.0 * delta:
		var x := randf_range(0, size.x)
		for i in 3:
			_kiv.append([Vector2(x, 0), Vector2(randf_range(-60, 60), randf_range(-260, -120)), 0.0, randf_range(0.4, 0.8)])
	for k in _kiv:
		k[2] += delta
		k[1].y += 700.0 * delta
		k[0] += k[1] * delta
	_kiv = _kiv.filter(func(k): return k[2] < k[3])
	for b in _kab:
		b[1] += delta
	_kab = _kab.filter(func(b): return b[1] < b[2])
	if Rect2(global_position + Vector2(0, -300), size + Vector2(0, 300)).intersects(Pal.view_rect(self)):
		queue_redraw()

func _draw() -> void:
	var pd := Kalip._puf_doku()
	# yukarı vuran akkor parıltı ve ısı dalgası
	for i in int(size.x / 120.0) + 1:
		var x := i * 120.0 + 60.0
		var r := 150.0 + 20.0 * sin(_t * 2.0 + i)
		draw_texture_rect(pd, Rect2(Vector2(x, -10) - Vector2(r, r * 0.6), Vector2(r, r * 0.6) * 2.0), false, Pal.g(1.0, 0.09))
	for i in 7:
		var x := fmod(i * 131.0 + _t * 12.0, size.x)
		var pts := PackedVector2Array()
		for k in 8:
			var y := -20.0 - k * 22.0
			pts.append(Vector2(x + sin(_t * 3.0 + k * 0.9 + i) * 6.0, y))
		Ciz.egri(self, pts, Pal.g(1.0, 0.07), 6.0)
	# metal gövde: yüzeyde akkor, derine doğru koyulaşan kabuk
	var n := int(size.x / 16.0)
	var ust := PackedVector2Array()
	for i in n + 1:
		var x := size.x * i / n
		ust.append(Vector2(x, _yuzey(x)))
	var poly := ust.duplicate()
	poly.append(Vector2(size.x, size.y))
	poly.append(Vector2(0, size.y))
	var cols := PackedColorArray()
	for q in poly:
		cols.append(Pal.g(lerpf(0.95, 0.12, clampf(q.y / 90.0, 0.0, 1.0))))
	draw_polygon(poly, cols)
	# akan kabuk lekeleri (soğumuş cüruf)
	for i in int(size.x / 70.0):
		var x := fmod(i * 70.0 + _t * akis, size.x + 60.0) - 30.0
		var y := 10.0 + fmod(i * 37.0, 30.0)
		draw_rect(Rect2(x, y, 26.0 + fmod(i * 13.0, 20.0), 3.0), Pal.g(0.2, 0.6))
	Ciz.egri(self, ust, Pal.g(1.5), 2.0)
	# kabarcıklar
	for b in _kab:
		var k: float = b[1] / b[2]
		var p := Vector2(b[0], _yuzey(b[0]) - 1.0)
		if k < 0.85:
			Ciz.yay(self, p, b[3] * (0.4 + k), PI, TAU, 8, Pal.g(1.4, 0.9), 1.5)
		else:
			Ciz.daire(self, p + Vector2(0, -6), 2.0, Pal.g(2.5, 1.0 - k))
	for k in _kiv:
		var a: float = 1.0 - k[2] / k[3]
		draw_line(k[0], k[0] - k[1] * 0.025, Pal.g(2.6, a), 1.6)
	var dy := _t - _yanma
	if dy < 0.6:
		var r := 20.0 + dy * 160.0
		Ciz.yay(self, _yanma_p, r, PI, TAU, 18, Pal.g(2.5, 1.0 - dy / 0.6), 3.0)
