"""Bölüm 6-20: oda dizilimleri.  python bolumler.py [no...]"""
import sys
from cekirdek import Bolum
import odalar as o

D = dict(damla=True)


def b6():   # döküm hattına giriş: lamba, kanal, kalıp
    b = Bolum(6, "CÜRUF YOLU", "Ocaklar arkanda kaldı", zemin=0, golge=1.35)
    o.giris(b, "Fenerin altında koca bir fabrika var"); o.lambalar(b, 2); o.presler(b, 2, **D); o.kanal(b, 280); o.sizma(b, 130, **D); o.sicak_kol(b); o.duz(b, 200)
    o.ocak_cik(b, 300, **D); o.cokme(b, 4); o.dusman(b, "guve"); o.inis(b, 300); o.bant(b, -150.0, 2); o.anahtar(b, 1); o.lambalar(b, 3, **D); o.kanal(b, 360)
    o.presler(b, 3); b.cikis()
    return b


def b7():   # pres ağırlıklı
    b = Bolum(7, "PRES HATTI", "Presler sustu", zemin=8, golge=1.15, arka="factory")
    o.giris(b); o.presler(b, 3); o.bant(b, -150.0, 2); o.sicak_kol(b, **D); o.asansor(b, 240); o.lambalar(b, 3, **D); o.anahtar(b, 2); o.inis(b, 200)
    o.dusman(b, "fenerci"); o.kanal(b, 320); o.presler(b, 4, 150, **D); o.sizma(b, 180); o.bant(b, -165.0, 3); o.ocak_cik(b, 300, **D); o.cokme(b, 5, **D); o.inis(b, 300)
    o.anahtar(b, 3); b.cikis()
    return b


def b8():   # su ve sel
    b = Bolum(8, "TAŞKIN TÜNELİ", "Sular çekildi", zemin=0, golge=1.22, arka="sewer")
    o.giris(b); o.cokme(b, 4, tur="su"); o.parkur(b, 6, 15); o.sizma(b, 160, **D); o.sel(b, 1500); o.ocak_cik(b, 280); o.lambalar(b, 3, **D); o.ruzgar(b, 430); o.inis(b, 300, **D)
    o.kanal(b, 340, tur="su"); o.presler(b, 3, **D); o.parkur(b, 8, 18); o.sicak_kol(b); o.cokme(b, 6, damla=True, tur="su"); o.sel(b, 2000); b.cikis()
    return b


def b9():   # karanlık
    b = Bolum(9, "KARANLIK DEPO", "Karanlık seni sakladı", zemin=0, golge=0.81)
    o.giris(b, "Işık varsa, yakan da var"); o.karanlik(b, 3); o.dusman(b, "gardiyan"); o.sizma(b, 150); o.karanlik(b, 4); o.presler(b, 3, **D); o.asansor(b, 260); o.lambalar(b, 3, **D)
    o.anahtar(b, 2); o.inis(b, 260, **D); o.dusman(b, "guve"); o.kanal(b, 320); o.karanlik(b, 5); o.sicak_kol(b); o.cokme(b, 5, **D); o.dusman(b, "fenerci"); b.cikis()
    return b


def b10():   # yarı final: hepsi
    b = Bolum(10, "BÜYÜK OCAK", "Ocak söndü, asıl fabrika uyandı", zemin=8, golge=1.35)
    o.giris(b); o.kanal(b, 360); o.anahtar(b, 2); o.ocak_cik(b, 320, **D); o.cokme(b, 5); o.lambalar(b, 4, **D); o.dusman(b, "dron"); o.inis(b, 300); o.bant(b, -165.0, 3); o.sicak_kol(b, **D)
    o.presler(b, 4, 150, **D); o.karanlik(b, 4); o.ocak_cik(b, 300); o.ruzgar(b, 460); o.kanal(b, 440); o.inis(b, 300, **D); o.anahtar(b, 3); o.sel(b, 1900); b.cikis()
    return b


def b11():
    b = Bolum(11, "HURDA MIKNATISI", "Mıknatıs bıraktı seni", zemin=8, golge=1.35)
    o.giris(b, "Daha derinde yeni makineler"); o.mik(b, 380); o.presler(b, 3); o.mik(b, 520, 1); o.sizma(b, 160, **D); o.mik_sutun(b, 2); o.lambalar(b, 3); o.inis(b, 200, **D)
    o.mik_birak(b, **D); o.anahtar(b, 2); o.dusman(b, "gardiyan"); o.mik(b, 700, 2); o.cokme(b, 5); o.mik_sutun(b, 3); o.kanal(b, 360); o.inis(b, 380); o.bant(b, -160.0, 3)
    o.mik(b, 480, 0, damla=True, yazi=False); o.sicak_kol(b); o.presler(b, 4, 150, **D); o.mik_birak(b); o.lambalar(b, 4, **D); o.mik(b, 820, 2, yazi=False); b.cikis()
    return b


