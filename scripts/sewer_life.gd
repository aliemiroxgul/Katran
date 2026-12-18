extends Node2D
class_name SewerLife
## Kanalizasyonun canlı katmanı: tavanda biriken, düşüp halka yapan su damlaları ve
## zeminde yavaşça akan ince su tabakası. Damla tavanı/zemini ışın izlemeyle bulur.
## Düğüm dünya orijininde durmalı.

@export var x_from := 200.0
@export var x_to := 2880.0
@export var ceiling_y := 40.0
@export var floor_y := 480.0
@export var drip_count := 16
@export var seed_value := 5
## Damla düşmeyecek x aralıkları (duvar, kapı...).
@export var avoid := PackedVector2Array([Vector2(1585, 1730), Vector2(2290, 2370)])
## Zemindeki su tabakasının aktığı aralıklar.
@export var water := PackedVector2Array([Vector2(200, 990), Vector2(1060, 1590), Vector2(1730, 2290), Vector2(2370, 2475)])
@export var flow := 22.0

var _drops: Array[Dictionary] = []
var _rings: Array[Dictionary] = []
var _bits: Array[Dictionary] = []
var _ready_done := false
var _t := 0.0
var _view := Rect2()
var _lamps: Array = []

func _physics_process(_delta: float) -> void:
	if _ready_done:
		return
	_ready_done = true
	var space := get_world_2d().direct_space_state
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var tries := 0
	while _drops.size() < drip_count and tries < 200:
		tries += 1
		var x := rng.randf_range(x_from, x_to)
		var bad := false
		for a in avoid:
			if x > a.x and x < a.y:
				bad = true
		if bad:
			continue
		var q := PhysicsRayQueryParameters2D.create(Vector2(x, ceiling_y + 2.0), Vector2(x, floor_y + 20.0), 1)
		var hit := space.intersect_ray(q)
		var fy := floor_y
		if not hit.is_empty():
			fy = hit.position.y
		if fy - ceiling_y < 40.0:
			continue
		_drops.append({"x": x, "floor": fy, "state": 0, "r": 0.0, "grow": rng.randf_range(1.2, 4.5),
			"y": ceiling_y, "v": 0.0, "t": rng.randf_range(0.0, 3.0)})

func _process(delta: float) -> void:
	_t += delta
	_view = Pal.view_rect(self).grow(60.0)
	if _view.end.y < ceiling_y:
		return   # kamera sokakta: çizme
	_lamps = Rain.lamp_data(get_tree(), _view)
	for d in _drops:
		if d["state"] == 0:
			d["t"] = d["t"] + delta
			d["r"] = clampf(d["t"] / d["grow"], 0.0, 1.0) * 2.4
			if d["t"] >= d["grow"]:
				d["state"] = 1
				d["y"] = ceiling_y + 2.0
				d["v"] = 40.0
		else:
			d["v"] = d["v"] + 980.0 * delta
			d["y"] = d["y"] + d["v"] * delta
			if d["y"] >= d["floor"]:
				var p := Vector2(d["x"], d["floor"])
				_rings.append({"p": p, "t": 0.0})
				for i in 3:
					_bits.append({"p": p + Vector2(0, -1), "v": Vector2(randf_range(-50, 50), randf_range(-110, -50)), "t": 0.0, "fy": d["floor"]})
				d["state"] = 0
				d["t"] = 0.0
				d["r"] = 0.0
				d["grow"] = randf_range(1.5, 5.0)
	for r in _rings:
		r["t"] = r["t"] + delta
	_rings = _rings.filter(func(r): return r["t"] < 0.9)
	for b in _bits:
		b["t"] = b["t"] + delta
		b["v"] = b["v"] + Vector2(0, 900.0 * delta)
		b["p"] = b["p"] + b["v"] * delta
	_bits = _bits.filter(func(b): return b["t"] < 0.5 and b["p"].y <= b["fy"])
	queue_redraw()

func _draw() -> void:
	if _view.end.y < ceiling_y:
		return
	# akan su tabakası: zeminde ince parlak çizgi ve akışla kayan pırıltılar
	var pts := PackedVector2Array()
	var cols := PackedColorArray()
	for wr in water:
		var a := maxf(wr.x, _view.position.x)
		var b := minf(wr.y, _view.end.x)
		if b <= a:
			continue
		draw_line(Vector2(a, floor_y - 0.5), Vector2(b, floor_y - 0.5), Pal.g(0.22, 0.45), 1.0, true)
		var x := floorf(a / 37.0) * 37.0
		while x < b:
			var off := fposmod(x * 0.618 + _t * flow, 37.0)
			var sx := x + off
			var dl := 6.0 + 8.0 * fposmod(x * 0.37, 1.0)
			if sx > a and sx + dl < b:
				var lit := Rain.light_at(Vector2(sx, floor_y - 6.0), _lamps)
				var tw := 0.5 + 0.5 * sin(_t * 3.0 + x)
				pts.append(Vector2(sx, floor_y - 1.0))
				pts.append(Vector2(sx + dl, floor_y - 1.0))
				cols.append(Pal.g(0.35 + lit * 1.4, (0.15 + lit * 0.5) * tw))
			x += 37.0
	if pts.size() > 0:
		draw_multiline_colors(pts, cols, 1.0, true)
	for d in _drops:
		var x: float = d["x"]
		if x < _view.position.x or x > _view.end.x:
			continue
		if d["state"] == 0:
			var r: float = d["r"]
			if r > 0.3:
				var c := Vector2(x, ceiling_y + r * 1.2)
				draw_set_transform(c, 0.0, Vector2(1.0, 1.25))
				draw_circle(Vector2.ZERO, r, Pal.g(0.06), true, -1.0, true)
				draw_set_transform(Vector2.ZERO)
				draw_circle(c + Vector2(-r * 0.3, -r * 0.2), maxf(r * 0.35, 0.6), Pal.g(0.7, 0.8), true, -1.0, true)
		else:
			var p := Vector2(x, d["y"])
			var lit := Rain.light_at(p, _lamps)
			var ln := clampf(d["v"] * 0.018, 2.0, 9.0)
			draw_line(p - Vector2(0, ln), p, Pal.g(0.45 + lit * 1.5, 0.55 + lit * 0.4), 1.4, true)
	for r in _rings:
		var k: float = r["t"] / 0.9
		var p: Vector2 = r["p"]
		var lit := Rain.light_at(p + Vector2(0, -6), _lamps)
		draw_set_transform(p, 0.0, Vector2(1.0, 0.2))
		draw_arc(Vector2.ZERO, 2.0 + k * 18.0, 0.0, TAU, 20, Pal.g(0.4 + lit * 1.2, (1.0 - k) * 0.55), 4.0, true)
		if k > 0.25:
			var k2 := (k - 0.25) / 0.75
			draw_arc(Vector2.ZERO, 1.0 + k2 * 10.0, 0.0, TAU, 16, Pal.g(0.4 + lit, (1.0 - k2) * 0.35), 4.0, true)
		draw_set_transform(Vector2.ZERO)
	for b in _bits:
		draw_circle(b["p"], 1.0, Pal.g(0.55, 1.0 - b["t"] / 0.5), true, -1.0, true)
