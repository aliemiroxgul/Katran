extends SceneTree
## Kayıp Damlalar'ın çizgi roman kareleri (e1..e4): oyunun kendi dokuları + karakter sayfasındaki Katran,
## 1536x1024'te kurulur, üstünden mürekkep / tarama / nokta dokusu geçer. Büyütme yok. Çalıştır:
##   godot --path . --script res://sanat/araclar/ek_panel.gd [-- klasör]

const B := Vector2(1536, 1024)
const MUREKKEP := Color(0.035, 0.035, 0.04)

var _tx := {}
var _rng := RandomNumberGenerator.new()

func _initialize() -> void: _kos.call_deferred()

func _kos() -> void:
	var kl := "res://sanat/hikaye/panel"
	if OS.get_cmdline_user_args().size() > 0:
		kl = OS.get_cmdline_user_args()[0]
	_katran_kes()
	for o: Array in [["e1_tahliye", _tahliye], ["e2_kapilar", _kapilar], ["e3_buhar", _buhar], ["e4_kale", _kale]]:
		_rng.seed = 11
		var v := SubViewport.new()
		v.size = Vector2i(B)
		v.use_hdr_2d = false
		v.msaa_2d = Viewport.MSAA_8X
		v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		root.add_child(v)
		(o[1] as Callable).call(v)
		for i in 4: await process_frame
		await RenderingServer.frame_post_draw
		var im := v.get_texture().get_image()
		im.convert(Image.FORMAT_RGB8)
		im.save_jpg("%s/%s.jpg" % [kl, o[0]], 0.94)
		print(o[0], " ", im.get_size())
		v.queue_free()
	quit()

# ------------------------------------------------------------------ yardımcılar

func _doku(yol: String) -> Texture2D:
	if not _tx.has(yol):
		var im := Image.load_from_file("res://sanat/%s" % yol)
		im.convert(Image.FORMAT_RGBA8)
		_tx[yol] = ImageTexture.create_from_image(im)
	return _tx[yol]

## Karakter sayfasından pozları gri zeminden ayırır (kenardan ve deliklerden taşan zemin silinir).
func _katran_kes() -> void:
	var im := Image.load_from_file("res://sanat/hikaye/sheet_katran/sheet_katran.png")
	im.convert(Image.FORMAT_RGBA8)
	for p: Array in [["yan", Rect2i(50, 20, 290, 520)], ["on", Rect2i(415, 20, 330, 520)], ["arka", Rect2i(1145, 20, 330, 520)],
			["urkek", Rect2i(310, 585, 275, 430)], ["damla", Rect2i(1220, 590, 275, 425)]]:
		var r: Rect2i = p[1]
		var k := im.get_region(r)
		var w := r.size.x
		var h := r.size.y
		var bg := k.get_pixel(3, 3)
		var zemin := PackedByteArray()
		zemin.resize(w * h)
		for y in h:
			for x in w:
				var c := k.get_pixel(x, y)
				if absf(c.r - bg.r) + absf(c.g - bg.g) + absf(c.b - bg.b) < 0.16 and c.r > c.b + 0.015:
					zemin[y * w + x] = 1
		# bağlı bölgeler: küçükler gövdedeki parlamadır, zemin sayma
		var gor := PackedByteArray()
		gor.resize(w * h)
		for y in h:
			for x in w:
				var b := y * w + x
				if zemin[b] == 0 or gor[b] == 1:
					continue
				var yig := PackedInt32Array([b])
				var hepsi := PackedInt32Array()
				gor[b] = 1
				while not yig.is_empty():
					var q := yig[-1]
					yig.remove_at(yig.size() - 1)
					hepsi.append(q)
					var qx := q % w
					for d: int in [(-1 if qx > 0 else 0), (1 if qx < w - 1 else 0), -w, w]:
						var z := q + d
						if z >= 0 and z < w * h and zemin[z] == 1 and gor[z] == 0:
							gor[z] = 1
							yig.append(z)
				if hepsi.size() < 260:
					for q in hepsi:
						zemin[q] = 0
		for y in h:
			for x in w:
				if zemin[y * w + x] == 1:
					k.set_pixel(x, y, Color(0.04, 0.04, 0.045, 0.0))
				else:   # zemine komşu piksel: gri saçak kalmasın
					var kom := 0
					for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
						var n := Vector2i(x, y) + d
						if n.x >= 0 and n.y >= 0 and n.x < w and n.y < h and zemin[n.y * w + n.x] == 1:
							kom += 1
					if kom > 0:
						k.set_pixel(x, y, Color(0.04, 0.04, 0.045, 0.6))
		_tx["k_" + String(p[0])] = ImageTexture.create_from_image(k)

