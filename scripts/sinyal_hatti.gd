@tool
extends Node2D
class_name SinyalHatti
## Ray hattı: arada bir tünelden tren fırlar, hatta (duvar nişleri dışında) kalan Katran'ı ezer.
## Hat boyunca üç sinyal direği. Direkler belli bir sırayla yanıp sönerek söndürme sırasını gösterir;
## E ile direk söndürülür. Doğru sırayla üçü sönünce trenler durur ve kapı açılır. Yanlış direk:
## sinyaller yeniden yanar ve tren hemen gelir (nişe koş!).
## Düğüm konumu = hattın sol ucu, zemin.

@export var genislik := 760.0
@export var direkler := PackedFloat32Array([150.0, 400.0, 650.0])
@export var sira := PackedInt32Array([1, 2, 0])
@export var nisler := PackedFloat32Array([275.0, 525.0])
@export var nis_gen := 64.0
@export var aralik := 7.0
@export var uyari_sure := 1.8
@export var kapi_path: NodePath
@export var boy := 130.0

const TREN_BOY := 900.0
const TREN_HIZ := 1500.0

var _t := 0.0
var _sonen: Array = [false, false, false]
var _adim := 0
var _cozuldu := false
var _sayac := 4.0
var _uyari := -1.0      # >=0: uyarı süresi işliyor
var _gecis := -1.0      # trenin ön ucu (yerel x), _geciyor iken
var _geciyor := false
var _pl: Creature
var _son_yer := Vector2.ZERO
var _ipucu := false
var _on: Node2D
var _goster_t := 0.0    # sıra gösterimi
var _hata_t := -10.0
var _ses: AudioStreamPlayer2D

func _ready() -> void:
	z_index = -2
	_on = Node2D.new()
	_on.z_index = 12
	_on.z_as_relative = false
	_on.draw.connect(_on_ciz)
	add_child(_on)
	if Engine.is_editor_hint():
		return
	var akis = Ses._dongu_akisi("res://ses/dongu/tren.ogg")
	if akis:
		_ses = AudioStreamPlayer2D.new()
		_ses.bus = "Ortam"
		_ses.stream = akis
		_ses.max_distance = 1600.0
		add_child(_ses)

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
	var hatta := lp.x > -10.0 and lp.x < genislik + 10.0 and lp.y > -boy - 60.0 and lp.y < 10.0
	if hatta and not _ipucu:
		_ipucu = true
		Oyun.ogret_uyar("sinyal", "Direkler sırayı gösteriyor: o sırayla söndür (E)", 3.5)
	# kontrol noktasına dönüş: çözülmemişse sinyaller yeniden yanar
	if _pl.global_position.distance_to(_son_yer) > 80.0 and not _cozuldu and _adim > 0:
		_sifirla(false)
	_son_yer = _pl.global_position
	_goster_t += delta
	# direk söndürme
	if hatta and not _cozuldu and Oyun.tus("interact") and not _pl.kilitli:
		for i in direkler.size():
			if absf(lp.x - direkler[i]) < 34.0 and not _sonen[i]:
				_bas(i)
				break
	# trenler
	if not _cozuldu or _geciyor:
		if _geciyor:
			_gecis += TREN_HIZ * delta
			Pal.add_shake(2.6)
			if _ses:
				_ses.position = Vector2(clampf(_gecis - TREN_BOY * 0.5, 0.0, genislik), -60.0)
			# ezme: trenin gövdesi oyuncunun hizasındayken nişte değilse
			if hatta and not _pl.finished and not _pl.kilitli and lp.y > -boy and lp.x < _gecis and lp.x > _gecis - TREN_BOY and not _niste(lp.x):
				Ses.cal("pres", _pl.global_position, 4.0)
				Pal.add_shake(6.0)
				_pl.respawn()
			if _gecis - TREN_BOY > genislik + 200.0:
				_geciyor = false
				if _ses:
					_ses.stop()
		elif _uyari >= 0.0:
			_uyari += delta
			if _uyari >= uyari_sure:
				_uyari = -1.0
				_gecis = -300.0
				_geciyor = true
				if _ses:
					_ses.play()
		elif not _cozuldu:
			_sayac -= delta
			if _sayac <= 0.0:
				_tren_cagir()
	if Rect2(global_position + Vector2(-400, -boy - 260), Vector2(genislik + 800, boy + 300)).intersects(Pal.view_rect(self)):
		queue_redraw()
		_on.queue_redraw()

func _niste(x: float) -> bool:
	for n in nisler:
		if absf(x - n) < nis_gen * 0.5 - 6.0:
			return true
	return false

func _tren_cagir(sure := -1.0) -> void:
	if _uyari >= 0.0 or _geciyor:
		return
	_uyari = 0.0 if sure < 0.0 else uyari_sure - sure
	_sayac = aralik
	Ses.cal("fark", global_position + Vector2(-100, -60), 2.0)
	Ses.cal("kepenk", global_position + Vector2(0, -60), -6.0)

