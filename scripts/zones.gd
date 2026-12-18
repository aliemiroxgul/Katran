extends Area2D
class_name Zone
## Görünmez alan: kontrol noktası ya da bölüm çıkışı.

@export_enum("Kontrol Noktasi", "Cikis") var kind := 0
@export var size := Vector2(60, 80)

func _ready() -> void:
	collision_layer = 0
	collision_mask = 4
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = size
	cs.shape = r
	cs.position = Vector2(0, -size.y * 0.5)
	add_child(cs)
	body_entered.connect(_on_enter)

func _on_enter(b: Node) -> void:
	if not (b is Creature):
		return
	if kind == 0:
		b.respawn_point = Vector2(global_position.x, global_position.y)
	else:
		b.finish()
