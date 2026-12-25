extends Node2D
class_name SuSeviye
## Seviyesi değişen su: girdi devredeyken yüksek, değilken alçak. Sandıklar yüzer, parça dibe batar,
## Katran boğulur. Düğüm konumu = havuzun sol üstü (yüksek seviye). `dondur` devresi açıkken yüzey buz tutar;
## buz, su çekilse de olduğu yerde asılı kalır. Soğutucu kapanınca ya da ışıkta erir.

@export var size := Vector2(400, 240)
@export var dusuk := 160.0
@export var girdi := PackedStringArray()
@export var veya := false
@export var dondur := PackedStringArray()
@export var hiz := 70.0
@export var dolu_basla := false

const BUZ := 20.0
var y := 0.0             # yüzey (0 yüksek .. dusuk)
var buz_y := -1.0        # buzun üstü; -1: buz yok
var buz_isi := 0.0
var _t := 0.0
var _pl: Creature
var _bogul := -1.0
var _buz: StaticBody2D
var _kab: Array = []

func _ready() -> void:
	z_index = 3
	add_to_group("bulmaca")
	y = 0.0 if dolu_basla else dusuk
	_buz = StaticBody2D.new()
	_buz.collision_layer = 0
	_buz.collision_mask = 0
	var c := CollisionShape2D.new()
	var s := RectangleShape2D.new()
	s.size = Vector2(size.x, BUZ)
	c.shape = s
	c.position = Vector2(size.x * 0.5, BUZ * 0.5)
	_buz.add_child(c)
	add_child(_buz)

func devrede() -> bool:
	return y < 4.0

func alcakta() -> bool:
	return y > dusuk - 4.0

func sifirla() -> void:
	y = 0.0 if dolu_basla else dusuk
	_erit()

func _erit() -> void:
	buz_y = -1.0
	buz_isi = 0.0
	_buz.collision_layer = 0

func _physics_process(delta: float) -> void:
	_t += delta
	var h := 0.0 if Devre.acik(self, girdi, veya) else dusuk
	# buz varken su buzun altından yükselemez
	if buz_y >= 0.0 and h < buz_y + BUZ and y >= buz_y + BUZ - 1.0:
		h = maxf(h, buz_y + BUZ)
	if buz_y >= 0.0 and absf(y - buz_y) < 3.0 and h < y:
		h = y
	y = move_toward(y, h, hiz * (2.2 if h > y else 1.0) * delta)
	var don := not dondur.is_empty() and Devre.acik(self, dondur)
	var isik := false
	if don or buz_y >= 0.0:
		var yy := buz_y if buz_y >= 0.0 else y
		for l in get_tree().get_nodes_in_group("lamps"):
			if l.lit() and l.melts:
				for i in 5:
					if l.illuminates(global_position + Vector2(size.x * (0.1 + 0.2 * i), yy - 8.0)):
						isik = true
	if don and not isik and buz_y < 0.0 and absf(y - h) < 2.0:
		buz_y = y
		buz_isi = 0.0
		_buz.position.y = buz_y - 6.0   # su donunca kabarır: kıyıyla aynı hizaya gelir
		_buz.collision_layer = 1
		Ses.cal("ak_don", global_position + Vector2(size.x * 0.5, y), 2.0)
	if buz_y >= 0.0:
		buz_isi = clampf(buz_isi + (delta / 1.6 if isik else (delta / 0.9 if not don else -delta * 0.3)), 0.0, 1.0)
		if buz_isi >= 1.0:
			_erit()
			Ses.cal("inis_sivi", global_position + Vector2(size.x * 0.5, y), 4.0)
	var yuz := global_position.y + y
	for s in get_tree().get_nodes_in_group("sandiklar"):
		var d: Vector2 = s.global_position - global_position
		if d.x > 0.0 and d.x < size.x and d.y < size.y + 20.0 and d.y > y - 4.0 and not (buz_y >= 0.0 and absf(buz_y - y) < BUZ):
			s.su_y = yuz
	_pl = Mak.oyuncu(self, _pl)
	if _pl:
		var lp := to_local(_pl.global_position)
		var ic := lp.x > 0.0 and lp.x < size.x and lp.y > y + 16.0 and lp.y < size.y + 30.0
		if _bogul < 0.0 and ic and not _pl.finished and not _pl.kilitli:
			_bogul = 0.0
			_pl.kilitli = true
			Ses.cal("inis_sivi", _pl.global_position, 2.0)
			Ses.cal("dalga", _pl.global_position, -4.0)
		if _bogul >= 0.0:
			_bogul += delta
			_pl.velocity = Vector2(_pl.velocity.x * 0.9, 40.0)
			if randf() < 0.5:
				_kab.append([lp + Vector2(randf_range(-10, 10), -10), 0.0])
			if _bogul > 0.8:
				_bogul = -1.0
				_pl.kilitli = false
				_pl.respawn()
	for c in _kab:
		c[1] += delta
		c[0].y -= 50.0 * delta
	_kab = _kab.filter(func(c): return c[1] < 0.9 and c[0].y > y)
	queue_redraw()

