@tool
extends Area2D
class_name RiddleTerminal
## Taş yazıt / bilmece terminali. Oyuncu yaklaştığında HUD üzerinde okunabilir Türkçe bilmece açar.

@export var title := "TAŞ YAZIT"
@export_multiline var riddle_text := ""
@export var size := Vector2(72, 64)

var _col: CollisionShape2D
var _t := 0.0
var _near := false

func _ready() -> void:
	collision_layer = 0
	collision_mask = 4
	_col = CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = size
	_col.shape = r
	_col.position = Vector2(0.0, -size.y * 0.5)
	add_child(_col)
	body_entered.connect(_on_enter)
	body_exited.connect(_on_exit)

func _on_enter(b: Node) -> void:
	if Engine.is_editor_hint() or not (b is Creature):
		return
	_near = true
	var hud := get_tree().get_first_node_in_group("hud")
	if hud and hud.has_method("set_riddle"):
		hud.set_riddle(title, riddle_text)

func _on_exit(b: Node) -> void:
	if Engine.is_editor_hint() or not (b is Creature):
		return
	_near = false
	var hud := get_tree().get_first_node_in_group("hud")
	if hud and hud.has_method("clear_riddle"):
		hud.clear_riddle()

func _process(delta: float) -> void:
	_t += delta
	queue_redraw()

func _draw() -> void:
	# Monokrom taş yazıt sütunu
	draw_rect(Rect2(-18, -56, 36, 56), Pal.g(0.1))
	draw_rect(Rect2(-18, -56, 36, 56), Pal.g(0.38), false, 1.5, true)
	draw_rect(Rect2(-22, -6, 44, 6), Pal.g(0.18))
	var glow := Pal.NEON if _near else (0.55 + 0.2 * sin(_t * 2.5))
	draw_rect(Rect2(-11, -46, 22, 16), Pal.g(0.03))
	draw_line(Vector2(-7, -40), Vector2(7, -40), Pal.g(glow), 1.5, true)
	draw_line(Vector2(-7, -35), Vector2(5, -35), Pal.g(glow * 0.8), 1.2, true)
