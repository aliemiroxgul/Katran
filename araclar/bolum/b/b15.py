from bulmaca import *


def kur():
    b = Bul(15, "MANCINIK", "Uçmayı öğrendin, inmeyi de", motif=0, fon=7)
    # 1 öğret: açını seç, kendini karşıya at
    b.oda_kur((30, 15), (1, 11), [(1, 2, 28, 11), (10, 12, 20, 13)], su=[(10, 12, 20, 13)], cikis=("sag", 11), hak=0, v={
        "s": (3, 11, surucu()), "n": (7, 11, namlu("s", 85, 1000)), "d": (26, 11, damla())},
        ipucu="Kumandayla açıyı ayarla, sonra beşiğe gir. Noktalar düşeceğin yeri gösterir", coz="git 3.5; e; sur 0.97 1; e; git 7.5; tasi > 21.5; dur; sag 30.5")
    # 2: parçanı aşırt. Alçak atış duvara çarpar
    b.oda_kur((28, 15), (1, 12), [(1, 2, 23, 12), (24, 11, 26, 12)], dolu=[(12, 6, 12, 10), (17, 9, 22, 9)], cikis=("sag", 12), v={
        "s": (3, 12, surucu()), "n": (7, 12, namlu("s", 40, 1100)), "p": (19, 8, plaka(5)), "D": (24, 11, surgu("p")), "d": (20, 12, damla())},
        ipucu="Aynı yere iki yol vardır: alçak ve yüksek", coz="git 3.5; e; sur 0.77 -1; e; git 7.5; q; atla 10; bekle 3; sag 28.5")
    # 3: önce parça yüksekten, sonra sen alçaktan
    b.oda_kur((32, 16), (1, 12), [(1, 2, 30, 12), (10, 13, 21, 14)], su=[(10, 13, 21, 14)], dolu=[(15, 5, 19, 5), (27, 2, 27, 10)], cikis=("sag", 12), v={
        "s": (3, 12, surucu()), "n": (7, 12, namlu("s", 85, 1100, en_az=20.0)), "p": (17, 4, plaka(5)), "D": (27, 11, surgu("p")), "d": (25, 12, damla())},
        ipucu="Rafa yüksekten, karşı kıyıya alçaktan gidilir", coz="git 3.5; e; sur 0.56 1; e; git 7.5; q; atla 5; bekle 3; git 3.5; e; sur 1.08 1; e; git 7.5; tasi > 21.8; dur; sag 32.5")
    # 4 ustalık: kütüğü rafa at, kapak açılsın, kendini yukarı at
    b.oda_kur((29, 17), (1, 14), [(1, 8, 27, 14), (1, 2, 27, 6), (12, 7, 14, 7)], dolu=[(22, 11, 27, 11)], isik=(25, 6), v={
        "s": (3, 14, surucu()), "k": (6, 14, dokum(1)), "n": (11, 14, namlu("s", 60, 1100)), "p": (25, 10, plaka(3.4, 2, )), "K": (12, 7, kapak("p", 3)), "d": (19, 6, damla())},
        ipucu="Plaka iki ağırlık ister. Mancınık kütüğü de atar", coz="git 3.5; e; sur 0.5 1; e; git 6.5; q; atla 4; bekle 2.8; sag 10.25; git 7; bekle 3; git 3.5; e; sur 1.06 -1; e; git 11.5; kosul py() < n('$K').global_position.y - 30; dur; git 25.5; bekle 4")
    return b
