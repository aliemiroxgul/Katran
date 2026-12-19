extends Node2D
class_name Storm
## Fırtına: şimşek (City.flash) çaktığında `area` içinde başının üstü açık olan yaratığı vurur.
##   KATI -> anında erir.   SIVI -> anında buharlaşır.   GAZ -> sayacı dolar.
## Yağmur altında (açıkta) kalan sıvı kurumaz: sıvılık sayacı dolu kalır, katılaşmaz.
## Üstü kapalılık, oyuncunun tepesinden `area` üst kenarına ışın atılarak bulunur (katman 1:
## sundurma, su deposu, pano...). Izgaralar (katman 2) korumaz.
## Uyarı (City.warn) sırasında açıktaki yaratığın çevresinde artan statik kıvılcımlar çizilir.
## Çakınca gökten yaratığa inen yıldırım (simsek.gd) görünür; siperdeyse yıldırım siperin üstüne düşer.

@export var area := Rect2(-40, -1400, 4000, 1600)
## Çakma bu parlaklığı geçince vurur.
@export_range(0.1, 1.0) var threshold := 0.55
@export var rain_keeps_liquid := true

const SURE := 0.75                    # yıldırımın görünme süresi
const TEKRAR := [0.0, 0.1, 0.24]      # aynı kanaldan yeniden çakmalar (sn)

var _last_strike := 0
var _player: Creature
var _exposed := false
var _t := 0.0
# görüntü: kendi rastgele üreteci var, oyunun akışını etkilemez
var _rng := RandomNumberGenerator.new()
var _isik: Node2D                     # toplamalı karışımlı katman
var _kollar: Array = []
var _uc := Vector2.ZERO               # çarptığı yer (dünya)
var _vt := 99.0                       # çarpmadan beri geçen süre
var _tekrar := 0
var _isabet := false                  # yaratığa mı çarptı
var _kiv: Array[Dictionary] = []
var _statik: Array = []
var _statik_t := 0.0
var _cizildi := false

func _ready() -> void:
	_last_strike = City.strike_id
	z_index = 3
	_rng.seed = 7
	_isik = Node2D.new()
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_isik.material = m
	_isik.z_index = 3
	add_child(_isik)
	_isik.draw.connect(_isik_ciz)

func _physics_process(_delta: float) -> void:
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player") as Creature
		if _player == null:
			return
	_exposed = _is_exposed()
	if _exposed and rain_keeps_liquid and _player.form == Creature.Form.LIQUID:
		_player.liquid_left = _player.liquid_duration
	if City.strike_id != _last_strike and City.flash > threshold:
		_last_strike = City.strike_id
		var vurdu := _exposed and not _player.ascending and not _player.finished
		_cak(vurdu)
		if vurdu:
			match _player.form:
				Creature.Form.SOLID: _player.melt_now()
				Creature.Form.LIQUID: _player.vaporize_now()
				Creature.Form.GAS: _player.gas_left = _player.gas_duration

func _is_exposed() -> bool:
	var p := _player.global_position + Vector2(0, -_player._shape.size.y)
	if not area.has_point(p):
		return false
	return _siper(p).is_empty()

## Başının üstündeki ilk örtü (yoksa boş).
func _siper(p: Vector2) -> Dictionary:
	var q := PhysicsRayQueryParameters2D.create(p + Vector2(0, -2), Vector2(p.x, area.position.y), 1)
	q.exclude = [_player.get_rid()]
	return get_world_2d().direct_space_state.intersect_ray(q)

# ------------------------------------------------------------------ görüntü

## Yıldırımı kurar: açıktaysa yaratığa, siperdeyse onu koruyan örtünün üstüne iner.
func _cak(vurdu: bool) -> void:
	var p := _player.global_position
	if not area.has_point(Vector2(p.x, p.y - 4.0)):
		return
	_isabet = vurdu
	if vurdu:
		# katı eriyip çöker, sıvı zemindedir: yere kadar iner. Gaz havadadır: gövdesine çarpar.
		_uc = p if _player.form != Creature.Form.GAS else p + Vector2(0, -_player._shape.size.y * 0.5)
	else:
		var tepe := Vector2(p.x, area.position.y)
		var q := PhysicsRayQueryParameters2D.create(tepe, p + Vector2(0, -4), 1)
		q.exclude = [_player.get_rid()]
		var h := get_world_2d().direct_space_state.intersect_ray(q)
		if h.is_empty():
			return
		_uc = h["position"]
	var ust := minf(Pal.view_rect(self).position.y - 60.0, _uc.y - 420.0)
	var bas := Vector2(_uc.x + _rng.randf_range(120.0, 260.0) * (1.0 if _rng.randf() < 0.5 else -1.0), ust)
	_kollar = Simsek.uret(_rng, bas, _uc, 8)
	if not vurdu or _player.form != Creature.Form.GAS:   # yüzey boyunca iki yana kaçan arklar
		for i in 5:
			var d := _rng.randf_range(45.0, 150.0) * (1.0 if i % 2 == 0 else -1.0)
			_kollar.append({"p": Simsek._kirik(_rng, _uc + Vector2(0, -2), _uc + Vector2(d, _rng.randf_range(-12.0, 0.0)), absf(d) * 0.12, 5), "w": _rng.randf_range(0.3, 0.5)})
	_vt = 0.0
	_tekrar = 0
	if vurdu and Pal.sarsinti_acik:
		Pal.darbe = 6.0
	for i in 34 if vurdu else 18:
		var a := _rng.randf_range(-PI * 0.95, -PI * 0.05)
		_kiv.append({"p": _uc + Vector2(_rng.randf_range(-6, 6), -3), "v": Vector2.from_angle(a) * _rng.randf_range(90, 430), "l": _rng.randf_range(0.5, 1.0)})

