"""Uzak dalları izler: yeni ya da güncellenmiş dalları ve içlerindeki asset isteklerini raporlar.

    python sanat/araclar/dal_kontrol.py            # rapor; görülenleri kaydeder
    python sanat/araclar/dal_kontrol.py --bak      # rapor, ama kaydetme (deneme)
    python sanat/araclar/dal_kontrol.py --sifirla  # şu anki tüm dalları "görüldü" say

Durum dosyası .git/katran_dallar.json (repoya girmez).
Asset isteği: dalın kökündeki ASSET_ISTEK.md tablosunda durumu "istek" olan satırlar.
Çıktının son satırı makine için: YENI=<n> ISTEK=<n>
"""
import json, os, subprocess, sys

KOK = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
DURUM = os.path.join(KOK, ".git", "katran_dallar.json")
ATLA = {"origin/HEAD", "origin/main"}


def git(*a, ok=False):
    r = subprocess.run(["git", "-C", KOK, *a], capture_output=True, text=True, encoding="utf-8", errors="replace")
    if r.returncode and not ok:
        raise SystemExit(f"git {' '.join(a)}: {r.stderr.strip()}")
    return r.stdout.strip() if r.returncode == 0 else ""


def istekler(dal):
    """ASSET_ISTEK.md tablosundan durumu 'istek' olan satırlar"""
    metin = git("show", f"{dal}:ASSET_ISTEK.md", ok=True)
    satirlar = []
    basliklar = None
    for s in metin.splitlines():
        s = s.strip()
        if not s.startswith("|"):
            continue
        hucre = [h.strip() for h in s.strip("|").split("|")]
        if basliklar is None:
            basliklar = [h.lower() for h in hucre]
            continue
        if set("".join(hucre)) <= set("-: "):
            continue
        d = dict(zip(basliklar, hucre))
        if d.get("durum", "").lower() in ("istek", "", "yeni"):
            satirlar.append(d)
    return satirlar


def main():
    bak = "--bak" in sys.argv
    git("fetch", "--prune", "origin")
    dallar = {}
    for s in git("for-each-ref", "--format=%(refname:short) %(objectname)", "refs/remotes/origin").splitlines():
        ad, sha = s.split()
        if ad not in ATLA and ad != "origin":
            dallar[ad] = sha
    eski = json.load(open(DURUM, encoding="utf-8")) if os.path.exists(DURUM) else {}
    if "--sifirla" in sys.argv:
        json.dump(dallar, open(DURUM, "w", encoding="utf-8"), indent=1)
        print("sifirlandi:", ", ".join(dallar) or "-")
        print("YENI=0 ISTEK=0")
        return
    yeni = 0
    toplam_istek = 0
    for ad, sha in sorted(dallar.items()):
        if eski.get(ad) == sha:
            continue
        yeni += 1
        taban = eski.get(ad) or git("merge-base", "origin/main", ad, ok=True)
        aralik = f"{taban}..{ad}" if taban else ad
        print(f"=== {ad}  ({'güncellendi' if ad in eski else 'YENİ DAL'})  {sha[:7]}")
        print(git("log", "--format=  %h %an  %ad  %s", "--date=format:%m-%d %H:%M", aralik, ok=True) or "  (commit yok)")
        print("  değişen dosyalar:")
        for f in git("diff", "--stat=100", "--stat-count=40", f"origin/main...{ad}", ok=True).splitlines():
            print("   ", f)
    # bekleyen istekler: dal değişmese de "istek" durumundaki satır bitene kadar raporlanır
    for ad in sorted(dallar):
        ist = istekler(ad)
        toplam_istek += len(ist)
        if ist:
            print(f"=== {ad}: BEKLEYEN ASSET İSTEĞİ {len(ist)} satır (ASSET_ISTEK.md)")
            for d in ist:
                print("   -", " | ".join(f"{k}: {v}" for k, v in d.items() if v))
    for ad in sorted(set(eski) - set(dallar)):
        print(f"=== {ad}  silindi")
    if not bak:
        json.dump(dallar, open(DURUM, "w", encoding="utf-8"), indent=1)
    if yeni == 0:
        print("yeni dal yok")
    print(f"YENI={yeni} ISTEK={toplam_istek}")


if __name__ == "__main__":
    main()
