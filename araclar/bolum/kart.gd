extends "res://araclar/bolum/bot.gd"
## Bölüm kartı karesi: -- level_06 oda tek adim dosya.jpg : bot çözümü oynar, o adıma gelince 3:2 kare alır.
func _physics_process(d: float) -> bool:
	var a := OS.get_cmdline_user_args()
	_w.get_parent().get_node("FX/HUD").visible = false
	super(d)
	if _k >= int(a[3]) and _at > 0.35:
		var im := root.get_viewport().get_texture().get_image()
		im.crop(1080, 720)
		var tam := root.get_viewport().get_texture().get_image()
		var x := clampi(int(_p.get_global_transform_with_canvas().origin.x) - 540, 0, 200)
		im = tam.get_region(Rect2i(x, 0, 1080, 720))
		im.resize(900, 600, Image.INTERPOLATE_LANCZOS)
		im.save_jpg(a[4], 0.88)
		return true
	return false
