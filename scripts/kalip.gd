@tool
extends Area2D
class_name Kalip
## Döküm kalıbı: sıcak odalarda katı kalmanın tek yolu. Katran (her hâlde) kalıbın ağzına girer;
## kapak iner, pres "güm" diye basar, su püskürür, buhar fışkırır ve Katran katı bir döküm olarak
## dışarı itilir. Çıkınca bir süre üstünden duman tüterek serin kalır (sıcak oda eritemez).
## Konum = zemin, gövdenin ortası. yon: ağzın ve itişin yönü (1 sağ, -1 sol).
## Doku (varsa, sanat/codex_dokum): kare/dokum_kalip (gövde, ağız sağda; yon -1'de aynalanır),
## kare/dokum_silindir (hidrolik silindir). Yoksa gövde burada çizilir; kapak, lombar içi, pres,
## gösterge ve buhar her durumda kodla üstüne çizilir.

@export_enum("Sol:-1", "Sag:1") var yon := 1:
	set(v):
		yon = v
		queue_redraw()
## Gövdenin üstündeki hidrolik silindirin boyu (0: tavan alçak, kısa kubbe).
@export var silindir := 90.0:
	set(v):
		silindir = v
		queue_redraw()
## Verdiği serinlik (sn).
@export var koruma := 4.0
## Anahtar kalıbı: Katran'ı anahtar biçiminde döker (koruma süresince); kilitli kapıyı açar.
@export var anahtar := false

const GEN := 84.0
const BOY := 64.0
const SURE := 1.2          # içeri alıştan dışarı itişe
const DINLEN := 0.9        # itişten sonra yeniden hazır olana dek

var _t := 0.0
var _durum := 0            # 0 hazır, 1 döküm, 2 dinleniyor
var _d := 0.0              # durumun başından beri
var _pl: Creature
var _dokum_yapildi := false
var _buhar := []           # [konum (yerel), hız, yaş, ömür, boy]
var _duman := []           # çıkan dökümün tüten dumanı (küresel konum)
var _duman_t := 0.0
var _izle: Creature        # en son döktüğümüz oyuncu (duman onu izler)
static var _puf: Texture2D

func _ready() -> void:
	collision_layer = 0
	collision_mask = 4
	z_index = 1   # oyuncu içerideyken gövdenin arkasında kalır
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(GEN - 8.0, 40.0)
	cs.shape = r
	cs.position = Vector2(0, -20.0)
	add_child(cs)
	if not Engine.is_editor_hint():
		body_entered.connect(_girdi)

static func _puf_doku() -> Texture2D:
	if _puf == null:
		var gr := Gradient.new()
		gr.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
		gr.colors = PackedColorArray([Color(1, 1, 1, 0.9), Color(1, 1, 1, 0.35), Color(1, 1, 1, 0)])
		var t := GradientTexture2D.new()
		t.gradient = gr
		t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = Vector2(0.5, 0.5)
		t.fill_to = Vector2(1.0, 0.5)
		t.width = 48
		t.height = 48
		_puf = t
	return _puf

func _girdi(b: Node) -> void:
	if _durum != 0 or not (b is Creature) or b.finished or b.kilitli or b.in_pipe or Pal.ters:
		return
	if b.form == Creature.Form.SOLID and b.serin > 0.3:
		return   # taze döküm: önünden geçerken yeniden içeri alınmaz
	_pl = b
	_durum = 1
	_d = 0.0
	_dokum_yapildi = false
	_pl.kilitli = true
	_pl.velocity = Vector2.ZERO
	_pl.modulate.a = 0.0
	Ses.cal("kapi", global_position, -4.0)

