extends Node2D
## Düşman boya topu: Ak (renkli) ve finaldeki ampul güveleri (renksiz) Katran'a atar.
##
## Yay çizerek atıldığı andaki yere düşer; düşeceği yer önceden işaretlenir, yürüyerek ya da zıplayarak
## kaçılır. Kasa ve platformlar topu keser. İsabet Katran'ı `isi` kadar ısıtır ve iter; ısı dolarsa erir.
## Sıvı / gaz Katran'a işlemez. İki isabet arasında kısa bir dokunulmazlık vardır.
##
## Kullanım: at(ebeveyn, bas, hedef, sure, renk, isi, yaricap)

const ITME := 260.0
const DOKUNULMAZ := 54      # fizik karesi (~0,9 sn)

static var _son_isabet := -1000

var v := Vector2.ZERO
var renk := Color.WHITE
var isi := 0.5
var yaricap := 14.0
## İsabet edince (Katran'a) ve yere düşünce çağrılır: (nokta: Vector2, isabet: bool)
var bitince := Callable()

var _inis := Vector2.ZERO      # tehlikeli alanın ortası, zeminde (dünya)
var _yari := 30.0              # tehlikeli alanın yarı genişliği: top eğik gelir, gövde boyunca yol alır
var _t := 0.0
var _sure := 1.0
var _iz := PackedVector2Array()
var _patladi := -1.0
var _parca: Array = []         # {p, v, l}
var _normal := Vector2.UP
var _pl: Creature

static func at(ebeveyn: Node, bas: Vector2, hedef: Vector2, sure: float, r: Color, isi_ := 0.5, yaricap_ := 14.0) -> Node2D:
	var t = load("res://scripts/ak_top.gd").new()
	t.renk = r
	t.isi = isi_
	t.yaricap = yaricap_
	t.v = BoyaAtici.yay_hizi(bas, hedef, sure)
	t._sure = sure
	ebeveyn.add_child(t)
	t.global_position = bas
	t._inis_bul()
	return t

func _ready() -> void:
	add_to_group("ak_top")
	z_index = 5
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF

## Yolu önceden yürüyüp düşeceği noktayı bulur (işaret için).
func _inis_bul() -> void:
	var uzay := get_world_2d().direct_space_state
	var p := global_position
	var hiz := v
	_inis = p
	for i in 90:
		var d := 1.0 / 30.0
		var n := p + hiz * d + 0.5 * Vector2(0, BoyaAtici.G) * d * d
		hiz.y += BoyaAtici.G * d
		var h := uzay.intersect_ray(PhysicsRayQueryParameters2D.create(p, n, 1))
		if h:
			var kayma := clampf(-hiz.x / maxf(hiz.y, 1.0) * Creature.SOLID_SIZE.y, -90.0, 90.0)
			_inis = h["position"] + Vector2(kayma * 0.5, 0)
			_yari = absf(kayma) * 0.5 + yaricap * 0.5 + Creature.SOLID_SIZE.x * 0.5
			_sure = i * d
			return
		p = n
	_inis = p

func _physics_process(delta: float) -> void:
	_t += delta
	queue_redraw()
	if _patladi >= 0.0:
		_patladi += delta
		for s in _parca:
			s["v"] = s["v"] + Vector2(0, 900.0 * delta)
			s["p"] = s["p"] + s["v"] * delta
			s["l"] -= delta
		if _patladi > 1.2:
			queue_free()
		return
	var once := global_position
	var yeni := once + v * delta + 0.5 * Vector2(0, BoyaAtici.G) * delta * delta
	v.y += BoyaAtici.G * delta
	var h := get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(once, yeni, 1))
	if h:
		yeni = h["position"]
	_iz.append(once)
	if _iz.size() > 9:
		_iz.remove_at(0)
	global_position = yeni
	if _degdi(once.lerp(yeni, 0.5)) or _degdi(yeni):
		_isabet()
	elif h or _t > 4.0:
		_normal = h["normal"] if h else Vector2.UP
		_patla(false)

