extends Node
class_name MasterSealGate
## Bölüm 5'teki 3 mühürlü merkez kapı yöneticisi.
## 3 kol çekildikçe ObjectiveHUD'u günceller ve tümü açıldığında merkez kapıyı açar.

@export var seal_1_path: NodePath
@export var seal_2_path: NodePath
@export var seal_3_path: NodePath
@export var master_door_path: NodePath

var _seals: Array[bool] = [false, false, false]
var _opened := false

func _ready() -> void:
	_bind(seal_1_path, 0)
	_bind(seal_2_path, 1)
	_bind(seal_3_path, 2)

func _bind(path: NodePath, idx: int) -> void:
	if path.is_empty():
		return
	var n := get_node_or_null(path)
	if n and n.has_signal("state_changed"):
		n.state_changed.connect(func(active: bool):
			if active:
				_on_seal(idx)
		)

func _on_seal(idx: int) -> void:
	_seals[idx] = true
	var count := 0
	for s in _seals:
		if s:
			count += 1
	var hud := get_tree().get_first_node_in_group("hud")
	if count == 1 and hud and hud.has_method("set_objective"):
		hud.set_objective("GÖREV 2/4: Sağ kanattaki tahliye labirentinden geç (2/3 Mühür)")
	elif count == 2 and hud and hud.has_method("set_objective"):
		hud.set_objective("GÖREV 3/4: Üst bacadan buhar olup yükselerek son mührü kır (3/3 Mühür)")
	elif count >= 3 and not _opened:
		_opened = true
		if hud and hud.has_method("set_objective"):
			hud.set_objective("GÖREV 4/4: Merkez kapıdan geç ve son zıtlık sınavını tamamla")
		var d := get_node_or_null(master_door_path)
		if d and d.has_method("open"):
			d.open()
