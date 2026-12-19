@tool
extends Area2D
class_name PressurePlate
## Basınç plakası. Yalnız KATI formdaki oyuncu veya HeavyCrateShadowCover üstündeyken aktif kalır.
## Üstünden inildiğinde (veya oyuncu sıvıya dönüştüğünde) devre dışı kalır.

signal state_changed(active: bool)
signal pressed
signal released

@export var size := Vector2(64, 12):
	set(v):
		size = v
		_sync()
@export var target_door_path: NodePath
@export var close_door_on_release := false

var is_pressed := false
var _col: CollisionShape2D
var _press_vis := 0.0

func _ready() -> void:
	add_to_group("pressure_plates")
	add_to_group("kalici")
	collision_layer = 0
	collision_mask = 1 | 4  # Katman 1: HeavyCrateShadowCover, Katman 3 (bit 4): Creature
	_col = CollisionShape2D.new()
	_col.shape = RectangleShape2D.new()
	add_child(_col)
	_sync()

func _sync() -> void:
	if _col:
		(_col.shape as RectangleShape2D).size = Vector2(size.x, size.y + 8.0)
		_col.position = Vector2(0.0, -(size.y + 8.0) * 0.5)
	queue_redraw()

func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	var next_pressed := false
	for b in get_overlapping_bodies():
		if _is_valid_activator(b):
			next_pressed = true
			break

	if next_pressed != is_pressed:
		is_pressed = next_pressed
		state_changed.emit(is_pressed)
		if is_pressed:
			pressed.emit()
			Ses.cal("kol", global_position, -4.0)
			_apply_door(true)
		else:
			released.emit()
			Ses.cal("kol", global_position, -9.0)
			if close_door_on_release:
				_apply_door(false)

	var target := 1.0 if is_pressed else 0.0
	if absf(_press_vis - target) > 0.005:
		_press_vis = move_toward(_press_vis, target, delta * 10.0)
		queue_redraw()

func _is_valid_activator(b: Node) -> bool:
	if b is Creature:
		return b.form == Creature.Form.SOLID
	if b.is_in_group("heavy_crates"):
		return true
	return false

## Kontrol noktası kaydı: üstünde ağırlık varken yazılır, devam ederken açtığı kapı açık gelir.
func kayitta_mi() -> bool:
	return is_pressed

func kayittan() -> void:
	state_changed.emit(true)
	_apply_door(true)

func _apply_door(open_it: bool) -> void:
	if target_door_path.is_empty():
		return
	var d := get_node_or_null(target_door_path)
	if d == null:
		return
	if open_it and d.has_method("open"):
		d.open()
	elif not open_it and d.has_method("close"):
		d.close()

func _draw() -> void:
	var drop := _press_vis * (size.y * 0.45)
	# Taban çerçevesi
	draw_rect(Rect2(-size.x * 0.5, -4.0, size.x, 4.0), Pal.g(0.18))
	# Hareketli üst plaka
	var top_y := -size.y + drop
	var plate_h := maxf(size.y - 4.0 - drop, 3.0)
	draw_rect(Rect2(-size.x * 0.46, top_y, size.x * 0.92, plate_h), Pal.g(0.28))
	draw_rect(Rect2(-size.x * 0.46, top_y, size.x * 0.92, plate_h), Pal.g(0.5), false, 1.2, true)
	# Durum neon çizgisi
	var glow_v := Pal.NEON * 1.25 if is_pressed else 0.3
	draw_line(Vector2(-size.x * 0.36, top_y + 1.0), Vector2(size.x * 0.36, top_y + 1.0), Pal.g(glow_v), 2.0, true)
