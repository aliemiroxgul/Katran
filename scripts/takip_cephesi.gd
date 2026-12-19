@tool
extends Node2D
class_name TakipCephesi
## Arkadan gelen tehlike cephesi: sol uçtan sağa ilerler, gerisinde kalan Katran'ı yutar.
##   tur 0 Su: kabaran, köpüklü su duvarı (boğar).   tur 1 Fırtına: kara bulut, yağmur ve yıldırım (yakar).
## Bir kolun lamp_paths'ine eklenirse set_power(true) ile kurulur (kol yoksa hazir=true baştan kurulu).
## Kurulduktan sonra oyuncu tetik çizgisini geçince başlar. Oyuncu kontrol noktasına dönerse cephe
## başa çekilir ve oyuncu yine çizgiyi geçince yeniden başlar.
## Düğüm konumu = cephenin başladığı yer (zemin). Bütün x'ler yereldir.

@export_enum("Su", "Firtina") var tur := 0
@export var hazir := false
@export var tetik_x := 200.0
## Yalnız bu genişlikteki şeritte başlar (ileride doğan oyuncuyu arkadan yakalamasın).
@export var tetik_gen := 400.0
@export var son_x := 1500.0
@export var hiz := 120.0
@export var gecikme := 1.0
## Cephenin boyu (zeminden yukarı) ve aşağı uzandığı derinlik: oyuncu bu aralıktaysa yakalanır.
@export var boy := 440.0
@export var derin := 40.0
@export var uyari := "SU GELİYOR"

var _t := 0.0
var _x := 0.0
var _durum := 0          # 0 bekliyor, 1 gecikmede, 2 ilerliyor, 3 bitti
var _d := 0.0
var _pl: Creature
var _son_yer := Vector2.ZERO
var _parca: Array = []   # sürüklenen enkaz / yağmur damlaları
var _cak := -10.0        # fırtına: son yıldırım
var _cak_x := 0.0
var _ses: AudioStreamPlayer2D

func _ready() -> void:
	z_index = 7
	if Engine.is_editor_hint():
		return
	var tur_ses := "sel" if tur == 0 else ""
	var akis = Ses._dongu_akisi("res://ses/dongu/%s.ogg" % tur_ses) if tur_ses != "" else null
	if akis:
		_ses = AudioStreamPlayer2D.new()
		_ses.bus = "Ortam"
		_ses.stream = akis
		_ses.volume_db = -6.0
		_ses.max_distance = 1400.0
		add_child(_ses)

## Bağlı kol çekilince (açma ya da kapama fark etmez) cephe kurulur.
func set_power(_on: bool) -> void:
	hazir = true

func _physics_process(delta: float) -> void:
	_t += delta
	if Engine.is_editor_hint():
		queue_redraw()
		return
	if _pl == null or not is_instance_valid(_pl):
		_pl = get_tree().get_first_node_in_group("player")
		if _pl == null:
			return
	var lp := to_local(_pl.global_position)
	# kontrol noktasına dönüş: konum birden sıçradıysa cephe başa
	if _pl.global_position.distance_to(_son_yer) > 80.0 and _durum != 0:
		_basa()
	_son_yer = _pl.global_position
	match _durum:
		0:
			if hazir and lp.x > tetik_x and lp.x < tetik_x + tetik_gen and lp.y > -boy and lp.y < derin + 40.0:
				_durum = 1
				_d = 0.0
				Hud.uyar(uyari, 1.6)
				if _ses:
					_ses.play()
		1:
			_d += delta
			if _d >= gecikme:
				_durum = 2
		2:
			_x = minf(son_x, _x + hiz * delta)
			Pal.add_shake(0.25 if tur == 0 else 0.1)
			if _x >= son_x:
				_durum = 3
	if _ses and _ses.playing:
		_ses.position = Vector2(_x, -60.0)
		if _durum == 3:
			_ses.volume_db = move_toward(_ses.volume_db, -40.0, delta * 20.0)
	# yakalandı mı
	var ust := -boy * 0.42 - 24.0 if tur == 0 else -boy
	if _durum >= 2 and not _pl.finished and not _pl.kilitli and lp.x < _x - 6.0 and lp.y > ust and lp.y < derin + 30.0:
		if tur == 0:
			Ses.cal("inis_sivi", _pl.global_position, 2.0)
		else:
			Ses.cal("yildirim", _pl.global_position, -2.0)
			City.flash = 1.0
		_pl.respawn()
		_basa()
	# parçacıklar
	if _durum >= 2 and randf() < (18.0 if tur == 0 else 30.0) * delta:
		if tur == 0:
			_parca.append([Vector2(_x - randf_range(0, 30), -randf_range(10, boy * 0.45)), Vector2(randf_range(40, 160), randf_range(-160, -40)), 0.0, randf_range(0.5, 1.0)])
		else:
			_parca.append([Vector2(_x - randf_range(-40, 260), -boy), Vector2(-60, randf_range(700, 900)), 0.0, 0.8])
	for p in _parca:
		p[2] += delta
		p[0] += p[1] * delta
		if tur == 0:
			p[1].y += 600.0 * delta
	_parca = _parca.filter(func(p): return p[2] < p[3])
	if tur == 1 and _durum >= 2 and _t - _cak > randf_range(0.9, 1.6):
		_cak = _t
		_cak_x = _x - randf_range(20, 220)
		City.flash = maxf(City.flash, 0.6)
		Ses.cal("yildirim", global_position + Vector2(_cak_x, -100), -8.0)
	if _durum >= 1 and Rect2(global_position + Vector2(-400, -boy - 60), Vector2(_x + 500, boy + 120)).intersects(Pal.view_rect(self)):
		queue_redraw()
	elif _durum == 0 and is_visible_in_tree():
		queue_redraw()

