from bulmaca import *


def kur():
    b = Bul(17, "YANKI", "Kendi yankına güvendin", motif=4, fon=9)
    # 1 öğret: parça yok, yankın var
    b.oda_kur((28, 13), (3, 10), [(1, 3, 22, 10), (23, 9, 26, 10)], cikis=("sag", 10), hak=0, v={
        "y": (6, 10, yanki()), "p": (13, 10, plaka()), "D": (23, 9, surgu("p")), "d": (18, 10, damla())},
        ipucu="E ile kaydı başlat, plakaya yürü, E ile bitir. Yankın aynısını yapar", coz="git 6.5; e; git 13.5; e; bekle 2; sag 28.5")
    # 2: iki kapı, tek yankı. Yankın sırayla iki plakaya basmalı
    b.oda_kur((30, 14), (4, 11), [(1, 2, 15, 11), (16, 10, 16, 11), (17, 2, 22, 11), (23, 10, 23, 11), (24, 2, 28, 11)], dolu=[(6, 10, 7, 10), (2, 8, 3, 8), (6, 6, 8, 6)], cikis=("sag", 11), hak=0, v={
        "y": (10, 11, yanki(1, 14)), "p": (13, 11, plaka()), "q": (7, 5, plaka()), "D": (16, 10, surgu("p")), "E": (23, 10, surgu("q")), "d": (19, 11, damla())},
        ipucu="Yankın önce bir plakada, sonra öbüründe durabilir. Yeterince bekle", coz="git 5.2; atla 7; sag 8.7; git 10.5; e; git 13.5; bekle 2.6; git 9.2; atla 6.6; atla 3.2; atla 7; git 7.5; bekle .3; e; sag 19; bekle 5; sag 30.5")
    # 3: dönüşü olmayan çukur. Kayıtta bıraktığın parça kalır, köprü ikinizin ağırlığıyla kapanır
    b.oda_kur((29, 16), (2, 6), [(1, 2, 27, 6), (12, 7, 17, 13)], cikis=("sag", 6), v={
        "y": (6, 6, yanki(1, 10)), "p": (14, 13, plaka(3, 2)), "K": (12, 7, kapak("!p", 6)), "d": (22, 6, damla())},
        ipucu="Çukurdan çıkamazsın ama kayıt bitince plağa dönersin. Plaka iki ağırlık ister", coz="git 6.5; e; sag 12.6; dur; git 14.5; q; bekle .4; e; bekle 5; sag 29.5")
    # 4 ustalık: iki yankı. İkincisi, birincinin açtığı kapaktan iner
    b.oda_kur((30, 17), (4, 6), [(1, 2, 21, 6), (22, 5, 28, 6), (11, 7, 13, 10), (8, 11, 18, 14)], isik=(26, 6), hak=0, v={
        "p": (2, 6, plaka()), "y": (7, 6, yanki(2, 12)), "K": (11, 7, kapak("p", 3)), "q": (16, 14, plaka()), "D": (22, 5, surgu("q")), "d": (10, 14, damla())},
        ipucu="İki yankın var. İkinciyi kaydederken birinci de çalışır", coz="git 7.5; e; git 2.5; e; bekle .3; e; bekle 1.5; sag 12.5; dur; git 16.5; e; bekle 1; git 9.8; atla 15.2; bekle 3; sag 24; git 26.5; bekle 4")
    return b
