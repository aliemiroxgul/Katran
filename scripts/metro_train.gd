@tool
extends Node2D
class_name MetroTrain
## Arka duvardaki tünel oyuğu ve arada bir içinden hızla geçen boş metro treni. Çarpışma yok, eritmez.
## Geçerken pencere ışığı duvarı tarar, kamera hafifçe sarsılır, tavandan toz dökülür.
## Düğüm konumu: oyuğun sol alt köşesi (zemin hizası).
## Sanat (varsa): kare/metro_vagon (yan görünüş, tek vagon), doku/tunel (yatay döşenen oyuk duvarı).

@export var length := 1000.0:
	set(v):
		length = v
		queue_redraw()
@export var height := 130.0:
	set(v):
		height = v
		queue_redraw()
@export var interval_min := 11.0
@export var interval_max := 20.0
@export var first_after := 5.0
@export var speed := 1100.0
@export var cars := 4
@export var car_length := 300.0
## Sarsıntı (piksel) tren ekrandayken.
@export var shake := 2.2

var _t := 0.0
var _next := 0.0
var _x := -1.0e9          # trenin baş noktası (yerel), soldan sağa / sağdan sola
var _dir := 1.0
var _running := false
var _dust: Array[Dictionary] = []

func _ready() -> void:
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	_next = first_after

func _train_len() -> float:
	return cars * car_length + (cars - 1) * 14.0

func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_t += delta
	if not _running:
		_next -= delta
		if _next <= 0.0:
			_running = true
			_dir = 1.0 if randf() < 0.5 else -1.0
			_x = -260.0 if _dir > 0.0 else length + 260.0
	else:
		_x += _dir * speed * delta
		var tail := _x - _dir * _train_len()
		if (_dir > 0.0 and tail > length + 260.0) or (_dir < 0.0 and tail < -260.0):
			_running = false
			_next = randf_range(interval_min, interval_max)
		var view := Pal.view_rect(self)
		var r := Rect2(global_position + Vector2(0, -height), Vector2(length, height))
		if r.grow(200.0).intersects(view):
			Pal.add_shake(shake)
			if randf() < delta * 26.0:
				_dust.append({"p": Vector2(randf_range(0, length), -height - 4.0), "v": Vector2(randf_range(-6, 6), randf_range(10, 40)), "life": 1.0})
	for d in _dust:
		d["v"] = d["v"] + Vector2(0, 120.0) * delta
		d["p"] = d["p"] + d["v"] * delta
		d["life"] = d["life"] - delta * 0.9
	_dust = _dust.filter(func(d): return d["life"] > 0.0 and d["p"].y < 0.0)
	if Rect2(global_position + Vector2(-100, -height - 80), Vector2(length + 200, height + 80)).intersects(Pal.view_rect(self)):
		queue_redraw()

func _draw() -> void:
	var top := -height
	var r := Rect2(0, top, length, height)
	# oyuk: koyu tünel, içte kemerli kaburgalar, raylar
	var wall := Pal.tex("doku/tunel")
	if wall:
		draw_set_transform(Vector2(0, top), 0.0, Vector2(0.5, 0.5))
		draw_texture_rect(wall, Rect2(Vector2.ZERO, r.size / 0.5), true, Pal.g(0.45))
		draw_set_transform(Vector2.ZERO)
		draw_rect(r, Pal.g(0.0, 0.55))
	else:
		draw_rect(r, Pal.g(0.022))
		var x := 40.0
		while x < length:
			draw_rect(Rect2(x, top, 14, height), Pal.g(0.03))
			draw_line(Vector2(x + 2, top), Vector2(x + 2, 0), Pal.g(0.06), 1.0)
			x += 140.0
	# tren
	if _running:
		_draw_train(top)
	# raylar ve peron kenarı
	draw_line(Vector2(0, -10), Vector2(length, -10), Pal.g(0.16), 2.0)
	draw_line(Vector2(0, -4), Vector2(length, -4), Pal.g(0.1), 3.0)
	# lento: beton kiriş, perçin
	draw_rect(Rect2(-8, top - 14, length + 16, 16), Pal.g(0.1))
	draw_line(Vector2(-8, top + 2), Vector2(length + 8, top + 2), Pal.g(0.25), 1.5)
	var k := 10.0
	while k < length:
		draw_circle(Vector2(k, top - 6), 1.6, Pal.g(0.24), true, -1.0, true)
		k += 26.0
	# yan pervazlar
	draw_rect(Rect2(-10, top, 10, height), Pal.g(0.08))
	draw_rect(Rect2(length, top, 10, height), Pal.g(0.08))
	for d in _dust:
		draw_rect(Rect2(d["p"], Vector2(1.5, 1.5)), Pal.g(0.45, 0.6 * d["life"]))

