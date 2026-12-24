"""Oda kataloğu. Ölçüler: zıplama ~100 px yukarı, ~175 px ileri; katı hız 240, sıvı 150, gaz 140 (yükseliş 120)."""
from cekirdek import V
import math


def itme(dx, dy, vy=-760.0, g=1500.0):
    """dx,dy uzağa düşüren fırlatma hızı (dy negatif: yukarı)."""
    t = (-vy + math.sqrt(vy * vy + 2 * g * dy)) / g
    return V(dx / t, vy)


# ================================================================== ortak

def giris(b, metin=None, w=420):
    b.ac("giris")
    b.blok(-80, -1300, 80, 1700, 3, ad="DuvarL")
    b.taban(b.x, w); b.tavan(b.x, w)
    b.lamba(b.x + 250, melts=False, intensity=0.5)
    if metin:
        b.yazi(b.x + 210, metin)
    b.bot("sag", b.x + w - 20)
    b.bitir(w)


def duz(b, w=220, damla=False, isik=True):
    """Nefes payı: güvenli kısa koridor."""
    b.taban(b.x, w); b.tavan(b.x, w)
    if isik:
        b.lamba(b.x + w / 2, melts=False, intensity=0.4)
    if damla:
        b.damla(b.x + w / 2)
    b.x += w


def lambalar(b, n=3, ara=250, on=2.0, off=2.2, burn=1.7, damla=False):
    """Vardiya lambaları: sönünce geç, aralardaki kasaların gölgesinde bekle."""
    X, Y = b.x, b.y; w = 150 + n * ara
    b.ac("lambalar"); b.taban(X, w); b.tavan(X, w)
    b.yazi(X + 90, "Işıklar sönünce geç", "isik")
    for i in range(n):
        lx = X + 200 + i * ara
        l = b.lamba(lx, cycle_on=on, cycle_off=off, cycle_phase=round(i * 1.3 % (on + off), 2), burn=burn)
        b.bot("git", lx - 122); b.bot("kosul", f'kapali("{l}", 0.95)'); b.bot("sag", lx + 112)
        if damla and i == n - 1:
            b.damla(lx)
    b.bitir(w)


def presler(b, n=3, ara=170, damla=False):
    """Pres koridoru: sıra sıra inen presler; ezilirsen sıvılaşırsın."""
    X, Y = b.x, b.y; h = b.H; w = 180 + n * ara
    b.ac("presler"); b.taban(X, w); b.tavan(X, w)
    for i in range(n):
        px = X + 180 + i * ara
        p = b.n("crusher", "Pres", px, Y - h, width=84.0, rest_bottom=float(h - 150), low_bottom=float(h - 16), wait_up=1.3, hold=0.5,
                up_time=0.7, phase=round(i * 0.85 % 2.6, 2))
        b.bot("git", px - 78); b.bot("kosul", f'pres_bos("{p}", 0.65)'); b.bot("sag", px + 72)
    if damla:
        b.damla(X + 180 + (n - 1) * ara)
    b.bitir(w)


def sizma(b, tunel=130, damla=False):
    """Lambada eri, duvarın dibindeki yarıktan sız."""
    X, Y = b.x, b.y; h = b.H; w = 420 + tunel
    b.ac("sizma"); b.taban(X, w); b.tavan(X, w)
    b.lamba(X + 190, burn=1.6)
    b.yazi(X + 110, "Eri, yarıktan sız", "sizma")
    b.blok(X + 340, Y - h, tunel, h - 22, 8, ad="Yarik")
    if damla:
        b.damla(X + 340 + tunel / 2)
    b.bot("git", X + 190); b.bot("form", 1); b.bot("sag", X + 340 + tunel + 40); b.bot("form", 0)
    b.bitir(w)


def kanal(b, mesafe=300, pota=False, tur="metal", hiz=95.0):
    """Erimiş metal kanalı: vinç plakasına binip geç. Pota arada bir akkor metal döker."""
    X, Y = b.x, b.y; h = b.H; g = mesafe + 160; w = 200 + g + 60
    b.ac("kanal"); b.taban(X, 200); b.taban(X + 200 + g, 60); b.tavan(X, w); b.cukur(X + 200, g, tur)
    k = b.n("kanca", "Kanca", X + 280, Y - h + 12, mesafe=float(mesafe), hiz=hiz, bekle=1.3, plaka_y=float(h - 12))
    b.bot("git", X + 178)
    b.bot("kosul", f'sol_uc("{k}", 0.75)'); b.bot("atla", X + 280); b.bot("kanca", k, 0)
    b.bot("atla", X + 200 + g + 34)
    b.bitir(w)


def cokme(b, n=4, damla=False, tur="metal"):
    """Çürük köprü: bastığın kalas çöker, durma."""
    X, Y = b.x, b.y; ara = 165; g = n * ara + 60; w = 140 + g + 90
    b.ac("cokme"); b.taban(X, 140); b.taban(X + 140 + g, 90); b.tavan(X, w); b.cukur(X + 140, g, tur)
    b.yazi(X + 120, "Kalaslar çürük · durma", "curuk")
    b.bot("git", X + 118)
    for i in range(n):
        cx = X + 140 + 62 + i * ara + 45
        b.n("cokme", "Kalas", cx - 48, Y, size=V(96, 14), style=10, delay=0.55, regrow=4.0)
        b.bot("atla", cx)
    if damla:
        b.damla(X + 202 + ara + 45, Y - 70, havada=True)
    b.bot("atla", X + 140 + g + 45)
    b.bitir(w)


def parkur(b, n=6, sure=16.0):
    """Zamana karşı: suya batıp çıkan ince preslerin üstünden atla."""
    X, Y = b.x, b.y; ara = 128; g = n * ara + 70; w = 150 + g + 90
    b.ac("parkur"); b.taban(X, 150); b.taban(X + 150 + g, 90); b.tavan(X, w); b.cukur(X + 150, g, "su")
    p = b.n("parkur", "Parkur", X + 150, Y, genislik=float(g), sure=float(sure))
    b.bot("git", X + 126)
    for i in range(n):
        lx = 100 + i * ara
        ad = b.n("incepres", f"Ince", lx, 0, ust=f"World/{p}", width=54.0, wait_up=2.1, phase=round((2.0 - i * 0.7) % 3.9, 2))
        b.bot("kosul", f'ince("../{p}/{ad}", 0.55, 0.5)'); b.bot("atla", X + 150 + lx)
    b.bot("atla", X + 150 + g + 40)
    b.bitir(w)


def sicak_kol(b, damla=False):
    """Sıcak oda: kalıpta dökül, soğumadan kola yetiş."""
    X, Y = b.x, b.y; h = b.H; w = 780
    b.ac("sicak_kol"); b.taban(X, w); b.tavan(X, w)
    b.n("sicak", "SicakOda", X + 370, Y, size=V(500, h - 20))
    b.n("kalip", "Kalip", X + 190, Y, yon=1, silindir=80.0)
    d = b.n("door", "Kapi", X + 630, Y - h, size=V(44, h), art="kare/kepenk")
    b.n("lever", "Kol", X + 520, Y, door_path=("yol", d))
    if damla:
        b.damla(X + 420)
    b.bot("git", X + 186); b.bot("kosul", f"px() > {X + 215:g} and not _p.kilitli"); b.bot("git", X + 520); b.bot("e")
    b.bot("kosul", f'n("{d}").open_amount > 0.9'); b.bot("sag", X + 730); b.bot("form", 0)
    b.bitir(w)