func _katman(v: SubViewport, ciz: Callable, ekle := false) -> Node2D:
	var n := Node2D.new()
	if ekle:
		var m := CanvasItemMaterial.new()
		m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		n.material = m
	v.add_child(n)
	n.draw.connect(ciz.bind(n))
	return n

## Çizgi roman süzgeci: altındaki her şeyi ton basamaklarına, taramaya ve nokta dokusuna çevirir (renkli yerler korunur).
func _murekkep(v: SubViewport, isik := 1.0) -> void:
	var b := BackBufferCopy.new()
	b.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT
	v.add_child(b)
	var r := ColorRect.new()
	r.size = B
	var sh := Shader.new()
	sh.code = """
shader_type canvas_item;
uniform sampler2D ekran : hint_screen_texture, filter_linear;
uniform float isik = 1.0;
float lum(vec2 u) { return dot(texture(ekran, u).rgb, vec3(0.3, 0.59, 0.11)); }
void fragment() {
	vec2 px = 1.0 / vec2(1536.0, 1024.0);
	vec2 p = SCREEN_UV / px;
	vec3 c = texture(ekran, SCREEN_UV).rgb;
	float l = lum(SCREEN_UV) * isik;
	float doy = max(c.r, max(c.g, c.b)) - min(c.r, min(c.g, c.b));
	// keskinlik + kenar mürekkebi
	float or = (lum(SCREEN_UV + vec2(px.x, 0.0)) + lum(SCREEN_UV - vec2(px.x, 0.0)) + lum(SCREEN_UV + vec2(0.0, px.y)) + lum(SCREEN_UV - vec2(0.0, px.y))) * 0.25 * isik;
	l += (l - or) * 1.6;
	float gx = lum(SCREEN_UV + vec2(1.5 * px.x, 0.0)) - lum(SCREEN_UV - vec2(1.5 * px.x, 0.0));
	float gy = lum(SCREEN_UV + vec2(0.0, 1.5 * px.y)) - lum(SCREEN_UV - vec2(0.0, 1.5 * px.y));
	float kenar = length(vec2(gx, gy)) * isik;
	l = smoothstep(0.02, 0.92, l);
	float t = l;
	t *= 1.0 - 0.55 * smoothstep(0.10, 0.34, kenar) * (1.0 - smoothstep(0.55, 0.9, l));
	// tarama: koyularda çapraz, orta tonda tek yön çizgi
	float n = 0.8 * sin(p.x * 0.021 + p.y * 0.013) + 0.6 * sin(p.y * 0.037);
	float h1 = abs(fract((p.x + p.y) / 7.0 + n * 0.12) - 0.5) * 2.0;
	float h2 = abs(fract((p.x - p.y) / 8.0 - n * 0.10) - 0.5) * 2.0;
	t *= 1.0 - 0.42 * smoothstep(0.45, 0.75, h1) * smoothstep(0.48, 0.16, l);
	t *= 1.0 - 0.45 * smoothstep(0.5, 0.8, h2) * smoothstep(0.24, 0.06, l);
	// açıkta ince nokta dokusu
	vec2 g = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * p / 5.0;
	float nokta = length(fract(g) - 0.5);
	t *= 1.0 - 0.16 * smoothstep(0.34, 0.2, nokta) * smoothstep(0.25, 0.5, l) * smoothstep(0.95, 0.7, l);
	vec3 gri = vec3(t);
	COLOR = vec4(mix(gri, c * (0.75 + 0.35 * t), smoothstep(0.10, 0.25, doy)), 1.0);
}
"""
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("isik", isik)
	r.material = m
	v.add_child(r)

