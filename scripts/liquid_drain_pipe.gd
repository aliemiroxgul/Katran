@tool
extends Area2D
class_name LiquidDrainPipe
## Dikey sıvı tahliye borusu. Yalnız SIVI (Form.LIQUID) formundaki oyuncunun girmesine izin verir
## ve oyuncuyu dar boru boyunca alt kata yumuşakça indirir.

signal pipe_entered(player: Creature)
signal pipe_exited(player: Creature)

@export_range(20.0, 64.0, 2.0) var pipe_width := 34.0:
	set(v):
		pipe_width = v
		_sync()
@export_range(40.0, 600.0, 4.0) var pipe_height := 160.0:
	set(v):
		pipe_height = v
		_sync()
@export_range(80.0, 600.0, 10.0) var travel_speed := 240.0
@export var exit_offset_y := 20.0
## Boru ağzını çevreleyen kapağın genişliği (zemindeki boşluk kadar). Katı beden ve kasa üstünde durur.
@export var cap_width := 80.0

var _col: CollisionShape2D
var _t := 0.0
var _busy := false
var _solid_near: Creature = null
var _riding: Creature = null
var _tw: Tween = null
var _ogret := false   # "Önce eri" yalnız ilk iki boruda

func _ready() -> void:
	collision_layer = 0
	collision_mask = 4
	_col = CollisionShape2D.new()
	_col.shape = RectangleShape2D.new()
	add_child(_col)
	if not Engine.is_editor_hint():
		# katman 2 (ızgara): katıyı taşır, sıvıyı geçirir
		var cap := StaticBody2D.new()
		cap.collision_layer = 2
		cap.collision_mask = 0
		var cs := CollisionShape2D.new()
		var rs := RectangleShape2D.new()
		rs.size = Vector2(cap_width, 8.0)
		cs.shape = rs
		cs.position = Vector2(0.0, 4.0)
		cap.add_child(cs)
		add_child(cap)
	body_entered.connect(_on_enter)
	body_exited.connect(_on_exit)
	_sync()

func _sync() -> void:
	if _col:
		(_col.shape as RectangleShape2D).size = Vector2(pipe_width + 10.0, 24.0)
		_col.position = Vector2(0.0, -6.0)
	queue_redraw()

func _process(delta: float) -> void:
	_t += delta
	if _busy and (not is_instance_valid(_riding) or not _riding.in_pipe):
		# oyuncu boru içindeyken geri döndü (R): taşımayı bırak
		if _tw:
			_tw.kill()
		_busy = false
		_riding = null
	if not Engine.is_editor_hint() and _solid_near and not _busy:
		if _solid_near.form == Creature.Form.LIQUID:
			var p := _solid_near
			_solid_near = null
			_transport(p)
	queue_redraw()

func _on_enter(b: Node) -> void:
	if Engine.is_editor_hint() or _busy or not (b is Creature):
		return
	var p := b as Creature
	if p.in_pipe:
		return
	if p.form == Creature.Form.LIQUID:
		_transport(p)
	else:
		_solid_near = p
		_ogret = Oyun.ogret_izin("boru", Oyun.ogret_kaynak(self))

func _on_exit(b: Node) -> void:
	if b == _solid_near:
		_solid_near = null

func _transport(p: Creature) -> void:
	_busy = true
	_riding = p
	p.in_pipe = true
	p.velocity = Vector2.ZERO
	p.liquid_left = maxf(p.liquid_left, p.liquid_duration)
	pipe_entered.emit(p)
	Ses.cal("inis_sivi", global_position, 2.0)

	var entry_pos := Vector2(global_position.x, global_position.y + 8.0)
	var exit_pos := Vector2(global_position.x, global_position.y + pipe_height + exit_offset_y)
	var drop_dur := maxf((exit_pos.y - entry_pos.y) / maxf(travel_speed, 40.0), 0.15)

	var tw := create_tween()
	_tw = tw
	tw.tween_property(p, "global_position", entry_pos, 0.12).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_property(p, "global_position", exit_pos, drop_dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.finished.connect(func():
		if is_instance_valid(p):
			p.in_pipe = false
			p.liquid_left = maxf(p.liquid_left, 1.5)
			p.reset_physics_interpolation()
			Ses.cal("inis_sivi", p.global_position)
			pipe_exited.emit(p)
		_busy = false
		_riding = null
	)

func _draw() -> void:
	var hw := pipe_width * 0.5
	# zemindeki boşluğu kapatan kapak ve altındaki dolgu
	draw_rect(Rect2(-cap_width * 0.5, 0.0, cap_width, 60.0), Pal.g(0.04))
	draw_rect(Rect2(-cap_width * 0.5, 0.0, cap_width, 8.0), Pal.g(0.17))
	draw_line(Vector2(-cap_width * 0.5, 0.5), Vector2(cap_width * 0.5, 0.5), Pal.g(0.5), 1.5, true)
	# İç karanlık kanal
	draw_rect(Rect2(-hw, 0.0, pipe_width, pipe_height), Pal.g(0.02))
	# Boru yan duvarları
	draw_rect(Rect2(-hw - 4.0, 0.0, 4.0, pipe_height), Pal.g(Pal.METAL))
	draw_rect(Rect2(hw, 0.0, 4.0, pipe_height), Pal.g(Pal.METAL))
	draw_line(Vector2(-hw - 1.0, 0.0), Vector2(-hw - 1.0, pipe_height), Pal.g(Pal.METAL_HI), 1.0, true)
	draw_line(Vector2(hw + 1.0, 0.0), Vector2(hw + 1.0, pipe_height), Pal.g(0.32), 1.0, true)
	# Üst ve alt flanşlar
	draw_rect(Rect2(-hw - 8.0, -5.0, pipe_width + 16.0, 6.0), Pal.g(0.24))
	draw_rect(Rect2(-hw - 8.0, pipe_height - 1.0, pipe_width + 16.0, 6.0), Pal.g(0.24))
	# Sıvı geçişi ipucu: üst ağızda hafif nabız atan neon çizgi
	var pulse := 0.55 + 0.25 * sin(_t * 2.4)
	draw_line(Vector2(-hw + 2.0, -5.0), Vector2(hw - 2.0, -5.0), Pal.g(pulse * 1.4), 1.5, true)
	if _solid_near and not _busy and _ogret:
		var font := Pal.font(600)
		draw_string_outline(font, Vector2(-90, -66), "Önce eri", HORIZONTAL_ALIGNMENT_CENTER, 180, 17, 5, Color(0, 0, 0, 0.85))
		draw_string(font, Vector2(-90, -66), "Önce eri", HORIZONTAL_ALIGNMENT_CENTER, 180, 17, Pal.g(1.35))
