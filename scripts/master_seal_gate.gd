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
	# mühürler istenen sırayla kırılabilir: kalan ilk mührün yolunu göster
	var yollar := ["Sol kanatta gölgeye sığınarak mühür kolunu çek", "Sağ kanatta borudan sız, mühür kolunu çek", "Ortadaki buharla bacadan yüksel, mühür kolunu çek"]
	if count < 3 and hud and hud.has_method("set_objective"):
		hud.set_objective("%s  ·  %d/3 mühür" % [yollar[_seals.find(false)], count])
		Hud.uyar("MÜHÜR KIRILDI  ·  %d KALDI" % (3 - count), 1.8)
	elif count >= 3 and not _opened:
		_opened = true
		if hud and hud.has_method("set_objective"):
			hud.set_objective("Merkez kapı açıldı: sağa geç ve seçimini yap")
		Hud.uyar("MERKEZ KAPI AÇILDI", 2.2)
		var d := get_node_or_null(master_door_path)
		if d and d.has_method("open"):
			d.open()
