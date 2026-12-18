@tool
extends Node2D
class_name Decor
## Çarpışmasız boyalı süs: boru, kablo, çöp kutusu... Genişlik verilir, yükseklik oranla gelir.

@export var art := "kare/boru":
	set(v):
		art = v
		queue_redraw()
@export var width := 120.0:
	set(v):
		width = v
		queue_redraw()
@export_range(0.0, 2.0) var shade := 1.0
## Kablo gibi kıvılcım çıkaran süsler için.
@export var spark := false
@export var spark_point := Vector2(0.5, 0.95)
## Dişli gibi dönen süsler (radyan/sn).
@export var spin := 0.0
## Duman / buhar tüten süsler (baca, pota): üst ortadan yükselen bulutçuklar.
@export var smoke := false

var _t := 0.0
var _spark := 0.0

var _puffs: Array[Dictionary] = []

## Sanat dosyası gelene kadar çizilen yedek şekillerin en:boy oranı (yükseklik / genişlik).
const FALLBACK_ASPECT := {"kare/disli": 1.0, "kare/pota": 0.9, "kare/zincir": 4.0, "kare/kanca": 1.6,
	"kare/baca": 2.2, "kare/su_deposu": 1.5, "kare/anten": 2.6, "kare/klima": 0.7, "kare/tente": 0.35,
	"kare/paratoner": 4.0, "kare/kaya": 0.55, "kare/baba": 1.0, "kare/can_simidi": 1.0, "kare/halat": 0.25,
	"kare/kalip": 0.6, "kare/liman_direk": 12.4, "kare/fener_kule": 3.4, "kare/varil": 1.4}

func _process(delta: float) -> void:
	if (spin != 0.0 or smoke) and not Engine.is_editor_hint():
		_t += delta
		if smoke:
			if randf() < delta * 3.0:
				_puffs.append({"p": Vector2(randf_range(-6, 6), 0), "v": Vector2(randf_range(4, 16), randf_range(-34, -22)), "life": 1.0, "r": randf_range(5, 9)})
			for p in _puffs:
				p["p"] = p["p"] + p["v"] * delta
				p["life"] = p["life"] - delta * 0.28
			_puffs = _puffs.filter(func(p): return p["life"] > 0.0)
		if Rect2(global_position - Vector2(width, width * 4.0), Vector2(width * 2.0, width * 5.0)).intersects(Pal.view_rect(self)):
			queue_redraw()
	if spark and not Engine.is_editor_hint():
		_t += delta
		_spark = maxf(0.0, _spark - delta * 6.0)
		if randf() < delta * 1.5:
			_spark = 1.0
			Ses.cal("kivilcim", global_position)
		queue_redraw()

func _draw() -> void:
	var t := Pal.tex(art)
	var h := 0.0
	if t == null:
		if not FALLBACK_ASPECT.has(art):
			return
		h = width * FALLBACK_ASPECT[art]
		_draw_fallback(h)
	else:
		h = width * t.get_height() / t.get_width()
		if spin != 0.0:
			draw_set_transform(Vector2(0, -h * 0.5), _t * spin, Vector2.ONE)
			draw_texture_rect(t, Rect2(-width * 0.5, -h * 0.5, width, h), false, Pal.g(shade))
			draw_set_transform(Vector2.ZERO)
		else:
			draw_texture_rect(t, Rect2(-width * 0.5, -h, width, h), false, Pal.g(shade))
	if smoke:
		var top := Vector2(0, -h)
		for p in _puffs:
			var life: float = p["life"]
			draw_circle(top + p["p"], p["r"] + (1.0 - life) * 16.0, Pal.g(0.5, 0.16 * sin(PI * life)), true, -1.0, false)
	if spark and _spark > 0.0:
		var p := Vector2(-width * 0.5 + width * spark_point.x, -h + h * spark_point.y)
		draw_circle(p, 3.0 + 6.0 * _spark, Pal.g(2.0, 0.25 * _spark), true, -1.0, true)
		draw_circle(p, 1.5, Pal.g(3.0 * _spark), true, -1.0, true)
		for i in 4:
			var a := randf() * TAU
			draw_line(p, p + Vector2.from_angle(a) * randf_range(4, 12) * _spark, Pal.g(2.5, _spark), 1.0, true)

