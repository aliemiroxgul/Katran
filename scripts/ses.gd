extends Node
class_name Ses
## Ses sistemi (autoload "SesSistemi"). Her yerden statik çağrılır, editörde sessizce hiçbir şey yapmaz:
##   Ses.cal("zipla", global_position)       konumlu efekt (rastgele varyant, hafif perde oynaması)
##   Ses.cal("menu_onay")                    konumsuz efekt
##
## Dosya düzeni (yeni bölüm eklerken kod değişmez, dosya adı yeter):
##   ses/efekt/<ad>_<n>.ogg     aynı adın varyantları; cal("<ad>") birini seçer
##   ses/muzik/<sahne>.mp3      sahne dosyası adıyla aynı (level_03.tscn -> level_03.mp3; .ogg da olur); yoksa son çalan sürer
##   ses/ortam/<sahne>_*.ogg    o sahnede döngüde çalan ortam sesleri
##   ses/dongu/<ad>.ogg         nesnelere bağlanan konumlu döngüler (trafo, buhar, cozucu, ...)

const BUSES := ["Muzik", "Ortam", "Efekt"]
const VAR_DB := {   # efekt adına göre temel ses seviyesi
	"ak_adim": -15.0, "ak_don": -8.0, "guve": -21.0, "yansima": -1.0,
	"adim": -17.0, "sivi_adim": -21.0, "damla": -26.0, "zipla": -11.0, "inis": -9.0, "inis_sivi": -12.0,
	"eri": -6.0, "katilas": -8.0, "gaz": -8.0, "yogus": -10.0, "kol": -5.0, "salter": -6.0,
	"kapi": -5.0, "kepenk": -6.0, "pres": -3.0, "ezilme": 0.0, "kontrol": -12.0, "geri": -10.0, "kivilcim": -14.0,
	"menu_gez": -10.0, "menu_onay": -6.0, "menu_geri": -8.0, "gok_gurultu": -12.0, "yukselis": -5.0,
	"vardiya": -9.0, "yildirim": -10.0, "simsek_carpma": 0.0,
	"fark": -6.0, "kayip": -12.0, "catirti": -8.0, "cokme": -4.0, "dalga": -8.0,
}
const DONGU_DB := {"lamba_vizilti": -26.0, "trafo": -10.0, "buhar": -16.0, "cozucu": -12.0,
	"tren": -3.0, "ocak": -9.0, "bant": -17.0, "alarm": -12.0, "gozcu": -14.0, "sel": -8.0}

## Kendi müziği / ortam sesi olmayan sahneler bunları ödünç alır (aynı adda dosya eklenince o çalar).
const ODUNC := {"level_00": "level_01", "level_21": "catisma", "ek_01": "level_02", "ek_02": "level_02", "ek_03": "level_03",
	"ek_04": "level_05", "jenerik": "menu",
	"level_06": "level_03", "level_07": "level_03", "level_08": "level_01", "level_09": "level_02", "level_10": "level_03",
	"level_11": "level_05", "level_12": "level_02", "level_13": "level_04", "level_14": "level_03", "level_15": "level_04",
	"level_16": "level_05", "level_17": "level_03", "level_18": "level_04", "level_19": "level_05", "level_20": "level_03"}

static var _i: Ses

var _efekt := {}          # ad -> Array[AudioStream]
var _son := {}            # ad -> son çalma zamanı (ms)
var _havuz2d: Array[AudioStreamPlayer2D] = []
var _havuz: Array[AudioStreamPlayer] = []
var _muzik: Array[AudioStreamPlayer] = []
var _muzik_ad := ""
var _ortam: Array[AudioStreamPlayer] = []
var _sahne: Node
var _baglilar: Array = []     # [nesne, oynatıcı, tür]
var _strike_eski := 0
var _uyari_eski := 0.0
var _son_uyari := -100.0
var _yagmurlu := false
var _kisma: Array[AudioEffectAmplify] = []
var _kisma_tw: Tween
## Kovalamaca katmanı: bir düşman "alarm" grubundayken sahnenin müziği çatışma temasına geçer,
## sakinleşince (ALARM_SON sn) geri döner.
const CATISMA := "catisma"
const ALARM_SON := 4.0
var _sahne_muzik := ""
var _alarm_t := 0.0

