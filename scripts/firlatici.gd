@tool
extends Node2D
class_name Firlatici
## Piston mancınık (Bölüm 15): üstünde duran KATI Katran'ı kurulup fırlatır. Kurulurken yayın yolu
## noktalarla görünür. `itme2` doluysa namlu iki açı arasında gidip gelir: doğru anda bas.
## Sıvı pistondan süzülür, fırlatılmaz. Düğüm konumu = zemin, plakanın ortası.

@export var itme := Vector2(420, -780)
@export var itme2 := Vector2.ZERO
@export var degis := 1.6
@export var kurulum := 0.8
@export var faz := 0.0
const G := 1500.0

var _t := 0.0
var _kur := 0.0
var _vur := 0.0
var _pl: Creature

func _ready() -> void:
	_t = faz
	z_index = 1

func hedef() -> int:
	return 0 if itme2 == Vector2.ZERO else int(_t / degis) % 2

func hiz() -> Vector2:
	return itme if hedef() == 0 else itme2

func _physics_process(delta: float) -> void:
	if _kur <= 0.0:
		_t += delta      # kurulurken açı kilitlenir
	_vur = maxf(0.0, _vur - delta * 2.2)
	if Engine.is_editor_hint():
		queue_redraw()
		return
	_pl = Mak.oyuncu(self, _pl)
	if _pl:
		var lp := to_local(_pl.global_position)
		if _vur < 0.3 and _pl.form == Creature.Form.SOLID and _pl.is_on_floor() and absf(lp.x) < 42.0 and absf(lp.y) < 10.0:
			if _kur == 0.0:
				Ses.cal("vardiya", global_position, 0.0)
			_kur += delta
			if _kur >= kurulum:
				var v := hiz()
				_pl.global_position.x = global_position.x
				_pl.firlat(v)
				_kur = 0.0
				_vur = 1.0
				Ses.cal("pres", global_position, 0.0)
				Pal.add_shake(2.0)
		else:
			_kur = maxf(0.0, _kur - delta * 3.0)
	if Rect2(global_position + Vector2(-700, -600), Vector2(1400, 700)).intersects(Pal.view_rect(self)):
		queue_redraw()

func _draw() -> void:
	var k := _kur / kurulum
	var v := hiz()
	# yayın yolu
	if _pl and absf(to_local(_pl.global_position).x) < 260.0:
		var a := 0.25 + 0.75 * k
		for i in range(1, 16):
			var s := i * 0.075 + fposmod(_t * 0.3, 0.075)
			var p := Vector2(v.x * s, v.y * s + 0.5 * G * s * s - 24.0)
			if p.y > 40.0:
				break
			Ciz.daire(self, p, 3.0, Pal.g(1.3, a * (1.0 - i / 18.0)))
	# kuyu ve piston
	draw_rect(Rect2(-40, 0, 80, 34), Pal.g(0.02))
	Mak.celik(self, Rect2(-46, 0, 8, 34), 1.0, false)
	Mak.celik(self, Rect2(38, 0, 8, 34), 1.0, false)
	var y := k * 7.0 - _vur * 34.0
	for i in 5:   # yay
		var y0 := lerpf(y + 8.0, 34.0, i / 5.0)
		var y1 := lerpf(y + 8.0, 34.0, (i + 1) / 5.0)
		draw_line(Vector2(-16, y0), Vector2(16, y1), Pal.g(0.5), 2.5)
	Mak.celik(self, Rect2(-34, y, 68, 9), 1.3, false)
	draw_line(Vector2(-32, y), Vector2(32, y), Pal.g(0.6 + 1.2 * k), 2.0)
	# yön ibresi
	var b := Vector2(-58, 0)
	Mak.celik(self, Rect2(b.x - 12, -46, 24, 46))
	var d := v.normalized()
	draw_line(b + Vector2(0, -30), b + Vector2(0, -30) + d * 24.0, Pal.g(1.4), 3.0)
	Ciz.daire(self, b + Vector2(0, -30), 5.0, Pal.g(0.5))
	draw_rect(Rect2(b.x - 9, -8, 18.0 * k, 4), Pal.g(1.6))
