extends Node2D
class_name SteamVent
## Izgaradan / logardan yükselen ılık buhar. Yumuşak, büyüyerek sönen bulutçuklar;
## lamba ışığına girince aydınlanır.

@export var width := 60.0
@export var rate := 7.0
@export var rise := 38.0
@export var wind := 10.0
@export var life := 3.2
@export_range(0.0, 1.0) var strength := 0.6

var _puffs: Array[Dictionary] = []
var _t := 0.0
var _lamps: Array = []

func _process(delta: float) -> void:
	_t += delta
	# nefes alır gibi dalgalanan çıkış
	var r := rate * (0.8 + 0.4 * sin(_t * 0.7) * sin(_t * 0.23 + 1.0))
	if randf() < r * delta:
		_puffs.append({"p": Vector2(randf_range(-0.5, 0.5) * width, -2.0), "v": Vector2(randf_range(-6, 6), -rise * randf_range(0.7, 1.2)),
			"t": 0.0, "r": randf_range(5.0, 10.0), "ph": randf() * TAU})
	for p in _puffs:
		p["t"] = p["t"] + delta
		var k: float = p["t"] / life
		p["v"] = p["v"] * (1.0 - 0.25 * delta) + Vector2(wind * delta + sin(_t * 1.3 + p["ph"]) * 9.0 * delta, 0)
		p["p"] = p["p"] + p["v"] * delta
		p["k"] = k
	_puffs = _puffs.filter(func(p): return p["t"] < life)
	# ekran dışındaysa ışık hesabı ve çizim yok
	var view := Pal.view_rect(self)
	if not Rect2(global_position - Vector2(width + 80.0, 200.0), Vector2(width * 2.0 + 160.0, 210.0)).intersects(view):
		return
	_lamps = Rain.lamp_data(get_tree(), view)
	queue_redraw()

func _draw() -> void:
	var lx := Rain.light_at(global_position + Vector2(0, -60), _lamps) if not _lamps.is_empty() else 0.0
	for p in _puffs:
		var k: float = p.get("k", 0.0)
		var rad: float = p["r"] * (1.0 + k * 3.2)
		var a := strength * 0.09 * sin(PI * minf(k * 1.4, 1.0)) * (1.0 - k)
		var lit := lx
		var c := Pal.g(0.55 + lit * 0.8, a * (1.0 + lit * 1.5))
		draw_circle(p["p"], rad, c, true, -1.0, false)
		draw_circle(p["p"] + Vector2(rad * 0.35, -rad * 0.2), rad * 0.6, c, true, -1.0, false)
