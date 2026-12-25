extends Node2D
class_name Tambur
## Dönen oda: içindeyken E sağa, S+E sola çeyrek tur çevirir. Duvarlar döner, yer çekimi dönmez: Katran,
## parçalar ve sandıklar yeni tabana düşer. Kor karolar (k) yakar. Düğüm konumu = tamburun sol üstü.
## Haritada # duvar, . boş, k kor. Kenardaki boşluk, doğru yöne gelince dışarı açılan kapıdır.

@export var harita := PackedStringArray()
@export var motif := 1
const K := 40.0
const SURE := 0.62

var tur := 0                 # çeyrek tur sayısı (0..3)
var _h := PackedStringArray()
var _govde: Node2D
var _kutle: Kutle
var _don := -1.0
var _yon := 1
var _ic: Array = []          # [düğüm, merkezin tambur merkezine göre yeri, yarım boy]
var _pl: Creature
var _t := 0.0
var _kor: Array[Vector2] = []
var _ogret := false
var _icerde := false

func _ready() -> void:
	add_to_group("bulmaca")
	_govde = Node2D.new()
	_govde.position = _orta()
	add_child(_govde)
	_kur(harita)

func _orta() -> Vector2:
	return Vector2.ONE * harita.size() * K * 0.5

func _kur(h: PackedStringArray) -> void:
	_h = h
	if _kutle:
		_kutle.collision_layer = 0
		_kutle.queue_free()
	_kutle = Kutle.new()
	var temiz := PackedStringArray()
	_kor.clear()
	for y in h.size():
		temiz.append(h[y].replace("k", "."))
		for x in h[y].length():
			if h[y][x] == "k":
				_kor.append((Vector2(x, y) + Vector2(0.5, 0.5)) * K - _orta())
	_kutle.harita = temiz
	_kutle.motif = motif
	_kutle.tohum = 5
	_kutle.position = -_orta()
	_kutle.kabuk = true
	_govde.rotation = 0.0
	_govde.scale = Vector2.ONE
	_govde.add_child(_kutle)

static func dondur(h: PackedStringArray, yon: int) -> PackedStringArray:
	var n := h.size()
	var s := PackedStringArray()
	for y in n:
		var r := ""
		for x in n:
			r += h[n - 1 - x][y] if yon > 0 else h[x][n - 1 - y]
		s.append(r)
	return s

func sifirla() -> void:
	_birak()
	_don = -1.0
	tur = 0
	_kur(harita)

func _alan() -> Rect2:
	return Rect2(global_position, Vector2.ONE * harita.size() * K)

func donuyor() -> bool:
	return _don >= 0.0

## Dönünce Katran'ın başı tavana gelecekse ve altı da kapalıysa oda dönmez.
func _sigar(yon: int) -> bool:
	var m := _pl.global_position + Vector2(0, -Creature.SOLID_SIZE.y * 0.5) - global_position - _orta()
	var k := ((m.rotated(PI * 0.5 * yon) + _orta()) / K).floor()
	var h := dondur(_h, yon)
	var dolu := func(y: int) -> bool: return y < 0 or y >= h.size() or h[y][int(k.x)] == "#"
	return not (dolu.call(int(k.y) - 1) and dolu.call(int(k.y) + 1))

func cevir(yon: int) -> void:
	if not _sigar(yon):
		Ses.cal("menu_geri", null, -6.0)
		Pal.add_shake(1.5)
		return
	_yon = yon
	_don = 0.0
	_ic.clear()
	var ad: Array = get_tree().get_nodes_in_group("sandiklar") + get_tree().get_nodes_in_group("parcalar")
	ad.append(_pl)
	for n: Node2D in ad:
		var b: float = Creature.SOLID_SIZE.y if n is Creature else (n.size.y if n is Sandik else Parca.KATI.y)
		var m: Vector2 = n.global_position + Vector2(0, -b * 0.5)
		if _alan().has_point(m):
			_ic.append([n, m - global_position - _orta(), b * 0.5])
			n.set_physics_process(false)
			n.velocity = Vector2.ZERO
	_pl.kilitli = true
	_kutle.collision_layer = 0
	Ses.cal("kepenk", global_position + _orta(), 4.0)
	Pal.add_shake(2.0)