func _draw_train(top: float) -> void:
	var tex := Pal.tex("kare/metro_vagon")
	var body_top := top + 16.0
	var body_h := height - 30.0
	var flick := 0.85 + 0.15 * sin(_t * 40.0) * sin(_t * 17.0)
	for i in cars:
		# baş noktadan geriye doğru vagonlar
		var front := _x - _dir * (i * (car_length + 14.0))
		var x0 := front - car_length if _dir > 0.0 else front
		if x0 > length + 20.0 or x0 + car_length < -20.0:
			continue
		var full := Rect2(x0, body_top, car_length, body_h)
		var cr := full.intersection(Rect2(0, body_top, length, body_h))
		if cr.size.x <= 0.0:
			continue
		if tex:
			# oyuk kenarında kırp: dokunun görünen kısmı
			var u0 := (cr.position.x - x0) / car_length
			var u1 := (cr.end.x - x0) / car_length
			var ts := tex.get_size()
			draw_texture_rect_region(tex, cr, Rect2(ts.x * u0, 0, ts.x * (u1 - u0), ts.y), Pal.g(0.9))
		else:
			draw_rect(cr, Pal.g(0.075))
			draw_line(Vector2(cr.position.x, body_top + 1), Vector2(cr.end.x, body_top + 1), Pal.g(0.32), 1.5)
			draw_line(Vector2(cr.position.x, body_top + 8), Vector2(cr.end.x, body_top + 8), Pal.g(0.2), 1.5)
			draw_line(Vector2(cr.position.x, body_top + body_h - 14), Vector2(cr.end.x, body_top + body_h - 14), Pal.g(0.14), 2.0)
		# pencereler: HDR ışık, glow ile parlar
		var wx := x0 + 22.0
		while wx < x0 + car_length - 40.0:
			var wr := Rect2(wx, body_top + 18.0, 34.0, body_h * 0.36).intersection(cr)
			if wr.size.x > 0.0:
				draw_rect(wr.grow(5.0).intersection(cr), Pal.g(0.9, 0.12 * flick))
				draw_rect(wr, Pal.g(0.95 * flick))
				draw_rect(wr.grow(-4.0), Pal.g(1.35 * flick))
				# pencere ışığının zemindeki izi
				draw_rect(Rect2(wr.position.x - 6.0, -9.0, wr.size.x + 12.0, 5.0), Pal.g(0.7, 0.1 * flick))
			wx += 52.0
	# baş lambası ve önündeki ışık
	var head := Vector2(_x, body_top + body_h * 0.62)
	if head.x > 0.0 and head.x < length:
		draw_circle(head, 4.0, Pal.g(2.2), true, -1.0, true)
		var reach := clampf((length - head.x) if _dir > 0.0 else head.x, 0.0, 220.0)
		if reach > 4.0:
			var k := reach / 220.0
			var cone := PackedVector2Array([head, head + Vector2(_dir * reach, -40.0 * k), head + Vector2(_dir * reach, 30.0 * k)])
			draw_colored_polygon(cone, Pal.g(0.8, 0.12))
