extends Node2D
class_name Sea
## Gece denizi: dalgalı yüzey, köpük, iskele kazıkları ve fener ışığının su üstündeki yansıması.
## Suya düşen yaratık sıçratır ve son kontrol noktasına döner. Düğüm dünya orijininde durmalı.

@export var surface_y := 120.0
@export var x_from := -600.0
@export var x_to := 3200.0
## İskele kazıklarının x'leri (iskelenin altından suya iner).
@export var pylons := PackedFloat32Array()
@export var pier_y := 24.0
## Yansıması çizilecek lamba (deniz feneri).
@export var beam_path: NodePath

var _t := 0.0
var _beam: Lamp
var _splash: Array[Dictionary] = []
var _player: Creature

func _ready() -> void:
	z_index = 4
	_beam = get_node_or_null(beam_path) as Lamp

func _physics_process(_delta: float) -> void:
	if _player == null:
		_player = get_tree().get_first_node_in_group("player") as Creature
	if _player and not _player.ascending and _player.global_position.y > surface_y + 26.0:
		var p := _player.global_position
		for i in 18:
			_splash.append({"p": Vector2(p.x + randf_range(-16, 16), surface_y), "v": Vector2(randf_range(-90, 90), randf_range(-260, -80)), "life": 1.0})
		_player.respawn()

func _process(delta: float) -> void:
	_t += delta
	for d in _splash:
		d["v"] = d["v"] + Vector2(0, 700.0) * delta
		d["p"] = d["p"] + d["v"] * delta
		d["life"] = d["life"] - delta * 1.3
	_splash = _splash.filter(func(d): return d["life"] > 0.0)
	if Rect2(x_from, surface_y - 80.0, x_to - x_from, 400.0).intersects(Pal.view_rect(self)):
		queue_redraw()

func _wave(x: float) -> float:
	return sin(x * 0.012 + _t * 1.3) * 4.0 + sin(x * 0.031 - _t * 2.1) * 2.0

func _draw() -> void:
	var view := Pal.view_rect(self).grow(40.0)
	var x0 := maxf(x_from, view.position.x)
	var x1 := minf(x_to, view.end.x)
	if x1 <= x0:
		return
	# kazıklar (suyun içinde kaybolur)
	for px in pylons:
		if px < x0 - 20.0 or px > x1 + 20.0:
			continue
		draw_rect(Rect2(px - 6, pier_y, 12, surface_y - pier_y + 60.0), Pal.g(0.07))
		draw_line(Vector2(px - 4, pier_y), Vector2(px - 4, surface_y + 40.0), Pal.g(0.16), 1.5)
		draw_line(Vector2(px - 6, pier_y + 30), Vector2(px + 40, pier_y + 4), Pal.g(0.06), 3.0)
	# su gövdesi
	var pts := PackedVector2Array()
	var x := x0
	while x <= x1 + 16.0:
		pts.append(Vector2(x, surface_y + _wave(x)))
		x += 16.0
	# kamera yukarıdayken alt kenar yüzeyin üstünde kalıyordu: çokgen ters dönüp çizilemiyordu
	var alt := maxf(view.end.y + 40.0, surface_y + 60.0)
	var body := pts.duplicate()
	body.append(Vector2(x1 + 16.0, alt))
	body.append(Vector2(x0, alt))
	draw_colored_polygon(body, Pal.g(0.018))
	# derinlikle koyulaşan şeritler
	for k in 5:
		var y := surface_y + 18.0 + k * 22.0
		draw_rect(Rect2(x0, y, x1 - x0, 22.0), Pal.g(0.0, 0.12 * k))
	# yüzey çizgisi ve köpük
	draw_polyline(pts, Pal.g(0.3), 1.6, true)
	for i in int((x1 - x0) / 60.0):
		var fx := x0 + fmod(i * 61.7 + _t * 14.0, x1 - x0)
		var fy := surface_y + _wave(fx) + 6.0 + fmod(i * 13.3, 18.0)
		draw_line(Vector2(fx, fy), Vector2(fx + 10.0 + fmod(i * 7.1, 14.0), fy), Pal.g(0.2, 0.5), 1.0)
	# fener ışığının yansıması: ışın aşağı baktığında suya vurduğu yerde parlak, titrek sütun
	if _beam and _beam.lit():
		var a := _beam.current_angle()
		var d := Vector2.from_angle(a)
		if d.y > 0.05:
			var o := _beam.global_position
			var k := (surface_y - o.y) / d.y
			if k > 0.0 and k < _beam.length:
				var hx := o.x + d.x * k
				var w := 18.0 + k * tan(deg_to_rad(_beam.spread_deg) * 0.5) * 0.6
				for j in 9:
					var yy := surface_y + 4.0 + j * 9.0
					var ww := w * (1.0 - j * 0.08) * (0.7 + 0.3 * sin(_t * 9.0 + j))
					draw_line(Vector2(hx - ww, yy), Vector2(hx + ww, yy), Pal.g(1.4, 0.35 - j * 0.035), 2.0)
	for s in _splash:
		draw_circle(s["p"], 2.0, Pal.g(0.8, s["life"]), true, -1.0, true)
