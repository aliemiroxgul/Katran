class_name Pal
## Tek renk paleti. Oyundaki her renk buradan gelir: sadece gri tonları.
## 1.0 üstü değerler HDR'dir ve WorldEnvironment'teki glow ile "neon" parlar.

const BG := 0.015
const BODY := 0.012        # yaratığın gövdesi: neredeyse saf siyah
const RIM := 0.85          # gövde kenar ışığı
const STONE := 0.11
const STONE_EDGE := 0.5
const BRICK := 0.07
const BRICK_LINE := 0.1
const METAL := 0.2
const METAL_HI := 0.55
const NEON := 1.6          # parlayan çizgiler, gözler, ampuller

static func g(v: float, a: float = 1.0) -> Color:
	return Color(v, v, v, a)

static var _cache := {}

## Kamera sarsıntısı (piksel). Tren, pres gibi kaynaklar yükseltir; yaratığın kamerası okur ve söndürür.
static var shake := 0.0

static func add_shake(a: float) -> void:
	shake = maxf(shake, a)

## Sanat dosyası yükler: "kare/kasa" -> res://sanat/kare/kasa.png. Yoksa null döner (çizim yedeğe düşer).
static func tex(path: String) -> Texture2D:
	if _cache.has(path):
		return _cache[path]
	var full := "res://sanat/%s.png" % path
	var t: Texture2D = load(full) if ResourceLoader.exists(full) else null
	_cache[path] = t
	return t

static var _view_frame := -1
static var _view := Rect2()

## Kameranın gördüğü dünya dikdörtgeni (karede bir kez hesaplanır). Ekran dışı çizimi atlamak için.
static func view_rect(n: CanvasItem) -> Rect2:
	var f := Engine.get_process_frames()
	if f == _view_frame:
		return _view
	_view_frame = f
	var vs := n.get_viewport_rect().size
	var cam := n.get_viewport().get_camera_2d()
	if cam:
		vs /= cam.zoom
		_view = Rect2(cam.get_screen_center_position() - vs * 0.5, vs)
	else:
		_view = Rect2(Vector2.ZERO, vs)
	return _view
