@tool
extends StaticBody2D
class_name Block
## Katı zemin / duvar / kasa. Boyutu editörden değişir, çarpışması kendini kurar.

@export var size := Vector2(100, 40):
	set(v):
		size = v
		_sync()
@export_enum("Beton", "Tugla", "Kasa", "Karanlik", "Tel Orgu", "Tas", "Cop Kutusu") var style := 0:
	set(v):
		style = v
		queue_redraw()

var _col: CollisionShape2D

func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	_col = CollisionShape2D.new()
	_col.shape = RectangleShape2D.new()
	add_child(_col)
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	_sync()

func _sync() -> void:
	if _col:
		(_col.shape as RectangleShape2D).size = size
		_col.position = size * 0.5
	queue_redraw()

## Zemin kapağı: sola kayarak açılır, sonra çarpışması kalkar.
func retract(sure := 0.9) -> void:
	var tw := create_tween()
	tw.tween_property(self, "size:x", 2.0, sure).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tw.tween_callback(func():
		_col.set_deferred("disabled", true)
		hide())

func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	var tiled := {0: "doku/beton", 1: "doku/tugla", 5: "doku/tas"}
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
	draw_rect(r, Pal.g(0.2), false, 1.5, true)
	draw_line(Vector2(0, 0.5), Vector2(size.x, 0.5), Pal.g(0.4), 1.5, true)

func _draw_crate(r: Rect2) -> void:
	draw_rect(r, Pal.g(0.09))
	var inset := r.grow(-5)
	draw_line(inset.position, inset.end, Pal.g(0.22), 3.0, true)
	draw_line(Vector2(inset.position.x, inset.end.y), Vector2(inset.end.x, inset.position.y), Pal.g(0.22), 3.0, true)
	draw_rect(inset, Pal.g(0.2), false, 2.0, true)
	draw_rect(r, Pal.g(0.38), false, 2.0, true)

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
