@tool
extends Lamp
class_name Gozcu
## Gözcü dron (ya da helikopter): iki sınır arasında devriye gezer, ışığıyla aşağıyı tarar.
## Devriye ışığı yakmaz. Katı Katran'ı görürse: FARK EDİLDİN -> kısa kilitlenme -> ışık yakmaya başlar ve
## peşine düşer. Gölgeye (bir şeyin altına/arkasına) saklanırsan izini kaybeder. Eriyen (sıvı/gaz) Katran'ı
## aramaz: işini bitmiş sayıp devriyeye döner. Böylece kovalamaca hiçbir zaman sonsuz sürmez.

## Devriye sınırları (başlangıç x'ine göre).
@export var patrol := Vector2(-300, 300)
@export var patrol_speed := 70.0
@export var chase_speed := 130.0
## Devriyede ışığın sağa sola tarama genliği (derece).
@export var scan_deg := 28.0
## Fark ettikten sonra ışığın yakmaya başlamasına kalan süre (kaçma payı).
@export var lock_time := 0.75
## Görmeden bu kadar geçerse izi kaybeder.
@export var lose_time := 1.4
## Helikopter görünümü (daha büyük, pervaneli gövde).
@export var heli := false
@export var bob := 6.0
## İzleyen helikopter: devriye merkezi oyuncunun üstünü izler (bu global x aralığında).
@export var izle := false
@export var izle_sinir := Vector2(0, 0)

enum { DEVRIYE, KILIT, TAKIP, DONUS }
var _durum := DEVRIYE
var _st := 0.0
var _gorme := 0.0
var _home := Vector2.ZERO
var _yon := 1.0
var _hedef_aci := 90.0
var _alarm: AudioStreamPlayer2D
var _pervane: AudioStreamPlayer2D
var _pl: Creature
var _son_poz := Vector2.ZERO
var _mola := 0.0     # oyuncu geri dönünce bir süre görmezden gelir (kontrol noktasında pusu kurmasın)

func _ready() -> void:
	super._ready()
	fixture = 2
	melts = false
	_home = position
	if Engine.is_editor_hint():
		return
	_alarm = AudioStreamPlayer2D.new()
	_alarm.bus = "Efekt"
	_alarm.stream = Ses._dongu_akisi("res://ses/dongu/alarm.ogg")
	_alarm.volume_db = -14.0
	_alarm.max_distance = 1400.0
	add_child(_alarm)
	_pervane = AudioStreamPlayer2D.new()
	_pervane.bus = "Ortam"
	_pervane.stream = Ses._dongu_akisi("res://ses/dongu/gozcu.ogg")
	_pervane.volume_db = -12.0 if heli else -16.0
	_pervane.pitch_scale = 0.55 if heli else 1.0
	_pervane.max_distance = 1300.0 if heli else 900.0
	_pervane.attenuation = 1.8
	add_child(_pervane)
	if _pervane.stream:
		_pervane.play(randf() * 1.0)

func _gorunur() -> bool:
	if _pl == null or not is_instance_valid(_pl):
		_pl = get_tree().get_first_node_in_group("player")
		if _pl == null:
			return false
	if _pl.finished or _pl.form != Creature.Form.SOLID or off or fan.size() < 3:
		return false
	return Geometry2D.is_point_in_polygon(_pl.global_position + Vector2(0, -26), fan)

func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		super._physics_process(delta)
		return
	var gor := _gorunur()
	_st += delta
	# oyuncu son noktaya döndüyse (bir karede uzağa ışınlandı) kovalamayı bırak, biraz ara ver
	if _pl and is_instance_valid(_pl):
		if _pl.global_position.distance_to(_son_poz) > 150.0 and _son_poz != Vector2.ZERO:
			_mola = 2.5
			if _durum == KILIT or _durum == TAKIP:
				_durum = DONUS
				melts = false
				if _alarm.playing:
					_alarm.stop()
		_son_poz = _pl.global_position
	_mola = maxf(0.0, _mola - delta)
	if _mola > 0.0:
		gor = false
	match _durum:
		DEVRIYE, DONUS:
			melts = false
			if izle and _pl and is_instance_valid(_pl):
				var hx := clampf(_pl.global_position.x, izle_sinir.x, izle_sinir.y) - (global_position.x - position.x)
				_home.x = move_toward(_home.x, hx, patrol_speed * 0.8 * delta)
			var hedef_x := position.x + _yon * 400.0
			if _durum == DONUS:
				hedef_x = clampf(position.x, _home.x + patrol.x, _home.x + patrol.y)
				if absf(hedef_x - position.x) < 2.0:
					_durum = DEVRIYE
			position.x = move_toward(position.x, hedef_x, patrol_speed * delta)
			if position.x >= _home.x + patrol.y:
				_yon = -1.0
			elif position.x <= _home.x + patrol.x:
				_yon = 1.0
			_hedef_aci = 90.0 + sin(_t * 0.8) * scan_deg - _yon * 6.0
			if gor:
				_durum = KILIT
				_st = 0.0
				_gorme = 0.0
				Ses.cal("fark", global_position)
				Oyun.ogret_uyar("dron_uyari", "FARK EDİLDİN  ·  SAKLAN", 1.8, "FARK EDİLDİN")
				Pal.add_shake(3.0)
				if _alarm.stream:
					_alarm.play()
		KILIT, TAKIP:
			if _pl and is_instance_valid(_pl):
				var to := _pl.global_position + Vector2(0, -24) - global_position
				_hedef_aci = rad_to_deg(to.angle())
				var tx := clampf(_pl.global_position.x - signf(to.x) * 60.0, _home.x + patrol.x - 260.0, _home.x + patrol.y + 260.0)
				position.x = move_toward(position.x, tx, chase_speed * delta * (0.5 if _durum == KILIT else 1.0))
			if _durum == KILIT and _st > lock_time:
				_durum = TAKIP
				melts = true
				burn = 0.75   # kaçma payı: normal lambadan yavaş eritir
			_gorme = 0.0 if gor else _gorme + delta
			# eridi ya da gölgede kayboldu: aramayı bırak
			var eridi := _pl != null and _pl.form != Creature.Form.SOLID
			if _gorme > lose_time or eridi or (_pl and _pl.finished):
				_durum = DONUS
				melts = false
				_alarm.stop()
				if not eridi:
					Ses.cal("kayip", global_position)
					Hud.uyar("İZİNİ KAYBETTİ", 1.2)
	# ışık yumuşakça hedefe döner (dönerken taradığı yerler de görünür)
	var hiz := 4.0 if _durum == TAKIP else 2.2
	direction_deg = rad_to_deg(lerp_angle(deg_to_rad(direction_deg), deg_to_rad(_hedef_aci), 1.0 - exp(-hiz * delta)))
	position.y = _home.y + sin(_t * 1.7) * bob
	super._physics_process(delta)

