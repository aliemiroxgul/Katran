@tool
extends StaticBody2D
class_name Yolcu
## Peronda dolaşan yolcu silüeti. Işık ışınlarını keser (katman 1): arkasında gölge cebi oluşur.
## Katran'la çarpışmaz (içinden geçer); yalnız gölgesi işe yarar. Uçlarda durup saatine bakar, döner.
## Düğüm konumu = başlangıçta ayaklarının bastığı yer; sınırlar yerel x.

@export var sinir := Vector2(-200, 200)
@export var hiz := 40.0
@export var yon := 1.0
@export_enum("Paltolu", "Semsiyeli", "Cantali", "Sapkali") var tip := 0
@export var baslangic := 0.0

const BOY := 124.0

var _x := 0.0
var _t := 0.0
var _bekle := 0.0
var _adim := 0.0
var _taban := Vector2.ZERO
var _istisna := false

func _ready() -> void:
	_taban = position
	_x = baslangic
	_t = randf() * 5.0
	collision_layer = 1
	collision_mask = 0
	# insan biçimli gövde: ışığı silüet şeklinde keser (gölgesi de insan şeklinde düşer)
	var c := CollisionPolygon2D.new()
	c.polygon = PackedVector2Array([Vector2(-8, -124), Vector2(9, -124), Vector2(10, -108), Vector2(13, -101),
		Vector2(16, -36), Vector2(8, -36), Vector2(8, 0), Vector2(-8, 0), Vector2(-8, -36), Vector2(-15, -36),
		Vector2(-12, -101), Vector2(-9, -108)])
	add_child(c)
	z_index = 1
	position = _taban + Vector2(_x, 0)

func _physics_process(delta: float) -> void:
	_t += delta
	if Engine.is_editor_hint():
		queue_redraw()
		return
	if not _istisna:
		var pl := get_tree().get_first_node_in_group("player") as PhysicsBody2D
		if pl:
			pl.add_collision_exception_with(self)
			_istisna = true
	var v := 0.0
	if _bekle > 0.0:
		_bekle -= delta
	else:
		v = hiz
		_x += yon * hiz * delta
		if _x > sinir.y or _x < sinir.x:
			_x = clampf(_x, sinir.x, sinir.y)
			yon = -yon
			_bekle = randf_range(1.0, 2.4)
		elif randf() < 0.08 * delta:
			_bekle = randf_range(0.6, 1.3)
	_adim += v * delta * 0.045
	position = _taban + Vector2(_x, 0)
	if Rect2(global_position - Vector2(40, BOY + 20), Vector2(80, BOY + 30)).intersects(Pal.view_rect(self)):
		queue_redraw()

func _draw() -> void:
	var s := signf(yon) if yon != 0.0 else 1.0
	var yuru := _bekle <= 0.0
	var b := sin(_adim * TAU) if yuru else 0.0
	var bob := absf(b) * 2.0
	var koyu := Pal.g(0.1)
	var kenar := Pal.g(0.8, 0.95)
	draw_set_transform(Vector2(0, -bob), 0.0, Vector2(s, 1.0))
	# bacaklar: adımda çapraz
	var dl := b * 9.0
	draw_line(Vector2(-4, -40), Vector2(-4 + dl, -2 + bob), koyu, 7.0)
	draw_line(Vector2(4, -40), Vector2(4 - dl, -2 + bob), koyu, 7.0)
	draw_rect(Rect2(-8 + dl, -4 + bob, 13, 4), koyu)
	draw_rect(Rect2(0 - dl, -4 + bob, 13, 4), koyu)
	# palto: aşağı genişleyen gövde
	var govde := PackedVector2Array([Vector2(-11, -98), Vector2(12, -98), Vector2(16, -36), Vector2(-15, -36)])
	if tip == 1:
		govde = PackedVector2Array([Vector2(-10, -98), Vector2(11, -98), Vector2(19, -30), Vector2(-18, -30)])
	draw_colored_polygon(govde, koyu)
	# omuz ve kafa
	Ciz.daire(self, Vector2(0, -97), 11.0, koyu)
	draw_rect(Rect2(-3, -110, 7, 8), koyu)
	Ciz.daire(self, Vector2(1, -116), 8.5, koyu)
	# kollar
	var kol := b * 0.35 if yuru else 0.0
	var omuz := Vector2(0, -94)
	var el := omuz + Vector2(sin(kol) * 30.0, cos(kol) * 30.0)
	match tip:
		1:
			# şemsiye: kapalı, bastonu yere vuruyor
			el = omuz + Vector2(13, 26)
			draw_line(omuz, el, koyu, 6.0)
			draw_line(el + Vector2(2, -6), el + Vector2(10, 40 + bob), Pal.g(0.06), 2.0)
			draw_colored_polygon(PackedVector2Array([el + Vector2(1, -2), el + Vector2(6, -2), el + Vector2(9, 26), el + Vector2(4, 30)]), koyu)
		2:
			# çanta
			draw_line(omuz, el, koyu, 6.0)
			draw_rect(Rect2(el.x - 9, el.y, 20, 15), Pal.g(0.05))
			draw_rect(Rect2(el.x - 3, el.y - 4, 8, 4), Pal.g(0.05), false, 1.5)
		_:
			draw_line(omuz, el, koyu, 6.0)
	if not yuru:
		# bekliyor: kolunu kaldırıp saatine bakar
		draw_line(omuz + Vector2(-2, 0), omuz + Vector2(14, 4), koyu, 6.0)
		draw_line(omuz + Vector2(14, 4), omuz + Vector2(10, -10), koyu, 5.0)
		Ciz.daire(self, omuz + Vector2(10, -10), 1.8, Pal.g(0.8, 0.8 if fmod(_t, 1.0) < 0.5 else 0.3))
	# şapka
	if tip == 3 or tip == 0:
		draw_rect(Rect2(-12, -122, 25, 3), koyu)
		draw_rect(Rect2(-7, -132, 15, 11), koyu)
	# omuzdan aşağı ince kenar ışığı (tavan lambası arkadan vurur)
	draw_line(govde[1], govde[2], Pal.g(0.4, 0.7), 1.0)
	draw_line(govde[0], govde[3], Pal.g(0.25, 0.6), 1.0)
	# yakada ve şapkada tavan ışığı payı
	draw_line(Vector2(-11, -98), Vector2(12, -98), kenar, 1.2)
	Ciz.yay(self, Vector2(1, -116), 8.5, PI * 1.1, PI * 1.9, 8, kenar, 1.2)
	if tip == 3 or tip == 0:
		draw_line(Vector2(-7, -132), Vector2(8, -132), kenar, 1.2)
	draw_set_transform(Vector2.ZERO)
	# ayak altı gölge
	draw_colored_polygon(PackedVector2Array([Vector2(-18, 0), Vector2(18, 0), Vector2(14, 3), Vector2(-14, 3)]), Pal.g(0.0, 0.5))
