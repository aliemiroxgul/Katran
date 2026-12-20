@tool
extends Node2D
class_name Vana
## Kuledeki tahliye vanası: E ile çevrilince sel bir süre yükselmez. Sonra bir süre soğur.
## Düğüm konumu = vananın durduğu zemin noktası.

@export var sel_path: NodePath
@export var sure := 7.0
@export var bekleme := 6.0

var _t := 0.0
var _aci := 0.0
var _hazir := 0.0
var _pl: Creature
var _sel: Node
var _ogret := -1   # -1 karar verilmedi; E yazısı yalnız ilk iki vanada

func _ready() -> void:
	z_index = 1

func _physics_process(delta: float) -> void:
	_t += delta
	if Engine.is_editor_hint():
		queue_redraw()
		return
	if _pl == null or not is_instance_valid(_pl):
		_pl = get_tree().get_first_node_in_group("player")
	if _sel == null:
		_sel = get_node_or_null(sel_path)
	_hazir = maxf(0.0, _hazir - delta)
	var donuyor: bool = _sel != null and _sel.durdu() > 0.0
	if donuyor:
		_aci += delta * 5.0
	if _pl and _sel and _hazir <= 0.0 and not _pl.kilitli:
		var d := _pl.global_position - global_position
		if absf(d.x) < 40.0 and absf(d.y) < 30.0 and Oyun.tus("interact"):
			_sel.dur(sure)
			_hazir = sure + bekleme
			Ses.cal("salter", global_position, 2.0)
			Ses.cal("buhar" if false else "yogus", global_position, -2.0)
			Hud.uyar("VANA AÇILDI · su %d sn duruyor" % int(sure), 2.0)
	if Rect2(global_position - Vector2(60, 90), Vector2(120, 100)).intersects(Pal.view_rect(self)):
		queue_redraw()

func _draw() -> void:
	# boru ve vana gövdesi
	if not Pal.kare(self, "kare/vana_govde", Rect2(-14, -72, 28, 72)):
		draw_rect(Rect2(-6, -70, 12, 70), Pal.g(0.12))
		draw_line(Vector2(-6, -70), Vector2(-6, 0), Pal.g(0.3), 1.0)
		draw_rect(Rect2(-12, -46, 24, 14), Pal.g(0.18))
	# çark: dört kollu, döner
	var m := Vector2(0, -54)
	if Pal.tex("kare/vana_cark"):
		draw_set_transform(m, _aci, Vector2.ONE)
		Pal.kare(self, "kare/vana_cark", Rect2(-18, -18, 36, 36))
		draw_set_transform(Vector2.ZERO)
	else:
		Ciz.yay(self, m, 16.0, 0.0, TAU, 20, Pal.g(0.5), 3.0)
		for k in 4:
			var a := _aci + k * PI * 0.5
			draw_line(m, m + Vector2.from_angle(a) * 15.0, Pal.g(0.45), 2.0)
		Ciz.daire(self, m, 3.5, Pal.g(0.6))
	# durum: hazırsa nabız atan halka, beklemedeyse sönük dolum yayı
	if _hazir <= 0.0:
		var n := 0.5 + 0.5 * sin(_t * 4.0)
		Ciz.yay(self, m, 22.0 + 2.0 * n, 0.0, TAU, 24, Pal.g(1.2, 0.3 + 0.4 * n), 1.2)
		if _pl:
			var d := _pl.global_position - global_position
			if absf(d.x) < 40.0 and absf(d.y) < 30.0 and _ogret < 0:
				_ogret = int(Oyun.ogret_izin("vana", Oyun.ogret_kaynak(self)))
			if absf(d.x) < 40.0 and absf(d.y) < 30.0 and _ogret == 1:
				draw_string(Pal.font(600, 1), Vector2(-5, -82), "E", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Pal.g(1.2, 0.6 + 0.4 * sin(_t * 6.0)))
	else:
		var k := 1.0 - _hazir / (sure + bekleme)
		Ciz.yay(self, m, 22.0, -PI * 0.5, -PI * 0.5 + TAU * k, 24, Pal.g(0.6, 0.6), 1.5)
	# su duruyorken borudan buhar tıslar
	if _sel and _sel.durdu() > 0.0:
		for i in 3:
			var u := fmod(_t * 1.5 + i * 0.33, 1.0)
			Ciz.daire(self, Vector2(10 + u * 20.0, -60 - u * 30.0), 3.0 + u * 5.0, Pal.g(0.8, 0.3 * (1.0 - u)))