func _basa() -> void:
	_durum = 0
	_x = 0.0
	_d = 0.0
	_parca.clear()
	if _ses:
		_ses.stop()
		_ses.volume_db = -6.0

func _draw() -> void:
	if _durum == 0 and not Engine.is_editor_hint():
		return
	var x := _x
	var sol := -600.0
	if tur == 0:
		_su_ciz(sol, x)
	else:
		_firtina_ciz(sol, x)

func _su_ciz(sol: float, x: float) -> void:
	# kabaran su: önde yüksek köpüklü dil, geride hafif dalgalı yüzey
	var yuz := -boy * 0.42
	var pts := PackedVector2Array()
	var n := 24
	for i in n + 1:
		var u := float(i) / n
		var px := lerpf(sol, x, u)
		var kabar := pow(u, 6.0) * boy * 0.25
		pts.append(Vector2(px, yuz - kabar + sin(px * 0.03 + _t * 3.0) * 6.0))
	# ön yüz: kıvrılan dalga
	pts.append(Vector2(x + 18.0 + sin(_t * 5.0) * 6.0, yuz - boy * 0.18))
	pts.append(Vector2(x + 26.0, yuz + 20.0))
	pts.append(Vector2(x + 10.0 + sin(_t * 4.0) * 5.0, derin))
	pts.append(Vector2(sol, derin))
	# gövde: üstte daha açık, derine doğru koyulaşan bulanık su
	var cols := PackedColorArray()
	for q in pts:
		cols.append(Pal.g(lerpf(0.2, 0.05, clampf((q.y - yuz + boy * 0.25) / (derin - yuz + boy * 0.25), 0.0, 1.0)), 0.9))
	draw_polygon(pts, cols)
	# iç akıntı çizgileri
	for k in 6:
		var yy := yuz + 30.0 + k * (derin - yuz - 30.0) / 6.0
		var off := fmod(_t * (160.0 + k * 30.0), 120.0)
		var xx := sol + off
		while xx < x - 20.0:
			draw_line(Vector2(xx, yy), Vector2(minf(xx + 50.0, x - 10.0), yy + sin(xx * 0.05) * 2.0), Pal.g(0.25, 0.4), 1.0)
			xx += 120.0
	# köpük: ön kenar ve tepe
	# yüzey parıltısı boydan boya, kabaran sırtta köpük
	var yz := PackedVector2Array()
	for i in n + 1:
		yz.append(pts[i])
	Ciz.egri(self, yz, Pal.g(0.55, 0.6), 1.5)
	var top := PackedVector2Array()
	for i in range(n - 4, n + 1):
		top.append(pts[i])
	top.append(pts[n + 1])
	top.append(pts[n + 2])
	Ciz.egri(self, top, Pal.g(1.15, 0.85), 3.0)
	for i in 10:
		var a := _t * 3.0 + i
		var p := Vector2(x + 14.0 + sin(a) * 10.0, yuz - boy * 0.18 + i * 14.0 + cos(a * 1.3) * 4.0)
		Ciz.daire(self, p, 4.0 + 3.0 * absf(sin(a * 0.7)), Pal.g(0.95, 0.55))
	var pd := Kalip._puf_doku()
	for p in _parca:
		var k: float = p[2] / p[3]
		draw_texture_rect(pd, Rect2(p[0] - Vector2(7, 7), Vector2(14, 14)), false, Pal.g(1.0, 0.7 * (1.0 - k)))

func _firtina_ciz(sol: float, x: float) -> void:
	# yere kadar inen kara bulut perdesi; ön kenarı dalgalı, içinde şimşek
	var pts := PackedVector2Array()
	for i in 16:
		var y := -boy + (boy + derin) * i / 15.0
		pts.append(Vector2(x + sin(y * 0.02 + _t * 2.0) * 22.0 + sin(y * 0.07 - _t * 3.0) * 8.0, y))
	pts.append(Vector2(sol, derin))
	pts.append(Vector2(sol, -boy))
	draw_colored_polygon(pts, Pal.g(0.02, 0.9))
	var pd := Kalip._puf_doku()
	for i in 14:
		var y := -boy + (boy + derin) * (i + 0.5) / 14.0
		var r := 60.0 + 20.0 * sin(i * 2.1 + _t)
		draw_texture_rect(pd, Rect2(Vector2(x - r * 0.6 + sin(_t + i) * 10.0, y) - Vector2(r, r), Vector2(r, r) * 2.0), false, Pal.g(0.35, 0.35))
	for p in _parca:
		draw_line(p[0], p[0] + Vector2(-4, 16), Pal.g(0.8, 0.5), 1.0)
	var dc := _t - _cak
	if dc < 0.25:
		var a := 1.0 - dc / 0.25
		var bolt := PackedVector2Array()
		var bx := _cak_x
		var y := -boy
		var rng := RandomNumberGenerator.new()
		rng.seed = int(_cak * 100.0)
		while y < 0.0:
			bolt.append(Vector2(bx, y))
			bx += rng.randf_range(-18, 18)
			y += rng.randf_range(20, 40)
		bolt.append(Vector2(bx, 0))
		Ciz.egri(self, bolt, Pal.g(2.5, a), 2.5)
		Ciz.egri(self, bolt, Pal.g(1.2, a * 0.4), 7.0)
