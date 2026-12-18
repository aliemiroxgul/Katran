"""Önsöz sahnesini (scenes/level_00.tscn) yerleşim tablosundan üretir.

    python sanat/araclar/onsoz_uret.py

Fikir (ZITLIK.md): aynı sokak, iki kural. Ak (normal: ışık korur, karanlık dondurur) sağa yürür,
son lambanın altındaki birikintide yansımasına düşer, Katran olur (zıt: ışık eritir) ve aynı sokağı
geri yürür; başta üstünden geçtiği ızgaradan bu kez ışıkta eriyerek logara iner -> Bölüm 1.
Yazı yok: kural mekânla anlatılır.
"""
import os

KOK = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))

EXT = ["block", "grate", "lamp", "zone", "city", "creature", "hud", "decor", "fog", "birikinti", "guve", "steam"]
YOL = {"block": "block.gd", "grate": "grate.gd", "lamp": "lamp.gd", "zone": "zones.gd", "city": "city.gd",
       "creature": "creature.gd", "hud": "hud.gd", "decor": "decor.gd", "fog": "fog.gd",
       "birikinti": "birikinti.gd", "guve": "guve.gd", "steam": "steam_vent.gd"}

# Lambalar: x, ışık boyu. Kafa y=-250, direk ayağı yerde.
LAMBA = [("L0", 150), ("L1", 560), ("L2", 960), ("L3", 1500), ("L4", 2150)]
IZGARA_X = 560          # L1'in altında: Ak üstünden yürür, Katran eriyip geçer
SAG = 2420
SOL = -120

out = []
def node(ad, tip, parent, **kv):
    s = '[node name="%s" type="%s"%s]\n' % (ad, tip, '' if parent is None else ' parent="%s"' % parent)
    for k, v in kv.items():
        s += "%s = %s\n" % (k, v)
    out.append(s)

def v2(x, y):
    return "Vector2(%s, %s)" % (float(x), float(y))

def blok(ad, x, y, w, h, stil):
    node(ad, "StaticBody2D", "World", script='ExtResource("block")', position=v2(x, y), size=v2(w, h), style=stil)

ORAN = {"bank": 212 / 419, "firin": 297 / 422, "bisiklet": 277 / 431, "posta": 297 / 136, "durak": 358 / 104,
        "saksi": 217 / 166, "kedi": 114 / 199, "bahce_duvar": 167 / 584}

def suslu(ad, art, x, taban, w, shade=1.0, z=None):
    """taban: süsün oturduğu y (0 = sokak). Decor alt kenarından çizilir; 2 px gömülür ki havada durmasın."""
    y = taban + 2
    kv = dict(script='ExtResource("decor")', position=v2(x, y), art='"%s"' % art, width=float(w), shade=shade)
    if z is not None:
        kv["z_index"] = z
    node(ad, "Node2D", "World", **kv)

basl = "[gd_scene format=3]\n\n"
for e in EXT:
    basl += '[ext_resource type="Script" path="res://scripts/%s" id="%s"]\n' % (YOL[e], e)
basl += '[ext_resource type="Shader" path="res://shaders/vignette.gdshader" id="vig"]\n\n'
basl += """[sub_resource type="Environment" id="env"]
background_mode = 3
glow_enabled = true
glow_intensity = 1.1
glow_strength = 1.05
glow_bloom = 0.05
glow_blend_mode = 1
glow_hdr_threshold = 0.95
glow_levels/2 = 0.4
glow_levels/4 = 0.7
glow_levels/6 = 0.45

[sub_resource type="ShaderMaterial" id="vigmat"]
shader = ExtResource("vig")

"""
node("Level00", "Node2D", None, **{"metadata/ters_baslar": "true"})
node("WorldEnvironment", "WorldEnvironment", ".", environment='SubResource("env")')
# normal bir mahalle gecesi: çok pencere yanık, şimşek yok, yağmur yok
node("FarCity", "Parallax2D", ".", scroll_scale=v2(0.2, 1))
node("City", "Node2D", "FarCity", script='ExtResource("city")', seed_value=11, x_from=-1200, x_to=4200,
     h_min=240, h_max=520, shade=0.05, lit_chance=0.32, sky="true", moon=v2(1400, -560), z_index=-20)
node("NearCity", "Parallax2D", ".", scroll_scale=v2(0.55, 1))
node("City", "Node2D", "NearCity", script='ExtResource("city")', painted="true", painted_height=620.0,
     seed_value=5, x_from=-900, x_to=4200, h_min=150, h_max=360, shade=0.08, lit_chance=0.4, z_index=-15)
node("Haze", "Node2D", "NearCity", script='ExtResource("fog")', position=v2(-900, -600), size=v2(5200, 600),
     density=0.3, value=0.3, noise_scale=0.0022, drift=v2(6, 0), fade_top=0.85, fade_bottom=0.02, z_index=-15)
