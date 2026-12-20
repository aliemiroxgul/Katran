extends RefCounted
class_name DusmanOrtak
## Boya düşmanlarının (fenerci, ampul güvesi, gardiyan) ortak işleri: duyma, birbirini uyarma,
## şüphe / fark işaretleri, gölge ve boyadan damlayan lekeler.
##
## Düşmanlar "dusman" grubundadır ve `uyar(poz: Vector2)` taşır. Kovalarken "alarm" grubuna girerler;
## Ses bu grup doluyken çatışma temasını çalar.

## Katı Katran'ın adım sesi bu kadar uzaktan duyulur; zıplayıp yere inişi daha uzaktan.
const ADIM_DUYMA := 150.0
const INIS_DUYMA := 300.0
## Bir düşman fark edince bu yarıçaptaki diğerlerini uyarır.
const CAGRI := 620.0

## Oyuncu duyuldu mu? `durum` sözlüğü düşmana aittir (oyuncunun önceki "yerde" bilgisini tutar).
static func duydu(kulak: Vector2, pl: Creature, durum: Dictionary) -> bool:
	if pl == null or pl.finished or pl.form != Creature.Form.SOLID:
		durum["yerde"] = pl != null and pl.is_on_floor()
		return false
	var yerde := pl.is_on_floor()
	var indi: bool = yerde and not durum.get("yerde", true) and durum.get("dusus", 0.0) > 380.0
	durum["yerde"] = yerde
	durum["dusus"] = maxf(pl.velocity.y, 0.0) if not yerde else 0.0
	var d := pl.global_position.distance_to(kulak)
	if indi and d < INIS_DUYMA:
		return true
	return yerde and absf(pl.velocity.x) > 60.0 and d < ADIM_DUYMA

## Çevredeki düşmanları oyuncunun görüldüğü yere çağırır.
static func cagir(kaynak: Node2D, poz: Vector2) -> void:
	for d in kaynak.get_tree().get_nodes_in_group("dusman"):
		if d != kaynak and d.global_position.distance_to(kaynak.global_position) < CAGRI and d.has_method("uyar"):
			d.uyar(poz)

## Başın üstünde "?" (şüphe, dolum 0..1) ya da "!" (fark etti) işareti.
static func isaret(ci: CanvasItem, p: Vector2, tur: String, dolum: float, t: float) -> void:
	if tur == "":
		return
	var font := Pal.font(800)
	var boy := 26
	var zip := sin(t * 18.0) * 2.0 if tur == "!" else 0.0
	var renk := Pal.g(2.4) if tur == "!" else Pal.g(1.2 + dolum, 0.5 + 0.5 * dolum)
	# arkada koyu daire: her zeminde okunsun
	Ciz.daire(ci, p + Vector2(0, -9), 15.0, Color(0, 0, 0, 0.45))
	if tur == "?":
		Ciz.yay(ci, p + Vector2(0, -9), 15.0, -PI * 0.5, -PI * 0.5 + TAU * dolum, 28, Pal.g(1.6, 0.9), 2.5)
	ci.draw_string(font, p + Vector2(-20, zip), tur, HORIZONTAL_ALIGNMENT_CENTER, 40, boy, renk)

## Ayak altında yumuşak gölge.
static func golge(ci: CanvasItem, p: Vector2, gen: float, a := 0.5) -> void:
	ci.draw_set_transform(p, 0.0, Vector2(1.0, 0.22))
	Ciz.daire(ci, Vector2.ZERO, gen, Color(0, 0, 0, a * 0.5))
	Ciz.daire(ci, Vector2.ZERO, gen * 0.6, Color(0, 0, 0, a * 0.5))
	ci.draw_set_transform(Vector2.ZERO)

## Boyalı gövdeden süzülen damlalar: liste düşmanın, yerel koordinat.
static func damlat(liste: Array, kaynak: Vector2, yayilma: float, zemin_y: float, delta: float, renk: Color, sik := 2.5) -> void:
	if randf() < sik * delta:
		liste.append({"p": kaynak + Vector2(randf_range(-yayilma, yayilma), randf_range(-yayilma * 0.6, 0)), "v": 0.0, "renk": renk, "l": 1.6})
	for d in liste:
		d["v"] += 600.0 * delta
		var p: Vector2 = d["p"]
		p.y = minf(p.y + d["v"] * delta, zemin_y)
		d["p"] = p
		d["l"] -= delta
	liste.assign(liste.filter(func(d): return d["l"] > 0.0))

static func damla_ciz(ci: CanvasItem, liste: Array) -> void:
	for d in liste:
		var a := clampf(d["l"], 0.0, 1.0)
		var p: Vector2 = d["p"]
		ci.draw_line(p, p + Vector2(0, -minf(d["v"] * 0.012, 6.0)), Color(d["renk"], a), 2.0, true)
