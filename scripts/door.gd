@tool
extends StaticBody2D
class_name Door
## Çelik kapı. Kol çekilince üstteki duvarın içine kayar. Kapalıyken kimse geçemez.

@export var size := Vector2(64, 110):
	set(v):
		size = v
		_sync()

## Doku: "kare/kapi" çelik kapı, "kare/kepenk" kepenk.
@export var art := "kare/kapi"

var open_amount := 0.0:
	set(v):
		open_amount = v
		_sync()
var opened := false
var _col: CollisionShape2D
var _toz: Array[Dictionary] = []
var _t := 0.0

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

var _tw: Tween

## Yeniden kapanır (basınç plakasından inilince).
func close() -> void:
	if not opened:
		return
	opened = false
	Ses.cal("kapi", global_position + size * 0.5, -3.0)
	if _tw:
		_tw.kill()
	_tw = create_tween()
	_tw.tween_property(self, "open_amount", 0.0, 0.9).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)

func open() -> void:
	if opened:
		return
	opened = true
	_t = 0.0
	Ses.cal("kepenk" if "kepenk" in art else "kapi", global_position + size * 0.5)
	Pal.add_shake(2.0)
	if _tw:
		_tw.kill()
	var tw := create_tween()
	_tw = tw
	tw.tween_property(self, "open_amount", 0.97, 1.6).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tw.tween_callback(func(): Pal.add_shake(2.5))

func _process(delta: float) -> void:
	if Engine.is_editor_hint() or not opened:
		return
	_t += delta
	var hareket := open_amount > 0.01 and open_amount < 0.96
	if hareket and randf() < delta * 40.0:
		_toz.append({"p": Vector2(randf() * size.x, 0.0), "v": Vector2(randf_range(-10, 10), randf_range(10, 60)), "l": 1.0, "r": randf_range(1.0, 2.5)})
	for d in _toz:
		d["v"] = d["v"] + Vector2(0, 240.0 * delta)
		d["p"] = d["p"] + d["v"] * delta
		d["l"] = d["l"] - delta * 0.8
	_toz = _toz.filter(func(d): return d["l"] > 0.0 and d["p"].y < size.y)
	if hareket or not _toz.is_empty() or _t < 3.0:
		queue_redraw()

func _draw() -> void:
	var h := size.y * (1.0 - open_amount)
	var t := Pal.tex(art)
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
	var yan := Pal.NEON * 1.3 if opened else 0.3
	if opened and open_amount < 0.96 and fmod(_t * 6.0, 1.0) < 0.5:
		yan = 0.4   # hareket ederken yanıp söner
	draw_circle(c, 3.0, Pal.g(yan), true, -1.0, true)
	if opened and open_amount < 0.96:
		draw_circle(c, 9.0, Pal.g(1.2, 0.12), true, -1.0, true)
	for d in _toz:
		draw_circle(d["p"], d["r"], Pal.g(0.55, 0.6 * d["l"]), true, -1.0, false)
