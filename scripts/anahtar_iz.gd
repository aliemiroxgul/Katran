extends Node2D
class_name AnahtarIz
## Anahtar kalıbından çıkan Katran'ın gövdesinden uzanan katran anahtar. Süre dolunca ya da Katran
## eriyince/öldüğünde dağılır. Kilit (kilit.gd) bunu arar.

var sure := 4.0
var _ilk := 4.0
var _pl: Creature
var _t := 0.0
var _son_yer := Vector2.ZERO
var _dagil := -1.0

static func tak(pl: Creature, s: float) -> void:
	for c in pl.get_children():
		if c is AnahtarIz:
			c.queue_free()
	var a := AnahtarIz.new()
	a.sure = s
	a._ilk = s
	a._pl = pl
	a.z_index = 2
	pl.add_child(a)
	Oyun.ogret_uyar("anahtar", "ANAHTAR DÖKÜLDÜ · soğumadan kilide yetiş", 2.2)

static func bul(pl: Node) -> AnahtarIz:
	if pl == null:
		return null
	for c in pl.get_children():
		if c is AnahtarIz and c._dagil < 0.0:
			return c
	return null

func _ready() -> void:
	_son_yer = _pl.global_position

func kullan() -> void:
	_dagil = 0.0

func _physics_process(delta: float) -> void:
	_t += delta
	if _dagil >= 0.0:
		_dagil += delta
		if _dagil > 0.5:
			queue_free()
		queue_redraw()
		return
	sure -= delta
	var sicradi := _pl.global_position.distance_to(_son_yer) > 80.0
	_son_yer = _pl.global_position
	if sure <= 0.0 or _pl.form != Creature.Form.SOLID or sicradi:
		_dagil = 0.0
		Ses.cal("damla", _pl.global_position, -4.0)
		Oyun.ogret_uyar("anahtar_sogudu", "ANAHTAR SOĞUDU · kalıba geri dön", 2.2, "ANAHTAR SOĞUDU")
	queue_redraw()

func _draw() -> void:
	var f := _pl.facing if _pl else 1.0
	var kalan := clampf(sure / _ilk, 0.0, 1.0)
	var a := 1.0 if _dagil < 0.0 else 1.0 - _dagil / 0.5
	var titre := 0.0 if kalan > 0.3 else sin(_t * 40.0) * 1.2
	draw_set_transform(Vector2(0, -24 + titre), 0.0, Vector2(f, 1.0))
	var koyu := Pal.g(0.03, a)
	var kenar := Pal.g(0.55 + 0.6 * (1.0 - kalan) * (0.5 + 0.5 * sin(_t * 12.0)), a)
	# halka (gövdeye gömülü), şaft ve dişler
	if Pal.kare(self, "kare/anahtar", Rect2(0, -10, 44, 20), Color(1, 1, 1, a)):
		Ciz.yay(self, Vector2(8, 0), 9.5, 0.0, TAU, 16, kenar, 1.0)   # süre ışığı halkada
	else:
		Ciz.yay(self, Vector2(8, 0), 7.0, 0.0, TAU, 14, koyu, 5.0)
		Ciz.yay(self, Vector2(8, 0), 9.5, 0.0, TAU, 16, kenar, 1.0)
		draw_rect(Rect2(15, -2.5, 26, 5), koyu)
		draw_rect(Rect2(31, 2, 4, 7), koyu)
		draw_rect(Rect2(37, 2, 4, 5), koyu)
		draw_line(Vector2(15, -3), Vector2(41, -3), kenar, 1.0)
		draw_line(Vector2(41, -3), Vector2(41, 7), kenar, 1.0)
	# soğuyan anahtar: buhar tüter
	if _dagil < 0.0 and fmod(_t, 0.25) < 0.05:
		pass
	draw_set_transform(Vector2.ZERO)
	if _dagil >= 0.0:
		for i in 5:
			var p := Vector2(f * (14.0 + i * 6.0), -24.0 + _dagil * 60.0 * (0.5 + i * 0.2))
			Ciz.daire(self, p, 2.0, Pal.g(0.06, a))
