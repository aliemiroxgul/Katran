@tool
extends Node2D
class_name Crusher
## Hidrolik pres. Tavana asılır (düğüm konumu = tavandaki bağlantı noktası), döngüyle iner.
## Katı beden altında kalırsa ezilmez, sıvıya döner; en alt konumda tabanla arasında
## sıvının sığacağı kadar boşluk kalır. Sıvı beden altından akıp geçebilir.

## Kafa genişliği.
@export var width := 76.0:
	set(v):
		width = v
		_sync()
## Dinlenirken kafanın alt kenarı (yerel y).
@export var rest_bottom := 250.0:
	set(v):
		rest_bottom = v
		_sync()
## En altta kafanın alt kenarı (yerel y). Zemin - 16 gibi: sıvı (12) sığar, katı (50) sığmaz.
@export var low_bottom := 424.0
@export var wait_up := 1.5
@export var down_time := 0.16
@export var hold := 0.55
@export var up_time := 0.9
## Döngü kaydırma (sn): yan yana preslerin sırayla inmesi için.
@export var phase := 0.0

const HEAD_H := 34.0
## Sesler (sanat/ses/). Dosya yoksa sessiz geçer.
const SFX_SLAM := ["res://sanat/ses/pres_carpma_0.ogg"]
const SFX_SQUISH := ["res://sanat/ses/ezilme_0.ogg", "res://sanat/ses/ezilme_1.ogg", "res://sanat/ses/ezilme_2.ogg"]

var _head: AnimatableBody2D
var _col: CollisionShape2D
var _bottom := 0.0
var _t := 0.0
var _slam := 0.0
var _dust: Array[Dictionary] = []
var _slam_sfx: AudioStreamPlayer2D
var _squish_sfx: AudioStreamPlayer2D

func _ready() -> void:
	_head = AnimatableBody2D.new()
	_head.collision_layer = 1
	_head.collision_mask = 0
	_head.sync_to_physics = true
	_col = CollisionShape2D.new()
	_col.shape = RectangleShape2D.new()
	_head.add_child(_col)
	add_child(_head)
	_bottom = rest_bottom
	_t = phase
	_sync()
	if not Engine.is_editor_hint():
		_slam_sfx = _make_player(SFX_SLAM, -4.0)
		_squish_sfx = _make_player(SFX_SQUISH, 0.0)

func _make_player(paths: Array, db: float) -> AudioStreamPlayer2D:
	var rnd := AudioStreamRandomizer.new()
	rnd.random_pitch = 1.08
	rnd.random_volume_offset_db = 1.5
	for path in paths:
		if ResourceLoader.exists(path):
			rnd.add_stream(-1, load(path))
	if rnd.streams_count == 0:
		return null
	var a := AudioStreamPlayer2D.new()
	a.stream = rnd
	a.volume_db = db
	a.max_distance = 1400.0
	a.max_polyphony = 2
	add_child(a)
	return a

func _sfx(a: AudioStreamPlayer2D, at_local: Vector2) -> void:
	if a:
		a.position = at_local
		a.play()

func _sync() -> void:
	if _col:
		(_col.shape as RectangleShape2D).size = Vector2(width, HEAD_H)
		_head.position = Vector2(0, _bottom - HEAD_H * 0.5)
	queue_redraw()

func _cycle_bottom(t: float) -> float:
	var total := wait_up + down_time + hold + up_time
	var c := fmod(t, total)
	if c < wait_up:
		return rest_bottom
	c -= wait_up
	if c < down_time:
		var k := c / down_time
		return lerpf(rest_bottom, low_bottom, k * k)          # hızlanarak düşer
	c -= down_time
	if c < hold:
		return low_bottom
	c -= hold
	return lerpf(low_bottom, rest_bottom, smoothstep(0.0, 1.0, c / up_time))

