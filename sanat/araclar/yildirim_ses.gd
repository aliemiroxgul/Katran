extends SceneTree
## Yakına düşen yıldırımın sesini üç gerçek CC0 kayıttan karar (kaynaklar: ses/KAYNAKLAR.md).
##   godot --headless --path . --script res://sanat/araclar/yildirim_ses.gd -- <kayıt klasörü> <çıktı klasörü>
## Katmanlar, hepsi 0. anda başlar:
##   çatlak  434359  çok yakın çakmanın sert, cızırtılı patlaması
##   darbe   844420  göğse vuran alt frekans
##   kuyruk  253953  uzaklaşan gürleme
const HZ := 44100
const SURE := 6.5

## Varyant başına: [kayıt, başlangıcın aranacağı yer (sn), kazanç, sönme (sn), alçak geçiren (Hz, 0 = yok), gecikme (sn)]
const TARIF := {
	"simsek_carpma_1": [["434359", 3.10, 1.0, 0.55, 0.0, 0.0], ["844420", 5.30, 1.6, 1.5, 0.0, 0.0], ["253953", 1.62, 1.9, 9.0, 0.0, 0.05], ["434359", 5.20, 0.3, 1.2, 2500.0, 0.6]],
	"simsek_carpma_2": [["434359", 2.02, 1.5, 0.5, 0.0, 0.0], ["844420", 3.12, 1.5, 0.9, 0.0, 0.0], ["844420", 5.30, 1.3, 1.6, 0.0, 0.28], ["253953", 1.05, 1.7, 9.0, 0.0, 0.1]],
	"simsek_carpma_3": [["434359", 5.18, 1.3, 0.6, 0.0, 0.0], ["844420", 5.30, 1.7, 1.3, 0.0, 0.0], ["434359", 3.10, 0.5, 0.7, 3500.0, 0.22], ["253953", 1.90, 1.9, 9.0, 0.0, 0.1]],
}

func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	var kayit := {}
	for id in ["434359", "844420", "253953"]:
		kayit[id] = _coz("%s/%s.ogg" % [a[0], id])
	var rng := RandomNumberGenerator.new()
	for ad in TARIF:
		rng.seed = hash(ad)
		var n := int(SURE * HZ)
		var o := PackedVector2Array()
		o.resize(n)
		for k in TARIF[ad]:
			_kat(o, kayit[k[0]], k)
		# yumuşak doyma: tepe yassılır, gövde dolgunlaşır
		var t := 0.0
		for v in o:
			t = maxf(t, maxf(absf(v.x), absf(v.y)))
		var g := 2.6 / t
		for i in n:
			var son := 1.0 - smoothstep(SURE - 1.5, SURE, float(i) / HZ)
			o[i] = Vector2(tanh(o[i].x * g), tanh(o[i].y * g)) * 0.9 * son
		_yaz("%s/%s.wav" % [a[1], ad], o)
		print(ad, " yazildi")
	quit()

func _kat(o: PackedVector2Array, s: PackedVector2Array, k: Array) -> void:
	var b := _baslangic(s, k[1])
	var gec := int(float(k[5]) * HZ)
	var y := Vector2.ZERO
	var alt := Vector2.ZERO
	var tiz := 1.6 if k[0] == "434359" and k[4] == 0.0 else 0.0   # çatlağın cızırtısı öne çıksın
	var kt := 1.0 - exp(-TAU * 1800.0 / HZ)
	var kat := 1.0 - exp(-TAU * float(k[4]) / HZ) if k[4] > 0.0 else 1.0
	for i in mini(o.size() - gec, s.size() - b):
		y += (s[b + i] - y) * kat
		alt += (s[b + i] - alt) * kt
		var t := float(i) / HZ
		# ilk 2 ms'de açılır (tık sesi olmasın), sonra üstel söner
		o[gec + i] += (y + (s[b + i] - alt) * tiz) * float(k[2]) * minf(t / 0.002, 1.0) * exp(-t / float(k[3]))

## Verilen anın +-80 ms çevresinde sesin en hızlı yükseldiği yer: vuruş 0. ana otursun.
static func _baslangic(s: PackedVector2Array, sn: float) -> int:
	var p := int(0.004 * HZ)
	var en := -1.0
	var yer := int(sn * HZ)
	var onceki := 0.0001
	for w in range(int((sn - 0.08) * HZ), int((sn + 0.08) * HZ), p):
		var e := 0.0
		for i in p:
			e = maxf(e, absf(s[w + i].x))
		if e - onceki > en:
			en = e - onceki
			yer = w
		onceki = e
	return maxi(yer - int(0.002 * HZ), 0)

static func _coz(yol: String) -> PackedVector2Array:
	var st := AudioStreamOggVorbis.load_from_file(yol)
	var pb := st.instantiate_playback()
	pb.start()
	var oran := float(HZ) / AudioServer.get_mix_rate()
	var r := PackedVector2Array()
	while r.size() < int(st.get_length() * HZ):
		var b := pb.mix_audio(1.0 / oran, 4096)
		if b.is_empty():
			break
		r.append_array(b)
	return r

static func _yaz(yol: String, o: PackedVector2Array) -> void:
	var d := PackedByteArray()
	d.resize(o.size() * 4)
	for i in o.size():
		d.encode_s16(i * 4, int(clampf(o[i].x, -1, 1) * 32767))
		d.encode_s16(i * 4 + 2, int(clampf(o[i].y, -1, 1) * 32767))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.stereo = true
	w.mix_rate = HZ
	w.data = d
	w.save_to_wav(yol)
