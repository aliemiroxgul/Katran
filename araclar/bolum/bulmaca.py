"""Tek ekranlık bulmaca odaları -> .tscn ve bot planı.
Oda oyarak çizilir (her yer duvar, bos/dolu dikdörtgenleri: c0, r0, c1, r1; uçlar dahil, karo 40 px).
Her oda kendi boyunda; giriş/çıkış kenarı ile öncekine eklenir. Varlıklar tek harfle anılır (devre girdisi "p !q")."""
import json, os, random
from cekirdek import Bolum, V, KOK, BETIK, TIP, yaz, say

BETIK.update({a: a for a in "namlu yuva yanki temas yansi huzme boru tambur fon cam bolme kutle plaka kumanda surgu sandik tel rol parca terazi surucu ray goz dokum".split()})
TIP.update({"surgu": "StaticBody2D", "kutle": "StaticBody2D", "cam": "StaticBody2D", "sandik": "CharacterBody2D", "rol": "Node"})
BETIK["suseviye"] = "su_seviye"
K = 40
D = os.path.dirname(os.path.abspath(__file__))
KARSI = {"sag": "sol", "sol": "sag", "alt": "ust", "ust": "alt"}


class Dizi(list):
    pass


class E:
    """Varlık: tür, tutturma (zemin/tavan/orta/ust/sol), devre girdisi, dışa verilen alanlar."""
    def __init__(self, tur, /, tut="zemin", girdi="", dx=0, dy=0, **o):
        self.tur, self.tut, self.girdi, self.dx, self.dy, self.o = tur, tut, girdi, dx, dy, o


def plaka(gen=1.6, gerek=1): return E("plaka", gen=float(gen * K), gerek=gerek)
def kumanda(basla=False, **o): return E("kumanda", basla=basla, **o)
def surgu(girdi, boy=2, **o): return E("surgu", "ust", girdi, boy=float(boy * K), **o)
def kapak(girdi, boy=2, **o): return E("surgu", "sol", girdi, boy=float(boy * K), yatay=True, kalin=20.0, **o)
def sandik(dx=0, **o): return E("sandik", dx=dx, **o)
def yazi(metin, konu=""): return E("sign", "orta", text=metin, **({"konu": konu} if konu else {}))
def terazi(ax, dy=0, gen=2.4, gen2=0, asagi=4, yukari=0, makara=9, **o):
    """Sol kefe (c, r) karosunun ÜST yüzünde başlar; dx, dy karo."""
    return E("terazi", "ust", aralik=V(ax * K, dy * K), gen=float(gen * K), gen2=float(gen2 * K), asagi=float(asagi * K), yukari=float(yukari * K), makara=float(makara * K), **o)
def su(gen, yuk, dusuk, girdi="", dondur="", **o):
    """(c, r): havuzun sol üst karosu; yüzey 6 px aşağıda başlar."""
    return E("suseviye", "sol", girdi, dy=6, size=V(gen * K, yuk * K - 6), dusuk=float(dusuk * K), dondur_h=dondur, **o)
def surucu(): return E("surucu")
def fener(yol, kol="", girdi="", boy=10, aci=30.0, isin=0, basla=0, **o): return E("ray", "tavan", girdi, dy=12, yol=float(yol * K), basla=float(basla * K), boy=float(boy * K), aci=aci, isin=float(isin * K), **({"kol": "@" + kol} if kol else {}), **o)
def miknatis(yol, kol="", girdi="", menzil=10, basla=0, **o): return E("ray", "tavan", girdi, dy=12, tur=1, yol=float(yol * K), basla=float(basla * K), menzil=float(menzil * K), **({"kol": "@" + kol} if kol else {}), **o)
def goz(): return E("goz", "orta")
def dokum(adet=1): return E("dokum", adet=adet)
def boru(yol, a, b=(), makas="", hiz=460.0):
    """Ağız (c, r) karosunun ortası; noktalar odanın karo koordinatıyla verilir."""
    return E("boru", "orta", yol_k=[(0, 0)] + list(yol), a_k=list(a), **({"b_k": list(b), "makas_h": makas} if b else {}), hiz=float(hiz))
