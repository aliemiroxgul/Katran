extends Node2D
class_name Yuva
## Sigorta yuvası: içinde sigorta varken devrededir. Sigorta sayısı sınırlıdır; E ile sökülür, elde taşınır,
## başka yuvaya takılır. Eriyen Katran sigortayı düşürür (sigorta_yer.gd).

@export var dolu := false

var _v := false
var _pl: Creature
var _yakin := false
var _ogret := false
var _t := 0.0
var _ark := 0.0

func _ready() -> void:
	add_to_group("bulmaca")
	_v = dolu

func devrede() -> bool:
	return _v

func sifirla() -> void:
	_v = dolu

func _physics_process(delta: float) -> void:
	_t += delta
	_ark = maxf(0.0, _ark - delta * 2.0)
	_pl = Mak.oyuncu(self, _pl)
	if _pl == null:
		return
	var d := _pl.global_position - global_position
	var y := absf(d.x) < 34.0 and absf(d.y) < 30.0
	if y and not _yakin:
		_ogret = Oyun.ogret_izin("yuva", Oyun.ogret_kaynak(self))
	_yakin = y
	if y and _pl.form == Creature.Form.SOLID and Oyun.tus("interact"):
		var el := SigortaYer.elde(self)
		if _v and el == null:
			_v = false
			_ark = 1.0
			var s := SigortaYer.new()
			s.tasinan = true
			get_parent().add_child(s)
			s.global_position = _pl.global_position
			_pl.play_pull()
			Ses.cal("salter", global_position)
		elif not _v and el:
			el.queue_free()
			el.remove_from_group("sigorta_el")
			_v = true
			_ark = 1.0
			_pl.play_pull()
			Ses.cal("kivilcim", global_position, 6.0)
			Ses.cal("kol", global_position)
	queue_redraw()

func _draw() -> void:
	Mak.celik(self, Rect2(-20, -66, 40, 66), 1.7)
	draw_rect(Rect2(-12, -58, 24, 42), Pal.g(0.02))
	draw_rect(Rect2(-12, -58, 24, 42), Pal.g(0.8), false, 1.6)
	for y in [-54.0, -24.0]:   # pabuçlar
		draw_rect(Rect2(-8, y, 16, 5), Pal.g(0.7))
	if _v:
		SigortaYer.ciz(self, Vector2(0, -37), 0.0, 1.0 + 0.25 * sin(_t * 9.0))
	else:
		draw_line(Vector2(0, -48), Vector2(0, -26), Pal.g(0.35, 0.5 + 0.4 * sin(_t * 3.0)), 1.4)
	Mak.lamba(self, Vector2(0, -8), 4.0, 1.0 if _v else 0.0)
	if _ark > 0.0:
		Mak.ark(self, Vector2(0, -56), Vector2(0, -18), 9.0 * _ark, Pal.g(2.0, _ark), 2.0)
	if _yakin and _ogret:
		var el := SigortaYer.elde(self)
		if _v and el == null:
			Mak.e_ipucu(self, Vector2(0, -84), "sigortayı sök")
		elif not _v and el:
			Mak.e_ipucu(self, Vector2(0, -84), "sigortayı tak")
