extends Node2D
class_name Dokum
## Kütük kalıbı: içine bırakılan KATI parçayı döker, yerine kalıcı bir çelik kütük bırakır (ağırlık 2,
## ışıkta erimez, itilir). Parça hakkı geri gelir. Düğüm konumu = kalıbın zemini.

@export var adet := 1
const GEN := 60.0
const YUK := 96.0

var kalan := 0
var _k := 0.0        # 0 açık .. 1 basılı
var _is := -1.0
var _t := 0.0
var _pl: Creature
var _kutuk: Array = []
var _parla := 0.0

func _ready() -> void:
	add_to_group("bulmaca")
	kalan = adet
	z_index = 3

func sifirla() -> void:
	for s in _kutuk:
		if is_instance_valid(s):
			s.queue_free()
	_kutuk.clear()
	kalan = adet
	_is = -1.0
	_k = 0.0

func _parca() -> Parca:
	for p in get_tree().get_nodes_in_group("parcalar"):
		var d: Vector2 = p.global_position - global_position
		if p.kati and absf(d.x) < 24.0 and absf(d.y) < 12.0 and not p.is_queued_for_deletion():
			return p
	return null

func _physics_process(delta: float) -> void:
	_t += delta
	_parla = maxf(0.0, _parla - delta * 0.7)
	_pl = Mak.oyuncu(self, _pl)
	if _pl and _is < 0.0 and kalan > 0:
		var p := _parca()
		var bos := not Mak.govde(_pl).intersects(Rect2(global_position + Vector2(-GEN * 0.5, -YUK), Vector2(GEN, YUK)))
		if p and bos:
			_is = 0.0
			Ses.cal("salter", global_position)
	if _is >= 0.0:
		_is += delta
		_k = smoothstep(0.0, 0.5, _is) if _is < 1.6 else 1.0 - smoothstep(1.6, 2.2, _is)
		if _is >= 0.5 and _is - delta < 0.5:
			var p := _parca()
			if p == null:
				_is = 1.6   # parça geri çağrıldı: boşa bastı
			else:
				_pl.parcalar.erase(p)
				p.queue_free()
				kalan -= 1
				var s := Sandik.new()
				s.metal = true
				s.size = Vector2(44, 40)
				s.position = position
				get_parent().add_child(s)
				_kutuk.append(s)
				_parla = 1.0
				Pal.add_shake(3.0)
				Ses.cal("pres", global_position)
		if _is > 2.2:
			_is = -1.0
			_k = 0.0
	queue_redraw()

func _draw() -> void:
	var w := GEN * 0.5
	for s in [-1.0, 1.0]:   # sütunlar
		var x: float = s * (w + 8.0)
		draw_rect(Rect2(x - 5, -YUK - 26, 10, YUK + 26), Pal.g(0.22))
		draw_line(Vector2(x - 5 * s, -YUK - 26), Vector2(x - 5 * s, 0), Pal.g(0.7), 1.5)
	Mak.celik(self, Rect2(-w - 18, -YUK - 40, GEN + 36, 20), 2.3)
	var y := -YUK - 20 + _k * (YUK - 46.0)
	draw_rect(Rect2(-8, -YUK - 20, 16, y + YUK + 20), Pal.g(0.5))
	Mak.celik(self, Rect2(-w + 2, y, GEN - 4, 24), 2.0)
	draw_line(Vector2(-w - 13, -2), Vector2(w + 13, -2), Pal.g(1.0), 3.0)
	for i in adet:   # kalan döküm hakkı
		Ciz.daire(self, Vector2((i - (adet - 1) * 0.5) * 15.0, -YUK - 30), 4.6, Pal.g(1.7 if i < kalan else 0.12))
	if kalan > 0 and _is < 0.0:   # buraya parça konur
		var n := 0.5 + 0.3 * sin(_t * 3.0)
		Ciz.cerceve(self, Rect2(-17, -44, 34, 42), Pal.g(1.0, n), 1.5)
	if _parla > 0.0:
		Ciz.daire(self, Vector2(0, -22), 60.0, Pal.g(1.6, 0.35 * _parla))
