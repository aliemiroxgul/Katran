@tool
extends Node2D
class_name NeonSign
## Beyaz neon tabela. Renk yok: parlaklık HDR ile gelir, ara ara cızırdar.

@export var text := "OTEL":
	set(v):
		text = v
		queue_redraw()
@export var font_size := 44
@export var flicker := true

var _on := 1.0
var _off_t := 0.0

func _process(delta: float) -> void:
	if flicker and not Engine.is_editor_hint():
		_off_t -= delta
		if _off_t <= 0.0:
			_on = 1.0
			if randf() < 0.012:
				_off_t = randf_range(0.04, 0.18)
				_on = 0.15
	queue_redraw()

func _draw() -> void:
	var font := ThemeDB.fallback_font
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var box := Rect2(-w * 0.5 - 14, -font_size - 4, w + 28, font_size + 18)
	draw_rect(box, Pal.g(0.05))
	draw_rect(box, Pal.g(0.25 + 0.6 * _on), false, 1.5, true)
	var p := Vector2(-w * 0.5, 0)
	draw_string_outline(font, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 3, Pal.g(0.4 + 1.6 * _on))
	draw_string(font, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Pal.g(0.05 + 0.25 * _on))
