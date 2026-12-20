extends Node2D
class_name Sel
## Yükselen sel: oyuncu yükseldikçe su da arkasından yükselir, geride bıraktığı katı basar.
## Suya düşen Katran son kontrol noktasına döner. Düğümün konumu: suyun sol üst köşesinin başlangıcı.
##   adimlar: her öğe (oyuncu_y_esigi, su_y). Oyuncu bir eşiğin üstüne çıkınca (y daha küçük) su o seviyeye yükselir.

@export var width := 700.0
@export var adimlar := PackedVector2Array()
@export var speed := 55.0
## Zamanla da yükselir (px/sn, 0: yalnız eşiklerde). Vana (vana.gd) bir süre durdurur.
@export var surunme := 0.0
## Suyun alt kenarı (yalnız çizim için, global y).
@export var bottom := 400.0

var _yuzey := 0.0       # global y
var _hedef := 0.0
var _t := 0.0
var _pl: Creature
var _ses: AudioStreamPlayer2D
var _sicrama: Array[Dictionary] = []
var _dur := 0.0

## Vana: su bu kadar saniye yükselmez.
func dur(sure: float) -> void:
	_dur = maxf(_dur, sure)

func durdu() -> float:
	return _dur

func _ready() -> void:
	_yuzey = global_position.y
	_hedef = _yuzey
	z_index = 6
	_ses = AudioStreamPlayer2D.new()
	_ses.bus = "Ortam"
	_ses.stream = Ses._dongu_akisi("res://ses/dongu/sel.ogg")
	_ses.volume_db = -10.0
	_ses.max_distance = 1200.0
	add_child(_ses)

func _physics_process(delta: float) -> void:
	_t += delta
	if _pl == null or not is_instance_valid(_pl):
		_pl = get_tree().get_first_node_in_group("player")
		if _pl == null:
			return
	# hedef: oyuncunun geçtiği en yüksek eşik
	var h := _hedef
	for a in adimlar:
		if _pl.global_position.y < a.x and a.y < h:
			h = a.y
	_dur = maxf(0.0, _dur - delta)
	if surunme > 0.0 and _dur <= 0.0 and _pl.global_position.y < global_position.y - 60.0:
		h = minf(h, _hedef - surunme * delta)
	# su, kontrol noktasını asla basmaz (geri dönülen yer hep kuru kalır)
	h = maxf(h, _pl.respawn_point.y + 40.0)
	if h < _hedef - 2.0:
		_hedef = h
		Hud.uyar("SU YÜKSELİYOR", 2.2)
		Ses.cal("dalga", Vector2(global_position.x + width * 0.5, _yuzey), 2.0)
		Pal.add_shake(4.0)
	elif h < _hedef:
		_hedef = h   # sessiz sürünme
	if _dur > 0.0:
		_hedef = maxf(_hedef, _yuzey)
	var yukseliyor := _yuzey > _hedef + 0.5
	_yuzey = move_toward(_yuzey, _hedef, (0.0 if _dur > 0.0 else speed) * delta)
	if _ses.stream:
		if yukseliyor and not _ses.playing:
			_ses.play()
		elif not yukseliyor and _ses.playing:
			_ses.stop()
		_ses.global_position = Vector2(clampf(_pl.global_position.x, global_position.x, global_position.x + width), _yuzey)
	# suya düşen geri döner
	var p := _pl.global_position
	if not _pl.finished and p.x > global_position.x and p.x < global_position.x + width and p.y > _yuzey + 18.0:
		for i in 14:
			_sicrama.append({"p": Vector2(p.x + randf_range(-20, 20), _yuzey), "v": Vector2(randf_range(-90, 90), randf_range(-280, -120)), "l": 1.0})
		Ses.cal("inis_sivi", Vector2(p.x, _yuzey), 4.0)
		_pl.respawn()
	for s in _sicrama:
		s["v"] = s["v"] + Vector2(0, 900.0 * delta)
		s["p"] = s["p"] + s["v"] * delta
		s["l"] = s["l"] - delta * 1.4
	_sicrama = _sicrama.filter(func(s): return s["l"] > 0.0)
	queue_redraw()

func _draw() -> void:
	var x0 := 0.0
	var y := _yuzey - global_position.y
	var yb := bottom - global_position.y
	if yb - y < 10.0:
		return   # dalga payından ince su: çokgen kendini keser, çizme
	# gövde: koyu, yukarıda hafif açık
	var n := 40
	var ust := PackedVector2Array()
	for i in n + 1:
		var x := x0 + width * float(i) / n
		# dalga tabanın altına inmesin: çokgen kendini keser, çizilemez
		ust.append(Vector2(x, minf(y + sin(x * 0.03 + _t * 2.2) * 3.0 + sin(x * 0.011 - _t * 1.3) * 4.0, yb - 1.0)))
	var govde := ust.duplicate()
	govde.append(Vector2(width, yb))
	govde.append(Vector2(0, yb))
	draw_colored_polygon(govde, Pal.g(0.02, 0.88))
	# yüzeyin altında soluk aydınlık şerit
	for k in 3:
		var kay := PackedVector2Array()
		for q in ust:
			kay.append(q + Vector2(0, 6 + k * 7))
		Ciz.egri(self, kay, Pal.g(0.25, 0.12 - k * 0.03), 6.0)
	Ciz.egri(self, ust, Pal.g(1.1), 1.6)
	# köpük
	for i in 16:
		var u := fposmod(float(i) * 0.137 + _t * 0.05 * (1 + i % 3), 1.0)
		var q := ust[int(u * n)]
		Ciz.daire(self, q + Vector2(0, 2), 1.5 + float(i % 3), Pal.g(0.8, 0.35))
	for s in _sicrama:
		Ciz.daire(self, to_local(s["p"]), 2.5, Pal.g(0.9, s["l"]))
