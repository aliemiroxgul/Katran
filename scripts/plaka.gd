extends Node2D
class_name Plaka
## Ağırlık plakası: üstünde yeterli KATI ağırlık varken devrededir (Katran 1, parça 1, sandık 2).

@export var gen := 64.0
@export var gerek := 1

var _on := false
var _v := 0.0
var _a := 0

func _ready() -> void:
	z_index = 0

func devrede() -> bool:
	return _on

func _physics_process(delta: float) -> void:
	_a = Devre.agirlik(self, Rect2(global_position + Vector2(-gen * 0.5 + 4.0, -14.0 if gerek < 2 else -100.0), Vector2(gen - 8.0, 12.0 if gerek < 2 else 98.0)))
	var o := _a >= gerek
	if o != _on:
		_on = o
		Ses.cal("kol", global_position, -4.0 if o else -9.0)
	var h := clampf(float(_a) / gerek, 0.0, 1.0)
	if absf(_v - h) > 0.002:
		_v = move_toward(_v, h, delta * 9.0)
		queue_redraw()

func _draw() -> void:
	var y := -7.0 + 5.0 * _v
	draw_rect(Rect2(-gen * 0.5 - 4, -3, gen + 8, 4), Pal.g(0.22))
	Mak.celik(self, Rect2(-gen * 0.5, y, gen, 7), 2.4, false)
	draw_line(Vector2(-gen * 0.42, y + 1), Vector2(gen * 0.42, y + 1), Pal.g(1.8 if _on else 0.95), 2.5)
	for i in gerek:   # kaç ağırlık istediğini gösteren çentikler
		var x := (i - (gerek - 1) * 0.5) * 12.0
		Ciz.daire(self, Vector2(x, 9), 3.4, Pal.g(1.8 if _a > i else 0.45))
