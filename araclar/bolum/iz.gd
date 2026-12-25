extends "res://araclar/bolum/bot.gd"
## Bot + iz: IZ ortam değişkenindeki ifadeyi 0.25 sn'de bir yazar:  IZ="[px(), n('O2_w').y]" ... -s araclar/bolum/iz.gd -- level_08 1 tek
var _iz := 0.0
func _physics_process(d: float) -> bool:
	var r := super(d)
	_iz += d
	if _iz > 0.25:
		_iz = 0.0
		var e := Expression.new()
		e.parse(OS.get_environment("IZ"))
		print("%.1f k%d %s" % [_t, _k, str(e.execute([], self))])
	return r
