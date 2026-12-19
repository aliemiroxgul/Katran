extends Control
## Ekran üstü: görev kutusu (ObjectiveHUD), hal/ısı göstergesi, bilmece kartı, sahte kapı flaşı ve bölüm geçişi.

const CHAPTERS := [
	{"path": "res://scenes/level_01.tscn", "num": 1, "title": "KARANLIK SOKAK", "sub": "ışık seni eritir · ızgaradan süzül", "art": "res://sanat/konsept/ch1_lever.jpg"},
	{"path": "res://scenes/level_02.tscn", "num": 2, "title": "AĞIR GÖLGE VE YER ALTI DÖNGÜSÜ", "sub": "gölge kalkanını it · yer altına sız", "art": "res://sanat/konsept/ch2_thermal.jpg"},
	{"path": "res://scenes/level_03.tscn", "num": 3, "title": "ÜÇ KAPININ YALANI", "sub": "ritmi yakala · doğru kapıyı seç", "art": "res://sanat/konsept/ch4_chambers.jpg"},
	{"path": "res://scenes/level_04.tscn", "num": 4, "title": "BUHAR KUYUSU VE ÜÇ HAL DÖNGÜSÜ", "sub": "katı · sıvı · gaz", "art": "res://sanat/konsept/ch3_gas_vent.jpg"},
	{"path": "res://scenes/level_05.tscn", "num": 5, "title": "KATRAN'IN ZITLIK KALESİ", "sub": "üç mührü kır · zıtlığı dengele", "art": "res://sanat/konsept/ch5_puzzle.jpg"},
]

var _t := 0.0
var _player: Creature
var _done_t := -1.0
var _chapter_idx := 0
var _art_tex: Texture2D = null
var _fade_out := -1.0
var _pending_scene := ""

var _objective := ""
var _flash_t := 0.0
var _flash_dur := 2.4
var _flash_msg := ""
var _riddle_active := false
var _riddle_title := ""
var _riddle_text := ""

func _ready() -> void:
	add_to_group("hud")
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_detect_chapter()

func _detect_chapter() -> void:
	var scene_path := ""
	if get_tree().current_scene:
		scene_path = get_tree().current_scene.scene_file_path
	for i in CHAPTERS.size():
		if CHAPTERS[i]["path"] == scene_path:
			_chapter_idx = i
			break
	var art_path: String = CHAPTERS[_chapter_idx]["art"]
	if ResourceLoader.exists(art_path):
		_art_tex = load(art_path)

func set_objective(text: String) -> void:
	_objective = text
	queue_redraw()

func show_flash_message(msg: String, duration := 2.4) -> void:
	_flash_msg = msg
	_flash_dur = maxf(duration, 0.5)
	_flash_t = _flash_dur
	queue_redraw()

func set_riddle(title: String, text: String) -> void:
	_riddle_active = true
	_riddle_title = title
	_riddle_text = text
	queue_redraw()

func clear_riddle() -> void:
	_riddle_active = false
	queue_redraw()

func _unhandled_key_input(event: InputEvent) -> void:
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return
	var k := (event as InputEventKey).keycode
	var idx := -1
	if k == KEY_1: idx = 0
	elif k == KEY_2: idx = 1
	elif k == KEY_3: idx = 2
	elif k == KEY_4: idx = 3
	elif k == KEY_5: idx = 4
	if idx >= 0 and idx < CHAPTERS.size() and ResourceLoader.exists(CHAPTERS[idx]["path"]):
		_go_to_scene(CHAPTERS[idx]["path"])

func _go_to_scene(path: String) -> void:
	if _fade_out >= 0.0 or path.is_empty():
		return
	_pending_scene = path
	_fade_out = 0.0

