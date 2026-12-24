@tool
extends Node2D
class_name BuzMakinesi
## Buz makinesi (Bölüm 13): kumandasına E ile basılınca (ya da `dongu` ise kendi vardiyasıyla) soğuk
## püskürtüp su yüzeyini dondurur. Buz kaygandır, bir süre sonra çatlayıp erir. Buza değen SIVI Katran
## anında katılaşır. Düğüm konumu = su yüzeyinin sol ucu (buzun üstü); suyu SuHavuzu ayrıca koyar.

@export var genislik := 500.0
@export var sure := 7.0
## Kumandanın yeri (yerel, zemin).
@export var kol := Vector2(-60, 0)
@export var dongu := false
@export var dongu_ara := 3.0
@export var faz := 0.0
const DONMA := 0.7
const CATLAK := 1.7

var _t := 0.0
var _st := -1.0      # >= 0: buz yaşı
var _govde: StaticBody2D
var _col: CollisionShape2D
var _pl: Creature
var _yakin := false
var _ogret := false
var _cizgi := PackedVector2Array()
var _par: Array = []

func _ready() -> void:
	z_index = 5
	_govde = StaticBody2D.new()
	_govde.collision_layer = 1
	_govde.collision_mask = 0
	_col = CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(genislik, 18)
	_col.shape = r
	_col.position = Vector2(genislik * 0.5, 9)
	_col.disabled = true
	_govde.add_child(_col)
	add_child(_govde)
	var g := RandomNumberGenerator.new()
	g.seed = int(genislik) + int(position.x)
	var x := 0.0
	while x < genislik:
		_cizgi.append(Vector2(x, g.randf_range(2, 16)))
		x += g.randf_range(18, 40)
	if dongu:
		_t = faz

func buz_var() -> bool:
	return _st >= 0.0

func calistir() -> void:
	if _st >= 0.0 and _st < sure - CATLAK:
		return
	_st = 0.0
	_col.set_deferred("disabled", false)
	Ses.cal("ak_don", global_position + Vector2(genislik * 0.5, 0), 4.0)
	Ses.cal("gaz", global_position, 0.0)

func set_power(_a: bool) -> void:
	calistir()

func _physics_process(delta: float) -> void:
	_t += delta
	if Engine.is_editor_hint():
		queue_redraw()
		return
	_pl = Mak.oyuncu(self, _pl)
	var gor := Rect2(global_position + Vector2(-140, -220), Vector2(genislik + 280, 300)).intersects(Pal.view_rect(self))
	if dongu and _st < 0.0:
		if fmod(_t, sure + dongu_ara) < delta * 1.5:
			calistir()
	if _st >= 0.0:
		var once := _st
		_st += delta
		if once < sure - CATLAK and _st >= sure - CATLAK and gor:
			Ses.cal("catirti", global_position + Vector2(genislik * 0.5, 0))
		if _st >= sure:
			_st = -1.0
			_col.set_deferred("disabled", true)
			if gor:
				Ses.cal("cokme", global_position + Vector2(genislik * 0.5, 0), -4.0)
			for i in 26:
				_par.append([Vector2(randf() * genislik, randf_range(0, 14)), Vector2(randf_range(-40, 40), randf_range(-110, -20)), 0.0, 0.9])
	if _pl:
		var lp := to_local(_pl.global_position)
		if _st >= 0.0 and lp.x > 0.0 and lp.x < genislik and lp.y > -8.0 and lp.y < 8.0:
			_pl.kaygan = true
			if _pl.form == Creature.Form.LIQUID and not _pl.in_light:
				_pl.force_solid()
			if _pl.form == Creature.Form.SOLID and _pl.sicakta:   # sıcak odada bile buzun üstü serin; inince 2 sn'lik nefes
				_pl.serin = maxf(_pl.serin, 2.2)
		if not dongu:
			var d := lp - kol
			var y := absf(d.x) < 46.0 and absf(d.y) < 40.0
			if y and not _yakin:
				_ogret = Oyun.ogret_izin("buz", Oyun.ogret_kaynak(self))
			_yakin = y
			if y and _pl.form == Creature.Form.SOLID and Oyun.tus("interact"):
				_pl.play_pull()
				Ses.cal("kol", global_position + kol)
				calistir()
	for p in _par:
		p[2] += delta
		p[1].y += 400.0 * delta
		p[0] += p[1] * delta
	_par = _par.filter(func(p): return p[2] < p[3])
	if gor:
		queue_redraw()

