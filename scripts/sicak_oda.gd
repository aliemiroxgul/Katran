@tool
extends Area2D
class_name SicakOda
## Sıcak oda: içinde katı kendiliğinden erir, sıvı beklemekle katılaşamaz. Katı kalmak gereken yerlere
## (kol, plaka, kasa) konur; çıkış yolu yakındaki Sogutucu. Konum = zeminin ortası, alan yukarı uzanır.

@export var size := Vector2(600, 260):
	set(v):
		size = v
		_sync()
## Duvardaki "SICAK" levhasının yeri (yerel; sol üst köşeye göre). Boşsa sol üst köşe.
@export var levha := Vector2(-1, -1)

var _col: CollisionShape2D
var _t := 0.0
var _icerde := false
static var _sicak_doku: Texture2D

func _ready() -> void:
	set_meta("ses_dongu", "ocak")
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
		Hud.uyar("ODA ÇOK SICAK", 1.6)
	_icerde = var_mi
	var gr := Rect2(global_position + Vector2(-size.x * 0.5, -size.y), size)
	if gr.intersects(Pal.view_rect(self)):
		queue_redraw()

const SICAK := Color(1.0, 0.52, 0.24)

func _draw() -> void:
	var hw := size.x * 0.5
	var nefes := 0.5 + 0.5 * sin(_t * 1.6)
	# zeminden yükselen turuncu sıcaklık
	var sc := SICAK
	sc.a = 0.16 + 0.06 * nefes
	draw_texture_rect(_doku(), Rect2(-hw, -size.y * 0.55, size.x, size.y * 0.55), false, sc)
	var zc := Color(SICAK.r * 1.6, SICAK.g * 1.4, SICAK.b, 0.55 + 0.2 * nefes)
	draw_rect(Rect2(-hw, -2.0, size.x, 2.0), zc)
	# ısı dalgalanması: yükselip sönen kıvrımlı çizgiler
	var n := int(size.x / 46.0)
	for i in n:
		var x0 := -hw + (i + 0.5) * size.x / n + sin(i * 7.3) * 12.0
		var hiz := 38.0 + fmod(i * 13.7, 22.0)
		var faz := fmod(_t * hiz + i * 61.0, size.y * 0.8)
		var pts := PackedVector2Array()
		for k in 7:
			var y := -faz - k * 7.0
			pts.append(Vector2(x0 + sin(y * 0.09 + _t * 3.0 + i) * 4.0, y))
		var u := faz / (size.y * 0.8)
		var c := SICAK
		c.a = 0.32 * sin(u * PI)
		Ciz.egri(self, pts, c, 1.2)
	# duvarda uyarı levhası: termometre ve SICAK
	var lp := levha if levha.x >= 0.0 else Vector2(26, 50)
	var p := Vector2(-hw, -size.y) + lp
	var kutu := Rect2(p, Vector2(84, 30))
	draw_rect(kutu, Color(0.06, 0.04, 0.03, 0.92))
	Ciz.cerceve(self, kutu, Color(SICAK.r * 1.4, SICAK.g * 1.2, SICAK.b, 0.8), 1.2)
	var tp := p + Vector2(14, 6)
	draw_rect(Rect2(tp + Vector2(-2, 0), Vector2(4, 13)), Pal.g(0.25))
	var dol := 0.65 + 0.3 * nefes
	var tc := Color(SICAK.r * 2.0, SICAK.g * 1.5, SICAK.b, 1.0)
	draw_rect(Rect2(tp + Vector2(-1, 13.0 - 12.0 * dol), Vector2(2, 12.0 * dol)), tc)
	Ciz.daire(self, tp + Vector2(0, 16), 3.6, tc)
	if not Engine.is_editor_hint():
		draw_string(Pal.font(700, 2), p + Vector2(28, 21), "SICAK", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, tc)