func _physics_process(delta: float) -> void:
	_t += delta
	_d += delta
	if Engine.is_editor_hint():
		queue_redraw()
		return
	if _durum == 1:
		if not is_instance_valid(_pl):
			_durum = 2
			_d = 0.0
		else:
			_pl.global_position = global_position + Vector2(0, -1)
			_pl.velocity = Vector2.ZERO
			if _d >= 0.3 and _d - delta < 0.3:
				Ses.cal("pres", global_position, -2.0)
				Pal.add_shake(0.9)
			if _d >= 0.36 and _d < 0.95:
				for k in 2:
					_buhar_ekle(Vector2(randf_range(-GEN * 0.4, GEN * 0.4), -BOY), Vector2(randf_range(-40, 40), randf_range(-110, -60)), randf_range(9, 16))
				if randf() < 0.5:
					_buhar_ekle(Vector2(yon * GEN * 0.5, -randf_range(6, 30)), Vector2(yon * randf_range(60, 120), randf_range(-40, -10)), randf_range(7, 12))
			if _d >= 0.8 and not _dokum_yapildi:
				_dokum_yapildi = true
				if _pl.sogut(koruma) and anahtar:
					AnahtarIz.tak(_pl, koruma)
				Ses.cal("katilas", global_position)
			if _d >= SURE:
				_cikar()
	elif _durum == 2 and _d >= DINLEN:
		_durum = 0
	elif _durum == 0:
		for b in get_overlapping_bodies():   # serinken girip içeride eriyen de alınsın
			_girdi(b)
	if _durum == 0 and randf() < 1.2 * delta:
		# boşta: üst havalıktan ince buhar
		_buhar_ekle(Vector2(-yon * 22.0, -BOY - 4.0), Vector2(randf_range(-8, 8), -30), 6.0)
	for b in _buhar:
		b[2] += delta
		b[0] += b[1] * delta
		b[1] *= 1.0 - 1.8 * delta
	_buhar = _buhar.filter(func(b): return b[2] < b[3])
	# dökümden çıkan Katran soğurken tüter
	if _izle and is_instance_valid(_izle) and _izle.serin > 0.0 and _izle.form == Creature.Form.SOLID:
		_duman_t -= delta
		if _duman_t <= 0.0:
			_duman_t = 0.07
			var g := _izle.global_position + Vector2(randf_range(-12, 12), randf_range(-40, -10))
			_duman.append([g, Vector2(randf_range(-10, 10), randf_range(-45, -25)), 0.0, randf_range(0.7, 1.1), randf_range(5, 9) * (0.5 + 0.5 * _izle.serin / koruma)])
	for b in _duman:
		b[2] += delta
		b[0] += b[1] * delta
	_duman = _duman.filter(func(b): return b[2] < b[3])
	var gorunur := Rect2(global_position + Vector2(-140, -BOY - silindir - 120), Vector2(280, BOY + silindir + 140)).intersects(Pal.view_rect(self))
	if gorunur or not _duman.is_empty():
		queue_redraw()

func _buhar_ekle(p: Vector2, v: Vector2, r: float) -> void:
	if _buhar.size() < 70:
		_buhar.append([p, v, 0.0, randf_range(0.8, 1.3), r])

func _cikar() -> void:
	_durum = 2
	_d = 0.0
	_izle = _pl
	_pl.global_position = global_position + Vector2(yon * (GEN * 0.5 + 18.0), -1)
	_pl.velocity = Vector2(yon * 170.0, -60.0)
	_pl.facing = float(yon)
	_pl.modulate.a = 1.0
	_pl.kilitli = false
	_pl.reset_physics_interpolation()
	Ses.cal("kapi", global_position, -6.0)
	for k in 8:
		_buhar_ekle(Vector2(yon * GEN * 0.5, -randf_range(4, 34)), Vector2(yon * randf_range(40, 140), randf_range(-60, 0)), randf_range(8, 14))

func _cizgi_desen(r: Rect2, c: Color) -> void:
	# tehlike şeridi: eğik çizgiler
	var x := r.position.x - r.size.y
	while x < r.end.x:
		var a := Vector2(maxf(x, r.position.x), r.end.y - maxf(0.0, r.position.x - x))
		var b := Vector2(minf(x + r.size.y, r.end.x), r.position.y + maxf(0.0, x + r.size.y - r.end.x))
		draw_line(a, b, c, 3.0)
		x += 9.0

