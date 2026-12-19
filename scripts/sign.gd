@tool
extends Node2D
class_name WorldSign
## Dünyaya yazılmış ipucu metni. Arka plan ne kadar parlak/sisli olursa olsun okunsun diye:
## yumuşak koyu zemin + koyu kontur + parlak yazı. `shade` yalnız parlaklığı biraz ayarlar (0.4..1).

@export_multiline var text := "...":
	set(v):
		text = v
		queue_redraw()
@export var font_size := 17:
	set(v):
		font_size = v
		queue_redraw()
@export_range(0.0, 1.0) var shade := 0.55
## Anlattığı mekanik. Bir mekanik en çok iki kez anlatılır (Oyun.ogret_izin); boşsa yazı hep görünür (çıkış, hedef).
@export var konu := ""
var _karar := false   # ekrana ilk girişte verilir
var _izin := false

func _ready() -> void:
	z_index = maxi(z_index, 7)   # sis, yağmur ve buharın üstünde kalsın
	add_to_group("ipucu_yazisi")   # duraklatma menüsü açıkken gizlenir (Oyun)

func _draw() -> void:
	var font: Font = ThemeDB.fallback_font if Engine.is_editor_hint() else Pal.font(600)
	var satirlar := text.split("\n")
	var boy := maxi(font_size, 18)
	var ara := boy * 1.35
	var gen := 0.0
	for line in satirlar:
		gen = maxf(gen, font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, boy).x)
	# koyu, kenarları yumuşak zemin
	var kutu := Rect2(-gen * 0.5 - 14, -boy - 6, gen + 28, ara * satirlar.size() + 8)
	for k in 3:
		var g := kutu.grow(k * 4.0)
		draw_rect(g, Color(0, 0, 0, 0.22 - k * 0.06))
	var parlak := Pal.g(1.05 + 0.35 * clampf((shade - 0.4) / 0.6, 0.0, 1.0))
	var y := 0.0
	for line in satirlar:
		var p := Vector2(-200, y)
		draw_string_outline(font, p, line, HORIZONTAL_ALIGNMENT_CENTER, 400, boy, 5, Color(0, 0, 0, 0.85))
		draw_string(font, p, line, HORIZONTAL_ALIGNMENT_CENTER, 400, boy, parlak)
		y += ara

## Final şalteri gibi oyuncunun kilitlendiği anlarda ipucu yazıları söner.
var _sil := 1.0
func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	var p := get_tree().get_first_node_in_group("player")
	var hedef := 0.0 if (p and p.get("kilitli")) else 1.0
	if _sil != hedef:
		_sil = move_toward(_sil, hedef, delta * 2.5)
	if not _karar and (konu == "" or Pal.view_rect(self).has_point(global_position)):
		_karar = true
		_izin = Oyun.ogret_izin(konu, Oyun.ogret_kaynak(self))
	modulate.a = _sil * (1.0 - Hud.baslik_a) if _izin else 0.0
