extends Control
class_name MenuListe
## Dikey menü listesi: klavye (W/S, oklar, Enter/Boşluk, A/D ayar, Esc geri), fare ve oyun kolu
## (yön tuşları / sol çubuk, A onay, B geri).
## Öğe: {"yazi": "AYARLAR", "deger": "80", "kilitli": false, "ek": "3/7"}  (ek: satır sonunda sönük not)

signal secildi(i: int)
signal ayarlandi(i: int, yon: int)
signal geri

@export var yazi_boyu := 22
@export var aralik := 46.0
@export var hiza := HORIZONTAL_ALIGNMENT_LEFT
## Sola hizalı listede ayar değerlerinin sütunu.
@export var deger_x := 210.0

var ogeler: Array = []
var secili := 0
var aktif := true
var _bar_y := 0.0
var _t := 0.0
var _parla := 0.0
var _cubuk := Vector2i.ZERO     # sol çubuğun son yönü (basılı tutunca bir kez sayılır)

## n satır verilen yüksekliğe sığsın: aralığı ve yazıyı gerekirse küçült.
func sigdir(n: int, yukseklik: float) -> void:
	aralik = minf(46.0, yukseklik / maxi(n, 1))
	yazi_boyu = 22 if aralik > 40.0 else (20 if aralik > 34.0 else 18)

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_NONE

func kur(liste: Array, ilk := 0) -> void:
	ogeler = liste
	secili = clampi(ilk, 0, maxi(ogeler.size() - 1, 0))
	_bar_y = secili * aralik
	_parla = 1.0
	queue_redraw()

func _process(delta: float) -> void:
	_t += delta
	_bar_y = lerpf(_bar_y, secili * aralik, 1.0 - exp(-18.0 * delta))
	_parla = maxf(0.0, _parla - delta * 3.0)
	queue_redraw()

func _tasi(yon: int) -> void:
	if ogeler.is_empty():
		return
	secili = wrapi(secili + yon, 0, ogeler.size())
	_parla = 1.0
	Ses.cal("menu_gez")

func _onayla() -> void:
	if ogeler.is_empty():
		return
	if ogeler[secili].get("kilitli", false):
		Ses.cal("menu_geri")
		return
	if ogeler[secili].has("deger"):
		ayarlandi.emit(secili, 1)
		Ses.cal("menu_gez")
		return
	Ses.cal("menu_onay")
	secildi.emit(secili)

func _yatay(yon: int) -> void:
	if not ogeler.is_empty() and ogeler[secili].has("deger"):
		ayarlandi.emit(secili, yon)
		Ses.cal("menu_gez")

func _kol_girdisi(e: InputEvent) -> bool:
	if e is InputEventJoypadButton and e.pressed:
		match e.button_index:
			JOY_BUTTON_DPAD_UP: _tasi(-1)
			JOY_BUTTON_DPAD_DOWN: _tasi(1)
			JOY_BUTTON_DPAD_LEFT: _yatay(-1)
			JOY_BUTTON_DPAD_RIGHT: _yatay(1)
			JOY_BUTTON_A: _onayla()
			JOY_BUTTON_B, JOY_BUTTON_START:
				Ses.cal("menu_geri")
				geri.emit()
			_: return false
		return true
	if e is InputEventJoypadMotion and e.axis in [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y]:
		var yon := 0 if absf(e.axis_value) < 0.5 else int(signf(e.axis_value))
		if e.axis == JOY_AXIS_LEFT_Y and yon != _cubuk.y:
			_cubuk.y = yon
			if yon != 0:
				_tasi(yon)
		elif e.axis == JOY_AXIS_LEFT_X and yon != _cubuk.x:
			_cubuk.x = yon
			if yon != 0:
				_yatay(yon)
		return true
	return false

func _input(e: InputEvent) -> void:
	if not aktif or not is_visible_in_tree():
		return
	if _kol_girdisi(e):
		get_viewport().set_input_as_handled()
		return
	if e is InputEventKey and e.pressed and not e.echo:
		match e.keycode:
			KEY_UP, KEY_W:
				_tasi(-1)
			KEY_DOWN, KEY_S:
				_tasi(1)
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_E:
				_onayla()
			KEY_LEFT, KEY_A, KEY_RIGHT, KEY_D:
				if not ogeler.is_empty() and ogeler[secili].has("deger"):
					ayarlandi.emit(secili, -1 if e.keycode in [KEY_LEFT, KEY_A] else 1)
					Ses.cal("menu_gez")
			KEY_ESCAPE, KEY_BACKSPACE, KEY_P:
				Ses.cal("menu_geri")
				geri.emit()
			_:
				return
		get_viewport().set_input_as_handled()
	elif e is InputEventMouseMotion:
		var i := _oge_at(get_local_mouse_position())
		if i >= 0 and i != secili:
			secili = i
			_parla = 1.0
			Ses.cal("menu_gez")
	elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		var lp := get_local_mouse_position()
		var i := _oge_at(lp)
		if i >= 0:
			secili = i
			if ogeler[i].has("deger") and not ogeler[i].get("kilitli", false):
				var yon := _yon_at(i, lp.x)
				if yon != 0:
					ayarlandi.emit(i, yon)
					Ses.cal("menu_gez")
			else:
				_onayla()
			get_viewport().set_input_as_handled()

