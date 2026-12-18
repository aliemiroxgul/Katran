@tool
extends Node2D
class_name NeonSign
## Beyaz neon tabela. Renk yok: parlaklık HDR ile gelir, ara ara cızırdar.
## Cızırtı ani kesilme değil: gaz tüpü gibi kısa sönüp yanar, yanarken hafif uğuldar.

@export var text := "OTEL":
	set(v):
		text = v
		queue_redraw()
@export var font_size := 44
@export var flicker := true

var _on := 1.0        # görünen
var _target := 1.0    # hedef
var _off_t := 0.0
var _stutter := 0
var _t := 0.0

func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_t += delta
	if flicker:
		_off_t -= delta
		if _off_t <= 0.0:
			if _stutter > 0:
				_stutter -= 1
				_target = 0.12 if _target > 0.5 else 1.0
				_off_t = randf_range(0.03, 0.12)
			else:
				_target = 1.0
				if randf() < 0.008:
					_stutter = randi_range(1, 3) * 2 - 1
	_on = move_toward(_on, _target, delta * (16.0 if _target > _on else 10.0))
	queue_redraw()

func _draw() -> void:
	var font: Font = ThemeDB.fallback_font if Engine.is_editor_hint() else Pal.font(700)
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var box := Rect2(-w * 0.5 - 14, -font_size - 4, w + 28, font_size + 18)
	var hum := 1.0 + 0.04 * sin(_t * 9.0) * sin(_t * 2.3)
	var on := _on * hum
	# tabelanın duvara vurduğu yumuşak hale
	for k in 4:
		var g := box.grow(10.0 + k * 12.0)
		draw_rect(g, Pal.g(1.0, 0.012 * on))
	draw_rect(box, Pal.g(0.05))
	draw_rect(box, Pal.g(0.25 + 0.6 * on), false, 1.5, true)
	var p := Vector2(-w * 0.5, 0)
	draw_string_outline(font, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 3, Pal.g(0.4 + 1.6 * on))
	draw_string(font, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Pal.g(0.05 + 0.25 * on))
