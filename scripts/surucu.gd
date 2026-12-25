extends Node2D
class_name Surucu
## Sürücü kumandası: E ile başına geçilir, A/D bağlı aracı (Ray) sürer, E ile bırakılır. Boşluk aracın
## tutma düzenini açıp kapatır (mıknatıs).

var eksen := 0.0
var basta := false
var bas_say := 0       # Boşluk basışı sayacı (araç okur)
var _pl: Creature
var _yakin := false
var _ogret := false
var _aci := 0.0

func _ready() -> void:
	add_to_group("bulmaca")

func devrede() -> bool:
	return basta

func sifirla() -> void:
	_birak()

func _birak() -> void:
	if basta and _pl:
		_pl.nisanda = false
	basta = false
	eksen = 0.0

func _physics_process(delta: float) -> void:
	_pl = Mak.oyuncu(self, _pl)
	if _pl == null:
		return
	var d := _pl.global_position - global_position
	var y := absf(d.x) < 40.0 and absf(d.y) < 30.0
	if y and not _yakin:
		_ogret = Oyun.ogret_izin("surucu", Oyun.ogret_kaynak(self))
	_yakin = y
	if basta and (_pl.form != Creature.Form.SOLID or not y):
		_birak()
	if y and _pl.form == Creature.Form.SOLID and Oyun.tus("interact"):
		if basta:
			_birak()
		elif _pl.is_on_floor():
			basta = true
			_pl.nisanda = true
			_pl.play_pull()
		Ses.cal("kol", global_position)
	eksen = Input.get_axis("move_left", "move_right") if basta else 0.0
	if basta and Oyun.tus("jump"):
		bas_say += 1
	_aci = lerpf(_aci, eksen, 1.0 - exp(-10.0 * delta))
	queue_redraw()

func _draw() -> void:
	Mak.celik(self, Rect2(-20, -28, 40, 28), 2.2)
	Ciz.cerceve(self, Rect2(-20, -28, 40, 28), Pal.g(0.8), 1.6)
	var o := Vector2(0, -26)
	var u := o + Vector2.from_angle(-PI * 0.5 + _aci * 0.7) * 26.0
	draw_line(o, u, Pal.g(1.0), 4.0)
	Ciz.daire(self, u, 7.0, Pal.g(1.7 if basta else 0.8))
	for s in [-1.0, 1.0]:   # sağ-sol okları
		var c := Vector2(s * 12.0, -11)
		draw_colored_polygon(PackedVector2Array([c + Vector2(s * 5, 0), c + Vector2(-s * 3, -5), c + Vector2(-s * 3, 5)]), Pal.g(1.7 if eksen == s else 0.6))
	if _yakin and _ogret:
		if basta:
			Mak.e_ipucu(self, Vector2(0, -74), "bırak   A D sür")
		else:
			Mak.e_ipucu(self, Vector2(0, -74), "sür")
