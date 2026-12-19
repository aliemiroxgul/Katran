@tool
extends Node2D
class_name Solvent
## Çözücü birikintisi: sızdıran varilin önündeki parlak, kaynayan sıvı.
## Katı beden içinde durursa ısınır ve kısa sürede erir (ışıksız erime, 1. bölüm).
## İçindeki sıvı bedenin sayacı dolu kalır. Düğümün konumu birikintinin sol ucu, zemin üstü.

@export var width := 90.0:
	set(v):
		width = v
		queue_redraw()
## Katı bedenin erimesi için birikintide geçmesi gereken süre (sn).
@export var dwell := 0.28
## Sol uca sızdıran varil çizilsin mi.
@export var drum := true

var _t := 0.0
var _bubbles: Array[Dictionary] = []
var _fumes: Array[Dictionary] = []
var _drops: Array[Dictionary] = []
var _player_in := false

const DRUM_H := 66.0

func _physics_process(delta: float) -> void:
	_t += delta
	_player_in = false
	if not Engine.is_editor_hint():
		for p in get_tree().get_nodes_in_group("player"):
			_affect(p, delta)
	_update_fx(delta)
	queue_redraw()

func _affect(p: Node, delta: float) -> void:
	var lp: Vector2 = to_local(p.global_position)
	if lp.x < 0.0 or lp.x > width or absf(lp.y) > 8.0 or not p.is_on_floor():
		return
	_player_in = true
	if p.form == Creature.Form.SOLID:
		# yaratık her karede kendini soğutur; eşiğe varınca eritmeyi doğrudan tetikle
		var h: float = p.heat + delta / dwell + delta / p.cool_time
		if h >= 1.0:
			p.melt_now()
		else:
			p.heat = h
	else:
		p.liquid_left = p.liquid_duration
	if randf() < 30.0 * delta:
		_bubbles.append({"x": lp.x + randf_range(-14, 14), "r": 0.0, "max": randf_range(1.5, 3.5), "life": 1.0})
	if randf() < 8.0 * delta:
		_fumes.append({"p": Vector2(lp.x + randf_range(-10, 10), -6), "v": Vector2(randf_range(-8, 8), randf_range(-40, -22)), "life": 1.0})

func _update_fx(delta: float) -> void:
	if randf() < 3.0 * delta:
		_bubbles.append({"x": randf_range(6, width - 6), "r": 0.0, "max": randf_range(1.0, 2.5), "life": 1.0})
	if randf() < 1.6 * delta:
		_fumes.append({"p": Vector2(randf_range(4, width - 4), -3), "v": Vector2(randf_range(-6, 6), randf_range(-26, -14)), "life": 1.0})
	if drum and randf() < 2.2 * delta:
		_drops.append({"p": _spout() + Vector2(2, 0), "v": Vector2(randf_range(14, 30), 0)})
	for b in _bubbles:
		b["r"] = minf(b["max"], b["r"] + delta * 6.0)
		b["life"] -= delta * 1.6
	_bubbles = _bubbles.filter(func(b): return b["life"] > 0.0)
	for f in _fumes:
		f["p"] = f["p"] + f["v"] * delta
		f["life"] -= delta * 0.55
	_fumes = _fumes.filter(func(f): return f["life"] > 0.0)
	for d in _drops:
		d["v"] = d["v"] + Vector2(0, 700.0 * delta)
		d["p"] = d["p"] + d["v"] * delta
	_drops = _drops.filter(func(d): return d["p"].y < 0.0)

func _spout() -> Vector2:
	if Pal.tex("kare/varil"):
		return Vector2(-3.0, -DRUM_H * 0.14)   # sprite'taki delik
	return Vector2(-6.0, -DRUM_H * 0.16)

func _edge(x: float) -> float:
	# birikintinin üst kenarı: ortası şişkin, kenarları incelir, hafif dalgalı
	var u := x / width
	var bulge := pow(sin(PI * clampf(u, 0.0, 1.0)), 0.6)
	return -(1.5 + 6.0 * bulge + sin(x * 0.21 + _t * 2.3) * 0.5 * bulge)

func _draw() -> void:
	# duman (arkada)
	for f in _fumes:
		draw_circle(f["p"], 3.0 + (1.0 - f["life"]) * 9.0, Pal.g(0.7, 0.06 * f["life"]), true, -1.0, true)

	if drum:
		var t := Pal.tex("kare/varil")
		if t:
			var s := DRUM_H / t.get_size().y
			var sz := t.get_size() * s
			draw_texture_rect(t, Rect2(-sz.x + 4.0, -sz.y, sz.x, sz.y), false, Pal.g(0.8))
		else:
			draw_rect(Rect2(-40, -DRUM_H, 40, DRUM_H), Pal.g(Pal.METAL))
			for k in 3:
				draw_line(Vector2(-40, -DRUM_H * (0.2 + k * 0.3)), Vector2(0, -DRUM_H * (0.2 + k * 0.3)), Pal.g(Pal.METAL_HI, 0.5), 2.0)
		# ince sızıntı akışı (sprite'ta zaten çizili değilse)
		var a := _spout()
		var pts := PackedVector2Array()
		for i in 9:
			var k := float(i) / 8.0
			pts.append(Vector2(a.x + 4.0 + k * 10.0 + sin(_t * 9.0 + k * 4.0) * 0.6, a.y + k * k * -a.y))
		draw_polyline(pts, Pal.g(0.1), 2.0, true)
		draw_polyline(pts, Pal.g(0.55, 0.35), 0.8, true)
	for d in _drops:
		draw_circle(d["p"], 1.4, Pal.g(0.08), true, -1.0, true)

	# birikinti gövdesi
	var poly := PackedVector2Array()
	var n := 28
	for i in n + 1:
		var x := width * float(i) / n
		poly.append(Vector2(x, _edge(x)))
	poly.append(Vector2(width, 1.0))
	poly.append(Vector2(0.0, 1.0))
	draw_colored_polygon(poly, Pal.g(0.07))
	# yağlı parlama çizgileri: soldan sağa kayan ince ışıklar
	for k in 3:
		var c := fmod(_t * (14.0 + k * 5.0) + k * width * 0.37, width + 40.0) - 20.0
		var x0 := clampf(c - 12.0, 2.0, width - 2.0)
		var x1 := clampf(c + 12.0, 2.0, width - 2.0)
		if x1 - x0 > 2.0:
			draw_line(Vector2(x0, _edge(x0) + 0.8), Vector2(x1, _edge(x1) + 0.8), Pal.g(0.9, 0.35 + 0.15 * k), 1.2, true)
	var top := PackedVector2Array()
	for i in n + 1:
		var x := width * float(i) / n
		top.append(Vector2(x, _edge(x)))
	draw_polyline(top, Pal.g(0.7, 0.7), 1.2, true)
	# kabarcıklar
	for b in _bubbles:
		var y := _edge(b["x"])
		draw_arc(Vector2(b["x"], y - b["r"] * 0.6), b["r"], PI, TAU, 10, Pal.g(0.8, 0.5 * b["life"]), 1.0, true)
	# yaratık içindeyse kenarda tıslayan parlak halka
	if _player_in:
		draw_line(Vector2(0, -1), Vector2(width, -1), Pal.g(1.1, 0.12 + 0.08 * sin(_t * 30.0)), 2.0)
