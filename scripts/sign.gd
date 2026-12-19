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
@export_range(0.0, 1.0) var shade := 0.55

func _draw() -> void:
	var font: Font = ThemeDB.fallback_font if Engine.is_editor_hint() else Pal.font(500)
	var y := 0.0
	for line in text.split("\n"):
		# koyu kontur: pencere, parmaklık gibi çizgili zeminde de okunsun
		draw_string_outline(font, Vector2(-200, y), line, HORIZONTAL_ALIGNMENT_CENTER, 400, font_size, 12, Color(0, 0, 0, 0.6))
		draw_string(font, Vector2(-199, y + 2), line, HORIZONTAL_ALIGNMENT_CENTER, 400, font_size, Color(0, 0, 0, 0.8))
		draw_string(font, Vector2(-200, y), line, HORIZONTAL_ALIGNMENT_CENTER, 400, font_size, Pal.g(maxf(shade, 0.72)))
		y += font_size * 1.35

## Final şalteri gibi oyuncunun kilitlendiği anlarda ipucu yazıları söner.
var _sil := 1.0
func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	var p := get_tree().get_first_node_in_group("player")
	var hedef := 0.0 if (p and p.get("kilitli")) else 1.0
	if _sil != hedef:
		_sil = move_toward(_sil, hedef, delta * 2.5)
	modulate.a = _sil * (1.0 - Hud.baslik_a)
