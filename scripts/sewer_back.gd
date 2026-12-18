@tool
extends Node2D
class_name SewerBack
## Kanalizasyonun arka duvarı: tuğla, kemerler, borular, nem izleri. Çarpışma yok.

@export var size := Vector2(2700, 440):
	set(v):
		size = v
		queue_redraw()
@export var arches := PackedFloat32Array([180.0, 900.0, 2100.0])
@export var pipes := PackedFloat32Array([70.0, 128.0])

func _ready() -> void:
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED

func _draw() -> void:
	var t := Pal.tex("doku/kanal_duvar")
	if t:
		var sc := size.y / t.get_height()
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(sc, sc))
		draw_texture_rect(t, Rect2(Vector2.ZERO, size / sc), true, Pal.g(1.7))
		draw_set_transform(Vector2.ZERO)
		return
	draw_rect(Rect2(Vector2.ZERO, size), Pal.g(0.05))
	var row := 0
	var y := 0.0
	while y < size.y:
		draw_line(Vector2(0, y), Vector2(size.x, y), Pal.g(0.068), 1.0)
		var x := 0.0 if row % 2 == 0 else 24.0
		while x < size.x:
			draw_line(Vector2(x, y), Vector2(x, y + 20.0), Pal.g(0.068), 1.0)
			x += 48.0
		y += 20.0
		row += 1
	# kemerli karanlık tüneller
	for ax in arches:
		var w := 150.0
		var top := size.y - 230.0
		var pts := PackedVector2Array()
		pts.append(Vector2(ax, size.y))
		for i in 17:
			var a := PI + PI * float(i) / 16.0
			pts.append(Vector2(ax + w * 0.5 + cos(a) * w * 0.5, top + 75.0 + sin(a) * 75.0))
		pts.append(Vector2(ax + w, size.y))
		draw_colored_polygon(pts, Pal.g(0.012))
		draw_polyline(pts, Pal.g(0.14), 2.0, true)
	# borular
	for py in pipes:
		draw_rect(Rect2(0, py, size.x, 14), Pal.g(0.1))
		draw_line(Vector2(0, py + 3), Vector2(size.x, py + 3), Pal.g(0.24), 1.5)
		draw_line(Vector2(0, py + 14), Vector2(size.x, py + 14), Pal.g(0.03), 1.0)
		var x := 60.0
		while x < size.x:
			draw_rect(Rect2(x, py - 3, 10, 20), Pal.g(0.15))
			x += 260.0
	# nem / sızıntı izleri
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for i in int(size.x / 70.0):
		var sx := rng.randf_range(0, size.x)
		var l := rng.randf_range(30, 160)
		draw_line(Vector2(sx, 0), Vector2(sx, l), Pal.g(0.035), rng.randf_range(2, 6))
