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
var _kivilcim: Array = []   # cızırdayan ampulden sıçrayan kıvılcımlar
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
				if randf() < delta * 0.5:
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
			var once: float = _cizirti.get(i, 1.0)
			_cizirti[i] = move_toward(once, hedef, delta * 22.0)
			if once > 0.6 and _cizirti[i] <= 0.6 and _kivilcim.size() < 30:
				for k in 4:
					_kivilcim.append({"p": a.p, "v": Vector2(randf_range(-50, 50), randf_range(-70, -10)), "life": randf_range(0.25, 0.5)})
		for k in _kivilcim:
			k.life -= delta
			k.v.y += 260.0 * delta
			k.p += k.v * delta
		_kivilcim = _kivilcim.filter(func(k): return k.life > 0.0)
		_harf_t -= delta
		if _harf_t <= 0.0:
			_harf_t = randf_range(0.04, 0.14) if randf() < 0.7 and _harf_sonuk > 0.5 else randf_range(2.5, 7.0)
			_harf_sonuk = 0.25 if _harf_sonuk > 0.5 and _harf_t < 0.2 else 1.0
	queue_redraw()

func _draw() -> void:
	if ampul:
		_ampullu_ciz()
		return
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
		Ciz.daire(self, Vector2.ZERO, w * 0.5 + 18.0 + k * 16.0, Pal.g(1.0, 0.018 * on))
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
	var aralik := 17.0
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
	# patlaklar: sol üst köşede art arda üç tane, sağ kenarda da birkaç tane; aralarda tek tük
	# durum: 0 yanık, 1 çatlak cam (sönük), 2 cızırdayan, 3 camı kırık (tel açıkta)
	var sag_bas := nx
	var zorla := {1: 1, 2: 3, 3: 1, sag_bas + 1: 3, sag_bas + 2: 1, sag_bas + ny - 2: 1, sag_bas + ny: 1}
	var cizirti_say := 0
	for i in noktalar.size():
		var d := 0
		var r := rng.randf()
		if zorla.has(i):
			d = zorla[i]
		elif r < 0.1:
			d = 1 if rng.randf() < 0.6 else 3
		elif r < 0.2 and cizirti_say < 3:
			d = 2
			cizirti_say += 1
		_ampuller.append({"p": noktalar[i], "durum": d, "f": rng.randf(),
			"boy": rng.randf_range(0.88, 1.12), "yas": rng.randf_range(0.72, 1.0),
			"catlak": rng.randf() * TAU})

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
				Ciz.yay(self, Vector2(uc.x, y + 3.5), 2.6, 0.0, TAU, 8, Pal.g(0.3), 1.2)
			else:
				draw_line(Vector2(uc.x, y + 0.5), Vector2(uc.x, y + 6.5), Pal.g(0.36), 1.6)
		Ciz.daire(self, Vector2(uc.x, ust - 1.0), 2.5, Pal.g(0.26))
	draw_set_transform(Vector2.ZERO, eg)
	# duvara vuran sıcak hale (ampul sayısıyla orantılı)
	_hale_ciz(box.get_center(), box.size.x * 0.95, Pal.g(1.0, 0.07 * on))
	# gövde: koyu sac levha, paslı kenar
	draw_rect(box.grow(3.0), Pal.g(0.03))
	draw_rect(box, Pal.g(0.075))
	draw_rect(box.grow(-17.0), Pal.g(0.05))
	Ciz.cerceve(self, box, Pal.g(0.2), 2.0)
	Ciz.cerceve(self, box.grow(-17.0), Pal.g(0.13), 1.0)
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
	Ciz.egri(self, kab, Pal.g(0.12), 1.6)
	# ampuller: metal duy halkası, cam küre, içinde akkor tel, yansıma; yanıkların ışığı çerçevede yavaşça dolaşır
	var n_amp := _ampuller.size()
	for i in n_amp:
		var a: Dictionary = _ampuller[i]
		var p: Vector2 = a.p
		var b: float = a.boy
		var l := 0.0
		match a.durum:
			0: l = on
			2: l = on * _cizirti.get(i, 1.0)
		var dalga := 0.5 + 0.5 * sin(_t * 2.4 - float(i) * TAU * 3.0 / n_amp)
		l *= a.yas * (0.72 + 0.28 * dalga)
		# duy: koyu delik, metal halka, alt vida dişi
		Ciz.daire(self, p + Vector2(0, 1.0), 6.2 * b, Color(0, 0, 0, 0.55))
		Ciz.daire(self, p, 5.6 * b, Pal.g(0.04))
		Ciz.yay(self, p, 5.6 * b, 0.0, TAU, 16, Pal.g(0.2 + 0.25 * l), 1.3)
		Ciz.yay(self, p, 4.6 * b, PI * 0.15, PI * 0.85, 6, Pal.g(0.12), 1.0)
		if a.durum == 3:
			# camı kırık: delik, iki tel açıkta, dibinde cam kırığı
			Ciz.daire(self, p, 3.6 * b, Pal.g(0.0))
			draw_line(p + Vector2(-1.4, 2.4) * b, p + Vector2(-0.6, -2.0) * b, Pal.g(0.32), 1.0)
			draw_line(p + Vector2(1.4, 2.4) * b, p + Vector2(1.9, -0.8) * b, Pal.g(0.32), 1.0)
			var kir := PackedVector2Array([p + Vector2(-3.6, 1.2) * b, p + Vector2(-2.0, -1.2) * b, p + Vector2(-1.2, 0.8) * b, p + Vector2(0.6, -0.4) * b, p + Vector2(1.8, 1.6) * b, p + Vector2(3.6, 1.0) * b, p + Vector2(3.0, 3.0) * b, p + Vector2(-3.0, 3.0) * b])
			draw_colored_polygon(kir, Pal.g(0.2, 0.9))
			continue
		var cam := 4.0 * b
		if l > 0.05:
			_hale_ciz(p, 30.0 * b, Pal.g(1.2, 0.07 * l))
			_hale_ciz(p, 16.0 * b, Pal.g(1.5, 0.3 * l))
			Ciz.daire(self, p, cam, Pal.g(0.35 + 0.6 * l))
			Ciz.daire(self, p, cam * 0.62, Pal.g(0.5 + 0.55 * l))
			# akkor tel: küçük zikzak
			var tel := PackedVector2Array([p + Vector2(-1.6, 0.9) * b, p + Vector2(-0.8, -0.7) * b, p + Vector2(0.0, 0.7) * b, p + Vector2(0.8, -0.7) * b, p + Vector2(1.6, 0.9) * b])
			Ciz.egri(self, tel, Pal.g(2.6 + 2.4 * l), 1.2)
			# en parlak anda dört kollu ışıltı
			var yildiz := clampf((l - 0.78) * 4.0, 0.0, 1.0)
			if yildiz > 0.0:
				var u := 7.0 * b * yildiz
				draw_line(p - Vector2(u, 0), p + Vector2(u, 0), Pal.g(1.6, 0.45 * yildiz), 1.0, true)
				draw_line(p - Vector2(0, u), p + Vector2(0, u), Pal.g(1.6, 0.45 * yildiz), 1.0, true)
		else:
			# sönük cam: gri, kararmış, bazılarında çatlak
			Ciz.daire(self, p, cam, Pal.g(0.15))
			Ciz.daire(self, p + Vector2(0.6, 0.8), cam * 0.7, Pal.g(0.1))
			Ciz.egri(self, PackedVector2Array([p + Vector2(-1.6, 0.9) * b, p + Vector2(-0.6, -0.4) * b, p + Vector2(0.4, 0.5) * b]), Pal.g(0.06), 0.9)
			if a.durum == 1:
				var c: float = a.catlak
				var c1 := p + Vector2(cos(c), sin(c)) * cam * 0.9
				var c2 := p + Vector2(cos(c + 2.4), sin(c + 2.4)) * cam * 0.8
				Ciz.egri(self, PackedVector2Array([c1, p + Vector2(0.4, -0.3), c2]), Pal.g(0.36, 0.9), 0.8)
				draw_line(p + Vector2(0.4, -0.3), p + Vector2(cos(c - 1.8), sin(c - 1.8)) * cam * 0.7, Pal.g(0.3, 0.8), 0.7, true)
		# cam yansıması
		Ciz.daire(self, p + Vector2(-1.4, -1.5) * b, 1.1 * b, Pal.g(0.55 + 1.2 * l, 0.9))
		Ciz.yay(self, p, cam - 0.6, PI * 1.05, PI * 1.45, 5, Pal.g(0.5 + 0.8 * l, 0.6), 0.8)
	for k in _kivilcim:
		var kl: float = k.life * 2.5
		draw_line(k.p, k.p - k.v * 0.03, Pal.g(2.2, clampf(kl, 0.0, 1.0)), 1.2, true)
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
			Ciz.daire(self, bp, rng.randf_range(1.0, 2.6), Pal.g(0.06, 0.85))
		draw_set_transform(Vector2.ZERO, eg)
		x0 += cw
	draw_set_transform(Vector2.ZERO, 0.0)
