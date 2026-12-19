extends Node2D
class_name Martilar
## Fenerin etrafında süzülen martılar: geniş elipslerde döner, arada kanat çırpar, çoğu zaman süzülür.
## Fenerin ışığı üstlerinden geçince bir an parlarlar. Düğüm halkaların merkezinde durur.

@export var count := 6
@export var radius := Vector2(420, 120)
@export var light_path: NodePath

var _m: Array[Dictionary] = []
var _t := 0.0
var _isik: Lamp

func _ready() -> void:
	z_index = -2
	for i in count:
		_m.append({
			"a": randf() * TAU, "hiz": randf_range(0.16, 0.3) * (1.0 if i % 3 != 0 else -1.0),
			"r": Vector2(radius.x * randf_range(0.5, 1.0), radius.y * randf_range(0.5, 1.2)),
			"y": randf_range(-80, 80), "cirp": 0.0, "sonraki": randf_range(0.5, 4.0), "kanat": 0.0,
			"s": randf_range(0.8, 1.2),
		})
	_isik = get_node_or_null(light_path) as Lamp

func _process(delta: float) -> void:
	_t += delta
	for m in _m:
		m["a"] = m["a"] + m["hiz"] * delta
		m["sonraki"] = m["sonraki"] - delta
		if m["sonraki"] <= 0.0:
			m["cirp"] = randf_range(0.6, 1.4)   # bir süre kanat çırpar
			m["sonraki"] = randf_range(3.0, 7.0)
		m["cirp"] = maxf(0.0, m["cirp"] - delta)
		m["kanat"] = m["kanat"] + delta * (14.0 if m["cirp"] > 0.0 else 1.6)
	if Rect2(global_position - radius * 1.5, radius * 3.0).intersects(Pal.view_rect(self)):
		queue_redraw()

func _konum(m: Dictionary) -> Vector2:
	var a: float = m["a"]
	var r: Vector2 = m["r"]
	return Vector2(cos(a) * r.x, sin(a) * r.y + m["y"] + sin(_t * 0.7 + a * 3.0) * 10.0)

func _draw() -> void:
	var isik_aci := 0.0
	var isik_var := false
	if _isik and is_instance_valid(_isik) and _isik.lit():
		isik_aci = _isik.current_angle()
		isik_var = true
	for m in _m:
		var p := _konum(m)
		var yon := signf(-sin(m["a"]) * m["hiz"])   # hareket yönü (sağ/sol)
		var kan: float = m["kanat"]
		# süzülürken kanatlar hafif yukarı, çırparken aşağı-yukarı
		var k := sin(kan) * (0.9 if m["cirp"] > 0.0 else 0.25) + 0.25
		var sc: float = m["s"] * (0.75 + 0.25 * (sin(m["a"]) * 0.5 + 0.5))   # uzaktaki daha küçük
		var parla := 0.0
		if isik_var:
			var d := global_position + p - _isik.global_position
			var fark := absf(wrapf(d.angle() - isik_aci, -PI, PI))
			parla = clampf(1.0 - fark / 0.12, 0.0, 1.0)
		var renk := Pal.g(0.06 + 1.4 * parla)
		draw_set_transform(p, 0.0, Vector2(yon, 1.0) * sc)
		var sol := PackedVector2Array([Vector2(0, 0), Vector2(-7, -6.0 * k - 1.0), Vector2(-15, -2.0 * k + 1.0)])
		var sag := PackedVector2Array([Vector2(0, 0), Vector2(7, -6.0 * k - 1.0), Vector2(15, -2.0 * k + 1.0)])
		draw_polyline(sol, renk, 1.6, true)
		draw_polyline(sag, renk, 1.6, true)
		draw_circle(Vector2(1.5, 0.5), 1.6, renk, true, -1.0, true)
		draw_set_transform(Vector2.ZERO)
