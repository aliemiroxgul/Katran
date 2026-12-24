@tool
extends Node2D
class_name Turbin
## Buhar türbini (Bölüm 16): bacadan GAZ olarak geçince kanatları döndürürsün; türbin dönerken elektrik
## üretir ve bağlı kapıları açık tutar. Hızı düşünce kapılar kapanır. Baca gazı yukarı iter.
## Düğüm konumu = bacanın dibinin ortası; size yukarı uzanır.

@export var size := Vector2(110, 320)
@export var sure := 7.0
@export var itki := 170.0
@export var kapilar: Array[NodePath] = []
## Kanatların yeri (dibe göre, 0..1 yukarı).
@export var kanat := 0.55

var _t := 0.0
var _guc := 0.0       # kalan saniye
var _aci := 0.0
var _pl: Creature
var _acik := false

func _ready() -> void:
	z_index = 1

func calisiyor() -> bool:
	return _guc > 0.0

func _physics_process(delta: float) -> void:
	_t += delta
	_aci += delta * (0.4 + 16.0 * clampf(_guc / 2.0, 0.0, 1.0))
	if Engine.is_editor_hint():
		queue_redraw()
		return
	_pl = Mak.oyuncu(self, _pl)
	if _pl and _pl.form == Creature.Form.GAS and not _pl.in_pipe:
		var lp := to_local(_pl.global_position)
		if absf(lp.x) < size.x * 0.5 and lp.y < 20.0 and lp.y > -size.y - 10.0:
			_pl.ruzgar = Vector2(-lp.x * 1.5, -itki)
			_pl.gas_left = maxf(_pl.gas_left, 0.7)
			if absf(lp.y + size.y * kanat) < 34.0 and _guc < sure - 0.2:
				_guc = sure
				Ses.cal("vardiya", global_position, 2.0)
				Ses.cal("salter", global_position)
				Pal.add_shake(1.5)
	if _guc > 0.0:
		_guc -= delta
	var a := _guc > 0.0
	if a != _acik:
		_acik = a
		for k in kapilar:
			var d := get_node_or_null(k)
			if d == null:
				continue
			if d.has_method("open") and a:
				d.open()
			elif d.has_method("close") and not a:
				d.close()
	if Rect2(global_position + Vector2(-size.x, -size.y - 60), Vector2(size.x * 2.0, size.y + 80)).intersects(Pal.view_rect(self)):
		queue_redraw()

func _draw() -> void:
	var hw := size.x * 0.5
	draw_rect(Rect2(-hw, -size.y, size.x, size.y), Pal.g(0.02, 0.55))
	for i in 9:   # yükselen sıcak akım
		var u := fposmod(_t * 0.7 + i * 0.111, 1.0)
		var x := sin(i * 2.4 + u * 5.0) * hw * 0.6
		draw_line(Vector2(x, -u * size.y), Vector2(x, -minf(u * size.y + 26.0, size.y)), Pal.g(1.0, 0.16 * sin(u * PI)), 2.0)
	for s in [-1.0, 1.0]:
		var bx: float = hw * s - (8.0 if s > 0.0 else 0.0)
		draw_rect(Rect2(bx, -size.y, 8, size.y), Pal.g(0.16))
		draw_line(Vector2(hw * s, -size.y), Vector2(hw * s, 0), Pal.g(0.45), 1.5)
	var m := Vector2(0, -size.y * kanat)
	var g := clampf(_guc / 1.5, 0.0, 1.0)
	Ciz.yay(self, m, hw - 6.0, 0.0, TAU, 40, Pal.g(0.24), 7.0)
	for i in 7:
		var v := Vector2.from_angle(_aci + TAU * i / 7.0)
		var w := v.orthogonal()
		draw_colored_polygon(PackedVector2Array([m + v * 10.0, m + v * (hw - 12.0) + w * 9.0, m + v * (hw - 10.0) - w * 7.0]), Pal.g(0.26 + 0.35 * g, 0.92))
	if g > 0.1:
		Ciz.yay(self, m, hw - 6.0, _aci, _aci + 2.0, 18, Pal.g(1.7, g), 2.5)
	Ciz.daire(self, m, 13.0, Pal.g(0.14))
	Mak.lamba(self, m, 5.0, g)
	# kalan süre: bacanın yanında ampul sırası
	for i in 7:
		Mak.lamba(self, Vector2(hw + 14, -30.0 - i * 16.0), 4.0, 1.0 if _guc > sure * i / 7.0 else 0.0)
