@tool
extends Area2D
class_name DeceptiveDoorController
## Aldatıcı kapı portalı. Yanlış kapı koridorunun sonunda tetiklendiğinde ekranı parlatır,
## uyarı mesajı gösterir ve oyuncuyu seçim odasına geri ışınlar.

@export var is_correct := false
@export var is_final_ending := false
@export var return_target_path: NodePath
@export var return_position := Vector2.ZERO
@export var flash_message := "YANLIŞ KAPI — GÖLGE SENİ GERİ ÇEKTİ"
@export var size := Vector2(56, 90)

var _col: CollisionShape2D
var _t := 0.0
var _cooldown := 0.0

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

func _process(delta: float) -> void:
	_t += delta
	if _cooldown > 0.0:
		_cooldown = maxf(0.0, _cooldown - delta)
	queue_redraw()

func _on_enter(b: Node) -> void:
	if Engine.is_editor_hint() or _cooldown > 0.0 or not (b is Creature):
		return
	var p := b as Creature
	if is_correct:
		Sfx.play("cikis", -8.0)
		p.finish()
		return

	_cooldown = 1.0
	Sfx.play("lamba", -6.0, 0.7, 0.9, 40)
	var hud := get_tree().get_first_node_in_group("hud")
	if hud and hud.has_method("show_flash_message"):
		hud.show_flash_message(flash_message, 2.4)
	var dest := return_position
	if not return_target_path.is_empty():
		var n := get_node_or_null(return_target_path) as Node2D
		if n:
			dest = n.global_position
	p.teleport_to(dest)

func _draw() -> void:
	var pulse := 0.65 + 0.3 * sin(_t * 3.0)
	draw_rect(Rect2(-size.x * 0.5, -size.y, size.x, size.y), Pal.g(0.04))
	draw_rect(Rect2(-size.x * 0.5, -size.y, size.x, size.y), Pal.g(Pal.NEON * pulse), false, 1.8, true)
	draw_circle(Vector2(0, -size.y * 0.5), 10.0, Pal.g(Pal.NEON * pulse, 0.35), true, -1.0, true)
