extends Control
## Ekran üstü: ısı çubuğu, sıvılık sayacı, kontroller, başlık ve bölüm sonu.

## Açılış başlığı ve bölüm sonu yazıları (her bölüm sahnesi kendi değerini verir).
@export var title := "K A T R A N"
@export var subtitle := "eri. süzül. geç."
@export var end_title := "LOGARDAN ÇIKTIN"
@export var end_sub := "Bölüm 1 bitti  ·  R ile yeniden"
## Bir sonraki bölüme geçilecekse bölüm sonu kartı yerine karanlığa kararma + bu yazı.
@export var next_title := ""

var _t := 0.0
var _player: Creature
var _done_t := -1.0
var _heat_vis := 0.0
var _liq_a := 0.0
var _shot_at := 2.0

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _process(delta: float) -> void:
	_t += delta
	# hata ayıklama: -- --shot=D:/yol.png  verilirse 2 sn sonra (ya da --shot_at=sn) tek ekran görüntüsü alıp çıkar
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot_at="):
			_shot_at = float(a.substr(10))
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot=") and _t > _shot_at and _t - delta <= _shot_at:
			get_viewport().get_texture().get_image().save_png(a.substr(7))
			get_tree().quit()
	if _player == null:
		_player = get_tree().get_first_node_in_group("player")
		if _player:
			_player.finished_level.connect(func(): _done_t = 0.0)
	if _player:
		_heat_vis = lerpf(_heat_vis, _player.heat, 1.0 - exp(-10.0 * delta))
		_liq_a = move_toward(_liq_a, 1.0 if _player.form != Creature.Form.SOLID else 0.0, delta * 4.0)
	if _done_t >= 0.0:
		_done_t += delta
		if next_title == "" and Input.is_action_just_pressed("restart"):
			get_tree().reload_current_scene()
	queue_redraw()

func _draw() -> void:
	var font := ThemeDB.fallback_font
	var sz := size
	if _player:
		var o := Vector2(36, 40)
		draw_string(font, o + Vector2(0, -8), "ISI", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Pal.g(0.5))
		draw_line(o, o + Vector2(180, 0), Pal.g(0.18), 3.0, true)
		var hv := _heat_vis
		if hv > 0.002:
			draw_line(o, o + Vector2(180 * hv, 0), Pal.g(0.7 + hv * 1.0), 3.0, true)
		if _liq_a > 0.0:
			var c := Vector2(52, 82)
			var gas := _player.form == Creature.Form.GAS
			var f := 0.0
			if _player.form == Creature.Form.LIQUID:
				f = clampf(_player.liquid_left / _player.liquid_duration, 0.0, 1.0)
			elif gas:
				f = clampf(_player.gas_left / _player.gas_duration, 0.0, 1.0)
			draw_arc(c, 14.0, 0.0, TAU, 40, Pal.g(0.18, _liq_a), 2.5, true)
			if f > 0.0:
				draw_arc(c, 14.0, -PI * 0.5, -PI * 0.5 + TAU * f, 40, Pal.g(1.5, _liq_a), 2.5, true)
			var label := "SIVI  %.1f sn" % maxf(_player.liquid_left, 0.0)
			if gas:
				label = "GAZ  — ışık seni taşıyor" if _player.in_light else "GAZ  %.1f sn" % maxf(_player.gas_left, 0.0)
			elif _player.in_light and _player.vapor > 0.02:
				label = "SIVI  — buharlaşıyorsun"
			elif _player.in_light:
				label = "SIVI  — ışıkta kalırsan sürer"
			draw_string(font, c + Vector2(26, 5), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Pal.g(0.75, _liq_a))
		elif _player.in_light:
			draw_string(font, Vector2(36, 72), "eriyorsun", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Pal.g(0.4 + 0.5 * absf(sin(_t * 6.0))))
	draw_string(font, Vector2(36, sz.y - 30), "A/D  yürü      BOŞLUK  zıpla      E  kol çek      R  son noktaya dön", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Pal.g(0.35))

	# açılış başlığı
	if _t < 4.5:
		var a := clampf(_t / 0.8, 0.0, 1.0) * (1.0 - smoothstep(2.4, 4.5, _t))
		draw_string(font, Vector2(0, sz.y * 0.42), title, HORIZONTAL_ALIGNMENT_CENTER, sz.x, 54, Pal.g(1.4, a))
		draw_string(font, Vector2(0, sz.y * 0.42 + 34), subtitle, HORIZONTAL_ALIGNMENT_CENTER, sz.x, 16, Pal.g(0.6, a))

	if _done_t >= 0.0 and next_title != "":
		# yükseliş: önce bir an ışıkta izle, sonra karanlığa karar
		var b := smoothstep(1.0, 2.6, _done_t)
		draw_rect(Rect2(Vector2.ZERO, sz), Pal.g(0.0, b))
		var ta := smoothstep(2.2, 2.8, _done_t)
		draw_string(font, Vector2(0, sz.y * 0.47), next_title, HORIZONTAL_ALIGNMENT_CENTER, sz.x, 30, Pal.g(1.3, ta))
	elif _done_t >= 0.0:
		var a := smoothstep(0.0, 1.4, _done_t)
		draw_rect(Rect2(Vector2.ZERO, sz), Pal.g(0.0, 0.75 * a))
		draw_string(font, Vector2(0, sz.y * 0.45), end_title, HORIZONTAL_ALIGNMENT_CENTER, sz.x, 44, Pal.g(1.5, a))
		draw_string(font, Vector2(0, sz.y * 0.45 + 36), end_sub, HORIZONTAL_ALIGNMENT_CENTER, sz.x, 16, Pal.g(0.6, a))
