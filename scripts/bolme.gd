extends Node2D
class_name Bolme
## Bulmaca bölümünün oda yöneticisi: her oda tam bir ekran. Katran hangi odadaysa kamera o odayı
## çerçeveler (küçük oda yakın, büyük oda uzak), dışarısı karanlıkta kalır. Oda değişince parçalar
## toplanır ve o odanın parça hakkı verilir.

@export var odalar: Array[Rect2] = []
@export var haklar := PackedInt32Array()
## Oda başına ipucu: oyuncu odada IPUCU_SN kadar takılırsa üstte görünür.
@export var ipuclari := PackedStringArray()
const IPUCU_SN := 60.0

var oda := -1
var _pl: Creature
var _cam: Camera2D
var _r := Rect2()
var _sn := 0.0

func _ready() -> void:
	process_physics_priority = 10
	z_index = 9

func _physics_process(delta: float) -> void:
	if _pl == null:
		_pl = get_tree().get_first_node_in_group("player") as Creature
		if _pl == null:
			return
		_cam = _pl.get_node("Camera2D")
		_cam.top_level = true
		_cam.position_smoothing_enabled = false
		_pl.kamera_sabit = true
	_sn += delta
	if _sn > IPUCU_SN and _sn - delta <= IPUCU_SN and oda >= 0 and oda < ipuclari.size() and ipuclari[oda] != "":
		get_tree().call_group("hud", "set_objective", "İPUCU  ·  " + ipuclari[oda] + "   (R: odayı baştan kur)")
	var p := _pl.global_position + Vector2(0, -20)
	var yeni := oda
	if oda < 0 or not odalar[oda].grow(6.0).has_point(p):
		for i in odalar.size():
			if odalar[i].has_point(p):
				yeni = i
				break
	if yeni != oda and not _pl.ascending:
		var ilk := oda < 0
		var uzak := ilk or _r.get_center().distance_to(odalar[yeni].get_center()) > 2200.0
		oda = yeni
		_sn = 0.0
		get_tree().call_group("hud", "set_objective", "")
		_pl.parca_hak = haklar[oda]
		_pl.parca_topla(true)
		get_tree().call_group("sigorta_el", "sifirla")
		get_tree().call_group("yankilar", "iptal")
		if uzak:
			_yerlestir(odalar[oda])
	elif oda >= 0 and _r != odalar[oda]:
		var h := odalar[oda]
		var u := 1.0 - exp(-7.5 * delta)
		var n := Rect2(_r.position.lerp(h.position, u), _r.size.lerp(h.size, u))
		_yerlestir(h if n.position.distance_to(h.position) + n.size.distance_to(h.size) < 0.6 else n)

func _yerlestir(r: Rect2) -> void:
	_r = r
	_cam.global_position = r.get_center()
	var g := get_viewport_rect().size
	_cam.zoom = Vector2.ONE * minf(g.x / r.size.x, g.y / r.size.y)
	queue_redraw()

## Odanın dışı: kapkara çerçeve, kenarda yumuşak geçiş.
func _draw() -> void:
	var b := 3000.0
	var c := Color(0, 0, 0, 1)
	draw_rect(Rect2(_r.position.x - b, _r.position.y - b, b, _r.size.y + b * 2.0), c)
	draw_rect(Rect2(_r.end.x, _r.position.y - b, b, _r.size.y + b * 2.0), c)
	draw_rect(Rect2(_r.position.x, _r.position.y - b, _r.size.x, b), c)
	draw_rect(Rect2(_r.position.x, _r.end.y, _r.size.x, b), c)
