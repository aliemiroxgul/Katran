@tool
extends Node2D
class_name Sican
## Lağım sıçanı: zeminde iki sınır arasında koşturur, arada durup koklanır. Işıktan korkmaz.
## SIVI Katran'a değerse onu yer (son noktaya dönüş). KATI Katran yaklaşınca kaçar.
## Düğüm konumu = zemin; sınırlar yerel x.

@export var sinir := Vector2(-160, 160)
@export var hiz := 95.0
@export var kac_hiz := 260.0

var _x := 0.0
var _yon := 1.0
var _t := 0.0
var _dur := 0.0
var _kac := 0.0
var _adim := 0.0
var _pl: Creature
var _yedi := -10.0

func _ready() -> void:
	_x = randf_range(sinir.x, sinir.y) if not Engine.is_editor_hint() else 0.0
	_t = randf() * 10.0
	z_index = 1
	add_to_group("sican")

## Karanlıkta yalnız gözleri görünür (Karanlik çizer).
func goz() -> Vector2:
	return global_position + Vector2(_x + 12.5 * _yon, -7.6)

func _physics_process(delta: float) -> void:
	_t += delta
	if Engine.is_editor_hint():
		queue_redraw()
		return
	if _pl == null or not is_instance_valid(_pl):
		_pl = get_tree().get_first_node_in_group("player")
	var v := hiz
	if _pl:
		var lp := to_local(_pl.global_position)
		var dx := lp.x - _x
		var yakin := absf(lp.y) < 40.0
		if yakin and _pl.form == Creature.Form.SOLID and absf(dx) < 110.0 and not _pl.kilitli:
			_kac = 1.2
			_yon = -signf(dx) if dx != 0.0 else -_yon
		elif yakin and _pl.form == Creature.Form.LIQUID and absf(dx) < 140.0 and _kac <= 0.0:
			_yon = signf(dx)   # sıvıya doğru koşar
			_dur = 0.0
			v = hiz * 1.6
			if absf(dx) < 22.0 and not _pl.finished and not _pl.kilitli and _t - _yedi > 1.0:
				_yedi = _t
				Ses.cal("kayip", _pl.global_position, -4.0)
				Pal.add_shake(1.2)
				_pl.respawn()
	if _kac > 0.0:
		_kac -= delta
		v = kac_hiz
		_dur = 0.0
	elif _dur > 0.0:
		_dur -= delta
		v = 0.0
	elif randf() < 0.4 * delta:
		_dur = randf_range(0.5, 1.4)   # durup koklanır
	_x += _yon * v * delta
	if _x < sinir.x:
		_x = sinir.x
		_yon = 1.0
	elif _x > sinir.y:
		_x = sinir.y
		_yon = -1.0
	_adim += v * delta * 0.09
	if Rect2(global_position + Vector2(sinir.x - 40, -40), Vector2(sinir.y - sinir.x + 80, 60)).intersects(Pal.view_rect(self)):
		queue_redraw()

func _draw() -> void:
	var p := Vector2(_x, 0)
	var s := _yon
	var kos := absf(sin(_adim * PI))
	var koku := 0.0 if _dur <= 0.0 else sin(_t * 18.0) * 1.2
	draw_set_transform(p, 0.0, Vector2(s, 1.0))
	# çizilmiş kareler varsa (sanat/kare/sican_0..5): yürüyüş döngüsü + parlayan göz
	if Pal.kare_anim(self, "kare/sican", 6, _adim * 0.5, Rect2(-4, -17, 0, 18)):
		Ciz.daire(self, Vector2(12.5, -7.6), 1.1, Pal.g(1.4))
		draw_set_transform(Vector2.ZERO)
		return
	# kuyruk: dalgalanan ince eğri
	var kuy := PackedVector2Array()
	for i in 8:
		var u := float(i) / 7.0
		kuy.append(Vector2(-10.0 - u * 20.0, -4.0 - u * 3.0 + sin(_t * 9.0 + u * 4.0) * 2.5 * u))
	Ciz.egri(self, kuy, Pal.g(0.22), 1.4)
	# gövde: uzun, kambur
	Ciz.daire(self, Vector2(-3, -6.5 - kos * 1.0), 7.0, Pal.g(0.06))
	Ciz.daire(self, Vector2(4, -6.0 - kos * 0.5), 5.5, Pal.g(0.06))
	# kafa ve burun
	Ciz.daire(self, Vector2(10 + koku * 0.5, -6.5), 3.8, Pal.g(0.07))
	draw_colored_polygon(PackedVector2Array([Vector2(12 + koku, -8.5), Vector2(18 + koku, -5.5), Vector2(12 + koku, -4.0)]), Pal.g(0.07))
	Ciz.daire(self, Vector2(18 + koku, -5.6), 1.0, Pal.g(0.35))
	# kulak ve göz (göz ışıkta parlar)
	Ciz.daire(self, Vector2(8, -10.5), 2.2, Pal.g(0.15))
	Ciz.daire(self, Vector2(12.5 + koku * 0.5, -7.6), 1.1, Pal.g(1.4))
	# bıyık
	draw_line(Vector2(16 + koku, -6), Vector2(21 + koku, -8), Pal.g(0.4, 0.6), 1.0)
	draw_line(Vector2(16 + koku, -5), Vector2(21 + koku, -4), Pal.g(0.4, 0.6), 1.0)
	# bacaklar: koşarken çapraz
	var b := sin(_adim * PI) * 3.0
	draw_line(Vector2(-6, -2), Vector2(-6 - b, 0), Pal.g(0.1), 1.6)
	draw_line(Vector2(-1, -2), Vector2(-1 + b, 0), Pal.g(0.1), 1.6)
	draw_line(Vector2(5, -2), Vector2(5 + b, 0), Pal.g(0.1), 1.6)
	draw_line(Vector2(9, -2), Vector2(9 - b, 0), Pal.g(0.1), 1.6)
	# sırtında ışık payı
	Ciz.yay(self, Vector2(-3, -6.5 - kos), 7.0, PI * 1.15, PI * 1.75, 8, Pal.g(0.35, 0.8), 1.0)
	draw_set_transform(Vector2.ZERO)