## Çarpma anından sonraki parlaklık: ani çakma, kısa yeniden çakmalar, sönen iz.
func _guc() -> float:
	if _vt > SURE:
		return 0.0
	if City.az_cakma:   # ışığa duyarlı oyuncular: titremeden, tek ve yumuşak
		return 0.55 * smoothstep(0.0, 0.08, _vt) * (1.0 - smoothstep(0.15, SURE, _vt))
	var g := 0.45 * exp(-_vt * 3.5)
	for i in TEKRAR.size():
		if _vt >= TEKRAR[i]:
			g = maxf(g, (1.0 - 0.14 * i) * exp(-(_vt - TEKRAR[i]) * 11.0))
	return g * (1.0 - smoothstep(SURE * 0.7, SURE, _vt))

func _process(delta: float) -> void:
	_t += delta
	var suruyor := _vt <= 1.4 or not _kiv.is_empty()
	_vt += delta
	if not City.az_cakma and _tekrar + 1 < TEKRAR.size() and _vt >= TEKRAR[_tekrar + 1]:
		_tekrar += 1
		Simsek.titret(_rng, _kollar, 1.3)
	for k in _kiv:
		k["v"] = k["v"] * (1.0 - 1.2 * delta) + Vector2(0, 760.0 * delta)
		k["p"] = k["p"] + k["v"] * delta
		k["l"] = k["l"] - delta * 1.25
	if not _kiv.is_empty():
		_kiv = _kiv.filter(func(k): return k["l"] > 0.0)
	var uyari := _player != null and _exposed and City.warn > 0.0
	_statik_t -= delta
	if _statik_t <= 0.0:
		_statik_t = 0.045 if not City.az_cakma else 0.16
		_statik.clear()
		if _player != null and is_instance_valid(_player):
			if uyari:
				_statik_kur(City.warn, 3 + int(5.0 * City.warn))
			elif _isabet and _vt < 0.9:
				_statik_kur(1.0 - _vt / 0.9, 7)
	if uyari or suruyor or _cizildi:   # bitince bir kez daha: ekranda iz kalmasın
		_cizildi = uyari or suruyor
		_isik.queue_redraw()

## Gövdenin çevresinde dolaşan kısa arklar (gövdeye göre yerel).
func _statik_kur(g: float, adet: int) -> void:
	var b := _player._shape.size
	var m := Vector2(0, -b.y * 0.5)
	var r := Vector2(maxf(b.x * 0.5, 14.0) + 7.0, maxf(b.y * 0.5, 9.0) + 5.0)
	for i in adet:
		var a := _rng.randf_range(0.0, TAU)
		var a2 := a + _rng.randf_range(0.5, 1.2) * (1.0 if _rng.randf() < 0.5 else -1.0)
		var p0 := m + Vector2.from_angle(a) * r
		_statik.append({"p": Simsek._kirik(_rng, p0, m + Vector2.from_angle(a2) * r * _rng.randf_range(0.9, 1.35), 7.0, 3), "w": 0.45 + 0.3 * g})
	# tepeden göğe uzanan ince öncü: yıldırımın nereye ineceğini söyler
	if City.warn > 0.0:
		var boy := _rng.randf_range(24.0, 46.0) + 60.0 * g * g
		var t0 := Vector2(_rng.randf_range(-5, 5), -b.y - 2.0)
		_statik.append({"p": Simsek._kirik(_rng, t0, t0 + Vector2(_rng.randf_range(-16, 16), -boy), 8.0, 4), "w": 0.5})

func _isik_ciz() -> void:
	if not _statik.is_empty() and _player != null and is_instance_valid(_player):
		var g := maxf(City.warn, clampf(1.0 - _vt / 0.9, 0.0, 1.0) if _isabet else 0.0)
		_isik.draw_set_transform(to_local(_player.global_position))
		Simsek.ciz(_isik, _statik, (0.3 + 0.7 * g) * (0.5 if City.az_cakma else 1.0), 2.6)
		Simsek.isik(_isik, Vector2(0, -_player._shape.size.y * 0.5), Vector2(70, 60), Pal.g(1.0, 0.08 * g))
		_isik.draw_set_transform(Vector2.ZERO)
	var g := _guc()
	if g > 0.01:
		_isik.draw_set_transform(-global_position)
		Simsek.ciz(_isik, _kollar, g, 6.0)
		# çarpma noktası: yerde yayılan ışık + parlak çekirdek
		Simsek.isik(_isik, _uc + Vector2(0, -4), Vector2(330, 90), Pal.g(1.0, 0.22 * g))
		Simsek.isik(_isik, _uc + Vector2(0, -8), Vector2(60, 46), Pal.g(1.4, 0.5 * g))
		_isik.draw_set_transform(Vector2.ZERO)
	for k in _kiv:
		var p := to_local(k["p"])
		_isik.draw_line(p, p - (k["v"] as Vector2) * 0.045, Pal.g(2.2, minf(1.0, k["l"] * 1.5)), 1.1, true)
