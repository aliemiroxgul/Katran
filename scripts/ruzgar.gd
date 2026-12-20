@tool
extends Node2D
class_name Ruzgar
## Çatılar arası rüzgâr koridoru: içindeki Katran'ı sürükler. Buhar (gaz) tam taşınır ve karşıya
## uçar; sıvı ve katı biraz itilir. Hızla akan çizgiler, savrulan kâğıtlar, kenarda bayrak.
## Düğüm konumu = alanın sol üst köşesi.

@export var size := Vector2(440, 640)
@export var kuvvet := Vector2(320, -30)
@export var ipucu := "RÜZGÂR · buhar olursan seni karşıya taşır"

var _t := 0.0
var _pl: Creature
var _ipucu_t := false
var _kagit: Array = []

func _ready() -> void:
	z_index = 6
	if not Engine.is_editor_hint():
		for i in 6:
			_kagit.append([Vector2(randf() * size.x, randf() * size.y), randf() * TAU, randf_range(0.6, 1.2)])

func _physics_process(delta: float) -> void:
	_t += delta
	if Engine.is_editor_hint():
		queue_redraw()
		return
	if _pl == null or not is_instance_valid(_pl):
		_pl = get_tree().get_first_node_in_group("player")
	var ani := 1.0 + 0.25 * sin(_t * 1.3) + 0.1 * sin(_t * 4.1)
	if _pl:
		var lp := to_local(_pl.global_position)
		if Rect2(Vector2(-60, -200), size + Vector2(120, 200)).has_point(lp):
			_pl.ruzgar = kuvvet * ani
		if not _ipucu_t and absf(lp.x) < 260.0 and lp.y > size.y - 200.0:
			_ipucu_t = true
			Oyun.ogret_uyar("ruzgar", ipucu, 3.2)
	for k in _kagit:
		k[0] += Vector2(kuvvet.x * ani * k[2], kuvvet.y + sin(_t * 3.0 + k[1]) * 60.0) * delta
		k[1] += delta * 7.0 * k[2]
		if k[0].x > size.x + 40.0:
			k[0] = Vector2(-40.0, randf() * size.y)
	if Rect2(global_position - Vector2(60, 0), size + Vector2(120, 0)).intersects(Pal.view_rect(self)):
		queue_redraw()

func _draw() -> void:
	var ani := 1.0 + 0.25 * sin(_t * 1.3)
	# akan rüzgâr çizgileri: uzun, ince, katmanlı
	for i in 22:
		var y := fmod(i * 97.0, size.y)
		var hiz := 380.0 + fmod(i * 53.0, 220.0)
		var x := fmod(_t * hiz * ani + i * 211.0, size.x + 300.0) - 150.0
		var l := 60.0 + fmod(i * 37.0, 90.0)
		var pts := PackedVector2Array()
		for k in 6:
			var u := float(k) / 5.0
			pts.append(Vector2(x + u * l, y + sin((x + u * l) * 0.02 + _t * 2.0) * 6.0))
		Ciz.egri(self, pts, Pal.g(0.85, 0.12 + 0.12 * (i % 3)), 1.2)
	# savrulan kâğıtlar
	for k in _kagit:
		var p: Vector2 = k[0]
		var a: float = k[1]
		var u := Vector2(cos(a), sin(a) * 0.4) * 6.0
		var v := Vector2(-sin(a) * 0.3, cos(a)) * 4.0
		draw_colored_polygon(PackedVector2Array([p - u - v, p + u - v, p + u + v, p - u + v]), Pal.g(0.7, 0.7))
	# solda direk ve dalgalanan bayrak (rüzgârın yönü ve gücü)
	var d := Vector2(-20, size.y - 4)
	draw_line(d, d + Vector2(0, -120), Pal.g(0.3), 2.0)
	var bay := PackedVector2Array()
	for k in 8:
		var u := float(k) / 7.0
		bay.append(d + Vector2(u * 44.0 * ani, -118.0 + sin(_t * 9.0 - u * 4.0) * 4.0 * u))
	for k in range(7, -1, -1):
		var u := float(k) / 7.0
		bay.append(d + Vector2(u * 44.0 * ani, -100.0 + sin(_t * 9.0 - u * 4.0 + 0.6) * 4.0 * u))
	draw_colored_polygon(bay, Pal.g(0.55))
