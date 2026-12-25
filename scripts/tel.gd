extends Node2D
class_name Tel
## Devre teli: kaynaktan hedefe duvardan giden hat. Kaynak devredeyken içinden ışık akar; oyuncu neyin
## neyi açtığını buradan okur.

@export var kaynak := ""
@export var yol := PackedVector2Array()

var _v := 0.0
var _t := 0.0

func _ready() -> void:
	z_index = 1

func _process(delta: float) -> void:
	var ters := kaynak.ends_with("!")
	var k := get_node_or_null(NodePath(kaynak.trim_suffix("!")))
	var on: bool = k != null and k.devrede() != ters
	var once := _v
	_v = move_toward(_v, 1.0 if on else 0.0, delta * 5.0)
	_t += delta
	if once != _v or _v > 0.0:
		queue_redraw()

func _draw() -> void:
	Ciz.egri(self, yol, Pal.g(0.0, 0.8), 6.0)
	Ciz.egri(self, yol, Pal.g(0.42 + 0.9 * _v), 2.4)
	for p in yol:
		Ciz.daire(self, p, 3.5, Pal.g(0.3 + 0.9 * _v))
	if _v > 0.0:
		var b := 0.0
		for i in yol.size() - 1:
			b += yol[i].distance_to(yol[i + 1])
		var d := fmod(_t * 130.0, 90.0)
		while d < b:
			var u := d
			for i in yol.size() - 1:
				var l := yol[i].distance_to(yol[i + 1])
				if u <= l:
					Ciz.daire(self, yol[i].lerp(yol[i + 1], u / l), 3.0, Pal.g(2.0, _v))
					break
				u -= l
			d += 90.0