def anahtar(b, pres=2, damla=False):
    """Anahtar kalıbı: anahtar biçiminde dökül, preslere yakalanmadan kilide yetiş."""
    X, Y = b.x, b.y; h = b.H; w = 420 + pres * 170 + 170
    b.ac("anahtar"); b.taban(X, w); b.tavan(X, w)
    b.n("sicak", "SicakOda", X + 90 + (w - 260) / 2, Y, size=V(w - 260, h - 20))
    b.n("kalip", "Kalip", X + 190, Y, yon=1, silindir=80.0, anahtar=True, koruma=8.0)
    b.bot("git", X + 186); b.bot("kosul", f"px() > {X + 215:g} and not _p.kilitli")
    for i in range(pres):
        px = X + 360 + i * 170
        p = b.n("crusher", "Pres", px, Y - h, width=80.0, rest_bottom=float(h - 150), low_bottom=float(h - 16), wait_up=1.5, phase=round(i * 1.1, 2))
        b.bot("git", px - 78); b.bot("kosul", f'pres_bos("{p}", 0.6)'); b.bot("sag", px + 70)
    dx = X + w - 150
    d = b.n("door", "Kapi", dx, Y - h, size=V(44, h), art="kare/kepenk")
    b.n("kilit", "Kilit", dx - 34, Y - 62, kapi_path=("yol", d))
    b.bot("git", dx - 40); b.bot("kosul", f'n("{d}").open_amount > 0.9'); b.bot("sag", dx + 110); b.bot("form", 0)
    b.bitir(w)


def ocak_cik(b, dy=300, damla=False):
    """Ocakta eri, buhar ol, ızgaradan üst kata çık."""
    X, Y = b.x, b.y; w = 860; cx = X + 330; y1 = Y - dy
    b.ac("ocak"); b.taban(X, 520)
    b.yazi(X + 130, "Ocakta eri, buhar ol, yüksel", "ocak", dy=-170)
    b.blok(cx - 126, Y - 44, 56, 44, 2, ad="Basamak")
    b.blok(cx - 70, Y - 88, 140, 88, 3, ad="OcakGovde")
    b.n("lamp", "Ocak", cx, Y - 28, length=float(dy + 330), spread_deg=70.0, direction_deg=-90.0, fixture=5, intensity=1.2, burn=1.6, mouth=V(0.0, -62.0))
    b.blok(X, y1, cx - 62 - X, 24, 8, ad="Kat"); b.blok(X, y1 - 700, cx - 62 - X, 700, 3, ad="TavanDolgu")
    b.n("grate", "Izgara", cx - 62, y1, size=V(124, 12), style=0, shaft=0.0)
    b.taban(cx + 62, w - 392, y=y1); b.blok(cx + 190, y1 + 500, w - 520, 60, 3, ad="Dolgu")
    b.tavan(cx - 62, w - 268, y=y1)
    if damla:
        b.damla(X + 60)
    b.bot("git", cx - 160); b.bot("atla", cx - 98); b.bot("atla", cx); b.bot("form", 2)
    b.bot("kosul", f"py() < {y1 - 40:g}"); b.bot("sag", cx + 190); b.bot("form", 0); b.bot("kosul", "yerde()")
    b.bitir(w, -dy)


def bant(b, hiz=-150.0, n=2):
    """Ters bant ve presler: durursan geri taşınırsın."""
    X, Y = b.x, b.y; h = b.H; bw = 120 + n * 180; w = 130 + bw + 90
    b.ac("bant"); b.taban(X, 130); b.taban(X + 130 + bw, 90); b.tavan(X, w)
    b.n("block", "Bant", X + 130, Y, size=V(bw, 40), style=7, belt_speed=float(hiz)); b.blok(X + 130, Y + 40, bw, 460, 3, ad="Dolgu")
    b.yazi(X + 120, "Bant geri çeker, koş", "bant")
    ps = []
    for i in range(n):
        px = X + 250 + i * 180
        ps.append(b.n("crusher", "Pres", px, Y - h, width=76.0, rest_bottom=float(h - 150), low_bottom=float(h - 16), wait_up=2.2, phase=round(i * 0.6, 2)))
    for i, p in enumerate(ps):
        px = X + 250 + i * 180
        b.bot("git" if i == 0 else "bekle", X + 110 if i == 0 else 0.0); b.bot("kosul", f'pres_bos("{p}", {1.1 if i == 0 else 0.0})'); b.bot("sag", px + 60)
    b.bot("sag", X + 130 + bw + 50)
    b.bitir(w)


def karanlik(b, n=3):
    """Zifiri karanlık: yalnız çakan kabloların ışığında yolu gör; ışığı da yakar."""
    X, Y = b.x, b.y; ara = 300; w = 160 + n * ara
    b.ac("karanlik"); b.taban(X, w); b.tavan(X, w, 170)
    for i in range(n):
        kx = X + 200 + i * ara
        k = b.n("kablo", "Kablo", kx, Y - 170, uzunluk=36.0, yaricap=125.0, acik=0.6, bekle_min=1.5, bekle_max=2.2, faz=round(i * 0.4, 2))
        if i % 2:
            b.blok(kx + 128, Y - 34, 44, 34, 2, ad="Kasa")
        b.bot("git", kx - 118); b.bot("kosul", f'not n("{k}").lit() and n("{k}")._sonraki - n("{k}")._t > 1.05')
        if i % 2:
            b.bot("sag", kx + 88); b.bot("atla", kx + 150)
        b.bot("sag", kx + (150 if i % 2 else 140))
    b.n("karanlik", "Karanlik", X, Y - 170, size=V(w, 170))
    b.bitir(w)


def ruzgar(b, g=430):
    """Rüzgâr boşluğu: buhar olursan karşıya taşır."""
    X, Y = b.x, b.y; w = 300 + g + 260
    b.ac("ruzgar"); b.taban(X, 300); b.taban(X + 300 + g, 260); b.tavan(X, w); b.cukur(X + 300, g)
    b.lamba(X + 210, burn=1.9, length=float(b.H + 20))
    b.n("ruzgar", "Ruzgar", X + 300, Y - b.H, size=V(g, b.H + 60), kuvvet=V(330, 40))
    b.bot("git", X + 210); b.bot("form", 2); b.bot("sag", X + 300 + g + 60); b.bot("form", 0); b.bot("kosul", "yerde()"); b.bot("sag", X + w - 60)
    b.bitir(w)


def dusman(b, tur="fenerci", w=900, damla=True):
    """Ak'ın bekçileri: boya fırlat, arkasından sız ya da gölgeden kaç."""
    X, Y = b.x, b.y
    b.ac("dusman_" + tur); b.taban(X, w); b.tavan(X, w)
    m = X + w * 0.55
    b.blok(X + 240, Y - 44, 56, 44, 2, ad="Kasa")
    if tur == "fenerci":
        b.n("fenerci", "Fenerci", m, Y - 10, patrol=V(-190, 190), yon=-1.0)
    elif tur == "gardiyan":
        b.n("gardiyan", "Gardiyan", m, Y - 10, patrol=V(-150, 150), yon=-1.0)
    elif tur == "guve":
        b.n("guve", "Guve", m, Y - 200)
    else:
        b.blok(m - 30, Y - 120, 110, 12, 8, ad="Siper"); b.n("gozcu", "Dron", m - 60, Y - 260, length=290.0, spread_deg=36.0, patrol=V(-190, 200))
    if damla:
        b.damla(X + w - 130)
    b.bot("git", X + 190); b.bot("atla", X + 268); b.bot("sag", X + w - 30)
    b.bitir(w)


