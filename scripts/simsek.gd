extends RefCounted
class_name Simsek
## Yıldırım şekli: kırık ana kol + yan dallar. Üretmek `uret`, çizmek `ciz` (tek çizim çağrısı).
## Kendi rastgele üretecini ister: oyunun genel rastgele akışını bozmaz.
## Çizilen düğümün malzemesi toplamalı (BLEND_MODE_ADD) olmalı.

## a'dan b'ye yıldırım. sapma: kırıklığın boya oranı. Döner: [{p: noktalar, w: kalınlık çarpanı}]
static func uret(rng: RandomNumberGenerator, a: Vector2, b: Vector2, dal := 7, sapma := 0.13) -> Array:
	var boy := a.distance_to(b)
	var ana := _kirik(rng, a, b, boy * sapma, clampi(int(log(maxf(boy, 16.0) / 7.0) / log(2.0)), 3, 7))
	var r: Array = [{"p": ana, "w": 1.0}]
	var n := ana.size()
	if n < 12:
		return r
	for i in dal:
		var j := rng.randi_range(int(n * 0.12), int(n * 0.82))
		var yon := (ana[mini(j + 4, n - 1)] - ana[maxi(j - 4, 0)]).normalized()
		yon = yon.rotated(rng.randf_range(0.4, 0.95) * (1.0 if rng.randf() < 0.5 else -1.0))
		var l := boy * rng.randf_range(0.12, 0.34) * (1.0 - 0.5 * j / n)
		var kol := _kirik(rng, ana[j], ana[j] + yon * l, l * 0.15, 5)
		r.append({"p": kol, "w": rng.randf_range(0.3, 0.5)})
		if rng.randf() < 0.6:
			var k := rng.randi_range(8, 22)
			var y2 := yon.rotated(rng.randf_range(-0.8, 0.8))
			r.append({"p": _kirik(rng, kol[k], kol[k] + y2 * l * 0.45, l * 0.07, 4), "w": 0.2})
	return r

## Aynı yolu hafifçe oynatır: yeniden çakarken kıpırdasın. Uçlar sabit kalır.
static func titret(rng: RandomNumberGenerator, kollar: Array, px: float) -> void:
	for k in kollar:
		var p: PackedVector2Array = k["p"]
		for i in range(1, p.size() - 1):
			p[i] += Vector2(rng.randf_range(-px, px), rng.randf_range(-px, px))
		k["p"] = p

static func _kirik(rng: RandomNumberGenerator, a: Vector2, b: Vector2, d: float, tur: int) -> PackedVector2Array:
	var pts := PackedVector2Array([a, b])
	for t in tur:
		var y := PackedVector2Array()
		for i in pts.size() - 1:
			var dik := (pts[i + 1] - pts[i]).normalized().orthogonal()
			y.append(pts[i])
			y.append(pts[i].lerp(pts[i + 1], rng.randf_range(0.38, 0.62)) + dik * rng.randf_range(-d, d))
		y.append(pts[-1])
		pts = y
		d *= 0.5
	return pts

## g: parlaklık 0..1, kal: ana kolun çekirdek kalınlığı (px).
static func ciz(ci: CanvasItem, kollar: Array, g: float, kal := 5.0) -> void:
	if g <= 0.01:
		return
	var v := PackedVector2Array()
	var c := PackedColorArray()
	var ix := PackedInt32Array()
	for k in kollar:
		var w: float = k["w"]
		var p: PackedVector2Array = k["p"]
		var ana := w >= 1.0
		# geniş hale seyrek noktadan geçer: kırık köşelerde üst üste binip lekelenmesin
		serit(v, c, ix, _seyrelt(p, 8), kal * 11.0 * sqrt(w), 0.0 if not ana else 0.8, Color(0.9, 0.95, 1.0, 0.035 * g * sqrt(w)), 0.0)
		serit(v, c, ix, _seyrelt(p, 3), kal * 2.6 * w + 2.0, 0.15 if not ana else 0.8, Color(1.0, 1.0, 1.0, 0.1 * g), 0.0)
		var parlak := (2.4 if ana else 1.7) * (0.35 + 0.65 * g)
		serit(v, c, ix, p, kal * 0.5 * w + 0.9, 0.2 if not ana else 0.75, Color(parlak, parlak, parlak * 1.04, minf(1.0, g * 1.6)), 0.6)
	RenderingServer.canvas_item_add_triangle_array(ci.get_canvas_item(), ix, v, c)

static func _seyrelt(p: PackedVector2Array, adim: int) -> PackedVector2Array:
	if p.size() <= adim + 1:
		return p
	var r := PackedVector2Array()
	for i in range(0, p.size(), adim):
		r.append(p[i])
	if (p.size() - 1) % adim != 0:
		r.append(p[-1])
	return r

## Kenarı yumuşak şerit. yari: baştaki yarı genişlik, son: uçtaki oranı, plato: ortadaki düz kısmın oranı.
static func serit(v: PackedVector2Array, c: PackedColorArray, ix: PackedInt32Array, p: PackedVector2Array, yari: float, son: float, renk: Color, plato: float) -> void:
	var n := p.size()
	var bas := v.size()
	var kenar := Color(renk, 0.0)
	for i in n:
		var d := (p[mini(i + 1, n - 1)] - p[maxi(i - 1, 0)]).normalized().orthogonal()
		var w := yari * lerpf(1.0, son, float(i) / (n - 1))
		v.append(p[i] - d * w)
		v.append(p[i] - d * w * plato)
		v.append(p[i] + d * w * plato)
		v.append(p[i] + d * w)
		c.append(kenar)
		c.append(renk)
		c.append(renk)
		c.append(kenar)
		if i > 0:
			var b := bas + i * 4
			for s in 3:
				ix.append_array([b - 4 + s, b - 3 + s, b + s, b - 3 + s, b + 1 + s, b + s])

## Ortası parlak, kenara doğru sönen ışık lekesi (elips).
static func isik(ci: CanvasItem, m: Vector2, r: Vector2, renk: Color) -> void:
	if renk.a <= 0.003:
		return
	var v := PackedVector2Array([m])
	var c := PackedColorArray([renk])
	var ix := PackedInt32Array()
	for h in 2:   # iç halka yarı yolda dörtte bire iner: sert kenar görünmesin
		for i in 28:
			v.append(m + Vector2.from_angle(TAU * i / 28.0) * r * (0.45 if h == 0 else 1.0))
			c.append(Color(renk, renk.a * 0.28 if h == 0 else 0.0))
	for i in 28:
		var j := (i + 1) % 28
		ix.append_array([0, 1 + i, 1 + j, 1 + i, 29 + i, 1 + j, 29 + i, 29 + j, 1 + j])
	RenderingServer.canvas_item_add_triangle_array(ci.get_canvas_item(), ix, v, c)