func _process(delta: float) -> void:
	super._process(delta)
	if not Engine.is_editor_hint():
		queue_redraw()

func _draw() -> void:
	var s := 1.7 if heli else 1.0
	var tak := _durum == TAKIP
	var a := current_angle()
	var doku := Pal.tex("kare/helikopter" if heli else "kare/gozcu")
	if doku:
		var gen := 210.0 if heli else 74.0
		var yuk := gen * doku.get_height() / doku.get_width()
		var bak := (1.0 if cos(a) >= 0.0 else -1.0) if heli else 1.0
		draw_set_transform(Vector2(0, -yuk * 0.25), 0.0, Vector2(bak, 1.0))
		draw_texture_rect(doku, Rect2(-gen * 0.5, -yuk * 0.5, gen, yuk), false)
		draw_set_transform(Vector2.ZERO)
	elif heli:
		# gövde, kuyruk, pervane
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(s, s))
		var yon := -signf(cos(a)) if absf(cos(a)) > 0.2 else -_yon
		draw_colored_polygon(PackedVector2Array([Vector2(-26, -10), Vector2(18, -12), Vector2(30, -2), Vector2(24, 10), Vector2(-20, 12), Vector2(-30, 2)]), Pal.g(0.07))
		draw_line(Vector2(-28 * yon, -4), Vector2(-74 * yon, -12), Pal.g(0.08), 6.0, true)
		draw_line(Vector2(-74 * yon, -12), Vector2(-74 * yon, -24), Pal.g(0.1), 3.0, true)
		Ciz.egri(self, PackedVector2Array([Vector2(-26, -10), Vector2(18, -12), Vector2(30, -2), Vector2(24, 10), Vector2(-20, 12), Vector2(-30, 2), Vector2(-26, -10)]), Pal.g(0.35), 1.2)
		draw_colored_polygon(PackedVector2Array([Vector2(6 * yon, -10), Vector2(24 * yon, -8), Vector2(28 * yon, 0), Vector2(8 * yon, 0)]), Pal.g(0.25))
		draw_line(Vector2(0, -12), Vector2(0, -20), Pal.g(0.2), 3.0)
		var r := absf(sin(_t * 30.0))
		draw_line(Vector2(-60 * r, -21), Vector2(60 * r, -21), Pal.g(0.35, 0.8), 2.0, true)
		draw_line(Vector2(-16, 16), Vector2(18, 16), Pal.g(0.25), 1.5, true)
		draw_set_transform(Vector2.ZERO)
	else:
		# küçük dron: yassı gövde, iki kol, dönen pervaneler (koyu duvarda seçilsin diye ince parlak kenar)
		s = 1.5
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(s, s))
		Ciz.daire(self, Vector2(0, -4), 26.0, Pal.g(0.0, 0.35))
		draw_colored_polygon(PackedVector2Array([Vector2(-14, -8), Vector2(14, -8), Vector2(18, 2), Vector2(-18, 2)]), Pal.g(0.09))
		Ciz.egri(self, PackedVector2Array([Vector2(-14, -8), Vector2(14, -8), Vector2(18, 2), Vector2(-18, 2), Vector2(-14, -8)]), Pal.g(0.7), 1.2)
		for k in [-1.0, 1.0]:
			draw_line(Vector2(14 * k, -5), Vector2(30 * k, -11), Pal.g(0.5), 2.0, true)
			var w := 12.0 * absf(sin(_t * 40.0 + k))
			draw_line(Vector2(30 * k - w, -13), Vector2(30 * k + w, -13), Pal.g(0.8, 0.8), 1.5, true)
			Ciz.daire(self, Vector2(30 * k, -12), 1.6, Pal.g(0.6))
		draw_set_transform(Vector2.ZERO)
	# göz / far: takipte daha parlak ve titrek
	var gl := (2.6 + 0.6 * sin(_t * 30.0)) if tak else (1.6 if _durum == KILIT else 1.1)
	if _durum == KILIT and fmod(_st * 8.0, 1.0) < 0.5:
		gl = 2.8
	var d := Vector2.from_angle(a) * 6.0 * s
	Ciz.daire(self, d, 4.0 * s, Pal.g(gl))
	Ciz.daire(self, d, 9.0 * s, Pal.g(gl, 0.18))
	# seyir ışığı
	if fmod(_t, 1.2) < 0.08:
		Ciz.daire(self, Vector2(0, -8 * s), 2.0, Pal.g(2.4))
