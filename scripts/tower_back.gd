@tool
extends Node2D
class_name TowerBack
## Deniz fenerinin kesit görünüşü: taş iç duvar, döner merdiven izi, küçük kemerli pencereler
## (fener ışını o yöne dönünce aydınlanır), tepede camlı fener odası, korkuluklu balkon ve kubbe.
## Düğüm konumu: kulenin sol alt köşesi (zemin hizası). Çarpışma yok.
## Doku (varsa): doku/fener_tas (dikişsiz taş), kare/fener_pencere, kare/fener_kubbe.

@export var width := 800.0:
	set(v):
		width = v
		queue_redraw()
@export var height := 1100.0:
	set(v):
		height = v
		queue_redraw()
## Kat tabanları (yerel y, negatif): her katta bir pencere çifti.
@export var floors := PackedFloat32Array([0.0, -260.0, -520.0, -780.0])
@export var beam_path: NodePath
@export_range(0.0, 2.0) var shade := 1.0

var _beam: Lamp
var _glow: Node2D

func _ready() -> void:
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	if not Engine.is_editor_hint():
		_beam = get_node_or_null(beam_path) as Lamp
		_glow = Node2D.new()
		_glow.z_index = 1
		var mat := CanvasItemMaterial.new()
		mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		_glow.material = mat
		add_child(_glow)
		_glow.draw.connect(_draw_glow)

func _process(_delta: float) -> void:
	if _glow and Rect2(global_position + Vector2(0, -height - 200), Vector2(width, height + 200)).intersects(Pal.view_rect(self)):
		_glow.queue_redraw()

func _windows() -> Array[Vector2]:
	var out: Array[Vector2] = []
	for fy in floors:
		out.append(Vector2(width * 0.22, fy - 170.0))
		out.append(Vector2(width * 0.72, fy - 150.0))
	return out

func _draw() -> void:
	var r := Rect2(0, -height, width, height)
	var t := Pal.tex("doku/fener_tas")
	if t == null:
		t = Pal.tex("doku/tas")
	if t:
		draw_set_transform(Vector2(0, -height), 0.0, Vector2(0.5, 0.5))
		draw_texture_rect(t, Rect2(Vector2.ZERO, r.size / 0.5), true, Pal.g(0.55 * shade))
		draw_set_transform(Vector2.ZERO)
	else:
		draw_rect(r, Pal.g(0.06 * shade))
	# yuvarlak kulenin iç kavisi: kenarlara doğru koyulaşan şeritler
	for k in 8:
		var a := 0.5 * (1.0 - float(k) / 8.0)
		var w := width * 0.06
		draw_rect(Rect2(k * w, -height, w, height), Pal.g(0.0, a))
		draw_rect(Rect2(width - (k + 1) * w, -height, w, height), Pal.g(0.0, a))
	# döner merdivenin duvardaki izi: katlar arası çapraz basamak dizisi
	for i in floors.size() - 1:
		var y0 := floors[i]
		var y1 := floors[i + 1]
		var left := i % 2 == 0
		for s in 14:
			var u := float(s) / 14.0
			var x := lerpf(width * 0.15, width * 0.85, u if left else 1.0 - u)
			var y := lerpf(y0, y1, u)
			draw_rect(Rect2(x - 14, y - 6, 28, 6), Pal.g(0.0, 0.35))
			draw_line(Vector2(x - 14, y - 6), Vector2(x + 14, y - 6), Pal.g(0.18 * shade, 0.6), 1.0)
	# pencereler
	var wt := Pal.tex("kare/fener_pencere")
	for w in _windows():
		var wr := Rect2(w.x - 22, w.y - 40, 44, 80)
		if wt:
			draw_texture_rect(wt, wr.grow(8), false, Pal.g(shade))
			continue
		draw_rect(wr.grow(8), Pal.g(0.09 * shade))
		draw_rect(wr, Pal.g(0.03))
		draw_arc(Vector2(w.x, wr.position.y), 22.0, PI, TAU, 12, Pal.g(0.03), 16.0)
		draw_line(Vector2(w.x, wr.position.y - 20), Vector2(w.x, wr.end.y), Pal.g(0.12), 2.0)
		draw_line(Vector2(wr.position.x, w.y), Vector2(wr.end.x, w.y), Pal.g(0.12), 2.0)
	# fener odası: balkon, cam kafes, kubbe (kulenin üstünde)
	var top := -height
	var cx := width * 0.5
	draw_rect(Rect2(-30, top - 8, width + 60, 10), Pal.g(0.12 * shade))
	for x in range(-24, int(width) + 30, 22):
		draw_line(Vector2(x, top - 8), Vector2(x, top - 44), Pal.g(0.14 * shade), 2.0)
	draw_line(Vector2(-30, top - 44), Vector2(width + 30, top - 44), Pal.g(0.25 * shade), 3.0)
	var room := Rect2(cx - 150, top - 170, 300, 162)
	var kt := Pal.tex("kare/fener_kubbe")
	if kt:
		var kw := 340.0
		var kh := kw * kt.get_height() / kt.get_width()
		draw_texture_rect(kt, Rect2(cx - kw * 0.5, room.position.y - kh * 0.6, kw, kh), false, Pal.g(shade))
	else:
		draw_rect(room, Pal.g(0.05, 0.6))
		for k in 7:
			var x := room.position.x + room.size.x * k / 6.0
			draw_line(Vector2(x, room.position.y), Vector2(x, room.end.y), Pal.g(0.2 * shade), 3.0)
		draw_line(room.position, Vector2(room.end.x, room.position.y), Pal.g(0.2 * shade), 3.0)
		var dome := PackedVector2Array()
		for k in 17:
			var a := PI + PI * k / 16.0
			dome.append(Vector2(cx + cos(a) * 160.0, room.position.y + sin(a) * 70.0))
		draw_colored_polygon(dome, Pal.g(0.08 * shade))
		draw_polyline(dome, Pal.g(0.25 * shade), 2.0, true)
		draw_line(Vector2(cx, room.position.y - 70), Vector2(cx, room.position.y - 110), Pal.g(0.25 * shade), 3.0)
		draw_circle(Vector2(cx, room.position.y - 112), 5.0, Pal.g(0.25 * shade), true, -1.0, true)

func _draw_glow() -> void:
	# pencereler: ışın o yöne dönünce dışarıdan vuran parıltı
	if _beam == null or not _beam.lit():
		return
	var a := _beam.current_angle()
	for w in _windows():
		# ışın kulenin o yanından geçerken pencere aydınlanır
		var dir := PI if w.x < width * 0.5 else 0.0
		var k := pow(maxf(0.0, cos(angle_difference(a, dir))), 24.0)
		if k < 0.01:
			continue
		var wr := Rect2(w.x - 22, w.y - 40, 44, 80)
		_glow.draw_rect(wr, Pal.g(0.9, 0.5 * k))
		_glow.draw_rect(wr.grow(14), Pal.g(0.6, 0.12 * k))
