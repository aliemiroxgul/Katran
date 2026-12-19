extends Node
class_name DynamicLightController
## Mevcut Lamp düğümüne yanıp sönme (blinking) ve sallanma (swinging) modları ekler.
## Lamp'ın alt düğümü olarak eklenebilir veya target_lamp ile herhangi bir Lamp'a bağlanabilir.

signal light_toggled(is_on: bool)

@export var target_lamp: NodePath

@export_group("Blinking Mode")
@export var is_blinking := false:
	set(v):
		is_blinking = v
		_sync_blink_state()
@export_range(0.2, 20.0, 0.1) var on_duration := 2.5
@export_range(0.2, 20.0, 0.1) var off_duration := 2.0
@export_range(0.0, 2.0, 0.05) var warning_duration := 0.5
@export var start_on := true

@export_group("Swinging Mode")
@export var is_swinging := false:
	set(v):
		is_swinging = v
		_apply_swing()
@export_range(0.0, 85.0, 1.0) var swing_angle := 25.0:
	set(v):
		swing_angle = v
		_apply_swing()
@export_range(0.1, 8.0, 0.1) var swing_speed := 1.4:
	set(v):
		swing_speed = v
		_apply_swing()
@export var swing_phase := 0.0:
	set(v):
		swing_phase = v
		_apply_swing()

var _lamp: Lamp = null
var _manual_enabled := true
var _phase_on := true
var _timer := 0.0
var _base_swing_deg := 0.0
var _base_swing_speed := 1.0
var _base_swing_phase := 0.0
var _saved_base := false

func _ready() -> void:
	_resolve_lamp()
	_phase_on = start_on
	_timer = on_duration if start_on else off_duration
	_apply_swing()
	_sync_blink_state()

func _resolve_lamp() -> void:
	if _lamp != null:
		return
	if not target_lamp.is_empty():
		_lamp = get_node_or_null(target_lamp) as Lamp
	elif get_parent() is Lamp:
		_lamp = get_parent() as Lamp
	if _lamp and not _saved_base:
		_base_swing_deg = _lamp.swing_deg
		_base_swing_speed = _lamp.swing_speed
		_base_swing_phase = _lamp.swing_phase
		_saved_base = true

func _apply_swing() -> void:
	if not is_inside_tree():
		return
	_resolve_lamp()
	if _lamp == null:
		return
	if is_swinging:
		_lamp.swing_deg = swing_angle
		_lamp.swing_speed = swing_speed
		_lamp.swing_phase = swing_phase
	elif _saved_base:
		_lamp.swing_deg = _base_swing_deg
		_lamp.swing_speed = _base_swing_speed
		_lamp.swing_phase = _base_swing_phase

func _sync_blink_state() -> void:
	if not is_inside_tree():
		return
	_resolve_lamp()
	if _lamp == null:
		return
	if not _manual_enabled:
		_lamp.external_enabled = false
		_lamp.external_flick = 0.0
		return
	if not is_blinking:
		_lamp.external_enabled = true
		_lamp.external_flick = 1.0
		return
	_lamp.external_enabled = _phase_on
	_lamp.external_flick = 1.0 if _phase_on else 0.0

func _physics_process(delta: float) -> void:
	if _lamp == null:
		_resolve_lamp()
		if _lamp == null:
			return
	if not _manual_enabled:
		_lamp.external_enabled = false
		_lamp.external_flick = 0.0
		return
	if not is_blinking:
		return

	_timer -= delta
	if _phase_on:
		_lamp.external_enabled = true
		_lamp.external_flick = 1.0
		if _timer <= 0.0:
			_phase_on = false
			_timer = off_duration
			_lamp.external_enabled = false
			_lamp.external_flick = 0.0
			light_toggled.emit(false)
			Sfx.play_at("lamba", _lamp.global_position, -22.0, 0.85, 0.95, 100)
	else:
		_lamp.external_enabled = false
		var warn := minf(warning_duration, off_duration)
		if warn > 0.0 and _timer <= warn:
			# Açılmadan 0.5 sn önce hızlı titreme uyarısı (henüz eritmez)
			var pulse := 0.5 + 0.5 * sin(_timer * 48.0)
			_lamp.external_flick = 0.1 + 0.75 * pulse
		else:
			_lamp.external_flick = 0.0
		if _timer <= 0.0:
			_phase_on = true
			_timer = on_duration
			_lamp.external_enabled = true
			_lamp.external_flick = 1.0
			light_toggled.emit(true)
			Sfx.play_at("lamba", _lamp.global_position, -18.0, 0.98, 1.08, 100)

func set_light_active(active: bool) -> void:
	_manual_enabled = active
	_sync_blink_state()
	light_toggled.emit(active and (not is_blinking or _phase_on))

func toggle_light() -> void:
	set_light_active(not _manual_enabled)

func set_blinking(enabled: bool) -> void:
	is_blinking = enabled

func set_swinging(enabled: bool) -> void:
	is_swinging = enabled