func _ready() -> void:
	_i = self
	process_mode = Node.PROCESS_MODE_ALWAYS
	for b in BUSES:
		if AudioServer.get_bus_index(b) == -1:
			AudioServer.add_bus()
			var i := AudioServer.bus_count - 1
			AudioServer.set_bus_name(i, b)
			AudioServer.set_bus_send(i, "Master")
	var ef := AudioServer.get_bus_index("Efekt")
	var rv := AudioEffectReverb.new()
	rv.room_size = 0.55
	rv.damping = 0.6
	rv.wet = 0.12
	rv.dry = 1.0
	AudioServer.add_bus_effect(ef, rv)
	# yakına düşen yıldırımda müzik ve ortam bir an geri çekilir (_kis), üst üste binince patlamaz
	for b in ["Muzik", "Ortam"]:
		var kis := AudioEffectAmplify.new()
		AudioServer.add_bus_effect(AudioServer.get_bus_index(b), kis)
		_kisma.append(kis)
	var sinir := AudioEffectHardLimiter.new()
	sinir.ceiling_db = -0.3
	AudioServer.add_bus_effect(AudioServer.get_bus_index("Master"), sinir)
	_tara()
	for i in 2:
		var m := AudioStreamPlayer.new()
		m.bus = "Muzik"
		m.volume_db = -80.0
		add_child(m)
		_muzik.append(m)
	for i in 18:
		var p := AudioStreamPlayer2D.new()
		p.bus = "Efekt"
		p.max_distance = 1500.0
		p.attenuation = 1.6
		add_child(p)
		_havuz2d.append(p)
	for i in 8:
		var p := AudioStreamPlayer.new()
		p.bus = "Efekt"
		add_child(p)
		_havuz.append(p)
	Oyun.ayarlari_uygula()

func _exit_tree() -> void:
	_i = null
	_efekt.clear()
	for c in find_children("*", "", true, false):
		if c.has_method("stop"):
			c.stop()
	for x in _baglilar:
		if is_instance_valid(x[1]):
			x[1].stop()
	_baglilar.clear()

func _tara() -> void:
	for f in _liste("res://ses/efekt"):
		var ad := f.get_basename()
		var parca := ad.rsplit("_", true, 1)
		if parca.size() == 2 and parca[1].is_valid_int():
			ad = parca[0]
		if not _efekt.has(ad):
			_efekt[ad] = []
		_efekt[ad].append(load("res://ses/efekt/" + f))

static func _liste(klasor: String) -> PackedStringArray:
	var r := PackedStringArray()
	if not DirAccess.dir_exists_absolute(klasor):
		return r
	for f in ResourceLoader.list_directory(klasor):
		if f.ends_with(".ogg") or f.ends_with(".wav"):
			r.append(f)
	return r

## müzik dosyası: önce .mp3, yoksa .ogg; ikisi de yoksa ""
static func _muzik_yolu(ad: String) -> String:
	for uz in ["mp3", "ogg"]:
		var yol := "res://ses/muzik/%s.%s" % [ad, uz]
		if ResourceLoader.exists(yol):
			return yol
	return ""

