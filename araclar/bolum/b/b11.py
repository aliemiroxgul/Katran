from bulmaca import *


def kur():
    b = Bul(11, "VİNÇ", "Mıknatıs seni de taşıdı", motif=1, fon=3)
    # 1 öğret: kütüğü yetişemeyeceğin rafa vinçle koy
    b.oda_kur((25, 13), (1, 10), [(1, 2, 19, 10), (20, 9, 23, 10)], dolu=[(13, 6, 16, 6)], cikis=("sag", 10), v={
        "s": (3, 10, surucu()), "m": (6, 2, miknatis(11, "s", basla=5)), "k": (7, 10, kutuk()), "p": (14, 5, plaka(2.2, 2, )), "D": (20, 9, surgu("p")), "d": (18, 10, damla())},
        ipucu="Boşluk mıknatısı açar kapatır. Kütüğü rafa bırak", coz="git 3.5; e; sur 1.05 -1; bosluk; bekle 1.8; sur 2.0 1; bosluk; bekle 0.8; e; sag 25.5")
    # 2: vinç plaka doluyken sana gelir. Altına gir, parçanı geri çağır
    b.oda_kur((27, 13), (1, 9), [(1, 2, 25, 9), (9, 10, 19, 11)], su=[(9, 10, 19, 11)], cikis=("sag", 9), v={
        "p": (3, 9, plaka()), "m": (6, 2, miknatis(15, girdi="!p", basla=15)), "d": (23, 9, damla())},
        ipucu="Vinç plaka doluyken sana gelir. Mıknatıs katı olan seni de tutar", coz="git 3.5; q; git 5; bekle 3.2; git 6.5; kosul py() < n('$m').global_position.y + 130.0; q; tasi > 21.2; birak 1; sag 27.5")
    # 3: kütükleri üst üste diz, üstüne parçanı ekle
    b.oda_kur((27, 15), (1, 12), [(1, 2, 19, 12), (20, 2, 25, 7)], dolu=[(7, 7, 9, 7), (11, 7, 13, 7)], cikis=("sag", 7), v={
        "s": (3, 12, surucu()), "m": (6, 2, miknatis(12, "s", basla=9, menzil=4)), "k": (8, 6, kutuk()), "j": (12, 6, kutuk()), "d": (23, 7, damla())},
        ipucu="İki kütük üst üste durur. Üstlerine bir de parça sığar", coz="git 3.5; e; sur 0.8 -1; bosluk; bekle 1.5; sur 1.6 1; bosluk; bekle 1; sur 2.68 -1; bosluk; bekle 1.5; sur 2.68 1; bosluk; bekle 1.2; e; sag 16.8; atla 18.5; bekle .2; q; atla 21.5; sag 27.5")
    # 4 ustalık: önce yükü, sonra kendini karşıya geçir
    b.oda_kur((30, 14), (1, 10), [(1, 2, 28, 10), (10, 11, 19, 12), (21, 11, 23, 12)], su=[(10, 11, 19, 12)], dolu=[(25, 2, 25, 8)], isik=(27, 10), v={
        "p": (3, 10, plaka()), "e": (5, 10, kumanda()), "k": (8, 10, kutuk(-20)), "m": (7, 2, miknatis(15, girdi="!p", basla=15, cek_girdi_h="e", menzil=8)), "q": (22, 12, plaka(1.8, 2)),
        "D": (25, 9, surgu("q")), "l": (14, 2, isin(10, 2)), "d": (24, 10, damla())},
        ipucu="Kol mıknatısı açar kapatır. Vinci önce kütük için, sonra kendin için kullan", coz="git 3.5; q; git 5.5; bekle 4; e; bekle 1.6; q; bekle 4.3; e; bekle 1; git 3.5; q; git 5.5; bekle 4.2; e; git 7; kosul py() < n('$m').global_position.y + 130.0; q; tasi > 22; birak 1; atla 24.6; git 27.5; bekle 4")
    return b
