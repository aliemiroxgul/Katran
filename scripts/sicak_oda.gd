@tool
extends Area2D
class_name SicakOda
## Sıcak oda: tavandaki borulardan kızgın buhar fışkırır; içinde katı kendiliğinden erir, sıvı beklemekle
## katılaşamaz. Katı kalmak gereken yerlere (kol, şalter) konur; çıkış yolu yakındaki döküm kalıbı (Kalip).
## Konum = zeminin ortası, alan yukarı uzanır. Renksiz: sıcaklık beyaz buhar ve titreşimle okunur.
## Doku (varsa, sanat/codex_dokum): kare/buhar_boru (yatay dikişsiz boru), kare/sicak_levha (termometreli levha).

@export var size := Vector2(600, 260):
	set(v):
		size = v
		_sync()
## Duvardaki "SICAK" levhasının yeri (yerel; sol üst köşeye göre). Boşsa sol üst köşe.
@export var levha := Vector2(-1, -1)
## Tavan borusunun yüksekliği (zeminden). 0: odanın tepesi.
@export var boru_y := 0.0

var _col: CollisionShape2D
var _t := 0.0
var _icerde := false
var _buhar := []           # [konum, hız, yaş, ömür, boy]
static var _sicak_doku: Texture2D

func _ready() -> void:
	set_meta("ses_dongu", "ocak")
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	collision_layer = 0
	collision_mask = 4
	z_index = -2
	_col = CollisionShape2D.new()
	_col.shape = RectangleShape2D.new()
	add_child(_col)
	_sync()

## Ses sistemi "ocak" döngüsü için (lambalarla aynı arayüz): oda hep kızgın.
func glow_level() -> float:
	return 0.7

func lit() -> bool:
	return true

func _sync() -> void:
	if _col:
		(_col.shape as RectangleShape2D).size = size
		_col.position = Vector2(0.0, -size.y * 0.5)
	queue_redraw()

## Yerden yükselen sıcak hava: alttan üste sönen dikey doku (tek dörtgen).
static func _doku() -> Texture2D:
	if _sicak_doku == null:
		var gr := Gradient.new()
		gr.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
		gr.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 0.25), Color(1, 1, 1, 1)])
		var t := GradientTexture2D.new()
		t.gradient = gr
		t.fill_from = Vector2(0, 0)
		t.fill_to = Vector2(0, 1)
		t.width = 4
		t.height = 64
		_sicak_doku = t
	return _sicak_doku

func _physics_process(delta: float) -> void:
	_t += delta
	if Engine.is_editor_hint():
		queue_redraw()
		return
	var var_mi := false
	for b in get_overlapping_bodies():
		if b is Creature and not Pal.ters:
			b.sicak_oda = true
			var_mi = true
	if var_mi and not _icerde:
		Oyun.ogret_uyar("kalip", "ODA ÇOK SICAK · kalıba gir", 1.8, "ODA ÇOK SICAK")
	_icerde = var_mi
	var gr := Rect2(global_position + Vector2(-size.x * 0.5, -size.y), size)
	var gorunur := gr.intersects(Pal.view_rect(self))
	# borunun ağızlarından sırayla fışkıran buhar
	var by := _boru()
	var n := _agiz_sayisi()
	for i in n:
		var x := -size.x * 0.5 + (i + 0.5) * size.x / n
		var ac := fmod(_t * 0.55 + i * 0.37, 1.0) < 0.38
		if ac and gorunur and randf() < 22.0 * delta:
			_buhar.append([Vector2(x + randf_range(-3, 3), by + 8.0), Vector2(randf_range(-25, 25), randf_range(70, 140)), 0.0, randf_range(0.9, 1.5), randf_range(6, 11)])
	for b in _buhar:
		b[2] += delta
		b[0] += b[1] * delta
		b[1] *= 1.0 - 1.6 * delta
		b[1].y -= 30.0 * delta   # yavaşlayınca yükselir
	_buhar = _buhar.filter(func(b): return b[2] < b[3])
	if gorunur:
		queue_redraw()

func _boru() -> float:
	return -(boru_y if boru_y > 0.0 else size.y - 14.0)

func _agiz_sayisi() -> int:
	return maxi(2, int(size.x / 120.0))