func _birak() -> void:
	for i in _ic:
		if is_instance_valid(i[0]):
			i[0].set_physics_process(true)
			if i[0] is Creature:
				i[0].kilitli = false
	_ic.clear()

func _physics_process(delta: float) -> void:
	_t += delta
	_pl = Mak.oyuncu(self, _pl)
	if _pl == null:
		return
	if _don >= 0.0:
		_don += delta
		var u := smoothstep(0.0, 1.0, minf(_don / SURE, 1.0))
		var a := u * PI * 0.5 * _yon
		_govde.rotation = a
		_govde.scale = Vector2.ONE / (absf(cos(a)) + absf(sin(a)))   # köşeler yuvadan taşmasın
		for i in _ic:
			if is_instance_valid(i[0]):
				i[0].global_position = global_position + _orta() + (i[1] as Vector2).rotated(a) * _govde.scale.x + Vector2(0, i[2])
		if _don >= SURE:
			_don = -1.0
			tur = posmod(tur + _yon, 4)
			_kur(dondur(_h, _yon))
			for i in _ic:   # karo ortasına oturt: köşeye gömülme olmasın
				if is_instance_valid(i[0]):
					var m := (i[1] as Vector2).rotated(PI * 0.5 * _yon) + _orta()
					var k := (m / K).floor()
					var iner := 0.0   # başı tavandaysa bir karo aşağı
					if i[2] > 20.0 and (k.y < 1.0 or _h[int(k.y) - 1][int(k.x)] == "#"):
						iner = 11.0
					i[0].global_position = global_position + Vector2((k.x + 0.5) * K, (k.y + 1.0) * K - 0.5 + iner)
					i[0].reset_physics_interpolation()
			_birak()
			Ses.cal("kapi", global_position + _orta(), 3.0)
			Pal.add_shake(3.5)
	else:
		var ic := _alan().grow(-6.0).has_point(_pl.global_position + Vector2(0, -20))
		if ic and not _icerde:
			_ogret = Oyun.ogret_izin("tambur", Oyun.ogret_kaynak(self))
		_icerde = ic
		if ic and _pl.is_on_floor() and _pl.form == Creature.Form.SOLID and not _pl.kilitli and Oyun.tus("interact"):
			cevir(-1 if Input.is_action_pressed("move_down") else 1)
		var g := Mak.govde(_pl).grow(-7.0)
		for k in _kor:
			if g.intersects(Rect2(global_position + _orta() + k - Vector2(16, 16), Vector2(32, 32))):
				_pl.makine_oldur("eri")
				break
	queue_redraw()
	_govde.queue_redraw()

func _draw() -> void:
	var c := _orta()
	var r := c.x
	# yuva: köşelerdeki rulmanlar tamburla birlikte döner
	var a := _govde.rotation + tur * PI * 0.5
	for s in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		Mak.disli(self, c + s * (r + 6.0), 24.0, 9, -a * 3.0, 0.3)
	if _icerde and _ogret and not donuyor():
		Mak.e_ipucu(self, Vector2(c.x, -14), "odayı çevir    S + E  ters yöne")
	for k in _kor:
		var p := c + (k as Vector2).rotated(_govde.rotation) * _govde.scale.x
		var n := 0.8 + 0.2 * sin(_t * 5.0 + k.x)
		Ciz.daire(self, p, 34.0, Pal.g(1.0, 0.12 * n))
		draw_set_transform(p, _govde.rotation, _govde.scale)
		draw_rect(Rect2(-17, -17, 34, 34), Pal.g(1.3 * n))
		draw_rect(Rect2(-17, -17, 34, 34), Pal.g(0.4), false, 2.0)
		for i in 3:
			draw_line(Vector2(-14 + i * 11, -15), Vector2(-8 + i * 11, 15), Pal.g(0.5), 2.0)
		draw_set_transform(Vector2.ZERO)
