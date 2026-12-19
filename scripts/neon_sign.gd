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
## Ampullü eski tabela: kenarı ampul dizisiyle çevrili, bazıları patlak, biri ikisi cızırdar.
@export var ampul := false:
	set(v):
		ampul = v
		_ampuller.clear()
		queue_redraw()
## Tabelanın eğikliği (derece). Ampullü tabela bir tarafından sarkmış gibi durur.
@export var egim_deg := -4.0

var _on := 1.0        # görünen
var _target := 1.0    # hedef
var _off_t := 0.0
var _stutter := 0
var _t := 0.0
var _ampuller: Array = []   # {p, durum: 0 yanık, 1 patlak, 2 cızırdayan, f}
var _cizirti := {}          # cızırdayan ampul -> parlaklık
var _harf_sonuk := 1.0      # bir harfin arada kararması
var _harf_t := 3.0
static var _hale: Texture2D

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
	if ampul:
		for i in _ampuller.size():
			var a: Dictionary = _ampuller[i]
			if a.durum != 2:
				continue
			# cızırdayan ampul: çoğu zaman yanık, ara ara titreyip söner
			var hedef := 1.0
			var dalga := sin(_t * (5.0 + a.f * 3.0) + a.f * 9.0) + sin(_t * 17.0 + a.f * 4.0) * 0.6
			if dalga > 1.05:
				hedef = 0.08
			_cizirti[i] = move_toward(_cizirti.get(i, 1.0), hedef, delta * 22.0)
		_harf_t -= delta
		if _harf_t <= 0.0:
			_harf_t = randf_range(0.04, 0.14) if randf() < 0.7 and _harf_sonuk > 0.5 else randf_range(2.5, 7.0)
			_harf_sonuk = 0.25 if _harf_sonuk > 0.5 and _harf_t < 0.2 else 1.0
	queue_redraw()

func _draw() -> void:
	if ampul:
		_ampullu_ciz()
		return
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


static func _hale_dokusu() -> Texture2D:
	if _hale == null:
		var gr := Gradient.new()
		gr.offsets = PackedFloat32Array([0.0, 0.25, 0.6, 1.0])
		gr.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.55), Color(1, 1, 1, 0.14), Color(1, 1, 1, 0)])
		var t := GradientTexture2D.new()
		t.gradient = gr
		t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = Vector2(0.5, 0.5)
		t.fill_to = Vector2(1.0, 0.5)
		t.width = 64
		t.height = 64
		_hale = t
	return _hale

func _hale_ciz(p: Vector2, r: float, c: Color) -> void:
	draw_texture_rect(_hale_dokusu(), Rect2(p - Vector2(r, r), Vector2(r, r) * 2.0), false, c)

func _kutu(font: Font) -> Rect2:
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	return Rect2(-w * 0.5 - 30, -font_size - 18, w + 60, font_size + 44)

func _ampulleri_kur(box: Rect2) -> void:
	_ampuller.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(text) + 11
	var ic := box.grow(-9.0)
	var aralik := 15.0
	var nx := maxi(2, int(round(ic.size.x / aralik)))
	var ny := maxi(2, int(round(ic.size.y / aralik)))
	var noktalar: Array[Vector2] = []
	for i in nx:
		noktalar.append(Vector2(ic.position.x + ic.size.x * i / nx, ic.position.y))
	for i in ny:
		noktalar.append(Vector2(ic.end.x, ic.position.y + ic.size.y * i / ny))
	for i in nx:
		noktalar.append(Vector2(ic.end.x - ic.size.x * i / nx, ic.end.y))
	for i in ny:
		noktalar.append(Vector2(ic.position.x, ic.end.y - ic.size.y * i / ny))
	# patlaklar: tek tek ve bir köşede art arda birkaç tane (eski tabela)
	var olu_bas := rng.randi_range(0, noktalar.size() - 1)
	var cizirti_say := 0
	for i in noktalar.size():
		var d := 0
		var r := rng.randf()
		if (i - olu_bas + noktalar.size()) % noktalar.size() < 3:
			d = 1
		elif r < 0.17:
			d = 1
		elif r < 0.26 and cizirti_say < 3:
			d = 2
			cizirti_say += 1
		_ampuller.append({"p": noktalar[i], "durum": d, "f": rng.randf()})

