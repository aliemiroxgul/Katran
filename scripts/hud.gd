extends Control
## Ekran üstü: ısı çubuğu, sıvılık sayacı, kontroller, başlık ve bölüm sonu.

var _t := 0.0
var _player: Creature
var _done_t := -1.0

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _process(delta: float) -> void:
	_t += delta
	# hata ayıklama: -- --shot=D:/yol.png  verilirse 2 sn sonra tek ekran görüntüsü alıp çıkar
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot=") and _t > 2.0 and _t - delta <= 2.0:
			get_viewport().get_texture().get_image().save_png(a.substr(7))
			get_tree().quit()
	if _player == null:
		_player = get_tree().get_first_node_in_group("player")
		if _player:
			_player.finished_level.connect(func(): _done_t = 0.0)
	if _done_t >= 0.0:
		_done_t += delta
		if Input.is_action_just_pressed("restart"):
			get_tree().reload_current_scene()
	queue_redraw()

func _draw() -> void:
	var font := ThemeDB.fallback_font
	var sz := size
	if _player:
		var o := Vector2(36, 40)
		draw_string(font, o + Vector2(0, -8), "ISI", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Pal.g(0.5))
		draw_line(o, o + Vector2(180, 0), Pal.g(0.18), 3.0, true)
		var hv := _player.heat
		if hv > 0.0:
			draw_line(o, o + Vector2(180 * hv, 0), Pal.g(0.7 + hv * 1.0), 3.0, true)
		if _player.form == Creature.Form.LIQUID:
			var c := Vector2(52, 82)
			var f := clampf(_player.liquid_left / _player.liquid_duration, 0.0, 1.0)
			draw_arc(c, 14.0, 0.0, TAU, 40, Pal.g(0.18), 2.5, true)
			draw_arc(c, 14.0, -PI * 0.5, -PI * 0.5 + TAU * f, 40, Pal.g(1.5), 2.5, true)
			var label := "SIVI  — ışıkta kalırsan sürer" if _player.in_light else "SIVI  %.1f sn" % _player.liquid_left
			draw_string(font, c + Vector2(26, 5), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Pal.g(0.75))
		elif _player.in_light:
			draw_string(font, Vector2(36, 72), "eriyorsun", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Pal.g(0.4 + 0.5 * absf(sin(_t * 6.0))))
	draw_string(font, Vector2(36, sz.y - 30), "A/D  yürü      BOŞLUK  zıpla      E  kol çek      R  son noktaya dön", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Pal.g(0.35))

	# açılış başlığı
	if _t < 4.0:
		var a := clampf(1.0 - (_t - 2.5) / 1.5, 0.0, 1.0)
		draw_string(font, Vector2(0, sz.y * 0.42), "K A T R A N", HORIZONTAL_ALIGNMENT_CENTER, sz.x, 54, Pal.g(1.4, a))
		draw_string(font, Vector2(0, sz.y * 0.42 + 34), "ışık seni eritir", HORIZONTAL_ALIGNMENT_CENTER, sz.x, 16, Pal.g(0.6, a))

	if _done_t >= 0.0:
		var a := clampf(_done_t / 1.2, 0.0, 1.0)
		draw_rect(Rect2(Vector2.ZERO, sz), Pal.g(0.0, 0.75 * a))
		draw_string(font, Vector2(0, sz.y * 0.45), "LOGARDAN ÇIKTIN", HORIZONTAL_ALIGNMENT_CENTER, sz.x, 44, Pal.g(1.5, a))
		draw_string(font, Vector2(0, sz.y * 0.45 + 36), "Bölüm 1 bitti  ·  R ile yeniden", HORIZONTAL_ALIGNMENT_CENTER, sz.x, 16, Pal.g(0.6, a))
