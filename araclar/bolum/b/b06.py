from bulmaca import *


def kur():
    b = Bul(6, "BÖLÜNME", "Artık iki kişisin", motif=0, golge=2.0)
    # 1 öğret: 3 karo duvar tek başına aşılmaz; ikincisinde parçayı geri çağırmak gerekir
    b.oda_kur((24, 14), (2, 12), [(1, 3, 22, 12)], [(9, 10, 23, 13), (17, 7, 23, 9)], cikis=("sag", 6), v={
        "a": (4.6, 7, yazi("Q   kendinden bir parça bırak", "parca")), "b": (13, 4, yazi("Q   parçanı geri çağır", "parca2")), "d": (14, 9, damla())},
        ipucu="Parçanın üstünden zıpla, sonra onu geri çağır", coz="git 8.4; q; atla 10.5; q; git 16.4; q; atla 18.4; sag 24.5")
    # 2 geliştir: plaka duvarın dibinde, parça hem ağırlık hem basamak
    b.oda_kur((22, 13), (2, 5), [(1, 1, 15, 8), (16, 4, 20, 5), (4, 9, 15, 11)], [(1, 6, 3, 11), (4, 9, 7, 11), (12, 9, 15, 11)], cikis=("sag", 5), v={
        "p": (15, 8, plaka(1.7)), "D": (17, 4, surgu("p")), "d": (9.5, 11, damla())},
        ipucu="Parça hem ağırlık olur hem basamak", coz="git 7.5; atla 12.8; git 15.4; q; atla 16.4; sag 22.5")
    # 3 ters köşe: giremediğin kuyudaki plaka. Parçayı ızgarada erit, kuyuda dondur
    b.oda_kur((24, 15), (2, 8), [(1, 3, 22, 8), (10, 1, 12, 2), (10, 10, 12, 13)], izgara=[(10, 9, 12, 9)], cikis=("sag", 8), v={
        "l": (11, 1, isin(14, 1.6, girdi="k")), "k": (6, 8, kumanda()), "p": (11, 13, plaka(2.6)), "D": (22, 3, surgu("p", 6)), "d": (18, 8, damla())},
        ipucu="Sıvı parça ızgaradan sızar, karanlıkta yeniden donar", coz="git 11.5; q; atla 9; git 6.5; e; bekle 2.6; e; bekle 3.4; sag 24.5")
    # 4 ters köşe: hava kilidi. İç kapı plaka BOŞKEN açık: içeri gir, parçanı uzaktan geri çağır
    b.oda_kur((25, 13), (2, 10), [(1, 4, 10, 10), (11, 9, 12, 10), (13, 3, 17, 10), (18, 6, 23, 7)], cikis=("sag", 7), v={
        "p": (6, 10, plaka()), "D": (11, 9, surgu("p")), "E": (19, 6, surgu("!p")), "d": (22, 7, damla())},
        ipucu="İkinci kapı plaka boşken açık. Parçan uzaktan da geri gelir", coz="git 6.5; q; sag 13.5; q; git 17.4; q; atla 18.6; sag 25.5")
    # 5 ustalık: parça yukarıda alt kapıyı tutar, sen eriyip aşağı inersin
    b.oda_kur((26, 15), (2, 6), [(1, 2, 16, 6), (12, 1, 14, 1), (8, 8, 21, 12), (22, 8, 24, 9)], [(16, 8, 16, 10)], izgara=[(12, 7, 14, 7)], v={
        "k": (4, 6, kumanda()), "p": (8, 6, plaka()), "l": (13, 1, isin(13, 1.8, girdi="k")),
        "D": (16, 11, surgu("p")), "d": (9, 12, damla())}, isik=(23, 9),
        ipucu="Aşağı ancak eriyerek inersin. İnmeden önce yukarıda ne bırakmalısın?", coz="git 4.5; e; git 8.5; q; git 13.5; form 1; bekle 0.5; tut 0.9 -1; form 0; sag 18; q; git 21.4; q; atla 22.6; git 23.5; bekle 4")
    return b