func _ampullu_ciz() -> void:
	var font: Font = ThemeDB.fallback_font if Engine.is_editor_hint() else Pal.font(800, 4)
	var box := _kutu(font)
	if _ampuller.is_empty():
		_ampulleri_kur(box)
	var on := _on * (1.0 + 0.03 * sin(_t * 7.0) * sin(_t * 1.7))
	# askı: iki kısa zincir, biri uzun olduğu için tabela eğik sarkar
	var eg := deg_to_rad(egim_deg)
	var sol := Vector2(box.position.x + 22, box.position.y).rotated(eg)
	var sag := Vector2(box.end.x - 22, box.position.y).rotated(eg)
	var ust := minf(sol.y, sag.y) - 22.0
	for uc: Vector2 in [sol, sag]:
		var n := int((uc.y - ust) / 6.0)
		# zincir: dik ve yan duran halkalar sırayla
		for k in n:
			var y := ust + k * 6.0
			if k % 2 == 0:
				draw_arc(Vector2(uc.x, y + 3.5), 2.6, 0.0, TAU, 8, Pal.g(0.3), 1.2)
			else:
				draw_line(Vector2(uc.x, y + 0.5), Vector2(uc.x, y + 6.5), Pal.g(0.36), 1.6)
		draw_circle(Vector2(uc.x, ust - 1.0), 2.5, Pal.g(0.26))
	draw_set_transform(Vector2.ZERO, eg)
	# duvara vuran sıcak hale (ampul sayısıyla orantılı)
	_hale_ciz(box.get_center(), box.size.x * 0.95, Pal.g(1.0, 0.07 * on))
	# gövde: koyu sac levha, paslı kenar
	draw_rect(box.grow(3.0), Pal.g(0.03))
	draw_rect(box, Pal.g(0.075))
	draw_rect(box.grow(-17.0), Pal.g(0.05))
	draw_rect(box, Pal.g(0.2), false, 2.0, true)
	draw_rect(box.grow(-17.0), Pal.g(0.13), false, 1.0, true)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(text) + 3
	for i in 7:
		# pas akıntıları: ampul deliklerinden aşağı süzülen koyu izler
		var x := rng.randf_range(box.position.x + 8, box.end.x - 8)
		var y := rng.randf_range(box.position.y + 4, box.end.y - 22)
		draw_rect(Rect2(x, y, rng.randf_range(1.5, 3.0), rng.randf_range(8, 22)), Pal.g(0.02, 0.6))
	for i in 6:
		var lp := Vector2(rng.randf_range(box.position.x, box.end.x), rng.randf_range(box.position.y, box.end.y))
		_hale_ciz(lp, rng.randf_range(10, 26), Color(0, 0, 0, rng.randf_range(0.25, 0.5)))
	for i in 9:
		var cx := rng.randf_range(box.position.x + 20, box.end.x - 40)
		var cy := rng.randf_range(box.position.y + 18, box.end.y - 18)
		draw_line(Vector2(cx, cy), Vector2(cx + rng.randf_range(10, 34), cy + rng.randf_range(-2, 2)), Pal.g(0.2, 0.35), 1.0)
	for k in 5:
		draw_rect(Rect2(box.position.x, box.end.y - 4 - k * 3, box.size.x, 3), Color(0, 0, 0, 0.09))
	# sarkan kopuk kablo
	var kb := Vector2(box.end.x - 6, box.end.y - 2)
	var kab := PackedVector2Array()
	for k in 7:
		var tt := k / 6.0
		kab.append(kb + Vector2(tt * 10.0 + sin(_t * 1.3 + tt * 2.0) * 2.0 * tt, tt * 30.0))
	draw_polyline(kab, Pal.g(0.12), 1.6, true)
	# ampuller
	for i in _ampuller.size():
		var a: Dictionary = _ampuller[i]
		var p: Vector2 = a.p
		var l := 0.0
		match a.durum:
			0: l = on
			2: l = on * _cizirti.get(i, 1.0)
		draw_circle(p, 4.6, Pal.g(0.02))                 # duy
		if l > 0.05:
			_hale_ciz(p, 15.0, Pal.g(1.4, 0.32 * l))
			draw_circle(p, 3.4, Pal.g(0.5 + 1.6 * l))
			draw_circle(p + Vector2(-0.8, -0.9), 1.4, Pal.g(1.2 + 1.8 * l))
		else:
			# patlak: soluk gri cam, içinde kopuk tel
			draw_circle(p, 3.3, Pal.g(0.17))
			draw_line(p + Vector2(-1.6, 0.8), p + Vector2(0.5, -1.2), Pal.g(0.08), 1.0)
			draw_circle(p + Vector2(-1.0, -1.1), 0.9, Pal.g(0.3))
	# yazı: boyalı harfler, ampullerin ışığıyla aydınlanır; bir harf arada kararır
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var x0 := -w * 0.5
	var taban := box.position.y + box.size.y * 0.5 + font_size * 0.36
	var sonuk_harf := text.length() / 2
	for i in text.length():
		var ch := text.substr(i, 1)
		var cw := font.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		var hp := Vector2(x0, taban + (1.5 if i == text.length() - 1 else 0.0))
		var hl := on * (_harf_sonuk if i == sonuk_harf else 1.0)
		_hale_ciz(hp + Vector2(cw * 0.5, -font_size * 0.35), font_size * 0.75, Pal.g(1.0, 0.1 * hl))
		# son harf vidası gevşemiş: hafif yana yatık
		var gevsek := 0.13 if i == text.length() - 1 else 0.0
		var pivot := hp + Vector2(cw * 0.5, -font_size * 0.35)
		draw_set_transform_matrix(Transform2D(eg, Vector2.ZERO) * Transform2D(gevsek, pivot) * Transform2D(0.0, -pivot))
		draw_string_outline(font, hp, ch, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 5, Pal.g(0.0, 0.8))
		draw_string(font, hp, ch, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Pal.g(0.3 + 1.0 * hl))
		# dökülmüş boya: harfin üstünde koyu benekler
		for k in 5:
			var bp := hp + Vector2(rng.randf_range(2, cw - 2), -rng.randf_range(3, font_size * 0.7))
			draw_circle(bp, rng.randf_range(1.0, 2.6), Pal.g(0.06, 0.85))
		draw_set_transform(Vector2.ZERO, eg)
		x0 += cw
	draw_set_transform(Vector2.ZERO, 0.0)
