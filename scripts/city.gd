@tool
extends Node2D
class_name City
## Prosedürel şehir silüeti (paralaks katmanı). Pencereler gri, birkaçı HDR parlar.

@export var seed_value := 7
@export var x_from := -800.0
@export var x_to := 3200.0
@export var h_min := 140.0
@export var h_max := 340.0
@export_range(0.0, 0.3) var shade := 0.08
@export_range(0.0, 1.0) var lit_chance := 0.12
@export var windows := true
@export var sky := false
@export var moon := Vector2.ZERO
## Boyalı şehir dokusu kullanılsın mı (yoksa prosedürel kutular çizilir).
@export var painted := false
@export var painted_height := 620.0
@export_range(0.0, 1.0) var painted_shade := 1.0

func _ready() -> void:
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED

func _draw() -> void:
	if painted and Pal.tex("doku/sehir"):
		var t := Pal.tex("doku/sehir")
		var sc := painted_height / t.get_height()
		draw_set_transform(Vector2(x_from, -painted_height * 0.9), 0.0, Vector2(sc, sc))
		draw_texture_rect(t, Rect2(0, 0, (x_to - x_from) / sc, t.get_height()), true, Pal.g(painted_shade))
		draw_set_transform(Vector2.ZERO)
		return
	if sky:
		var r := Rect2(x_from, -1400, x_to - x_from, 1400)
		draw_polygon(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]),
			PackedColorArray([Pal.g(0.0), Pal.g(0.0), Pal.g(0.065), Pal.g(0.065)]))
	if moon != Vector2.ZERO:
		for k in 5:
			draw_circle(moon, 90.0 - k * 16.0, Pal.g(1.0, 0.025), true, -1.0, true)
		var mt := Pal.tex("kare/ay")
		if mt:
			draw_texture_rect(mt, Rect2(moon - mt.get_size() * 0.9, mt.get_size() * 1.8), false, Pal.g(1.4))
		else:
			draw_circle(moon, 26.0, Pal.g(1.25), true, -1.0, true)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var x := x_from
	while x < x_to:
		var bw := rng.randf_range(140.0, 300.0)
		var bh := rng.randf_range(h_min, h_max)
		var top := -bh
		var s := shade + rng.randf_range(-0.012, 0.012)
		draw_rect(Rect2(x, top, bw, bh + 40.0), Pal.g(s))
		draw_line(Vector2(x, top), Vector2(x + bw, top), Pal.g(s + 0.05), 2.0)
		if rng.randf() < 0.35:
			var ax := x + bw * rng.randf_range(0.2, 0.8)
			draw_line(Vector2(ax, top), Vector2(ax, top - rng.randf_range(20, 70)), Pal.g(s + 0.03), 2.0)
		if rng.randf() < 0.25:
			var tx := x + bw * 0.6
			draw_rect(Rect2(tx, top - 34, 30, 26), Pal.g(s + 0.02))
			draw_line(Vector2(tx + 4, top - 8), Vector2(tx + 2, top), Pal.g(s + 0.02), 2.0)
			draw_line(Vector2(tx + 26, top - 8), Vector2(tx + 28, top), Pal.g(s + 0.02), 2.0)
		if windows:
			var wy := top + 24.0
			while wy < -40.0:
				var wx := x + 18.0
				while wx < x + bw - 24.0:
					var roll := rng.randf()
					var col := Pal.g(s * 0.55)
					if roll < lit_chance * 0.15:
						col = Pal.g(1.25)
					elif roll < lit_chance:
						col = Pal.g(0.35 + rng.randf() * 0.3)
					draw_rect(Rect2(wx, wy, 14, 22), col)
					wx += 34.0
				wy += 44.0
		x += bw + rng.randf_range(-10.0, 30.0)
