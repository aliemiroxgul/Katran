@tool
extends Node2D
class_name FactoryBack
## 3. bölümün arka duvarı: döküm fabrikası. Yüksek kemerli çelik çerçeveli pencereler (dışarıda gece),
## makas kirişler, vinç rayı, sarkan zincirler, isli duvar. Çarpışma yok.
## Doku (varsa): doku/fabrika_duvar (yatay dikişsiz), kare/fabrika_pencere (tek pencere).

@export var size := Vector2(3800, 1100):
	set(v):
		size = v
		queue_redraw()
## Pencerelerin x'leri (yerel, sol kenar).
@export var windows := PackedFloat32Array([120.0, 760.0, 1400.0, 2040.0, 2680.0, 3320.0])
@export var window_size := Vector2(240, 420)
## Pencerelerin üst kenarı (yerel y).
@export var window_top := 120.0
## Makas kirişlerin taban y'si (yerel).
@export var truss_y := 70.0
@export_range(0.0, 2.0) var shade := 1.0

var _t := 0.0
var _glow: Node2D

func _ready() -> void:
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	if not Engine.is_editor_hint():
		# pencere arkasındaki şimşek / uzak ocak parıltısı ayrı küçük katmanda
		_glow = Node2D.new()
		_glow.z_index = 1
		add_child(_glow)
		_glow.draw.connect(_draw_glow)

func _process(delta: float) -> void:
	_t += delta
	if _glow and Rect2(global_position, size).intersects(Pal.view_rect(self)):
		_glow.queue_redraw()