## Gökkuşağı damla: öteki karelerdeki gibi mürekkep konturlu, içi renk geçişli.
func _damla(ci: CanvasItem, m: Vector2, r: float, parla := 1.0) -> void:
	var pts := PackedVector2Array()
	var ren := PackedColorArray()
	var dis := PackedVector2Array()
	for i in 48:
		var a := TAU * i / 48.0
		var p := Vector2(sin(a) * r * (1.0 - 0.0), -cos(a) * r)
		if p.y < 0.0:   # üst yarı sivrilir
			var u := -p.y / r
			p = Vector2(p.x * pow(1.0 - u, 0.55) * 1.0 if u > 0.0 else p.x, -r * 2.1 * u)
		pts.append(m + p)
		dis.append(m + p * 1.0 + p.normalized() * 2.6)
		var t := clampf((p.y / r + 2.1) / 3.1, 0.0, 1.0)
		var c := Color(1.0, 0.86, 0.45).lerp(Color(1.0, 0.48, 0.42), smoothstep(0.1, 0.5, t)).lerp(Color(0.62, 0.42, 0.95), smoothstep(0.45, 0.75, t)).lerp(Color(0.25, 0.78, 0.95), smoothstep(0.7, 1.0, t))
		if p.x > r * 0.2:
			c = c.lerp(Color(0.45, 0.9, 0.6), 0.35)
		ren.append(c)
	ci.draw_colored_polygon(dis, MUREKKEP)
	ci.draw_polygon(pts, ren)
	ci.draw_circle(m + Vector2(-r * 0.35, r * 0.1), r * 0.2, Color(1, 1, 1, 0.95), true, -1, true)
	ci.draw_arc(m, r * 0.72, 0.3, 1.5, 12, Color(1, 1, 1, 0.75), maxf(1.5, r * 0.1), true)
	if parla <= 0.0:
		return

func _hale(ci: CanvasItem, m: Vector2, r: Vector2, c: Color) -> void:
	for i in 26:
		var u := 1.0 - i / 26.0
		ci.draw_set_transform(m, 0.0, r * u)
		ci.draw_circle(Vector2.ZERO, 1.0, Color(c, c.a / 34.0))
	ci.draw_set_transform(Vector2.ZERO)

func _huzme(ci: CanvasItem, a: Vector2, b: Vector2, w0: float, w1: float, g: float) -> void:
	for k in 5:
		var u := 1.0 - k * 0.17
		ci.draw_polygon(PackedVector2Array([a + Vector2(-w0 * u, 0), a + Vector2(w0 * u, 0), b + Vector2(w1 * u, 0), b + Vector2(-w1 * u, 0)]),
			PackedColorArray([Color(1, 1, 1, g * 0.3), Color(1, 1, 1, g * 0.3), Color(1, 1, 1, g * 0.07), Color(1, 1, 1, g * 0.07)]))

func _karart(ci: CanvasItem, r: Rect2, ust: float, alt: float) -> void:
	ci.draw_polygon(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]),
		PackedColorArray([Color(0, 0, 0, ust), Color(0, 0, 0, ust), Color(0, 0, 0, alt), Color(0, 0, 0, alt)]))

## Islak taş zemin: perspektif derzler + yansıyan ışık.
func _zemin(ci: CanvasItem, y0: float, ton := 0.3) -> void:
	ci.draw_polygon(PackedVector2Array([Vector2(0, y0), Vector2(B.x, y0), B, Vector2(0, B.y)]),
		PackedColorArray([Color(ton, ton, ton), Color(ton, ton, ton), Color(ton * 0.55, ton * 0.55, ton * 0.55), Color(ton * 0.55, ton * 0.55, ton * 0.55)]))
	var kac := Vector2(B.x * 0.5, y0 - 420.0)
	for i in range(-13, 14):
		var x := B.x * 0.5 + i * 170.0
		var d := (Vector2(x, B.y) - kac)
		ci.draw_line(kac + d * ((y0 - kac.y) / d.y), Vector2(x, B.y), Color(0, 0, 0, 0.75), 2.5, true)
	var y := y0 + 14.0
	var ad := 18.0
	while y < B.y:
		ci.draw_line(Vector2(0, y), Vector2(B.x, y), Color(0, 0, 0, 0.75), 1.5 + ad * 0.03, true)
		ci.draw_line(Vector2(0, y + 2.5), Vector2(B.x, y + 2.5), Color(1, 1, 1, 0.12), 1.2, true)
		ad *= 1.42
		y += ad
	for i in 70:   # kırık, ıslak parlamalar
		var p := Vector2(_rng.randf_range(0, B.x), _rng.randf_range(y0 + 8, B.y))
		var w := _rng.randf_range(10, 60) * (p.y - y0 + 60) / 200.0
		ci.draw_line(p, p + Vector2(w, _rng.randf_range(-1, 1)), Color(1, 1, 1, _rng.randf_range(0.06, 0.3)), _rng.randf_range(1.0, 2.6), true)

