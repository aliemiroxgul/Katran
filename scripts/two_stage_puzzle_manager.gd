extends Node
class_name TwoStagePuzzleManager
## İki aşamalı bulmaca yöneticisi (ör. 2 kol veya 1 kol + 1 basınç plakası).
## İlk giriş tetiklendiğinde dönüş yolundaki lambaları değiştirebilir (on_first_stage_triggered);
## iki giriş de aktif olduğunda hedef çıkış kapısını açar.

signal on_first_stage_triggered
signal on_second_stage_triggered
signal stage_progress_changed(active_count: int, required_count: int)

@export_group("Puzzle Inputs & Door")
@export var input_1_path: NodePath
@export var input_2_path: NodePath
@export var target_door_path: NodePath
## true ise iki girişin aynı anda aktif olması gerekir (ör. kol + üzerinde durulan plaka).
## false ise bir kez aktifleşen her iki giriş de sayılır.
@export var require_simultaneous := true

@export_group("Return Path Light Hooks (First Stage)")
## İlk aşama tetiklendiğinde açılacak Lamp veya DynamicLightController düğümleri.
@export var lights_to_turn_on: Array[NodePath] = []
## İlk aşama tetiklendiğinde kapatılacak Lamp veya DynamicLightController düğümleri.
@export var lights_to_turn_off: Array[NodePath] = []
## İlk aşama tetiklendiğinde yanıp sönmeye (is_blinking) başlayacak DynamicLightController düğümleri.
@export var controllers_to_blink: Array[NodePath] = []
## İlk aşama tetiklendiğinde sallanmaya (is_swinging) başlayacak DynamicLightController düğümleri.
@export var controllers_to_swing: Array[NodePath] = []

var _input_states: Array[bool] = [false, false]
var _ever_triggered: Array[bool] = [false, false]
var _first_stage_done := false
var _second_stage_done := false

## Kontrol noktası kaydı: çözülmüş bulmaca çözülmüş kalır.
func kayitta_mi() -> bool:
	return _second_stage_done

func kayittan() -> void:
	if not _first_stage_done:
		_first_stage_done = true
		_trigger_first_stage()
	if not _second_stage_done:
		_second_stage_done = true
		_trigger_second_stage()

func _ready() -> void:
	add_to_group("kalici")
	_bind_input(input_1_path, 0)
	_bind_input(input_2_path, 1)

func _bind_input(path: NodePath, idx: int) -> void:
	if path.is_empty():
		return
	var node := get_node_or_null(path)
	if node == null:
		push_warning("TwoStagePuzzleManager: Girdi bulunamadı -> %s" % str(path))
		return
	if node.has_signal("state_changed"):
		node.state_changed.connect(func(active: bool): _on_input_changed(idx, active))
	elif node.has_signal("pressed") and node.has_signal("released"):
		node.pressed.connect(func(): _on_input_changed(idx, true))
		node.released.connect(func(): _on_input_changed(idx, false))

func _on_input_changed(idx: int, active: bool) -> void:
	_input_states[idx] = active
	if active:
		_ever_triggered[idx] = true

	var count := 0
	for i in 2:
		var ok := _input_states[i] if require_simultaneous else _ever_triggered[i]
		if ok:
			count += 1
	stage_progress_changed.emit(count, 2)

	if count >= 1 and not _first_stage_done:
		_first_stage_done = true
		_trigger_first_stage()

	if count >= 2 and not _second_stage_done:
		_second_stage_done = true
		_trigger_second_stage()

func _trigger_first_stage() -> void:
	for p in lights_to_turn_on:
		_set_light_state(p, true)
	for p in lights_to_turn_off:
		_set_light_state(p, false)
	for p in controllers_to_blink:
		var ctrl := get_node_or_null(p)
		if ctrl and ctrl.has_method("set_blinking"):
			ctrl.set_blinking(true)
	for p in controllers_to_swing:
		var ctrl := get_node_or_null(p)
		if ctrl and ctrl.has_method("set_swinging"):
			ctrl.set_swinging(true)
	on_first_stage_triggered.emit()

func _trigger_second_stage() -> void:
	if not target_door_path.is_empty():
		var door := get_node_or_null(target_door_path)
		if door and door.has_method("open"):
			door.open()
	on_second_stage_triggered.emit()

func _set_light_state(path: NodePath, active: bool) -> void:
	if path.is_empty():
		return
	var node := get_node_or_null(path)
	if node == null:
		return
	if node.has_method("set_light_active"):
		node.set_light_active(active)
	elif node is Lamp:
		node.set_power(active)