func _draw() -> void:
	# tavandan inen püskürtücü boru
	draw_rect(Rect2(0, -200, genislik, 10), Pal.g(0.14))
	draw_line(Vector2(0, -200), Vector2(genislik, -200), Pal.g(0.4), 1.5)
	var x := 30.0
	while x < genislik:
		draw_colored_polygon(PackedVector2Array([Vector2(x - 5, -190), Vector2(x + 5, -190), Vector2(x + 9, -178), Vector2(x - 9, -178)]), Pal.g(0.3))
		if _st >= 0.0 and _st < DONMA + 0.4:
			for i in 4:
				var u := fposmod(_t * 3.0 + i * 0.25 + x * 0.01, 1.0)
				Ciz.daire(self, Vector2(x + sin(u * 9.0 + x) * 10.0, -175 + u * 170.0), 6.0 + u * 12.0, Pal.g(1.0, 0.11 * (1.0 - u)))
		x += 70.0
	if _st >= 0.0:
		var a := clampf(_st / DONMA, 0.0, 1.0)
		var w := genislik * (1.0 - pow(1.0 - a, 3.0))
		var kal := clampf((sure - _st) / CATLAK, 0.0, 1.0)
		var tit := Vector2(sin(_t * 60.0), 0) * (1.0 - kal) * 1.2
		draw_rect(Rect2(tit, Vector2(w, 18)), Pal.g(0.72, 0.62))
		draw_rect(Rect2(tit, Vector2(w, 3)), Pal.g(1.25, 0.9))
		for i in _cizgi.size() - 1:
			if _cizgi[i + 1].x < w:
				draw_line(_cizgi[i] + tit, _cizgi[i + 1] + tit, Pal.g(1.0 if kal > 0.99 else 0.02, 0.25 if kal > 0.99 else 0.3 + 0.7 * (1.0 - kal)), 1.0 + 2.0 * (1.0 - kal))
		var pr := fposmod(_t * 160.0, genislik + 200.0) - 100.0   # buzun üstünde gezen parıltı
		if pr > 0.0 and pr < w - 30.0:
			draw_line(Vector2(pr, 1), Vector2(pr + 30.0, 1), Pal.g(1.8, 0.8), 2.0)
	for p in _par:
		draw_rect(Rect2(p[0], Vector2(5, 4)), Pal.g(0.9, 1.0 - p[2] / p[3]))
	if not dongu:
		var k := kol
		if not Pal.kare(self, "kare/buz_kumanda", Rect2(k.x - 22, k.y - 62, 44, 62)):
			Mak.celik(self, Rect2(k.x - 18, k.y - 54, 36, 54))
			draw_rect(Rect2(k.x - 12, k.y - 46, 24, 16), Pal.g(0.03))
			for i in 3:   # kar tanesi
				var v := Vector2.from_angle(i * PI / 3.0) * 6.5
				draw_line(k + Vector2(0, -38) - v, k + Vector2(0, -38) + v, Pal.g(1.3), 1.5)
			Mak.celik(self, Rect2(k.x - 9, k.y - 24, 18, 12), 1.4, false)
		if _st >= 0.0:
			draw_rect(Rect2(k.x - 12, k.y - 60, 24.0 * (1.0 - _st / sure), 3), Pal.g(1.5))
		else:
			Mak.lamba(self, k + Vector2(12, -60), 3.0, 0.5 + 0.5 * sin(_t * 4.0))
		if _yakin and _ogret and _st < 0.0:
			Mak.e_ipucu(self, k + Vector2(0, -78), "dondur")
