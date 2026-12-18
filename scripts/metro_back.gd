@tool
extends Node2D
class_name MetroBack
## 2. bölümün arka duvarı: terk edilmiş metro / trafo merkezi.
## Tuğla duvar, perçinli çelik kolonlar, kemerler, borular, kablo demetleri. Çarpışma yok.

@export var size := Vector2(3400, 1040):
	set(v):
		size = v
		queue_redraw()
## Kolonların x'leri (yerel).
@export var columns := PackedFloat32Array([0.0, 420.0, 840.0, 1260.0, 1680.0, 2100.0, 2520.0, 2940.0, 3360.0])
## Katların taban y'leri (yerel): her katta kemer ve boru sırası çizilir.
@export var floors := PackedFloat32Array([696.0, 1040.0])
@export var floor_height := 320.0
@export_range(0.0, 2.0) var shade := 1.0

func _ready() -> void:
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED

func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	var t := Pal.tex("doku/tugla")
	if t:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(0.5, 0.5))
		draw_texture_rect(t, Rect2(Vector2.ZERO, size / 0.5), true, Pal.g(0.95 * shade))
		draw_set_transform(Vector2.ZERO)
	else:
		draw_rect(r, Pal.g(0.05 * shade))
	# kat başına: kemerli nişler + boru hattı + üst kiriş
	for fy in floors:
		var top := fy - floor_height
		for i in columns.size() - 1:
			var x0 := columns[i] + 26.0
			var x1 := columns[i + 1]
			var w := x1 - x0
			var pts := PackedVector2Array()
			pts.append(Vector2(x0, fy))
			var arch_top := top + 40.0
			var rad := minf(w * 0.5, 120.0)
			for k in 17:
				var a := PI + PI * float(k) / 16.0
				pts.append(Vector2(x0 + w * 0.5 + cos(a) * w * 0.5, arch_top + rad + sin(a) * rad))
			pts.append(Vector2(x1, fy))
			draw_colored_polygon(pts, Pal.g(0.0, 0.35))
			draw_polyline(pts, Pal.g(0.13 * shade), 3.0, true)
		# borular
		for py in [top + 150.0, top + 166.0]:
			draw_rect(Rect2(0, py, size.x, 9), Pal.g(0.1 * shade))
			draw_line(Vector2(0, py + 2), Vector2(size.x, py + 2), Pal.g(0.24 * shade), 1.2)
		var x := 90.0
		while x < size.x:
			draw_rect(Rect2(x, top + 146.0, 8, 32), Pal.g(0.16 * shade))
			x += 210.0
		# sarkan kablo demetleri
		var rng := RandomNumberGenerator.new()
		rng.seed = int(fy)
		for i in int(size.x / 260.0):
			var a := Vector2(rng.randf_range(0, size.x), top + 30.0)
			var b := a + Vector2(rng.randf_range(120, 260), 0)
			var sag := rng.randf_range(30, 70)
			var line := PackedVector2Array()
			for k in 13:
				var u := float(k) / 12.0
				line.append(a.lerp(b, u) + Vector2(0, sin(PI * u) * sag))
			draw_polyline(line, Pal.g(0.03), 2.0, true)
		# üst kiriş
		draw_rect(Rect2(0, top, size.x, 26), Pal.g(0.085 * shade))
		draw_line(Vector2(0, top + 26), Vector2(size.x, top + 26), Pal.g(0.2 * shade), 1.5)
		x = 14.0
		while x < size.x:
			draw_circle(Vector2(x, top + 13), 1.8, Pal.g(0.22 * shade), true, -1.0, true)
			x += 28.0
	# perçinli çelik kolonlar (önde)
	for cx in columns:
		draw_rect(Rect2(cx, 0, 26, size.y), Pal.g(0.075 * shade))
		draw_line(Vector2(cx + 3, 0), Vector2(cx + 3, size.y), Pal.g(0.2 * shade), 1.5)
		draw_line(Vector2(cx + 25, 0), Vector2(cx + 25, size.y), Pal.g(0.03), 1.0)
		var y := 10.0
		while y < size.y:
			draw_circle(Vector2(cx + 8, y), 1.6, Pal.g(0.2 * shade), true, -1.0, true)
			draw_circle(Vector2(cx + 19, y), 1.6, Pal.g(0.2 * shade), true, -1.0, true)
			y += 34.0
	# nem izleri
	var rng2 := RandomNumberGenerator.new()
	rng2.seed = 5
	for i in int(size.x / 90.0):
		var sx := rng2.randf_range(0, size.x)
		var sy := rng2.randf_range(0, size.y * 0.8)
		draw_line(Vector2(sx, sy), Vector2(sx, sy + rng2.randf_range(30, 140)), Pal.g(0.0, 0.25), rng2.randf_range(2, 6))