def tambur(harita, motif=1): return E("tambur", "sol", harita=Dizi(harita), motif=motif)
def kutuk(dx=0): return E("sandik", metal=True, size=V(44, 40), dx=dx)
def namlu(kol="", aci=60, guc=900, **o): return E("namlu", aci=float(aci), guc=float(guc), **({"kol": "@" + kol} if kol else {}), **o)
def yuva(dolu=False): return E("yuva", dolu=dolu)
def yanki(adet=1, azami=12): return E("yanki", adet=adet, azami=float(azami))
def temas(): return E("temas")
def ayna(basla=0, girdi="", ayak=None, yari=False, dx=0):
    """ayak: kumanda ayağının (sütun, satır) farkı (karo); None: elle dönmez. 0 "/", 1 "\\"."""
    return E("yansi", "orta", girdi, dx=dx, basla=basla, elle=ayak is not None, yari=yari, **({"kol": V(ayak[0] * K, (ayak[1] + .5) * K)} if ayak is not None else {}))
def huzme(yon=0, girdi=""): return E("huzme", "orta", girdi, yon_deg=float(yon))
def damla(): return E("damla", dy=-10)
def lamba(boy=8, yon=90, aci=34.0, girdi="", **o):
    a = dict(length=float(boy * K), spread_deg=float(aci), direction_deg=float(yon), fixture=3, wire_length=10.0)
    a.update(o)
    return E("lamp", "tavan" if yon == 90 else "orta", girdi, dy=8 if yon == 90 else 0, **a)
def isin(boy=16, gen=2, yon=90, girdi="", **o): return lamba(boy, yon, girdi=girdi, beam_width=float(gen * K - 6), intensity=1.35, **o)