func _process(delta: float) -> void:
	_t += delta
	if _flash_t > 0.0:
		_flash_t = maxf(0.0, _flash_t - delta)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot=") and _t > 2.0 and _t - delta <= 2.0:
			get_viewport().get_texture().get_image().save_png(a.substr(7))
			get_tree().quit()
	if _fade_out >= 0.0:
		_fade_out += delta * 2.2
		if _fade_out >= 1.0:
			get_tree().change_scene_to_file(_pending_scene)
		queue_redraw()
		return
	if _player == null:
		_player = get_tree().get_first_node_in_group("player")
		if _player:
			_player.finished_level.connect(func(): _done_t = 0.0)
	if _done_t >= 0.0:
		_done_t += delta
		if Input.is_action_just_pressed("restart"):
			_go_to_scene(CHAPTERS[_chapter_idx]["path"])
		elif Input.is_action_just_pressed("jump") or Input.is_key_pressed(KEY_ENTER):
			var next_idx := _chapter_idx + 1
			if next_idx < CHAPTERS.size() and ResourceLoader.exists(CHAPTERS[next_idx]["path"]):
				_go_to_scene(CHAPTERS[next_idx]["path"])
			else:
				_go_to_scene(CHAPTERS[0]["path"])
	queue_redraw()

func _draw() -> void:
	var font := ThemeDB.fallback_font
	var sz := size
	var ch: Dictionary = CHAPTERS[_chapter_idx]

	# Sol üst: Bölüm başlığı
	draw_string(font, Vector2(32, 24), "BÖLÜM %d / 5  ·  %s" % [ch["num"], ch["title"]], HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Pal.g(0.75))

	# Görev Kutusu (ObjectiveHUD)
	if not _objective.is_empty():
		var box_w := minf(sz.x - 64.0, 620.0)
		var box_r := Rect2(32, 34, box_w, 30)
		draw_rect(box_r, Pal.g(0.04, 0.82))
		draw_rect(box_r, Pal.g(0.55, 0.7), false, 1.2, true)
		draw_rect(Rect2(32, 34, 4, 30), Pal.g(Pal.NEON))
		draw_string(font, Vector2(44, 54), _objective, HORIZONTAL_ALIGNMENT_LEFT, box_w - 20.0, 13, Pal.g(0.92))

	if _player:
		var o := Vector2(32, 86)
		var state_name := "KATI"
		var bar_val := _player.heat
		if _player.form == Creature.Form.LIQUID:
			state_name = "SIVI"
			bar_val = _player.boil
		elif _player.form == Creature.Form.GAS:
			state_name = "GAZ"
			bar_val = 1.0
		draw_string(font, o + Vector2(0, -6), "HAL: %s" % state_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Pal.g(0.85))
		draw_line(o, o + Vector2(180, 0), Pal.g(0.18), 3.0, true)
		if bar_val > 0.0:
			draw_line(o, o + Vector2(180 * bar_val, 0), Pal.g(0.75 + bar_val * 0.9), 3.0, true)
		if _player.form == Creature.Form.GAS:
			draw_string(font, o + Vector2(192, 4), "W yüksel  ·  S alçal", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Pal.g(0.8))
		elif _player.in_light or _player.in_heater:
			draw_string(font, o + Vector2(192, 4), "ısınıyor...", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Pal.g(0.5 + 0.4 * absf(sin(_t * 6.0))))

	var droplets := get_tree().get_nodes_in_group("tar_droplets")
	if not droplets.is_empty():
		var got := 0
		for d in droplets:
			if d.get("is_collected") == true:
				got += 1
		var rx := sz.x - 42.0
		var ry := 38.0
		draw_circle(Vector2(rx - 52.0, ry - 4.0), 5.0, Pal.g(Pal.BODY), true, -1.0, true)
		draw_arc(Vector2(rx - 52.0, ry - 4.0), 5.0, 0.0, TAU, 16, Pal.g(Pal.NEON * 1.1), 1.4, true)
		draw_string(font, Vector2(rx - 40.0, ry), "%d / %d" % [got, droplets.size()], HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Pal.g(0.85))

	# Bilmece / İpucu Terminali Kutusu
	if _riddle_active:
		var rw := minf(sz.x - 80.0, 680.0)
		var rh := 112.0
		var rr := Rect2((sz.x - rw) * 0.5, sz.y - rh - 56.0, rw, rh)
		draw_rect(rr, Pal.g(0.03, 0.92))
		draw_rect(rr, Pal.g(0.85, 0.85), false, 1.8, true)
		draw_string(font, Vector2(rr.position.x + 18.0, rr.position.y + 26.0), _riddle_title, HORIZONTAL_ALIGNMENT_LEFT, rw - 36.0, 14, Pal.g(Pal.NEON))
		draw_multiline_string(font, Vector2(rr.position.x + 18.0, rr.position.y + 50.0), _riddle_text, HORIZONTAL_ALIGNMENT_LEFT, rw - 36.0, 14, -1, Pal.g(0.92))

	draw_string(font, Vector2(32, sz.y - 24), "A/D yürü  ·  W/BOŞLUK zıpla/yüksel  ·  S alçal  ·  E etkileşim  ·  R sıfırla  ·  1-5 bölüm", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Pal.g(0.6))

	# Açılış konsept kartı
	if _t < 3.5:
		var a := clampf(1.0 - (_t - 2.0) / 1.5, 0.0, 1.0)
		# kart oyuncunun üstüne binmesin, arkasındaki tabelalar yazıyı bozmasın
		draw_rect(Rect2(0, sz.y * 0.12, sz.x, sz.y * 0.37), Pal.g(0.0, 0.72 * a))
		if _art_tex:
			var img_w := 320.0
			var img_h := 180.0
			var ir := Rect2((sz.x - img_w) * 0.5, sz.y * 0.125, img_w, img_h)
			draw_rect(ir.grow(3), Pal.g(0.0, 0.65 * a))
			draw_texture_rect(_art_tex, ir, false, Pal.g(0.85, 0.72 * a))
			draw_rect(ir, Pal.g(0.65, 0.5 * a), false, 1.5, true)
		draw_string(font, Vector2(0, sz.y * 0.43), "BÖLÜM %d — %s" % [ch["num"], ch["title"]], HORIZONTAL_ALIGNMENT_CENTER, sz.x, 34, Pal.g(1.4, a))
		draw_string(font, Vector2(0, sz.y * 0.43 + 28), ch["sub"], HORIZONTAL_ALIGNMENT_CENTER, sz.x, 15, Pal.g(0.65, a))

	# Aldatıcı kapı / tehlike flaşı
	if _flash_t > 0.0:
		var norm := _flash_t / _flash_dur
		var white_flash := clampf((norm - 0.7) / 0.3, 0.0, 1.0) * 0.85
		if white_flash > 0.01:
			draw_rect(Rect2(Vector2.ZERO, sz), Pal.g(1.0, white_flash))
		var msg_a := clampf(norm * 2.0, 0.0, 1.0)
		draw_rect(Rect2(0, sz.y * 0.42, sz.x, 64), Pal.g(0.02, 0.85 * msg_a))
		draw_string(font, Vector2(0, sz.y * 0.42 + 40), _flash_msg, HORIZONTAL_ALIGNMENT_CENTER, sz.x, 24, Pal.g(Pal.NEON, msg_a))

	if _done_t >= 0.0:
		var a := clampf(_done_t / 1.0, 0.0, 1.0)
		draw_rect(Rect2(Vector2.ZERO, sz), Pal.g(0.0, 0.82 * a))
		var is_last := _chapter_idx >= CHAPTERS.size() - 1
		var heading := "KATRAN TAMAMLANDI — ZITLIK DENGELENDİ" if is_last else "BÖLÜM %d TAMAMLANDI" % ch["num"]
		var prompt := "Tebrikler!  ·  BOŞLUK baştan  ·  R tekrar" if is_last else "BOŞLUK / ENTER  sonraki bölüm  ·  R  tekrar"
		draw_string(font, Vector2(0, sz.y * 0.44), heading, HORIZONTAL_ALIGNMENT_CENTER, sz.x, 36, Pal.g(1.5, a))
		draw_string(font, Vector2(0, sz.y * 0.44 + 38), prompt, HORIZONTAL_ALIGNMENT_CENTER, sz.x, 16, Pal.g(0.7, a))

	if _fade_out >= 0.0:
		draw_rect(Rect2(Vector2.ZERO, sz), Pal.g(0.0, clampf(_fade_out, 0.0, 1.0)))