func _kat(ci: CanvasItem, ad: String, alt_orta: Vector2, olcek := 1.0, ayna := false, ton := 1.0) -> void:
	var t: Texture2D = _tx["k_" + ad]
	var s := t.get_size() * olcek
	ci.draw_set_transform(alt_orta, 0.0, Vector2(-1.0 if ayna else 1.0, 1.0))
	ci.draw_texture_rect(t, Rect2(Vector2(-s.x * 0.5, -s.y), s), false, Color(ton, ton, ton))
	ci.draw_set_transform(Vector2.ZERO)

# ------------------------------------------------------------------ kareler

## 1: yağmurla ızgaradan süzülen renk damlaları.
func _tahliye(v: SubViewport) -> void:
	var zy := 800.0
	_katman(v, func(ci: Node2D):
		ci.draw_texture_rect_region(_doku("doku/kanal_duvar.png"), Rect2(0, -120, 1352, 920), Rect2(0, 104, 1352, 920), Color(3.4, 3.4, 3.4))
		ci.draw_texture_rect_region(_doku("doku/kanal_duvar.png"), Rect2(1352, -120, 184, 920), Rect2(0, 104, 184, 920), Color(3.4, 3.4, 3.4))
		_zemin(ci, zy, 0.34)
		_karart(ci, Rect2(0, 0, B.x, 260), 0.75, 0.0)
		for i in 10:   # iki yan karanlık
			_karart(ci, Rect2(0, 0, 40.0 * i, B.y), 0.09, 0.09)
			_karart(ci, Rect2(B.x - 40.0 * i, 0, 40.0 * i, B.y), 0.09, 0.09))
	_katman(v, func(ci: Node2D):
		_huzme(ci, Vector2(800, 40), Vector2(790, 900), 190.0, 420.0, 0.26)
		_hale(ci, Vector2(790, 880), Vector2(470, 90), Color(1, 1, 1, 0.5)), true)
	_katman(v, func(ci: Node2D):
		# sokak ızgarası
		ci.draw_rect(Rect2(0, 0, B.x, 46), MUREKKEP)
		ci.draw_rect(Rect2(600, 0, 400, 40), Color(0.97, 0.97, 0.97))
		for i in 15:
			ci.draw_rect(Rect2(600 + i * 28, 0, 13, 46), MUREKKEP)
		ci.draw_rect(Rect2(586, 34, 428, 18), Color(0.1, 0.1, 0.1))
		ci.draw_line(Vector2(586, 52), Vector2(1014, 52), Color(0.75, 0.75, 0.75), 2.5, true)
		for i in 90:   # yağmur
			var p := Vector2(_rng.randf_range(620, 985), _rng.randf_range(50, 860))
			p.x += (p.x - 800) * p.y / 900.0
			ci.draw_line(p, p + Vector2((p.x - 800) * 0.05, _rng.randf_range(26, 80)), Color(1, 1, 1, _rng.randf_range(0.5, 1.0)), _rng.randf_range(1.6, 3.0), true)
		for h: Array in [[Vector2(720, 890), 74.0], [Vector2(930, 930), 96.0], [Vector2(560, 950), 60.0], [Vector2(1080, 872), 44.0]]:   # suda halkalar
			for k in 3:
				ci.draw_set_transform(h[0], 0.0, Vector2(1.0, 0.24))
				ci.draw_arc(Vector2.ZERO, h[1] * (0.4 + k * 0.34), 0, TAU, 64, Color(1, 1, 1, 0.85 - k * 0.24), 4.0, true)
				ci.draw_set_transform(Vector2.ZERO))
	_murekkep(v, 1.25)
	_katman(v, func(ci: Node2D):
		for d: Array in [[Vector2(700, 300), 24.0], [Vector2(905, 470), 34.0], [Vector2(770, 660), 44.0], [Vector2(955, 210), 18.0], [Vector2(640, 520), 20.0]]:
			_hale(ci, d[0], Vector2(d[1], d[1]) * 4.0, Color(1.0, 0.9, 0.85, 0.5)), true)
	_katman(v, func(ci: Node2D):
		for d: Array in [[Vector2(700, 300), 24.0], [Vector2(905, 470), 34.0], [Vector2(770, 660), 44.0], [Vector2(955, 210), 18.0], [Vector2(640, 520), 20.0]]:
			var m: Vector2 = d[0]
			ci.draw_line(m + Vector2(0, -d[1] * 2.6), m + Vector2(0, -d[1] * 6.0), Color(1, 1, 1, 0.6), 2.5, true)
			_damla(ci, m, d[1]))