func _degdi(p: Vector2) -> bool:
	if _pl == null or not is_instance_valid(_pl):
		_pl = get_tree().get_first_node_in_group("player")
	if _pl == null or _pl.form != Creature.Form.SOLID or _pl.finished or _pl.kilitli or _pl.in_pipe:
		return false
	# cömert çarpışma: topun yalnız göbeği sayılır, sıyıran top can yakmaz
	var b := Creature.SOLID_SIZE
	return Rect2(_pl.global_position - Vector2(b.x * 0.5, b.y), b).grow(yaricap * 0.5).has_point(p)

func _isabet() -> void:
	var simdi := Engine.get_physics_frames()
	if simdi - _son_isabet > DOKUNULMAZ:
		_son_isabet = simdi
		_pl.velocity.x = signf(v.x if absf(v.x) > 1.0 else -_pl.facing) * ITME
		_pl.heat = minf(1.0, _pl.heat + isi)
		_pl.top_izi = 5.0
		Pal.add_shake(2.0)
		if _pl.heat >= 1.0:
			_pl.melt_now()
	_patla(true)

func _patla(isabet: bool) -> void:
	_patladi = 0.0
	for i in 14:
		var a := randf() * TAU
		_parca.append({"p": Vector2.ZERO, "v": Vector2(cos(a), sin(a) - 0.6) * randf_range(90, 300), "l": randf_range(0.3, 0.7)})
	Ses.cal("damla", global_position, 14.0, 0.2)
	if bitince.is_valid():
		bitince.call(global_position, isabet)

func _draw() -> void:
	if _patladi >= 0.0:
		var a := clampf(1.0 - _patladi / 1.2, 0.0, 1.0)
		draw_set_transform(Vector2.ZERO, _normal.angle() + PI * 0.5, Vector2(1.0, 0.28))
		Ciz.daire(self, Vector2.ZERO, yaricap * (1.4 + minf(_patladi * 4.0, 0.6)), Color(renk * 0.7, 0.6 * a))
		draw_set_transform(Vector2.ZERO)
		for s in _parca:
			if s["l"] > 0.0:
				Ciz.daire(self, s["p"], 3.2 * clampf(s["l"] * 2.0, 0.2, 1.0), Color(renk, clampf(s["l"] * 2.5, 0.0, 1.0)))
		return
	# düşeceği yer: iniş yaklaştıkça daralıp parlayan halka
	var u := clampf(_t / maxf(_sure, 0.01), 0.0, 1.0)
	draw_set_transform(to_local(_inis), 0.0, Vector2(1.0, 0.25))
	Ciz.daire(self, Vector2.ZERO, _yari, Color(0, 0, 0, 0.35))
	Ciz.daire(self, Vector2.ZERO, _yari * u, Color(renk, 0.25))
	Ciz.yay(self, Vector2.ZERO, _yari, 0.0, TAU, 32, Color(renk.lightened(0.5) if renk.r == renk.g else renk, 0.6 + 0.4 * u), 4.0)
	draw_set_transform(Vector2.ZERO)
	for i in _iz.size():
		var k := float(i + 1) / _iz.size()
		Ciz.daire(self, to_local(_iz[i]), yaricap * (0.25 + 0.55 * k), Color(renk * 0.7, 0.08 + 0.25 * k))
	# kalın siyah kontur + beyaz halka: toplanan damlalardan ayrılsın
	Ciz.daire(self, Vector2.ZERO, yaricap + 4.0, Color(0, 0, 0, 0.9))
	Ciz.daire(self, Vector2.ZERO, yaricap + 1.5, Pal.g(1.1))
	Ciz.daire(self, Vector2.ZERO, yaricap - 1.0, Color(renk * 0.75, 1.0))
	Ciz.daire(self, Vector2(-0.3, -0.35) * yaricap, yaricap * 0.28, Color(1, 1, 1, 0.75))
