@tool
extends Node2D
class_name Ayna
## Ayna makinesi (Bölüm 19): kaynağın ışığını yansıtan döner ayna. E ile sıradaki açıya döner. Yansıyan
## ışın da Katran'ı eritir. Işık gözüne (IsikGozu) düşürünce kapı açılır.
## `kaynak`: bir Lamp ya da başka bir Ayna. Düğüm konumu = aynanın ortası; kumanda `kol`da (yerel, zemin).

@export var kaynak: NodePath
## Yansıyan ışının sırayla alacağı yönler (derece, 0 sağ, 90 aşağı).
@export var acilar := PackedFloat32Array([0.0, 180.0])
@export var basla := 0
@export var boy := 900.0
@export var kol := Vector2(0, 0)

var _i := 0
var _aci := 0.0
var _isin: Lamp
var _pl: Creature
var _yakin := false
var _ogret := false
var _t := 0.0

func _ready() -> void:
	_i = basla
	_aci = acilar[_i]
	z_index = 2
	if Engine.is_editor_hint():
		return
	_isin = Lamp.new()
	_isin.fixture = 2
	_isin.length = boy
	_isin.spread_deg = 5.0
	_isin.intensity = 1.5
	_isin.off = true
	_isin.direction_deg = _aci
	add_child(_isin)

func isik_var() -> bool:
	var k := get_node_or_null(kaynak)
	if k is Ayna:
		k = k._isin
	return k is Lamp and k.illuminates(global_position)

func isin() -> Lamp:
	return _isin

func yon() -> int:
	return _i

func cevir() -> void:
	_i = (_i + 1) % acilar.size()
	Ses.cal("kol", global_position + kol)
	Ses.cal("kapi", global_position, -12.0)

func _physics_process(delta: float) -> void:
	_t += delta
	if Engine.is_editor_hint():
		queue_redraw()
		return
	var h := deg_to_rad(acilar[_i])
	_aci = rad_to_deg(lerp_angle(deg_to_rad(_aci), h, 1.0 - exp(-7.0 * delta)))
	_isin.direction_deg = _aci
	var a := isik_var()
	if a == _isin.off:
		_isin.off = not a
		_isin._flick_on = 1.0 if a else 0.0
	_pl = Mak.oyuncu(self, _pl)
	if _pl:
		var d := to_local(_pl.global_position) - kol
		var y := absf(d.x) < 44.0 and absf(d.y) < 40.0
		if y and not _yakin:
			_ogret = Oyun.ogret_izin("ayna", Oyun.ogret_kaynak(self))
		_yakin = y
		if y and _pl.form == Creature.Form.SOLID and Oyun.tus("interact"):
			_pl.play_pull()
			cevir()
	if Rect2(global_position + kol, Vector2.ZERO).expand(global_position).grow(90).intersects(Pal.view_rect(self)):
		queue_redraw()

func _draw() -> void:
	# mil: kumandadan aynaya
	draw_line(kol + Vector2(0, -40), Vector2(0, 14), Pal.g(0.02), 8.0)
	draw_line(kol + Vector2(0, -40), Vector2(0, 14), Pal.g(0.26), 4.0)
	Mak.celik(self, Rect2(kol.x - 15, kol.y - 44, 30, 44))
	Ciz.yay(self, kol + Vector2(0, -28), 10.0, 0.0, TAU, 18, Pal.g(0.6), 2.5)
	var ka := deg_to_rad(_aci)
	draw_line(kol + Vector2(0, -28) - Vector2.from_angle(ka) * 10.0, kol + Vector2(0, -28) + Vector2.from_angle(ka) * 10.0, Pal.g(1.2), 2.5)
	# çerçeve ve cam: geliş ile çıkışın açıortayına dik durur
	var v := Vector2.from_angle(ka + PI * 0.5)
	var parlak := _isin != null and not _isin.off
	Ciz.yay(self, Vector2.ZERO, 26.0, 0.0, TAU, 30, Pal.g(0.2), 4.0)
	draw_line(-v * 25.0, v * 25.0, Pal.g(0.03), 11.0)
	draw_line(-v * 24.0, v * 24.0, Pal.g(0.55 if not parlak else 1.5), 5.0)
	draw_line(-v * 20.0 + Vector2(1, 1), v * 6.0 + Vector2(1, 1), Pal.g(1.2), 1.2)
	Ciz.daire(self, Vector2.ZERO, 4.0, Pal.g(0.3))
	if parlak:
		Ciz.daire(self, Vector2.ZERO, 30.0, Pal.g(1.0, 0.12))
	if _yakin and _ogret:
		Mak.e_ipucu(self, kol + Vector2(0, -62), "aynayı çevir")
