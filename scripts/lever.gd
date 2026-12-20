@tool
extends Area2D
class_name Lever
## Duvar kolu. Yalnız katı beden çekebilir (sıvının eli yok).

## Çekilince: bulmaca yöneticileri (mühür, iki aşamalı kilit) dinler.
signal state_changed(active: bool)

@export var door_path: NodePath
## Şalter: çekilince bu lambaları kapatır (power_on = true ise yakar).
@export var lamp_paths: Array[NodePath] = []
@export var power_on := false
## "salter": trafo şalteri görünümü (kare/salter_kutu + kare/salter_kol).
@export var look := ""
## Son şalter: çekilince lambalar sırayla söner, sonra bölüm (oyun) biter.
@export var finish_level := false
@export var finish_delay := 2.4
## Son şalterden sonra bu sahneye geçilir (boşsa bölüm sonu kartı). Önünde ara sahne varsa o oynar.
@export_file("*.tscn") var next_scene := ""
## Sırayla sönme aralığı (sn). 0 ise hepsi birden.
@export var cascade := 0.0

var pulled := false
var _player: Creature = null
var _angle := -0.65
var _kiv: Array[Dictionary] = []
var _parla := 0.0
var _ogret := false   # "E çek" yazısı yalnız ilk iki kolda

func _ready() -> void:
	add_to_group("kalici")
	collision_layer = 0
	collision_mask = 4
	var cs := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = 48.0
	cs.shape = c
	cs.position = Vector2(0, -22)
	add_child(cs)
	body_entered.connect(_on_enter)
	body_exited.connect(_on_exit)

func _on_enter(b: Node) -> void:
	if b is Creature:
		_player = b
		_ogret = Oyun.ogret_izin("kol_e", Oyun.ogret_kaynak(self))

func _on_exit(b: Node) -> void:
	if b == _player:
		_player = null