def asansor(b, dy=240):
    """Yük asansörü: kolu çek, platforma bin, üst kata çık."""
    X, Y = b.x, b.y; y1 = Y - dy; ax = X + 420; w = 760
    b.ac("asansor"); b.taban(X, ax - 60 - X); b.taban(ax - 60, 122, y=Y + 22, derin=430); b.tavan(X, ax - 62 - X, h=max(b.H, dy + 80))
    b.tavan(ax - 62, w - (ax - 62 - X), y=y1)
    b.taban(ax + 62, w - (ax + 62 - X), y=y1)
    a = b.n("asansor", "Asansor", ax, Y, size=V(112, 20), travel_offset=V(0, -dy), speed=105.0, active=False, mola=1.3)
    b.n("lever", "Kol", X + 230, Y, door_path=("yol", a))
    b.lamba(X + 320, h=300, cycle_on=1.5, cycle_off=2.6, burn=1.5)
    b.bot("git", X + 230); b.bot("e"); b.bot("bekle", 0.4)
    b.bot("git", ax - 95); b.bot("kosul", f'n("{a}")._progress < 0.01'); b.bot("git", ax); b.bot("kosul", f"py() < {y1 + 8:g}"); b.bot("sag", ax + 130)
    b.bitir(w, -dy)


def inis(b, dy=200, damla=False):
    """Basamaklı iniş."""
    X, Y = b.x, b.y; n = max(1, round(dy / 100)); w = 130 + n * 120
    b.ac("inis"); b.taban(X, 130)
    b.tavan(X, w)
    for i in range(n):
        yy = Y + dy * (i + 1) / n
        b.taban(X + 130 + i * 120, 120, y=yy)
    if damla:
        b.damla(X + 190, Y + dy / n)
    b.bot("sag", X + w - 40); b.bot("kosul", "yerde()")
    b.bitir(w, dy)


def sel(b, w=1500):
    """Patlayan borular: sel arkandan geliyor."""
    X, Y = b.x, b.y
    b.ac("sel"); b.taban(X, w); b.tavan(X, w)
    b.n("takip", "Sel", X - 20, Y, tur=0, hazir=True, tetik_x=150.0, tetik_gen=300.0, son_x=float(w - 60), hiz=150.0, gecikme=1.1, boy=360.0, uyari="BORULAR PATLADI · KOŞ!")
    z = []
    x = X + 330; i = 0
    while x < X + w - 260:
        if i % 3 == 2:
            b.blok(x, Y - 72, 60, 72, 2, ad="Kasa")
        else:
            b.blok(x, Y - 44, 56, 44, 2, ad="Kasa")
        z.append(x - 62); x += [230, 260, 300][i % 3]; i += 1
    b.damla(X + 520)
    b.bot("kos", X + w - 25, z)
    b.bitir(w)


# ================================================================== 11 mıknatıs

def mik(b, g=440, lambalar=0, damla=False, yazi=True):
    """Mıknatıs seni havada çukurun üstünden taşır; lamba varsa yolda erimemek için anını seç."""
    X, Y = b.x, b.y; h = b.H; w = 260 + g + 200
    b.ac("mik" + (f"_lamba{lambalar}" if lambalar else "")); b.taban(X, 260); b.taban(X + 260 + g, 200); b.tavan(X, w); b.cukur(X + 260, g)
    m = b.n("miknatis", "Miknatis", X + 200, Y - h + 12, mesafe=float(g + 140), hiz=180.0, bekle=1.5, asim=64.0, boy=260.0)
    if yazi:
        b.yazi(X + 110, "Mıknatıs katıyı kapar\nZıpla: kendini bırak", "miknatis", dy=-190)
    # lamba dönemi = mıknatıs döneminin 3/7'si: her üç geçişten en az biri karanlığa denk gelir
    yol = (g + 140) / 180.0; per = (1.5 * yol + 3.0) * 3 / 7; on = round(per * 0.34, 3)
    ls = []
    for i in range(lambalar):
        lx = g * (i + 1) / (lambalar + 1); u = (60 + lx) / (g + 140)
        t = 0.5 - math.sin(math.asin(1 - 2 * u) / 3)     # smoothstep tersi
        ls.append(b.lamba(X + 260 + lx, cycle_on=on, cycle_off=round(per - on, 3), cycle_phase=round((on + (per - on) / 2 - 1.5 - t * yol) % per, 3), burn=2.6, spread_deg=36.0))
    if damla:
        b.damla(X + 260 + g / 2, Y - 178, havada=True)
    b.bot("git", X + 128)
    b.bot("kosul", f'mik_guvenli("{m}", {str(ls).replace(chr(39), chr(34))})'); b.bot("sag", X + 176)
    b.bot("kosul", f"yerde() and px() > {X + 260 + g:g}"); b.bot("sag", X + w - 40)
    b.bitir(w)


def mik_birak(b, damla=False):
    """Ray çukurun ortasında biter: adanın üstünde kendini bırak, ikinci mıknatısa geç."""
    X, Y = b.x, b.y; h = b.H; w = 260 + 960 + 160
    b.ac("mik_birak"); b.taban(X, 260); b.taban(X + 1220, 160); b.tavan(X, w); b.cukur(X + 260, 960)
    ix = X + 600
    b.blok(ix - 80, Y, 160, 150, 8, ad="Ada")
    m1 = b.n("miknatis", "Miknatis", X + 200, Y - h + 12, mesafe=640.0, hiz=190.0, bekle=1.5, asim=64.0, boy=260.0)
    m2 = b.n("miknatis", "Miknatis", ix + 40, Y - h + 40, mesafe=float(X + 1280 - ix - 40), hiz=190.0, bekle=1.8, asim=64.0, boy=232.0, faz=2.0)
    b.yazi(ix, "Tam adanın üstünde bırak", "mik_birak", dy=-262)
    if damla:
        b.damla(ix - 40, Y)
    b.bot("git", X + 128); b.bot("kosul", f'mik_guvenli("{m1}", [])'); b.bot("sag", X + 176)
    b.bot("kosul", f"px() > {ix - 62:g}"); b.bot("birak", 0)
    b.bot("git", ix - 45)
    b.bot("kosul", f'mik_guvenli("{m2}", [])'); b.bot("sag", ix - 4)
    b.bot("kosul", f"yerde() and px() > {X + 1220:g}"); b.bot("sag", X + w - 40)
    b.bitir(w)


