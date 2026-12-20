@tool
extends StaticBody2D
class_name Block
## Katı zemin / duvar / kasa. Boyutu editörden değişir, çarpışması kendini kurar.

@export var size := Vector2(100, 40):
	set(v):
		size = v
		_sync()
@export_enum("Beton", "Tugla", "Kasa", "Karanlik", "Tel Orgu", "Tas", "Cop Kutusu", "Bant", "Celik", "Kiremit", "Tahta") var style := 0:
	set(v):
		style = v
		queue_redraw()
## Bant (style 7): üstünde duranı bu hızla taşır (px/sn, + sağa). Sıvı da taşınır.
@export var belt_speed := 0.0:
	set(v):
		belt_speed = v
		constant_linear_velocity = Vector2(belt_speed, 0.0)

var _belt := 0.0

var _col: CollisionShape2D

func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	_col = CollisionShape2D.new()
	_col.shape = RectangleShape2D.new()
	add_child(_col)
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	constant_linear_velocity = Vector2(belt_speed, 0.0)
	set_process(style == 7 and belt_speed != 0.0)
	_sync()

## Bir kola bağlanırsa (lamp_paths) bant yönü tersine döner.
func set_power(_on: bool) -> void:
	if style == 7:
		belt_speed = -belt_speed
		set_process(belt_speed != 0.0)

func _process(delta: float) -> void:
	_belt = fmod(_belt + belt_speed * delta, 1000.0)
	if Engine.is_editor_hint() or Rect2(global_position, size).grow(40.0).intersects(Pal.view_rect(self)):
		queue_redraw()

func _sync() -> void:
	if _col:
		(_col.shape as RectangleShape2D).size = size
		_col.position = size * 0.5
	queue_redraw()

## Zemin kapağı: sola kayarak açılır, sonra çarpışması kalkar (yük asansörü).
func retract(sure := 0.9) -> void:
	var tw := create_tween()
	tw.tween_property(self, "size:x", 2.0, sure).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tw.tween_callback(func():
		_col.set_deferred("disabled", true)
		hide())

func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	if style == 7:
		_draw_belt(r)
		return
	var tiled := {0: "doku/beton", 1: "doku/tugla", 5: "doku/tas", 8: "doku/celik", 9: "doku/kiremit", 10: "doku/tahta"}
	if tiled.has(style) and Pal.tex(tiled[style]):
		_draw_tiled(Pal.tex(tiled[style]), 0.5)
		if style == 1:
			draw_rect(r, Pal.g(0.0, 0.25))
		return
	if style == 2 and Pal.tex("kare/kasa"):
		draw_texture_rect(Pal.tex("kare/kasa"), r, false)
		return
	if style == 6 and Pal.tex("kare/cop"):
		draw_texture_rect(Pal.tex("kare/cop"), r, false)
		return
	match style:
		0, 5: _draw_concrete(r)
		1: _draw_brick(r)
		2, 6: _draw_crate(r)
		3: draw_rect(r, Pal.g(0.025))
		4: _draw_fence(r)
		8: _draw_steel(r)
		9: _draw_tiles(r)
		10: _draw_planks(r)

## Dokuyu sabit ölçekte yatay (ve gerekirse dikey) döşer.
func _draw_tiled(t: Texture2D, s: float) -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(s, s))
	draw_texture_rect(t, Rect2(Vector2.ZERO, size / s), true)
	draw_set_transform(Vector2.ZERO)

func _draw_concrete(r: Rect2) -> void:
	draw_rect(r, Pal.g(Pal.STONE))
	draw_rect(Rect2(0, 0, size.x, 4), Pal.g(0.2))
	var x := 0.0
	while x < size.x:
		draw_line(Vector2(x, 4), Vector2(x, size.y), Pal.g(0.075), 1.0)
		x += 120.0
	draw_line(Vector2(0, size.y), Vector2(size.x, size.y), Pal.g(0.2), 1.0)
	# üst kenar: ince ışık çizgisi
	draw_line(Vector2(0, 0.5), Vector2(size.x, 0.5), Pal.g(Pal.STONE_EDGE), 1.5, true)

func _draw_brick(r: Rect2) -> void:
	draw_rect(r, Pal.g(Pal.BRICK))
	var row := 0
	var y := 0.0
	while y < size.y:
		draw_line(Vector2(0, y), Vector2(size.x, y), Pal.g(Pal.BRICK_LINE), 1.0)
		var off := 0.0 if row % 2 == 0 else 22.0
		var x := off
		while x < size.x:
			draw_line(Vector2(x, y), Vector2(x, minf(y + 18.0, size.y)), Pal.g(Pal.BRICK_LINE), 1.0)
			x += 44.0
		y += 18.0
		row += 1
	Ciz.cerceve(self, r, Pal.g(0.2), 1.5)
	draw_line(Vector2(0, 0.5), Vector2(size.x, 0.5), Pal.g(0.4), 1.5, true)

