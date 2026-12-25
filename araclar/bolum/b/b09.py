from bulmaca import *


def kur():
    b = Bul(9, "KARANLIK DEPO", "Işığı sen sürdün", motif=4, fon=1)
    # 1 öğret: feneri göze sür
    b.oda_kur((24, 13), (1, 10), [(1, 3, 18, 10), (19, 9, 22, 10)], cikis=("sag", 10), v={
        "s": (3, 10, surucu()), "f": (7, 3, fener(10, "s", boy=9, aci=22.0)), "g": (14, 6, goz()), "D": (20, 9, surgu("g")), "d": (10, 10, damla())},
        ipucu="Duvardaki göz ışık ister", coz="git 3.5; e; sur 1.87 1; e; sag 24.5")
    # 2 ters köşe: lamba yarığın üstünde işe yaramaz; gözün altında eri, oradan ak
    b.oda_kur((26, 13), (1, 10), [(1, 3, 13, 10), (15, 3, 19, 10), (20, 9, 24, 10)], yarik=[(14, 10, 1)], cikis=("sag", 10), v={
        "s": (3, 10, surucu()), "f": (5, 3, fener(8, "s", boy=9, aci=22.0, basla=8)), "g": (5, 6, goz()), "D": (21, 9, surgu("g")), "d": (17, 10, damla())},
        ipucu="Eridikten sonra bir süre sıvı kalırsın. Yarığın dibinde erimek zorunda değilsin", coz="git 3.5; e; sur 2.3 -1; e; git 5.5; form 1; sag 17; form 0; sag 26.5")
    # 3: bacalar. Işık cam tavandan iner; ortadaki odaya parça bırak, sağdaki baca açılsın
    b.oda_kur((25, 18), (1, 15), [(1, 11, 23, 15), (3, 3, 9, 7), (11, 3, 15, 7), (17, 3, 23, 7), (6, 8, 7, 10), (12, 8, 13, 10), (18, 8, 19, 10), (3, 1, 23, 1)],
        izgara=[(6, 8, 7, 8), (12, 8, 13, 8), (18, 8, 19, 8)], cam=[(3, 2, 23, 2)], cikis=("sag", 7), v={
        "s": (3, 15, surucu()), "f": (5, 1, fener(15, "s", boy=16, isin=1.7, basla=1.5, sarkma=20.0)), "p": (15, 7, plaka(1.7)), "K": (18, 9, kapak("p")), "d": (4, 7, damla())},
        ipucu="Işığın altında kalan sıvı buhar olur ve yükselir. Sağdaki bacayı ortadaki oda açar", coz="""git 3.5; e; sur 1.6 1; e; git 13; form 2; kosul py() < n('$K').global_position.y - 120.0; tut 1.1 1; form 0; git 15.4; q; atla 14.2; git 13; form 1; kosul py() > n('$K').global_position.y + 150.0
        tut 0.7 -1; form 0; git 3.5; e; sur 1.6 1; e; git 19; form 2; kosul py() < n('$K').global_position.y - 120.0; tut 1.2 1; form 0; sag 25.5""")
    # 4 ustalık: göz önce ışık ister, sonra karanlık. Parça ışıkta erimeden önce kısa bir karanlık satın alır
    b.oda_kur((28, 13), (1, 10), [(1, 5, 9, 10), (10, 9, 10, 10), (11, 5, 18, 10), (19, 9, 19, 10), (20, 5, 26, 10), (4, 2, 18, 3)], cam=[(4, 4, 9, 4), (11, 4, 18, 4), (10, 4, 10, 4)], isik=(25, 10), v={
        "s": (3, 10, surucu()), "f": (5, 2, fener(9, "s", boy=10, aci=20.0, sarkma=24.0)), "g": (14, 10, goz()), "D": (10, 9, surgu("g")), "E": (19, 9, surgu("!g")), "d": (22, 10, damla())},
        ipucu="Gözün önünü bir şey kapatırsa ne olur? Işık onu eritene kadar vaktin var", coz="git 3.5; e; sur 2.5 1; e; sag 14.4; q; atla 16.6; sag 21; git 25.5; bekle 4")
    return b
