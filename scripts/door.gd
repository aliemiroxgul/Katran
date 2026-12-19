@tool
extends StaticBody2D
class_name Door
## Çelik kapı. Kol çekilince üstteki duvarın içine kayar. Kapalıyken kimse geçemez.

@export var size := Vector2(64, 110):
	set(v):
		size = v
		_sync()

var open_amount := 0.0:
	set(v):
		open_amount = v
		_sync()
var opened := false
var _tw: Tween = null
var _col: CollisionShape2D

func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	_col = CollisionShape2D.new()
	_col.shape = RectangleShape2D.new()
	add_child(_col)
	_sync()

func _sync() -> void:
	var h := maxf(size.y * (1.0 - open_amount), 2.0)
	if _col:
		(_col.shape as RectangleShape2D).size = Vector2(size.x, h)
		_col.position = Vector2(size.x * 0.5, h * 0.5)
	queue_redraw()

func open() -> void:
	if opened:
		return
	opened = true
	Sfx.play("kapi", -8.0, 0.96, 1.02)
	if _tw:
		_tw.kill()
	_tw = create_tween()
	_tw.tween_property(self, "open_amount", 0.97, 1.6).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)

func close() -> void:
	if not opened:
		return
	opened = false
	Sfx.play("kapi", -10.0, 0.88, 0.94)
	if _tw:
		_tw.kill()
	_tw = create_tween()
	_tw.tween_property(self, "open_amount", 0.0, 1.2).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)

func _draw() -> void:
	var h := size.y * (1.0 - open_amount)
	var t := Pal.tex("kare/kapi")
	if t:
		# kapı yukarı kayıyor: görünen kısım dokunun alt bölümü, üst kenar duvarın içinde kalır
		var src_h := t.get_height() * (1.0 - open_amount)
		draw_texture_rect_region(t, Rect2(0, 0, size.x, h), Rect2(0, t.get_height() - src_h, t.get_width(), src_h))
	else:
		draw_rect(Rect2(0, 0, size.x, h), Pal.g(0.15))
		draw_rect(Rect2(0, 0, size.x, h), Pal.g(0.32), false, 2.0, true)
	draw_line(Vector2(0, h), Vector2(size.x, h), Pal.g(0.6), 1.5, true)
	# durum lambası: kapının üstündeki duvarda
	var c := Vector2(size.x * 0.5, -14)
	draw_circle(c, 5.0, Pal.g(0.08), true, -1.0, true)
	draw_circle(c, 3.0, Pal.g(Pal.NEON * 1.3 if opened else 0.3), true, -1.0, true)
