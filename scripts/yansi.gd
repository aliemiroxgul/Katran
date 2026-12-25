extends Node2D
class_name Yansi
## Huzme aynası: iki duruşu vardır ("/" ve "\\"). E ile (altındaki ayaktan) ya da devreyle döner.
## yari: ışığın yarısını geçirir, yarısını yansıtır. Düğüm konumu = aynanın ortası.

@export var basla := 0             # 0 "/" , 1 "\"
@export var girdi := PackedStringArray()
@export var elle := true
@export var yari := false
## Kumanda ayağının zemini (yerel).
@export var kol := Vector2(0, 60)
const BOY := 30.0

var durus := 0
var _a := 0.0
var _pl: Creature
var _yakin := false
var _ogret := false
var _on := false

func _ready() -> void:
	add_to_group("bulmaca")
	add_to_group("aynalar")
	z_index = 3
	durus = basla
	_a = _hedef()

func _hedef() -> float:
	return -PI * 0.25 if durus == 0 else PI * 0.25

func sifirla() -> void:
	durus = basla

func uclar() -> PackedVector2Array:
	var v := Vector2.from_angle(_hedef()) * BOY
	return PackedVector2Array([global_position - v, global_position + v])

func _physics_process(delta: float) -> void:
	if elle:
		_pl = Mak.oyuncu(self, _pl)
		if _pl:
			var d := _pl.global_position - global_position - kol
			var y := absf(d.x) < 34.0 and absf(d.y) < 24.0
			if y and not _yakin:
				_ogret = Oyun.ogret_izin("yansi", Oyun.ogret_kaynak(self))
			_yakin = y
			if y and _pl.form == Creature.Form.SOLID and Oyun.tus("interact"):
				durus = 1 - durus
				_pl.play_pull()
				Ses.cal("kol", global_position)
	elif not girdi.is_empty():
		var o := Devre.acik(self, girdi)
		if o != _on:
			_on = o
			Ses.cal("kol", global_position, -3.0)
		durus = (1 - basla) if o else basla
	_a = lerp_angle(_a, _hedef(), 1.0 - exp(-14.0 * delta))
	queue_redraw()

func _draw() -> void:
	if elle:
		var b := kol - Vector2(0, 34)   # ayaktan aynaya giden mil
		draw_polyline(PackedVector2Array([b, Vector2(b.x, 0), Vector2.ZERO]), Pal.g(0.34), 3.0)
		Mak.celik(self, Rect2(kol.x - 15, kol.y - 30, 30, 30), 2.0, false)
		var w := Vector2.from_angle(_a) * 13.0   # kutunun üstünde aynanın küçük eşi
		draw_line(b - Vector2(0, 8) - w, b - Vector2(0, 8) + w, Pal.g(1.7), 4.0)
	else:
		Ciz.daire(self, Vector2.ZERO, 15.0, Pal.g(0.2))
		Ciz.yay(self, Vector2.ZERO, 15.0, 0.0, TAU, 24, Pal.g(0.8), 2.0)
	var v := Vector2.from_angle(_a) * BOY
	var n := v.normalized().orthogonal()
	draw_line(-v - n * 3.0, v - n * 3.0, Pal.g(0.2 if not yari else 0.6), 6.0)
	draw_line(-v + n * 1.0, v + n * 1.0, Pal.g(1.9, 1.0 if not yari else 0.55), 3.0)
	for s in [-1.0, 1.0]:
		Ciz.daire(self, v * s, 4.0, Pal.g(0.9))
	if _yakin and _ogret:
		Mak.e_ipucu(self, kol - Vector2(0, 74), "aynayı çevir")
