from bulmaca import *


def kur():
    b = Bul(12, "VAKUM", "Boru iki yere birden çıkmaz", motif=7, fon=4)
    # 1 öğret: lambada eri, boru seni duvarın arkasına taşısın
    b.oda_kur((24, 13), (1, 10), [(1, 3, 11, 10), (15, 3, 22, 10)], cikis=("sag", 10), v={
        "l": (6, 3, isin(8, 2)), "u": (10, 9.9, boru([(10, 5)], [(17, 5), (17, 6)])), "d": (19, 10, damla())},
        ipucu="Boru yalnız sıvıyı çeker", coz="git 6.5; form 1; sag 9.6; tasi > 15; form 0; sag 24.5")
    # 2: parçanı postala. Uzaktaki plaka kapıyı açar
    b.oda_kur((26, 15), (1, 12), [(1, 8, 19, 12), (20, 11, 24, 12), (8, 2, 19, 5)], cikis=("sag", 12), v={
        "l": (6, 8, isin(5, 2)), "u": (7, 11.9, boru([(7, 4)], [(9, 4), (12, 4)])), "p": (13, 5, plaka(3)), "D": (20, 11, surgu("p")), "d": (16, 12, damla())},
        ipucu="Işıkta eriyen parça da boruya girer", coz="git 6.5; q; atla 11; bekle 5; sag 26.5")
    # 3: ızgaranın altındaki boru, iki çıkış, iki parça
    b.oda_kur((28, 15), (1, 8), [(1, 2, 12, 8), (6, 10, 7, 11), (17, 2, 26, 5), (17, 9, 26, 12)], izgara=[(6, 9, 7, 9)], cikis=("sag", 12), hak=2, v={
        "s": (2, 8, plaka()), "l": (6, 2, isin(12, 2, dx=20)), "u": (6.5, 10.9, boru([(6.5, 13), (15, 13), (15, 8)], [(15, 4), (17, 4)], [(15, 10), (17, 10)], "s")),
        "p": (19, 5, plaka(3)), "D": (24, 11, surgu("p")), "d": (21, 12, damla())}, dolu=[(24, 9, 24, 10)],
        ipucu="Plaka borunun makasını çevirir. Önce hangi yola ne gitmeli?", coz="git 7; q; atla 10.5; bekle 5.5; atla 4.6; git 2.5; q; atla 4.6; git 7; form 1; tasi > 17; form 0; sag 28.5")
    # 4 ustalık: parça makası çevirir ama kapıyı da kapatır
    b.oda_kur((30, 16), (1, 13), [(1, 8, 10, 13), (9, 2, 14, 4), (14, 8, 28, 13)], dolu=[(18, 8, 18, 11), (22, 11, 28, 13)], isik=(26, 10), v={
        "l": (6, 8, isin(6, 2)), "u": (7, 12.9, boru([(7, 5.8)], [(7, 3.2), (9, 3.2)], [(12.4, 5.8), (12.4, 11), (14, 11)], "p")), "p": (11, 4, plaka(4)),
        "D": (18, 12, surgu("!p")), "d": (24, 10, damla())},
        ipucu="Kapı ancak üstteki plaka boşalınca açılır. Parçan her yerden geri gelir", coz="git 6.5; q; atla 9.4; bekle 5.5; git 6.5; form 1; tasi > 14; form 0; git 16.5; q; bekle .8; git 20.6; q; atla 23.5; git 26.5; bekle 4")
    return b
