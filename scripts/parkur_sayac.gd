@tool
extends Node2D
class_name ParkurSayac
## Zamana karşı parkur: oyuncu başlangıç çizgisini (yerel x = 0) geçince sayaç başlar, bitiş çizgisine
## (yerel x = genislik) vardığında durur. Süre biterse çocuklarındaki ince presler suya gömülür.
## Oyuncu geri dönünce (kontrol noktası) her şey sıfırlanır. Düğüm konumu = başlangıç kenarı, zemin üstü.

@export var genislik := 900.0
@export var sure := 14.0
## Oyuncunun parkurda sayılması için zeminin ne kadar altına kadar inebileceği.
@export var derinlik := 400.0

var _pl: Creature
var _durum := 0            # 0 bekliyor, 1 sayıyor, 2 geçti, 3 süre bitti
var _kalan := 0.0

func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	if _pl == null or not is_instance_valid(_pl):
		_pl = get_tree().get_first_node_in_group("player")
		if _pl == null:
			return
	var lp := to_local(_pl.global_position)
	var dikey := lp.y > -300.0 and lp.y < derinlik
	match _durum:
		0:
			if dikey and lp.x > 6.0 and lp.x < genislik:
				_durum = 1
				_kalan = sure
				Ses.cal("alarm" if ResourceLoader.exists("res://ses/efekt/alarm.ogg") else "salter", _pl.global_position, -6.0)
		1:
			_kalan -= delta
			if lp.x > genislik + 8.0 and dikey:
				_durum = 2
				Hud.uyar("YETİŞTİN  ·  %.1f SN KALA" % maxf(_kalan, 0.0), 1.8)
			elif _kalan <= 0.0:
				_durum = 3
				_kalan = 0.0
				Hud.uyar("SÜRE DOLDU", 1.4)
				for c in get_children():
					if c.has_method("gom"):
						c.gom()
			elif lp.x < -4.0:
				_sifirla()   # başlangıca döndü (boğulup kontrol noktasına ya da geri yürüyerek)
		2:
			if lp.x < -4.0:
				_sifirla()
		3:
			if lp.x < -4.0:
				_sifirla()
	Hud.parkur_kalan = _kalan if _durum == 1 or _durum == 3 else -1.0
	Hud.parkur_sure = sure

func _sifirla() -> void:
	_durum = 0
	_kalan = 0.0
	for c in get_children():
		if c.has_method("sifirla"):
			c.sifirla()

func _exit_tree() -> void:
	if not Engine.is_editor_hint():
		Hud.parkur_kalan = -1.0
