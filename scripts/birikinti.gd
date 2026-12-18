@tool
extends Node2D
class_name Birikinti
## Su birikintisi: üstündeki yaratığın ZITTINI yansıtır. Katran'ın yansıması Ak'tır, Ak'ınki Katran.
## donusum açıksa (önsöz): Ak ışıkta birikintinin üstünde durunca yansımaya düşer, dünya tersine döner
## ve oyuncu Katran olur (Pal.ters kapanır).

@export var width := 240.0:
	set(v):
		width = v
		queue_redraw()
## Su, kaldırımın ön yüzüne doğru bu kadar iner: yansıma burada boy boy okunur (yan bakışta düz su çizgisi okunmaz).
@export var derin := 38.0:
	set(v):
		derin = v
		queue_redraw()
@export var donusum := false
## Dönüşümden sonra yeni kontrol noktası (yerel). Boşsa birikintinin kendisi.
@export var sonra_nokta := Vector2.ZERO
## Oyunun sonu (Bölüm 5): son şalter çekilince (oyuncu kilitlenince) sudaki Ak yavaşça söner.
@export var son := false
@export var son_sure := 3.0
var _son_t := 0.0

var _p: Creature
var _maske: Node2D
var _yansima: Node2D
var _mat: ShaderMaterial
var _t := 0.0
var _bekle := 0.0
var _oldu := false
var _sahne := 0.0        # dönüşüm sahnesi süresi (0 = yok)
var _dalga := 0.0
const KOPUS := 1.33

func _ready() -> void:
	if Engine.is_editor_hint():
		return
	_maske = Node2D.new()
	_maske.clip_children = CanvasItem.CLIP_CHILDREN_ONLY
	_maske.draw.connect(_ciz_maske)
	add_child(_maske)
	_yansima = Node2D.new()
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://shaders/katran.gdshader")
	_yansima.material = _mat
	_yansima.draw.connect(_ciz_yansima)
	_maske.add_child(_yansima)

func _yukseklik() -> float:
	# yan bakışta birikinti ince bir çizgi olurdu; yansıma okunsun diye biraz yukarıdan görülür
	return width * 0.14

func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_t += delta
	_dalga = move_toward(_dalga, 0.0, delta * 0.7)
	if _p == null:
		_p = get_tree().get_first_node_in_group("player")
	if _p:
		# yansıma zıt: oyuncu Ak ise suda Katran, Katran ise suda Ak
		_mat.set_shader_parameter("ak", 0.0 if Pal.ters else 1.0)
		_mat.set_shader_parameter("rim_value", 0.62)
		var ustte := absf(_p.global_position.x - global_position.x) < width * 0.45 and absf(_p.global_position.y - global_position.y) < 30.0
		if donusum and not _oldu and Pal.ters and ustte and _p.in_light and _p.is_on_floor() and absf(_p.velocity.x) < 30.0 and _p._don_t <= 0.0 and not _p.kilitli:
			_bekle += delta
			if _bekle > 0.7:
				_donustur()
		else:
			_bekle = 0.0
	if son and _p and _p.kilitli:
		_son_t += delta
	if _sahne > 0.0:
		_sahne_adim(delta)
	_yansima.queue_redraw()
	_maske.queue_redraw()
	queue_redraw()

func _draw() -> void:
	var t := Pal.tex("kare/birikinti")
	var h := _yukseklik()
	if t:
		draw_texture_rect(t, Rect2(-width * 0.5, -h * 0.5, width, h), false, Color(1, 1, 1, 1))
	else:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, h / width))
		draw_circle(Vector2.ZERO, width * 0.5, Pal.g(0.05))
		draw_set_transform(Vector2.ZERO)
	# su ön yüzü: kaldırıma oyulmuş, suyla dolu çukur
	var w := width * 0.45
	_su_yuzu(Pal.g(0.035), self)
	for k in 4:   # yatay su çizgileri, ağır kıpırtı
		var y := derin * (0.2 + k * 0.22) + sin(_t * 1.7 + k) * 1.2
		draw_line(Vector2(-w * (0.85 - k * 0.12), y), Vector2(w * (0.8 - k * 0.1), y), Pal.g(0.5, 0.07 + _dalga * 0.2), 1.0, true)
	draw_line(Vector2(-w, derin), Vector2(w, derin), Pal.g(0.18), 1.5, true)
	# su yüzeyi lambayı yansıtır: koyu yansıma bu parıltının üstünde okunur
	draw_set_transform(Vector2(0, h * 0.06), 0.0, Vector2(1.0, h * 0.38 / (width * 0.44)))
	for k in 3:
		draw_circle(Vector2.ZERO, width * 0.44 * (1.0 - k * 0.22), Pal.g(0.75, 0.22 + k * 0.1), true, -1.0, true)
	draw_set_transform(Vector2.ZERO)