## 2: üç kemerli kapı, önünde Katran.
func _kapilar(v: SubViewport) -> void:
	var zy := 760.0
	_katman(v, func(ci: Node2D):
		var t := _doku("doku/kanal_duvar.png")
		var d := Color(3.6, 3.6, 3.6)
		for i in 2:   # düz duvar: boru altındaki taş örgü
			ci.draw_texture_rect_region(t, Rect2(i * 1352, 0, 1352, 680), Rect2(0, 0, 1352, 680), d)
		for i in 3:   # üç kemer (1:1)
			ci.draw_texture_rect_region(t, Rect2(i * 512 - 14, 416, 540, 344), Rect2(118, 680, 540, 344), d)
		_zemin(ci, zy, 0.32)
		_karart(ci, Rect2(0, 0, B.x, 200), 0.7, 0.0))
	_katman(v, func(ci: Node2D):
		for i in 3:
			var x := i * 512 + 256.0
			_huzme(ci, Vector2(x, 330), Vector2(x, 850), 26.0, 190.0, 0.26)
			_hale(ci, Vector2(x, 320), Vector2(120, 120), Color(1, 1, 1, 0.9))
			_hale(ci, Vector2(x, 850), Vector2(230, 50), Color(1, 1, 1, 0.45)), true)
	_katman(v, func(ci: Node2D):
		var l := _doku("kare/kafes_lamba.png")
		for i in 3:
			var x := i * 512 + 256.0
			ci.draw_line(Vector2(x, 0), Vector2(x, 210), MUREKKEP, 7.0, true)
			ci.draw_texture_rect(l, Rect2(x - 48, 150, 96, 248), false, Color(1.5, 1.5, 1.5))
			ci.draw_circle(Vector2(x, 322), 15.0, Color.WHITE, true, -1, true))
	_katman(v, func(ci: Node2D):
		ci.draw_set_transform(Vector2(512, 1002), 0.0, Vector2(1.0, 0.16))
		ci.draw_circle(Vector2.ZERO, 190.0, Color(0, 0, 0, 0.75), true, -1, true)
		ci.draw_set_transform(Vector2.ZERO)
		_kat(ci, "arka", Vector2(512, 1014), 1.0, false, 1.15))
	_murekkep(v, 1.2)