func _process(_delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_parla = maxf(0.0, _parla - _delta * 3.0)
	for k in _kiv:
		k["v"] = k["v"] + Vector2(0, 700.0 * _delta)
		k["p"] = k["p"] + k["v"] * _delta
		k["l"] = k["l"] - _delta
	_kiv = _kiv.filter(func(k): return k["l"] > 0.0)
	if _player and not pulled and Oyun.tus("interact") and _player.form == Creature.Form.SOLID:
		pulled = true
		_player.facing = signf(global_position.x - _player.global_position.x) if absf(global_position.x - _player.global_position.x) > 2.0 else _player.facing
		_player.play_pull()
		Ses.cal("kol", global_position)
		if look == "salter":
			Ses.cal("salter", global_position)
		create_tween().tween_property(self, "_angle", 0.65, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		# çekilince kontaktan kıvılcım
		_parla = 1.0
		Pal.add_shake(1.5)
		for i in 14:
			_kiv.append({"p": Vector2(0, -40), "v": Vector2.from_angle(randf_range(-PI, 0.0)) * randf_range(80, 240), "l": randf_range(0.5, 0.9)})
		_hedef_ac()
		if finish_level:
			_player.kilitli = true   # final: ışıklar sönerken oyuncu dolaşamaz, geri dönemez
		_switch_lamps()
	queue_redraw()

func _hedef_ac() -> void:
	var d := get_node_or_null(door_path)
	if d and d.has_method("open"):
		d.open()
	elif d and d.has_method("activate"):
		d.activate()
	state_changed.emit(true)

## Kontrol noktası kaydı (Oyun.nokta_kaydet): çekilmiş kol yazılır.
func kayitta_mi() -> bool:
	return pulled and not finish_level

## Kayıttan devam: kol önceki oturumda çekilmişti. Animasyonsuz uygulanır.
func kayittan() -> void:
	if pulled or finish_level:
		return
	pulled = true
	_angle = 0.65
	_hedef_ac()
	for lp in lamp_paths:
		var l := get_node_or_null(lp)
		if l and l.has_method("set_power"):
			l.set_power(power_on)

func _switch_lamps() -> void:
	var p := _player
	for lp in lamp_paths:
		var l := get_node_or_null(lp)
		if l and l.has_method("set_power"):
			l.set_power(power_on)
			if cascade > 0.0:
				Pal.add_shake(1.2)
				await get_tree().create_timer(cascade, false).timeout
	if finish_level and is_instance_valid(p):
		await get_tree().create_timer(finish_delay, false).timeout
		if is_instance_valid(p):
			if next_scene != "" and ResourceLoader.exists(next_scene):
				Oyun.git(next_scene, 1.4)
			else:
				p.finish()

func _draw() -> void:
	if _parla > 0.0:
		Ciz.daire(self, Vector2(0, -40), 8.0 + 30.0 * (1.0 - _parla), Pal.g(2.0, 0.3 * _parla))
	for k in _kiv:
		var p: Vector2 = k["p"]
		draw_line(p, p - (k["v"] as Vector2) * 0.025, Pal.g(2.6, k["l"]), 1.2, true)
	if look == "salter" and Pal.tex("kare/salter_kutu"):
		_draw_breaker()
		_draw_hint()
		return
	var t := Pal.tex("kare/kol_asagi" if pulled else "kare/kol_yukari")
	if t:
		var h := 50.0
		var w := h * t.get_width() / t.get_height()
		draw_texture_rect(t, Rect2(-w * 0.5, -h - 6, w, h), false)
		if pulled:
			Ciz.daire(self, Vector2(0, -h - 14), 2.5, Pal.g(Pal.NEON * 1.2))
		_draw_hint()
		return
	draw_rect(Rect2(-14, -10, 28, 10), Pal.g(0.22))
	Ciz.cerceve(self, Rect2(-14, -10, 28, 10), Pal.g(0.4), 1.5)
	var pivot := Vector2(0, -10)
	var tip := pivot + Vector2.from_angle(-PI * 0.5 + _angle) * 30.0
	draw_line(pivot, tip, Pal.g(0.55), 3.0, true)
	Ciz.daire(self, pivot, 4.0, Pal.g(0.35))
	Ciz.daire(self, tip, 4.5, Pal.g(Pal.NEON if pulled else 0.8))
	_draw_hint()

func _draw_hint() -> void:
	if _player and not pulled and _ogret:
		var font := Pal.font(600)
		var txt := "E  çek" if _player.form == Creature.Form.SOLID else "Önce katılaş"
		draw_string_outline(font, Vector2(-80, -62), txt, HORIZONTAL_ALIGNMENT_CENTER, 160, 17, 5, Color(0, 0, 0, 0.85))
		draw_string(font, Vector2(-80, -62), txt, HORIZONTAL_ALIGNMENT_CENTER, 160, 17, Pal.g(1.35))

func _draw_breaker() -> void:
	var box := Pal.tex("kare/salter_kutu")
	var h := 96.0
	var w := h * box.get_width() / box.get_height()
	var top := -h - 8.0
	draw_texture_rect(box, Rect2(-w * 0.5, top, w, h), false)
	# kol: kutunun ön yüzündeki pime takılı, yukarı (açık) -> aşağı (kapalı) döner
	var pivot := Vector2(w * 0.12, top + h * 0.5)
	var kol := Pal.tex("kare/salter_kol")
	if kol:
		var kh := 54.0
		var kw := kh * kol.get_width() / kol.get_height()
		# dokuda tutamak yukarıda, delik altta: deliği pime oturt
		draw_set_transform(pivot, (_angle + 0.65) / 1.3 * 2.6, Vector2.ONE)
		draw_texture_rect(kol, Rect2(-kw * 0.5, -kh * 0.9, kw, kh), false)
		draw_set_transform(Vector2.ZERO)
	var c := Vector2(-w * 0.28, top + 8.0)
	Ciz.daire(self, c, 2.5, Pal.g(Pal.NEON * 1.2 if pulled else 0.25))
