from bulmaca import *


def kur():
    b = Bul(8, "TAŞKIN", "Batan ve yüzen", motif=3, arka="sewer")
    # 1 öğret: su yükselir, sandık yüzer
    b.oda_kur((24, 13), (1, 7), [(1, 2, 22, 7), (9, 8, 14, 11)], cikis=("sag", 7), v={
        "k": (3, 7, kumanda()), "c": (6, 7, sandik()), "w": (9, 8, su(6, 4, 3, "k")), "d": (19, 7, damla())},
        ipucu="Sandık yüzer", coz="git 3.5; e; sag 8.65; bekle 2.6; atla 9.9; git 10.4; atla 16; sag 24.5")
    # 2: su kuyusu asansör. Plaka doluyken su çekik; içeride parçanı geri çağırırsan su seni kaldırır
    b.oda_kur((22, 17), (2, 12), [(1, 7, 12, 12), (13, 11, 13, 12), (14, 1, 17, 14), (18, 1, 20, 4)], cikis=("sag", 4), v={
        "p": (7, 12, plaka()), "D": (13, 11, surgu("p w~")), "w": (14, 5, su(4, 10, 8.85, "!p", hiz=95.0)), "c": (14, 14, sandik(dx=14)), "d": (19, 4, damla())},
        ipucu="Kapı kapanınca su yükselir. Parçan uzaktan da geri gelir", coz="git 7.5; q; kosul n('$w').alcakta(); atla 9.5; sag 14.8; git 14.9; q; kosul n('$w').devrede(); bekle 0.6; atla 19; sag 22.5")
    # 3: dipteki plaka. Sandık suda kalkar, parça batar
    b.oda_kur((26, 15), (1, 7), [(1, 2, 24, 7), (8, 8, 15, 12)], [(8, 10, 9, 12), (10, 12, 10, 12), (20, 2, 25, 5)], cikis=("sag", 7), v={
        "k": (4, 7, kumanda()), "w": (8, 8, su(8, 5, 4.85, "k")), "c": (11, 12, sandik()), "q": (14, 12, plaka()), "D": (21, 6, surgu("q")), "d": (18, 7, damla())},
        ipucu="Sandık yüzer, parça batar", coz="sag 10.3; atla 13.2; git 14.5; q; atla 12.8; atla 10.6; atla 9; atla 7.4; git 4.5; e; bekle 3.2; git 7.8; atla 11.5; atla 17; sag 26.5")
    # 4 ustalık: dipte bir parça, plakada bir parça; ama yalnız SON bırakılan geri gelir. Sırayı sandıkla kur
    b.oda_kur((30, 18), (2, 13), [(1, 8, 17, 13), (18, 12, 18, 13), (19, 1, 24, 15), (25, 1, 28, 4)], [(26, 1, 26, 2)], hak=2, isik=(28, 4), v={
        "c": (5, 13, sandik()), "p": (9, 13, plaka()), "D": (18, 12, surgu("p w~")), "w": (19, 5, su(6, 11, 10.85, "!p", hiz=100.0)),
        "r": (23, 15, sandik()), "q": (20, 15, plaka()), "E": (26, 3, surgu("q")), "d": (13, 13, damla())},
        ipucu="Son bırakılan ilk gelir. Suyu sandıkla çekersen sıra değişir", coz="""sag 8.45; git 8; atla 9.5; atla 12; kosul n('$w').alcakta(); sag 20.5; git 20.5; q; atla 18; git 11.3; sol 8.9; git 9.5; q; kosul n('$w').alcakta(); atla 12
        sag 19; git 19.6; atla 22; atla 23.5; q; kosul n('$w').devrede(); atla 25.6; git 28.5; bekle 4""")
    return b