def b12():
    b = Bolum(12, "VAKUM HATTI", "Borular seni tükürdü", zemin=8, golge=1.22, arka="sewer")
    o.giris(b); o.vak(b); o.lambalar(b, 3); o.vak_kol(b, **D); o.presler(b, 3); o.vak_dikey(b, 260); o.mik(b, 460, 0, **D); o.vak(b, True); o.inis(b, 260)
    o.parkur(b, 7, 17); o.vak_zincir(b, **D); o.dusman(b, "fenerci"); o.kanal(b, 340); o.vak_kol(b); o.sicak_kol(b); o.vak_dikey(b, 300); o.cokme(b, 5, **D); o.mik_birak(b)
    o.inis(b, 300); o.vak(b, True, **D); o.anahtar(b, 2); o.vak_zincir(b, **D); o.karanlik(b, 3); o.sel(b, 2000); b.cikis()
    return b


def b13():
    b = Bolum(13, "BUZHANE", "Buzlar çözüldü", zemin=0, golge=1.55)
    o.giris(b, "Soğuk burada işine yarar"); o.buz(b, 420); o.lambalar(b, 3, **D); o.buz(b, 560, 2); o.presler(b, 3); o.buz_vardiya(b, 3, **D); o.sizma(b, 170); o.buz(b, 480, 0, True)
    o.mik_sutun(b, 2); o.vak(b, True, **D); o.inis(b, 260); o.buz_sicak(b); o.dusman(b, "guve"); o.buz(b, 660, 3); o.anahtar(b, 2); o.kanal(b, 340); o.buz_vardiya(b, 4, **D)
    o.vak_dikey(b, 280); o.mik(b, 520, 1); o.inis(b, 280, **D); o.buz_sicak(b); o.cokme(b, 5, tur="su"); o.buz(b, 620, 2, True, **D); o.sel(b, 1700); b.cikis()
    return b


def b14():
    b = Bolum(14, "ÇARK KULESİ", "Çarklar durdu", zemin=8, golge=1.28)
    o.giris(b); o.volan(b); o.presler(b, 3); o.volan(b, 150, 0.6, True, **D); o.sizma(b, 150); o.volan_yukari(b, 200); o.lambalar(b, 3, **D); o.volan_cift(b); o.inis(b, 200)
    o.mik(b, 520, 1); o.dusman(b, "gardiyan"); o.volan_yukari(b, 200); o.buz(b, 520, 2); o.volan_yukari(b, 200); o.cokme(b, 5, **D); o.vak_kol(b, **D); o.inis(b, 400); o.sicak_kol(b)
    o.volan(b, 165, 0.75, **D); o.anahtar(b, 2); o.volan_cift(b, **D); o.buz_vardiya(b, 3); o.kanal(b, 380); o.volan(b, 150, 0.8, True); b.cikis()
    return b


def b15():
    b = Bolum(15, "MANCINIK AVLUSU", "Yere sağlam bastın", zemin=0, golge=1.35)
    o.giris(b); o.fir(b, 380); o.lambalar(b, 3); o.fir_yukari(b, 190, **D); o.presler(b, 3); o.fir(b, 460, True); o.inis(b, 190); o.vak(b, True, **D); o.fir_zincir(b, 3)
    o.dusman(b, "dron"); o.volan(b, 150, 0.65); o.fir(b, 540, True, **D); o.sicak_kol(b); o.mik_birak(b); o.fir_yukari(b, 200); o.fir_yukari(b, 200); o.cokme(b, 5, **D); o.buz(b, 560, 2)
    o.inis(b, 400); o.fir_zincir(b, 4, **D); o.anahtar(b, 2); o.vak_zincir(b); o.bant(b, -165.0, 3); o.fir(b, 500, True); o.fir_zincir(b, 5, **D); b.cikis()
    return b


def b16():
    b = Bolum(16, "TÜRBİN DAİRESİ", "Türbin son kez döndü", zemin=8, golge=1.15)
    o.giris(b); o.tur_yukari(b, 300); o.presler(b, 3); o.tur_duz(b); o.inis(b, 300, **D); o.fir(b, 460, True); o.tur_duz(b, 1); o.lambalar(b, 3, **D); o.vak_kol(b)
    o.tur_yukari(b, 320, **D); o.mik(b, 560, 1); o.dusman(b, "fenerci"); o.tur_duz(b, 0, 1); o.volan_cift(b); o.inis(b, 320); o.sicak_kol(b, **D); o.ruzgar(b, 440); o.tur_duz(b, 2, 0, 10.0)
    o.buz_vardiya(b, 3, **D); o.anahtar(b, 2); o.tur_yukari(b, 300); o.cokme(b, 5); o.inis(b, 300); o.tur_duz(b, 1, 1, 10.0, **D); o.sel(b, 1900); b.cikis()
    return b


