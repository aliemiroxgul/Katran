@tool
extends Node2D
class_name City
## Prosedürel şehir silüeti (paralaks katmanı). Pencereler gri, birkaçı HDR parlar.

@export var seed_value := 7
@export var x_from := -800.0
@export var x_to := 3200.0
@export var h_min := 140.0
@export var h_max := 340.0
@export_range(0.0, 0.3) var shade := 0.08
@export_range(0.0, 1.0) var lit_chance := 0.12
@export var windows := true
## Pencerelerin inebileceği en alt y (altı görünen sahnelerde yukarı çek: iskele).
@export var window_bottom := -40.0
@export var sky := false
@export var moon := Vector2.ZERO
## Boyalı şehir dokusu kullanılsın mı (yoksa prosedürel kutular çizilir).
@export var painted := false
## Boyalı şehrin dokusu (ana menü, oyun bitince renkli olanını takar).
@export var doku := "doku/sehir"
@export var painted_height := 620.0
@export_range(0.0, 1.0) var painted_shade := 1.0
## Boyalı şehrin alt kısmının bu oranı karanlığa karışır (altı görünen sahneler: çatılar).
@export_range(0.0, 1.0) var painted_fade := 0.0
## Bu katman şimşeği üretir (sahnede tek bir City'de açık olmalı).
@export var lightning := false
## Şimşek çakınca bu katman aydınlansın mı.
@export var react_to_lightning := false
## Şimşek aralığı (sn) ve ilk çakma. Fırtına bölümünde sık, sokakta seyrek.
@export var strike_min := 10.0
@export var strike_max := 24.0
@export var first_strike := 6.0
## Çakmadan önce uzakta gürleyen uyarı süresi (sn): gök hafifçe kıpırdar, yer titrer.
@export var warn_time := 0.0
## Çatılardaki uçak ikaz lambaları yavaşça yanıp söner.
@export var beacons := false

## 0..1: o anki şimşek parlaklığı. Yağmur, sis, su birikintileri okur.
static var flash := 0.0
## Ayarlar: ışık çakmaları azaltılsın mı (ışığa duyarlı oyuncular için). Yalnız görüntüyü etkiler.
static var az_cakma := false

## Çizimde kullanılacak şimşek parlaklığı (oyun mantığı `flash`ı okur).
static func parlak() -> float:
	return flash * (0.18 if az_cakma else 1.0)

## 0..1: yaklaşan şimşeğin uyarısı (warn_time > 0 ise). Storm ve HUD okur.
static var warn := 0.0
## Her çakmada bir artar: fırtına bir çakmayı bir kez uygular.
static var strike_id := 0

var _t := 0.0
var _next_strike := 6.0
var _pulses: Array[Vector2] = []   # (başlangıç zamanı, tepe)
var _drawn_flash := 0.0
var _sky_flash := 0.0
# Binalar bir kez çizilir; her kare değişen gökyüzü (şimşek) ve ikaz lambaları ayrı küçük katmanlarda.
var _sky_node: Node2D
var _beacon_node: Node2D
var _beacon_pts := PackedVector2Array()

func _ready() -> void:
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	if lightning and not Engine.is_editor_hint():
		flash = 0.0
		warn = 0.0
		_next_strike = first_strike
	if sky or moon != Vector2.ZERO:
		_sky_node = Node2D.new()
		_sky_node.z_index = -1
		add_child(_sky_node)
		_sky_node.draw.connect(_draw_sky)
	if beacons:
		_beacon_node = Node2D.new()
		add_child(_beacon_node)
		_beacon_node.draw.connect(_draw_beacons)

func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_t += delta
	if lightning:
		_next_strike -= delta
		warn = 0.0
		var rumble := 0.0
		if warn_time > 0.0 and _next_strike < warn_time:
			warn = 1.0 - _next_strike / warn_time
			Pal.add_shake(0.4 + 0.8 * warn)
			# bulutların içinde uzak, sönük çakmalar
			if randf() < delta * 7.0:
				rumble = randf_range(0.06, 0.16) * warn
		if _next_strike <= 0.0:
			_next_strike = randf_range(strike_min, strike_max)
			strike_id += 1
			warn = 0.0
			Pal.add_shake(2.6)
			_pulses.clear()
			var t0 := _t
			for i in randi_range(2, 4):
				_pulses.append(Vector2(t0, randf_range(0.45, 1.0) if i > 0 else 1.0))
				t0 += randf_range(0.06, 0.22)
		var f := 0.0
		for p in _pulses:
			if _t >= p.x:
				f = maxf(f, p.y * exp(-(_t - p.x) * 8.0))
		if rumble > 0.0:
			_pulses.append(Vector2(_t, rumble))
		flash = f
	if _beacon_node:
		_beacon_node.queue_redraw()
	if _sky_node and (flash > 0.002 or _sky_flash > 0.0):
		_sky_node.queue_redraw()
	if react_to_lightning and painted and (flash > 0.002 or _drawn_flash > 0.0):
		queue_redraw()

