@tool
extends Node2D
class_name VincKancasi
## Tavan rayında gidip gelen vinç arabası; halatın ucundaki çelik plakaya binilir.
## Uçlarda bir an durur. Düğüm konumu = raydaki sol uç noktası; plaka `plaka_y` kadar aşağıda.

@export var mesafe := 320.0
@export var hiz := 90.0
@export var bekle := 0.7
@export var plaka_y := 330.0
@export var plaka_gen := 76.0
@export var faz := 0.0

var _govde: AnimatableBody2D
var _ciz: Node2D
var _t := 0.0
var _x := 0.0
var _sal := 0.0

func _ready() -> void:
	_govde = AnimatableBody2D.new()
	_govde.sync_to_physics = true
	_govde.collision_layer = 1
	_govde.collision_mask = 0
	var c := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(plaka_gen, 12)
	c.shape = r
	c.position = Vector2(0, 6)
	c.one_way_collision = true
	_govde.add_child(c)
	add_child(_govde)
	_ciz = Node2D.new()
	_ciz.z_index = 2
	_ciz.draw.connect(_plaka_ciz)
	_govde.add_child(_ciz)
	_t = faz
	_konum()

func _periyot() -> float:
	return 2.0 * (mesafe / hiz + bekle)

## Ping-pong: bekle, git, bekle, dön (yumuşak hızlanmalı).
func _konum() -> void:
	var yol := mesafe / hiz
	var e := fmod(_t, _periyot())
	var u := 0.0
	if e < bekle:
		u = 0.0
	elif e < bekle + yol:
		u = (e - bekle) / yol
	elif e < 2.0 * bekle + yol:
		u = 1.0
	else:
		u = 1.0 - (e - 2.0 * bekle - yol) / yol
	u = u * u * (3.0 - 2.0 * u)
	var onceki := _x
	_x = u * mesafe
	_sal = lerpf(_sal, clampf((_x - onceki) * 0.6, -6.0, 6.0), 0.1)
	_govde.position = Vector2(_x, plaka_y)

func _physics_process(delta: float) -> void:
	_t += delta
	_konum()
	if Engine.is_editor_hint() or Rect2(global_position + Vector2(-60, -30), Vector2(mesafe + 120, plaka_y + 60)).intersects(Pal.view_rect(self)):
		queue_redraw()
		_ciz.queue_redraw()

func _draw() -> void:
	# ray: I-profil, perçinli
	draw_rect(Rect2(-50, -8, mesafe + 100, 8), Pal.g(0.1))
	draw_line(Vector2(-50, -8), Vector2(mesafe + 50, -8), Pal.g(0.35), 1.5)
	var x := -40.0
	while x < mesafe + 50.0:
		Ciz.daire(self, Vector2(x, -4), 1.5, Pal.g(0.3))
		x += 30.0
	# araba ve halat
	var a := Vector2(_x, 0)
	if not Pal.kare(self, "kare/vinc_araba", Rect2(a.x - 24, -10, 48, 26)):
		draw_rect(Rect2(a.x - 20, -2, 40, 16), Pal.g(0.16))
		draw_rect(Rect2(a.x - 20, -2, 40, 16), Pal.g(0.4), false, 1.2)
		Ciz.daire(self, a + Vector2(-12, -4), 4.0, Pal.g(0.3))
		Ciz.daire(self, a + Vector2(12, -4), 4.0, Pal.g(0.3))
	var uc := Vector2(_x + _sal, plaka_y - 34.0)
	draw_line(a + Vector2(-4, 14), uc + Vector2(-3, 0), Pal.g(0.25), 1.5)
	draw_line(a + Vector2(4, 14), uc + Vector2(3, 0), Pal.g(0.25), 1.5)

func _plaka_ciz() -> void:
	var c := _ciz
	var w := plaka_gen
	# kanca ve iki askı zinciri
	var k := Vector2(_sal, -34)
	if not Pal.kare(c, "kare/kanca", Rect2(k.x, k.y - 8.0, 0, 26)):
		Ciz.yay(c, k + Vector2(0, 8), 8.0, -PI * 0.2, PI * 1.2, 10, Pal.g(0.45), 3.0)
	c.draw_line(k + Vector2(-6, 14), Vector2(-w * 0.5 + 6, 0), Pal.g(0.3), 1.5)
	c.draw_line(k + Vector2(6, 14), Vector2(w * 0.5 - 6, 0), Pal.g(0.3), 1.5)
	# çelik plaka: altı alttaki akkorla aydınlanır
	if not Pal.kare(c, "kare/vinc_plaka", Rect2(-w * 0.5, -1, w, 14)):
		c.draw_rect(Rect2(-w * 0.5, 0, w, 12), Pal.g(0.14))
		c.draw_line(Vector2(-w * 0.5, 0), Vector2(w * 0.5, 0), Pal.g(0.6), 1.5)
	c.draw_line(Vector2(-w * 0.5, 12), Vector2(w * 0.5, 12), Pal.g(1.1, 0.7), 1.5)
	for i in 3:
		Ciz.daire(c, Vector2(-w * 0.33 + i * w * 0.33, 6), 1.6, Pal.g(0.4))