## Sanatı henüz gelmemiş süslerin basit siluetleri (düğüm konumu = alt orta).
func _draw_fallback(h: float) -> void:
	var w := width
	var c := func(v: float) -> Color: return Pal.g(v * shade)
	match art:
		"kare/disli":
			var o := Vector2(0, -h * 0.5)
			var r := w * 0.5
			var pts := PackedVector2Array()
			for i in 48:
				var a := _t * spin + TAU * i / 48.0
				var rr := r if (i / 3) % 2 == 0 else r * 0.82
				pts.append(o + Vector2.from_angle(a) * rr)
			draw_colored_polygon(pts, c.call(0.12))
			draw_polyline(pts + PackedVector2Array([pts[0]]), c.call(0.3), 1.5, true)
			draw_circle(o, r * 0.55, c.call(0.07), true, -1.0, true)
			for i in 5:
				var a := _t * spin + TAU * i / 5.0
				draw_line(o, o + Vector2.from_angle(a) * r * 0.75, c.call(0.2), 4.0, true)
			draw_circle(o, r * 0.16, c.call(0.28), true, -1.0, true)
		"kare/pota":
			var body := PackedVector2Array([Vector2(-w * 0.5, -h * 0.75), Vector2(w * 0.5, -h * 0.75), Vector2(w * 0.38, -h * 0.05), Vector2(-w * 0.38, -h * 0.05)])
			draw_colored_polygon(body, c.call(0.1))
			draw_polyline(body + PackedVector2Array([body[0]]), c.call(0.32), 2.0, true)
			draw_rect(Rect2(-w * 0.52, -h * 0.8, w * 1.04, h * 0.07), c.call(0.2))
			draw_arc(Vector2(0, -h * 0.78), w * 0.5, PI, TAU, 16, c.call(0.25), 3.0, true)
			draw_line(Vector2(-w * 0.2, -h * 0.79), Vector2(w * 0.2, -h * 0.79), Pal.g(1.3, 0.8), 3.0, true)
		"kare/zincir", "kare/halat":
			var n := int(h / 10.0)
			for i in n:
				var y := -h + i * 10.0 + 5.0
				if i % 2 == 0:
					draw_arc(Vector2(0, y), 4.0, 0.0, TAU, 10, c.call(0.3), 1.5, true)
				else:
					draw_line(Vector2(0, y - 5), Vector2(0, y + 5), c.call(0.3), 2.0, true)
		"kare/kanca":
			draw_line(Vector2(0, -h), Vector2(0, -h * 0.4), c.call(0.3), 3.0, true)
			draw_arc(Vector2(w * 0.18, -h * 0.25), w * 0.2, -PI * 0.1, PI * 1.05, 14, c.call(0.32), 4.0, true)
			draw_rect(Rect2(-w * 0.16, -h * 0.55, w * 0.32, h * 0.16), c.call(0.18))
		"kare/baca":
			draw_rect(Rect2(-w * 0.4, -h, w * 0.8, h), c.call(0.08))
			draw_rect(Rect2(-w * 0.5, -h, w, h * 0.08), c.call(0.15))
			var y := -h + h * 0.12
			var row := 0
			while y < 0.0:
				draw_line(Vector2(-w * 0.4, y), Vector2(w * 0.4, y), c.call(0.12), 1.0)
				y += 10.0
				row += 1
			draw_rect(Rect2(-w * 0.4, -h, w * 0.8, h), c.call(0.2), false, 1.5, true)
		"kare/su_deposu":
			var tank := Rect2(-w * 0.45, -h, w * 0.9, h * 0.55)
			draw_rect(tank, c.call(0.09))
			for i in 6:
				var x := tank.position.x + tank.size.x * (i + 0.5) / 6.0
				draw_line(Vector2(x, tank.position.y), Vector2(x, tank.end.y), c.call(0.05), 2.0)
			var roof := PackedVector2Array([Vector2(-w * 0.5, -h), Vector2(0, -h * 1.12), Vector2(w * 0.5, -h)])
			draw_colored_polygon(roof, c.call(0.12))
			for x in [-w * 0.38, -w * 0.12, w * 0.12, w * 0.38]:
				draw_line(Vector2(x, tank.end.y), Vector2(x * 1.1, 0), c.call(0.16), 3.0)
			draw_line(Vector2(-w * 0.4, -h * 0.25), Vector2(w * 0.4, -h * 0.05), c.call(0.12), 1.5)
			draw_line(Vector2(w * 0.4, -h * 0.25), Vector2(-w * 0.4, -h * 0.05), c.call(0.12), 1.5)
		"kare/anten", "kare/paratoner":
			draw_line(Vector2(0, 0), Vector2(0, -h), c.call(0.25), 2.5, true)
			if art == "kare/anten":
				for i in 4:
					var y := -h + 12.0 + i * h * 0.12
					var hw := w * (0.5 - i * 0.08)
					draw_line(Vector2(-hw, y), Vector2(hw, y), c.call(0.25), 2.0, true)
				draw_circle(Vector2(0, -h), 2.5, Pal.g(1.6 * (0.6 + 0.4 * sin(_t * 2.0))), true, -1.0, true)
			else:
				draw_line(Vector2(-w * 0.3, 0), Vector2(0, -h * 0.4), c.call(0.2), 1.5, true)
				draw_line(Vector2(w * 0.3, 0), Vector2(0, -h * 0.4), c.call(0.2), 1.5, true)
				draw_circle(Vector2(0, -h), 3.0, c.call(0.45), true, -1.0, true)
		"kare/klima":
			draw_rect(Rect2(-w * 0.5, -h, w, h), c.call(0.13))
			draw_rect(Rect2(-w * 0.5, -h, w, h), c.call(0.3), false, 1.5, true)
			draw_circle(Vector2(w * 0.15, -h * 0.5), h * 0.36, c.call(0.06), true, -1.0, true)
			for i in 3:
				var a := _t * 9.0 + TAU * i / 3.0
				draw_line(Vector2(w * 0.15, -h * 0.5), Vector2(w * 0.15, -h * 0.5) + Vector2.from_angle(a) * h * 0.32, c.call(0.24), 3.0, true)
			for i in 5:
				draw_line(Vector2(-w * 0.44, -h * 0.85 + i * h * 0.16), Vector2(-w * 0.15, -h * 0.85 + i * h * 0.16), c.call(0.24), 1.0)
		"kare/tente":
			var pts := PackedVector2Array([Vector2(-w * 0.5, -h), Vector2(w * 0.5, -h), Vector2(w * 0.5, -h * 0.25), Vector2(-w * 0.5, -h * 0.25)])
			draw_colored_polygon(pts, c.call(0.1))
			var x := -w * 0.5
			var i := 0
			while x < w * 0.5:
				if i % 2 == 0:
					draw_rect(Rect2(x, -h, minf(18.0, w * 0.5 - x), h * 0.75), c.call(0.17))
				draw_arc(Vector2(x + 9.0, -h * 0.25), 9.0, 0.0, PI, 8, c.call(0.2), 2.0, true)
				x += 18.0
				i += 1
		"kare/kaya":
			var pts := PackedVector2Array([Vector2(-w * 0.5, 0), Vector2(-w * 0.42, -h * 0.6), Vector2(-w * 0.1, -h), Vector2(w * 0.25, -h * 0.85), Vector2(w * 0.5, -h * 0.3), Vector2(w * 0.48, 0)])
			draw_colored_polygon(pts, c.call(0.07))
			draw_polyline(PackedVector2Array([pts[1], pts[2], pts[3], pts[4]]), c.call(0.26), 2.0, true)
		"kare/baba":
			draw_rect(Rect2(-w * 0.32, -h * 0.8, w * 0.64, h * 0.8), c.call(0.12))
			draw_rect(Rect2(-w * 0.5, -h, w, h * 0.22), c.call(0.16))
			draw_line(Vector2(-w * 0.5, -h), Vector2(w * 0.5, -h), c.call(0.42), 1.5, true)
		"kare/can_simidi":
			var o := Vector2(0, -h * 0.5)
			draw_arc(o, w * 0.36, 0.0, TAU, 24, c.call(0.5), w * 0.2, true)
			for i in 4:
				var a := PI * 0.25 + i * PI * 0.5
				draw_arc(o, w * 0.36, a - 0.22, a + 0.22, 5, c.call(0.15), w * 0.21, true)
		"kare/kalip":
			draw_rect(Rect2(-w * 0.5, -h, w, h), c.call(0.1))
			draw_rect(Rect2(-w * 0.42, -h * 0.92, w * 0.84, h * 0.22), Pal.g(0.05))
			draw_rect(Rect2(-w * 0.38, -h * 0.9, w * 0.76, h * 0.08), Pal.g(1.1, 0.55))
			draw_rect(Rect2(-w * 0.5, -h, w, h), c.call(0.3), false, 2.0, true)
		"kare/fener_kule":
			var pts := PackedVector2Array([Vector2(-w * 0.5, 0), Vector2(-w * 0.32, -h), Vector2(w * 0.32, -h), Vector2(w * 0.5, 0)])
			draw_colored_polygon(pts, c.call(0.06))
			var y := -h * 0.1
			while y > -h:
				var k := -y / h
				var hw := lerpf(w * 0.5, w * 0.32, k)
				draw_line(Vector2(-hw, y), Vector2(hw, y), c.call(0.11), 2.0)
				y -= h * 0.12
		"kare/liman_direk":
			# kafes direk + tepede platform
			draw_line(Vector2(-w * 0.35, 0), Vector2(-w * 0.2, -h), c.call(0.16), 3.0, true)
			draw_line(Vector2(w * 0.35, 0), Vector2(w * 0.2, -h), c.call(0.16), 3.0, true)
			var y := 0.0
			var flip := false
			while y > -h + 20.0:
				var k0 := -y / h
				var k1 := minf(1.0, (-y + 30.0) / h)
				var a := Vector2(lerpf(-w * 0.35, -w * 0.2, k0), y)
				var b := Vector2(lerpf(w * 0.35, w * 0.2, k1), y - 30.0)
				if flip:
					a = Vector2(lerpf(w * 0.35, w * 0.2, k0), y)
					b = Vector2(lerpf(-w * 0.35, -w * 0.2, k1), y - 30.0)
				draw_line(a, b, c.call(0.12), 1.5, true)
				y -= 30.0
				flip = not flip
			draw_rect(Rect2(-w * 0.7, -h, w * 1.4, 6), c.call(0.2))
		"kare/varil":
			draw_rect(Rect2(-w * 0.5, -h, w, h), c.call(0.11))
			for y in [-h * 0.8, -h * 0.5, -h * 0.2]:
				draw_line(Vector2(-w * 0.5, y), Vector2(w * 0.5, y), c.call(0.24), 2.0)
