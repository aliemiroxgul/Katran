extends Area2D
class_name RenkDamlasi
## Renk damlası: makine renkleri söndürdüğünde suya sinip kurtulan renk. Gri dünyadaki tek renkli şey.
## Katran (her hâlde) üstünden geçince toplar. Toplananlar kayda yazılır, bölüm yeniden açılınca çıkmaz.
## Toplam sayı finaldeki makineye fırlatılan cephanedir (Oyun.damla_sayisi()).

## Renk sırası: kırmızı, turuncu, sarı, yeşil, mavi, mor (HDR: parlasın diye 1'in üstünde).
const RENKLER := [Color(1.9, 0.35, 0.3), Color(1.9, 0.9, 0.25), Color(1.7, 1.55, 0.3),
	Color(0.45, 1.7, 0.5), Color(0.35, 0.8, 2.0), Color(1.3, 0.45, 1.9)]

## -1: adından seçilir.
@export var renk_no := -1
## Açılışta zemine oturur (üstünde süzülür). Kapalıysa olduğu yerde durur (havada, rafta).
@export var zemine_otur := true
## Kayda yazılmaz (finaldeki yenilenen damlalar).
@export var gecici := false

var _t := 0.0
var _alindi := -1.0
var _renk := Color.WHITE

static func renk(no: int) -> Color:
	return RENKLER[posmod(no, RENKLER.size())]

func _ready() -> void:
	add_to_group("renk_damlasi")
	collision_layer = 0
	collision_mask = 4
	var cs := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = 22.0
	cs.shape = c
	add_child(cs)
	if renk_no < 0:
		renk_no = absi(hash(String(name))) % RENKLER.size()
	_renk = renk(renk_no)
	_t = randf() * 10.0
	z_index = 3
	if not gecici and Oyun.damla_alindi_mi(_anahtar()):
		queue_free()
		return
	body_entered.connect(_on_enter)
	if zemine_otur:
		_otur.call_deferred()

func _anahtar() -> String:
	var s := get_tree().current_scene
	return "%s/%s" % [s.scene_file_path.get_file().get_basename() if s else "?", name]

## Duvarın içindeyse yukarı çıkar, sonra aşağıdaki zemini bulup 34 px üstünde süzülür.
func _otur() -> void:
	var uzay := get_world_2d().direct_space_state
	var q := PhysicsPointQueryParameters2D.new()
	q.collision_mask = 1
	for i in 12:
		q.position = global_position
		if uzay.intersect_point(q, 1).is_empty():
			break
		global_position.y -= 24.0
	var r := PhysicsRayQueryParameters2D.create(global_position, global_position + Vector2(0, 420), 1 | 2)
	var h := uzay.intersect_ray(r)
	if h:
		global_position.y = h["position"].y - 34.0

func _on_enter(b: Node) -> void:
	if _alindi >= 0.0 or not (b is Creature):
		return
	_alindi = 0.0
	if not gecici:
		Oyun.damla_al(_anahtar())
	else:
		Oyun.damla_ekle(1)
	Ses.cal("damla", global_position, 20.0, 0.15)
	Ses.cal("kontrol", global_position, 2.0, 0.1)
	set_deferred("monitoring", false)

func _process(delta: float) -> void:
	_t += delta
	if _alindi >= 0.0:
		_alindi += delta
		if _alindi > 0.7:
			queue_free()
	if Rect2(global_position - Vector2(100, 100), Vector2(200, 200)).intersects(Pal.view_rect(self)):
		queue_redraw()

func _draw() -> void:
	if _alindi >= 0.0:
		var u := clampf(_alindi / 0.7, 0.0, 1.0)
		for k in 3:
			var v := clampf(u * 1.3 - k * 0.15, 0.0, 1.0)
			draw_arc(Vector2.ZERO, 6.0 + v * 60.0, 0.0, TAU, 40, Color(renk(renk_no + k), (1.0 - v) * 0.9), 2.5, true)
		ciz_damla(self, Vector2(0, -u * 40.0), 10.0 * (1.0 - u), _t, 1.0 - u)
		return
	var y := sin(_t * 2.4) * 4.0
	ciz_damla(self, Vector2(0, y), 10.0, _t + renk_no * 0.7, 1.0)   # ara sahnelerdeki gibi gökkuşağı

## Damla çizer: dışta yumuşak hale, içte dönen renk, üstte parlama. Ara sahne de kullanır.
## no < 0: bütün renkler içinde döner (gökkuşağı damlası).
static func ciz_damla(ci: CanvasItem, c: Vector2, r: float, t: float, a: float, no := -1) -> void:
	if r <= 0.1 or a <= 0.0:
		return
	var ana := renk(no) if no >= 0 else renk(int(t * 1.5))
	var sonraki := renk(no + 1) if no >= 0 else renk(int(t * 1.5) + 1)
	var kar := fmod(t * 1.5, 1.0) if no < 0 else 0.5 + 0.5 * sin(t * 1.7)
	var col := ana.lerp(sonraki, kar * (1.0 if no < 0 else 0.35))
	# hale
	for k in 4:
		ci.draw_circle(c, r * (1.4 + k * 0.6), Color(col, 0.035 * a), true, -1.0, true)
	# damla şekli: altta yuvarlak, üstte sivri
	var pts := PackedVector2Array()
	for i in 28:
		var an := TAU * float(i) / 28.0
		var s := sin(an)
		var cs := -cos(an)
		var sivri := 1.0 - 0.6 * maxf(0.0, -cs)
		pts.append(c + Vector2(s * r * sivri, cs * r * 1.3 + r * 0.25))
	ci.draw_colored_polygon(pts, Color(col.r * 0.55, col.g * 0.55, col.b * 0.55, a))
	# iç dönen renk lekesi
	var ic := c + Vector2(cos(t * 2.0), sin(t * 2.0)) * r * 0.25 + Vector2(0, r * 0.3)
	ci.draw_circle(ic, r * 0.55, Color(col * 1.15, a), true, -1.0, true)
	ci.draw_circle(c + Vector2(-cos(t * 2.0), -sin(t * 2.0)) * r * 0.2 + Vector2(0, r * 0.35), r * 0.35, Color(sonraki, 0.8 * a), true, -1.0, true)
	var kapali := pts.duplicate()
	kapali.append(pts[0])
	ci.draw_polyline(kapali, Color(col * 1.3, a), 1.6, true)
	ci.draw_circle(c + Vector2(-r * 0.32, -r * 0.05), r * 0.2, Color(2.2, 2.2, 2.2, 0.85 * a), true, -1.0, true)