def mik_sutun(b, n=2):
    """Yerinde duran mıknatıslar: çekil, tepede sağa bırak, yüksek basamağa kon."""
    X, Y = b.x, b.y; w = 150 + n * 260 + 60; h = b.H
    b.ac("mik_sutun")
    b.taban(X, 260); b.tavan(X, 260)
    yy = Y
    for i in range(n):
        mx = X + 190 + i * 260
        b.n("miknatis", "Miknatis", mx, yy - h + 12, mesafe=0.0, asim=60.0, boy=262.0, acik=2.6, kapali=1.5, faz=round(i * 1.3, 2))
        x1 = mx + 48; y1 = yy - 125
        son = X + w - x1 if i == n - 1 else 260
        b.taban(x1, son, y=y1); b.tavan(X + 260 + i * 260, son + (x1 - X - 260 - i * 260), y=y1)
        b.bot("git", mx - 90)
        b.bot("kosul", f'fmod(n("Miknatis{b.sayac["Miknatis"]}")._t, 4.1) < 0.6'); b.bot("sag", mx - 26); b.bot("kosul", f"py() < {yy - 172:g} and absf(px() - {mx:g}) < 6")
        b.bot("birak", 1)
        yy = y1
    b.bitir(w, -125 * n)


# ================================================================== 12 vakum

def vak(b, vardiya=False, damla=False):
    """Duvarın arkasına tek yol: eri, borunun ağzına ak."""
    X, Y = b.x, b.y; h = b.H; w = 860
    b.ac("vak" + ("_vardiya" if vardiya else "")); b.taban(X, w); b.tavan(X, w)
    b.lamba(X + 190, burn=1.8)
    b.yazi(X + 100, "Boru yalnız sıvıyı emer", "vakum")
    b.blok(X + 450, Y - h, 50, h, 8, ad="Bolme")
    o = dict(cek_sure=1.5, dur_sure=2.4) if vardiya else {}
    b.n("vakum", "Vakum", X + 380, Y, yol=[V(0, -14), V(0, -210), V(260, -210), V(260, -84)], **o)
    if damla:
        b.damla(X + 560)
    b.bot("git", X + 190); b.bot("form", 1); b.bot("git", X + 378); b.bot("kosul", f"px() > {X + 600:g} and not boru()"); b.bot("form", 0); b.bot("sag", X + w - 40)
    b.bitir(w)


def vak_kol(b, damla=False):
    """Hat yanlış yere gidiyor: önce makası çevir."""
    X, Y = b.x, b.y; h = b.H; w = 1080
    b.ac("vak_kol"); b.taban(X, w); b.tavan(X, w)
    v = b.n("vakum", "Vakum", X + 520, Y, yol=[V(0, -14), V(0, -240), V(-400, -240), V(-400, -90)],
            yol_b=[V(0, -14), V(0, -240), V(330, -240), V(330, -84)])
    b.blok(X + 600, Y - h, 50, h, 8, ad="Bolme")
    b.blok(X + 210, Y - 78, 110, 78, 2, ad="Kasa")
    b.n("lever", "Kol", X + 265, Y - 78, lamp_paths=("yollar", [v]), look="salter")
    b.yazi(X + 330, "Makası çevir", "makas", dy=-265)
    b.lamba(X + 410, burn=1.8, spread_deg=26.0)
    if damla:
        b.damla(X + 700)
    b.bot("git", X + 175); b.bot("atla", X + 250); b.bot("git", X + 265); b.bot("e"); b.bot("bekle", 0.3)
    b.bot("git", X + 410); b.bot("form", 1); b.bot("git", X + 518); b.bot("kosul", f"px() > {X + 700:g} and not boru()"); b.bot("form", 0); b.bot("sag", X + w - 40)
    b.bitir(w)


def vak_zincir(b, damla=False):
    """İki pompa arka arkaya: ilkinden çıkınca katılaşmadan ikinciye yetiş."""
    X, Y = b.x, b.y; h = b.H; w = 1300
    b.ac("vak_zincir"); b.taban(X, w); b.tavan(X, w)
    b.lamba(X + 180, burn=1.8)
    b.blok(X + 420, Y - h, 40, h, 8, ad="Bolme"); b.blok(X + 900, Y - h, 40, h, 8, ad="Bolme")
    b.n("vakum", "Vakum", X + 350, Y, yol=[V(0, -14), V(0, -200), V(180, -200), V(180, -84)], kalan=3.4, cikis=V(60, 60))
    b.n("vakum", "Vakum", X + 830, Y, yol=[V(0, -14), V(0, -200), V(200, -200), V(200, -84)], cek_sure=1.8, dur_sure=1.6)
    # ortadaki lamba: yetişemeyip katılaşan yeniden eriyebilsin
    b.lamba(X + 690, cycle_on=1.8, cycle_off=1.8, burn=2.0)
    if damla:
        b.damla(X + 1080)
    b.bot("git", X + 180); b.bot("form", 1); b.bot("git", X + 348); b.bot("kosul", f"px() > {X + 500:g} and not boru()")
    b.bot("sag", X + 690); b.bot("form", 1); b.bot("git", X + 828); b.bot("kosul", f"px() > {X + 1000:g} and not boru()"); b.bot("form", 0); b.bot("sag", X + w - 40)
    b.bitir(w)


def vak_dikey(b, dy=260):
    """Boru üst kata çıkar."""
    X, Y = b.x, b.y; w = 800; y1 = Y - dy
    b.ac("vak_dikey"); b.taban(X, 460); b.tavan(X, 460, h=dy - 24 if dy > 300 else 236)
    b.lamba(X + 180, h=236, burn=1.8)
    b.blok(X, y1 - 700, 460, 720, 3, ad="TavanDolgu")
    b.taban(X + 460, w - 460, y=y1); b.tavan(X + 460, w - 460, y=y1)
    b.n("vakum", "Vakum", X + 390, Y, yol=[V(0, -14), V(0, -dy - 190), V(170, -dy - 190), V(170, -dy - 84)])
    b.bot("git", X + 180); b.bot("form", 1); b.bot("git", X + 388); b.bot("kosul", f"px() > {X + 500:g} and not boru()"); b.bot("form", 0); b.bot("sag", X + w - 40)
    b.bitir(w, -dy)


# ================================================================== 13 buz

def buz(b, g=480, kasa=0, lamba=False, sure=7.0, damla=False):
    """Suyu dondur, erimeden karşıya kay."""
    X, Y = b.x, b.y; w = 200 + g + 110
    b.ac("buz" + (f"_kasa{kasa}" if kasa else "") + ("_lamba" if lamba else "")); b.taban(X, 200); b.taban(X + 200 + g, 110); b.tavan(X, w); b.cukur(X + 200, g, "su", yuz=8)
    m = b.n("buz", "Buz", X + 200, Y, genislik=float(g), sure=float(sure), kol=V(-70, 0))
    b.yazi(X + 100, "Buz kaygandır, çabuk erir", "buz_y", dy=-235)
    z = []
    for i in range(kasa):
        kx = X + 200 + g * (i + 1) / (kasa + 1)
        b.blok(kx - 22, Y - 42, 44, 260, 8, ad="Direk"); z.append(kx - 92)
    if lamba:
        lx = X + 200 + g * 0.5
        l = b.lamba(lx, cycle_on=1.7, cycle_off=2.6, burn=2.4)
    if damla:
        b.damla(X + 200 + g * 0.5, Y - 120, havada=True)
    b.bot("git", X + 130)
    if lamba:
        b.bot("kosul", f'kapali("{l}", 2.5) or not n("{l}").lit() and kapali("{l}", 2.45)')
    b.bot("e"); b.bot("kosul", f'buz("{m}", 3.0)'); b.bot("kos", X + 200 + g + 50, z)
    b.bitir(w)


