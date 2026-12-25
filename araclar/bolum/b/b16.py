from bulmaca import *


def kur():
    b = Bul(16, "SİGORTA", "Işığı söküp kapıya taktın", motif=1, fon=8)
    # 1 öğret: ışığı besleyen sigortayı söküp kapıya tak
    b.oda_kur((26, 13), (1, 10), [(1, 3, 20, 10), (21, 9, 24, 10)], cikis=("sag", 10), v={
        "a": (5, 10, yuva(True)), "l": (11, 3, isin(9, 5, girdi="a")), "b": (17, 10, yuva()), "D": (21, 9, surgu("b")), "d": (14, 10, damla())},
        ipucu="Sigortayı yuvasından E ile sök, başka yuvaya tak", coz="git 5.5; e; sag 17; git 17.5; e; bekle .4; sag 26.5")
    # 2: tek sigorta iki kapı. Kapının arasına bir şey koy
    b.oda_kur((28, 14), (1, 11), [(1, 3, 11, 11), (12, 8, 12, 11), (13, 3, 22, 11), (23, 10, 26, 11)], cikis=("sag", 11), v={
        "a": (6, 11, yuva(True)), "D": (12, 8, surgu("a", 4)), "b": (18, 11, yuva()), "E": (23, 10, surgu("b")), "d": (15, 11, damla())},
        ipucu="Kapı arasında bir şey varken kapanmaz", coz="git 12.5; q; atla 10; git 6.5; e; git 10.6; atla 12.5; sag 14.5; git 18.5; e; bekle .4; sag 28.5")
    # 3: iki sigorta, dört iş. Köprüyü parçan tutsun
    b.oda_kur((32, 14), (1, 10), [(1, 2, 30, 10), (11, 11, 16, 12)], su=[(11, 12, 16, 12)], dolu=[(27, 2, 27, 8)], cikis=("sag", 10), v={
        "p": (3, 10, plaka()), "a": (6, 10, yuva(True)), "b": (9, 10, yuva(True)), "K": (11, 11, kapak("!a !p", 6)), "l": (19, 2, isin(10, 3, girdi="b")),
        "c": (22, 10, yuva()), "e": (25, 10, yuva()), "D": (27, 9, surgu("c e")), "d": (29, 10, damla())},
        ipucu="Köprüyü sigorta da tutar, plaka da. Çıkış iki sigorta ister", coz="git 9.5; e; sag 22; git 22.5; e; bekle .2; git 9.5; git 3.5; q; atla 5; git 6.5; e; bekle .3; sag 25; git 25.5; e; bekle .4; sag 32.5")
    # 4 ustalık: sigorta yarıktan geçmez, ızgaradan düşer
    b.oda_kur((30, 18), (1, 7), [(1, 2, 10, 7), (11, 4, 11, 7), (12, 2, 22, 7), (12, 12, 28, 15), (18, 9, 19, 11)], izgara=[(18, 8, 19, 8)], dolu=[(24, 12, 24, 13)], isik=(27, 15), v={
        "a": (4, 7, yuva(True)), "D": (11, 4, surgu("a", 4)), "b": (8, 7, yuva(True)), "c": (14, 7, yuva()), "l": (18, 2, isin(7, 2, girdi="c", dx=20)),
        "e": (21, 15, yuva()), "E": (24, 14, surgu("e")), "d": (14, 15, damla())},
        ipucu="Eriyince sigorta elinden düşer. Izgaranın üstünde erirsen o da aşağı iner", coz="""git 8.5; e; git 14.5; e; bekle .2; git 11.5; q; atla 9.6; git 4.5; e; git 9.6; atla 11.5; sag 13.4; git 19; form 1; kosul py() > n('$l').global_position.y + 400; form 0; git 19; e; git 21.5; e; bekle .4; git 27.5; bekle 4""")
    return b