## Ayar satırında tıklanan taraf: değerin ortasının solu -1, sağı +1.
func _yon_at(i: int, x: float) -> int:
	var font := Pal.font(600, 1)
	var o: Dictionary = ogeler[i]
	var dv := "<  %s  >" % o["deger"]
	var dw := font.get_string_size(dv, HORIZONTAL_ALIGNMENT_LEFT, -1, yazi_boyu).x
	var orta := deger_x + dw * 0.5
	if hiza != HORIZONTAL_ALIGNMENT_LEFT:
		var tw := font.get_string_size(_metin(o, true), HORIZONTAL_ALIGNMENT_LEFT, -1, yazi_boyu).x
		orta = size.x * 0.5 + tw * 0.5 - dw * 0.5
	if absf(x - orta) > dw * 0.5 + 28.0:
		return 0   # okların dışı: değer değişmez
	return -1 if x < orta else 1

func _oge_at(p: Vector2) -> int:
	if p.x < -20 or p.x > size.x + 20:
		return -1
	var i := int(floor((p.y + aralik * 0.5) / aralik))
	return i if i >= 0 and i < ogeler.size() else -1

func _metin(o: Dictionary, sec: bool) -> String:
	var yazi: String = o["yazi"]
	if o.has("deger"):
		yazi += "      " + ("<  %s  >" % o["deger"] if sec else str(o["deger"]))
	return yazi

func _draw() -> void:
	var font := Pal.font(600, 1)
	var w := size.x
	# seçim çizgisi: ince neon, nefes alır
	if not ogeler.is_empty():
		var y := _bar_y
		var nefes := 0.85 + 0.15 * sin(_t * 3.0)
		var bx := 0.0
		if hiza != HORIZONTAL_ALIGNMENT_LEFT and secili < ogeler.size():
			bx = w * 0.5 - font.get_string_size(_metin(ogeler[secili], true), HORIZONTAL_ALIGNMENT_LEFT, -1, yazi_boyu).x * 0.5
		draw_line(Vector2(bx - 26, y), Vector2(bx - 12, y), Pal.g(Pal.NEON * nefes + _parla), 2.0, true)
		draw_rect(Rect2(bx - 34, y - 3, 5, 6), Pal.g(Pal.NEON * nefes))
	for i in ogeler.size():
		var o: Dictionary = ogeler[i]
		var y := i * aralik
		var sec := i == secili
		var kil: bool = o.get("kilitli", false)
		var v := 0.85
		if sec:
			v = 1.25 + 0.25 * _parla
		if kil:
			v = 0.32 if not sec else 0.55
		if o.has("deger") and hiza == HORIZONTAL_ALIGNMENT_LEFT:
			# ayar: ad solda, değer sabit sütunda
			draw_string(font, Vector2(0, y + yazi_boyu * 0.36), o["yazi"], hiza, -1, yazi_boyu, Pal.g(v))
			var dv: String = ("<  %s  >" if sec else "   %s") % o["deger"]
			draw_string(font, Vector2(deger_x, y + yazi_boyu * 0.36), dv, hiza, -1, yazi_boyu, Pal.g(v))
		else:
			draw_string(font, Vector2(0, y + yazi_boyu * 0.36), _metin(o, sec), hiza, w, yazi_boyu, Pal.g(v))
		var not_ := "kilitli" if kil else String(o.get("ek", ""))
		if not_ != "":
			var nx := font.get_string_size(o["yazi"], HORIZONTAL_ALIGNMENT_LEFT, -1, yazi_boyu).x + 22.0
			draw_string(Pal.font(500), Vector2(nx, y + yazi_boyu * 0.36), not_, HORIZONTAL_ALIGNMENT_LEFT, -1, yazi_boyu - 6, Pal.g(0.45 if kil else 0.7))
