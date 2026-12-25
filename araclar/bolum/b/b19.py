from bulmaca import *


def kur():
    b = Bul(19, "AYNA", "Işık senin çizdiğin yoldan gitti", motif=3, fon=11)
    # 1 öğret: aynayı çevir, huzme göze gitsin
    b.oda_kur((27, 14), (1, 11), [(1, 2, 21, 11), (22, 10, 25, 11)], dolu=[(14, 8, 14, 8)], cikis=("sag", 11), hak=0, v={
        "h": (1, 4, huzme(0)), "a": (14, 4, ayna(0, ayak=(-6, 7))), "g": (14, 7, goz()), "D": (22, 10, surgu("g")), "d": (18, 11, damla())},
        ipucu="Ayna ışığı büker. Işığı göze gönder", coz="git 8.5; e; bekle .6; sag 27.5")
    # 2: bir ayna bir kapıyı, öbür ayna öbür kapıyı açar
    b.oda_kur((30, 15), (1, 12), [(1, 2, 14, 12), (15, 11, 15, 12), (16, 2, 23, 12), (24, 11, 28, 12), (15, 7, 15, 7)], dolu=[(1, 8, 2, 8)], cikis=("sag", 12), hak=0, v={
        "h": (1, 3, huzme(0)), "a": (11, 3, ayna(0, ayak=(-5, 9))), "b": (11, 7, ayna(0, ayak=(8, 5))), "g": (3, 7, goz()), "q": (22, 7, goz()),
        "D": (15, 11, surgu("g")), "E": (24, 11, surgu("q")), "d": (21, 12, damla())},
        ipucu="İkinci aynanın kolu kapının arkasında. Işık önce sola, sonra sağa gitmeli", coz="git 6.5; e; bekle .6; sag 19; git 19.5; e; bekle .6; sag 30.5")
    # 3: yarı ayna ışığı ikiye böler. Biri yansın, biri sönsün
    b.oda_kur((32, 14), (1, 11), [(1, 2, 26, 11), (27, 10, 30, 11)], dolu=[(24, 2, 24, 6)], cikis=("sag", 11), v={
        "h": (1, 4, huzme(0)), "a": (14, 4, ayna(1, yari=True)), "q": (14, 11, goz()), "g": (23, 4, goz()), "k": (6, 11, dokum(1)), "D": (27, 10, surgu("g !q")), "d": (20, 11, damla())},
        ipucu="Sağdaki göz ışık, yerdeki göz karanlık ister. Parçan erir, ne erimez?", coz="git 6.5; q; atla 4; bekle 2.8; sag 13.6; bekle .5; git 12.4; atla 17; sag 32.5")
    # 4 ustalık: ışığın yolu senin yolun. Ona yukarıdan yeni yol çiz
    b.oda_kur((30, 15), (1, 12), [(1, 2, 21, 12), (22, 11, 28, 12), (22, 7, 28, 10)], dolu=[(22, 7, 22, 10), (10, 9, 20, 10), (21, 8, 21, 8)], isik=(26, 12), v={
        "p": (3, 12, plaka()), "h": (1, 5, huzme(0)), "c": (8, 5, ayna(1, "p")), "m": (8, 11, ayna(1, dx=0)), "n": (8, 2, ayna(0)), "a": (21, 2, ayna(0, ayak=(-9, 10), dx=8)),
        "u": (21, 11, ayna(0, dx=8)), "g": (21, 7, E("goz", "orta", dx=8)), "D": (22, 11, surgu("g")), "d": (17, 12, damla())},
        ipucu="Işık şimdi senin yolunu yakıyor. Plaka onu yukarı gönderir, gerisi son aynada", coz="git 3.5; q; atla 5.2; sag 12; git 12.5; e; bekle .5; sag 22; git 26.5; bekle 4")
    return b