## 3: buhar kuyusu. Alttan kaynayan buhar, üstte buz tutmuş borular, arada buharlaşan Katran.
func _buhar(v: SubViewport) -> void:
	_katman(v, func(ci: Node2D):
		var t := _doku("doku/kanal_duvar.png")
		for i in 2:
			ci.draw_texture_rect_region(t, Rect2(i * 1352, 0, 1352, 680), Rect2(0, 0, 1352, 680), Color(2.6, 2.6, 2.6))
			ci.draw_texture_rect_region(t, Rect2(i * 1352, 680, 1352, 344), Rect2(0, 336, 1352, 344), Color(2.6, 2.6, 2.6))
		# buz sarkıtları
		for i in 64:
			var x := _rng.randf_range(0, B.x)
			var y := 322.0 if i % 2 == 0 else 186.0
			var w := _rng.randf_range(7, 17)
			var h := _rng.randf_range(26, 125)
			ci.draw_colored_polygon(PackedVector2Array([Vector2(x - w, y), Vector2(x + w, y), Vector2(x + 1, y + h)]), Color(0.9, 0.9, 0.9))
			ci.draw_line(Vector2(x + w * 0.4, y), Vector2(x + 1, y + h), Color(0.25, 0.25, 0.25), 2.5, true)
			ci.draw_line(Vector2(x - w, y), Vector2(x + 1, y + h), MUREKKEP, 2.0, true))
	_katman(v, func(ci: Node2D):
		_hale(ci, Vector2(770, 560), Vector2(420, 330), Color(1, 1, 1, 0.6)), true)
	# sütunlar Katran'ın arkasında, alt bulut önünde
	var duman := Rect2(1236, 424, 166, 186)     # kaynak: tek kabarık duman
	var yigin := Rect2(1200, 772, 336, 150)     # kaynak: yere çöken bulut
	var sut: Array = []
	for yan: float in [250.0, 1290.0]:
		for k in 5:
			var w := 215.0 + k * 22.0
			sut.append([duman, Rect2(yan - w * 0.5 + sin(k * 1.9 + yan) * 42.0, 330.0 + k * 104.0, w, w * 1.1), k % 2 == 0])
	_bulut(v, sut, 0.24)
	_katman(v, func(ci: Node2D): _kat(ci, "urkek", Vector2(770, 830), 1.12, false, 1.2))
	_murekkep(v, 1.15)
	var alt: Array = []
	for sira in 4:
		for k in 6:
			alt.append([yigin, Rect2(-150.0 + k * 290.0 - (sira % 2) * 140.0, 690.0 + sira * 84.0 + sin(k * 2.3 + sira) * 18.0, 430, 192), (k + sira) % 2 == 0])
	_bulut(v, alt, 0.26)
## Döküm karesindeki elle çizilmiş dumanı keser: koyu zemin saydamlaşır, kenarlar yumuşar. [kaynak, hedef, ayna]
func _bulut(v: SubViewport, parcalar: Array, yan: float) -> void:
	var sh := Shader.new()
	sh.code = """
shader_type canvas_item;
uniform vec4 bolge;
uniform float yan = 0.4;
void fragment() {
	vec2 q = (UV - bolge.xy) / bolge.zw;
	vec4 c = texture(TEXTURE, UV);
	float l = dot(c.rgb, vec3(0.3, 0.59, 0.11));
	float bl = dot(textureLod(TEXTURE, UV, 4.0).rgb, vec3(0.3, 0.59, 0.11));
	float a = smoothstep(0.0, yan, q.x) * smoothstep(1.0, 1.0 - yan, q.x) * smoothstep(0.0, 0.25, q.y) * smoothstep(1.0, 0.75, q.y);
	COLOR = vec4(vec3(l), a * smoothstep(0.30, 0.52, bl + l * 0.15));
}
"""
	var im := Image.load_from_file("res://sanat/hikaye/panel/a3_dokum.jpg")
	im.generate_mipmaps()
	var t := ImageTexture.create_from_image(im)
	for p: Array in parcalar:
		var k: Rect2 = p[0]
		var s := Sprite2D.new()
		s.texture = t
		s.region_enabled = true
		s.region_rect = k
		s.centered = false
		s.flip_h = p[2]
		s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		s.position = (p[1] as Rect2).position
		s.scale = (p[1] as Rect2).size / k.size
		var m := ShaderMaterial.new()
		m.shader = sh
		m.set_shader_parameter("bolge", Vector4(k.position.x / 1536.0, k.position.y / 1024.0, k.size.x / 1536.0, k.size.y / 1024.0))
		m.set_shader_parameter("yan", yan)
		s.material = m
		v.add_child(s)

