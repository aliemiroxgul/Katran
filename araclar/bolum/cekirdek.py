"""Bölüm kurucu çekirdeği: odaları yan yana dizip .tscn ve bot planı üretir.
Her oda işlevi b.x / b.y imlecinden başlar, geometri + bot adımlarını ekler, imleci ilerletir."""
import json, math, os, random

KOK = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
BETIK = {
    "block": "block", "grate": "grate", "lamp": "lamp", "sign": "sign", "crusher": "crusher", "solvent": "solvent",
    "lever": "lever", "door": "door", "zone": "zones", "gozcu": "gozcu", "cokme": "cokme", "damla": "renk_damlasi",
    "fenerci": "fenerci", "guve": "ampul_guve", "gardiyan": "gardiyan", "sicak": "sicak_oda", "kalip": "kalip",
    "su": "su_havuzu", "parkur": "parkur_sayac", "incepres": "ince_pres", "metal": "erimis_metal", "kanca": "vinc_kancasi",
    "pota": "pota", "kilit": "kilit", "takip": "takip_cephesi", "ruzgar": "ruzgar", "kablo": "kivilcim_kablo",
    "karanlik": "karanlik", "sican": "sican", "asansor": "freight_elevator", "menfez": "hot_steam_vent",
    "miknatis": "miknatis", "vakum": "vakum_boru", "buz": "buz_makinesi", "volan": "volan", "firlatici": "firlatici",
    "turbin": "turbin", "testere": "testere", "tesla": "tesla", "ayna": "ayna", "goz": "isik_gozu", "hadde": "hadde",
    "factory": "factory_back", "metro": "metro_back", "sewer": "sewer_back", "tower": "tower_back", "fog": "fog",
    "steam": "steam_vent", "decor": "decor", "creature": "creature", "hud": "hud",
}
TIP = {"block": "StaticBody2D", "grate": "StaticBody2D", "door": "StaticBody2D", "cokme": "StaticBody2D", "lever": "Area2D",
       "zone": "Area2D", "damla": "Area2D", "sicak": "Area2D", "kalip": "Area2D", "menfez": "Area2D", "asansor": "AnimatableBody2D"}


# duvar parçası başına pencere düzeni: (x'ler, boy)
PENCERE = [((210, 850, 1490), (220, 230)), ((120, 700), (300, 200)), ((500, 640, 780, 1500), (110, 230)), ((960,), (420, 240)), ((160, 1180, 1330), (130, 210))]


class V(tuple):
    def __new__(cls, x, y):
        return super().__new__(cls, (x, y))


def say(v):
    return f"{round(v, 3):g}" if abs(v) < 1e5 else str(round(v))


def yaz(v):
    if isinstance(v, bool):
        return "true" if v else "false"
    if isinstance(v, V):
        return f"Vector2({say(v[0])}, {say(v[1])})"
    if isinstance(v, int):
        return str(v)
    if isinstance(v, float):
        s = say(v)
        return s if ("." in s or "e" in s) else s + ".0"
    if isinstance(v, str):
        return json.dumps(v, ensure_ascii=False)
    if isinstance(v, tuple) and v and v[0] == "yol":
        return f'NodePath("../{v[1]}")'
    if isinstance(v, tuple) and v and v[0] == "yollar":
        return "Array[NodePath]([" + ", ".join(f'NodePath("../{a}")' for a in v[1]) + "])"
    if isinstance(v, list) and v and isinstance(v[0], V):
        return "PackedVector2Array(" + ", ".join(f"{say(a)}, {say(b)}" for a, b in v) + ")"
    if isinstance(v, list):
        return "PackedFloat32Array(" + ", ".join(say(a) for a in v) + ")"
    raise TypeError(v)


