extends Node2D
class_name Gozler
## Oyunun sonu: fener sönünce karanlık şehrin pencerelerinde birer birer gözler açılır.
## Söz yok; Katran yalnız değildir. Oyuncu kilitlenince (son şalter) başlar.

@export var alan := Rect2(-900, -460, 1800, 300)
@export var adet := 14
@export var gecikme := 1.4
@export var aralik := 0.22

var _p: Node
var _t := -1.0
var _g: Array[Dictionary] = []

func _ready() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 1907
	for i in adet:
		var yer := alan.position
		for deneme in 30:   # göz çiftleri üst üste binmesin
			yer = alan.position + Vector2(r.randf() * alan.size.x, r.randf() * alan.size.y)
			if _g.all(func(o): return o["p"].distance_to(yer) > 44.0):
				break
		_g.append({"p": yer,
			"s": r.randf_range(1.2, 1.9), "k": r.randf_range(2.5, 6.0), "f": r.randf() * 10.0})
	_g.sort_custom(func(a, b): return a["f"] < b["f"])

func _process(delta: float) -> void:
	if _p == null:
		_p = get_tree().get_first_node_in_group("player")
	if _t < 0.0:
		if _p and _p.get("kilitli"):
			_t = 0.0
		return
	_t += delta
	queue_redraw()

func _draw() -> void:
	if _t < 0.0:
		return
	for i in _g.size():
		var g: Dictionary = _g[i]
		var a := clampf((_t - gecikme - i * aralik) / 0.5, 0.0, 1.0)
		if a <= 0.0:
			continue
		var ac := 1.0   # göz kırpma: arada bir kısa kapanış
		var kt := fmod(_t + g["f"], g["k"])
		if kt < 0.12:
			ac = 0.15
		var c: Vector2 = g["p"]
		var s: float = g["s"]
		for dx in [-5.0 * s, 5.0 * s]:
			draw_set_transform(c + Vector2(dx, 0), 0.0, Vector2(1.0, 0.55 * ac))
			draw_circle(Vector2.ZERO, 2.2 * s, Pal.g(Pal.NEON, a), true, -1.0, true)
			draw_set_transform(Vector2.ZERO)