## Kaldırıma inen su yüzü: kenarlarda taşa yedirilir (keskin kutu durmasın), alt kenar dalgalı.
func _su_yuzu(c: Color, ci: CanvasItem) -> void:
	var w := width * 0.45
	var yed := minf(26.0, w * 0.3)
	var pts := PackedVector2Array()
	var cols := PackedColorArray()
	var n := 14
	for i in n + 1:   # üst kenar soldan sağa
		var x := lerpf(-w, w, float(i) / n)
		pts.append(Vector2(x, 0))
		cols.append(Color(c, c.a * clampf((w - absf(x)) / yed, 0.0, 1.0)))
	for i in range(n, -1, -1):   # alt kenar sağdan sola, dalgalı ve ortada daha derin
		var u := float(i) / n
		var x := lerpf(-w, w, u)
		var y := derin * (0.55 + 0.45 * sin(PI * u)) + sin(_t * 1.4 + u * 9.0) * 1.2
		pts.append(Vector2(x, y))
		cols.append(Color(c, c.a * clampf((w - absf(x)) / yed, 0.0, 1.0)))
	ci.draw_polygon(pts, cols)

## Yansımanın görüneceği su yüzeyi: birikintinin iç elipsi.
func _ciz_maske() -> void:
	var h := _yukseklik()
	var pts := PackedVector2Array()
	for i in 32:
		var a := TAU * i / 32.0
		pts.append(Vector2(cos(a) * width * 0.45, sin(a) * h * 0.4 + h * 0.04))
	_maske.draw_colored_polygon(pts, Color(0, 0, 0, 0.85))
	_su_yuzu(Color(0, 0, 0, 0.9), _maske)

func _ciz_yansima() -> void:
	if _p == null:
		return
	var yakin := absf(_p.global_position.x - global_position.x) < width * 0.5 + 60.0 and absf(_p.global_position.y - global_position.y) < 140.0
	if not yakin and _sahne <= 0.0:
		return
	var ofs := to_local(_p.global_position)
	var h := _yukseklik()
	# su yüzeyi birikintinin üst çizgisi; yansıma aşağı doğru, basık ve dalgalı
	var y0 := -h * 0.36   # su yüzeyinin üst kenarı
	var a := 0.75 + 0.25 * sin(_t * 1.3)
	if _sahne > 0.0:
		a = 1.0
	if son:
		a *= clampf(1.0 - _son_t / son_sure, 0.0, 1.0)
		if a <= 0.001:
			return
	var dal := sin(_t * 7.0) * (1.0 + _dalga * 6.0)
	# yansıma suyun içine bütün sığsın; oyuncu zıplarsa yansıma da sudan uzaklaşır
	var basik := clampf((derin - y0) * 0.9 / 68.0, 0.25, 0.8)
	var yuk := minf(0.0, ofs.y - h * 0.15)
	_p.yansima_ciz(_yansima, Vector2(ofs.x + dal, y0 - yuk * basik), a, basik)

# ------------------------------------------------------------------ dönüşüm (önsöz)

func _donustur() -> void:
	_oldu = true
	_sahne = 0.001
	_p.kilitli = true
	_p.velocity = Vector2.ZERO
	Ses.cal("yansima", global_position, 0.0, 0.0)
	var cam := _p.get_node_or_null("Camera2D") as Camera2D
	if cam:
		create_tween().tween_property(cam, "zoom", cam.zoom * 1.5, 1.6).set_trans(Tween.TRANS_SINE)

func _sahne_adim(delta: float) -> void:
	_sahne += delta
	if _sahne > 0.4 and _sahne - delta <= 0.4:
		_dalga = 1.0   # su kıpırdar
	# 1.33 sn: yansima sesinin kopuş anı (ses_zit.py 'kopus'), dünya ters döner
	if _sahne > KOPUS and _sahne - delta <= KOPUS:
		Pal.ters = false
		Pal.add_shake(1.0)
		_negatif()
		_p.heat = -0.5   # Katran'a kaçmak için biraz pay: erime ~2 sn sonra başlar
		_p.respawn_point = global_position + sonra_nokta if sonra_nokta != Vector2.ZERO else _p.global_position
	if _sahne > KOPUS + 0.8:
		_sahne = 0.0
		_p.kilitli = false
		var cam := _p.get_node_or_null("Camera2D") as Camera2D
		if cam:
			create_tween().tween_property(cam, "zoom", cam.zoom / 1.5, 1.2).set_trans(Tween.TRANS_SINE)

## Ekran bir an negatife döner (zıt dünya), sonra söner.
func _negatif() -> void:
	var kat := CanvasLayer.new()
	kat.layer = 90
	var r := ColorRect.new()
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = "shader_type canvas_item;\nuniform sampler2D ekran : hint_screen_texture, filter_linear;\nuniform float a = 1.0;\nvoid fragment() {\n\tvec3 c = textureLod(ekran, SCREEN_UV, 0.0).rgb;\n\tCOLOR = vec4(mix(c, vec3(1.0) - clamp(c, 0.0, 1.0), a), 1.0);\n}\n"
	m.shader = sh
	r.material = m
	kat.add_child(r)
	get_tree().current_scene.add_child(kat)
	var tw := kat.create_tween()
	tw.tween_interval(0.12)
	tw.tween_method(func(v: float): m.set_shader_parameter("a", v), 1.0, 0.0, 0.9).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(kat.queue_free)
