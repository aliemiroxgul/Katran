extends Control
## Jenerik: "SON" kartından sonra (ya da menüden) kayan yazılar. Arkada renk damlaları yükselir.
## Boşluk / Enter basılı: hızlandır.  Esc: menü.
## Ekip adlarını buraya yaz: her satır [tür, metin]. Türler: "baslik", "grup", "ad", "not", "bosluk".

const SATIRLAR := [
	["baslik", "K A T R A N"],
	["bosluk", ""],
	["grup", "Ekip"],
	["ad", "Mehmet Uğuz"],
	["ad", "Ali Emir Özgül"],
	["ad", "Mehmet Azman"],
	["bosluk", ""],
	["grup", "Çizimler"],
	["not", "Yapay zekâ görüntü araçlarıyla üretildi, ekip tarafından kesilip canlandırıldı"],
	["bosluk", ""],
	["grup", "Müzik örnekleri (CC0)"],
	["ad", "VSCO 2 Community Edition"],
	["bosluk", ""],
	["grup", "Ses kayıtları (CC0)"],
	["ad", "rubberduck"],
	["ad", "Kenney"],
	["ad", "WuxiaScrub"],
	["ad", "bart"],
	["ad", "IgnasD"],
	["ad", "transitking"],
	["ad", "TSP-Talk"],
	["ad", "csengeri"],
	["ad", "Yoyodaman234"],
	["ad", "EZduzziteh"],
	["ad", "mrickey13"],
	["ad", "Bertsz"],
	["not", "ve OpenGameArt, Freesound toplulukları"],
	["bosluk", ""],
	["grup", "Yazı tipi"],
	["ad", "Inter"],
	["not", "SIL Open Font License"],
	["bosluk", ""],
	["grup", "Oyun motoru"],
	["ad", "Godot Engine"],
	["not", "godotengine.org/license"],
]
const BOY := {"baslik": 64, "grup": 17, "ad": 28, "not": 18, "bosluk": 18}
const ARA := {"baslik": 78.0, "grup": 40.0, "ad": 40.0, "not": 32.0, "bosluk": 44.0}

var _t := 0.0
var _y := 0.0
var _toplam := 0.0
var _damla: Array[Dictionary] = []
var _cikti := false

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	for s in SATIRLAR:
		_toplam += ARA[s[0]]
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	for i in 14:
		_damla.append({"x": rng.randf(), "y": rng.randf(), "r": rng.randf_range(4.0, 11.0), "v": rng.randf_range(0.018, 0.05), "n": i % 6, "f": rng.randf() * TAU})

func _cik() -> void:
	if _cikti:
		return
	_cikti = true
	while Oyun.gecis_var():   # giriş kararması sürerken istek yok sayılıyordu
		await get_tree().process_frame
		if not is_inside_tree():
			return
	Oyun.git(Oyun.MENU, 1.4, false)

func _input(e: InputEvent) -> void:
	var esc: bool = e is InputEventKey and e.pressed and e.keycode == KEY_ESCAPE
	var kol: bool = e is InputEventJoypadButton and e.pressed and e.button_index in [JOY_BUTTON_B, JOY_BUTTON_START]
	if esc or kol:
		get_viewport().set_input_as_handled()
		_cik()

func _process(delta: float) -> void:
	for a in OS.get_cmdline_user_args():   # hata ayıklama: -- --shot=D:/x.png
		if a.begins_with("--shot=") and _t < 6.0 and _t + delta >= 6.0:
			get_viewport().get_texture().get_image().save_png(a.substr(7))
			get_tree().quit()
	_t += delta
	var hizli := Input.is_action_pressed("ui_accept") or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	_y += delta * (260.0 if hizli else 52.0)
	for d in _damla:
		d["y"] = fposmod(d["y"] - d["v"] * delta, 1.15)
	if _y > _toplam + size.y * 0.72:
		_cik()
	queue_redraw()

func _draw() -> void:
	var sz := size
	draw_rect(Rect2(Vector2.ZERO, sz), Color(0.012, 0.012, 0.016))
	for d in _damla:
		var p := Vector2(d["x"] * sz.x + sin(_t * 0.6 + d["f"]) * 18.0, (d["y"] - 0.07) * sz.y)
		# ortadaki yazıların arkasında sönükleşir
		var orta := smoothstep(0.1, 0.36, absf(p.x / sz.x - 0.5))
		RenkDamlasi.ciz_damla(self, p, d["r"], _t + d["f"], 0.15 + 0.75 * orta, d["n"])
	var y := sz.y * 0.86 - _y
	for s in SATIRLAR:
		var tur: String = s[0]
		y += ARA[tur]
		if y < -80.0 or y > sz.y + 80.0 or s[1] == "":
			continue
		var a := smoothstep(0.0, 0.14, y / sz.y) * (1.0 - smoothstep(0.84, 0.98, y / sz.y))
		var f := Pal.font(700 if tur in ["baslik", "ad"] else (600 if tur == "grup" else 400), 3 if tur == "grup" else 0)
		draw_string(f, Vector2(0, y), s[1], HORIZONTAL_ALIGNMENT_CENTER, sz.x, BOY[tur], Pal.g({"baslik": 1.5, "grup": 0.6, "ad": 1.15}.get(tur, 0.75), a))
	Arayuz.ipuclari(self, Vector2(sz.x - 34, sz.y - 24), [["Boşluk", "hızlandır"], ["Esc", "menü"]], 0.6, 14, 1.0)
