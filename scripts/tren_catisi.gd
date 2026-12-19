@tool
extends Node2D
class_name TrenCatisi
## Çatısına binilen metro treni. Oyuncu çatıya basınca kalkar, tünel boyunca gider, öbür perona yanaşır.
## Tünel tavanından alçak kirişler sarkar: katı ve gaz geçemez, kiriş onu trenin arkasından aşağı iter;
## yalnız sıvı (yassı) altından kayar. Kirişlerden önceki lambalar eritir: ışıkta kalmak için trenin
## gidişine karşı yürümek gerekir; fazla kalan buharlaşıp geride kalır.
## Ray yüksek gerilimlidir: trenden düşen her hâl son kontrol noktasına döner.
## Düğüm konumu = trenin başlangıçtaki sol alt köşesi (ray hizası). x'ler yereldir.

@export var vagon := 2
@export var vagon_boy := 270.0
@export var yukseklik := 110.0
@export var yol := 2000.0
@export var hiz := 210.0
@export var ivme := 140.0
## Tavandan sarkan alçak kirişlerin yerel x'leri (dünyada sabit).
@export var kirisler := PackedFloat32Array()
@export var tavan_y := -320.0
@export var kiris_bosluk := 22.0
## Rayın elektrikli kısmı: [sol, sağ] yerel x.
@export var ray := Vector2(-10.0, 2560.0)

const ARA := 16.0

var _govde: AnimatableBody2D
var _ciz: Node2D
var _x := 0.0
var _v := 0.0
var _durum := 0          # 0 bekliyor, 1 kalkış, 2 gidiyor, 3 vardı
var _d := 0.0
var _t := 0.0
var _pl: Creature
var _son_yer := Vector2.ZERO
var _kiv: Array = []
var _ses: AudioStreamPlayer2D
var _ray_ciz: Node2D

func uzunluk() -> float:
	return vagon * vagon_boy + (vagon - 1) * ARA

func _ready() -> void:
	_govde = AnimatableBody2D.new()
	_govde.sync_to_physics = true
	_govde.collision_layer = 1
	_govde.collision_mask = 0
	var c := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(uzunluk(), yukseklik)
	c.shape = r
	c.position = Vector2(uzunluk() * 0.5, -yukseklik * 0.5)
	_govde.add_child(c)
	add_child(_govde)
	_ciz = Node2D.new()
	_ciz.draw.connect(_tren_ciz)
	_govde.add_child(_ciz)
	_ray_ciz = Node2D.new()
	_ray_ciz.z_index = -1
	_ray_ciz.draw.connect(_raylar_ciz)
	add_child(_ray_ciz)
	z_index = 0
	# kirişler: dünyada sabit, katman 1 (ışığı da keser)
	for kx in kirisler:
		var k := StaticBody2D.new()
		k.collision_layer = 1
		k.collision_mask = 0
		var alt := -yukseklik - kiris_bosluk
		var kc := CollisionShape2D.new()
		var kr := RectangleShape2D.new()
		kr.size = Vector2(34, alt - tavan_y)
		kc.shape = kr
		kc.position = Vector2(0, (tavan_y + alt) * 0.5)
		k.add_child(kc)
		k.position = Vector2(kx, 0)
		k.z_index = 3
		k.draw.connect(_kiris_ciz.bind(k, alt))
		add_child(k)
	if Engine.is_editor_hint():
		return
	var akis = Ses._dongu_akisi("res://ses/dongu/tren.ogg")
	if akis:
		_ses = AudioStreamPlayer2D.new()
		_ses.bus = "Ortam"
		_ses.stream = akis
		_ses.max_distance = 1500.0
		_ses.volume_db = -40.0
		_govde.add_child(_ses)

func _ustunde() -> bool:
	if _pl == null or not _pl.is_on_floor():
		return false
	var lp := to_local(_pl.global_position)
	return absf(lp.y + yukseklik) < 6.0 and lp.x > _x - 10.0 and lp.x < _x + uzunluk() + 10.0

