extends Node
class_name Rol
## Röle: devre durumunu `set_power(bool)` bilen bir düğüme (lamba, bant, boru...) aktarır.

@export var girdi := PackedStringArray()
@export var veya := false
@export var ters := false
@export var hedef: NodePath

var _son := -1

func _physics_process(_d: float) -> void:
	var a := Devre.acik(self, girdi, veya) != ters
	if int(a) != _son:
		var n := get_node_or_null(hedef)
		if n:
			if _son < 0 and n is Lamp:
				n.off = not a
				n._flick_on = 1.0 if a else 0.0
			else:
				n.set_power(a)
		_son = int(a)
