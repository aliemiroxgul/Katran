extends Node2D
class_name Rain
## Yağmur. Damlalar GPU'da çizilir (shaders/rain.gdshader): CPU'da damla döngüsü yok.
## Burada sadece görünen alanın dikdörtgeni, lamba verisi, zemine sıçramalar ve
## su birikintileri (lamba yansıması + halkalar) var. Düğüm dünya orijininde durmalı.

## Yağmurun yağdığı dünya dikdörtgeni (altı zemin).
@export var area := Rect2(-440, -1000, 3380, 1000)
@export var ground_y := 0.0
@export_range(0.0, 1.0) var density := 0.35
## Sütun genişliği (piksel): küçüldükçe yağmur sıklaşır.
@export var column := 10.0
@export var speed := 1300.0
## Yatay sürüklenme (her 1 piksel düşüşte x).
@export var wind := 0.16
@export var streak := 20.0
@export var shade := 0.45
@export_range(0.0, 1.0) var alpha := 0.22
@export var width := 1.0
## Zemine düşen damlaların sıçraması (saniyede, 1000 piksel zemin başına).
@export var splash_rate := 70.0
@export var splashes := true
@export var lamp_lit := true
## Su birikintileri: (orta x, genişlik).
@export var puddles := PackedVector2Array()

var _splash: Array[Dictionary] = []
var _ripples: Array[Dictionary] = []
var _view := Rect2()
var _region := Rect2()
var _lamps: Array = []
var _pud: Node2D
var _mat: ShaderMaterial
var _t := 0.0
var _la := PackedVector4Array()
var _lb := PackedVector4Array()

func _ready() -> void:
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://shaders/rain.gdshader")
	material = _mat
	_mat.set_shader_parameter("speed", speed)
	_mat.set_shader_parameter("wind", wind)
	_mat.set_shader_parameter("streak", streak)
	_mat.set_shader_parameter("col_w", column)
	_mat.set_shader_parameter("density", density)
	_mat.set_shader_parameter("shade", shade)
	_mat.set_shader_parameter("alpha", alpha)
	_mat.set_shader_parameter("line_w", width)
	_la.resize(8)
	_lb.resize(8)
	# sıçramalar ve birikintiler ayrı düğümde: yağmur shader'ı onlara uygulanmasın
	_pud = Node2D.new()
	_pud.z_index = -2
	add_child(_pud)
	_pud.draw.connect(_draw_ground)

func _light_at(p: Vector2) -> float:
	return light_at(p, _lamps)

## Görünen alana ışığı düşen yanık lambaların verisi: [konum, açı, yarım açıklık, boy, parlaklık].
## Karede bir kez hazırlanır; light_at bunu okur (her noktada lamba düğümüne gitmez).
static func lamp_data(tree: SceneTree, view: Rect2) -> Array:
	var out := []
	for l in tree.get_nodes_in_group("lamps"):
		var g: float = l.glow_level()
		if g < 0.01:
			continue
		var ln: float = l.length
		var gp: Vector2 = l.global_position
		if not Rect2(gp - Vector2(ln, ln), Vector2(ln, ln) * 2.0).intersects(view):
			continue
		out.append([gp, l.current_angle(), deg_to_rad(l.spread_deg) * 0.5, ln, g])
	return out

## Bir noktaya düşen toplam lamba ışığı (gölge hesabı yok, yaklaşık). Diğer efektler de kullanır.
static func light_at(p: Vector2, data: Array) -> float:
	var s := 0.0
	for d in data:
		var dv: Vector2 = p - d[0]
		var ln: float = d[3]
		var dsq := dv.length_squared()
		if dsq > ln * ln or dsq < 1.0:
			continue
		var half: float = d[2]
		var da := absf(wrapf(dv.angle() - d[1], -PI, PI))
		if da > half:
			continue
		s += d[4] * (1.0 - sqrt(dsq) / ln) * smoothstep(half, half * 0.6, da)
	return s

