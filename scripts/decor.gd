@tool
extends Node2D
class_name Decor
## Çarpışmasız boyalı süs: boru, kablo, çöp kutusu... Genişlik verilir, yükseklik oranla gelir.

@export var art := "kare/boru":
	set(v):
		art = v
		queue_redraw()
@export var width := 120.0:
	set(v):
		width = v
		queue_redraw()
@export_range(0.0, 2.0) var shade := 1.0
## Kablo gibi kıvılcım çıkaran süsler için.
@export var spark := false
@export var spark_point := Vector2(0.5, 0.95)

var _t := 0.0
var _spark := 0.0

func _process(delta: float) -> void:
	if spark and not Engine.is_editor_hint():
		_t += delta
		_spark = maxf(0.0, _spark - delta * 6.0)
		if randf() < delta * 1.5:
			_spark = 1.0
			Sfx.play_at("kivilcim", global_position, -16.0, 0.85, 1.15, 250)
		queue_redraw()

func _draw() -> void:
	var t := Pal.tex(art)
	if t == null:
		return
	var h := width * t.get_height() / t.get_width()
	draw_texture_rect(t, Rect2(-width * 0.5, -h, width, h), false, Pal.g(shade))
	if spark and _spark > 0.0:
		var p := Vector2(-width * 0.5 + width * spark_point.x, -h + h * spark_point.y)
		draw_circle(p, 3.0 + 6.0 * _spark, Pal.g(2.0, 0.25 * _spark), true, -1.0, true)
		draw_circle(p, 1.5, Pal.g(3.0 * _spark), true, -1.0, true)
		for i in 4:
			var a := randf() * TAU
			draw_line(p, p + Vector2.from_angle(a) * randf_range(4, 12) * _spark, Pal.g(2.5, _spark), 1.0, true)
