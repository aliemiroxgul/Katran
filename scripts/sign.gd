@tool
extends Node2D
class_name WorldSign
## Dünyaya yazılmış soluk ipucu metni (duvar yazısı gibi).

@export_multiline var text := "...":
	set(v):
		text = v
		queue_redraw()
@export var font_size := 17:
	set(v):
		font_size = v
		queue_redraw()
@export_range(0.0, 1.0) var shade := 0.68

func _draw() -> void:
	var font := ThemeDB.fallback_font
	var y := 0.0
	for line in text.split("\n"):
		draw_string_outline(font, Vector2(-200, y), line, HORIZONTAL_ALIGNMENT_CENTER, 400, font_size, 6, Pal.g(0.0, 0.7))
		draw_string(font, Vector2(-200, y), line, HORIZONTAL_ALIGNMENT_CENTER, 400, font_size, Pal.g(shade))
		y += font_size * 1.35
