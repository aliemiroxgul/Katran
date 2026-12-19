@tool
extends Node2D
class_name SuHavuzu
## Durgun su çukuru: içine düşen Katran kabarcıklar çıkararak batar, boğulur ve son kontrol
## noktasına döner. Düğüm konumu = su yüzeyinin sol ucu; alan sağa ve aşağı uzanır.

@export var size := Vector2(900, 250):
	set(v):
		size = v
		queue_redraw()

var _t := 0.0
var _pl: Creature
var _bogul := -1.0         # boğulma başladığından beri (sn); -1: yok
var _sicrama: Array = []   # [x, yaş]
var _kabarcik: Array = []  # [konum, yaş]

func _ready() -> void:
	z_index = 6   # batan Katran suyun arkasında kalsın

func _physics_process(delta: float) -> void:
	_t += delta
	if Engine.is_editor_hint():
		queue_redraw()
		return
	if _pl == null or not is_instance_valid(_pl):
		_pl = get_tree().get_first_node_in_group("player")
	if _pl:
		var lp := to_local(_pl.global_position)
		var icinde := lp.x > 0.0 and lp.x < size.x and lp.y > 14.0 and lp.y < size.y + 60.0
		if _bogul < 0.0 and icinde and not _pl.finished:
			_bogul = 0.0
			_pl.kilitli = true
			_sicrama.append([lp.x, 0.0])
			Ses.cal("inis_sivi", _pl.global_position, 2.0)
			Ses.cal("dalga", _pl.global_position, -4.0)
		if _bogul >= 0.0:
			_bogul += delta
			_pl.velocity = Vector2(_pl.velocity.x * 0.9, 40.0)   # ağır ağır batar
			if randf() < 0.5:
				_kabarcik.append([lp + Vector2(randf_range(-10, 10), -10), 0.0])
			if _bogul > 1.0:
				_bogul = -1.0
				_pl.kilitli = false
				_pl.respawn()
	for s in _sicrama:
		s[1] += delta
	_sicrama = _sicrama.filter(func(s): return s[1] < 0.8)
	for k in _kabarcik:
		k[1] += delta
		k[0].y -= 50.0 * delta
	_kabarcik = _kabarcik.filter(func(k): return k[1] < 0.9 and k[0].y > 0.0)
	if Rect2(global_position, size).intersects(Pal.view_rect(self)):
		queue_redraw()

func _dalga(x: float) -> float:
	return sin(x * 0.035 + _t * 1.6) * 2.0 + sin(x * 0.09 - _t * 2.3) * 1.0

func _draw() -> void:
	# su gövdesi: yüzeye yakın daha açık, derinde kapkara
	var n := 6
	for k in n:
		var y0 := size.y * k / n
		draw_rect(Rect2(0, y0, size.x, size.y / n + 1.0), Pal.g(0.07 - 0.01 * k, 0.88 + 0.02 * k))
	# yüzey çizgisi ve yansıma pırıltıları
	var pts := PackedVector2Array()
	var x := 0.0
	while x <= size.x:
		pts.append(Vector2(x, _dalga(x)))
		x += 12.0
	Ciz.egri(self, pts, Pal.g(0.6, 0.8), 1.5)
	for i in int(size.x / 50.0):
		var px := fmod(i * 97.0 + _t * (12.0 + i % 3 * 5.0), size.x)
		var py := 8.0 + fmod(i * 37.0, 40.0)
		var a := 0.12 + 0.1 * sin(_t * 2.0 + i)
		draw_line(Vector2(px, py), Vector2(px + 14.0, py), Pal.g(0.7, a), 1.0)
	for s in _sicrama:
		var u: float = s[1] / 0.8
		Ciz.yay(self, Vector2(s[0], 0), 6.0 + 40.0 * u, PI, TAU, 16, Pal.g(0.9, 0.7 * (1.0 - u)), 1.5)
		for k in 6:
			var a := PI + PI * (k + 0.5) / 6.0
			var h := sin(minf(u * 2.0, 1.0) * PI) * 26.0
			draw_line(Vector2(s[0], 0) + Vector2(cos(a) * 10.0, 0), Vector2(s[0], 0) + Vector2(cos(a) * (14.0 + 20.0 * u), -h * absf(sin(a))), Pal.g(0.85, 0.6 * (1.0 - u)), 1.2)
	for k in _kabarcik:
		Ciz.yay(self, k[0], 1.5 + k[1] * 2.0, 0.0, TAU, 10, Pal.g(0.8, 0.6 * (1.0 - k[1] / 0.9)), 1.0)
