extends Node2D
class_name Kumanda
## E ile açılıp kapanan kumanda kolu (yalnız KATI). Bulmaca sıfırlanınca başa döner.

@export var basla := false

var _on := false
var _v := 0.0
var _pl: Creature
var _yakin := false
var _ogret := false

func _ready() -> void:
	add_to_group("bulmaca")
	_on = basla
	_v = 1.0 if basla else 0.0

func devrede() -> bool:
	return _on

func sifirla() -> void:
	_on = basla

func _physics_process(delta: float) -> void:
	_pl = Mak.oyuncu(self, _pl)
	if _pl:
		var d := _pl.global_position - global_position
		var y := absf(d.x) < 40.0 and absf(d.y) < 30.0
		if y and not _yakin:
			_ogret = Oyun.ogret_izin("kumanda", Oyun.ogret_kaynak(self))
		if y != _yakin:
			queue_redraw()
		_yakin = y
		if y and _pl.form == Creature.Form.SOLID and Oyun.tus("interact"):
			_on = not _on
			_pl.play_pull()
			Ses.cal("kol", global_position)
	var h := 1.0 if _on else 0.0
	if absf(_v - h) > 0.002:
		_v = move_toward(_v, h, delta * 6.0)
		queue_redraw()

func _draw() -> void:
	Mak.celik(self, Rect2(-17, -30, 34, 30), 2.2)
	Ciz.cerceve(self, Rect2(-17, -30, 34, 30), Pal.g(0.75), 1.6)
	var a := lerpf(-0.75, 0.75, smoothstep(0.0, 1.0, _v)) - PI * 0.5
	var o := Vector2(0, -26)
	draw_line(o, o + Vector2.from_angle(a) * 30.0, Pal.g(0.03), 8.0)
	draw_line(o, o + Vector2.from_angle(a) * 30.0, Pal.g(1.0), 4.5)
	Ciz.daire(self, o + Vector2.from_angle(a) * 30.0, 7.0, Pal.g(0.75 + 1.1 * _v))
	Ciz.daire(self, o, 5.0, Pal.g(0.4))
	if _yakin and _ogret:
		Mak.e_ipucu(self, Vector2(0, -74), "çevir")