def buz_vardiya(b, n=3, damla=False):
    """Kendi vardiyasında donup çözülen havuzlar: adadan adaya."""
    X, Y = b.x, b.y; g = 270; ada = 110; w = 150 + n * (g + ada) + 40
    b.ac("buz_vardiya"); b.taban(X, 150); b.tavan(X, w)
    for i in range(n):
        x0 = X + 150 + i * (g + ada)
        b.cukur(x0, g, "su", yuz=8)
        b.taban(x0 + g, ada + (40 if i == n - 1 else 0))
        m = b.n("buz", "Buz", x0, Y, genislik=float(g), sure=4.2, dongu=True, dongu_ara=1.6, faz=round(i * 1.7, 2))
        b.bot("git", x0 - 34); b.bot("kosul", f'buz("{m}", 2.2)'); b.bot("sag", x0 + g + 40)
        if damla and i == 1:
            b.damla(x0 + g + ada / 2)
    b.bitir(w)


def buz_sicak(b):
    """Sıcak odada tek serin yer buz: üstünde katılaş, soğumadan kola uzan."""
    X, Y = b.x, b.y; h = b.H; w = 1000; g = 300
    b.ac("buz_sicak"); b.taban(X, 330); b.taban(X + 330 + g, w - 330 - g); b.tavan(X, w); b.cukur(X + 330, g, "su", yuz=8)
    b.n("sicak", "SicakOda", X + 530, Y, size=V(560, h - 20))
    m = b.n("buz", "Buz", X + 330, Y, genislik=float(g), sure=8.0, dongu=True, dongu_ara=1.4)
    d = b.n("door", "Kapi", X + 830, Y - h, size=V(44, h), art="kare/kepenk")
    b.n("lever", "Kol", X + 710, Y, door_path=("yol", d))
    b.yazi(X + 190, "Buza değen sıvı donar", "buz_sicak")
    b.bot("git", X + 235); b.bot("kosul", f'buz("{m}", 6.6)'); b.bot("sag", X + 330 + g - 45); b.bot("form", 0); b.bot("sag", X + 690); b.bot("e")
    b.bot("kosul", f'n("{d}").open_amount > 0.9'); b.bot("sag", X + 950); b.bot("form", 0)
    b.bitir(w)


# ================================================================== 14 volan

def volan(b, r=150, hiz=0.6, lamba=False, damla=False):
    """Çarkın sepetine bin, tepeden dolaşıp karşıya in."""
    X, Y = b.x, b.y; g = 2 * r + 130; w = 190 + g + 130; cx = X + 190 + g / 2
    b.ac("volan" + ("_lamba" if lamba else "")); b.taban(X, 190); b.taban(X + 190 + g, 130); b.tavan(X, w, h=r + 190); b.cukur(X + 190, g, yuz=r + 24)
    v = b.n("volan", "Volan", cx, Y, yaricap=float(r), hiz=hiz, adet=4)
    b.yazi(X + 100, "Sepete bin, karşıda in", "volan")
    if lamba:
        b.lamba(cx, h=r + 190, length=230.0, spread_deg=30.0, burn=0.8)
    if damla:
        b.damla(cx, Y - r - 60, havada=True)
    b.bot("git", X + 172); b.bot("volan", v, X + 190, Y, cx + r * 0.72, Y, X + 190 + g + 20); b.bot("sag", X + w - 40)
    b.bitir(w)


def volan_cift(b, damla=False):
    """İki çark arka arkaya, arada dar bir ada."""
    X, Y = b.x, b.y; r = 135; g = 2 * r + 120; ada = 130; w = 180 + 2 * g + ada + 120
    b.ac("volan_cift"); b.taban(X, 180); b.taban(X + 180 + g, ada, derin=300); b.taban(X + 180 + 2 * g + ada, 120); b.tavan(X, w, h=r + 190)
    b.cukur(X + 180, g, yuz=r + 24); b.cukur(X + 180 + g + ada, g, yuz=r + 24)
    for i in range(2):
        x0 = X + 180 + i * (g + ada); cx = x0 + g / 2
        v = b.n("volan", "Volan", cx, Y, yaricap=float(r), hiz=0.7 if i else 0.6, adet=4 - i, faz=i * 0.7)
        b.bot("git", x0 - 18); b.bot("volan", v, x0, Y, cx + r * 0.72, Y, x0 + g + 20)
        if damla and i == 0:
            b.damla(x0 + g + ada / 2)
    b.bot("sag", X + w - 40)
    b.bitir(w)


def volan_yukari(b, dy=200):
    """Çark seni üst kata çıkarır."""
    X, Y = b.x, b.y; r = 150; cx = X + 380; w = 800; y1 = Y - dy; cy = Y - dy / 2
    b.ac("volan_yukari"); b.taban(X, 206); b.cukur(X + 206, 372, yuz=110); b.tavan(X, 206, h=dy + 320)
    b.tavan(X + 206, w - 206, y=y1); b.taban(cx + 198, w - 380 - 198, y=y1)
    v = b.n("volan", "Volan", cx, cy, yaricap=float(r), hiz=0.6, adet=4)
    b.bot("git", X + 188); b.bot("volan", v, X + 206, Y, cx + 84, y1, cx + 215); b.bot("sag", X + w - 40)
    b.bitir(w, -dy)


# ================================================================== 15 mancınık

def fir(b, g=430, iki=False, damla=False):
    """Piston seni çukurun üstünden fırlatır. İki açılıysa ibre doğru yöndeyken bas."""
    X, Y = b.x, b.y; w = 220 + g + 230
    b.ac("fir" + ("_iki" if iki else "")); b.taban(X, 220); b.taban(X + 220 + g, 230); b.tavan(X, w); b.cukur(X + 220, g)
    fx = X + 165; D = g + 55 + 110
    o = {}
    if iki:
        o = dict(itme2=itme(g * 0.45 + 55, 0, -620), degis=1.7)
    f = b.n("firlatici", "Firlatici", fx, Y, itme=itme(D, 0), **o)
    b.yazi(X + 110, "Pistonda dur, fırlatır" if not iki else "İbre uzağı gösterirken bas", "firlatici" if not iki else "ibre", dy=-240)
    if damla:
        v = itme(D, 0); t = 0.5
        b.damla(fx + v[0] * t, Y + v[1] * t + 750 * t * t - 10, havada=True)
    b.bot("git", fx - 78)
    if iki:
        b.bot("kosul", f'n("{f}").hedef() == 0 and fmod(n("{f}")._t, 1.7) < 0.9')
    b.bot("git", fx); b.bot("kosul", "_p.firlatildi"); b.bot("kosul", f"yerde() and px() > {X + 220 + g:g}"); b.bot("sag", X + w - 40)
    b.bitir(w)


