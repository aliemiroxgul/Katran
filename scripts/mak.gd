@tool
class_name Mak
## Makinelerin ortak çizim ve oyuncu yardımcıları (Bölüm 11-20).

## Çelik gövde: dokulu dolgu, üstten ışık, alttan gölge, kenar çizgisi, köşe perçinleri.
static func celik(ci: CanvasItem, r: Rect2, koyuluk := 1.0, percin := true) -> void:
	var t := Pal.tex("doku/celik")
	if t:
		var s := 0.25
		ci.draw_texture_rect_region(t, r, Rect2(Vector2(fposmod(r.position.x, 97.0), 0) / s, r.size / s).intersection(Rect2(Vector2.ZERO, t.get_size())), Pal.g(koyuluk))
	else:
		ci.draw_rect(r, Pal.g(0.16 * koyuluk))
	ci.draw_rect(Rect2(r.position, Vector2(r.size.x, 2)), Pal.g(0.6, 0.7))
	ci.draw_rect(Rect2(r.position.x, r.end.y - 3, r.size.x, 3), Pal.g(0.0, 0.5))
	ci.draw_rect(r, Pal.g(0.03), false, 1.5)
	if percin and r.size.x > 22.0 and r.size.y > 14.0:
		for p in [Vector2(5, 6), Vector2(r.size.x - 5, 6), Vector2(5, r.size.y - 6), Vector2(r.size.x - 5, r.size.y - 6)]:
			Ciz.daire(ci, r.position + p, 1.8, Pal.g(0.5))
			Ciz.daire(ci, r.position + p + Vector2(0.5, 0.7), 1.1, Pal.g(0.1))

## Gösterge lambası: v 0 sönük .. 1 yanık.
static func lamba(ci: CanvasItem, p: Vector2, r: float, v: float) -> void:
	Ciz.daire(ci, p, r + 2.0, Pal.g(0.04))
	Ciz.daire(ci, p, r, Pal.g(0.18 + 1.6 * v))
	if v > 0.3:
		Ciz.daire(ci, p, r * 2.6, Pal.g(1.0, 0.12 * v))

## Dişli çark: n diş, dönüş a.
static func disli(ci: CanvasItem, m: Vector2, r: float, n: int, a: float, v := 0.2) -> void:
	var pts := PackedVector2Array()
	for i in n * 4:
		var u := a + TAU * i / (n * 4.0)
		pts.append(m + Vector2.from_angle(u) * (r if i % 4 < 2 else r * 0.84))
	ci.draw_colored_polygon(pts, Pal.g(v))
	pts.append(pts[0])
	Ciz.egri(ci, pts, Pal.g(v + 0.3, 0.8), 1.4)
	Ciz.daire(ci, m, r * 0.62, Pal.g(v * 0.55))
	for i in 5:
		ci.draw_line(m, m + Vector2.from_angle(a + TAU * i / 5.0) * r * 0.66, Pal.g(v), r * 0.13)
	Ciz.daire(ci, m, r * 0.2, Pal.g(v + 0.15))
	Ciz.daire(ci, m, r * 0.08, Pal.g(0.03))

## Titrek elektrik yayı.
static func ark(ci: CanvasItem, a: Vector2, b: Vector2, sapma: float, c: Color, w: float) -> void:
	var n := maxi(4, int(a.distance_to(b) / 22.0))
	var dik := (b - a).normalized().orthogonal()
	var pts := PackedVector2Array()
	for i in n + 1:
		var u := float(i) / n
		pts.append(a.lerp(b, u) + dik * randf_range(-sapma, sapma) * sin(u * PI))
	Ciz.egri(ci, pts, c, w)

static func oyuncu(n: Node, eski: Creature) -> Creature:
	if eski and is_instance_valid(eski):
		return eski
	return n.get_tree().get_first_node_in_group("player") as Creature

## "E" tuş ipucu balonu.
static func e_ipucu(ci: CanvasItem, p: Vector2, metin: String) -> void:
	var f := Pal.font(700)
	var yz := "E  " + metin
	var w := f.get_string_size(yz, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
	ci.draw_rect(Rect2(p.x - w * 0.5 - 9, p.y - 16, w + 18, 23), Pal.g(0.0, 0.72))
	ci.draw_string(f, Vector2(p.x - w * 0.5, p.y), yz, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Pal.g(1.3))

## Oyuncu gövdesinin dünya dikdörtgeni.
static func govde(p: Creature) -> Rect2:
	var b := Creature.SOLID_SIZE if p.form == Creature.Form.SOLID else (Creature.LIQUID_SIZE if p.form == Creature.Form.LIQUID else Creature.GAS_SIZE)
	return Rect2(p.global_position + Vector2(-b.x * 0.5, -b.y), b)