func _physics_process(delta: float) -> void:
	_t += delta
	if Engine.is_editor_hint():
		_ciz.queue_redraw()
		_ray_ciz.queue_redraw()
		return
	if _pl == null or not is_instance_valid(_pl):
		_pl = get_tree().get_first_node_in_group("player")
		if _pl == null:
			return
	var lp := to_local(_pl.global_position)
	# kontrol noktasına dönüş: tren perona geri gelir
	if _pl.global_position.distance_to(_son_yer) > 90.0 and _durum != 0 and lp.x < yol - 40.0:
		_x = 0.0
		_v = 0.0
		_durum = 0
		_govde.position = Vector2.ZERO
		_govde.reset_physics_interpolation()
	_son_yer = _pl.global_position
	match _durum:
		0:
			if _ustunde():
				_durum = 1
				_d = 0.0
				Ses.cal("kepenk", global_position + Vector2(uzunluk() * 0.5, -60), -4.0)
				Oyun.ogret_uyar("tren", "KİRİŞLERE DİKKAT · altından ancak sıvı geçer", 2.6)
		1:
			_d += delta
			if _d > 1.1:
				_durum = 2
				if _ses:
					_ses.play()
		2:
			var kalan := yol - _x
			var hedef := minf(hiz, sqrt(2.0 * ivme * maxf(kalan, 0.0)) + 8.0)
			_v = move_toward(_v, hedef, ivme * delta)
			_x = minf(yol, _x + _v * delta)
			if _x >= yol - 0.5:
				_x = yol
				_v = 0.0
				_durum = 3
				Ses.cal("kepenk", global_position + Vector2(_x + uzunluk() * 0.5, -60), -4.0)
			if _v > 40.0 and randf() < _v * 0.12 * delta:
				for b in [40.0, uzunluk() - 40.0]:
					_kiv.append([Vector2(_x + b + randf_range(-20, 20), -4), Vector2(randf_range(-160, -40), randf_range(-160, -40)), 0.0, randf_range(0.2, 0.45)])
	_govde.position = Vector2(_x, 0)
	if _ses:
		_ses.volume_db = lerpf(-40.0, -4.0, clampf(_v / hiz, 0.0, 1.0))
		if _durum == 3 and _ses.playing:
			_ses.stop()
	# yüksek gerilim rayı: trende olmayan, raya basan her hâl
	if not _pl.finished and not _pl.kilitli and lp.x > ray.x and lp.x < ray.y and lp.y > -16.0 and lp.y < 30.0:
		Ses.cal("kivilcim", _pl.global_position, 6.0)
		Pal.add_shake(2.5)
		for i in 12:
			_kiv.append([lp + Vector2(0, -6), Vector2(randf_range(-200, 200), randf_range(-260, -60)), 0.0, randf_range(0.3, 0.6)])
		_pl.respawn()
	# üçüncü raydan arada bir ark
	if randf() < 1.5 * delta:
		var ax := randf_range(ray.x, ray.y)
		for i in 5:
			_kiv.append([Vector2(ax, -6), Vector2(randf_range(-90, 90), randf_range(-150, -30)), 0.0, randf_range(0.15, 0.3)])
	for k in _kiv:
		k[2] += delta
		k[1].y += 800.0 * delta
		k[0] += k[1] * delta
	_kiv = _kiv.filter(func(k): return k[2] < k[3])
	var gorunur := Rect2(global_position + Vector2(ray.x - 50, tavan_y - 40), Vector2(ray.y - ray.x + 100, -tavan_y + 80)).intersects(Pal.view_rect(self))
	if gorunur:
		_ciz.queue_redraw()
		_ray_ciz.queue_redraw()

func _raylar_ciz() -> void:
	var c := _ray_ciz
	var v := Pal.view_rect(self)
	var a := maxf(ray.x, to_local(v.position).x - 40.0)
	var b := minf(ray.y, to_local(v.end).x + 40.0)
	var x := floorf(a / 28.0) * 28.0
	while x < b:
		c.draw_rect(Rect2(x, -5, 18, 5), Pal.g(0.08))
		x += 28.0
	c.draw_line(Vector2(a, -7), Vector2(b, -7), Pal.g(0.4), 2.0)
	# üçüncü ray: yalıtkan mesnetler üstünde, hafif parıltılı
	c.draw_line(Vector2(a, -13), Vector2(b, -13), Pal.g(0.55 + 0.1 * sin(_t * 9.0)), 2.0)
	x = floorf(a / 120.0) * 120.0
	while x < b:
		c.draw_rect(Rect2(x - 3, -13, 6, 8), Pal.g(0.25))
		x += 120.0
	for k in _kiv:
		var al: float = 1.0 - k[2] / k[3]
		c.draw_line(k[0], k[0] - k[1] * 0.03, Pal.g(2.0, al), 1.5)

func _kiris_ciz(k: StaticBody2D, alt: float) -> void:
	var w := 34.0
	var ust := tavan_y
	# I-kiriş: geniş flanşlar, ince gövde, perçinler
	k.draw_rect(Rect2(-w * 0.5, ust, w, alt - ust), Pal.g(0.06))
	k.draw_rect(Rect2(-5, ust, 10, alt - ust), Pal.g(0.12))
	k.draw_line(Vector2(-w * 0.5, ust), Vector2(-w * 0.5, alt), Pal.g(0.3), 1.5)
	k.draw_line(Vector2(w * 0.5, ust), Vector2(w * 0.5, alt), Pal.g(0.18), 1.5)
	var y := ust + 14.0
	while y < alt - 30.0:
		Ciz.daire(k, Vector2(-11, y), 1.8, Pal.g(0.35))
		Ciz.daire(k, Vector2(11, y), 1.8, Pal.g(0.35))
		y += 22.0
	# alt uç: kalın plaka ve çapraz tehlike şeritleri
	var p := Rect2(-w * 0.5 - 6.0, alt - 22.0, w + 12.0, 22.0)
	k.draw_rect(p, Pal.g(0.1))
	for i in 5:
		var sx := p.position.x + i * 11.0
		k.draw_colored_polygon(PackedVector2Array([Vector2(sx, p.end.y), Vector2(sx + 6, p.end.y), Vector2(minf(sx + 16, p.end.x), p.position.y), Vector2(minf(sx + 10, p.end.x), p.position.y)]), Pal.g(0.75))
	k.draw_rect(p, Pal.g(0.4), false, 1.5)
	# yaklaşan trende kiriş ucu çizilmiş, kıvılcım izi
	k.draw_line(Vector2(p.position.x, p.end.y + 1), Vector2(p.end.x, p.end.y + 1), Pal.g(0.9, 0.5), 1.0)