def fir_zincir(b, n=3, damla=False):
    """Pistondan pistona: ritmi tut, metalin üstünden sek."""
    X, Y = b.x, b.y; ara = 330; g = n * ara + 60; w = 200 + g + 210
    b.ac("fir_zincir"); b.taban(X, 200); b.taban(X + 200 + g, 210); b.tavan(X, w); b.cukur(X + 200, g)
    for i in range(n + 1):
        fx = X + 150 + i * ara
        if i:
            b.blok(fx - 60, Y, 120, 150, 8, ad="Ada")
        son = i == n
        b.n("firlatici", "Firlatici", fx, Y, itme=itme(ara - 32 if not son else X + 200 + g + 60 - fx, 0, -740), kurulum=0.6)
        if damla and i == 1:
            b.damla(fx + ara / 2, Y - 185, havada=True)
    b.bot("git", X + 150); b.bot("kosul", f"yerde() and px() > {X + 200 + g:g}"); b.bot("sag", X + w - 40)
    b.bitir(w)


def fir_yukari(b, dy=190, damla=False):
    """Piston seni üst kata atar."""
    X, Y = b.x, b.y; w = 640; y1 = Y - dy
    b.ac("fir_yukari"); b.taban(X, 330); b.tavan(X, 330, h=dy + 320); b.taban(X + 330, w - 330, y=y1); b.tavan(X + 330, w - 330, y=y1)
    b.n("firlatici", "Firlatici", X + 170, Y, itme=itme(270, -dy, -900))
    if damla:
        b.damla(X + 290)
    b.bot("git", X + 170); b.bot("kosul", f"yerde() and py() < {y1 + 10:g}"); b.bot("sag", X + w - 40)
    b.bitir(w, -dy)


# ================================================================== 16 türbin

def tur_yukari(b, dy=300, damla=False):
    """Buhar ol, türbini döndür; üst kattaki kapı elektrik bitmeden kapanır."""
    X, Y = b.x, b.y; cx = X + 330; w = 960; y1 = Y - dy; h = b.H
    b.ac("tur_yukari"); b.taban(X, cx + 80 - X); b.blok(X, y1, cx - 57 - X, 24, 8, ad="Kat"); b.blok(X, y1 - 700, cx - 57 - X, 700, 3, ad="TavanDolgu")
    b.n("menfez", "Menfez", cx, Y, size=V(88, 30))
    b.blok(cx - 80, y1 + 24, 23, dy - 24 - 76, 8, ad="Baca")
    b.n("grate", "Izgara", cx - 57, y1, size=V(114, 12), style=0, shaft=0.0)
    b.taban(cx + 57, w - 387, y=y1); b.tavan(cx - 57, w - 273, y=y1)
    d = b.n("door", "Kapi", cx + 420, y1 - h, size=V(44, h))
    b.n("turbin", "Turbin", cx, Y, size=V(110, dy - 10), kapilar=("yollar", [d]), sure=7.5, kanat=0.6)
    # kapıyı kaçıran bu lambada eriyip ızgaradan geri süzülür
    b.n("lamp", "Lamba", cx, y1 - h + 14, length=float(h - 16), spread_deg=20.0, fixture=3, wire_length=14.0, burn=1.7)
    b.yazi(X + 140, "Buhar türbini döndürür\nTürbin kapıyı açık tutar", "turbin", dy=-180)
    if damla:
        b.damla(X + 70)
    b.bot("sag", cx - 40); b.bot("git", cx); b.bot("kosul", f"py() < {y1 - 40:g}"); b.bot("sag", cx + 90); b.bot("form", 0); b.bot("kosul", "yerde()"); b.bot("git", cx + 385)
    b.bot("kosul", f'n("{d}").open_amount > 0.4 or not n("{b.son_turbin if hasattr(b, "son_turbin") else "Turbin" + str(b.sayac["Turbin"])}").calisiyor()')
    b.bot("sag", cx + 520)
    b.bitir(w, -dy)


def tur_duz(b, pres=0, lamba=0, sure=8.0, damla=False):
    """Türbinin üstünden aş, aşağı atla, kapı kapanmadan koş."""
    X, Y = b.x, b.y; h = b.H + 60; cx = X + 270; kap = cx + 520 + pres * 130 + lamba * 160; w = kap + 170 - X
    b.ac("tur_duz" + (f"_pres{pres}" if pres else "") + (f"_lamba{lamba}" if lamba else "")); b.taban(X, w); b.tavan(X, w, h=h)
    b.n("menfez", "Menfez", cx, Y, size=V(88, 30))
    b.blok(cx - 80, Y - h, 23, h - 76, 8, ad="Baca"); b.blok(cx + 57, Y - 215, 23, 215, 8, ad="Baca")
    # kapıyı kaçıran basamaklardan bacaya geri tırmanır
    b.blok(cx + 80, Y - 144, 44, 144, 2, ad="Basamak"); b.blok(cx + 124, Y - 72, 44, 72, 2, ad="Basamak")
    d = b.n("door", "Kapi", kap, Y - h, size=V(44, h))
    t = b.n("turbin", "Turbin", cx, Y, size=V(110, 205), kapilar=("yollar", [d]), sure=float(sure), kanat=0.6)
    b.bot("git", cx - 130)
    x = cx + 250; ek = []
    for i in range(pres):
        p = b.n("crusher", "Pres", x + 40, Y - h, width=76.0, rest_bottom=float(h - 150), low_bottom=float(h - 16), wait_up=1.5, phase=round(i * 0.9, 2))
        ek += [("git", x - 38), ("kosul", f'pres_bos("{p}", 0.5) or not n("{t}").calisiyor()'), ("sag", x + 106)]; x += 160
    for i in range(lamba):
        l = b.lamba(x + 50, h=h, cycle_on=1.4, cycle_off=2.2, cycle_phase=round(0.8 + i, 2), burn=2.0)
        ek += [("git", x - 62), ("kosul", f'kapali("{l}", 0.8) or not n("{t}").calisiyor()'), ("sag", x + 150)]; x += 170
    if damla:
        b.damla(cx + 205)
    b.bot("sag", cx - 40); b.bot("git", cx); b.bot("kosul", f"py() < {Y - 235:g}"); b.bot("sag", cx + 196); b.bot("form", 0); b.bot("kosul", f"yerde() and py() > {Y - 20:g}")
    for e in ek:
        b.bot(*e)
    b.bot("git", kap - 30); b.bot("kosul", f'n("{d}").open_amount > 0.4 or not n("{t}").calisiyor()'); b.bot("sag", kap + 120)
    b.bitir(w)


# ================================================================== 17 testere

def tes_zemin(b, n=2, hiz=165.0, damla=False):
    """Rayında gidip gelen bıçaklar: üstünden atla."""
    X, Y = b.x, b.y; ara = 440; w = 130 + n * ara
    b.ac("tes_zemin"); b.taban(X, w); b.tavan(X, w)
    b.yazi(X + 120, "Bıçak katıyı keser", "testere")
    for i in range(n):
        a = X + 190 + i * ara
        t = b.n("testere", "Testere", a, Y, yol=V(280, 0), hiz=hiz + 15 * i, r=32.0, faz=i * 0.8)
        b.bot("git", a - 62); b.bot("kosul", f'bicak("{t}").x - {a:g} < 95 and bicak("{t}", 0.05).x < bicak("{t}").x'); b.bot("atla", a + 95); b.bot("sag", a + 340)
        if damla and i == 0:
            b.damla(a + 140)
    b.bitir(w)


