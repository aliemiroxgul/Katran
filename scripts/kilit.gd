@tool
extends Node2D
class_name Kilit
## Kapının yanındaki döküm kilidi: anahtar biçimli Katran değince kapıyı açar.
## Düğüm konumu = kilit plakasının ortası.

@export var kapi_path: NodePath

var _t := 0.0
var _acik := false
var _ac_t := -10.0
var _pl: Creature
var _ipucu := false

func _ready() -> void:
	z_index = 1

func _physics_process(delta: float) -> void:
	_t += delta
	if Engine.is_editor_hint():
		queue_redraw()
		return
	if _pl == null or not is_instance_valid(_pl):
		_pl = get_tree().get_first_node_in_group("player")
	if not _acik and _pl:
		var d := _pl.global_position + Vector2(0, -24) - global_position
		if absf(d.x) < 54.0 and absf(d.y) < 50.0:
			var a := AnahtarIz.bul(_pl)
			if a:
				a.kullan()
				_acik = true
				_ac_t = _t
				Ses.cal("salter", global_position, 2.0)
				Ses.cal("kontrol", global_position)
				Pal.add_shake(1.5)
				var k := get_node_or_null(kapi_path)
				if k and k.has_method("open"):
					k.open()
			elif not _ipucu:
				_ipucu = true
				Oyun.ogret_uyar("kilit", "Kilitli · anahtar kalıbında dökül", 2.4, "KİLİTLİ")
		elif absf(d.x) > 200.0:
			_ipucu = false   # uzaklaşınca ipucu yeniden gösterilebilir
	if Rect2(global_position - Vector2(60, 60), Vector2(120, 120)).intersects(Pal.view_rect(self)):
		queue_redraw()

func _draw() -> void:
	var cizim := Pal.kare(self, "kare/kilit", Rect2(-18, -30, 36, 60))
	if not cizim:
		draw_rect(Rect2(-18, -30, 36, 60), Pal.g(0.1))
		draw_rect(Rect2(-18, -30, 36, 60), Pal.g(0.4), false, 2.0)
		for p in [Vector2(-12, -24), Vector2(12, -24), Vector2(-12, 24), Vector2(12, 24)]:
			Ciz.daire(self, p, 2.0, Pal.g(0.35))
	var k := clampf((_t - _ac_t) / 0.6, 0.0, 1.0)
	var g := 0.4 + 0.5 * (0.5 + 0.5 * sin(_t * 3.0)) if not _acik else 0.2 + 1.8 * (1.0 - k)
	# anahtar deliği
	if not cizim:
		Ciz.daire(self, Vector2(0, -4), 6.0, Pal.g(0.02))
		draw_colored_polygon(PackedVector2Array([Vector2(-3, -2), Vector2(3, -2), Vector2(5, 14), Vector2(-5, 14)]), Pal.g(0.02))
	Ciz.yay(self, Vector2(0, -4), 8.0, 0.0, TAU, 14, Pal.g(g), 1.2)
	if _acik:
		draw_set_transform(Vector2(0, -4), k * PI * 0.5, Vector2.ONE)
		draw_rect(Rect2(-2, -4, 4, 14), Pal.g(0.03))
		draw_set_transform(Vector2.ZERO)
