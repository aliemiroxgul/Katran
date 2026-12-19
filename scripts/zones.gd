extends Area2D
class_name Zone
## Görünmez alan: kontrol noktası ya da bölüm çıkışı.

@export_enum("Kontrol Noktasi", "Cikis") var kind := 0
@export var size := Vector2(60, 80)
## Çıkış: doluysa oyuncu bu x'teki ışık sütununda yükselir, sonra bu sahneye geçilir.
@export_file("*.tscn") var next_scene := ""
@export var beam_path: NodePath
@export var transition_time := 3.6
## Kapalıysa ışıkta yükselme yok: oyuncu düşerken kararır ve sonraki sahneye geçer (önsözün logarı).
@export var yukselerek := true
## Kontrol noktası hangi kuralda geçerli: önsözde Ak'ın lambası Katran için güvenli değildir.
@export_enum("Hep", "Ak", "Katran") var kural := 0

func _ready() -> void:
	collision_layer = 0
	collision_mask = 4
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = size
	cs.shape = r
	cs.position = Vector2(0, -size.y * 0.5)
	add_child(cs)
	body_entered.connect(_on_enter)
	z_index = -1

var _t := 0.0
var _aktif := 0.0      # 0..1 görünen parlaklık
var _yandi := -10.0    # etkinleştiği an (halka ve kıvılcım için)
var _pl: Creature
var _cikildi := false

## Kontrol noktası işareti: duvarda katran damlası. Etkin olan yavaşça nefes alır gibi parlar.
func _process(delta: float) -> void:
	if kind != 0:
		set_process(false)
		return
	_t += delta
	if _pl == null or not is_instance_valid(_pl):
		_pl = get_tree().get_first_node_in_group("player")
	var aktif := _pl != null and _pl.respawn_point.distance_to(global_position) < 4.0
	_aktif = move_toward(_aktif, 1.0 if aktif else 0.0, delta * (3.0 if aktif else 0.8))
	if Rect2(global_position - Vector2(80, 160), Vector2(160, 200)).intersects(Pal.view_rect(self)):
		queue_redraw()

func _draw() -> void:
	if kind != 0:
		return
	var c := Vector2(0, -64)
	# damla şekli
	var pts := PackedVector2Array()
	for i in 24:
		var a := TAU * float(i) / 24.0
		var r := 7.0
		var p := Vector2(sin(a) * r * (1.0 - 0.55 * maxf(0.0, -cos(a))), -cos(a) * r * 1.35)
		pts.append(c + p + Vector2(0, -1.5))
	var nefes := 0.5 + 0.5 * sin(_t * 2.2)
	if _aktif > 0.01:
		draw_circle(c, 22.0, Pal.g(1.0, 0.05 * _aktif * (0.6 + 0.4 * nefes)), true, -1.0, true)
		draw_colored_polygon(pts, Pal.g(0.6 + 0.9 * _aktif * (0.7 + 0.3 * nefes), 0.85))
	var kapali := pts.duplicate()
	kapali.append(pts[0])
	draw_polyline(kapali, Pal.g(0.3 + 0.6 * _aktif, 0.8), 1.2, true)
	# altında ince akıntı izi
	draw_line(c + Vector2(0, 9), c + Vector2(0, 9 + 10.0 + 6.0 * nefes * _aktif), Pal.g(0.2 + 0.5 * _aktif, 0.6), 1.0, true)
	# yeni etkinleşti: halkalar ve yükselen kıvılcımlar
	var d := _t - _yandi
	if d < 1.2:
		for k in 2:
			var u := clampf((d - k * 0.18) / 0.9, 0.0, 1.0)
			if u > 0.0:
				draw_arc(c, 8.0 + u * 46.0, 0.0, TAU, 32, Pal.g(1.3, 0.5 * (1.0 - u)), 1.5, true)
		for i in 8:
			var a := float(i) * 0.785 + 0.3
			var u := clampf(d / 1.2, 0.0, 1.0)
			var p := c + Vector2(cos(a) * 14.0 * (1.0 + u * 1.5), -u * (40.0 + 12.0 * sin(a * 3.0)))
			draw_circle(p, 1.6 * (1.0 - u), Pal.g(2.0, 1.0 - u), true, -1.0, true)

func _on_enter(b: Node) -> void:
	if not (b is Creature):
		return
	if kind == 0:
		if (kural == 1 and not Pal.ters) or (kural == 2 and Pal.ters):
			return
		if b.respawn_point.distance_to(global_position) > 4.0:
			Ses.cal("kontrol", global_position)
			_yandi = _t
		b.respawn_point = Vector2(global_position.x, global_position.y)
		Oyun.nokta_kaydet(b.respawn_point)
	elif b.finished or _cikildi:
		return   # çıkış bir kez tetiklenir
	elif next_scene == "" or not ResourceLoader.exists(next_scene):
		_cikildi = true
		b.finish()   # sonraki bölüm henüz yoksa bölüm sonu kartı
	elif not yukselerek:
		_cikildi = true
		b.kilitli = true
		Oyun.git(next_scene, 1.4)
	else:
		_cikildi = true
		var beam := get_node_or_null(beam_path)
		if beam and beam.has_method("hold_on"):
			beam.hold_on()
		b.ascend(beam.global_position.x if beam else global_position.x)
		# duraklatılınca sayaç da durur (false: duraklatmada işlemez)
		await get_tree().create_timer(transition_time, false).timeout
		if is_inside_tree():
			Oyun.git(next_scene, 0.8)