def tes_sizma(b, n=3, damla=False):
    """Alçak bıçaklar: eri ve altlarından ak."""
    X, Y = b.x, b.y; g = 40 + n * 105; w = 340 + g + 160
    b.ac("tes_sizma"); b.taban(X, w); b.tavan(X, w)
    b.lamba(X + 190, burn=1.8)
    b.yazi(X + 100, "Sıvıyı bıçak kesmez", "testere_sivi")
    b.blok(X + 330, Y - b.H, g, b.H - 100, 8, ad="Alcak")
    for i in range(n):
        b.n("testere", "Testere", X + 330 + 70 + i * 105, Y - 62, yol=V(0, 8 if i % 2 else -8), hiz=60.0, r=38.0, faz=i * 0.2)
    if damla:
        b.damla(X + 330 + g / 2)
    b.bot("git", X + 190); b.bot("form", 1); b.bot("sag", X + 330 + g + 50); b.bot("form", 0)
    b.bitir(w)


def tes_dikey(b, n=3, damla=False):
    """Metalin üstünde sütun sütun inip kalkan bıçaklar."""
    X, Y = b.x, b.y; ara = 200; g = n * ara + 50; w = 160 + g + 120
    b.ac("tes_dikey"); b.taban(X, 160); b.taban(X + 160 + g, 120); b.tavan(X, w, h=360); b.cukur(X + 160, g)
    b.bot("git", X + 134)
    for i in range(n):
        ax = X + 160 + 130 + i * ara
        b.blok(ax - 48, Y, 96, 150, 8, ad="Ada")
        tx = ax - 100
        t = b.n("testere", "Testere", tx, Y - 285, yol=V(0, 330), hiz=210.0 + i * 12, r=30.0, faz=i * 0.7, bekle=0.5)
        b.bot("kosul", f'bicak_uzak("{t}", 0.62, {Y - 88:g})'); b.bot("atla", ax)
        if damla and i == 1:
            b.damla(ax)
    b.bot("atla", X + 160 + g + 45); b.bitir(w)


def tes_bant(b, n=2):
    """Bant seni bıçağa taşıyor: preslerin arasından karşı koş."""
    X, Y = b.x, b.y; h = b.H; bw = 140 + n * 190; w = 260 + bw + 90
    b.ac("tes_bant"); b.taban(X, 260); b.taban(X + 260 + bw, 90); b.tavan(X, w)
    b.n("block", "Bant", X + 260, Y, size=V(bw, 40), style=7, belt_speed=-165.0); b.blok(X + 260, Y + 40, bw, 460, 3, ad="Dolgu")
    b.n("testere", "Testere", X + 205, Y, yol=V(0, 14), hiz=40.0, r=34.0)
    b.bot("git", X + 118); b.bot("atla", X + 285)
    ps = []
    for i in range(n):
        px = X + 400 + i * 190
        ps.append(b.n("crusher", "Pres", px, Y - h, width=76.0, rest_bottom=float(h - 150), low_bottom=float(h - 16), wait_up=2.6, phase=round(i * 0.5, 2)))
    for i, p in enumerate(ps):
        b.bot("sagi", X + 400 + i * 190 + 60, f'absf(px() - {X + 325 + i * 190:g}) > 10 or pres_bos("{p}", 1.6)' if i == 0 else f'px() > 0')
    b.bot("sag", X + 260 + bw + 45); b.bitir(w)


# ================================================================== 18 tesla

def tes_tun(b, tunel=250, damla=False):
    """Yarıkta yay atlıyor: sıvıyken yalnız sönük anda geç."""
    X, Y = b.x, b.y; h = b.H; w = 480 + tunel + 140
    b.ac("tesla_yarik"); b.taban(X, w); b.tavan(X, w)
    b.lamba(X + 180, burn=1.8, spread_deg=30.0)
    b.yazi(X + 100, "Elektrik sıvıyı çarpar\nkatıya işlemez", "tesla")
    b.blok(X + 420, Y - h, tunel, h - 22, 8, ad="Yarik")
    t = b.n("tesla", "Tesla", X + 396, Y, aralik=float(tunel + 48), boy=70.0, acik=1.3, kapali=2.9)
    if damla:
        b.damla(X + 420 + tunel / 2)
    b.bot("git", X + 180); b.bot("form", 1); b.bot("git", X + 345)
    b.bot("kosul", f'tesla_bos("{t}", 2.5) or form() == 0')
    b.bot("sag", X + 480 + tunel); b.bot("form", 0)
    b.bitir(w)


def tesla_sicak(b, damla=False):
    """Yay hiç sönmüyor, oda sıcak: kalıptan katı çık, soğumadan geç."""
    X, Y = b.x, b.y; h = b.H; w = 1130
    b.ac("tesla_sicak"); b.taban(X, w); b.tavan(X, w)
    b.n("sicak", "SicakOda", X + 520, Y, size=V(860, h - 20))
    b.n("kalip", "Kalip", X + 170, Y, yon=1, silindir=80.0, koruma=3.2)
    b.n("tesla", "Tesla", X + 330, Y, aralik=230.0, boy=120.0, kapali=0.0)
    b.n("tesla", "Tesla", X + 640, Y, aralik=230.0, boy=120.0, kapali=0.0)
    b.blok(X + 580, Y - 44, 40, 44, 2, ad="Kasa")
    if damla:
        b.damla(X + 445)
    b.bot("git", X + 166); b.bot("kosul", f"px() > {X + 195:g} and not _p.kilitli"); b.bot("kos", X + 1060, [X + 520]); b.bot("form", 0)
    b.bitir(w)


def tesla_lamba(b, n=2, damla=False):
    """Lamba eritir, yay çarpar: ikisinin de sönük anını yakala."""
    X, Y = b.x, b.y; ara = 380; w = 140 + n * ara
    b.ac("tesla_lamba"); b.taban(X, w); b.tavan(X, w)
    for i in range(n):
        a = X + 150 + i * ara
        b.n("tesla", "Tesla", a, Y, aralik=280.0, boy=110.0, acik=1.6, kapali=1.4, faz=i * 0.9)
        l = b.lamba(a + 140, cycle_on=2.1, cycle_off=2.0, burn=2.8, cycle_phase=i * 1.2, spread_deg=46.0)
        b.bot("git", a - 28); b.bot("kosul", f'kapali("{l}", 1.35)'); b.bot("sag", a + 312)
        if damla and i == 0:
            b.damla(a + 140)
    b.bitir(w)


# ================================================================== 19 ayna

def _projektor(b, mx, my, dx=-150, dy=-120):
    """Aynaya bakan dar projektör; ışını aynada biter."""
    l = math.hypot(dx, dy)
    return b.n("lamp", "Projektor", mx + dx, my + dy, length=l + 20.0, spread_deg=9.0, fixture=4, direction_deg=math.degrees(math.atan2(-dy, -dx)), intensity=1.3)


def ayna(b, damla=False):
    """Aynayı çevir, ışığı göze düşür."""
    X, Y = b.x, b.y; h = b.H; w = 860; mx = X + 260; my = Y - 170; kx = X + 700
    b.ac("ayna"); b.taban(X, w); b.tavan(X, w)
    p = _projektor(b, mx, my)
    d = b.n("door", "Kapi", kx, Y - h + 190, size=V(40, h - 190)); b.blok(kx, Y - h, 40, 190, 8, ad="Ust")
    b.n("ayna", "Ayna", mx, my, kaynak=("yol", p), acilar=[180.0, 0.0], kol=V(0, 170))
    g = b.n("goz", "Goz", kx - 26, my, kapi_path=("yol", d))
    b.yazi(X + 430, "Işığı göze düşür", "goz", dy=-235)
    if damla:
        b.damla(X + 480)
    b.bot("git", mx); b.bot("e"); b.bot("kosul", f'n("{g}").acik()'); b.bot("kosul", f'n("{d}").open_amount > 0.9'); b.bot("sag", X + w - 40)
    b.bitir(w)


