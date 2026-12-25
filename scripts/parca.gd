extends CharacterBody2D
class_name Parca
## Katran'ın bıraktığı beden parçası (Q). KATIYKEN ağırlıktır, basamaktır, ışığı keser; ışıkta o da erir:
## SIVI parça ızgaralardan sızar, ağırlığı yoktur, karanlıkta yeniden katılaşır. Q ile geri çağrılır.
## Düğüm konumu = ayak.

const KATI := Vector2(34, 44)
const SIVI := Vector2(50, 10)
const ERIME := 1.6
const DONMA := 2.6

var kati := true
## Dış etki (bant, vinç, mancınık): yalnız bu kare geçerli hız.
var dis := Vector2.ZERO
var dis_var := false
var ucuyor := false
var in_pipe := false
var isi := 0.0
var sivi_t := 0.0
var _sh: RectangleShape2D
var _col: CollisionShape2D
var _t := 0.0
var _vis := 0.0        # 0 katı .. 1 sıvı
var _dog := 0.0
var _hiz_vis := 0.0

func _ready() -> void:
	add_to_group("parcalar")
	collision_layer = 1
	collision_mask = 1 | 2
	floor_snap_length = 5.0
	z_index = 1
	_sh = RectangleShape2D.new()
	_col = CollisionShape2D.new()
	_col.shape = _sh
	add_child(_col)
	_boy(KATI)

func _boy(s: Vector2) -> void:
	_sh.size = s
	_col.position = Vector2(0, -s.y * 0.5)

func agirlik() -> int:
	return 1 if kati else 0

func isikta() -> float:
	var b := 0.0
	var h := KATI.y if kati else SIVI.y
	var w := (KATI.x if kati else SIVI.x) * 0.5 + 1.5
	for l in get_tree().get_nodes_in_group("lamps") + get_tree().get_nodes_in_group("huzmeler"):
		if l.lit() and l.melts:
			for p in [Vector2(0, -h - 1.5), Vector2(-w, -h * 0.55), Vector2(w, -h * 0.55)]:
				if l.illuminates(global_position + p):
					b = maxf(b, l.burn)
					break
	return b

func erit() -> void:
	if not kati:
		return
	kati = false
	isi = 1.0
	sivi_t = DONMA
	collision_layer = 0
	collision_mask = 1
	for s in get_tree().get_nodes_in_group("sandiklar"):   # üstünden sandık geçebilir
		add_collision_exception_with(s)
	_boy(SIVI)
	Ses.cal("eri", global_position, -4.0)

func katilas() -> void:
	if kati:
		return
	var q := PhysicsShapeQueryParameters2D.new()
	var r := RectangleShape2D.new()
	r.size = KATI - Vector2(3, 3)
	q.shape = r
	q.transform = Transform2D(0.0, global_position + Vector2(0, -KATI.y * 0.5 - 1.0))
	q.collision_mask = 1 | 2 | 4
	q.exclude = [get_rid()]
	if not get_world_2d().direct_space_state.intersect_shape(q, 1).is_empty():
		sivi_t = 0.3
		return
	kati = true
	isi = 0.0
	collision_layer = 1
	collision_mask = 1 | 2
	for s in get_collision_exceptions():
		remove_collision_exception_with(s)
	_boy(KATI)
	Ses.cal("katilas", global_position, -6.0)

func _physics_process(delta: float) -> void:
	_t += delta
	var b := isikta()
	if kati:
		isi = clampf(isi + (delta * b / ERIME if b > 0.0 else -delta / 2.0), 0.0, 1.0)
		if isi >= 1.0:
			erit()
	elif b > 0.0:
		sivi_t = DONMA
	else:
		sivi_t -= delta
		if sivi_t <= 0.0:
			katilas()
	if in_pipe:
		return
	if not ucuyor:
		velocity.x = move_toward(velocity.x, 0.0, 1500.0 * delta)
	velocity.y = minf(velocity.y + 1500.0 * delta, 1000.0)
	if dis_var:
		velocity = dis
		dis_var = false
	move_and_slide()
	if ucuyor and (is_on_floor() or is_on_wall()):
		ucuyor = false

func firlat(v: Vector2) -> void:
	velocity = v
	ucuyor = true

func _process(delta: float) -> void:
	visible = not in_pipe
	_vis = move_toward(_vis, 0.0 if kati else 1.0, delta * 5.0)
	_dog = move_toward(_dog, 1.0, delta * 5.0)
	queue_redraw()

func _draw() -> void:
	# katı: kamburu çıkmış, yüzsüz bir tortu heykeli; sıvı: parlak kenarlı birikinti
	var u := smoothstep(0.0, 1.0, _vis)
	var w := lerpf(17.0, 29.0, u) * (0.6 + 0.4 * _dog)
	var h := lerpf(45.0, 10.0, u) * (0.4 + 0.6 * _dog)
	var tit := isi * (1.0 - u) * 1.2 * sin(_t * 40.0)
	var pts := PackedVector2Array()
	var n := 26
	for i in n + 1:
		var a := PI + PI * i / n
		var c := cos(a)
		var s := sin(a)
		var x := signf(c) * pow(absf(c), lerpf(0.55, 0.9, u)) * w
		var y := -pow(absf(s), lerpf(0.5, 0.8, u)) * h
		y += sin(i * 1.9 + 0.7) * 1.5 * (1.0 - u) + sin(_t * 2.0 + i) * 0.5
		pts.append(Vector2(x + tit, minf(y, 0.0)))
	draw_colored_polygon(pts, Pal.g(0.012))
	Ciz.egri(self, pts, Pal.g(0.75 + 0.9 * isi, 0.9), 1.6)
	if u < 0.5:
		var a2 := 1.0 - u * 2.0
		draw_line(Vector2(-7, -h * 0.72), Vector2(-3, -h * 0.72), Pal.g(0.55, a2), 2.0)   # kapalı gözler
		draw_line(Vector2(3, -h * 0.72), Vector2(7, -h * 0.72), Pal.g(0.55, a2), 2.0)
		for i in 3:   # akarken donmuş damlalar
			var dx := -9.0 + i * 9.0
			draw_line(Vector2(dx, -h * 0.5), Vector2(dx, -h * (0.3 - 0.06 * (i % 2))), Pal.g(0.32, a2), 1.4)
