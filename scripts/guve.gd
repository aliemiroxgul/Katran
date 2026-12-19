@tool
extends Node2D
class_name Guve
## Lambanın çevresinde dönen güveler: "normal" dünyanın kuralı. Işık onlar için hep iyidir,
## oyuncu Ak da olsa Katran da olsa güveler ışığa uçmaya devam eder.

@export var adet := 3
@export var yaricap := 34.0
## Işığı kapalı/sönük lamba (aynı pozisyonda) varsa güveler dağılır, uzaklaşır.
@export var lamba_path: NodePath
@export var boy := 30.0

var _t := 0.0
var _g: Array[Dictionary] = []
var _lamba: Node
var _ses_t := 0.3

func _ready() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = hash(name) + int(position.x)
	for i in adet:
		_g.append({"a": r.randf() * TAU, "w": r.randf_range(1.6, 2.8) * (1.0 if r.randf() < 0.6 else -1.0),
			"r": yaricap * r.randf_range(0.6, 1.25), "e": r.randf_range(0.35, 0.7), "f": r.randf() * 6.0,
			"oy": r.randf_range(-6.0, 6.0), "s": r.randf_range(0.8, 1.15)})
	if not lamba_path.is_empty():
		_lamba = get_node_or_null(lamba_path)

func _yanik() -> bool:
	if _lamba == null:
		return true
	if _lamba.has_method("lit"):
		return _lamba.lit()
	return true

func _process(delta: float) -> void:
	_t += delta
	var yanik := _yanik()
	for g in _g:
		g["a"] += g["w"] * delta * (1.0 + 0.4 * sin(_t * 3.1 + g["f"]))
		g["f"] += delta * 14.0
		# lamba sönükse yörünge açılır (dağılırlar), yanınca geri toplanırlar
		g["k"] = move_toward(g.get("k", 1.0), 1.0 if yanik else 3.2, delta * 1.2)
	if not Engine.is_editor_hint() and yanik and Pal.view_rect(self).grow(60.0).has_point(global_position):
		_ses_t -= delta
		if _ses_t <= 0.0:
			_ses_t = randf_range(0.15, 0.7)
			Ses.cal("guve", global_position + Vector2(randf_range(-yaricap, yaricap), 0), randf_range(-3.0, 0.0), 0.08)
	queue_redraw()

func _draw() -> void:
	for g in _g:
		var k: float = g.get("k", 1.0)
		var a: float = g["a"]
		var p := Vector2(cos(a) * g["r"] * k, sin(a * 1.7) * g["r"] * g["e"] * k + g["oy"])
		var sag := sin(a) * signf(g["w"]) < 0.0   # yörüngede hareket yönü
		var i := int(g["f"]) % 6
		var t := Pal.tex("kare/guve_%d" % i)
		var b: float = boy * g["s"]
		if t:
			var h := b * t.get_height() / t.get_width()
			draw_set_transform(p, sin(a * 2.0) * 0.25, Vector2(1.0 if sag else -1.0, 1.0))
			draw_texture_rect(t, Rect2(-b * 0.5, -h * 0.5, b, h), false, Pal.g(1.0, 0.95))
			draw_set_transform(Vector2.ZERO)
		else:
			var kan := absf(sin(g["f"] * 0.9)) * 5.0
			draw_line(p, p + Vector2(-4, -kan), Pal.g(0.5), 1.5, true)
			draw_line(p, p + Vector2(4, -kan), Pal.g(0.5), 1.5, true)
			Ciz.daire(self, p, 1.6, Pal.g(0.4))
