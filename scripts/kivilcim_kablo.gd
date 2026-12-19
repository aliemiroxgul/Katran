@tool
extends Node2D
class_name KivilcimKablo
## Tavandan sarkan kopuk elektrik kablosu: önce cızırdar (uyarı), sonra kıvılcım saçarak çakar.
## Çaktığı an çevresi aydınlanır ve o ışık Katran'ı eritir (lamps grubunda). Arkasına saklanılan
## blok ışığı keser. Düğüm konumu = kablonun tavandaki bağlantısı.

@export var uzunluk := 70.0
@export var yaricap := 120.0
@export var acik := 0.45
@export var bekle_min := 1.6
@export var bekle_max := 2.6
@export var burn := 2.2
@export var faz := 0.0

const UYARI := 0.55

var _t := 0.0
var _sonraki := 0.0
var _cak := -10.0
var _kiv: Array = []

func _ready() -> void:
	add_to_group("yakicilar")   # lamps grubu Lamp varsayar (yağmur vb.); yaratık ikisini de tarar
	_sonraki = faz + 0.4 if not Engine.is_editor_hint() else 1.0

func uc() -> Vector2:
	return Vector2(sin(_t * 1.3) * 6.0, uzunluk)

func lit() -> bool:
	return _t - _cak < acik

## Çakma parlaklığı (karanlığı aralar): çakınca tam, sonra söner; uyarı cızırtısı hafif titrer.
func parlaklik() -> float:
	if lit():
		return 1.0 - 0.5 * (_t - _cak) / acik
	var u := _sonraki - _t
	if u < UYARI:
		return 0.25 * (1.0 if fmod(_t, 0.09) < 0.045 else 0.2)
	return 0.0

func glow_level() -> float:
	return 1.0 if lit() else 0.0

func illuminates(p: Vector2) -> bool:
	if not lit():
		return false
	var u := global_position + uc()
	if u.distance_to(p) > yaricap:
		return false
	var q := PhysicsRayQueryParameters2D.create(u, p, 1)
	return get_world_2d().direct_space_state.intersect_ray(q).is_empty()

func _physics_process(delta: float) -> void:
	_t += delta
	if Engine.is_editor_hint():
		queue_redraw()
		return
	if _t >= _sonraki:
		_cak = _t
		_sonraki = _t + acik + randf_range(bekle_min, bekle_max)
		Ses.cal("kivilcim", global_position + uc(), 2.0)
		for i in 16:
			var a := randf_range(0.2, PI - 0.2)
			_kiv.append([uc(), Vector2(cos(a) * randf_range(80, 220), -sin(a) * randf_range(-80, 160) + 40.0), 0.0, randf_range(0.3, 0.7)])
	elif _sonraki - _t < UYARI and randf() < 10.0 * delta:
		_kiv.append([uc(), Vector2(randf_range(-40, 40), randf_range(-20, 40)), 0.0, 0.18])
	for k in _kiv:
		k[2] += delta
		k[1].y += 700.0 * delta
		k[0] += k[1] * delta
	_kiv = _kiv.filter(func(k): return k[2] < k[3])
	if Rect2(global_position - Vector2(yaricap, 20), Vector2(yaricap * 2.0, uzunluk + yaricap + 40)).intersects(Pal.view_rect(self)):
		queue_redraw()

func _draw() -> void:
	var u := uc()
	# kablo: hafif sarkık eğri
	var pts := PackedVector2Array()
	for i in 9:
		var k := float(i) / 8.0
		pts.append(Vector2(u.x * k * k, u.y * k) + Vector2(sin(k * PI) * 4.0, 0))
	Ciz.egri(self, pts, Pal.g(0.12), 2.5)
	draw_rect(Rect2(-5, -2, 10, 5), Pal.g(0.2))
	# soyulmuş uç: açıkta teller
	if not Pal.kare(self, "kare/kablo_uc", Rect2(u.x, u.y - 8.0, 0, 20)):
		draw_line(u, u + Vector2(-4, 6), Pal.g(0.5), 1.0)
		draw_line(u, u + Vector2(3, 7), Pal.g(0.5), 1.0)
		draw_line(u, u + Vector2(0, 8), Pal.g(0.45), 1.0)
	var uyari := clampf(1.0 - (_sonraki - _t) / UYARI, 0.0, 1.0)
	if uyari > 0.0 and not lit():
		Ciz.daire(self, u + Vector2(0, 5), 2.0 + 2.0 * uyari, Pal.g(1.5, 0.4 + 0.5 * (1.0 if fmod(_t, 0.08) < 0.04 else 0.3)))
	if lit():
		var k := 1.0 - (_t - _cak) / acik
		var pd := Kalip._puf_doku()
		var r := yaricap * (0.9 + 0.1 * sin(_t * 60.0))
		draw_texture_rect(pd, Rect2(u - Vector2(r, r), Vector2(r, r) * 2.0), false, Pal.g(1.6, 0.35 * k))
		Ciz.daire(self, u + Vector2(0, 5), 5.0, Pal.g(3.0, k))
		# çatallanan ark
		var rng := RandomNumberGenerator.new()
		rng.seed = int(_t * 40.0)
		for j in 3:
			var a := PackedVector2Array([u + Vector2(0, 6)])
			var q := u + Vector2(0, 6)
			for s in 4:
				q += Vector2(rng.randf_range(-12, 12), rng.randf_range(4, 12))
				a.append(q)
			Ciz.egri(self, a, Pal.g(2.2, k), 1.2)
	for k in _kiv:
		var a: float = 1.0 - k[2] / k[3]
		draw_line(k[0], k[0] - k[1] * 0.02, Pal.g(2.0, a), 1.2)
