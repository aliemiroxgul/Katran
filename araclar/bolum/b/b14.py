from bulmaca import *
from tambur_coz import coz, komut

BOS = ["#####..#"] + ["#......#"] * 4 + [".......#"] * 2 + ["########"]
IKI = """###..####
#.......#
#.###..##
#......##
#......##
##......#
........#
........#
#########""".split()
KOR = """#####..###
#.......##
#......k##
#.#......#
#k#.##...#
#.#.##...#
#.#.###..#
.........#
.....k...#
##########""".split()
KUTU = """#########
#.......#
#.#####.#
#........
#........
#.......#
........#
......#.#
#########""".split()


def oda(b, h, e, ipucu="", kutu=None, son=False):
    """h: tambur haritası, e: çıkış satırı (tambur içinde), kutu: kütüğün karosu."""
    n = len(h); c0 = 7; GEN = c0 + n + 6; ey = e + 2
    yol = coz(h, (1, n - 2), lambda t, p, k: p == (n - 1, e), (kutu,) if kutu else (), azami=9)
    assert yol, "çözümsüz tambur"
    v = {"t": (c0, 2, tambur(h)), "d": (c0 + n + 2, ey, damla())}
    if kutu:
        v["k"] = (c0 + kutu[0], 2 + kutu[1], E("sandik", metal=True, size=V(37, 38)))
        v["k"][2].hava = True   # tamburun içinde
    b.oda_kur((GEN, n + 4), (2, n), [(1, n - 3, c0 - 1, n), (c0, 2, c0 + n - 1, n + 1), (c0 + n, max(1, ey - 4), GEN - 2, ey)], hak=0, v=v, ipucu=ipucu,
              coz=f"git {c0 + 1.5}; dur; " + komut(yol, (1, n - 2), c0) + (f"; git {GEN - 2.5}; bekle 4" if son else f"; sag {GEN + .5}"),
              **(dict(isik=(GEN - 3, ey)) if son else dict(cikis=("sag", ey))))


def adaylar(b, liste):
    """Çözücünün bulduğu tamburları oyunda sınamak için: her aday bir oda."""
    for h, e, k in liste: oda(b, h, e, kutu=k)


def kur():
    b = Bul(14, "DÖNEN ODA", "Yer değişti, sen değişmedin", motif=1, fon=6)
    oda(b, BOS, 6, "Kapı tavanda. Tavan nereye dönerse kapı oraya gider")
    oda(b, IKI, 4, "İki yöne de dönebilirsin. Dönmeden önce nerede durduğuna bak")
    oda(b, KOR, 6, "Kor karolar yakar. Düşeceğin yeri dönmeden önce düşün")
    oda(b, KUTU, 3, "Kütük de seninle birlikte düşer. Sana basamak olabilir", (2, 7), True)
    return b
