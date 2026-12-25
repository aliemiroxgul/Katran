from bulmaca import *


def kur():
    b = Bul(20, "FENERE ÇIKIŞ", "Öğrendiğin her şeyle yukarı çıktın", motif=0, fon=12)
    # 1 yankı + mancınık: kapağı yankın tutar
    b.oda_kur((29, 17), (2, 14), [(1, 8, 27, 14), (1, 2, 27, 6), (12, 7, 14, 7)], cikis=("sag", 6), hak=0, v={
        "y": (6, 14, yanki(1, 12)), "n": (11, 14, namlu("", 80, 1100)), "p": (23, 14, plaka()), "K": (12, 7, kapak("p", 3)), "d": (20, 6, damla())},
        ipucu="Plakada biri durmalı, mancınıkta biri. Kayıt plağı ne işe yarıyordu?", coz="git 6.5; e; git 9.6; atla 13.6; git 23.5; e; bekle 3.2; git 11.5; kosul py() < n('$K').global_position.y - 30; dur; sag 29.5")
    # 2 boru + huzme + ayna: zincirleme
    b.oda_kur((30, 16), (1, 13), [(1, 2, 24, 13), (25, 12, 28, 13)], dolu=[(9, 5, 14, 5), (9, 9, 14, 9), (9, 6, 9, 8), (14, 6, 14, 8), (18, 9, 18, 9)], cikis=("sag", 13), v={
        "h": (1, 3, huzme(0)), "a": (5, 3, ayna(1, yari=True)), "u": (5.9, 12.9, boru([(5.9, 7)], [(9.6, 7)])), "p": (11, 8, plaka(4)), "c": (18, 3, ayna(0, "p")), "g": (18, 8, goz()),
        "D": (25, 12, surgu("g")), "d": (21, 13, damla())},
        ipucu="Parçan ışıkta erir, boru onu plakaya taşır. Gerisi zincirleme gelir", coz="git 5.5; q; atla 9; bekle 6; sag 30.5")
    # 3 sigorta + buz: donmuş su yükselemez
    b.oda_kur((30, 15), (1, 7), [(1, 2, 28, 7), (9, 8, 18, 12)], dolu=[(18, 10, 18, 12), (24, 2, 24, 5)], su=[], cikis=("sag", 7), v={
        "q": (3, 7, plaka()), "a": (6, 7, yuva(True)), "w": (9, 8, su(10, 5, 3, "!a", "q")), "b": (21, 7, yuva()), "D": (24, 6, surgu("b")), "d": (27, 7, damla())},
        ipucu="Sigorta pompayı besler, pompa durunca su yükselir. Buzun altındaki su yükselemez", coz="git 3.5; q; atla 5.4; bekle 1; git 6.5; e; sag 10; bekle .4; git 16.8; atla 18.5; atla 20.4; git 21.5; e; bekle .4; sag 30.5")
    # 4 akım + vinç: mıknatısın akımını kütük taşır
    b.oda_kur((31, 13), (2, 9), [(1, 2, 29, 9), (14, 10, 23, 11)], su=[(14, 10, 23, 11)], cikis=("sag", 9), v={
        "k": (5, 9, kutuk()), "t": (8, 9, temas()), "p": (1, 9, plaka(1.4)), "m": (11, 2, miknatis(14, girdi="!p", basla=14, cek_girdi_h="t")), "d": (28, 9, damla())},
        ipucu="Mıknatıs akım ister, vinç plakayı dinler. Tek parçan var, onu geri çağırman gerekecek", coz="sag 7.6; atla 5; git 1.9; q; atla 4; bekle 3.6; atla 8.5; atla 10.4; git 11.5; kosul py() < n('$m').global_position.y + 130; q; tasi > 24.6; birak 1; sag 31.5")
    # 5 son: sigorta, ayna, mancınık. Fenere çıkan yol
    b.oda_kur((31, 17), (1, 14), [(1, 8, 29, 14), (1, 2, 29, 6), (15, 7, 17, 7)], isik=(27, 6), v={
        "a": (4, 14, yuva(True)), "l": (8, 8, isin(7, 4, girdi="a")), "b": (11, 14, yuva()), "n": (14, 14, namlu("", 80, 1100)),
        "h": (29, 10, huzme(180, "b")), "c": (21, 10, ayna(0, ayak=(3, 4))), "g": (21, 8, goz()), "K": (15, 7, kapak("g", 3)), "d": (22, 6, damla())},
        ipucu="Önce yolunu karart, sonra feneri yak, sonra ışığı kapağa gönder", coz="git 4.5; e; git 11.5; e; git 12.7; atla 16.6; git 24.5; e; bekle .8; git 14.5; kosul py() < n('$K').global_position.y - 30; dur; git 27.5; bekle 4")
    return b
