extends Area2D
class_name Zone
## Görünmez alan: kontrol noktası ya da bölüm çıkışı.

@export_enum("Kontrol Noktasi", "Cikis") var kind := 0
@export var size := Vector2(60, 80)
@export var next_scene := ""
@export var chapter_num := 1
@export var chapter_title := ""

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
		var next_rp := Vector2(global_position.x, global_position.y)
		if b.respawn_point != next_rp:
			b.respawn_point = next_rp
			Sfx.play("kontrol", -14.0)
	else:
		if not b.finished:
			Sfx.play("cikis", -8.0)
			add_to_group("exit_zone")
		b.finish()
