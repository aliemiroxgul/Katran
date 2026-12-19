@tool
extends Area2D
class_name Lever
## Duvar kolu. Yalnız katı beden çekebilir (sıvının eli yok).

signal state_changed(active: bool)

@export var door_path: NodePath

var pulled := false
var _player: Creature = null
var _angle := -0.65

func _ready() -> void:
	collision_layer = 0
	collision_mask = 4
	var cs := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = 48.0
	cs.shape = c
	cs.position = Vector2(0, -22)
	add_child(cs)
	body_entered.connect(_on_enter)
	body_exited.connect(_on_exit)

func _on_enter(b: Node) -> void:
	if b is Creature:
		_player = b

func _on_exit(b: Node) -> void:
	if b == _player:
		_player = null

func _process(_delta: float) -> void:
	if Engine.is_editor_hint():
		return
	if _player and not pulled and Input.is_action_just_pressed("interact") and _player.form == Creature.Form.SOLID:
		pulled = true
		_player.facing = signf(global_position.x - _player.global_position.x) if absf(global_position.x - _player.global_position.x) > 2.0 else _player.facing
		_player.play_pull()
		Sfx.play("kol", -8.0, 0.95, 1.05)
		create_tween().tween_property(self, "_angle", 0.65, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		var d := get_node_or_null(door_path)
		if d and d.has_method("open"):
			d.open()
		elif d and d.has_method("activate"):
			d.activate()
		state_changed.emit(true)
	queue_redraw()

func _draw() -> void:
	var t := Pal.tex("kare/kol_asagi" if pulled else "kare/kol_yukari")
	if t:
		var h := 50.0
		var w := h * t.get_width() / t.get_height()
		draw_texture_rect(t, Rect2(-w * 0.5, -h - 6, w, h), false)
		if pulled:
			draw_circle(Vector2(0, -h - 14), 2.5, Pal.g(Pal.NEON * 1.2), true, -1.0, true)
		_draw_hint()
		return
	draw_rect(Rect2(-14, -10, 28, 10), Pal.g(0.22))
	draw_rect(Rect2(-14, -10, 28, 10), Pal.g(0.4), false, 1.5, true)
	var pivot := Vector2(0, -10)
	var tip := pivot + Vector2.from_angle(-PI * 0.5 + _angle) * 30.0
	draw_line(pivot, tip, Pal.g(0.55), 3.0, true)
	draw_circle(pivot, 4.0, Pal.g(0.35), true, -1.0, true)
	draw_circle(tip, 4.5, Pal.g(Pal.NEON if pulled else 0.8), true, -1.0, true)
	_draw_hint()

func _draw_hint() -> void:
	if _player and not pulled:
		var font := ThemeDB.fallback_font
		var txt := "[E]" if _player.form == Creature.Form.SOLID else "katılaşmalısın"
		draw_string(font, Vector2(-60, -62), txt, HORIZONTAL_ALIGNMENT_CENTER, 120, 14, Pal.g(0.9))