func _draw_sky() -> void:
	var fl := parlak() if not Engine.is_editor_hint() else 0.0
	_sky_flash = fl
	if sky:
		var r := Rect2(x_from, -1400, x_to - x_from, 1400)
		_sky_node.draw_polygon(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]),
			PackedColorArray([Pal.g(fl * 0.12), Pal.g(fl * 0.12), Pal.g(0.065 + fl * 0.3), Pal.g(0.065 + fl * 0.3)]))
	if moon != Vector2.ZERO:
		for k in 5:
			Ciz.daire(_sky_node, moon, 90.0 - k * 16.0, Pal.g(1.0, 0.025))
		var mt := Pal.tex("kare/ay")
		if mt:
			_sky_node.draw_texture_rect(mt, Rect2(moon - mt.get_size() * 0.9, mt.get_size() * 1.8), false, Pal.g(1.4))
		else:
			Ciz.daire(_sky_node, moon, 26.0, Pal.g(1.25))

func _draw_beacons() -> void:
	for p in _beacon_pts:
		var b := 0.5 + 0.5 * sin(_t * 1.6 + p.x * 0.13)
		Ciz.daire(_beacon_node, p, 2.0, Pal.g(0.3 + 1.2 * b * b))

func _draw() -> void:
	if painted and Pal.tex(doku):
		var t := Pal.tex(doku)
		var sc := painted_height / t.get_height()
		draw_set_transform(Vector2(x_from, -painted_height * 0.9), 0.0, Vector2(sc, sc))
		var fl := parlak() if react_to_lightning else 0.0
		_drawn_flash = fl
		draw_texture_rect(t, Rect2(0, 0, (x_to - x_from) / sc, t.get_height()), true, Pal.g(painted_shade * (1.0 + fl * 1.6)))
		draw_set_transform(Vector2.ZERO)
		if painted_fade > 0.0:
			var alt := painted_height * 0.1 + 2.0
			var ust := alt - painted_height * painted_fade
			draw_polygon(PackedVector2Array([Vector2(x_from, ust), Vector2(x_to, ust), Vector2(x_to, alt), Vector2(x_from, alt)]),
				PackedColorArray([Color(0, 0, 0, 0), Color(0, 0, 0, 0), Color.BLACK, Color.BLACK]))
		return
	_beacon_pts.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var x := x_from
	while x < x_to:
		var bw := rng.randf_range(140.0, 300.0)
		var bh := rng.randf_range(h_min, h_max)
		var top := -bh
		var s := shade + rng.randf_range(-0.012, 0.012)
		draw_rect(Rect2(x, top, bw, bh + 40.0), Pal.g(s))
		draw_line(Vector2(x, top), Vector2(x + bw, top), Pal.g(s + 0.05), 2.0)
		if rng.randf() < 0.35:
			var ax := x + bw * rng.randf_range(0.2, 0.8)
			var at := top - rng.randf_range(20, 70)
			draw_line(Vector2(ax, top), Vector2(ax, at), Pal.g(s + 0.03), 2.0)
			_beacon_pts.append(Vector2(ax, at))
		if rng.randf() < 0.25:
			var tx := x + bw * 0.6
			draw_rect(Rect2(tx, top - 34, 30, 26), Pal.g(s + 0.02))
			draw_line(Vector2(tx + 4, top - 8), Vector2(tx + 2, top), Pal.g(s + 0.02), 2.0)
			draw_line(Vector2(tx + 26, top - 8), Vector2(tx + 28, top), Pal.g(s + 0.02), 2.0)
		if windows:
			var wy := top + 24.0
			while wy < window_bottom:
				var wx := x + 18.0
				while wx < x + bw - 24.0:
					var roll := rng.randf()
					var col := Pal.g(s * 0.55)
					if roll < lit_chance * 0.15:
						col = Pal.g(1.25)
					elif roll < lit_chance:
						col = Pal.g(0.35 + rng.randf() * 0.3)
					draw_rect(Rect2(wx, wy, 14, 22), col)
					wx += 34.0
				wy += 44.0
		x += bw + rng.randf_range(-10.0, 30.0)