func _dalga(x: float) -> float:
	return sin(x * 0.035 + _t * 1.6) * 1.8 + sin(x * 0.09 - _t * 2.3) * 0.9

func _draw() -> void:
	var boy := size.y - y
	if boy > 1.0:
		for i in 6:
			draw_rect(Rect2(0, y + boy * i / 6.0, size.x, boy / 6.0 + 1.0), Pal.g(0.13 - 0.018 * i, 0.62 + 0.05 * i))
		var pts := PackedVector2Array()
		var x := 0.0
		while x <= size.x + 0.1:
			pts.append(Vector2(minf(x, size.x), y + _dalga(x)))
			x += 10.0
		Ciz.egri(self, pts, Pal.g(1.0, 0.9), 2.2)
		for i in int(size.x / 40.0):
			var px := fmod(i * 97.0 + _t * (12.0 + i % 3 * 5.0), size.x - 14.0)
			draw_line(Vector2(px, y + 8.0 + fmod(i * 37.0, 40.0)), Vector2(px + 14.0, y + 8.0 + fmod(i * 37.0, 40.0)), Pal.g(0.8, 0.12 + 0.08 * sin(_t * 2.0 + i)), 1.0)
	# seviye çizgileri: suyun duracağı iki yer duvarda işaretli
	for u in [0.0, dusuk]:
		draw_line(Vector2(0, u), Vector2(12, u), Pal.g(0.9), 2.0)
		draw_line(Vector2(size.x - 12, u), Vector2(size.x, u), Pal.g(0.9), 2.0)
	for c in _kab:
		Ciz.yay(self, c[0], 1.5 + c[1] * 2.0, 0.0, TAU, 10, Pal.g(0.8, 0.6 * (1.0 - c[1] / 0.9)), 1.0)
	if buz_y >= 0.0:
		var e := buz_isi
		draw_set_transform(Vector2(0, -6))
		draw_rect(Rect2(0, buz_y, size.x, BUZ), Pal.g(0.62 - 0.2 * e, 0.92))
		draw_line(Vector2(0, buz_y + 1), Vector2(size.x, buz_y + 1), Pal.g(1.5), 2.5)
		for i in int(size.x / 34.0):
			var bx := i * 34.0 + 9.0
			draw_line(Vector2(bx, buz_y + 3), Vector2(bx + 13, buz_y + BUZ - 2), Pal.g(1.1, 0.5), 1.2)
			draw_colored_polygon(PackedVector2Array([Vector2(bx, buz_y + BUZ), Vector2(bx + 9, buz_y + BUZ), Vector2(bx + 4, buz_y + BUZ + 7 + (i * 7) % 13)]), Pal.g(0.7, 0.8))
		draw_set_transform(Vector2.ZERO)