func _bas(i: int) -> void:
	if i == sira[_adim]:
		_sonen[i] = true
		_adim += 1
		Ses.cal("salter", global_position + Vector2(direkler[i], -60))
		if _adim >= sira.size():
			_cozuldu = true
			Ses.cal("kontrol", global_position + Vector2(genislik * 0.5, -60))
			Hud.uyar("SİNYALLER KAPALI · HAT GÜVENDE", 2.4)
			var k := get_node_or_null(kapi_path)
			if k and k.has_method("open"):
				k.open()
	else:
		_hata_t = _t
		Ses.cal("geri", global_position + Vector2(direkler[i], -60), 2.0)
		Hud.uyar("YANLIŞ SİNYAL · TREN GELİYOR!", 1.8)
		_sifirla(true)

func _sifirla(tren: bool) -> void:
	_sonen = [false, false, false]
	_adim = 0
	_goster_t = 0.0
	if tren:
		_tren_cagir(1.3)

## Gösterim: her 4.2 sn'de bir direkler sırayla birer kez parlar.
func _vurgu(i: int) -> float:
	var g := fmod(_goster_t, 4.2)
	for k in sira.size():
		if sira[k] == i:
			var u := g - 0.4 - k * 0.7
			if u > 0.0 and u < 0.5:
				return sin(u / 0.5 * PI)
	return 0.0

func _draw() -> void:
	# raylar: traversler, iki ray, kenar çizgisi
	var y0 := -2.0
	var x := -60.0
	while x < genislik + 60.0:
		draw_rect(Rect2(x, y0 - 3.0, 18, 4), Pal.g(0.09))
		x += 26.0
	draw_line(Vector2(-60, y0 - 5), Vector2(genislik + 60, y0 - 5), Pal.g(0.38), 2.0)
	draw_line(Vector2(-60, y0 - 1), Vector2(genislik + 60, y0 - 1), Pal.g(0.22), 1.0)
	# duvar nişleri: içe oyuk kemer, kenarda güvenlik şeridi ve küçük lamba
	for n in nisler:
		var w := nis_gen
		var r := Rect2(n - w * 0.5, -boy - 30.0, w, boy + 28.0)
		if not Pal.kare(self, "kare/metro_nis", Rect2(r.position.x - 10.0, r.position.y, r.size.x + 20.0, r.size.y)):
			draw_rect(r, Pal.g(0.015))
			Ciz.yay(self, Vector2(n, r.position.y + w * 0.5), w * 0.5, PI, TAU, 14, Pal.g(0.3), 2.0)
			draw_line(Vector2(r.position.x, r.position.y + w * 0.5), Vector2(r.position.x, -2), Pal.g(0.3), 2.0)
			draw_line(Vector2(r.end.x, r.position.y + w * 0.5), Vector2(r.end.x, -2), Pal.g(0.3), 2.0)
			for k in 6:
				var yy := -12.0 - k * 14.0
				draw_line(Vector2(r.position.x - 8, yy), Vector2(r.position.x - 2, yy - 6), Pal.g(0.55, 0.7), 2.0)
				draw_line(Vector2(r.end.x + 2, yy), Vector2(r.end.x + 8, yy - 6), Pal.g(0.55, 0.7), 2.0)
		var nl := 0.6 + 0.4 * sin(_t * 3.0 + n)
		Ciz.daire(self, Vector2(n, r.position.y + 10.0), 3.0, Pal.g(1.3, nl))
		draw_texture_rect(Kalip._puf_doku(), Rect2(Vector2(n, r.position.y + 10.0) - Vector2(26, 26), Vector2(52, 52)), false, Pal.g(1.0, 0.18 * nl))
	# sinyal direkleri
	var hata := clampf(1.0 - (_t - _hata_t) / 0.6, 0.0, 1.0)
	for i in direkler.size():
		var px := direkler[i]
		var direk_cizim := Pal.kare(self, "kare/sinyal_direk", Rect2(px - 18, -192, 36, 192))
		if not direk_cizim:
			draw_rect(Rect2(px - 3, -150, 6, 150), Pal.g(0.16))
			draw_rect(Rect2(px - 14, -188, 28, 44), Pal.g(0.07))
			draw_rect(Rect2(px - 14, -188, 28, 44), Pal.g(0.35), false, 1.5)
			draw_rect(Rect2(px - 18, -190, 36, 4), Pal.g(0.2))
		var yanik: bool = not _sonen[i]
		var v := _vurgu(i)
		var g := (0.9 + 1.4 * v) if yanik else 0.12
		if hata > 0.0:
			g = 0.6 + 2.0 * hata * (1.0 if fmod(_t, 0.12) < 0.06 else 0.2)
		Ciz.daire(self, Vector2(px, -166), 9.0, Pal.g(0.03))
		Ciz.daire(self, Vector2(px, -166), 7.0, Pal.g(g))
		if yanik:
			var hr := 30.0 + 26.0 * v
			draw_texture_rect(Kalip._puf_doku(), Rect2(Vector2(px, -166) - Vector2(hr, hr), Vector2(hr, hr) * 2.0), false, Pal.g(1.2, 0.25 + 0.4 * v))
		# şalter kutusu ve kol
		if not direk_cizim:
			draw_rect(Rect2(px + 6, -64, 16, 22), Pal.g(0.1))
			draw_rect(Rect2(px + 6, -64, 16, 22), Pal.g(0.3), false, 1.0)
		var ka := -0.6 if yanik else 0.6
		draw_line(Vector2(px + 14, -53), Vector2(px + 14, -53) + Vector2.from_angle(-PI * 0.5 + ka) * 16.0, Pal.g(0.45), 2.5)
		# yakındaysa E ipucu
		if _pl and not _cozuldu and yanik:
			var lp := to_local(_pl.global_position)
			if absf(lp.x - px) < 34.0 and lp.y > -boy - 60.0 and lp.y < 10.0:
				var f := Pal.font(600, 1)
				draw_string(f, Vector2(px - 5, -204), "E", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Pal.g(1.2, 0.6 + 0.4 * sin(_t * 6.0)))
	# hattın sol ucundaki tünel ağzı: uyarıda ışık büyür
	var ag := Vector2(-40, -boy * 0.5)
	draw_rect(Rect2(-120, -boy - 40, 80, boy + 38), Pal.g(0.01))
	if _uyari >= 0.0 or (_geciyor and _gecis < 200.0):
		var k := clampf(_uyari / uyari_sure, 0.0, 1.0) if _uyari >= 0.0 else 1.0
		var rr := 40.0 + 140.0 * k
		draw_texture_rect(Kalip._puf_doku(), Rect2(ag - Vector2(rr, rr), Vector2(rr, rr) * 2.0), false, Pal.g(1.6, 0.25 + 0.6 * k))
		Ciz.daire(self, ag + Vector2(0, 20), 5.0 + 6.0 * k, Pal.g(2.2, k))