func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		_bottom = rest_bottom
		_sync()
		return
	_t += delta
	var prev := _bottom
	var next := _cycle_bottom(_t)
	if next > prev:
		_squash_check(next + 6.0)
	_bottom = next
	_head.position = Vector2(0, _bottom - HEAD_H * 0.5)
	if prev < low_bottom - 0.5 and _bottom >= low_bottom - 0.5:
		_on_slam()
	_slam = maxf(0.0, _slam - delta * 3.0)
	for d in _dust:
		d["p"] = d["p"] + d["v"] * delta
		d["v"] = d["v"] * (1.0 - 3.0 * delta)
		d["life"] = d["life"] - delta * 1.4
	_dust = _dust.filter(func(d): return d["life"] > 0.0)
	queue_redraw()

func _squash_check(bottom_y: float) -> void:
	# kafa bu karede katı bedenin tepesine varacaksa, değmeden önce erit
	for p in get_tree().get_nodes_in_group("player"):
		if p.form != Creature.Form.SOLID:
			continue
		var lp: Vector2 = to_local(p.global_position)
		var half: float = width * 0.5 + p.SOLID_SIZE.x * 0.5 - 2.0
		if absf(lp.x) < half and bottom_y > lp.y - p.SOLID_SIZE.y and _bottom < lp.y - 4.0:
			p.melt_now()
			_sfx(_squish_sfx, lp)

func _on_slam() -> void:
	_slam = 1.0
	_sfx(_slam_sfx, Vector2(0, low_bottom))
	for i in 14:
		var side := -1.0 if i % 2 == 0 else 1.0
		_dust.append({"p": Vector2(side * width * 0.5, low_bottom + 12.0), "v": Vector2(side * randf_range(40, 150), randf_range(-60, -10)), "life": 1.0, "r": randf_range(2, 5)})

func _draw() -> void:
	var b := _bottom
	var top := b - HEAD_H
	# tavan plakası
	draw_rect(Rect2(-width * 0.32, -4, width * 0.64, 8), Pal.g(0.14))
	draw_line(Vector2(-width * 0.32, 4), Vector2(width * 0.32, 4), Pal.g(0.4, 0.6), 1.0)
	# piston mili
	var rod := Pal.tex("kare/pres_mil")
	var rw := 14.0
	if rod:
		var s := rw / rod.get_size().x
		var seg := (rod.get_size().y - 16.0) * s
		var y := 4.0
		while y < top:
			var h := minf(seg, top - y)
			draw_texture_rect_region(rod, Rect2(-rw * 0.5, y, rw, h), Rect2(0, 8, rod.get_size().x, h / s), Pal.g(0.8))
			y += seg
	else:
		draw_rect(Rect2(-rw * 0.5, 4, rw, top - 4), Pal.g(0.3))
		draw_line(Vector2(-2, 4), Vector2(-2, top), Pal.g(0.7, 0.4), 1.0)
	# kafa
	var head := Pal.tex("kare/pres_kafa")
	if head:
		# sprite: üst %27'si mil yuvası, altı çarpışan blok
		var hh := (HEAD_H + 4.0) / 0.73
		var hw := hh * head.get_size().x / head.get_size().y
		draw_texture_rect(head, Rect2(-hw * 0.5, b + 2.0 - hh, hw, hh), false, Pal.g(0.8))
	else:
		draw_rect(Rect2(-width * 0.5, top, width, HEAD_H), Pal.g(0.16))
		draw_line(Vector2(-width * 0.5, b), Vector2(width * 0.5, b), Pal.g(0.5), 2.0)
	# uyarı: inmeden hemen önce alt kenarda yanıp sönen ince çizgi
	var total := wait_up + down_time + hold + up_time
	var c := fmod(_t, total)
	if not Engine.is_editor_hint() and c > wait_up - 0.45 and c < wait_up:
		var blink := 0.5 + 0.5 * sin(_t * 40.0)
		draw_line(Vector2(-width * 0.45, b + 1.0), Vector2(width * 0.45, b + 1.0), Pal.g(Pal.NEON, 0.35 + 0.5 * blink), 1.5)
	# toz ve sıçrayan katran
	for d in _dust:
		draw_circle(d["p"], d["r"] * (1.6 - d["life"] * 0.6), Pal.g(0.55, 0.12 * d["life"]), true, -1.0, true)
	if _slam > 0.0:
		draw_line(Vector2(-width * 0.6, low_bottom + 15.0), Vector2(width * 0.6, low_bottom + 15.0), Pal.g(0.9, 0.3 * _slam), 2.0)