static func _dongu_akisi(yol: String) -> AudioStream:
	if yol == "" or not ResourceLoader.exists(yol):
		return null
	var s: AudioStream = load(yol)
	if s is AudioStreamMP3:
		(s as AudioStreamMP3).loop = true
	elif s is AudioStreamOggVorbis:
		(s as AudioStreamOggVorbis).loop = true
	elif s is AudioStreamWAV:
		(s as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_FORWARD
		(s as AudioStreamWAV).loop_end = int((s as AudioStreamWAV).get_length() * (s as AudioStreamWAV).mix_rate)
	return s

# ------------------------------------------------------------------ genel arayüz

## Efekt çal. konum verilirse dünyada konumlu çalar. db: temel seviyeye eklenir.
static func cal(ad: String, konum = null, db := 0.0, perde := 0.07) -> void:
	if _i == null or Engine.is_editor_hint():
		return
	_i._cal(ad, konum, db, perde)

## Müziği değiştir (yumuşak geçiş). Boş ad: sustur.
static func muzik(ad: String, gecis := 2.5) -> void:
	if _i:
		_i._muzik_gec(ad, gecis)

func _cal(ad: String, konum, db: float, perde: float) -> void:
	var liste: Array = _efekt.get(ad, [])
	if liste.is_empty():
		return
	var simdi := Time.get_ticks_msec()
	if simdi - int(_son.get(ad, -1000)) < 45:   # aynı karede yığılmayı önle
		return
	_son[ad] = simdi
	var akis: AudioStream = liste[randi() % liste.size()]
	var hedef_db: float = VAR_DB.get(ad, -8.0) + db
	var ps := 1.0 + randf_range(-perde, perde)
	if konum is Vector2:
		var p: AudioStreamPlayer2D = _bos(_havuz2d)
		p.global_position = konum
		p.stream = akis
		p.volume_db = hedef_db
		p.pitch_scale = ps
		p.play()
	else:
		var p: AudioStreamPlayer = _bos(_havuz)
		p.stream = akis
		p.volume_db = hedef_db
		p.pitch_scale = ps
		p.play()

func _bos(h: Array):
	for p in h:
		if not p.playing:
			return p
	var en = h[0]
	for p in h:
		if p.get_playback_position() > en.get_playback_position():
			en = p
	return en

var _muzik_tw := {}   # oynatıcı -> çalışan ses geçişi

func _muzik_gec(ad: String, gecis: float) -> void:
	if _muzik_yolu(ad) == "":
		ad = ODUNC.get(ad, ad)
	if ad == _muzik_ad:
		return
	var akis: AudioStream = _dongu_akisi(_muzik_yolu(ad)) if ad != "" else null
	if ad != "" and akis == null:
		return   # bu sahneye müzik yok: çalan sürsün
	_muzik_ad = ad
	var eski := _muzik[0]
	var yeni := _muzik[1]
	_muzik = [yeni, eski]
	for oy in [eski, yeni]:
		var onceki: Tween = _muzik_tw.get(oy)
		if onceki and onceki.is_valid():
			onceki.kill()
	if eski.playing:
		var tw := create_tween()
		tw.tween_property(eski, "volume_db", -60.0, gecis)
		tw.tween_callback(eski.stop)
		_muzik_tw[eski] = tw
	if akis:
		yeni.stream = akis
		yeni.volume_db = -50.0
		yeni.play()
		var tw2 := create_tween()
		tw2.tween_property(yeni, "volume_db", 0.0, gecis).set_trans(Tween.TRANS_SINE)
		_muzik_tw[yeni] = tw2
	else:
		yeni.stop()

func _ortam_gec(sahne_ad: String) -> void:
	for o in _ortam:
		var tw := create_tween()
		tw.tween_property(o, "volume_db", -60.0, 1.5)
		tw.tween_callback(o.queue_free)
	_ortam.clear()
	_yagmurlu = false
	var dosyalar := _liste("res://ses/ortam")
	if ODUNC.has(sahne_ad) and sahne_ad not in ["level_00", "level_21"]:
		sahne_ad = ODUNC.get(sahne_ad, sahne_ad)
	for f in dosyalar:
		if not f.begins_with(sahne_ad + "_"):
			continue
		var p := AudioStreamPlayer.new()
		p.bus = "Ortam"
		p.stream = _dongu_akisi("res://ses/ortam/" + f)
		p.volume_db = -50.0
		add_child(p)
		p.play(randf() * maxf(p.stream.get_length() - 1.0, 0.0))
		create_tween().tween_property(p, "volume_db", -2.0, 2.5)
		_ortam.append(p)
		if "yagmur" in f:
			_yagmurlu = true

# ------------------------------------------------------------------ sahne izleme

func _process(_delta: float) -> void:
	var s := get_tree().current_scene
	if s != _sahne and s != null:
		_sahne = s
		var ad := s.scene_file_path.get_file().get_basename()
		_sahne_muzik = ad
		_alarm_t = 0.0
		_muzik_gec(ad, 2.5)
		_ortam_gec(ad)
		_baglilar.clear()
		_strike_eski = City.strike_id
		_bagla.call_deferred(s)
	_dongu_guncelle()
	_kovalamaca(_delta)
	# fırtına: uyarı başlarken uzaktan gürler; uyarıdan sonra çakarsa yakına düşer, yoksa birazdan uzakta gürler
	var simdi := Time.get_ticks_msec() / 1000.0
	if City.warn > 0.0 and _uyari_eski <= 0.0:
		_cal("gok_gurultu", null, -3.0, 0.1)
		_son_uyari = simdi
	if City.warn > 0.0:
		_son_uyari = simdi
	_uyari_eski = City.warn
	if City.strike_id != _strike_eski:
		_strike_eski = City.strike_id
		if simdi - _son_uyari < 1.0:
			_cal("simsek_carpma", null, 0.0, 0.05)
			_kis()
		elif _yagmurlu:
			var uzak := "yildirim" if randf() < 0.35 else "gok_gurultu"
			get_tree().create_timer(randf_range(0.6, 2.2)).timeout.connect(func(): _cal(uzak, null, randf_range(-4.0, 0.0), 0.1))

func _kovalamaca(delta: float) -> void:
	if _sahne_muzik == "" or not _sahne_muzik.begins_with("level_") or _sahne_muzik == "level_21":
		return
	if get_tree().get_first_node_in_group("alarm") != null:
		_alarm_t = ALARM_SON
	else:
		_alarm_t -= delta
	var sahne_ad: String = _sahne_muzik if _muzik_yolu(_sahne_muzik) != "" else ODUNC.get(_sahne_muzik, _sahne_muzik)
	if _muzik_ad != sahne_ad and _muzik_ad != CATISMA:
		return   # başka bir müzik (ara sahne vb.) çalıyor: karışma
	var istek := CATISMA if _alarm_t > 0.0 else sahne_ad
	if istek != _muzik_ad:
		_muzik_gec(istek, 1.2 if istek == CATISMA else 3.0)

## Yıldırım vurunca müzik ve yağmur çekilir, gürleme sönerken geri gelir.
func _kis() -> void:
	if _kisma_tw and _kisma_tw.is_valid():
		_kisma_tw.kill()
	_kisma_tw = create_tween().set_parallel(true)
	for k in _kisma:
		k.volume_db = -11.0
		_kisma_tw.tween_property(k, "volume_db", 0.0, 2.6).set_delay(0.7).set_trans(Tween.TRANS_SINE)

## Sahnedeki ses çıkaran nesnelere konumlu döngü bağlar. Kod değişmeden yeni bölümlerde de çalışır.
func _bagla(kok: Node) -> void:
	for n in kok.find_children("*", "", true, false):
		var tur := ""
		if n is Gozcu:
			continue   # dron kendi pervane ve alarm sesini çalar
		if n is Lamp and n.get("fixture") == 5:
			tur = "ocak"
		elif n is Lamp and n.get("fixture") != 2:
			tur = "lamba_vizilti"   # ışık sütunu (fixture 2) elektrikli değil
		elif n is MetroTrain:
			tur = "tren"
		elif n is Block and n.get("style") == 7 and n.get("belt_speed") != 0.0:
			tur = "bant"
		elif n is SteamVent:
			tur = "buhar"
		elif n is Solvent:
			tur = "cozucu"
		elif n is Decor and "trafo" in str(n.get("art")):
			tur = "trafo"
		elif n.has_meta("ses_dongu"):
			tur = str(n.get_meta("ses_dongu"))
		if tur == "":
			continue
		var akis := _dongu_akisi("res://ses/dongu/%s.ogg" % tur)
		if akis == null and tur == "lamba_vizilti":
			akis = _dongu_akisi("res://ses/efekt/lamba_vizilti_1.ogg")
		if akis == null:
			continue
		var p := AudioStreamPlayer2D.new()
		p.bus = "Ortam"
		p.stream = akis
		p.max_distance = {"lamba_vizilti": 650.0, "tren": 1800.0, "bant": 700.0}.get(tur, 900.0)
		p.attenuation = 2.0
		p.volume_db = DONGU_DB.get(tur, -12.0)
		p.pitch_scale = randf_range(0.97, 1.03)
		n.add_child(p)
		p.play(randf() * maxf(akis.get_length() - 0.5, 0.0))
		if tur == "tren":
			p.stream_paused = true
		_baglilar.append([n, p, tur, n.call("lit") if n.has_method("lit") else false])

func _dongu_guncelle() -> void:
	for b in _baglilar:
		var n = b[0]
		var p: AudioStreamPlayer2D = b[1]
		if not is_instance_valid(n) or not is_instance_valid(p):
			continue
		if b[2] == "lamba_vizilti" or b[2] == "ocak":
			var g: float = n.glow_level()
			p.stream_paused = g < 0.05
			p.volume_db = DONGU_DB[b[2]] + linear_to_db(clampf(g, 0.05, 1.2))
			# vardiya lambası yanınca kontaktör sesi
			var yan: bool = n.lit()
			if yan and not b[3] and float(n.get("cycle_on")) > 0.0:
				_cal("vardiya", n.global_position, 0.0, 0.05)
			b[3] = yan
		elif b[2] == "tren":
			var kosuyor: bool = n.get("_running")
			p.stream_paused = not kosuyor
			if kosuyor:
				var bas: float = n.get("_x")
				var yon: float = n.get("_dir")
				p.position = Vector2(bas - yon * float(n.call("_train_len")) * 0.5, -float(n.get("height")) * 0.5)
