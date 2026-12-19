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
				if randf() < delta * 0.5:
					_stutter = randi_range(1, 3) * 2 - 1
	_on = move_toward(_on, _target, delta * (16.0 if _target > _on else 10.0))
	queue_redraw()

func _draw() -> void:
	# kutu yok: duvara iki ince askı rayıyla tutturulmuş, ince cam tüp harfler
	var font: Font = ThemeDB.fallback_font if Engine.is_editor_hint() else Pal.font(300, 2)
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var hum := 1.0 + 0.04 * sin(_t * 9.0) * sin(_t * 2.3)
	var on := _on * hum
	var p := Vector2(-w * 0.5, 0)
	var orta := Vector2(0, -font_size * 0.35)
	# duvara vuran hale: yumuşak elips (köşeli kutu değil)
	draw_set_transform(orta, 0.0, Vector2(1.0, 0.45))
	for k in 5:
		draw_circle(Vector2.ZERO, w * 0.5 + 18.0 + k * 16.0, Pal.g(1.0, 0.018 * on), true, -1.0, true)
	draw_set_transform(Vector2.ZERO)
	# askı rayları + kablolar
	for y in [-font_size * 0.78, -font_size * 0.05]:
		draw_line(Vector2(-w * 0.5 - 8, y), Vector2(w * 0.5 + 8, y), Pal.g(0.16), 2.0, true)
	for x in [-w * 0.32, w * 0.32]:
		draw_line(Vector2(x, -font_size * 0.78), Vector2(x, -font_size * 1.25), Pal.g(0.12), 1.0, true)
	# tüp: geniş sönük parıltı, ince HDR çekirdek; sönükken gri cam görünür
	draw_string_outline(font, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 10, Pal.g(1.0, 0.06 * on))
	draw_string_outline(font, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 5, Pal.g(1.2, 0.16 * on))
	draw_string_outline(font, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 2, Pal.g(0.3 + 2.0 * on))
	draw_string(font, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Pal.g(0.08 + 1.4 * on, 0.9))
