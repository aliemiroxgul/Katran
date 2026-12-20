@tool
extends Node2D
class_name Pota
## Tavandaki raydan sarkan döküm potası. Arada bir eğilip akkor metal döker: dökülen sütun
## altından geçen her hâli yakar. Eğilmeden önce kenarından damlar ve gıcırdar (uyarı).
## Düğüm konumu = potanın asıldığı nokta. Sütun aşağıda `boy` kadar uzanır.

@export var boy := 520.0
@export var aralik := 4.2
@export var dokme := 1.3
@export var faz := 0.0

const UYARI := 0.9

var _t := 0.0
var _pl: Creature
var _dam: Array = []

func _ready() -> void:
	z_index = 4
	_t = faz

func _evre() -> float:
	return fmod(_t, aralik)

func dokuyor() -> bool:
	var e := _evre()
	return e > aralik - dokme

func _egim() -> float:
	var e := _evre()
	var bas := aralik - dokme - UYARI
	if e < bas:
		return 0.0
	if e < aralik - dokme:
		return (e - bas) / UYARI * 0.9
	return 0.9 + 0.08 * sin(_t * 30.0)

func _agiz() -> Vector2:
	return Vector2(38, 4).rotated(_egim())

func _physics_process(delta: float) -> void:
	_t += delta
	if Engine.is_editor_hint():
		queue_redraw()
		return
	if _pl == null or not is_instance_valid(_pl):
		_pl = get_tree().get_first_node_in_group("player")
	var agiz := _agiz()
	if dokuyor() and _pl and not _pl.finished and not _pl.kilitli:
		var lp := to_local(_pl.global_position)
		if absf(lp.x - agiz.x) < 22.0 and lp.y > agiz.y and lp.y - 50.0 < agiz.y + boy:
			Ses.cal("eri", _pl.global_position, 3.0)
			Pal.add_shake(2.5)
			_pl.respawn()
	var e := _evre()
	if e > aralik - dokme - UYARI and not dokuyor() and randf() < 8.0 * delta:
		_dam.append([agiz, 0.0])
	if dokuyor() and absf(e - (aralik - dokme)) < delta * 1.5:
		Ses.cal("dalga", global_position + agiz + Vector2(0, boy * 0.5), -2.0)
	for d in _dam:
		d[1] += delta
	_dam = _dam.filter(func(d): return d[1] < 1.2)
	if Rect2(global_position + Vector2(-80, -60), Vector2(160, boy + 120)).intersects(Pal.view_rect(self)):
		queue_redraw()

func _draw() -> void:
	var a := _egim()
	# askı: zincir ve kanca
	var y := -60.0
	while y < -4.0:
		Ciz.yay(self, Vector2(0, y + 4), 4.0, 0.0, TAU, 8, Pal.g(0.3), 1.5)
		y += 9.0
	draw_set_transform(Vector2(0, 0), a, Vector2.ONE)
	# kova: aşağı daralan kalın gövde, akkor ağız
	if not Pal.kare(self, "kare/pota", Rect2(-38, -8, 76, 72)):
		var govde := PackedVector2Array([Vector2(-30, 4), Vector2(30, 4), Vector2(24, 62), Vector2(-24, 62)])
		draw_colored_polygon(govde, Pal.g(0.12))
		draw_polyline(PackedVector2Array([govde[0], govde[1], govde[2], govde[3], govde[0]]), Pal.g(0.35), 2.0)
		draw_line(Vector2(-34, 0), Vector2(34, 0), Pal.g(0.3), 4.0)
	draw_rect(Rect2(-26, 2, 52, 6), Pal.g(1.8, 0.85))
	# dökme ağzı (gaga)
	draw_colored_polygon(PackedVector2Array([Vector2(26, 4), Vector2(40, -2), Vector2(32, 12)]), Pal.g(0.14))
	for i in 3:
		draw_line(Vector2(-22 + i * 22, 20), Vector2(-20 + i * 22, 56), Pal.g(0.22), 1.0)
	draw_set_transform(Vector2.ZERO)
	var agiz := _agiz()
	# uyarı damlaları
	for d in _dam:
		var p: Vector2 = agiz + Vector2(0, 0.5 * 900.0 * d[1] * d[1])
		Ciz.daire(self, p, 2.0, Pal.g(2.2, 1.0 - d[1] / 1.2))
	if dokuyor():
		# akkor sütun: kenarda kıvrılan, ortada en parlak
		var son := agiz.y + boy
		for k in 3:
			var w := 11.0 - k * 4.0
			var pts := PackedVector2Array()
			var yy := agiz.y
			while yy < son:
				pts.append(Vector2(agiz.x + sin(yy * 0.05 + _t * 14.0) * 2.0 * (1.0 + k), yy))
				yy += 20.0
			pts.append(Vector2(agiz.x, son))
			Ciz.egri(self, pts, Pal.g(0.9 + k * 0.45, 0.55 + k * 0.2), w)
		var pd := Kalip._puf_doku()
		draw_texture_rect(pd, Rect2(Vector2(agiz.x, son) - Vector2(60, 30), Vector2(120, 60)), false, Pal.g(1.4, 0.45))
		draw_texture_rect(pd, Rect2(Vector2(agiz.x, agiz.y + boy * 0.5) - Vector2(34, boy * 0.55), Vector2(68, boy * 1.1)), false, Pal.g(1.0, 0.1))
