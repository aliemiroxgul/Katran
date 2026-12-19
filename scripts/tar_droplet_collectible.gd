@tool
extends Area2D
class_name TarDropletCollectible
## Karanlık köşelere yerleştirilen isteğe bağlı toplanabilir katran damlası.
## "tar_droplets" grubuna eklenir ve HUD tarafından bölüm bazlı sayılır.

signal collected

@export var bob_amplitude := 4.0
@export var bob_speed := 2.6

var is_collected := false
var _t := 0.0
var _vis_scale := 1.0
var _vis_alpha := 1.0

func _ready() -> void:
	add_to_group("tar_droplets")
	collision_layer = 0
	collision_mask = 4
	var cs := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = 18.0
	cs.shape = c
	add_child(cs)
	body_entered.connect(_on_enter)

func _process(delta: float) -> void:
	_t += delta
	if not is_collected or _vis_alpha > 0.01:
		queue_redraw()

func _on_enter(b: Node) -> void:
	if Engine.is_editor_hint() or is_collected or not (b is Creature):
		return
	is_collected = true
	set_deferred("monitoring", false)
	Sfx.play("kontrol", -12.0, 1.15, 1.25)
	collected.emit()
	var tw := create_tween().set_parallel(true)
	tw.tween_property(self, "_vis_scale", 1.7, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "_vis_alpha", 0.0, 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.finished.connect(func(): visible = false)

func _draw() -> void:
	if _vis_alpha <= 0.01:
		return
	var bob := sin(_t * bob_speed) * bob_amplitude
	var c := Vector2(0.0, bob)
	draw_set_transform(c, 0.0, Vector2(_vis_scale, _vis_scale))
	# Dış hale
	draw_circle(Vector2.ZERO, 14.0, Pal.g(Pal.NEON, 0.08 * _vis_alpha), true, -1.0, true)
	# Damla silueti (yukarı sivri, altı yuvarlak)
	var pts := PackedVector2Array([
		Vector2(0, -11),
		Vector2(7, -1),
		Vector2(8, 5),
		Vector2(4, 9),
		Vector2(0, 10),
		Vector2(-4, 9),
		Vector2(-8, 5),
		Vector2(-7, -1),
	])
	draw_colored_polygon(pts, Pal.g(Pal.BODY, _vis_alpha))
	var closed := pts.duplicate()
	closed.append(pts[0])
	draw_polyline(closed, Pal.g(Pal.NEON * 1.15, 0.9 * _vis_alpha), 1.5, true)
	# İç parlama
	draw_circle(Vector2(-2.2, 2.0), 2.0, Pal.g(Pal.NEON, 0.85 * _vis_alpha), true, -1.0, true)
	draw_set_transform(Vector2.ZERO)
