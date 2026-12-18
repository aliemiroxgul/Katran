extends Area2D
class_name Zone
## Görünmez alan: kontrol noktası ya da bölüm çıkışı.

@export_enum("Kontrol Noktasi", "Cikis") var kind := 0
@export var size := Vector2(60, 80)
## Çıkış: doluysa oyuncu bu x'teki ışık sütununda yükselir, sonra bu sahneye geçilir.
@export_file("*.tscn") var next_scene := ""
@export var beam_path: NodePath
@export var transition_time := 3.6
## Kapalıysa ışıkta yükselme yok: oyuncu düşerken kararır ve sonraki sahneye geçer (önsözün logarı).
@export var yukselerek := true
## Kontrol noktası hangi kuralda geçerli: önsözde Ak'ın lambası Katran için güvenli değildir.
@export_enum("Hep", "Ak", "Katran") var kural := 0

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
		if (kural == 1 and not Pal.ters) or (kural == 2 and Pal.ters):
			return
		if b.respawn_point.distance_to(global_position) > 4.0:
			Ses.cal("kontrol", global_position)
		b.respawn_point = Vector2(global_position.x, global_position.y)
	elif next_scene == "" or not ResourceLoader.exists(next_scene):
		b.finish()   # sonraki bölüm henüz yoksa bölüm sonu kartı
	elif not yukselerek:
		b.kilitli = true
		Oyun.git(next_scene, 1.4)
	else:
		var beam := get_node_or_null(beam_path)
		if beam and beam.has_method("hold_on"):
			beam.hold_on()
		b.ascend(beam.global_position.x if beam else global_position.x)
		await get_tree().create_timer(transition_time, false).timeout
		get_tree().change_scene_to_file(next_scene)
