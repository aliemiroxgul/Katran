extends Node
class_name DynamicLightController
## Bir Lamp'a çalışırken yanıp sönme (vardiya) ve sallanma ekler. Lamp'ın alt düğümü olarak konur ya da
## target_lamp ile bağlanır. İşi lambanın kendi alanları yapar (cycle_*, swing_*): bu düğüm onları
## bulmaca ilerleyince açıp kapatır (TwoStagePuzzleManager).

@export var target_lamp: NodePath

@export_group("Yanıp sönme")
@export var is_blinking := false:
	set(v):
		is_blinking = v
		_uygula_vardiya()
@export_range(0.2, 20.0, 0.1) var on_duration := 2.5
@export_range(0.2, 20.0, 0.1) var off_duration := 2.0
@export var start_on := true

@export_group("Sallanma")
@export var is_swinging := false:
	set(v):
		is_swinging = v
		_uygula_sallanma()
@export_range(0.0, 85.0, 1.0) var swing_angle := 25.0
@export_range(0.1, 8.0, 0.1) var swing_speed := 1.4
@export var swing_phase := 0.0

var _lamp: Lamp = null
var _tw: Tween

func _ready() -> void:
	_lamp = (get_node_or_null(target_lamp) if not target_lamp.is_empty() else get_parent()) as Lamp
	_uygula_vardiya()
	if is_swinging and _lamp:
		_lamp.swing_speed = swing_speed
		_lamp.swing_phase = swing_phase
		_lamp.swing_deg = swing_angle

func _uygula_vardiya() -> void:
	if _lamp == null:
		return
	_lamp.cycle_on = on_duration if is_blinking else 0.0
	_lamp.cycle_off = off_duration
	_lamp.cycle_phase = 0.0 if start_on else on_duration
	if not is_blinking and not _lamp.off:
		_lamp._flick_on = 1.0

## Sallanma birden zıplamasın: genlik yavaşça büyür / küçülür.
func _uygula_sallanma() -> void:
	if _lamp == null or not is_inside_tree():
		return
	if _tw:
		_tw.kill()
	_lamp.swing_speed = swing_speed
	_lamp.swing_phase = swing_phase
	_tw = create_tween()
	_tw.tween_property(_lamp, "swing_deg", swing_angle if is_swinging else 0.0, 1.6).set_trans(Tween.TRANS_SINE)

func set_light_active(active: bool) -> void:
	if _lamp:
		_lamp.set_power(active)

func set_blinking(enabled: bool) -> void:
	is_blinking = enabled

func set_swinging(enabled: bool) -> void:
	is_swinging = enabled
