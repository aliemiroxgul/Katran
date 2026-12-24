@tool
extends Node2D
class_name Tesla
## Tesla bobinleri (Bölüm 18): iki bobin arasında düzenli aralıkla yay atlar. KATI Katran yalıtkandır,
## yay ona işlemez; SIVI çarpılır (son noktaya döner), GAZ iyonlaşıp anında yoğuşur. Çakmadan önce vızıldar.
## Düğüm konumu = sol bobinin dibi (zemin); sağ bobin `aralik` ötede.

@export var aralik := 260.0
@export var boy := 110.0
@export var acik := 1.2
@export var kapali := 1.8
@export var faz := 0.0
const UYARI := 0.6

var _t := 0.0
var _pl: Creature
var _on := false
var _sar := 0.0

func _ready() -> void:
	_t = faz
	z_index = 3
	set_meta("ses_dongu", "trafo")

## `ileri` saniye sonra yay var mı?
func yanar(ileri := 0.0) -> bool:
	return kapali <= 0.0 or fmod(_t + ileri, acik + kapali) >= kapali

func _physics_process(delta: float) -> void:
	_t += delta
	if Engine.is_editor_hint():
		queue_redraw()
		return
	var gor := Rect2(global_position + Vector2(-60, -boy - 60), Vector2(aralik + 120, boy + 90)).intersects(Pal.view_rect(self))
	var once := _on
	_on = yanar()
	_sar = 1.0 if _on else (clampf(1.0 - (kapali - fmod(_t, acik + kapali)) / UYARI, 0.0, 1.0))
	if gor and _on and not once:
		Ses.cal("kivilcim", global_position + Vector2(aralik * 0.5, -40), 4.0)
	if _on:
		_pl = Mak.oyuncu(self, _pl)
		if _pl and not _pl.in_pipe:
			var g := Mak.govde(_pl).grow(-2.0)
			if g.intersects(Rect2(global_position + Vector2(10, -boy + 6), Vector2(aralik - 20, boy - 4))):
				if _pl.form == Creature.Form.LIQUID:
					_pl.trigger_electric_shock()
				elif _pl.form == Creature.Form.GAS:
					_pl.force_solid()
	if gor:
		queue_redraw()

func _bobin(x: float) -> void:
	if not Pal.kare(self, "kare/tesla", Rect2(x, -boy - 18, 0, boy + 18)):
		Mak.celik(self, Rect2(x - 17, -14, 34, 14))
		draw_rect(Rect2(x - 7, -boy, 14, boy - 14), Pal.g(0.1))
		var y := -18.0
		while y > -boy + 12.0:
			draw_line(Vector2(x - 9, y), Vector2(x + 9, y - 3), Pal.g(0.5), 2.4)
			y -= 6.0
		Ciz.daire(self, Vector2(x, -boy), 15.0, Pal.g(0.22))
		Ciz.yay(self, Vector2(x, -boy), 15.0, PI, TAU, 14, Pal.g(0.75), 1.6)
	Ciz.daire(self, Vector2(x, -boy), 7.0, Pal.g(0.2 + 1.8 * _sar))

func _draw() -> void:
	draw_rect(Rect2(0, -2, aralik, 4), Pal.g(0.3 + 0.5 * _sar))
	_bobin(0.0)
	_bobin(aralik)
	if _on:
		for i in 4:
			var y := -boy + i * (boy - 14.0) / 3.0
			Mak.ark(self, Vector2(10, y), Vector2(aralik - 10, y), 15.0, Pal.g(1.0, 0.25), 6.0)
			Mak.ark(self, Vector2(10, y), Vector2(aralik - 10, y), 12.0, Pal.g(2.0, 0.95), 1.8)
		draw_rect(Rect2(0, -boy, aralik, boy), Pal.g(1.0, 0.04))
	elif _sar > 0.0:
		for x in [0.0, aralik]:
			var y := Vector2(x, -boy)
			Mak.ark(self, y, y + Vector2.from_angle(randf() * TAU) * 34.0 * _sar, 5.0, Pal.g(1.7, 0.8), 1.3)
