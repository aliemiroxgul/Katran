from bulmaca import *


def kur():
    b = Bul(10, "BÜYÜK OCAK", "Bir parçan artık çelik", motif=2, fon=2)
    # 1 öğret: plaka iki ağırlık ister
    b.oda_kur((24, 12), (2, 9), [(1, 3, 18, 9), (19, 8, 22, 9)], cikis=("sag", 9), v={
        "k": (7, 9, dokum(1)), "a": (7, 4, yazi("Kalıba bir parça bırak", "dokum")), "p": (14, 9, plaka(2.2, 2)), "D": (20, 8, surgu("p")), "d": (17, 9, damla())},
        ipucu="Plakadaki iki nokta iki ağırlık demek. Kütük iki ağırlıktır", coz="git 7.5; q; atla 9.6; bekle 2.8; atla 5.4; sag 13.6; atla 16.6; sag 24.5")
    # 2: erimiş metal yolu. Kütükleri yakıp köprü yap
    b.oda_kur((26, 12), (2, 8), [(1, 2, 24, 8), (13, 9, 18, 9)], metal=[(13, 9, 18, 9)], cikis=("sag", 8), v={
        "k": (7, 8, dokum(2)), "d": (22, 8, damla())},
        ipucu="Kütük erimiş metalde yanmaz", coz="git 7.5; q; atla 9.6; bekle 2.8; atla 5.4; sag 12.7; git 7.5; q; atla 9.6; bekle 2.8; atla 5.4; sag 13.8; git 14.6; atla 20; sag 26.5")
    # 3: iki kütük, bir parça, üç iş. Hangisi ışıkta kalabilir?
    b.oda_kur((29, 12), (1, 9), [(1, 2, 24, 9), (25, 8, 27, 9)], cikis=("sag", 9), v={
        "p": (4, 9, plaka()), "k": (8, 9, dokum(2)), "q": (15, 9, plaka()), "g": (21, 9, goz()), "l": (15, 2, isin(9, 2)), "m": (21, 2, isin(9, 2)),
        "D": (25, 8, surgu("p q !g")), "d": (18, 9, damla())},
        ipucu="Parça ışıkta erir, kütük erimez. Karanlıkta hangisi yeter?", coz="git 8.5; q; atla 10.6; bekle 2.8; atla 6.4; sag 20.6; git 10.6; git 8.5; q; atla 10.6; bekle 2.8; atla 6.4; sag 14.6; atla 12; bekle 1; git 4.5; q; atla 6.4; git 12.8; atla 17.4; git 18.8; bekle 1.5; atla 23.4; sag 29.5")
    # 4 ustalık: kütük kapağın üstünde bekler. Kefeye bin, parçanı çağır, kütük düşsün
    b.oda_kur((28, 20), (1, 6), [(1, 2, 13, 6), (10, 7, 11, 18), (13, 7, 13, 12), (14, 11, 14, 12), (15, 3, 20, 12), (16, 13, 18, 13), (21, 3, 26, 7)], isik=(25, 7), v={
        "p": (3, 6, plaka()), "k": (6, 6, dokum(1)), "T": (10, 7, kapak("!p")), "t": (10, 13, terazi(6.5, 0, 1.9, 2.8, 5, makara=5, dx=20)), "d": (23, 7, damla())},
        ipucu="Kapak plaka doluyken kapalı. Kefeye bindikten sonra ne değişmeli?", coz="git 6.5; q; atla 8.6; bekle 2.8; atla 4.9; git 3.5; q; atla 5.2; sag 10.05; git 9.4; atla 12.7; sag 13.4; bekle 1.2; git 17.5; q; kosul n('$t').k > 195.0; atla 22; git 25.5; bekle 4")
    return b
