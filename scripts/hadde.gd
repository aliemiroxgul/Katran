@tool
extends Node2D
class_name Hadde
## Hadde (Bölüm 20): önüne çıkanı yassıltan dev silindir. Oyuncu tetik çizgisini geçince arkadan yuvarlanıp
## kovalar; hangi hâlde olursan ol ezer. Kontrol noktasına dönünce başa çekilir.
## Düğüm konumu = silindirin başlangıcı (zemin). x'ler yereldir.

@export var tetik_x := 260.0
@export var tetik_gen := 400.0
@export var son_x := 2000.0
@export var hiz := 165.0
@export var gecikme := 1.2
@export var r := 150.0
@export var uyari := "HADDE GELİYOR · KOŞ!"

var _t := 0.0
var _x := 0.0
var _d := 0.0
var _durum := 0
var _pl: Creature
var _son := Vector2.ZERO
var _toz: Array = []
var _gum := 0.0

func _ready() -> void:
	z_index = 7

func _basa() -> void:
	_durum = 0
	_x = 0.0
	_d = 0.0
	_toz.clear()

func _physics_process(delta: float) -> void:
	_t += delta
	if Engine.is_editor_hint():
		queue_redraw()
		return
	_pl = Mak.oyuncu(self, _pl)
	if _pl == null:
		return
	var lp := to_local(_pl.global_position)
	if _durum != 0 and _pl.global_position.distance_to(_son) > 90.0 and not _pl.in_pipe and not _pl.kilitli:
		_basa()
	_son = _pl.global_position
	match _durum:
		0:
			if lp.x > tetik_x and lp.x < tetik_x + tetik_gen and absf(lp.y) < 260.0:
				_durum = 1
				Hud.uyar(uyari, 1.8)
				Ses.cal("fark", _pl.global_position, 0.0)
				add_to_group("alarm")
		1:
			_d += delta
			Pal.add_shake(1.0)
			if _d > gecikme:
				_durum = 2
		2:
			# çok geride kalırsa biraz hızlanır: baskı hep hissedilsin
			var v := hiz * (1.45 if lp.x - _x > 520.0 else 1.0)
			_x = minf(son_x, _x + v * delta)
			Pal.add_shake(clampf(2.4 - (lp.x - _x) / 260.0, 0.4, 2.0))
			_gum -= delta
			if _gum <= 0.0:
				_gum = 0.42
				Ses.cal("pres", global_position + Vector2(_x, 0), -8.0, 0.15)
			if randf() < 40.0 * delta:
				_toz.append([Vector2(_x + r * 0.55 + randf_range(-20, 40), -randf_range(0, 14)), Vector2(randf_range(20, 190), randf_range(-230, -30)), 0.0, randf_range(0.4, 0.8), randf_range(2, 6)])
			if _x >= son_x:
				_durum = 3
				Pal.add_shake(6.0)
				Ses.cal("cokme", global_position + Vector2(_x, 0), 4.0)
				remove_from_group("alarm")
	if _durum == 0 and is_in_group("alarm"):
		remove_from_group("alarm")
	if _durum == 2 and lp.y > -r * 2.0 - 30.0 and lp.y < 80.0:
		var g := Mak.govde(_pl)
		var m := global_position + Vector2(_x, -r)
		var en := Vector2(clampf(m.x, g.position.x, g.end.x), clampf(m.y, g.position.y, g.end.y))
		if en.distance_to(m) < r - 8.0 or lp.x < _x - 10.0:
			_pl.makine_oldur()
	for k in _toz:
		k[2] += delta
		k[1].y += 600.0 * delta
		k[0] += k[1] * delta
	_toz = _toz.filter(func(k): return k[2] < k[3])
	if Rect2(global_position + Vector2(_x - r - 60, -r * 2.0 - 60), Vector2(r * 2.0 + 160, r * 2.0 + 90)).intersects(Pal.view_rect(self)):
		queue_redraw()

func _draw() -> void:
	var m := Vector2(_x, -r)
	var a := _x / r
	Ciz.daire(self, m + Vector2(6, 6), r + 4.0, Pal.g(0.0, 0.5))
	if Pal.tex("kare/hadde"):
		draw_set_transform(m, a, Vector2.ONE)
		Pal.kare(self, "kare/hadde", Rect2(-r, -r, r * 2.0, r * 2.0))
		draw_set_transform(Vector2.ZERO)
	else:
		Ciz.daire(self, m, r, Pal.g(0.1))
		for i in 28:   # yiv dişleri
			var v := Vector2.from_angle(a + TAU * i / 28.0)
			draw_line(m + v * (r - 14.0), m + v * r, Pal.g(0.34), 7.0)
		Ciz.yay(self, m, r - 16.0, 0.0, TAU, 60, Pal.g(0.3), 4.0)
		Ciz.daire(self, m, r - 24.0, Pal.g(0.055))
		for i in 6:
			var v := Vector2.from_angle(a + TAU * i / 6.0)
			draw_line(m + v * 34.0, m + v * (r - 24.0), Pal.g(0.17), 18.0)
			Ciz.daire(self, m + v * (r * 0.52), 6.0, Pal.g(0.4))
		Mak.disli(self, m, 42.0, 12, a, 0.24)
	Ciz.yay(self, m, r - 2.0, -PI * 0.62, -PI * 0.12, 30, Pal.g(0.85, 0.8), 2.5)
	# göz gibi iki ikaz lambası (dönmez)
	var y := 0.5 + 0.5 * sin(_t * 9.0)
	Mak.lamba(self, m + Vector2(-13, -4), 6.0, y if _durum > 0 else 0.2)
	Mak.lamba(self, m + Vector2(13, -4), 6.0, y if _durum > 0 else 0.2)
	for k in _toz:
		draw_rect(Rect2(k[0], Vector2(k[4], k[4])), Pal.g(0.35, 1.0 - k[2] / k[3]))