## 4: kalenin mühürlü kapısı. Üç mühür, arkasından sızan renk.
func _kale(v: SubViewport) -> void:
	var m := Vector2(850, 430)
	_katman(v, func(ci: Node2D):
		var t := _doku("doku/fener_tas.png")
		for y in 5:
			for x in 7:
				ci.draw_texture_rect(t, Rect2(x * 246 - 60, y * 246 - 180, 246, 246), false, Color(0.95, 0.95, 0.95))
		# kemer taşları
		for i in 15:
			var a0 := PI + PI * i / 15.0
			var a1 := PI + PI * (i + 1) / 15.0
			var g := _rng.randf_range(0.34, 0.52)
			var dort := PackedVector2Array([m + Vector2.from_angle(a0) * 330, m + Vector2.from_angle(a0) * 420, m + Vector2.from_angle((a0 + a1) * 0.5) * 426, m + Vector2.from_angle(a1) * 420, m + Vector2.from_angle(a1) * 330])
			ci.draw_colored_polygon(dort, Color(g, g, g))
			dort.append(dort[0])
			ci.draw_polyline(dort, MUREKKEP, 6.0, true)
		for yan: float in [-1.0, 1.0]:
			for k in 5:
				var g := _rng.randf_range(0.32, 0.5)
				var rr := Rect2(m.x + (330 if yan > 0 else -420), m.y + k * 92, 90, 92)
				ci.draw_rect(rr, Color(g, g, g))
				ci.draw_rect(rr, MUREKKEP, false, 6.0)
		# kapı kanatları: kalaslar
		var kap := PackedVector2Array()
		for i in 41:
			kap.append(m + Vector2.from_angle(PI + PI * i / 40.0) * 328)
		kap.append(m + Vector2(328, 450))
		kap.append(m + Vector2(-328, 450))
		ci.draw_colored_polygon(kap, Color(0.3, 0.3, 0.3))
		for i in 13:
			var x := -328.0 + i * 54.6
			var ust := -sqrt(maxf(0.0, 328.0 * 328.0 - x * x))
			ci.draw_line(m + Vector2(x, ust), m + Vector2(x, 450), MUREKKEP, 5.0, true)
			for k in 5:   # damar
				var x2 := x + _rng.randf_range(8, 46)
				if absf(x2) < 300:
					var u2 := -sqrt(328.0 * 328.0 - x2 * x2)
					var ya := _rng.randf_range(u2 + 10, 380)
					ci.draw_line(m + Vector2(x2, ya), m + Vector2(x2 + _rng.randf_range(-3, 3), minf(ya + _rng.randf_range(40, 210), 446)), Color(0.55, 0.55, 0.55, 0.7) if k % 2 == 0 else Color(0.1, 0.1, 0.1, 0.8), 2.0, true)
		for yb: float in [-70.0, 330.0]:   # demir kuşak
			var yx := sqrt(328.0 * 328.0 - minf(yb, 0.0) * minf(yb, 0.0)) - 4.0
			ci.draw_rect(Rect2(m.x - yx, m.y + yb, yx * 2.0, 44), Color(0.2, 0.2, 0.2))
			ci.draw_line(m + Vector2(-yx, yb), m + Vector2(yx, yb), Color(0.75, 0.75, 0.75), 3.0, true)
			ci.draw_line(m + Vector2(-yx, yb + 44), m + Vector2(yx, yb + 44), MUREKKEP, 5.0, true)
			for i in 11:
				var px := m + Vector2(-yx + 24 + i * (yx * 2.0 - 48) / 10.0, yb + 22)
				ci.draw_circle(px, 9.0, MUREKKEP, true, -1, true)
				ci.draw_circle(px + Vector2(-2, -2), 5.5, Color(0.7, 0.7, 0.7), true, -1, true)
		_zemin(ci, 880.0, 0.36)
		for i in 12:
			_karart(ci, Rect2(0, 0, 44.0 * i, B.y), 0.09, 0.09)
			_karart(ci, Rect2(B.x - 22.0 * i, 0, 22.0 * i, B.y), 0.09, 0.09)
		_karart(ci, Rect2(0, 0, B.x, 180), 0.6, 0.0))
	var muhur := [Vector2(850, 235), Vector2(715, 610), Vector2(985, 610)]
	_katman(v, func(ci: Node2D):
		for p: Vector2 in muhur:
			_hale(ci, p, Vector2(170, 170), Color(1, 1, 1, 0.7)), true)
	_katman(v, func(ci: Node2D):
		for j in 3:
			var p: Vector2 = muhur[j]
			ci.draw_circle(p, 92.0, MUREKKEP, true, -1, true)
			ci.draw_circle(p, 84.0, Color(0.82, 0.82, 0.82), true, -1, true)
			ci.draw_circle(p, 66.0, MUREKKEP, true, -1, true)
			ci.draw_arc(p, 75.0, 0, TAU, 64, Color(0.4, 0.4, 0.4), 3.0, true)
			for i in 12:
				var a := TAU * i / 12.0
				ci.draw_line(p + Vector2.from_angle(a) * 70, p + Vector2.from_angle(a) * 80, MUREKKEP, 4.0, true)
			# üç hâl: katı (taş), sıvı (damla), gaz (kıvrım)
			if j == 0:
				var k := PackedVector2Array([p + Vector2(-30, 8), p + Vector2(-14, -30), p + Vector2(20, -28), p + Vector2(34, 4), p + Vector2(14, 32), p + Vector2(-20, 28)])
				ci.draw_colored_polygon(k, Color.WHITE)
				ci.draw_polyline(PackedVector2Array([p + Vector2(-30, 8), p + Vector2(2, 2), p + Vector2(20, -28)]), MUREKKEP, 4.0, true)
				ci.draw_line(p + Vector2(2, 2), p + Vector2(14, 32), MUREKKEP, 4.0, true)
			elif j == 1:
				var dm := PackedVector2Array()
				for i in 32:
					var a := TAU * i / 32.0
					var q := Vector2(sin(a) * 26.0, -cos(a) * 26.0)
					if q.y < 0:
						q = Vector2(q.x * pow(1.0 + q.y / 26.0, 0.55), q.y * 1.75)
					dm.append(p + q + Vector2(0, 10))
				ci.draw_colored_polygon(dm, Color.WHITE)
			else:
				for s in 3:
					var kv := PackedVector2Array()
					for i in 20:
						kv.append(p + Vector2(-24.0 + s * 24.0 + sin(i * 0.5 + s) * 8.0, 34.0 - i * 3.6))
					ci.draw_polyline(kv, Color.WHITE, 7.0, true))
	_katman(v, func(ci: Node2D):
		ci.draw_set_transform(Vector2(300, 1000), 0.0, Vector2(1.0, 0.16))
		ci.draw_circle(Vector2.ZERO, 190.0, Color(0, 0, 0, 0.8), true, -1, true)
		ci.draw_set_transform(Vector2.ZERO)
		_kat(ci, "yan", Vector2(300, 1012), 1.12, false, 1.25))
	_murekkep(v, 1.2)
	# kapının aralığından ve altından sızan hapsolmuş renkler
	var tayf := [Color(1.0, 0.35, 0.32), Color(1.0, 0.75, 0.25), Color(0.4, 0.95, 0.5), Color(0.3, 0.7, 1.0), Color(0.75, 0.4, 1.0)]
	_katman(v, func(ci: Node2D):
		for k in 7:
			var y0 := m.y - 60.0 + k * 74.0
			ci.draw_polygon(PackedVector2Array([Vector2(846, y0), Vector2(854, y0), Vector2(854, y0 + 76), Vector2(846, y0 + 76)]),
				PackedColorArray([tayf[k % 5], tayf[k % 5], tayf[(k + 1) % 5], tayf[(k + 1) % 5]]))
			_hale(ci, Vector2(850, y0 + 30), Vector2(60, 70), Color(tayf[k % 5], 0.55))
		for i in 5:
			var x0 := 560.0 + i * 116.0
			ci.draw_polygon(PackedVector2Array([Vector2(x0, 878), Vector2(x0 + 116, 878), Vector2(x0 + 190 + (i - 2) * 46, 1024), Vector2(x0 - 74 + (i - 2) * 46, 1024)]),
				PackedColorArray([Color(tayf[i], 0.85), Color(tayf[i], 0.85), Color(tayf[i], 0.0), Color(tayf[i], 0.0)])), true)