func _draw() -> void:
	var t := Pal.tex("doku/fabrika_duvar")
	if t:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(0.5, 0.5))
		draw_texture_rect(t, Rect2(Vector2.ZERO, size / 0.5), true, Pal.g(0.9 * shade))
		draw_set_transform(Vector2.ZERO)
	else:
		var tb := Pal.tex("doku/tugla")
		if tb:
			draw_set_transform(Vector2.ZERO, 0.0, Vector2(0.5, 0.5))
			draw_texture_rect(tb, Rect2(Vector2.ZERO, size / 0.5), true, Pal.g(0.62 * shade))
			draw_set_transform(Vector2.ZERO)
		else:
			draw_rect(Rect2(Vector2.ZERO, size), Pal.g(0.04 * shade))
	# is lekeleri: yukarı doğru koyulaşan duvar
	for i in 8:
		var y := size.y * i / 8.0
		draw_rect(Rect2(0, y, size.x, size.y / 8.0), Pal.g(0.0, 0.32 * (1.0 - float(i) / 8.0)))
	# pencereler
	var wt := Pal.tex("kare/fabrika_pencere")
	for wx in windows:
		var r := Rect2(wx, window_top, window_size.x, window_size.y)
		if wt:
			draw_texture_rect(wt, r, false, Pal.g(shade))
			continue
		draw_rect(r.grow(10), Pal.g(0.07 * shade))
		draw_rect(r, Pal.g(0.06))
		# dışarısı: soluk gece gökyüzü, alt kısımda uzak bacalar
		for k in 6:
			draw_rect(Rect2(r.position.x, r.position.y + r.size.y * k / 6.0, r.size.x, r.size.y / 6.0), Pal.g(0.08 + 0.025 * k))
		var rng := RandomNumberGenerator.new()
		rng.seed = int(wx)
		var bx := r.position.x
		while bx < r.end.x:
			var bw := rng.randf_range(18, 46)
			var bh := rng.randf_range(40, 140)
			draw_rect(Rect2(bx, r.end.y - bh, minf(bw, r.end.x - bx), bh), Pal.g(0.035))
			bx += bw
		# kemerli üst
		var arch := PackedVector2Array()
		for k in 17:
			var a := PI + PI * k / 16.0
			arch.append(Vector2(r.get_center().x + cos(a) * r.size.x * 0.5, r.position.y + sin(a) * 40.0 + 40.0))
		draw_polyline(arch, Pal.g(0.25 * shade), 5.0, true)
		# çelik kayıtlar (kırık camlar koyu)
		var cols := 4
		var rows := 7
		for c in cols + 1:
			var x := r.position.x + r.size.x * c / cols
			draw_line(Vector2(x, r.position.y + 30.0), Vector2(x, r.end.y), Pal.g(0.03), 4.0)
		for k in rows + 1:
			var y := r.position.y + 40.0 + (r.size.y - 40.0) * k / rows
			draw_line(Vector2(r.position.x, y), Vector2(r.end.x, y), Pal.g(0.03), 4.0)
		for k in 5:
			var cx := rng.randi_range(0, cols - 1)
			var cy := rng.randi_range(0, rows - 1)
			var pw := r.size.x / cols
			var ph := (r.size.y - 40.0) / rows
			draw_rect(Rect2(r.position.x + cx * pw + 2, r.position.y + 42.0 + cy * ph, pw - 4, ph - 4), Pal.g(0.02))
		draw_rect(r, Pal.g(0.28 * shade), false, 3.0, true)
	# makas kirişler (çatı)
	draw_rect(Rect2(0, truss_y - 8, size.x, 10), Pal.g(0.08 * shade))
	draw_rect(Rect2(0, truss_y - 70, size.x, 8), Pal.g(0.08 * shade))
	var x := 0.0
	var up := true
	while x < size.x:
		var a := Vector2(x, truss_y - 4.0)
		var b := Vector2(x + 60.0, truss_y - 66.0)
		if not up:
			a = Vector2(x, truss_y - 66.0)
			b = Vector2(x + 60.0, truss_y - 4.0)
		draw_line(a, b, Pal.g(0.09 * shade), 4.0, true)
		draw_line(Vector2(x, truss_y - 66.0), Vector2(x, truss_y - 4.0), Pal.g(0.07 * shade), 3.0)
		up = not up
		x += 60.0
	draw_line(Vector2(0, truss_y + 2), Vector2(size.x, truss_y + 2), Pal.g(0.22 * shade), 1.5)
	# vinç rayı + sarkan zincirler
	var rail_y := truss_y + 40.0
	draw_rect(Rect2(0, rail_y, size.x, 12), Pal.g(0.07 * shade))
	draw_line(Vector2(0, rail_y), Vector2(size.x, rail_y), Pal.g(0.24 * shade), 1.5)
	var rng2 := RandomNumberGenerator.new()
	rng2.seed = 11
	for i in int(size.x / 330.0):
		var cx := rng2.randf_range(0, size.x)
		var ln := rng2.randf_range(80, 260)
		var yy := rail_y + 12.0
		while yy < rail_y + 12.0 + ln:
			draw_arc(Vector2(cx, yy + 4.0), 3.0, 0.0, TAU, 8, Pal.g(0.1 * shade), 1.4, true)
			yy += 9.0
		draw_arc(Vector2(cx + 5.0, yy + 6.0), 7.0, -0.2, PI * 1.1, 10, Pal.g(0.12 * shade), 3.0, true)

func _draw_glow() -> void:
	# pencere arkası: şimşek (sahnede City varsa) ve yavaş nefes alan uzak dökümhane parıltısı
	var view := Pal.view_rect(self)
	var fl := City.parlak()
	for wx in windows:
		var r := Rect2(global_position + Vector2(wx, window_top), window_size)
		if not r.intersects(view):
			continue
		var lr := Rect2(Vector2(wx, window_top), window_size)
		var pulse := 0.5 + 0.5 * sin(_t * 0.6 + wx * 0.01)
		var low := Rect2(lr.position.x, lr.end.y - lr.size.y * 0.35, lr.size.x, lr.size.y * 0.35)
		draw_rect_glow(low, 0.05 + 0.04 * pulse)
		if fl > 0.01:
			_glow.draw_rect(lr, Pal.g(0.9, 0.45 * fl))

func draw_rect_glow(r: Rect2, a: float) -> void:
	for k in 4:
		var rr := Rect2(r.position.x, r.end.y - r.size.y * (k + 1) / 4.0, r.size.x, r.size.y * (k + 1) / 4.0)
		_glow.draw_rect(rr, Pal.g(0.9, a * 0.35))
