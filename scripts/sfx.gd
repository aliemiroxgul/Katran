class_name Sfx
## Tek merkezden atmosferik ses yönetimi.
## res://ses/<ad>.ogg (veya .wav) dosyalarını yükler; dosya henüz yoksa sessizce geçer.

const MAX_PLAYERS := 12
const HEAR_RADIUS := 700.0

static var _cache: Dictionary = {}
static var _pool: Array[AudioStreamPlayer] = []
static var _ambience: AudioStreamPlayer = null
static var _sizzle: AudioStreamPlayer = null
static var _cooldowns: Dictionary = {}

static func _root() -> Node:
	var ml := Engine.get_main_loop() as SceneTree
	return ml.root if ml else null

static func _load_stream(id: String) -> AudioStream:
	if _cache.has(id):
		return _cache[id]
	var stream: AudioStream = null
	for ext in ["ogg", "wav", "mp3"]:
		var path := "res://ses/%s.%s" % [id, ext]
		if ResourceLoader.exists(path):
			stream = load(path)
			break
	_cache[id] = stream
	return stream

static func _get_player() -> AudioStreamPlayer:
	var r := _root()
	if r == null:
		return null
	for p in _pool:
		if is_instance_valid(p) and not p.playing:
			return p
	if _pool.size() < MAX_PLAYERS:
		var p := AudioStreamPlayer.new()
		r.add_child.call_deferred(p)
		_pool.append(p)
		return p
	return _pool[0]

## Kısa tek seferlik ses çalar (pitch jitter ile tekdüzeliği kırar).
static func play(id: String, volume_db: float = -10.0, pitch_min: float = 0.94, pitch_max: float = 1.06, min_interval_ms: int = 40) -> void:
	var now := Time.get_ticks_msec()
	if min_interval_ms > 0 and _cooldowns.has(id) and now - int(_cooldowns[id]) < min_interval_ms:
		return
	var stream := _load_stream(id)
	if stream == null:
		return
	var p := _get_player()
	if p == null:
		return
	_cooldowns[id] = now
	p.stream = stream
	p.volume_db = volume_db
	p.pitch_scale = randf_range(pitch_min, pitch_max)
	if p.is_inside_tree():
		p.play()
	else:
		p.play.call_deferred()

## Oyuncu konumuna göre mesafeden kısılarak ses çalar (kıvılcım, titreyen lamba vb.).
static func play_at(id: String, world_pos: Vector2, volume_db: float = -12.0, pitch_min: float = 0.92, pitch_max: float = 1.08, min_interval_ms: int = 120) -> void:
	var r := _root()
	if r == null:
		return
	var player := r.get_tree().get_first_node_in_group("player") as Node2D
	if player:
		var d := player.global_position.distance_to(world_pos)
		if d > HEAR_RADIUS:
			return
		var atten := lerpf(0.0, -24.0, clampf(d / HEAR_RADIUS, 0.0, 1.0))
		volume_db += atten
	play(id, volume_db, pitch_min, pitch_max, min_interval_ms)

## Bölüm ortam sesini (yağmur / kanalizasyon uğultusu) başlatır.
static func start_ambience(id: String = "ortam", volume_db: float = -15.0) -> void:
	var r := _root()
	if r == null:
		return
	var stream := _load_stream(id)
	if stream == null:
		return
	if _ambience == null or not is_instance_valid(_ambience):
		_ambience = AudioStreamPlayer.new()
		_ambience.finished.connect(func(): if is_instance_valid(_ambience) and _ambience.stream: _ambience.play())
		r.add_child.call_deferred(_ambience)
	if _ambience.playing and _ambience.stream == stream:
		return
	_ambience.stream = stream
	_ambience.volume_db = volume_db
	if _ambience.is_inside_tree():
		_ambience.play()
	else:
		_ambience.play.call_deferred()

## Işık altında ısınma cızırtısını ısı oranına göre yönetir.
static func set_sizzle(active: bool, heat: float) -> void:
	var r := _root()
	if r == null:
		return
	if not active or heat <= 0.02:
		if _sizzle and is_instance_valid(_sizzle) and _sizzle.playing:
			_sizzle.stop()
		return
	var stream := _load_stream("cizirti")
	if stream == null:
		return
	if _sizzle == null or not is_instance_valid(_sizzle):
		_sizzle = AudioStreamPlayer.new()
		_sizzle.finished.connect(func(): if is_instance_valid(_sizzle) and _sizzle.stream: _sizzle.play())
		r.add_child.call_deferred(_sizzle)
	if _sizzle.stream != stream:
		_sizzle.stream = stream
	_sizzle.volume_db = lerpf(-28.0, -9.0, clampf(heat, 0.0, 1.0))
	_sizzle.pitch_scale = lerpf(0.95, 1.18, clampf(heat, 0.0, 1.0))
	if not _sizzle.playing:
		if _sizzle.is_inside_tree():
			_sizzle.play()
		else:
			_sizzle.play.call_deferred()
