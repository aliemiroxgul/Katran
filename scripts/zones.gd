extends Area2D
class_name Zone
## Görünmez alan: kontrol noktası ya da bölüm çıkışı.

@export_enum("Kontrol Noktasi", "Cikis") var kind := 0
@export var size := Vector2(60, 80)
## Çıkış: doluysa oyuncu bu x'teki ışık sütununda yükselir, sonra bu sahneye geçilir.
@export_file("*.tscn") var next_scene := ""
@export var beam_path: NodePath
@export var transition_time := 3.6
## Kapalıysa ışıkta yükselme yok: oyuncu düşerken kararır ve sonraki sahneye geçer (önsözün logarı).
@export var yukselerek := true
## Kontrol noktası hangi kuralda geçerli: önsözde Ak'ın lambası Katran için güvenli değildir.
@export_enum("Hep", "Ak", "Katran") var kural := 0

func _ready() -> void:
	collision_layer = 0
	collision_mask = 4
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = size
	cs.shape = r
	cs.position = Vector2(0, -size.y * 0.5)
	add_child(cs)
	body_entered.connect(_on_enter)
	z_index = -1

var _t := 0.0
var _aktif := 0.0      # 0..1 görünen parlaklık
var _yandi := -10.0    # etkinleştiği an (damarlar, şok halkası, ters yağmur, yazı)
var _geri := -10.0     # oyuncu bu noktaya geri döndüğü an (nabız)
var _pl: Creature
var _son_yer := Vector2.ZERO
var _cikildi := false

const MERKEZ := Vector2(0, -66)   # fenerin küresi
const DIREK := 50.0

static var _hale: Texture2D
## Yumuşak ışık lekesi (tüm kontrol noktaları aynı dokuyu kullanır, toplu çizilir).
static func _hale_doku() -> Texture2D:
	if _hale == null:
		var gr := Gradient.new()
		gr.offsets = PackedFloat32Array([0.0, 0.35, 0.7, 1.0])
		gr.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.45), Color(1, 1, 1, 0.12), Color(1, 1, 1, 0)])
		var t := GradientTexture2D.new()
		t.gradient = gr
		t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = Vector2(0.5, 0.5)
		t.fill_to = Vector2(1.0, 0.5)
		t.width = 64
		t.height = 64
		_hale = t
	return _hale

func _isik(p: Vector2, rx: float, ry: float, c: Color) -> void:
	if c.a > 0.003:
		draw_texture_rect(_hale_doku(), Rect2(p.x - rx, p.y - ry, rx * 2.0, ry * 2.0), false, c)

## Kontrol noktası: "karanlık fener". Işığın erittiği dünyada güvenli yer ışık değil, karanlık saçar.
## Sönükken boş bir çerçeve; etkinleşince yerdeki mühürden katran damarları çıkar, çerçevede tutulma
## gibi kara bir küre şişer, etrafında damlalar döner.
func _process(delta: float) -> void:
	if kind != 0:
		set_process(false)
		return
	_t += delta
	if _pl == null or not is_instance_valid(_pl):
		_pl = get_tree().get_first_node_in_group("player")
	var aktif := _pl != null and _pl.respawn_point.distance_to(global_position) < 4.0
	if aktif:
		# oyuncu birden bu noktaya ışınlandıysa (geri dönüş) fener nabız atar
		var yer := _pl.global_position
		if _son_yer.distance_to(yer) > 60.0 and yer.distance_to(global_position) < 8.0:
			_geri = _t
		_son_yer = yer
	elif _pl:
		_son_yer = _pl.global_position
	_aktif = move_toward(_aktif, 1.0 if aktif else 0.0, delta * (2.2 if aktif else 0.8))
	if Rect2(global_position - Vector2(130, 210), Vector2(260, 240)).intersects(Pal.view_rect(self)):
		queue_redraw()

