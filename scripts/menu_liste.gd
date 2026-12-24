extends Control
class_name MenuListe
## Dikey menü listesi: klavye (W/S, oklar, Enter/Boşluk, A/D ayar, Esc geri), fare ve oyun kolu
## (yön tuşları / sol çubuk, A onay, B geri). Seçili satırın arkasına fırça darbesi çekilir.
## Öğe: {"yazi": "AYARLAR", "deger": "80", "kilitli": false, "ek": "3/7"}  (ek: satır sonunda sönük not)
## Ayar öğesinde "oran" (0..1) varsa kaydırma çubuğu, "acik" (bool) varsa anahtar çizilir; yoksa < değer >.

signal secildi(i: int)
signal ayarlandi(i: int, yon: int)   # yon: adım sayısı (çubuğa tıklayınca 1'den büyük olabilir)
signal geri

@export var yazi_boyu := 22
@export var aralik := 46.0
## Ayar değerlerinin sütunu.
@export var deger_x := 210.0
const CUBUK := 150.0

var ogeler: Array = []
var secili := 0
var aktif := true
var renkli := false             # hikâye bitti: fırça renkli
var _t := 0.0
var _sec_a: Array[float] = []   # satır başına seçilme canlandırması
var _ac_a: Array[float] = []    # anahtarların yeri
var _surukle := -1
var _boy := 0.0                 # > 0: görünen yükseklik (uzun liste kayar)
var _kay := 0.0                 # kaydırma (px)
var _cubuk := Vector2i.ZERO     # sol çubuğun son yönü (basılı tutunca bir kez sayılır)

## n satır verilen yüksekliğe sığsın: aralığı ve yazıyı gerekirse küçült; yine sığmazsa liste kayar.
func sigdir(n: int, yukseklik: float) -> void:
	aralik = clampf(yukseklik / maxi(n, 1), 38.0, 46.0)
	_boy = yukseklik if n * aralik > yukseklik + 1.0 else 0.0   # sığmayan liste kayar
	yazi_boyu = 22 if aralik > 40.0 else (20 if aralik > 34.0 else 18)

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_NONE

func kur(liste: Array, ilk := 0) -> void:
	var ayni: bool = liste.size() == ogeler.size() and not ogeler.is_empty() and liste[0]["yazi"] == ogeler[0]["yazi"]
	ogeler = liste
	secili = clampi(ilk, 0, maxi(ogeler.size() - 1, 0))
	if not ayni:   # yeni sayfa: satırlar sönük başlar, seçili olana fırça yeniden çekilir
		_surukle = -1
		_kay = maxf(0.0, (secili - 4) * aralik) if ogeler.size() > 14 else 0.0
		_sec_a.clear()
		_ac_a.clear()
		for o in ogeler:
			_sec_a.append(0.0)
			_ac_a.append(1.0 if o.get("acik", false) else 0.0)
	queue_redraw()

func _process(delta: float) -> void:
	_t += delta
	var hedef := 0.0
	if _boy > 0.0:   # seçili satır üstte ve altta bir satır payla görünsün
		hedef = clampf(_kay, (secili + 2.0) * aralik - _boy, (secili - 1.0) * aralik)
		hedef = clampf(hedef, 0.0, maxf(0.0, (ogeler.size() - 0.5) * aralik - _boy))
	_kay = lerpf(_kay, hedef, 1.0 - exp(-12.0 * delta))
	for i in ogeler.size():
		_sec_a[i] = move_toward(_sec_a[i], 1.0 if i == secili else 0.0, delta * (6.0 if i == secili else 9.0))
		_ac_a[i] = move_toward(_ac_a[i], 1.0 if ogeler[i].get("acik", false) else 0.0, delta * 8.0)
	queue_redraw()

func _tasi(yon: int) -> void:
	if ogeler.is_empty():
		return
	secili = wrapi(secili + yon, 0, ogeler.size())
	Ses.cal("menu_gez")

func _onayla() -> void:
	if ogeler.is_empty():
		return
	if ogeler[secili].get("kilitli", false):
		Ses.cal("menu_geri")
		return
	if ogeler[secili].has("deger"):
		_ayarla(secili, 1)
		return
	Ses.cal("menu_onay")
	secildi.emit(secili)

func _ayarla(i: int, yon: int) -> void:
	ayarlandi.emit(i, yon)
	Ses.cal("menu_gez")

func _yatay(yon: int) -> void:
	if not ogeler.is_empty() and ogeler[secili].has("deger"):
		_ayarla(secili, yon)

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
		_surukle = -1
		return
	if _kol_girdisi(e):
		get_viewport().set_input_as_handled()
		return
	if e is InputEventKey and e.pressed:
		var gezinti: bool = e.keycode in [KEY_UP, KEY_W, KEY_DOWN, KEY_S]
		var yan: bool = e.keycode in [KEY_LEFT, KEY_A, KEY_RIGHT, KEY_D]
		# basılı tutunca yalnız gezinme ve ses çubukları tekrarlar
		if e.echo and not (gezinti or (yan and not ogeler.is_empty() and ogeler[secili].has("oran"))):
			return
		match e.keycode:
			KEY_UP, KEY_W:
				_tasi(-1)
			KEY_DOWN, KEY_S:
				_tasi(1)
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_E:
				_onayla()
			KEY_LEFT, KEY_A:
				_yatay(-1)
			KEY_RIGHT, KEY_D:
				_yatay(1)
			KEY_ESCAPE, KEY_BACKSPACE, KEY_P:
				Ses.cal("menu_geri")
				geri.emit()
			_:
				return
		get_viewport().set_input_as_handled()
	elif e is InputEventMouseMotion:
		var lp: Vector2 = make_input_local(e).position
		if _surukle >= 0:
			_cubuga(_surukle, lp.x)
			return
		var i := _oge_at(lp)
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if i >= 0 else Control.CURSOR_ARROW
		if i >= 0 and i != secili:
			secili = i
			Ses.cal("menu_gez")
	elif e is InputEventMouseButton and e.pressed and _boy > 0.0 and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		var y := clampi(secili + (1 if e.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1), 0, ogeler.size() - 1)
		if y != secili:
			secili = y
			Ses.cal("menu_gez")
		get_viewport().set_input_as_handled()
	elif e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if not e.pressed:
			_surukle = -1
			return
		var lp: Vector2 = make_input_local(e).position
		var i := _oge_at(lp)
		if i >= 0:
			secili = i
			if ogeler[i].has("deger") and not ogeler[i].get("kilitli", false):
				_deger_tikla(i, lp.x)
			else:
				_onayla()
			get_viewport().set_input_as_handled()

