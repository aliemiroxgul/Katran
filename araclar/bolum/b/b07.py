from bulmaca import *


def kur():
    b = Bul(7, "TERAZİ", "Ağırlığını kendin seç", motif=1, fon=0)
    # 1 öğret: iki parça üst üste, 4 karo duvar
    b.oda_kur((20, 12), (2, 10), [(1, 2, 18, 10), (15, 7, 16, 11)], [(9, 7, 14, 11), (17, 7, 19, 11)], hak=2, cikis=("alt", 15), v={
        "a": (4.6, 5, yazi("Artık iki parçan var\nS + Q   son parçayı geri çağır", "parca3")), "d": (12, 6, damla())},
        ipucu="İki parça üst üste durur", coz="git 8.4; q; q; atla 10; git 16")
    # 2: sandık seni kaldırabilir ama beklemez. Asansörü iki parçayla tut, binince geri çağır
    b.oda_kur((26, 20), (9, 12), [(1, 3, 10, 12), (9, 1, 10, 2), (11, 3, 18, 11), (16, 12, 18, 12), (2, 13, 4, 18), (19, 3, 24, 6)], hak=2, giris=("ust", 9), cikis=("sag", 6), v={
        "c": (6, 12, sandik()), "t": (3, 13, terazi(14, -1, 2.9, 2.8, 5, makara=9.5)), "d": (22, 6, damla())},
        ipucu="Sandık ağır basınca asansör sensiz kalkar. Onu tutacak ağırlığı önce koy", coz="git 9.5; atla 12; git 17.5; q; q; git 13; git 10; sol 5.32; git 6; git 10; atla 12; git 15.2; atla 16.5; sq; sq; kosul n('$t').k > 195.0; sag 26.5")
    # 3: karşı ağırlık bir kapı. Parçalar kefede kalınca kapı havada durur
    b.oda_kur((26, 13), (2, 8), [(1, 3, 11, 8), (5, 9, 7, 11), (13, 4, 15, 8), (12, 7, 24, 8), (17, 1, 24, 8)], [(21, 5, 25, 12)], hak=2, cikis=("sag", 4), v={
        "t": (6, 9, terazi(8, -0.4, 2.9, 2.9, 2, makara=6, yuk2=2, blok2=64.0)), "d": (19, 8, damla())},
        ipucu="Eşit ağırlıkta terazi olduğu yerde kalır", coz="git 6.5; q; q; kosul n('$t').k > 78.0; atla 9; sag 20.4; sq; sq; q; q; atla 22; sag 26.5")
    # 4 ustalık: bir parça üst kapıda kalmalı. Asansörü öbür parça + küçük sandık tutar, sıra önemli
    b.oda_kur((31, 20), (1, 5), [(1, 2, 9, 5), (8, 6, 9, 7), (1, 8, 9, 12), (10, 3, 24, 11), (21, 12, 24, 12), (2, 13, 4, 18), (25, 3, 29, 6)], [(26, 3, 26, 4)], hak=2, isik=(29, 6), v={
        "c": (6, 12, sandik()), "u": (17, 11, sandik(size=V(40, 40), kutle=1)), "p": (12, 11, plaka()), "D": (26, 5, surgu("p")),
        "t": (3, 13, terazi(19.5, -1, 2.9, 3.7, 5, makara=4.6)), "d": (15, 11, damla())},
        ipucu="Geri çağırınca hep SON parça gelir. Kapıdakini ilk bırak", coz="""sag 9; git 9; atla 10.8; git 12.5; q; atla 14.5; sag 21.6; q; git 19.5; git 14.6; atla 10.6; git 9; sol 5.32; git 6; git 9.2; atla 10.8; git 11.2; atla 14.5
        git 19.8; atla 23.9; sq; sol 21.55; kosul n('$t').k > 195.0; atla 25.6; git 29.5; bekle 4""")
    return b
