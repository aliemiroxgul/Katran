extends Area2D
class_name ObjectiveTrigger
## Görev metnini (ObjectiveHUD) bölüm başında veya oyuncu/sinyal tetiklediğinde günceller.

@export var objective_text := ""
@export var set_on_ready := false
@export var trigger_once := true
@export var size := Vector2(80, 120)
@export var listen_node_path: NodePath

var _done := false

func _ready() -> void:
	collision_layer = 0
	collision_mask = 4
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = size
	cs.shape = r
	cs.position = Vector2(0.0, -size.y * 0.5)
	add_child(cs)
	body_entered.connect(_on_enter)
	if set_on_ready:
		call_deferred("_apply")
	if not listen_node_path.is_empty():
		var n := get_node_or_null(listen_node_path)
		if n and n.has_signal("state_changed"):
			n.state_changed.connect(func(active: bool):
				if active:
					_apply()
			)
		elif n and n.has_signal("on_first_stage_triggered"):
			n.on_first_stage_triggered.connect(_apply)

func _on_enter(b: Node) -> void:
	if b is Creature:
		_apply()

func _apply() -> void:
	if trigger_once and _done:
		return
	_done = true
	var hud := get_tree().get_first_node_in_group("hud")
	if hud and hud.has_method("set_objective"):
		hud.set_objective(objective_text)