def b17():
    b = Bolum(17, "BIÇKIHANE", "Bıçaklar köreldi", zemin=0, golge=1.28)
    o.giris(b); o.tes_zemin(b, 2); o.lambalar(b, 3); o.tes_sizma(b, 3, **D); o.volan(b, 150, 0.65); o.tes_dikey(b, 3); o.presler(b, 3, **D); o.tes_bant(b, 2); o.fir_yukari(b, 200)
    o.vak(b, True); o.tes_zemin(b, 3, 160.0, **D); o.dusman(b, "guve"); o.mik(b, 560, 1); o.inis(b, 200); o.tes_sizma(b, 5); o.tur_duz(b, 1, **D); o.tes_dikey(b, 4, **D); o.sicak_kol(b)
    o.buz(b, 600, 2); o.tes_bant(b, 3); o.kanal(b, 380); o.anahtar(b, 2); o.tes_zemin(b, 3, 170.0); o.fir_zincir(b, 3, **D); o.tes_dikey(b, 5); b.cikis()
    return b


def b18():
    b = Bolum(18, "YILDIRIM SANTRALİ", "Akım kesildi", zemin=8, golge=1.01)
    o.giris(b, "Katı kal, çarpılma"); o.tes_tun(b, 200); o.lambalar(b, 3); o.tesla_lamba(b, 2, **D); o.vak_kol(b); o.tesla_sicak(b); o.tur_yukari(b, 300); o.presler(b, 3, **D); o.tes_tun(b, 260, **D)
    o.volan(b, 150, 0.7, True); o.inis(b, 300); o.karanlik(b, 3); o.tesla_lamba(b, 3); o.fir(b, 500, True); o.mik(b, 640, 2); o.dusman(b, "gardiyan"); o.tesla_sicak(b, **D); o.vak_zincir(b)
    o.buz_vardiya(b, 3, **D); o.tes_dikey(b, 3); o.tes_tun(b, 280); o.anahtar(b, 2); o.tesla_lamba(b, 3, **D); o.sel(b, 1700); b.cikis()
    return b


def b19():
    b = Bolum(19, "AYNALI SALON", "Işığı kendine çevirdin", zemin=0, golge=1.49)
    o.giris(b, "Bu kez ışık senin elinde"); o.ayna(b); o.presler(b, 3); o.ayna_iki(b, **D); o.tes_zemin(b, 2); o.volan_yukari(b, 200); o.lambalar(b, 3, **D); o.ayna(b, **D); o.vak(b, True)
    o.inis(b, 200); o.tesla_lamba(b, 2); o.ayna_uc(b); o.fir_zincir(b, 3, **D); o.dusman(b, "dron"); o.buz_sicak(b); o.ayna_iki(b); o.mik_birak(b); o.tur_duz(b, 1, **D); o.tes_sizma(b, 4)
    o.anahtar(b, 2); o.ayna_uc(b, **D); o.kanal(b, 380); b.cikis()
    return b


def b20():
    b = Bolum(20, "HADDEHANE", "Geriye yalnız makine kaldı", zemin=8, golge=1.22)
    o.giris(b); o.hadde(b, 2100, 160.0, 1); o.mik(b, 560, 1); o.presler(b, 3, **D); o.vak_zincir(b); o.buz(b, 600, 2, True); o.volan_yukari(b, 200); o.tes_dikey(b, 4, **D); o.inis(b, 200)
    o.hadde_mancinik(b); o.tesla_lamba(b, 2, **D); o.tur_duz(b, 1, 1, 10.0); o.ayna_iki(b, **D); o.volan_cift(b); o.tesla_sicak(b); o.fir_zincir(b, 4, **D); o.dusman(b, "gardiyan")
    o.vak_dikey(b, 280); o.mik_birak(b); o.inis(b, 280); o.tes_zemin(b, 3, 170.0); o.anahtar(b, 3, ) ; o.hadde(b, 3000, 172.0, 2); b.cikis()
    return b


if __name__ == "__main__":
    if not sys.argv[1:]: sys.exit("Eski üretici: 6-20 artık yap.py ile yapılıyor. Yine de istiyorsan bölüm numarası ver (sahnenin üstüne yazar).")
    for no in ([int(a) for a in sys.argv[1:]] or range(11, 21)):
        b = globals()[f"b{no}"]()
        w, oda, dam = b.kaydet()
        print(f"{no:2d} {b.ad:18s} en={w:.0f} oda={oda} damla={dam}")