static func _elips(c: Vector2, rx: float, ry: float, a0: float, a1: float, n: int) -> PackedVector2Array:
	var pts := PackedVector2Array()
	pts.resize(n)
	for i in n:
		var a := lerpf(a0, a1, float(i) / (n - 1))
		pts[i] = c + Vector2(cos(a) * rx, sin(a) * ry)
	return pts

## Esnek açılış: hedefi biraz aşıp yerine oturur.
static func _esnek(u: float) -> float:
	if u <= 0.0:
		return 0.0
	if u >= 1.0:
		return 1.0
	return 1.0 + pow(2.0, -9.0 * u) * sin((u * 9.0 - 0.75) * TAU / 3.0)

func _damla(p: Vector2, r: float, kenar: float) -> void:
	Ciz.daire(self, p, r, Pal.g(0.0, 0.95))
	if kenar > 0.01:
		Ciz.yay(self, p, r + 0.4, 0.0, TAU, 12, Pal.g(1.3, kenar), 0.9)

func _draw() -> void:
	if kind != 0:
		return
	var a := _aktif
	var d := _t - _yandi
	var g := _t - _geri
	var nefes := 0.5 + 0.5 * sin(_t * 2.2)
	var nabiz := maxf(0.0, 1.0 - g / 0.7) if g >= 0.0 else 0.0
	var c := MERKEZ

	# yer mührü: iç içe elipsler ve dönen çentikler
	var ys := Vector2(0, -1)
	var uyku := (1.0 - a) * (0.5 + 0.5 * sin(_t * 1.4))   # sönükken yavaşça nefes alır, göze çarpsın
	var mc := Pal.g(0.3 + 0.15 * uyku + (0.55 + 0.5 * nefes) * a + nabiz, 0.5 + 0.35 * a)
	if a > 0.01:
		_isik(ys, 44.0, 10.0, Pal.g(1.2, 0.25 * a * (0.7 + 0.3 * nefes) + 0.3 * nabiz))
	Ciz.egri(self, _elips(ys, 26.0, 5.0, 0.0, TAU, 33), mc, 1.0)
	Ciz.egri(self, _elips(ys, 17.0, 3.2, 0.0, TAU, 25), Pal.g(mc.r * 0.7, mc.a * 0.8), 1.0)
	var don := _t * 0.5 * a
	for i in 12:
		var t := don + TAU * i / 12.0
		var o := Vector2(cos(t), sin(t))
		var on := 0.55 + 0.45 * maxf(0.0, o.y)   # öndekiler daha parlak
		draw_line(ys + Vector2(o.x * 21.0, o.y * 4.0), ys + Vector2(o.x * 26.0, o.y * 5.0), Pal.g(mc.r, mc.a * on), 1.0)

	# kaide ve direk
	draw_rect(Rect2(-11, -6, 22, 6), Pal.g(0.07))
	draw_rect(Rect2(-8, -9, 16, 3), Pal.g(0.1))
	draw_line(Vector2(-11, -6), Vector2(11, -6), Pal.g(0.26 + 0.3 * a), 1.0)
	draw_rect(Rect2(-1.5, -DIREK - 6.0, 3.0, DIREK - 3.0), Pal.g(0.1))
	draw_line(Vector2(-1.5, -DIREK - 6.0), Vector2(-1.5, -9.0), Pal.g(0.32 + 0.2 * a), 1.0)
	# direkte yükselen katran: dolu kısım koyu, ucu parlak
	var dol := clampf(d / 0.45, 0.0, 1.0) if d < 1.0 else a
	if dol > 0.01:
		var uc := -9.0 - (DIREK - 3.0) * dol
		draw_rect(Rect2(-2.2, uc, 4.4, -9.0 - uc), Pal.g(0.0, 0.95))
		draw_line(Vector2(2.2, uc), Vector2(2.2, -9.0), Pal.g(0.9 + 0.5 * nabiz, 0.5 * a + 0.3 * nabiz), 1.0)

	# etkinleşme: mühürden kürenin dibine kıvrılarak tırmanan üç katran damarı
	if d >= 0.0 and d < 0.9:
		var u := clampf(d / 0.45, 0.0, 1.0)
		var sol := 1.0 - clampf((d - 0.5) / 0.4, 0.0, 1.0)
		for k in 3:
			var x0 := (k - 1) * 20.0
			var pts := PackedVector2Array()
			var n := 2 + int(u * 14.0)
			for i in n:
				var v := float(i) / 15.0
				var p := Vector2(lerpf(x0, 0.0, v * v), lerpf(-1.0, c.y + 12.0, v))
				p.x += sin(v * 9.0 + k * 2.0 + _t * 6.0) * 5.0 * (1.0 - v) * (1.0 if k != 1 else 0.3)
				pts.append(p)
			Ciz.egri(self, pts, Pal.g(0.0, 0.9 * sol), 3.0)
			Ciz.egri(self, pts, Pal.g(1.5, 0.8 * sol), 1.0)

	# çerçeve: alttan açık halka, dışında dönen kesik halka
	var ca := Pal.g(0.42 + 0.2 * uyku + 0.7 * a + 0.8 * nabiz, 0.95)
	Ciz.yay(self, c, 14.0, PI * 0.5 + 0.55, PI * 2.5 - 0.55, 28, ca, 2.0)
	draw_line(Vector2(0, c.y + 14.0), Vector2(0, -DIREK - 6.0), ca, 2.0)
	if a > 0.01:
		var dn := _t * 0.8
		for k in 4:
			var b := dn + k * TAU / 4.0
			Ciz.yay(self, c, 19.0, b, b + 0.85, 8, Pal.g(1.2, 0.45 * a), 1.0)

	# kara küre: tutulma (gövde koyu, kenarında parlak taç)
	var sis := 1.0
	if d >= 0.3 and d < 1.4:
		sis = _esnek((d - 0.3) / 0.6)
	var r := lerpf(3.0, 8.5, a * sis) * (1.0 + 0.25 * nabiz)
	var oc := c + Vector2(0, lerpf(9.0, 0.0, minf(a * sis, 1.0)))   # sönükken çerçevenin dibinde uyur
	if a > 0.01:
		var hr := 40.0 + 8.0 * nefes
		_isik(oc, hr, hr, Pal.g(1.1, (0.22 + 0.1 * nefes) * a + 0.35 * nabiz))
		# taç ışınları
		for i in 10:
			var t := _t * 0.35 + TAU * i / 10.0
			var bo := 3.0 + 3.0 * (0.5 + 0.5 * sin(_t * 3.1 + i * 1.7))
			var o := Vector2.from_angle(t)
			draw_line(oc + o * (r + 2.5), oc + o * (r + 2.5 + bo * a), Pal.g(1.3, 0.35 * a), 1.0)
	# yörüngedeki damlalar: arkadakiler küreden önce
	var yor := []
	if a > 0.01:
		for i in 3:
			var t := _t * 1.3 + TAU * i / 3.0
			var p := Vector2(cos(t) * 23.0, sin(t) * 6.0).rotated(-0.25)
			yor.append([p, sin(t)])
	for y in yor:
		if y[1] < 0.0:
			_damla(oc + y[0], 1.6 * a, 0.5 * a)
	# küre: biraz kıpırdayan, kenarı tümsekli katran
	Ciz.daire(self, oc, r, Pal.g(0.0))
	if a > 0.05:
		for k in 4:
			var t := _t * 1.7 + k * TAU / 4.0
			Ciz.daire(self, oc + Vector2.from_angle(t) * r * 0.42, r * (0.62 + 0.08 * sin(_t * 4.0 + k)), Pal.g(0.0))
	Ciz.yay(self, oc, r + 1.0, 0.0, TAU, 24, Pal.g(0.5 + 0.4 * uyku + 1.2 * a + nabiz, 0.7 + 0.3 * a), 1.3)
	Ciz.daire(self, oc + Vector2(-r * 0.35, -r * 0.4), maxf(0.8, r * 0.16), Pal.g(0.8 + 0.6 * a, 0.7))
	for y in yor:
		if y[1] >= 0.0:
			_damla(oc + y[0], 2.1 * a, 0.9 * a)

	if d >= 0.0 and d < 2.6:
		# şok halkası: yerde ve kürenin etrafında
		var u := clampf((d - 0.35) / 1.0, 0.0, 1.0)
		if u > 0.0 and u < 1.0:
			var e := 1.0 - pow(1.0 - u, 3.0)
			Ciz.egri(self, _elips(ys, 14.0 + e * 110.0, 3.0 + e * 20.0, 0.0, TAU, 40), Pal.g(1.5, 0.6 * (1.0 - u)), 2.0)
			Ciz.yay(self, oc, 12.0 + e * 70.0, 0.0, TAU, 40, Pal.g(1.3, 0.45 * (1.0 - u)), 1.5)
		# ters yağmur: mühürden yukarı "düşen" damlalar
		for i in 10:
			var t0 := 0.35 + (i % 5) * 0.06
			var k := clampf((d - t0) / 1.1, 0.0, 1.0)
			if k <= 0.0 or k >= 1.0:
				continue
			var x := sin(i * 2.4) * 24.0
			var p := Vector2(x + sin(i * 1.3) * 10.0 * k, -2.0 - 150.0 * k * k - 10.0 * k)
			draw_line(p, p + Vector2(0, 7.0 + 10.0 * k), Pal.g(1.2, 0.5 * (1.0 - k)), 1.0)
			_damla(p, 1.7 * (1.0 - k * 0.5), 0.7 * (1.0 - k))
		# kısa yazı
		var ya := clampf((d - 0.5) / 0.3, 0.0, 1.0) * clampf((2.6 - d) / 0.6, 0.0, 1.0)
		if ya > 0.0 and not Engine.is_editor_hint():
			var f := Pal.font(600, 3)
			var yazi := "KAYDEDİLDİ"
			var w := f.get_string_size(yazi, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
			var yp := c + Vector2(-w * 0.5, -36.0 - 6.0 * ya)
			draw_string_outline(f, yp, yazi, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, 4, Pal.g(0.0, 0.7 * ya))
			draw_string(f, yp, yazi, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Pal.g(1.4, ya))
			var lw := w * 0.5 * ya
			draw_line(c + Vector2(-lw, -31.0 - 6.0 * ya), c + Vector2(lw, -31.0 - 6.0 * ya), Pal.g(1.2, 0.5 * ya), 1.0)

func _on_enter(b: Node) -> void:
	if not (b is Creature):
		return
	if kind == 0:
		if (kural == 1 and not Pal.ters) or (kural == 2 and Pal.ters):
			return
		if b.respawn_point.distance_to(global_position) > 4.0:
			Ses.cal("kontrol", global_position)
			_yandi = _t
		b.respawn_point = Vector2(global_position.x, global_position.y)
		Oyun.nokta_kaydet(b.respawn_point)
	elif b.finished or _cikildi:
		return   # çıkış bir kez tetiklenir
	elif next_scene == "" or not ResourceLoader.exists(next_scene):
		_cikildi = true
		b.finish()   # sonraki bölüm henüz yoksa bölüm sonu kartı
	elif not yukselerek:
		_cikildi = true
		b.kilitli = true
		Oyun.git(next_scene, 1.4)
	else:
		_cikildi = true
		var beam := get_node_or_null(beam_path)
		if beam and beam.has_method("hold_on"):
			beam.hold_on()
		b.ascend(beam.global_position.x if beam else global_position.x)
		# Boşluk / Enter / E ile geçilebilir; duraklatılınca (Esc) sayaç da durur
		var gecen := 0.0
		while gecen < transition_time:
			await get_tree().process_frame
			if not is_inside_tree():
				return
			if get_tree().paused:
				continue
			gecen += get_process_delta_time()
			if gecen > 0.4 and (Input.is_action_just_pressed("ui_accept") or Input.is_action_just_pressed("jump") or Input.is_action_just_pressed("interact")):
				break
		if is_inside_tree():
			Oyun.git(next_scene, 0.8)
