from bulmaca import *


def kur():
    b = Bul(13, "DONMA", "Su gitti, buz kaldı", motif=5, fon=5)
    # 1 öğret: soğutucu suyu buza çevirir
    b.oda_kur((25, 13), (1, 8), [(1, 2, 23, 8), (8, 9, 17, 11)], cikis=("sag", 8), v={
        "e": (4, 8, kumanda()), "w": (8, 9, su(10, 3, 0, dondur="e")), "d": (20, 8, damla())},
        ipucu="Kol suyu dondurur", coz="git 4.5; e; bekle .4; sag 25.5")
    # 2: buzun üstünde dur, altını boşalt, sonra buzu erit
    b.oda_kur((27, 16), (1, 6), [(1, 2, 20, 6), (7, 7, 16, 13), (17, 12, 25, 13)], cikis=("sag", 13), v={
        "p": (3, 6, plaka()), "e": (19, 6, kumanda(True)), "w": (7, 7, su(10, 7, 6.9, "e", "p", dolu_basla=True)), "D": (17, 12, surgu("w~")), "d": (21, 13, damla())},
        ipucu="Su çekilince buz yerinde kalır. Parçanı çağırınca erir", coz="git 3.5; q; bekle .4; atla 5.4; sag 19.4; e; kosul n('$w').alcakta(); git 12; q; bekle 2; sag 27.5")
    # 3: tek su, iki havuz. Biri dolunca öbürü boşalır
    b.oda_kur((30, 13), (1, 7), [(1, 2, 28, 7), (7, 8, 14, 11), (19, 8, 26, 11)], cikis=("sag", 7), v={
        "p": (3, 7, plaka()), "e": (5, 7, kumanda(True)), "w": (7, 8, su(8, 4, 3.4, "e", "p", dolu_basla=True)), "q": (16, 7, plaka()), "u": (19, 8, su(8, 4, 3.4, "!e", "q")), "d": (27, 7, damla())},
        ipucu="Tek su iki havuza yetmez. Buzun altında su olması gerekmez", coz="git 3.5; q; atla 5.5; bekle .6; e; bekle 4.5; sag 16.2; q; bekle .4; q; bekle .5; atla 18.4; sag 30.5")
    # 4 ustalık: elektrik hem suyu hem ışığı hem kapıyı besler
    b.oda_kur((30, 15), (1, 8), [(1, 2, 28, 8), (9, 9, 19, 13)], dolu=[(19, 11, 19, 13), (23, 2, 23, 6)], isik=(26, 8), hak=2, v={
        "p": (3, 8, plaka()), "q": (6, 8, plaka()), "w": (9, 9, su(10, 5, 2, "!p", "q", dolu_basla=True)), "l": (14, 2, isin(12, 3, girdi="!p")), "D": (23, 7, surgu("!p")), "d": (21, 8, damla())},
        ipucu="Soldaki plaka doluyken ışık söner, su iner, kapı kapanır. Hangisi ne zaman lazım?", coz="git 3.5; q; atla 5; git 6.5; q; atla 8; bekle 2.5; sag 10; bekle .5; git 17.8; atla 19.5; atla 21.4; sq; sq; bekle .8; git 26.5; bekle 4")
    return b