func _draw() -> void:
	var hw := size.x * 0.5
	var nefes := 0.5 + 0.5 * sin(_t * 1.6)
	var by := _boru()
	# zeminden yükselen sıcak pus (beyaz, çok soluk)
	draw_texture_rect(_doku(), Rect2(-hw, -size.y * 0.5, size.x, size.y * 0.5), false, Pal.g(1.0, 0.07 + 0.03 * nefes))
	# kızgın zemin ızgarası: ince parlak çizgi ve yarıklar
	draw_rect(Rect2(-hw, -2.0, size.x, 2.0), Pal.g(0.9 + 0.4 * nefes, 0.55))
	var x := -hw + 6.0
	while x < hw - 6.0:
		draw_line(Vector2(x, -1.0), Vector2(x + 6.0, -1.0), Pal.g(0.05), 1.0)
		x += 14.0
	# ısı titreşimi
	var n := int(size.x / 46.0)
	for i in n:
		var x0 := -hw + (i + 0.5) * size.x / n + sin(i * 7.3) * 12.0
		var hiz := 38.0 + fmod(i * 13.7, 22.0)
		var faz := fmod(_t * hiz + i * 61.0, size.y * 0.75)
		var pts := PackedVector2Array()
		for k in 7:
			var y := -faz - k * 7.0
			pts.append(Vector2(x0 + sin(y * 0.09 + _t * 3.0 + i) * 4.0, y))
		var u := faz / (size.y * 0.75)
		Ciz.egri(self, pts, Pal.g(1.0, 0.16 * sin(u * PI)), 1.0)
	# tavan borusu, flanşlar ve ağızlar
	var bt := Pal.tex("kare/buhar_boru")
	if bt:
		var sc := 16.0 / bt.get_height()
		draw_set_transform(Vector2(-hw, by - 8.0), 0.0, Vector2(sc, sc))
		draw_texture_rect(bt, Rect2(Vector2.ZERO, Vector2(size.x / sc, bt.get_height())), true)
		draw_set_transform(Vector2.ZERO)
	else:
		draw_rect(Rect2(-hw, by - 5.0, size.x, 10.0), Pal.g(0.13))
		draw_line(Vector2(-hw, by - 5.0), Vector2(hw, by - 5.0), Pal.g(0.36), 1.0)
		draw_line(Vector2(-hw, by + 5.0), Vector2(hw, by + 5.0), Pal.g(0.05), 1.0)
	var na := _agiz_sayisi()
	for i in na:
		var ax := -hw + (i + 0.5) * size.x / na
		var ac := fmod(_t * 0.55 + i * 0.37, 1.0) < 0.38
		draw_rect(Rect2(ax - 7.0, by - 7.0, 14.0, 14.0), Pal.g(0.17))
		draw_rect(Rect2(ax - 3.0, by + 5.0, 6.0, 5.0), Pal.g(0.25))
		Ciz.daire(self, Vector2(ax, by + 11.0), 2.5, Pal.g(0.9 if ac else 0.3, 0.9))
	# buhar bulutları
	var pd := Kalip._puf_doku()
	for b in _buhar:
		var k: float = b[2] / b[3]
		var r: float = b[4] * (1.0 + 2.2 * k)
		draw_texture_rect(pd, Rect2(b[0] - Vector2(r, r), Vector2(r, r) * 2.0), false, Pal.g(0.95, 0.42 * (1.0 - k) * minf(1.0, k * 8.0)))
	# duvarda uyarı levhası: termometre ve SICAK (boyalı sac, renksiz)
	var lp := levha if levha.x >= 0.0 else Vector2(26, 40)
	var p := Vector2(-hw, -size.y) + lp
	var kutu := Rect2(p, Vector2(84, 30))
	var lt := Pal.tex("kare/sicak_levha")
	if lt:
		draw_texture_rect(lt, kutu, false)
		if not Engine.is_editor_hint():
			draw_string(Pal.font(700, 2), p + Vector2(30, 21), "SICAK", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Pal.g(0.08))
		return
	draw_rect(kutu, Pal.g(0.04, 0.95))
	Ciz.cerceve(self, kutu, Pal.g(0.55), 1.2)
	var tp := p + Vector2(14, 6)
	draw_rect(Rect2(tp + Vector2(-2, 0), Vector2(4, 13)), Pal.g(0.25))
	var dol := 0.65 + 0.3 * nefes
	draw_rect(Rect2(tp + Vector2(-1, 13.0 - 12.0 * dol), Vector2(2, 12.0 * dol)), Pal.g(1.3))
	Ciz.daire(self, tp + Vector2(0, 16), 3.6, Pal.g(1.3))
	if not Engine.is_editor_hint():
		draw_string(Pal.font(700, 2), p + Vector2(28, 21), "SICAK", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Pal.g(1.15))