class Bul(Bolum):
    def __init__(self, no, ad, alt_son, motif=0, arka="factory", golge=1.0, fon=None):
        super().__init__(no, ad, alt_son, arka=arka if fon is None else "fon", golge=golge)
        self.ipucu = []
        self.motif, self.fon, self.kutu, self.hak, self.cizim, self.son_cikis = motif, fon, [], [], [], None

    def oda_kur(self, boy, S, bos, dolu=(), izgara=(), metal=(), su=(), cam=(), yarik=(), hak=1, v=None, coz="", giris=None, cikis=None, isik=None, ipucu=""):
        """giris/cikis: ("sol", satır) ya da ("alt", sütun). isik: (sütun, zemin satırı) bölüm sonu ışını."""
        GEN, YUK = boy
        no = len(self.kutu) + 1
        yer = (self.no, no)
        g = [["#"] * GEN for _ in range(YUK)]
        for h, l in ((".", bos), ("#", dolu), ("=", izgara), ("M", metal), ("W", su), ("C", cam), (".", [(c, r, c + w - 1, r) for c, r, w in yarik])):
            for a, t, c, d in l:
                assert 0 <= a <= c < GEN and 0 <= t <= d < YUK, (yer, "taştı", (a, t, c, d))
                for r in range(t, d + 1):
                    for k in range(a, c + 1): g[r][k] = h
        if giris is None: giris = ("sol", S[1])
        for kenar in (giris if no > 1 else None, cikis):   # kenar geçidi: 2 karo
            if kenar:
                y, i = kenar
                for q in (0, 1):
                    if y == "sol": g[i - q][0] = "."
                    elif y == "sag": g[i - q][GEN - 1] = "."
                    elif y == "alt": g[YUK - 1][i + q] = "."
                    elif y == "ust": g[0][i + q] = "."
        if isik:
            for r in range(0, isik[1] + 1): g[r][isik[0]] = "."
        # ---- yer: önceki odanın çıkışına
        if self.son_cikis is None: ox, oy = 0, 0
        else:
            (y, i), (px, py, pg, ph) = self.son_cikis
            gy, gi = giris
            assert gy == KARSI[y], (yer, "giriş kenarı uymuyor")
            ox, oy = {"sag": (px + pg, py + i - gi), "sol": (px - GEN, py + i - gi), "alt": (px + i - gi, py + ph), "ust": (px + i - gi, py - YUK)}[y]
        for a, b, c, d in self.kutu:
            assert ox >= a + c or a >= ox + GEN or oy >= b + d or b >= oy + YUK, (yer, "oda çakışıyor")
        self.kutu.append((ox, oy, GEN, YUK)); self.hak.append(hak); self.ipucu.append(ipucu)
        self.son_cikis = (cikis, (ox, oy, GEN, YUK)) if cikis else None
        sat = ["".join(s) for s in g]
        self.cizim = sat
        OX, OY = ox * K, oy * K
        on = f"O{no}_"
        self.ozel("kutle", on + "kutle", OX, OY, harita=Dizi(sat), motif=self.motif, tohum=self.no * 31 + no)
        for c, r, w in yarik: self.blok(OX + c * K, OY + r * K, w * K, 18, 8, ad="Yarik")
        for h in "=MWC":
            for (c, r, w, y) in dortgen(sat, h):
                x0, y0 = OX + c * K, OY + r * K
                if h == "=": self.n("grate", "Izgara", x0, y0, size=V(w * K, 12))
                elif h == "C": self.n("cam", "Cam", x0, y0, size=V(w * K, y * K))
                elif h == "M": self.n("metal", "Metal", x0, y0 + 14, size=V(w * K, y * K - 14))
                else: self.n("su", "Su", x0, y0 + 14, size=V(w * K, y * K - 14))
        soz = {}
        for h, (c, r, e) in (v or {}).items():
            assert 0 <= c < GEN and 0 <= r < YUK and (sat[int(r)][int(c)] != "#" or e.tur == "sign"), (yer, h, "duvarın içinde", c, r)
            if e.tut == "zemin" and not getattr(e, "hava", False) and e.tur in ("plaka", "kumanda", "sandik", "damla"):
                assert r + 1 < YUK and sat[int(r) + 1][int(c)] in "#=", (yer, h, "havada")
            soz[h] = (c, r, e)
        def merkez(h):
            c, r, e = soz[h]
            x, y = {"zemin": (c + .5, r + 1), "tavan": (c + .5, r), "orta": (c + .5, r + .5), "ust": (c + .5, r), "sol": (c, r)}[e.tut]
            return OX + x * K + e.dx, OY + y * K + e.dy
        for h, (c, r, e) in soz.items():
            x, y = merkez(h)
            o = {}
            for k, d in e.o.items():
                if k.endswith("_k"):   # karo noktaları -> yerel piksel (ilk (0, 0) düğümün kendisi)
                    o[k[:-2]] = [V(0, 0) if q == (0, 0) else V(OX + (q[0] + .5) * K - x, OY + (q[1] + .5) * K - y) for q in d]
                    continue
                if k.endswith("_h"):   # ikinci devre girdisi
                    for a in d.split(): assert a.strip("!~") in soz, (yer, h, a)
                    if d: o[k[:-2]] = Dizi(["../" + on + a.strip("!~") + ("!" if a[0] == "!" else "~" if a[-1] == "~" else "") for a in d.split()])
                    continue
                o[k] = ("yol", on + d[1:]) if isinstance(d, str) and d.startswith("@") else d
            ham = e.girdi.split()
            dv = Dizi(["../" + on + a.strip("!~") + ("!" if a[0] == "!" else "~" if a[-1] == "~" else "") for a in ham])
            for a in ham: assert a.strip("!~") in soz, (yer, h, "girdi yok", a)
            if ham and e.tur != "lamp": o["girdi"] = dv
            if e.tur == "damla": self.damlalar += 1
            role = {}
            if e.tur == "lamp" and ham: role = {"veya": o.pop("veya", False)}
            self.ozel(e.tur, on + h, x, y, **o)
            if e.tur == "lamp" and ham:
                self.ozel("rol", on + h + "rol", None, None, girdi=dv, hedef=("yol", on + h), **role)
            for a, d in zip(ham, dv):
                if a[-1] == "~": continue
                kx, ky = merkez(a.strip("!~"))
                if soz[a.strip("!~")][2].tut == "zemin": ky -= 8
                hx, hy = x, y
                if e.tur == "surgu": hx, hy = (x - 10, y + 10) if e.o.get("yatay") else (x, y - 12)
                yol = [V(kx, ky)] + ([V(kx, hy)] if abs(kx - hx) > 6 else []) + [V(hx, hy)]
                self.sayac["tel"] = self.sayac.get("tel", 0) + 1
                self.ozel("tel", f"Tel{self.sayac['tel']}", None, None, kaynak=d, yol=yol)
        sx, sy = OX + (S[0] + 0.5) * K, OY + (S[1] + 1) * K
        assert sat[S[1]][S[0]] == "." and sat[S[1] + 1][S[0]] in "#=", (yer, "S havada")
        self.n("zone", "Cp", sx, sy)
        if isik:
            x, y = OX + (isik[0] + .5) * K, OY + (isik[1] + 1) * K
            q = self.n("lamp", "GokIsin", x, OY + 4, length=float(y - OY + 40), spread_deg=4.0, fixture=2, melts=False, blink=True, beam_width=40.0, intensity=1.1)
            self.n("zone", "Cikis", x, y, size=V(44, 90), kind=1, next_scene=f"res://scenes/level_{self.no + 1:02d}.tscn", beam_path=("yol", q))
        self.adim = []
        self.oda.append({"ad": f"o{no}", "x": sx, "y": sy, "adim": self.adim, "kutu": [OX, OY, GEN * K, YUK * K], "hak": hak})
        for t in [t.strip() for t in coz.replace("\n", ";").split(";") if t.strip()]:
            a = t.split()
            if a[0] in ("git", "sag", "sol", "atla"): self.adim.append([a[0], OX + float(a[1]) * K])
            elif a[0] == "zipla": self.adim.append([a[0], float(a[1]), OX + float(a[2]) * K])
            elif a[0] == "kosul": self.adim.append([a[0], t[6:].replace("$", on)])
            elif a[0] == "sagi": self.adim.append([a[0], OX + float(a[1]) * K, t.split(None, 2)[2].replace("$", on)])
            elif a[0] == "tasi": self.adim.append(["kosul", f"px() {a[1]} {OX + float(a[2]) * K}"])
            elif a[0] == "vardi": self.adim.append(["kosul", f"not boru() and px() {a[1]} {OX + float(a[2]) * K}"])
            else: self.adim.append([a[0]] + [float(q) for q in a[1:]])

    def ozel(self, tur, ad, x, y, /, **o):
        self.betik.add(tur)
        s = [f'[node name="{ad}" type="{TIP.get(tur, "Node2D")}" parent="World"]', f'script = ExtResource("{tur}")']
        if x is not None: s.append(f"position = Vector2({say(x)}, {say(y)})")
        s += [f"{k} = {yaz2(v)}" for k, v in o.items()]
        self.dugum.append("\n".join(s))

    def arka_yaz(self, cik, r):
        for i, (ox, oy, w, h) in enumerate(self.kutu):
            W, H = w * K, h * K
            cik.append(f'[node name="Arka{i + 1}" type="Node2D" parent="."]\nscript = ExtResource("{self.arka}")\nposition = Vector2({ox * K}, {oy * K})\nz_index = -5')
            sat = self.haritalar[i]
            if self.arka == "fon":
                cik.append(f"size = Vector2({W}, {H})\ntur = {self.fon}\ntohum = {self.no * 17 + i}")
            if self.arka == "factory":   # pencere yalnız bütünüyle açık duvara
                en = (0, None)
                for pw, ph in r.sample([(4, 6), (5, 5), (3, 7), (6, 4), (3, 4)], 5):
                    for t in range(1, h - ph - 1):
                        xs, c = [], r.randint(1, 3)
                        while c + pw < w:
                            if all(sat[a][b] == "." for a in range(t, t + ph) for b in range(c, c + pw)): xs.append(c); c += pw + 2
                            else: c += 1
                        if len(xs) * pw * ph > en[0]: en = (len(xs) * pw * ph, (xs, t, pw, ph))
                xs, t, pw, ph = en[1] or ([], 2, 3, 4)
                cik.append(f"size = Vector2({W}, {H})\nwindows = PackedFloat32Array({', '.join(str(c * K + 14) for c in xs)})\nwindow_size = Vector2({pw * K - 28}, {ph * K - 28})\nwindow_top = {t * K + 14}.0\ntruss_y = -90.0\nshade = {yaz(float(self.golge))}")
            elif self.arka == "metro":
                cik.append(f"size = Vector2({W}, {H})\ncolumns = PackedFloat32Array({', '.join(str(a) for a in range(160 + 40 * (i % 4), W, 400))})\nfloors = PackedFloat32Array({H})\nfloor_height = 320.0\nshade = {yaz(float(self.golge))}")
            elif self.arka == "sewer":
                cik.append(f"size = Vector2({W}, {H})\narches = PackedFloat32Array({', '.join(str(a) for a in range(100 + 60 * (i % 3), W - 200, 460))})\npipes = PackedFloat32Array({90 + 40 * (i % 3)}, {200 + 60 * (i % 2)})\nmodulate = Color(1.9, 1.9, 1.9, 1)")
            cik.append("")

    def kaydet(self):
        self.haritalar = []
        for s in self.dugum:
            if "_kutle\"" in s: self.haritalar.append(json.loads("[" + s.split("harita = PackedStringArray(")[1].split(")")[0] + "]"))
        kut = [(a * K, b * K, c * K, d * K) for a, b, c, d in self.kutu]
        self.dugum.insert(0, '[node name="Bolme" type="Node2D" parent="World"]\nscript = ExtResource("bolme")\nodalar = Array[Rect2]([' + ", ".join(f"Rect2({a}, {b}, {c}, {d})" for a, b, c, d in kut) + f'])\nhaklar = PackedInt32Array({", ".join(map(str, self.hak))})\nipuclari = {yaz2(Dizi(self.ipucu))}')
        self.betik.add("bolme")
        cik = ["[gd_scene format=3]", ""]
        for t in sorted(self.betik | {"creature", "hud", self.arka}):
            cik.append(f'[ext_resource type="Script" path="res://scripts/{BETIK[t]}.gd" id="{t}"]')
        cik.append('[ext_resource type="Shader" path="res://shaders/vignette.gdshader" id="vig"]')
        cik.append(open(os.path.join(D, "ortam.txt"), encoding="utf-8").read())
        cik.append(f'[node name="Level{self.no:02d}" type="Node2D"]\n\n[node name="WorldEnvironment" type="WorldEnvironment" parent="."]\nenvironment = SubResource("env")\n')
        self.arka_yaz(cik, random.Random(self.no))
        cik.append('[node name="World" type="Node2D" parent="."]\n')
        for s in self.dugum: cik += [s, ""]
        x0, y0 = min(a for a, *_ in kut), min(b for _, b, *_ in kut)
        x1, y1 = max(a + c for a, _, c, _ in kut), max(b + d for _, b, _, d in kut)
        son = open(os.path.join(D, "son.txt"), encoding="utf-8").read()
        for a, b in {"@BX": say(self.oda[0]["x"]), "@BY": say(self.oda[0]["y"]), "@X0": x0 - 900, "@X1": x1 + 900, "@Y0": y0 - 900, "@Y1": y1 + 900, "@NO": self.no,
                     "@ALT": json.dumps(self.ad, ensure_ascii=False), "@SON": json.dumps(self.alt_son, ensure_ascii=False),
                     "@SNR": "FİNAL" if self.no == 20 else f"BÖLÜM {self.no + 1}"}.items():
            son = son.replace(a, str(b))
        cik.append(son)
        with open(os.path.join(KOK, "scenes", f"level_{self.no:02d}.tscn"), "w", encoding="utf-8", newline="\n") as f: f.write("\n".join(cik))
        with open(os.path.join(D, "plan", f"level_{self.no:02d}.json"), "w", encoding="utf-8") as f: json.dump({"oda": self.oda, "en": x1}, f, ensure_ascii=False)
        return len(self.oda), self.damlalar


def dortgen(sat, h):
    acik, son = {}, []
    for r, s in enumerate(sat + ["." * len(sat[0])]):
        ser, c = set(), 0
        while c < len(s):
            if s[c] == h:
                b = c
                while c < len(s) and s[c] == h: c += 1
                ser.add((b, c - b))
            else: c += 1
        for k in [k for k in acik if k not in ser]: son.append((k[0], acik[k], k[1], r - acik.pop(k)))
        for k in ser: acik.setdefault(k, r)
    return son


def yaz2(v):
    if isinstance(v, Dizi): return "PackedStringArray(" + ", ".join(json.dumps(a, ensure_ascii=False) for a in v) + ")"
    return yaz(v)