func _draw() -> void:
	var hw := GEN * 0.5
	# kapanış: 0 açık .. 1 kapalı ; pres başı inişi 0..1
	var kapak := 0.0
	var pres := 0.0
	if _durum == 1:
		kapak = clampf(_d / 0.14, 0.0, 1.0) * (1.0 - clampf((_d - 1.0) / 0.15, 0.0, 1.0))
		pres = clampf((_d - 0.15) / 0.15, 0.0, 1.0) * (1.0 - clampf((_d - 0.92) / 0.2, 0.0, 1.0))
	var sis := clampf((_d - 0.35) / 0.2, 0.0, 1.0) * clampf((1.4 - _d) / 0.5, 0.0, 1.0) if _durum == 1 else 0.0
	var top := -BOY
	# ağzın önünde zemin şeridi
	_cizgi_desen(Rect2(hw if yon > 0 else -hw - 34.0, -3.0, 34.0, 3.0), Pal.g(0.3))
	# hidrolik silindir ve boru
	if silindir > 4.0:
		var cy := top - silindir
		var sh := minf(34.0, silindir)
		var st := Pal.tex("kare/dokum_silindir")
		if st:
			draw_rect(Rect2(-4, cy + sh, 8, top - cy - sh), Pal.g(0.42))
			draw_texture_rect(st, Rect2(-15, cy - 4, 30, sh + 6), false)
		else:
			_silindir_ciz(cy, sh)
		var rod_ust := cy + sh
		var parla := lerpf(0.0, 10.0, pres)
		draw_line(Vector2(-2, rod_ust + parla), Vector2(-2, top), Pal.g(0.8), 1.0)
		# yan su borusu ve vana
		var bx := -yon * (hw - 8.0)
		draw_line(Vector2(bx, top), Vector2(bx, cy + 10.0), Pal.g(0.2), 5.0)
		draw_line(Vector2(bx, cy + 10.0), Vector2(-9.0 * yon, cy + 10.0), Pal.g(0.2), 5.0)
		var vp := Vector2(bx, top - silindir * 0.45)
		var vd := _t * (6.0 if _durum == 1 else 0.0)
		Ciz.yay(self, vp, 6.0, 0.0, TAU, 16, Pal.g(0.45), 1.5)
		for k in 3:
			draw_line(vp, vp + Vector2.from_angle(vd + k * TAU / 3.0) * 6.0, Pal.g(0.45), 1.0)
	else:
		draw_rect(Rect2(-16, top - 10, 32, 10), Pal.g(0.15))
		Ciz.cerceve(self, Rect2(-16, top - 10, 32, 10), Pal.g(0.36), 1.0)
	# gövde
	var g := Rect2(-hw, top, GEN, BOY)
	var ag := Rect2(hw - 30.0 if yon > 0 else -hw + 4.0, -32.0, 26.0, 32.0)
	var lp := Vector2(-yon * 16.0, -34.0)
	var gt := Pal.tex("kare/dokum_kalip")
	if gt:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(float(yon), 1.0))
		draw_texture_rect(gt, Rect2(-hw - 3.0, top - 4.0, GEN + 6.0, BOY + 4.0), false)
		draw_set_transform(Vector2.ZERO)
	else:
		_govde_ciz(g, ag, lp)
	_ust_ciz(g, ag, lp, kapak, pres, sis)

func _silindir_ciz(cy: float, sh: float) -> void:
	var top := -BOY
	draw_rect(Rect2(-13, cy, 26, sh), Pal.g(0.2))
	draw_rect(Rect2(-13, cy, 7, sh), Pal.g(0.3))
	draw_rect(Rect2(6, cy, 7, sh), Pal.g(0.12))
	for k in 3:
		draw_line(Vector2(-13, cy + 6 + k * (sh - 12) / 2.0), Vector2(13, cy + 6 + k * (sh - 12) / 2.0), Pal.g(0.4), 1.0)
	Ciz.cerceve(self, Rect2(-13, cy, 26, sh), Pal.g(0.45), 1.0)
	draw_rect(Rect2(-9, cy - 6, 18, 6), Pal.g(0.2))
	draw_rect(Rect2(-4, cy + sh, 8, top - cy - sh), Pal.g(0.42))

func _govde_ciz(g: Rect2, ag: Rect2, lp: Vector2) -> void:
	var hw := GEN * 0.5
	var top := -BOY
	draw_rect(g.grow(2.0), Pal.g(0.03))
	draw_rect(g, Pal.g(0.11))
	draw_rect(Rect2(-hw, top, GEN, 7), Pal.g(0.19))
	draw_rect(Rect2(-hw, -8, GEN, 8), Pal.g(0.07))
	Ciz.cerceve(self, g, Pal.g(0.4), 1.4)
	# perçinler
	for k in 6:
		var x := -hw + 6.0 + k * (GEN - 12.0) / 5.0
		Ciz.daire(self, Vector2(x, top + 3.5), 1.3, Pal.g(0.45))
		Ciz.daire(self, Vector2(x, -4.0), 1.3, Pal.g(0.3))
	draw_rect(ag, Pal.g(0.0))
	Ciz.cerceve(self, ag.grow(1.5), Pal.g(0.3), 1.0)
	Ciz.daire(self, lp, 11.5, Pal.g(0.28))
	Ciz.daire(self, lp, 9.0, Pal.g(0.02))