func _draw_crate(r: Rect2) -> void:
	draw_rect(r, Pal.g(0.09))
	var inset := r.grow(-5)
	draw_line(inset.position, inset.end, Pal.g(0.22), 3.0, true)
	draw_line(Vector2(inset.position.x, inset.end.y), Vector2(inset.end.x, inset.position.y), Pal.g(0.22), 3.0, true)
	Ciz.cerceve(self, inset, Pal.g(0.2), 2.0)
	Ciz.cerceve(self, r, Pal.g(0.38), 2.0)

func _draw_fence(r: Rect2) -> void:
	draw_rect(Rect2(0, 0, 4, size.y), Pal.g(0.3))
	draw_rect(Rect2(size.x - 4, 0, 4, size.y), Pal.g(0.3))
	var step := 12.0
	var y := -size.x
	while y < size.y:
		# çapraz teller çitin içinde kalsın: üstten ve alttan kırp
		var a := maxf(0.0, -y)
		var b := minf(size.x, size.y - y)
		if b > a:
			draw_line(Vector2(a, y + a), Vector2(b, y + b), Pal.g(0.22), 1.0, true)
			draw_line(Vector2(size.x - a, y + a), Vector2(size.x - b, y + b), Pal.g(0.22), 1.0, true)
		y += step
	draw_line(Vector2(0, 0), Vector2(size.x, 0), Pal.g(0.5), 2.0, true)

## Taşıyıcı bant: kayan lastik palet, uçlarda tambur. Doku: doku/bant (yatay dikişsiz).
func _draw_belt(r: Rect2) -> void:
	var t := Pal.tex("doku/bant")
	var h := size.y
	draw_rect(r, Pal.g(0.06))
	if t:
		var s := 14.0 / t.get_height()
		draw_set_transform(Vector2(0, 0), 0.0, Vector2(s, s))
		var off := fmod(-_belt / s, float(t.get_width()))
		draw_texture_rect_region(t, Rect2(0, 0, size.x / s, t.get_height()), Rect2(off, 0, size.x / s, t.get_height()))
		draw_set_transform(Vector2.ZERO)
	else:
		draw_rect(Rect2(0, 0, size.x, 10), Pal.g(0.05))
		var x := fmod(_belt, 24.0) - 24.0
		while x < size.x:
			if x > -2.0:
				draw_line(Vector2(x, 1), Vector2(x, 9), Pal.g(0.2), 2.0)
			x += 24.0
		draw_line(Vector2(0, 0.5), Vector2(size.x, 0.5), Pal.g(0.42), 1.5, true)
	# taşıyıcı kasa ve makaralar
	draw_rect(Rect2(0, 12, size.x, h - 12), Pal.g(0.09))
	var rx := 18.0
	while rx < size.x - 10.0:
		var c := Vector2(rx, 12 + (h - 12) * 0.5)
		Ciz.daire(self, c, minf(7.0, (h - 12) * 0.4), Pal.g(0.16))
		var a := _belt / 7.0
		draw_line(c, c + Vector2.from_angle(a) * 5.0, Pal.g(0.3), 1.5, true)
		rx += 40.0
	# yön okları (sönük boya)
	var dir := signf(belt_speed)
	if dir != 0.0:
		var ax := 60.0
		while ax < size.x - 30.0:
			var y := 12 + (h - 12) * 0.5
			Ciz.egri(self, PackedVector2Array([Vector2(ax - 6 * dir, y - 5), Vector2(ax + 4 * dir, y), Vector2(ax - 6 * dir, y + 5)]), Pal.g(0.3), 2.0)
			ax += 160.0
	Ciz.cerceve(self, r, Pal.g(0.25), 1.0)

func _draw_steel(r: Rect2) -> void:
	draw_rect(r, Pal.g(0.13))
	draw_rect(Rect2(0, 0, size.x, 4), Pal.g(0.24))
	var x := 0.0
	while x < size.x:
		draw_line(Vector2(x, 0), Vector2(x, size.y), Pal.g(0.06), 1.5)
		Ciz.daire(self, Vector2(x + 8, 9), 1.6, Pal.g(0.32))
		Ciz.daire(self, Vector2(x + 8, size.y - 6), 1.6, Pal.g(0.32))
		x += 96.0
	draw_line(Vector2(0, 0.5), Vector2(size.x, 0.5), Pal.g(0.55), 1.5, true)

func _draw_tiles(r: Rect2) -> void:
	draw_rect(r, Pal.g(0.07))
	var y := 0.0
	var row := 0
	while y < size.y:
		var x := -16.0 if row % 2 else 0.0
		while x < size.x:
			Ciz.yay(self, Vector2(x + 16, y), 16.0, 0.0, PI, 8, Pal.g(0.16), 1.5)
			x += 32.0
		y += 12.0
		row += 1
	draw_line(Vector2(0, 0.5), Vector2(size.x, 0.5), Pal.g(0.38), 2.0, true)

func _draw_planks(r: Rect2) -> void:
	draw_rect(r, Pal.g(0.1))
	var x := 0.0
	while x < size.x:
		draw_line(Vector2(x, 0), Vector2(x, size.y), Pal.g(0.04), 2.0)
		Ciz.daire(self, Vector2(x + 6, 5), 1.2, Pal.g(0.3))
		x += 38.0
	draw_line(Vector2(0, 0.5), Vector2(size.x, 0.5), Pal.g(0.36), 1.5, true)
