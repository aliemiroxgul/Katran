@tool
extends Node2D
class_name IncePres
## İnce pres: sudan yükselen dar hidrolik piston. Başı üstüne basılabilen ince bir plakadır; döngüyle
## suya batar ve çıkar. Batmadan hemen önce başındaki ışık yanıp söner. Parkur (ParkurSayac) süre
## bitince hepsini suya gömer. Düğüm konumu = yukarıdayken plakanın üst yüzü.

@export var width := 40.0:
	set(v):
		width = v
		_sync()
## En aşağıda plakanın üst yüzü (yerel y): suyun altında kalmalı.
@export var low_y := 170.0
## Yukarıda bekleme, iniş, aşağıda bekleme, çıkış (sn).
@export var wait_up := 1.3
@export var down_time := 0.45
@export var hold := 0.7
@export var up_time := 0.65
## Döngü kaydırma (sn): sırayla batsınlar diye.
@export var phase := 0.0
## Pistonun suyun altındaki dibi (yerel y; yalnız çizim).
@export var dip := 420.0

const HEAD_H := 14.0
const UYARI := 0.45

var _head: AnimatableBody2D
var _col: CollisionShape2D
var _y := 0.0
var _t := 0.0
var _gomulu := false       # süre bitti: suyun altında kal
var _damla: Array = []     # sudan çıkarken başından süzülen damlalar

func _ready() -> void:
	_head = AnimatableBody2D.new()
	_head.collision_layer = 1
	_head.collision_mask = 0
	_head.sync_to_physics = true
	_col = CollisionShape2D.new()
	_col.shape = RectangleShape2D.new()
	_col.one_way_collision = true   # alttan zıplayınca kafa çarpmasın
	_head.add_child(_col)
	add_child(_head)
	_t = phase
	_sync()

func _sync() -> void:
	if _col:
		(_col.shape as RectangleShape2D).size = Vector2(width, HEAD_H)
		_head.position = Vector2(0, _y + HEAD_H * 0.5)
	queue_redraw()

func _total() -> float:
	return wait_up + down_time + hold + up_time

func _konum(t: float) -> float:
	var c := fmod(t, _total())
	if c < wait_up:
		return 0.0
	c -= wait_up
	if c < down_time:
		var k := c / down_time
		return lerpf(0.0, low_y, k * k)
	c -= down_time
	if c < hold:
		return low_y
	c -= hold
	return lerpf(low_y, 0.0, smoothstep(0.0, 1.0, c / up_time))

## Batmaya ne kadar kaldı (yalnız yukarıda beklerken anlamlı).
func _batmaya() -> float:
	var c := fmod(_t, _total())
	return wait_up - c if c < wait_up else 99.0

func gom() -> void:
	_gomulu = true

func sifirla() -> void:
	_gomulu = false

func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		_y = 0.0
		_sync()
		return
	_t += delta
	var once := _y
	var hedef := _konum(_t)
	if _gomulu:
		hedef = move_toward(_y, low_y + 40.0, delta * 600.0)
	_y = hedef
	# sudan çıkarken başından su süzülür
	if _y < once - 0.5 and _y > 20.0 and randf() < 0.6:
		_damla.append([Vector2(randf_range(-width * 0.5, width * 0.5), _y + HEAD_H), randf_range(30, 60), 0.0])
	for d in _damla:
		d[2] += delta
		d[1] += 900.0 * delta
		d[0].y += d[1] * delta
	_damla = _damla.filter(func(d): return d[2] < 0.6)
	_sync()

func _draw() -> void:
	var hw := width * 0.5
	var y := _y
	# mil: plakanın altından suyun içine
	if not Pal.kare(self, "kare/ince_pres_mil", Rect2(-6, y + HEAD_H, 12, dip - y - HEAD_H)):
		draw_rect(Rect2(-5, y + HEAD_H, 10, dip - y - HEAD_H), Pal.g(0.32))
		draw_line(Vector2(-2.5, y + HEAD_H), Vector2(-2.5, dip), Pal.g(0.7), 1.0)
		draw_line(Vector2(4, y + HEAD_H), Vector2(4, dip), Pal.g(0.15), 1.0)
	# boyun bileziği
	draw_rect(Rect2(-9, y + HEAD_H, 18, 6), Pal.g(0.18))
	# plaka
	var r := Rect2(-hw, y, width, HEAD_H)
	if not Pal.kare(self, "kare/ince_pres_kafa", r.grow(1.5)):
		draw_rect(r.grow(1.5), Pal.g(0.03))
		draw_rect(r, Pal.g(0.16))
		draw_rect(Rect2(-hw, y, width, 3), Pal.g(0.4))
		Ciz.cerceve(self, r, Pal.g(0.45), 1.0)
		Ciz.daire(self, Vector2(-hw + 4, y + 8), 1.2, Pal.g(0.5))
		Ciz.daire(self, Vector2(hw - 4, y + 8), 1.2, Pal.g(0.5))
	# uyarı ışığı: batmadan önce hızla yanıp söner
	var kal := _batmaya()
	var isik := 0.25
	if _gomulu or kal < UYARI:
		isik = 1.6 if fmod(_t, 0.12) < 0.06 else 0.3
	Ciz.daire(self, Vector2(0, y + 8), 2.2, Pal.g(isik))
	if isik > 1.0:
		Ciz.daire(self, Vector2(0, y + 8), 7.0, Pal.g(1.0, 0.18))
	for d in _damla:
		draw_line(d[0], d[0] + Vector2(0, 4), Pal.g(0.8, 0.7 * (1.0 - d[2] / 0.6)), 1.0)
