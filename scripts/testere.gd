@tool
extends Node2D
class_name Testere
## Testere (Bölüm 17): rayında gidip gelen daire bıçak. KATI Katran'ı biçer; SIVI ikiye yarılıp birleşir,
## GAZ içinden geçer. Düğüm konumu = yolun başı (bıçağın ortası); `yol` kadar gidip gelir.

@export var yol := Vector2(300, 0)
@export var hiz := 170.0
@export var bekle := 0.35
@export var r := 34.0
@export var faz := 0.0

var _t := 0.0
var _p := Vector2.ZERO
var _pl: Creature
var _kes := 0.0
var _kiv: Array = []

func _ready() -> void:
	_t = faz
	z_index = 1
	set_meta("ses_dongu", "bant")

## `ileri` saniye sonraki yer (yerel).
func yer(ileri := 0.0) -> Vector2:
	var l := yol.length()
	if l < 1.0:
		return Vector2.ZERO
	var s := l / hiz
	var e := fmod(_t + ileri, 2.0 * (s + bekle))
	var u := 0.0
	if e < s:
		u = e / s
	elif e < s + bekle:
		u = 1.0
	elif e < 2.0 * s + bekle:
		u = 1.0 - (e - s - bekle) / s
	return yol * u

func _physics_process(delta: float) -> void:
	_t += delta
	_p = yer()
	_kes = maxf(0.0, _kes - delta * 3.0)
	if Engine.is_editor_hint():
		queue_redraw()
		return
	var gor := Rect2(global_position - Vector2(60, 60), Vector2(120, 120)).expand(global_position + yol).grow(70).intersects(Pal.view_rect(self))
	if not gor:
		return
	_pl = Mak.oyuncu(self, _pl)
	if _pl and _pl.form != Creature.Form.GAS and not _pl.in_pipe:
		var g := Mak.govde(_pl).grow(-3.0)
		var m := to_global(_p)
		var en := Vector2(clampf(m.x, g.position.x, g.end.x), clampf(m.y, g.position.y, g.end.y))
		if en.distance_to(m) < r - 3.0:
			if _pl.form == Creature.Form.SOLID:
				_kes = 1.0
				_pl.makine_oldur()
			elif _kes <= 0.0:
				_kes = 0.6
				Ses.cal("inis_sivi", m, -4.0)
	if randf() < 14.0 * delta:
		_kiv.append([_p + Vector2(randf_range(-8, 8), 0), Vector2(randf_range(-170, 170), randf_range(-220, -40)), 0.0, 0.35])
	for k in _kiv:
		k[2] += delta
		k[1].y += 800.0 * delta
		k[0] += k[1] * delta
	_kiv = _kiv.filter(func(k): return k[2] < k[3])
	queue_redraw()

func _draw() -> void:
	draw_line(Vector2.ZERO, yol, Pal.g(0.02), 9.0)
	draw_line(Vector2.ZERO, yol, Pal.g(0.3), 2.0)
	Ciz.daire(self, Vector2.ZERO, 5.0, Pal.g(0.35))
	Ciz.daire(self, yol, 5.0, Pal.g(0.35))
	var a := _t * 13.0
	if Pal.tex("kare/testere"):
		draw_set_transform(_p, a, Vector2.ONE)
		Pal.kare(self, "kare/testere", Rect2(-r, -r, r * 2.0, r * 2.0))
		draw_set_transform(Vector2.ZERO)
	else:
		var n := 18
		var pts := PackedVector2Array()
		for i in n:
			pts.append(_p + Vector2.from_angle(a + TAU * i / n) * r)
			pts.append(_p + Vector2.from_angle(a + TAU * (i + 0.25) / n) * r * 0.82)
		draw_colored_polygon(pts, Pal.g(0.42))
		Ciz.yay(self, _p, r * 0.8, 0.0, TAU, 28, Pal.g(0.7), 1.5)
		Ciz.daire(self, _p, r * 0.74, Pal.g(0.24))
		for i in 4:
			Ciz.daire(self, _p + Vector2.from_angle(a + TAU * i / 4.0) * r * 0.5, r * 0.11, Pal.g(0.06))
	Ciz.yay(self, _p, r * 0.92, a * 0.5, a * 0.5 + 1.4, 12, Pal.g(1.5, 0.7), 2.0)
	Ciz.daire(self, _p, r * 0.2, Pal.g(0.5))
	for k in _kiv:
		draw_line(k[0], k[0] - k[1] * 0.03, Pal.g(1.7, 1.0 - k[2] / k[3]), 1.6)
