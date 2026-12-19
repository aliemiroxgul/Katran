@tool
extends Block
class_name Cokme
## Çöken zemin: üstüne basılınca çatırdar, titrer, kısa süre sonra kırılıp düşer.
## Bir süre sonra (oyuncu oradan çekildiyse) yerine yenisi gelir.

## Basıldıktan sonra çökmesine kalan süre.
@export var delay := 0.6
## Yeniden belirmesi (0: hiç gelmez).
@export var regrow := 6.0

enum { SAGLAM, CATLIYOR, DUSUYOR, YOK }
var _durum := SAGLAM
var _st := 0.0
var _dy := 0.0
var _vy := 0.0
var _rot := 0.0
var _toz: Array[Dictionary] = []
var _pl: Creature
var _orig := Vector2.ZERO

func _ready() -> void:
	super._ready()
	_orig = position

func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_st += delta
	match _durum:
		SAGLAM:
			if _ustunde():
				_durum = CATLIYOR
				_st = 0.0
				Ses.cal("catirti", global_position + size * 0.5)
		CATLIYOR:
			if _st > delay:
				_durum = DUSUYOR
				_st = 0.0
				_vy = 0.0
				_col.set_deferred("disabled", true)
				Ses.cal("cokme", global_position + size * 0.5)
				Pal.add_shake(5.0)
				for i in 18:
					_toz.append({"p": global_position + Vector2(randf() * size.x, randf_range(0, size.y)), "v": Vector2(randf_range(-60, 60), randf_range(-90, 10)), "l": 1.0, "r": randf_range(2, 5)})
		DUSUYOR:
			_vy += 1500.0 * delta
			_dy += _vy * delta
			_rot += delta * 0.6
			if _st > 1.6:
				_durum = YOK
				_st = 0.0
		YOK:
			if regrow > 0.0 and _st > regrow and not _ustunde_alan():
				_durum = SAGLAM
				queue_redraw()   # yeniden çizilmezse zemin var ama görünmez kalıyordu
				_dy = 0.0
				_rot = 0.0
				position = _orig
				rotation = 0.0
				_col.set_deferred("disabled", false)
	for t in _toz:
		t["v"] = t["v"] + Vector2(0, 220.0 * delta)
		t["p"] = t["p"] + t["v"] * delta
		t["l"] = t["l"] - delta * 0.9
	_toz = _toz.filter(func(t): return t["l"] > 0.0)
	match _durum:
		CATLIYOR:
			position = _orig + Vector2(sin(_st * 70.0), cos(_st * 55.0)) * 1.8 * (_st / delay)
		DUSUYOR:
			position = _orig + Vector2(0, _dy)
			rotation = _rot * (1.0 if int(_orig.x) % 2 == 0 else -1.0) * 0.35
	if _durum != SAGLAM or not _toz.is_empty():
		queue_redraw()

func _oyuncu() -> Creature:
	if _pl == null or not is_instance_valid(_pl):
		_pl = get_tree().get_first_node_in_group("player")
	return _pl

func _ustunde() -> bool:
	var p := _oyuncu()
	if p == null or not p.is_on_floor():
		return false
	var g := p.global_position
	return g.x > global_position.x - 12.0 and g.x < global_position.x + size.x + 12.0 and absf(g.y - global_position.y) < 6.0

func _ustunde_alan() -> bool:
	var p := _oyuncu()
	if p == null:
		return false
	var o: Vector2 = get_parent().global_transform * _orig
	return Rect2(o - Vector2(30, 70), size + Vector2(60, 70)).has_point(p.global_position)

func _draw() -> void:
	if _durum != YOK:
		super._draw()
		# çatlaklar
		if _durum == CATLIYOR or _durum == DUSUYOR:
			var k := clampf(_st / delay, 0.0, 1.0) if _durum == CATLIYOR else 1.0
			for i in 3:
				var x := size.x * (0.25 + 0.25 * i)
				var pts := PackedVector2Array([Vector2(x, 0), Vector2(x + 5, size.y * 0.4 * k), Vector2(x - 3, size.y * 0.8 * k), Vector2(x + 2, size.y * k)])
				draw_polyline(pts, Pal.g(0.02), 1.6, true)
	for t in _toz:
		draw_circle(to_local(t["p"]), t["r"] * (1.4 - t["l"] * 0.4), Pal.g(0.35, 0.35 * t["l"]), true, -1.0, false)
