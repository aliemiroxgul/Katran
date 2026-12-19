extends Node2D
class_name Ucusan
## Fırtınada rüzgârın sürüklediği kâğıtlar ve yapraklar: takla atarak uçar, ani rüzgârda hızlanır,
## arada bir çatıya değip sürünür. Kamera görüş alanında yaşar (bölümün neresinde olursan ol).
## Düğüm dünya orijininde durmalı.

@export var count := 9
## Ortalama rüzgâr (px/sn, + sağa). Yağmurun eğimiyle aynı yön olsun.
@export var wind := 230.0
## Bu y'nin altına inmez (kabaca çatı hizası).
@export var floor_y := 0.0
@export var shade := 0.42

var _p: Array[Dictionary] = []
var _t := 0.0
var _gust := 0.0

func _ready() -> void:
	z_index = 5

func _yeni(vr: Rect2, bastan: bool) -> Dictionary:
	var x := randf_range(vr.position.x, vr.end.x) if bastan else vr.position.x - 30.0
	return {
		"p": Vector2(x, randf_range(vr.position.y + 40.0, minf(vr.end.y - 40.0, floor_y - 20.0))),
		"v": Vector2(wind * randf_range(0.6, 1.2), randf_range(-30, 30)),
		"a": randf() * TAU, "w": randf_range(3.0, 7.0) * (1.0 if randf() < 0.5 else -1.0),
		"s": randf_range(0.7, 1.3), "k": randi() % 3, "f": randf() * TAU,
	}

func _process(delta: float) -> void:
	_t += delta
	var vr := Pal.view_rect(self)
	if _p.is_empty():
		for i in count:
			_p.append(_yeni(vr, true))
	# ani rüzgâr: arada bir birkaç saniye güçlenir
	_gust = 0.5 + 0.5 * sin(_t * 0.37) * sin(_t * 0.91 + 1.3)
	var ruz := wind * (0.6 + 1.1 * _gust)
	for i in _p.size():
		var q: Dictionary = _p[i]
		var v: Vector2 = q["v"]
		v.x = lerpf(v.x, ruz * q["s"], 1.0 - exp(-1.2 * delta))
		# kâğıt düşerken süzülür, takla atarken kalkar
		v.y += (60.0 - sin(q["a"] * 2.0) * 140.0 * _gust) * delta
		v.y = clampf(v.y, -160.0, 120.0)
		var p: Vector2 = q["p"] + v * delta
		if p.y > floor_y - 4.0:
			p.y = floor_y - 4.0
			v.y = -absf(v.y) * 0.3 - 20.0 * _gust
		q["a"] = q["a"] + q["w"] * delta * (0.5 + _gust)
		q["f"] = q["f"] + delta * 9.0 * q["s"]
		q["v"] = v
		q["p"] = p
		if p.x > vr.end.x + 40.0 or p.x < vr.position.x - 80.0 or p.y < vr.position.y - 80.0:
			_p[i] = _yeni(vr, false)
	queue_redraw()

func _draw() -> void:
	for q in _p:
		var p: Vector2 = q["p"]
		var sc: float = q["s"]
		# takla: genişlik kosinüsle daralıp genişler (kâğıt dönüyor gibi), arka yüz daha koyu
		var flip := cos(q["f"])
		var renk := Pal.g(shade * (1.0 if flip > 0.0 else 0.6), 0.85)
		draw_set_transform(p, q["a"], Vector2(maxf(absf(flip), 0.08), 1.0) * sc)
		match int(q["k"]):
			0:   # gazete sayfası
				draw_rect(Rect2(-9, -6, 18, 12), renk)
				for y in [-3.0, 0.0, 3.0]:
					draw_line(Vector2(-7, y), Vector2(6, y), Pal.g(shade * 0.5, 0.7), 0.8)
			1:   # buruşuk kâğıt
				draw_colored_polygon(PackedVector2Array([Vector2(-6, -4), Vector2(2, -6), Vector2(7, -1), Vector2(4, 5), Vector2(-5, 4)]), renk)
			_:   # yaprak
				draw_colored_polygon(PackedVector2Array([Vector2(-7, 0), Vector2(-2, -3), Vector2(6, 0), Vector2(-2, 3)]), Pal.g(shade * 0.7, 0.9))
				draw_line(Vector2(-7, 0), Vector2(6, 0), Pal.g(shade * 0.3), 0.8)
		draw_set_transform(Vector2.ZERO)