## Gövdenin üstüne her durumda: kapak, lombar içi, pres başı, yazı, gösterge, buhar.
func _ust_ciz(g: Rect2, ag: Rect2, lp: Vector2, kapak: float, pres: float, sis: float) -> void:
	var hw := GEN * 0.5
	var top := -BOY
	if kapak > 0.0:
		var kp := Rect2(ag.position, Vector2(ag.size.x, ag.size.y * kapak))
		draw_rect(kp, Pal.g(0.2))
		for k in int(kp.size.y / 6.0):
			draw_line(Vector2(kp.position.x + 2, kp.position.y + 3 + k * 6), Vector2(kp.end.x - 2, kp.position.y + 3 + k * 6), Pal.g(0.3), 1.0)
		draw_line(Vector2(kp.position.x, kp.end.y), Vector2(kp.end.x, kp.end.y), Pal.g(0.6), 1.5)
	# lombar: içerisi; dökümde buğulanır
	if _durum == 1 and _d < 1.05:
		# içerideki katran: pres basınca yassılaşır
		Ciz.daire(self, lp + Vector2(0, 3.0 * pres), 5.5 * (1.0 + 0.3 * pres), Pal.g(0.0))
		Ciz.yay(self, lp + Vector2(0, 3.0 * pres), 5.5 * (1.0 + 0.3 * pres), PI * 1.1, PI * 1.6, 6, Pal.g(0.7), 1.0)
	if sis > 0.0:
		Ciz.daire(self, lp, 9.0, Pal.g(0.85, 0.85 * sis))
	Ciz.daire(self, lp + Vector2(-3, -3), 2.0, Pal.g(0.7, 0.6))
	# pres başı: lombarın üstünden inen ağır blok (gövdenin üstünde çizgi olarak görünür)
	var py := top + 9.0 + 16.0 * pres
	draw_rect(Rect2(-yon * 16.0 - 12.0, top + 9.0, 24.0, py - top - 9.0 + 3.0), Pal.g(0.16))
	draw_line(Vector2(-yon * 16.0 - 12.0, py + 3.0), Vector2(-yon * 16.0 + 12.0, py + 3.0), Pal.g(0.55), 1.0)
	# yazı ve gösterge
	if not Engine.is_editor_hint():
		var f := Pal.font(700, 3)
		var yz := "DÖKÜM"
		var w := f.get_string_size(yz, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
		draw_string(f, Vector2(-yon * 16.0 - w * 0.5, -12.0), yz, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Pal.g(0.5))
	var ip := Vector2(yon * (hw - 10.0), top - 4.0)
	var yanik := 1.0
	if _durum == 1:
		yanik = 1.0 if fmod(_t, 0.2) < 0.1 else 0.25
	elif _durum == 2:
		yanik = 0.2
	draw_rect(Rect2(ip + Vector2(-4, 0), Vector2(8, 4)), Pal.g(0.2))
	Ciz.daire(self, ip, 3.0, Pal.g(0.3 + 1.3 * yanik))
	if yanik > 0.5:
		var pd := _puf_doku()
		draw_texture_rect(pd, Rect2(ip - Vector2(14, 14), Vector2(28, 28)), false, Pal.g(1.2, 0.25 * yanik))
	# basış anında çatlayan halka
	if _durum == 1 and _d >= 0.3 and _d < 0.7:
		var u := (_d - 0.3) / 0.4
		Ciz.egri(self, PackedVector2Array([Vector2(-hw - u * 40.0, -1), Vector2(hw + u * 40.0, -1)]), Pal.g(1.2, 0.6 * (1.0 - u)), 1.5)
	# buhar
	var pd2 := _puf_doku()
	for b in _buhar:
		var k: float = b[2] / b[3]
		var r: float = b[4] * (1.0 + 1.6 * k)
		draw_texture_rect(pd2, Rect2(b[0] - Vector2(r, r), Vector2(r, r) * 2.0), false, Pal.g(0.9, 0.55 * (1.0 - k)))
	for b in _duman:
		var k: float = b[2] / b[3]
		var r: float = b[4] * (1.0 + 1.4 * k)
		draw_texture_rect(pd2, Rect2(to_local(b[0]) - Vector2(r, r), Vector2(r, r) * 2.0), false, Pal.g(0.8, 0.45 * (1.0 - k) * minf(1.0, k * 6.0)))