class Bolum:
    H = 320  # varsayılan tavan yüksekliği

    def __init__(self, no, ad, alt_son, zemin=0, arka="factory", tohum=None, golge=1.0):
        self.no, self.ad, self.alt_son = no, ad, alt_son
        self.zemin, self.arka, self.golge = zemin, arka, golge
        self.x, self.y = 0.0, 0.0
        self.dugum, self.sayac, self.betik = [], {}, set()
        self.oda, self.adim = [], None
        self.damlalar = 0
        self.ymin = self.ymax = 0.0
        self.r = random.Random(tohum if tohum is not None else no)

    # ---- düğüm
    def n(self, tur, onek, x, y, /, ust="World", **o):
        self.sayac[onek] = self.sayac.get(onek, 0) + 1
        ad = f"{onek}{self.sayac[onek]}"
        self.betik.add(tur)
        s = [f'[node name="{ad}" type="{TIP.get(tur, "Node2D")}" parent="{ust}"]', f'script = ExtResource("{tur}")',
             f"position = Vector2({say(x)}, {say(y)})"]
        s += [f"{k} = {yaz(v)}" for k, v in o.items()]
        self.dugum.append("\n".join(s))
        return ad

    def blok(self, x, y, w, h, stil=None, ad="Blok", **o):
        return self.n("block", ad, x, y, size=V(w, h), style=self.zemin if stil is None else stil, **o)

    def taban(self, x, w, y=None, derin=460):
        """Zemin şeridi + altındaki karanlık dolgu."""
        y = self.y if y is None else y
        self.blok(x, y, w, 40, ad="Zemin")
        self.blok(x, y + 40, w, derin, 3, ad="Dolgu")

    def tavan(self, x, w, h=None, y=None):
        h = h or self.H
        y = self.y if y is None else y
        self.blok(x, y - h - 24, w, 24, 8, ad="Tavan")
        self.blok(x, y - h - 624, w, 600, 3, ad="TavanDolgu")

    def cukur(self, x, w, tur="metal", yuz=110):
        """Zemindeki çukur: dibi ve öldüren yüzeyi."""
        self.n("metal" if tur == "metal" else "su", "Metal" if tur == "metal" else "Su", x, self.y + yuz, size=V(w, 200))
        self.blok(x, self.y + yuz + 200, w, 260 - yuz, 3, ad="Dolgu")

    def damla(self, x, y=None, havada=False):
        o = {"zemine_otur": False} if havada else {}
        self.n("damla", "RenkDamla", x, (self.y if y is None else y) - 10, **o)
        self.damlalar += 1

    def lamba(self, x, h=None, **o):
        h = h or self.H
        a = dict(length=float(h + 20), spread_deg=34.0, fixture=3, wire_length=14.0)
        a.update(o)
        return self.n("lamp", "Lamba", x, self.y - h + 14, **a)

    def yazi(self, x, metin, konu="", dy=-215):
        o = {"konu": konu} if konu else {}
        self.n("sign", "Yazi", x, self.y + dy, text=metin, **o)

    # ---- oda / bot
    def ac(self, ad):
        """Yeni oda: başına kontrol noktası, bot planında yeni bölüm."""
        self.n("zone", "Cp", self.x + 40, self.y)
        self.adim = []
        self.oda.append({"ad": ad, "x": self.x + 40, "y": self.y, "adim": self.adim})

    def bot(self, *a):
        self.adim.append(list(a))

    def bitir(self, w, dy=0):
        self.x += w
        self.y += dy
        self.ymin = min(self.ymin, self.y)
        self.ymax = max(self.ymax, self.y)
        self.oda[-1]["son"] = self.x

    # ---- yazım
    def cikis(self):
        X, Y = self.x, self.y
        self.ac("cikis")
        self.taban(X, 420)
        self.tavan(X, 220)
        self.n("grate", "GokIzgara", X + 220, Y - self.H - 12, size=V(100, 12), style=1, shaft=0.0)
        self.blok(X + 320, Y - self.H - 624, 100, 624, 3, ad="TavanDolgu")
        self.blok(X + 420, Y - 1100, 60, 1200, 3, ad="DuvarR")
        self.yazi(X + 120, "Çıkış")
        g = self.n("lamp", "GokIsin", X + 270, Y - self.H - 60, length=480.0, spread_deg=4.0, fixture=2, melts=False, blink=True,
                   beam_width=40.0, intensity=1.1)
        sonraki = f"res://scenes/level_{self.no + 1:02d}.tscn"
        self.n("zone", "Cikis", X + 270, Y, size=V(110, 90), kind=1, next_scene=sonraki, beam_path=("yol", g))
        self.bot("sag", X + 262)
        self.bitir(420)

    def susle(self):
        """Arka duvara süs: çark takımları, zincir, kanca, dipte varil/kalıp, tüten borular. Oda başına bir takım."""
        r = self.r
        for i, o in enumerate(self.oda[1:-1]):
            w = o["son"] - o["x"]
            for _ in range(max(1, int(w / 700))):
                x = o["x"] + r.uniform(60, w - 120); y = o["y"]
                t = r.choice(["disli", "disli", "zincir", "kanca", "yer", "buhar", "zincir"])
                z = dict(shade=0.55, z_index=-2)
                if t == "disli":
                    a = r.uniform(80, 150)
                    self.n("decor", "Sus", x, y - r.uniform(150, 260), art="kare/disli", width=a, spin=r.choice([-1, 1]) * 0.5, **z)
                    self.n("decor", "Sus", x + a * 0.78, y - r.uniform(110, 170), art="kare/disli", width=a * 0.6, spin=-0.8, **z)
                elif t in ("zincir", "kanca"):
                    self.n("decor", "Sus", x, y - self.H + r.uniform(90, 140), art="kare/" + t, width=26.0 if t == "zincir" else 40.0, **z)
                elif t == "yer":
                    self.n("decor", "Sus", o["x"] + r.uniform(20, 60), y, art=r.choice(["kare/varil", "kare/kalip", "kare/varil"]), width=r.uniform(38, 60), shade=0.7, z_index=-2)
                else:
                    self.n("steam", "Buhar", o["x"] + r.uniform(-10, 70), y, width=40.0, rate=4.0, strength=0.35)

    def kaydet(self):
        self.susle()
        W = self.x
        top, alt = self.ymin - 520, self.ymax + 200
        cik = ["[gd_scene format=3]", ""]
        kul = self.betik | {"creature", "hud", self.arka, "fog"}
        for t in sorted(kul):
            cik.append(f'[ext_resource type="Script" path="res://scripts/{BETIK[t]}.gd" id="{t}"]')
        cik.append('[ext_resource type="Shader" path="res://shaders/vignette.gdshader" id="vig"]')
        cik.append("""
[sub_resource type="Environment" id="env"]
background_mode = 3
glow_enabled = true
glow_intensity = 1.1
glow_strength = 1.05
glow_bloom = 0.04
glow_blend_mode = 1
glow_hdr_threshold = 0.95
glow_levels/2 = 0.3
glow_levels/4 = 0.6
glow_levels/6 = 0.35

[sub_resource type="ShaderMaterial" id="vigmat"]
shader = ExtResource("vig")
""")
        cik.append(f'[node name="Level{self.no:02d}" type="Node2D"]\n\n[node name="WorldEnvironment" type="WorldEnvironment" parent="."]\nenvironment = SubResource("env")\n')
        # arka duvar parça parça: ekran dışı parçalar çizilmesin
        x, i, P = -200.0, 0, 1920.0
        boy = alt - top
        while x < W + 200:
            i += 1
            cik.append(f'[node name="Arka{i}" type="Node2D" parent="."]\nscript = ExtResource("{self.arka}")\nposition = Vector2({say(x)}, {say(top)})\nz_index = -5')
            if self.arka == "factory":
                # pencereler her katın hizasında kalsın diye odanın yüksekliğine göre
                yy = self.zemin_y(x + P / 2)
                cik.append(f"size = Vector2({say(P)}, {say(boy)})\nwindows = PackedFloat32Array({', '.join(str(a) for a in PENCERE[(self.no + i) % len(PENCERE)][0])})\nwindow_size = Vector2{PENCERE[(self.no + i) % len(PENCERE)][1]}\nwindow_top = {say(yy - top - 290)}\ntruss_y = {say(yy - top - 300)}\nshade = {yaz(float(self.golge))}")
            elif self.arka == "metro":
                yy = self.zemin_y(x + P / 2)
                cik.append(f"size = Vector2({say(P)}, {say(boy)})\ncolumns = PackedFloat32Array(0, 480, 960, 1440)\nfloors = PackedFloat32Array({say(yy - top)})\nfloor_height = 320.0\nshade = {yaz(float(self.golge))}")
            elif self.arka == "sewer":
                yy = self.zemin_y(x + P / 2)
                cik[-1] = cik[-1].replace(f"{say(top)})", f"{say(yy - 440)})")
                cik.append(f"size = Vector2({say(P)}, 640)\narches = PackedFloat32Array(180, 900, 1500)\npipes = PackedFloat32Array(150, 200)\nmodulate = Color(1.3, 1.3, 1.3, 1)")
            cik.append("")
            x += P
        cik.append('[node name="World" type="Node2D" parent="."]\n')
        for s in self.dugum:
            cik += [s, ""]
        cik.append(f"""[node name="Katran" type="CharacterBody2D" parent="World"]
script = ExtResource("creature")
position = Vector2(60, 0)
z_index = 2

[node name="Camera2D" type="Camera2D" parent="World/Katran"]
position = Vector2(0, -95)
zoom = Vector2(1.35, 1.35)
position_smoothing_enabled = true
position_smoothing_speed = 6.0
limit_left = -60
limit_top = {int(top)}
limit_right = {int(W + 50)}
limit_bottom = {int(alt)}

[node name="FX" type="CanvasLayer" parent="."]
layer = 10

[node name="Vignette" type="ColorRect" parent="FX"]
material = SubResource("vigmat")
anchors_preset = 15
anchor_right = 1.0
anchor_bottom = 1.0
grow_horizontal = 2
grow_vertical = 2
mouse_filter = 2

[node name="HUD" type="Control" parent="FX"]
script = ExtResource("hud")
title = "BÖLÜM {self.no}"
subtitle = {json.dumps(self.ad, ensure_ascii=False)}
end_title = {json.dumps(self.alt_son, ensure_ascii=False)}
end_sub = "Bölüm {self.no} bitti  ·  R  tekrar"
next_title = "{'FİNAL' if self.no == 20 else 'BÖLÜM %d' % (self.no + 1)}"
anchors_preset = 15
anchor_right = 1.0
anchor_bottom = 1.0
grow_horizontal = 2
grow_vertical = 2
mouse_filter = 2
""")
        with open(os.path.join(KOK, "scenes", f"level_{self.no:02d}.tscn"), "w", encoding="utf-8", newline="\n") as f:
            f.write("\n".join(cik))
        d = os.path.join(os.path.dirname(os.path.abspath(__file__)), "plan")
        os.makedirs(d, exist_ok=True)
        with open(os.path.join(d, f"level_{self.no:02d}.json"), "w", encoding="utf-8") as f:
            json.dump({"oda": self.oda, "en": W}, f, ensure_ascii=False)
        return W, len(self.oda), self.damlalar

    def zemin_y(self, x):
        y = 0.0
        for o in self.oda:
            if o["x"] <= x:
                y = o["y"]
        return y
