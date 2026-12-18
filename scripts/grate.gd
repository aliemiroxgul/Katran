@tool
extends StaticBody2D
class_name Grate
## Izgara / delikli logar kapağı. Katı beden üstünde durur, sıvı beden süzülür.
## Fizik katmanı 2: yaratık sıvıyken bu katmanı maskesinden çıkarır.

@export var size := Vector2(80, 12):
	set(v):
		size = v
		_sync()
@export_enum("Izgara", "Logar", "Duvar Menfezi") var style := 0:
	set(v):
		style = v
		queue_redraw()
## Izgaranın altındaki kuyunun derinliği (yalnız çizim).
@export var shaft := 28.0:
	set(v):
		shaft = v
		queue_redraw()

var _col: CollisionShape2D
var _t := 0.0

func _ready() -> void:
	collision_layer = 2
	collision_mask = 0
	_col = CollisionShape2D.new()
	_col.shape = RectangleShape2D.new()
	add_child(_col)
	_sync()

func _sync() -> void:
	if _col:
		(_col.shape as RectangleShape2D).size = size
		_col.position = size * 0.5
	queue_redraw()

func _process(delta: float) -> void:
	_t += delta
	queue_redraw()

func _draw() -> void:
	# kuyu
	if shaft > 0.0 and style != 2:
		draw_rect(Rect2(0, size.y, size.x, shaft), Pal.g(0.02))
		draw_line(Vector2(0, size.y), Vector2(0, size.y + shaft), Pal.g(0.16), 1.0)
		draw_line(Vector2(size.x, size.y), Vector2(size.x, size.y + shaft), Pal.g(0.16), 1.0)
	var r := Rect2(Vector2.ZERO, size)
	var pulse0 := 0.55 + 0.25 * sin(_t * 2.2)
	var names := ["kare/izgara", "kare/logar", "kare/menfez"]
	var t := Pal.tex(names[style])
	if t:
		if style == 2:
			var s := size.y
			draw_texture_rect(t, Rect2(0, 0, s, s), false)
		else:
			draw_texture_rect(t, r, false)
			draw_line(Vector2(2, 0.5), Vector2(size.x - 2, 0.5), Pal.g(pulse0 * 1.2, 0.8), 1.2, true)
		return
	draw_rect(r, Pal.g(0.03))
	# hafif nabız atan neon kenar: "buradan geçilir" ipucu
	var pulse := 0.55 + 0.25 * sin(_t * 2.2)
	match style:
		0:
			var x := 6.0
			while x < size.x - 3.0:
				draw_line(Vector2(x, 2), Vector2(x, size.y - 2), Pal.g(Pal.METAL_HI), 3.0, true)
				x += 8.0
		1:
			draw_rect(r, Pal.g(0.16))
			var x := 9.0
			while x < size.x - 4.0:
				draw_circle(Vector2(x, size.y * 0.5), 2.2, Pal.g(0.02), true, -1.0, true)
				x += 10.0
		2:
			var y := 4.0
			while y < size.y - 3.0:
				draw_line(Vector2(3, y), Vector2(size.x - 3, y), Pal.g(Pal.METAL_HI), 2.5, true)
				y += 7.0
	draw_rect(r, Pal.g(0.42), false, 2.0, true)
	draw_line(Vector2(0, 0.5), Vector2(size.x, 0.5), Pal.g(pulse * 1.4), 1.5, true)