func _on_ciz() -> void:
	var c := _on
	# uyarı: raylar titreşir, hat boyunca ışık süzülür
	if _uyari >= 0.0:
		var k := _uyari / uyari_sure
		var yan := 1.0 if fmod(_t, 0.25) < 0.125 else 0.4
		for i in 4:
			var xx := fmod(_t * 900.0 + i * genislik / 4.0, genislik + 200.0) - 100.0
			c.draw_line(Vector2(xx, -6), Vector2(xx + 60.0, -6), Pal.g(1.4, 0.35 * k), 2.0)
		var f := Pal.font(700, 2)
		c.draw_string(f, Vector2(genislik * 0.5 - 70.0, -boy - 70.0), "TREN GELİYOR", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Pal.g(1.3, yan))
	if not _geciyor:
		return
	# geçen tren: kara gövde, aydınlık pencere şeridi, hız çizgileri
	var on := _gecis
	var arka := _gecis - TREN_BOY
	var x0 := maxf(arka, -400.0)
	var x1 := minf(on, genislik + 400.0)
	if x1 <= x0:
		return
	var ust := -boy - 6.0
	c.draw_rect(Rect2(x0, ust, x1 - x0, boy + 4.0), Pal.g(0.05))
	c.draw_rect(Rect2(x0, ust, x1 - x0, 5.0), Pal.g(0.3))
	var px := arka + 30.0
	while px < on - 40.0:
		if px > x0 - 50.0 and px < x1:
			c.draw_rect(Rect2(px, ust + 22.0, 46.0, 34.0), Pal.g(0.85, 0.85))
			c.draw_rect(Rect2(px, ust + 22.0, 46.0, 34.0), Pal.g(0.2), false, 2.0)
		px += 70.0
	for i in 10:
		var yy := ust + 8.0 + i * (boy - 10.0) / 10.0
		var l := 80.0 + 60.0 * sin(i * 3.1 + _t * 40.0)
		c.draw_line(Vector2(x0 - l, yy), Vector2(x0, yy), Pal.g(0.8, 0.35), 1.5)
	if on < genislik + 400.0:
		c.draw_rect(Rect2(on - 16.0, ust, 16.0, boy + 4.0), Pal.g(0.12))
		draw_texture_rect_on(c, on, ust + boy * 0.6)

func draw_texture_rect_on(c: Node2D, x: float, y: float) -> void:
	var r := 90.0
	c.draw_texture_rect(Kalip._puf_doku(), Rect2(Vector2(x + 30.0, y) - Vector2(r, r), Vector2(r, r) * 2.0), false, Pal.g(1.8, 0.7))
	Ciz.daire(c, Vector2(x - 4.0, y), 6.0, Pal.g(2.5))
