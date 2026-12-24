@tool
extends Node2D
class_name Volan
## Volan (Bölüm 14): ağır dönen dev çark. Kollarının ucundaki sepetlere binilir; sepetler hep düz durur.
## Düğüm konumu = çarkın ortası. hiz radyan/sn (+ saat yönü). Doku (varsa): kare/volan (ortalı, döner).

@export var yaricap := 150.0
@export var hiz := 0.6
@export var adet := 4
@export var plaka := 84.0
@export var faz := 0.0

var _t := 0.0
var _p: Array[AnimatableBody2D] = []

func _ready() -> void:
	for i in adet:
		var b := AnimatableBody2D.new()
		b.sync_to_physics = true
		b.collision_layer = 1
		b.collision_mask = 0
		var c := CollisionShape2D.new()
		var r := RectangleShape2D.new()
		r.size = Vector2(plaka, 12)
		c.shape = r
		c.position = Vector2(0, 6)
		c.one_way_collision = true
		b.add_child(c)
		b.position = yer(i, 0.0)
		add_child(b)
		_p.append(b)

## i. sepetin `ileri` saniye sonraki yeri (yerel).
func yer(i: int, ileri := 0.0) -> Vector2:
	return Vector2.from_angle(faz + (_t + ileri) * hiz + TAU * i / adet) * yaricap

func _physics_process(delta: float) -> void:
	_t += delta
	for i in adet:
		_p[i].position = yer(i)
	if Engine.is_editor_hint() or Rect2(global_position - Vector2.ONE * (yaricap + 80), Vector2.ONE * (yaricap + 80) * 2.0).intersects(Pal.view_rect(self)):
		queue_redraw()

func _draw() -> void:
	var a := faz + _t * hiz
	# ayak
	draw_colored_polygon(PackedVector2Array([Vector2(-10, 0), Vector2(10, 0), Vector2(34, yaricap + 70), Vector2(-34, yaricap + 70)]), Pal.g(0.06))
	if Pal.tex("kare/volan"):
		draw_set_transform(Vector2.ZERO, a, Vector2.ONE)
		Pal.kare(self, "kare/volan", Rect2(-yaricap, -yaricap, yaricap * 2.0, yaricap * 2.0))
		draw_set_transform(Vector2.ZERO)
	else:
		Ciz.yay(self, Vector2.ZERO, yaricap, 0.0, TAU, 64, Pal.g(0.03), 16.0)
		Ciz.yay(self, Vector2.ZERO, yaricap, 0.0, TAU, 64, Pal.g(0.34), 11.0)
		Ciz.yay(self, Vector2.ZERO, yaricap - 4.0, 0.0, TAU, 64, Pal.g(0.8, 0.7), 1.5)
		for i in adet * 2:
			var v := Vector2.from_angle(a + TAU * i / (adet * 2.0))
			draw_line(v * 20.0, v * yaricap, Pal.g(0.03), 11.0 if i % 2 == 0 else 6.0)
			draw_line(v * 20.0, v * yaricap, Pal.g(0.2), 7.0 if i % 2 == 0 else 3.0)
		for i in 24:
			Ciz.daire(self, Vector2.from_angle(a + TAU * i / 24.0) * yaricap, 2.0, Pal.g(0.55))
		Mak.disli(self, Vector2.ZERO, 40.0, 14, a, 0.34)
	Mak.disli(self, Vector2(52, 34), 24.0, 9, -a * 1.65 + 0.2, 0.28)
	for i in adet:
		var p := yer(i)
		draw_line(p + Vector2(0, -2), p + Vector2(0, 8), Pal.g(0.4), 4.0)
		Mak.celik(self, Rect2(p.x - plaka * 0.5, p.y, plaka, 12))
		draw_line(p + Vector2(-plaka * 0.5 + 4, 0), p + Vector2(plaka * 0.5 - 4, 0), Pal.g(1.25), 2.0)