node("World", "Node2D", ".")

# zemin: ızgaranın altında boşluk + kısa logar boşluğu
blok("WallL", SOL - 360, -700, 40, 800, 3)
blok("WallR", SAG + 320, -700, 40, 800, 3)   # kadraj dışı: sokak devam ediyor gibi
blok("StreetL", SOL - 320, 0, IZGARA_X - 50 - SOL + 320, 40, 0)
blok("StreetR", IZGARA_X + 50, 0, SAG + 320 - IZGARA_X - 50, 40, 0)
blok("ShaftL", IZGARA_X - 90, 40, 40, 120, 3)
blok("ShaftR", IZGARA_X + 50, 40, 40, 120, 3)
blok("ShaftFloor", IZGARA_X - 90, 160, 180, 40, 3)
node("Izgara", "StaticBody2D", "World", script='ExtResource("grate")', position=v2(IZGARA_X - 50, 0), size=v2(100, 12), style=0, shaft=24)
node("Logar", "Area2D", "World", script='ExtResource("zone")', position=v2(IZGARA_X, 150), kind=1,
     size=v2(100, 90), next_scene='"res://scenes/level_01.tscn"', yukselerek="false")

# karanlık aralıklardaki engeller: alçak bahçe duvarı (zıpla), kasalar (Katran dönerken gölge verir)
blok("Duvar", 1220, -46, 120, 46, 1)
suslu("DuvarSus", "kare/bahce_duvar", 1280, 0, 150)
blok("Kasa1", 1780, -56, 56, 56, 2)
blok("Kasa2", 1836, -56, 56, 56, 2)
blok("Kasa3", 1808, -112, 56, 56, 2)
blok("Kasa4", 1380, -56, 56, 56, 2)
blok("Kasa5", 1060, -56, 56, 56, 2)

# lambalar + güveler + kontrol noktaları
for ad, x in LAMBA:
    node(ad, "Node2D", "World", script='ExtResource("lamp")', position=v2(x, -250), length=300.0, spread_deg=44.0,
         fixture=0, post_base=v2(-56, 250))
    node("Guve" + ad[1:], "Node2D", "World", script='ExtResource("guve")', position=v2(x, -262), adet=3 if ad != "L4" else 4,
         lamba_path='NodePath("../%s")' % ad)
    node("K" + ad[1:], "Area2D", "World", script='ExtResource("zone")', position=v2(x, 0), size=v2(60, 80), kural=1)
# Katran'ın dönüş yolu: gölgede kontrol noktaları
for i, x in enumerate((1920, 1180, 760)):
    node("KK%d" % i, "Area2D", "World", script='ExtResource("zone")', position=v2(x, 0), size=v2(60, 120), kural=2)

# önsöz sokağının süsleri (normal hayat)
suslu("Bank", "kare/bank", 1000, 0, 130)
suslu("Kedi", "kare/kedi", 990, -30, 48)
suslu("Bisiklet", "kare/bisiklet", 300, 0, 110)
suslu("Posta", "kare/posta", 740, 0, 40)
suslu("Durak", "kare/durak", 1600, 0, 34)
suslu("Firin", "kare/firin", 1680, 0, 190, 1.0, -1)
suslu("Saksi1", "kare/saksi", 1710, 0, 34)
suslu("Saksi2", "kare/saksi", 2030, 0, 30)
node("Birikinti", "Node2D", "World", script='ExtResource("birikinti")', position=v2(2150, -3), width=230.0,
     donusum="true", sonra_nokta=v2(-230, 3))

node("Katran", "CharacterBody2D", "World", script='ExtResource("creature")', position=v2(120, 0), z_index=2)
node("Camera2D", "Camera2D", "World/Katran", position=v2(0, -70), zoom=v2(1.3, 1.3), position_smoothing_enabled="true",
     position_smoothing_speed=6.0, limit_left=SOL, limit_top=-700, limit_right=SAG, limit_bottom=260)

node("FX", "CanvasLayer", ".", layer=10)
node("Vignette", "ColorRect", "FX", material='SubResource("vigmat")', anchors_preset=15, anchor_right=1.0,
     anchor_bottom=1.0, grow_horizontal=2, grow_vertical=2, mouse_filter=2)
node("HUD", "Control", "FX", script='ExtResource("hud")', title='"YANSIMA"', subtitle='""', title_sure=2.6, end_title='""', end_sub='""',
     anchors_preset=15, anchor_right=1.0, anchor_bottom=1.0, grow_horizontal=2, grow_vertical=2, mouse_filter=2)

with open(os.path.join(KOK, "scenes", "level_00.tscn"), "w", encoding="utf-8", newline="\n") as f:
    f.write(basl + "\n".join(out))
print("yazildi scenes/level_00.tscn")