func _tren_ciz() -> void:
	var c := _ciz
	var L := uzunluk()
	var H := yukseklik
	var hareket := clampf(_v / hiz, 0.0, 1.0)
	for i in vagon:
		var x0 := i * (vagon_boy + ARA)
		var r := Rect2(x0, -H, vagon_boy, H - 14.0)
		# gövde ve çatı
		c.draw_rect(r, Pal.g(0.085))
		c.draw_rect(Rect2(x0 + 6, -H - 4, vagon_boy - 12, 6), Pal.g(0.11))
		c.draw_line(Vector2(x0 + 6, -H - 4), Vector2(x0 + vagon_boy - 6, -H - 4), Pal.g(0.5), 1.5)
		c.draw_rect(r, Pal.g(0.28), false, 1.5)
		# çatı havalandırma kutuları
		for v in 3:
			var vx := x0 + 40.0 + v * (vagon_boy - 80.0) / 2.0
			c.draw_rect(Rect2(vx - 18, -H - 10, 36, 7), Pal.g(0.14))
			c.draw_line(Vector2(vx - 18, -H - 10), Vector2(vx + 18, -H - 10), Pal.g(0.45), 1.0)
		# kuşak çizgisi
		c.draw_line(Vector2(x0, -H + 66), Vector2(x0 + vagon_boy, -H + 66), Pal.g(0.22), 2.0)
		# pencereler: içi aydınlık, yolcusuz koltuk silüetleri
		var wx := x0 + 18.0
		var pi := 0
		while wx + 40.0 < x0 + vagon_boy - 10.0:
			if pi % 3 == 1:
				# kapı
				c.draw_rect(Rect2(wx, -H + 14, 40, H - 30), Pal.g(0.12))
				c.draw_line(Vector2(wx + 20, -H + 14), Vector2(wx + 20, -18), Pal.g(0.3), 1.0)
				c.draw_rect(Rect2(wx + 4, -H + 20, 13, 26), Pal.g(0.6, 0.8))
				c.draw_rect(Rect2(wx + 23, -H + 20, 13, 26), Pal.g(0.6, 0.8))
			else:
				var titre := 0.08 * sin(_t * 17.0 + wx) * hareket
				c.draw_rect(Rect2(wx, -H + 18, 40, 34), Pal.g(0.7 + titre, 0.9))
				c.draw_rect(Rect2(wx + 6, -H + 38, 12, 14), Pal.g(0.25, 0.8))
				c.draw_rect(Rect2(wx + 22, -H + 38, 12, 14), Pal.g(0.25, 0.8))
				c.draw_rect(Rect2(wx, -H + 18, 40, 34), Pal.g(0.2), false, 2.0)
			wx += 48.0
			pi += 1
		# bojiler ve tekerler
		for bx in [x0 + 44.0, x0 + vagon_boy - 44.0]:
			c.draw_rect(Rect2(bx - 30, -16, 60, 9), Pal.g(0.05))
			for tx in [-17.0, 17.0]:
				var tm := Vector2(bx + tx, -7)
				Ciz.daire(c, tm, 8.0, Pal.g(0.04))
				var a := _x * 0.12
				c.draw_line(tm, tm + Vector2.from_angle(a) * 7.0, Pal.g(0.4), 1.5)
				Ciz.yay(c, tm, 8.0, PI * 1.1, PI * 1.7, 6, Pal.g(0.35), 1.0)
		if i < vagon - 1:
			c.draw_rect(Rect2(x0 + vagon_boy, -H + 30, ARA, 50), Pal.g(0.05))
			c.draw_line(Vector2(x0 + vagon_boy, -30), Vector2(x0 + vagon_boy + ARA, -30), Pal.g(0.25), 3.0)
	# ön far ve arka lamba
	var far := Vector2(L - 6, -36)
	Ciz.daire(c, far, 5.0, Pal.g(2.4))
	var fr := 70.0 + 20.0 * hareket
	c.draw_texture_rect(Kalip._puf_doku(), Rect2(far + Vector2(30, 0) - Vector2(fr, fr * 0.6), Vector2(fr, fr * 0.6) * 2.0), false, Pal.g(1.6, 0.35 + 0.3 * hareket))
	Ciz.daire(c, Vector2(6, -36), 3.5, Pal.g(0.9, 0.6 + 0.4 * sin(_t * 4.0)))
	# kalkış uyarısı: kapı lambaları yanıp söner
	if _durum == 1:
		var yan := 1.0 if fmod(_t, 0.3) < 0.15 else 0.2
		for i in vagon:
			Ciz.daire(c, Vector2(i * (vagon_boy + ARA) + vagon_boy * 0.5, -H + 8), 3.0, Pal.g(2.0, yan))
