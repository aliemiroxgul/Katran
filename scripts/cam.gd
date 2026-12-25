extends StaticBody2D
class_name Cam
## Kalın cam: beden geçmez, ışık geçer.

@export var size := Vector2(120, 40)

func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	z_index = 2
	var c := CollisionShape2D.new()
	var s := RectangleShape2D.new()
	s.size = size
	c.shape = s
	c.position = size * 0.5
	add_child(c)
	Lamp.cam.append(get_rid())

func _exit_tree() -> void:
	Lamp.cam.erase(get_rid())

func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	draw_rect(r, Pal.g(0.5, 0.16))
	Ciz.cerceve(self, r, Pal.g(1.0, 0.8), 2.0)
	var x := 14.0
	while x < size.x - 10.0:   # eğik yansımalar
		draw_line(Vector2(x, 6), Vector2(maxf(x - 12.0, 3.0), size.y - 6), Pal.g(1.2, 0.35), 2.0)
		draw_line(Vector2(x + 7, 6), Vector2(maxf(x - 5.0, 3.0), size.y - 6), Pal.g(1.2, 0.15), 1.0)
		x += 60.0
	if size.x > 100.0:
		for i in range(1, int(size.x / 120.0) + 1):
			draw_rect(Rect2(i * 120.0 - 3, 0, 6, size.y), Pal.g(0.35))
