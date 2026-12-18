extends Node2D
class_name Storm
## Fırtına: şimşek (City.flash) çaktığında `area` içinde başının üstü açık olan yaratığı vurur.
##   KATI -> anında erir.   SIVI -> anında buharlaşır.   GAZ -> sayacı dolar.
## Yağmur altında (açıkta) kalan sıvı kurumaz: sıvılık sayacı dolu kalır, katılaşmaz.
## Üstü kapalılık, oyuncunun tepesinden `area` üst kenarına ışın atılarak bulunur (katman 1:
## sundurma, su deposu, pano...). Izgaralar (katman 2) korumaz.
## Uyarı (City.warn) sırasında açıktaki yaratığın çevresinde ince bir titreşim çizilir.

@export var area := Rect2(-40, -1400, 4000, 1600)
## Çakma bu parlaklığı geçince vurur.
@export_range(0.1, 1.0) var threshold := 0.55
@export var rain_keeps_liquid := true

var _last_strike := 0
var _player: Creature
var _exposed := false
var _t := 0.0

func _ready() -> void:
	_last_strike = City.strike_id
	z_index = 3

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
		if _exposed and not _player.ascending and not _player.finished:
			match _player.form:
				Creature.Form.SOLID: _player.melt_now()
				Creature.Form.LIQUID: _player.vaporize_now()
				Creature.Form.GAS: _player.gas_left = _player.gas_duration

func _is_exposed() -> bool:
	var p := _player.global_position + Vector2(0, -_player._shape.size.y)
	if not area.has_point(p):
		return false
	var space := get_world_2d().direct_space_state
	var q := PhysicsRayQueryParameters2D.create(p + Vector2(0, -2), Vector2(p.x, area.position.y), 1)
	q.exclude = [_player.get_rid()]
	return space.intersect_ray(q).is_empty()

func _process(delta: float) -> void:
	_t += delta
	queue_redraw()

func _draw() -> void:
	# uyarı: açıktaysan gövdenin etrafında kıpırdayan statik kıvılcımlar
	if _player == null or not _exposed or City.warn <= 0.0:
		return
	var c := to_local(_player.global_position + Vector2(0, -_player._shape.size.y * 0.5))
	var w := City.warn
	for i in 5:
		var a := _t * 9.0 + i * TAU / 5.0
		var r := 26.0 + 6.0 * sin(_t * 23.0 + i)
		var p0 := c + Vector2.from_angle(a) * r
		var p1 := p0 + Vector2.from_angle(a + 1.9) * 7.0
		draw_line(p0, p1, Pal.g(1.5, 0.25 + 0.6 * w * absf(sin(_t * 31.0 + i))), 1.2, true)