## Ayar değerine tıklandı: çubukta o noktaya gider, anahtarı çevirir, <  > oklarında bir adım değişir.
func _deger_tikla(i: int, x: float) -> void:
	var o: Dictionary = ogeler[i]
	if o.has("oran"):
		if x > deger_x - 14.0 and x < deger_x + CUBUK + 14.0:
			_surukle = i
			_cubuga(i, x)
		return
	var dw := 120.0
	if not o.has("acik"):
		dw = Pal.font(600, 1).get_string_size("<  %s  >" % o["deger"], HORIZONTAL_ALIGNMENT_LEFT, -1, yazi_boyu).x
	if x < deger_x - 20.0 or x > deger_x + dw + 20.0:
		return   # değerin dışı: değişmez
	_ayarla(i, 1 if o.has("acik") or x > deger_x + dw * 0.5 else -1)

func _cubuga(i: int, x: float) -> void:
	var fark := roundi((clampf((x - deger_x) / CUBUK, 0.0, 1.0) - float(ogeler[i]["oran"])) / 0.05)
	if fark != 0:
		_ayarla(i, fark)

func _oge_at(p: Vector2) -> int:
	if p.x < -30 or p.x > size.x + 20:
		return -1
	if _boy > 0.0 and (p.y < -aralik * 0.5 or p.y > _boy):
		return -1
	var i := int(floor((p.y + _kay + aralik * 0.5) / aralik))
	return i if i >= 0 and i < ogeler.size() else -1

func _draw() -> void:
	var font := Pal.font(600, 1)
	var ince := Pal.font(500)
	var vurgu := Arayuz.vurgu(_t, renkli)
	for i in ogeler.size():
		var o: Dictionary = ogeler[i]
		var y := i * aralik - _kay
		var sol := 1.0   # kayan listenin üst ve alt ucunda satırlar sönümlenir
		if _boy > 0.0:
			sol = clampf((y + aralik * 0.8) / (aralik * 0.8), 0.0, 1.0) * clampf((_boy - y) / (aralik * 0.8), 0.0, 1.0)
			if sol <= 0.0:
				continue
		var ty := y + yazi_boyu * 0.36
		var kil: bool = o.get("kilitli", false)
		var s := 1.0 - pow(1.0 - _sec_a[i], 3.0)
		var tw := font.get_string_size(o["yazi"], HORIZONTAL_ALIGNMENT_LEFT, -1, yazi_boyu).x
		var x := 10.0 * s
		if s > 0.01:
			var h := minf(aralik * 0.94, yazi_boyu * 1.9)
			Arayuz.firca(self, Rect2(-22.0, y - h * 0.5, (tw + 74.0) * s, h), Pal.g(0.3, s * sol) if kil else Color(vurgu, s * sol))
		var c := Pal.g(0.3 if kil else 0.85).lerp(Pal.g(0.015), s)
		c.a = sol
		draw_string(font, Vector2(x, ty), o["yazi"], HORIZONTAL_ALIGNMENT_LEFT, -1, yazi_boyu, c)
		if o.has("deger"):
			_deger_ciz(o, i, ty, y, font, vurgu, s)
			continue
		var nx := tw + 22.0 + 44.0 * s
		if kil:
			Arayuz.kilit(self, Vector2(nx + 6.0, y + 2.0), yazi_boyu * 0.75, Pal.g(0.35 + 0.3 * s, sol))
		elif o.has("ek"):
			draw_string(ince, Vector2(nx, ty), o["ek"], HORIZONTAL_ALIGNMENT_LEFT, -1, yazi_boyu - 6, Pal.g(0.6 + 0.3 * s, sol))

func _deger_ciz(o: Dictionary, i: int, ty: float, y: float, font: Font, vurgu: Color, s: float) -> void:
	var c := Pal.g(0.5).lerp(vurgu, s)
	var yz := Pal.g(0.7 + 0.4 * s)
	var boy := yazi_boyu - 3
	if o.has("oran"):
		Arayuz.cubuk(self, Rect2(deger_x, y - 2.0, CUBUK, 4.0), o["oran"], c)
		draw_string(font, Vector2(deger_x + CUBUK + 22.0, ty), o["deger"], HORIZONTAL_ALIGNMENT_LEFT, -1, boy, yz)
	elif o.has("acik"):
		Arayuz.anahtar(self, Vector2(deger_x, y), _ac_a[i], c)
		draw_string(font, Vector2(deger_x + 50.0, ty), o["deger"], HORIZONTAL_ALIGNMENT_LEFT, -1, boy, yz)
	else:
		draw_string(font, Vector2(deger_x, ty), "<  %s  >" % o["deger"], HORIZONTAL_ALIGNMENT_LEFT, -1, boy, yz)