func _process(delta: float) -> void:
	_t += delta
	_view = Pal.view_rect(self).grow(40.0)
	_region = _view.intersection(area)
	var active := _region.has_area()
	_lamps = lamp_data(get_tree(), _view) if lamp_lit and active else []
	if active:
		var n := mini(_lamps.size(), 8)
		for i in n:
			var d: Array = _lamps[i]
			_la[i] = Vector4(d[0].x, d[0].y, d[1], d[2])
			_lb[i] = Vector4(d[3], d[4], 0.0, 0.0)
		_mat.set_shader_parameter("lamp_n", n)
		_mat.set_shader_parameter("lamps_a", _la)
		_mat.set_shader_parameter("lamps_b", _lb)
		_mat.set_shader_parameter("flash", City.parlak())
		# zemin görünüyorsa rastgele noktalara sıçrama
		var gx0 := maxf(_view.position.x, area.position.x)
		var gx1 := minf(_view.end.x, area.end.x)
		if splashes and gx1 > gx0 and _view.has_point(Vector2(gx0, ground_y)):
			var want := splash_rate * (gx1 - gx0) / 1000.0 * delta
			while want > 0.0:
				if randf() < want and _splash.size() < 90:
					_splash.append({"p": Vector2(randf_range(gx0, gx1), ground_y), "t": 0.0, "s": randf_range(0.7, 1.3)})
				want -= 1.0
	for s in _splash:
		s["t"] = s["t"] + delta
	if not _splash.is_empty() and _splash[0]["t"] >= 0.28:
		_splash = _splash.filter(func(s): return s["t"] < 0.28)
	# birikintilere düşen damlalar halka yapar
	for pd in puddles:
		var px := pd.x
		if px + pd.y * 0.5 < _view.position.x or px - pd.y * 0.5 > _view.end.x:
			continue
		if randf() < delta * pd.y * 0.09:
			_ripples.append({"p": Vector2(px + randf_range(-0.42, 0.42) * pd.y, ground_y - 1.0), "t": 0.0, "w": pd.y})
	for r in _ripples:
		r["t"] = r["t"] + delta
	if not _ripples.is_empty() and _ripples[0]["t"] >= 0.7:
		_ripples = _ripples.filter(func(r): return r["t"] < 0.7)
	if active:
		queue_redraw()
	if active or not _splash.is_empty() or not _ripples.is_empty():
		_pud.queue_redraw()

func _draw() -> void:
	if _region.has_area():
		draw_rect(_region, Color.WHITE)

func _draw_ground() -> void:
	for pd in puddles:
		var c := Vector2(pd.x, ground_y + 1.0)
		var w := pd.y
		if c.x + w < _view.position.x or c.x - w > _view.end.x:
			continue
		var lit := _light_at(c + Vector2(0, -6)) if lamp_lit else 0.0
		var refl := lit + City.parlak() * 0.5
		_pud.draw_set_transform(c, 0.0, Vector2(1.0, 0.09))
		_pud.draw_circle(Vector2.ZERO, w * 0.5, Pal.g(0.015, 0.75), true, -1.0, true)
		# ıslak yüzeyde lambanın yansıması: ortada parlak, kenara doğru sönen leke
		if refl > 0.01:
			for k in 4:
				_pud.draw_circle(Vector2(sin(_t * 0.7 + pd.x) * 2.0, 0), w * (0.42 - k * 0.09), Pal.g(1.0, 0.07 * refl), true, -1.0, false)
		_pud.draw_arc(Vector2.ZERO, w * 0.5, PI * 1.05, PI * 1.95, 24, Pal.g(0.35 + refl * 0.6, 0.35), 1.2 / 0.09 * 0.12, true)
		_pud.draw_set_transform(Vector2.ZERO)
	for r in _ripples:
		var k: float = r["t"] / 0.7
		var p: Vector2 = r["p"]
		var lit := _light_at(p + Vector2(0, -6)) if lamp_lit else 0.0
		_pud.draw_set_transform(p, 0.0, Vector2(1.0, 0.18))
		_pud.draw_arc(Vector2.ZERO, 2.0 + k * 13.0, 0.0, TAU, 18, Pal.g(0.45 + lit * 1.1, (1.0 - k) * 0.5), 1.0 / 0.18 * 0.2, true)
		_pud.draw_set_transform(Vector2.ZERO)
	for s in _splash:
		var k: float = s["t"] / 0.28
		var p: Vector2 = s["p"]
		var sc: float = s["s"]
		var a := (1.0 - k) * 0.45
		var lit := _light_at(p + Vector2(0, -4)) if lamp_lit else 0.0
		var c := Pal.g(0.5 + lit * 1.2, a)
		var h := sin(k * PI) * 5.0 * sc
		_pud.draw_line(p, p + Vector2(-3.0 * k * sc - 1.0, -h), c, 1.0, true)
		_pud.draw_line(p, p + Vector2(3.0 * k * sc + 1.0, -h), c, 1.0, true)
		_pud.draw_set_transform(p, 0.0, Vector2(1.0, 0.25))
		_pud.draw_arc(Vector2.ZERO, 2.0 + k * 6.0 * sc, PI, TAU, 10, Pal.g(0.5 + lit, a * 0.7), 1.0, true)
		_pud.draw_set_transform(Vector2.ZERO)