def ayna_iki(b, damla=False):
    """İki ayna: ilki yolu kesen ışını kaldırır, ikincisi göze gönderir."""
    X, Y = b.x, b.y; h = b.H; w = 1220; my = Y - 165; m1 = X + 250; m2 = X + 720; kx = X + 1060
    b.ac("ayna_iki"); b.taban(X, w); b.tavan(X, w)
    p = _projektor(b, m1, my)
    d = b.n("door", "Kapi", kx, Y - h + 130, size=V(40, h - 130)); b.blok(kx, Y - h, 40, 130, 8, ad="Ust")
    gx, gy = kx - 26, Y - h + 60
    a1 = b.n("ayna", "Ayna", m1, my, kaynak=("yol", p), acilar=[28.0, 0.0], kol=V(0, 165))
    ac = math.degrees(math.atan2(gy - my, gx - m2))
    b.n("ayna", "Ayna", m2, my, kaynak=("yol", a1), acilar=[205.0, 40.0, ac], kol=V(0, 165))
    g = b.n("goz", "Goz", gx, gy, kapi_path=("yol", d))
    if damla:
        b.damla(X + 480)
    b.bot("git", m1); b.bot("e"); b.bot("bekle", 0.5); b.bot("git", m2); b.bot("e"); b.bot("bekle", 0.5); b.bot("e")
    b.bot("kosul", f'n("{g}").acik()'); b.bot("kosul", f'n("{d}").open_amount > 0.9'); b.bot("sag", X + w - 40)
    b.bitir(w)


def ayna_uc(b, damla=False):
    """Üç ayna, iki göz, iki kapı: ışını adım adım ileri taşı."""
    X, Y = b.x, b.y; h = b.H; w = 1720; my = Y - 170
    b.ac("ayna_uc"); b.taban(X, w); b.tavan(X, w)
    m = [X + 240, X + 640, X + 1180]
    p = _projektor(b, m[0], my)
    k1, k2 = X + 900, X + 1560
    d1 = b.n("door", "Kapi", k1, Y - h + 190, size=V(40, h - 190)); d2 = b.n("door", "Kapi", k2, Y - h + 190, size=V(40, h - 190))
    b.blok(k1, Y - h, 40, 90, 8, ad="Ust"); b.blok(k2, Y - h, 40, 190, 8, ad="Ust")
    a1 = b.n("ayna", "Ayna", m[0], my, kaynak=("yol", p), acilar=[205.0, 335.0, 0.0], kol=V(0, 170))
    gx, gy = k1 - 26, my - 92
    u = math.degrees(math.atan2(gy - my, gx - m[1]))
    a2 = b.n("ayna", "Ayna", m[1], my, kaynak=("yol", a1), acilar=[180.0, u, 0.0], kol=V(0, 170), boy=1100.0)
    a3 = b.n("ayna", "Ayna", m[2], my, kaynak=("yol", a2), acilar=[150.0, 40.0, 0.0], kol=V(0, 170))
    # ilk göz kapının üstünde: kapı açılınca ışık üst boşluktan geçer
    g1 = b.n("goz", "Goz", gx, gy, kapi_path=("yol", d1)); g2 = b.n("goz", "Goz", k2 - 26, my, kapi_path=("yol", d2))
    if damla:
        b.damla(X + 1380)
    b.bot("git", m[0]); b.bot("e"); b.bot("bekle", 0.4); b.bot("e"); b.bot("bekle", 0.4)
    b.bot("git", m[1]); b.bot("e"); b.bot("kosul", f'n("{g1}").acik()'); b.bot("e"); b.bot("bekle", 0.4)
    b.bot("kosul", f'n("{d1}").open_amount > 0.9'); b.bot("git", m[2]); b.bot("e"); b.bot("bekle", 0.4); b.bot("e")
    b.bot("kosul", f'n("{g2}").acik()'); b.bot("kosul", f'n("{d2}").open_amount > 0.9'); b.bot("sag", X + w - 40)
    b.bitir(w)


# ================================================================== 20 hadde

def hadde(b, w=2200, hiz=165.0, zor=1, damla=True):
    """Dev silindir kovalıyor: kasalar, boşluklar ve çürük kalaslar arasında dur durak yok."""
    X, Y = b.x, b.y; bit = X + w - 340
    b.ac("hadde"); b.tavan(X, w, h=360)
    b.n("hadde", "Hadde", X - 230, Y, tetik_x=480.0, tetik_gen=320.0, son_x=float(bit + 230 - X + 60), hiz=hiz)
    z = []; zemin0 = X; x = X + 560; i = 0
    while x < bit - 240:
        k = (i * 2 + zor) % 4
        if k in (0, 3):
            hh = 44 if k == 0 else 66
            b.blok(x, Y - hh, 54, hh, 2, ad="Kasa"); z.append(x - 64); x += 270
        elif k == 1:
            b.taban(zemin0, x - zemin0); b.cukur(x, 110); zemin0 = x + 110; z.append(x - 26); x += 330
        else:
            b.taban(zemin0, x - zemin0); b.cukur(x, 210); zemin0 = x + 210
            b.n("cokme", "Kalas", x + 55, Y, size=V(100, 14), style=10, delay=0.35, regrow=2.0); z += [x - 24, x + 112]; x += 430
        if damla and i == 3:
            b.damla(x - 90)
        i += 1
    b.taban(zemin0, bit - zemin0); b.cukur(bit, 150); b.taban(bit + 150, X + w - bit - 150)
    z.append(bit - 22)
    b.yazi(bit - 60, "Atla!", dy=-150)
    b.bot("kos", bit + 210, z); b.bot("sag", X + w - 30)
    b.bitir(w)


def hadde_mancinik(b):
    """Hadde ensende, tek çıkış piston."""
    X, Y = b.x, b.y; w = 1900; g = 420
    fx = X + 1180
    b.ac("hadde_piston"); b.tavan(X, w, h=360); b.taban(X, 1240); b.cukur(X + 1240, g); b.taban(X + 1240 + g, w - 1240 - g)
    b.n("hadde", "Hadde", X - 230, Y, tetik_x=480.0, tetik_gen=320.0, son_x=1500.0, hiz=150.0, gecikme=1.4)
    z = []
    for i in range(3):
        kx = X + 480 + i * 210
        b.blok(kx, Y - 44 - 14 * (i % 2), 54, 44 + 14 * (i % 2), 2, ad="Kasa"); z.append(kx - 64)
    b.n("firlatici", "Firlatici", fx, Y, itme=itme(g + 60 + 90, 0), kurulum=0.6)
    b.bot("kos", fx - 40, z); b.bot("git", fx); b.bot("kosul", f"yerde() and px() > {X + 1240 + g:g}"); b.bot("sag", X + w - 40)
    b.bitir(w)
