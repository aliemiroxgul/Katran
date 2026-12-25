extends Node2D
class_name Ray
## Tavan rayında giden araç. tur 0: fener (altına ışık), 1: mıknatıs (metali çekip taşır).
## Sürücü kumandasıyla (kol) ya da devreyle (girdi: devredeyken sağ uç, değilken sol uç) hareket eder.
## Düğüm konumu = rayın sol ucu.

@export var yol := 400.0
@export var basla := 0.0
@export var hiz := 150.0
@export_enum("Fener", "Miknatis") var tur := 0
@export var kol: NodePath
@export var girdi := PackedStringArray()
@export var boy := 400.0
@export var aci := 30.0
@export var isin := 0.0
@export var sarkma := 40.0
## Mıknatısın çekim menzili (px, aşağı).
@export var menzil := 400.0

## Mıknatısı açıp kapatan devre (boşsa: sürücü kumandasında Boşluk, devreli araçta hep açık).
@export var cek_girdi := PackedStringArray()

var x := 0.0
var cek := true
var tutulan: Node2D = null
var _bas := 0
var _lamba: Lamp
var _t := 0.0

func _ready() -> void:
	add_to_group("bulmaca")
	z_index = 2
	x = basla
	if tur == 0:
		_lamba = Lamp.new()
		_lamba.fixture = 2
		_lamba.length = boy
		_lamba.spread_deg = aci
		_lamba.beam_width = isin
		_lamba.intensity = 1.35
		_lamba.position = Vector2(x, sarkma)
		add_child(_lamba)
	else:
		cek = kol.is_empty()

func sifirla() -> void:
	x = basla
	tutulan = null
	cek = tur == 0 or kol.is_empty()

func uc() -> Vector2:
	return global_position + Vector2(x, sarkma)

func _physics_process(delta: float) -> void:
	_t += delta
	var once := x
	var k := get_node_or_null(kol) as Surucu
	if k:
		x = clampf(x + k.eksen * hiz * delta, 0.0, yol)
		if tur == 1 and k.bas_say != _bas:
			_bas = k.bas_say
			cek = not cek
			Ses.cal("salter", uc())
			if not cek:
				tutulan = null
	if not girdi.is_empty():
		x = move_toward(x, yol if Devre.acik(self, girdi) else 0.0, hiz * delta)
	if _lamba:
		_lamba.position.x = x
	if tur == 1:
		_miknatis(delta, (x - once) / delta)
	if once != x and fmod(_t, 0.3) < delta:
		Ses.cal("adim", uc(), -10.0, 0.3)
	queue_redraw()

## Mıknatıs çelik kütüğü, KATI parçayı ve KATI Katran'ı çeker (katranın içi demir tozu). Eriyen düşer;
## Katran zıplayarak kendini bırakır.
func _boy(n: Node2D) -> float:
	return n.size.y if n is Sandik else (Parca.KATI.y if n is Parca else Creature.SOLID_SIZE.y)

func _tutar(n: Node2D) -> bool:
	if n is Sandik:
		return n.metal
	if n is Parca:
		return n.kati and not n.in_pipe
	return n.form == Creature.Form.SOLID and n.asili_yasak <= 0.0 and not n.finished and not n.ascending and not n.kilitli and not n.nisanda

func _miknatis(_delta: float, vx: float) -> void:
	if not cek_girdi.is_empty():
		cek = Devre.acik(self, cek_girdi)
	if not cek:
		tutulan = null
		return
	if tutulan == null or not is_instance_valid(tutulan) or tutulan.is_queued_for_deletion() or not _tutar(tutulan):
		tutulan = null
		var ad: Array = get_tree().get_nodes_in_group("sandiklar") + get_tree().get_nodes_in_group("parcalar")
		ad.append(Mak.oyuncu(self, null))
		var en := INF
		for s: Node2D in ad:
			if s == null or not _tutar(s):
				continue
			var d: Vector2 = s.global_position + Vector2(0, -_boy(s)) - uc()
			if absf(d.x) < 30.0 and d.y > -14.0 and d.y < menzil and d.y < en:
				var q := PhysicsRayQueryParameters2D.create(uc() + Vector2(0, 14), s.global_position + Vector2(0, -_boy(s) * 0.5), 1, [s.get_rid()])
				if get_world_2d().direct_space_state.intersect_ray(q).is_empty():
					tutulan = s
					en = d.y
		if tutulan:
			Ses.cal("kapi", uc(), -4.0)
	if tutulan:
		var h := uc() + Vector2(0, 12.0 + _boy(tutulan))
		var f: Vector2 = h - tutulan.global_position
		if tutulan is Creature:
			tutulan.asili = true
			tutulan.asili_hedef = tutulan.global_position + f.limit_length(28.0) + Vector2(vx / 11.0, 0)
		else:
			tutulan.dis = Vector2(vx + clampf(f.x * 8.0, -120.0, 120.0), clampf(f.y * 6.0, -260.0, 260.0))
			tutulan.dis_var = true
		if absf(f.x) > 70.0:
			tutulan = null

func _draw() -> void:
	draw_rect(Rect2(-24, -10, yol + 48, 8), Pal.g(0.28))
	draw_line(Vector2(-24, -10), Vector2(yol + 24, -10), Pal.g(0.8), 1.6)
	for i in int(yol / 60.0) + 1:
		Ciz.daire(self, Vector2(i * 60.0, -6), 2.2, Pal.g(0.7))
	for s in [-1.0, 1.0]:
		Mak.disli(self, Vector2(x + s * 13.0, 0), 9.0, 7, x * 0.1, 0.45)
	Mak.celik(self, Rect2(x - 20, 4, 40, 12), 2.2)
	draw_line(Vector2(x, 16), Vector2(x, sarkma - 8), Pal.g(0.6), 4.0)
	if tur == 0:
		draw_colored_polygon(PackedVector2Array([Vector2(x - 9, sarkma - 14), Vector2(x + 9, sarkma - 14), Vector2(x + 20, sarkma + 2), Vector2(x - 20, sarkma + 2)]), Pal.g(0.4))
		Ciz.egri(self, PackedVector2Array([Vector2(x - 20, sarkma + 2), Vector2(x - 9, sarkma - 14), Vector2(x + 9, sarkma - 14), Vector2(x + 20, sarkma + 2)]), Pal.g(0.95), 1.6)
	else:
		var p := Vector2(x, sarkma)
		Mak.celik(self, Rect2(p.x - 30, p.y - 12, 60, 14), 2.4)
		for s in [-1.0, 1.0]:
			draw_rect(Rect2(p.x + s * 22.0 - 8.0, p.y, 16, 12), Pal.g(1.5 if cek else 0.5))
		if cek and tutulan == null:
			for i in 3:
				var u := fmod(_t * 1.6 + i / 3.0, 1.0)
				Ciz.yay(self, p + Vector2(0, 14 + u * 44.0), 20.0 - u * 6.0, 0.4, PI - 0.4, 12, Pal.g(1.3, 0.6 * (1.0 - u)), 1.6)
