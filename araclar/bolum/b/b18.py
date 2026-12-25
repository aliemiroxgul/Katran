from bulmaca import *


def kur():
    b = Bul(18, "AKIM", "Devreyi bedeninle kapattın", motif=2, fon=10)
    # 1 öğret: katı geçirmez, sıvı geçirir
    b.oda_kur((26, 13), (1, 10), [(1, 3, 20, 10), (21, 9, 24, 10)], cikis=("sag", 10), v={
        "l": (9, 3, isin(9, 2)), "t": (9, 10, temas()), "D": (21, 9, surgu("t")), "d": (16, 10, damla())},
        ipucu="Kopuk devreyi sıvı katran kapatır. Parçan ışıkta sıvı kalır", coz="git 9.5; q; atla 13; bekle 2.2; sag 26.5")
    # 2: kütük mü parça mı? Işık birini eritir, karanlık birini dondurur
    b.oda_kur((30, 14), (1, 11), [(1, 3, 12, 11), (13, 10, 13, 11), (14, 3, 23, 11), (24, 10, 28, 11)], cikis=("sag", 11), v={
        "k": (4, 11, kutuk()), "l": (9, 3, isin(10, 2)), "t": (9, 11, temas()), "D": (13, 10, surgu("t")), "u": (20, 11, temas()), "E": (24, 10, surgu("u")), "d": (17, 11, damla())},
        ipucu="Çelik de akımı geçirir. Karanlıkta hangisi iş görür?", coz="atla 7; sag 8.6; git 9.5; q; atla 12; git 6; atla 4.5; sol 3; sag 19.55; git 17; bekle .5; atla 22.6; sag 30.5")
    # 3: kendi kendini söndüren lamba. Parça erir, devre kapanır, ışık söner, parça donar...
    b.oda_kur((30, 15), (1, 12), [(1, 3, 18, 12), (19, 11, 28, 12), (6, 2, 15, 2)], cikis=("sag", 12), v={
        "l": (7, 2, isin(11, 2, girdi="!t")), "t": (7, 12, temas()), "m": (12, 2, isin(11, 6, girdi="t")), "D": (19, 11, surgu("t")), "d": (16, 12, damla())},
        ipucu="Sıvı parça kendi ışığını söndürür, sonra donar. Kapı bir açılır bir kapanır", coz="git 7.5; q; atla 10.4; sag 16.9; kosul n('$t').devrede(); sag 30.5")
    # 4 ustalık: kapağı ancak üstünde eriyen sen açarsın
    b.oda_kur((30, 18), (1, 8), [(1, 2, 24, 8), (17, 9, 20, 14), (17, 12, 28, 15)], dolu=[(23, 12, 23, 13)], isik=(26, 15), v={
        "k": (6, 8, dokum(1)), "t": (12, 8, temas()), "l": (18, 2, isin(7, 2, girdi="t", dx=20)), "u": (18, 8, temas()), "K": (17, 9, kapak("u", 4)), "D": (23, 14, surgu("t !u")), "d": (20, 15, damla())},
        ipucu="Işığı kütük yaksın. Kapağın üstündeki devreyi sen kapat", coz="git 6.5; q; atla 4; bekle 2.8; sag 11.4; bekle .4; atla 14.6; git 18.5; form 1; kosul py() > n('$K').global_position.y + 60; form 0; git 21.5; sag 24.5; git 26.5; bekle 4")
    return b
