"""Dönen oda çözücüsü: Katran (1x2 karo sayılır) yürür, 2 karo zıplar, E ile oda döner. En kısa tur sayısını bulur.
Durum: harita yönü, Katran karosu, kutu karoları."""
from collections import deque


def don(h, y):
    n = len(h)
    return ["".join(h[n - 1 - x][r] if y > 0 else h[x][n - 1 - r] for x in range(n)) for r in range(n)]


def kdon(p, n, y):
    c, r = p
    return (n - 1 - r, c) if y > 0 else (r, n - 1 - c)


def coz(h, bas, bitti, kutular=(), azami=16):
    """bitti(tur, (c, r), kutular) -> bool. Dönüş: komut listesi."""
    n = len(h); H = [h]
    for _ in range(3): H.append(don(H[-1], 1))
    def dus(t, p, ku, kor=True):
        c, r = p
        while r + 1 < n and H[t][r + 1][c] != "#" and (c, r + 1) not in ku:
            r += 1
            if kor and H[t][r][c] == "k": return None
        return (c, r)
    def kutu_dus(t, ku):
        ku = sorted(ku, key=lambda q: -q[1]); y = []
        for q in ku: y.append(dus(t, q, set(y) , False))
        return tuple(sorted(y))
    def gez(t, p, ku):   # yürü + zıpla ile varılan karolar (gövde 2 karo boyunda)
        S = {p: []}; Q = deque([p]); k = set(ku)
        bos = lambda c, r: 0 <= c < n and 0 <= r < n and H[t][r][c] == "." and (c, r) not in k
        while Q:
            c, r = Q.popleft()
            for d in (-1, 1):
                for up in (0, 1, 2):
                    if up and any(H[t][min(n - 1, max(0, r + j))][min(n - 1, max(0, c + i * d))] == "k" for i in range(0, 4) for j in range(-4, 2)): break   # koru yakınından zıplama: çok ince iş
                    if up and not all(bos(c, r - j) and (bos(c, r - j - 1) or r - j - 1 < 0) for j in range(1, up + 1)): break
                    for uz in ((1,) if up == 0 else (1, 2, 3)):
                        if not all(bos(c + d * i, r - up) and bos(c + d * i, r - up - 1) for i in range(1, uz + 1)): break
                        y = dus(t, (c + d * uz, r - up), k)
                        if y is None: break
                        if not bos(*y) or not bos(y[0], y[1] - 1): continue
                        if y not in S: S[y] = S[(c, r)] + [y]; Q.append(y)
        return S
    b = (0, bas, tuple(sorted(kutular))); gor = {b}; Q = deque([(b, [])])
    while Q:
        (t, p, ku), iz = Q.popleft()
        S = gez(t, p, ku)
        for y in S:
            if bitti(t, y, ku): return iz + [("yuru", S[y])]
        if len([a for a in iz if a[0] != "yuru"]) >= azami: continue
        for y in S:
            for d in (1, -1):
                t2 = (t + d) % 4
                a, u = y, (y[0], y[1] - 1)   # gövdenin orta karosu: ayak karosu sayılır (merkez 25 px yukarıda)
                k2 = kutu_dus(t2, [kdon(q, n, d) for q in ku])
                p2 = kdon(a, n, d)
                if H[t2][p2[1]][p2[0]] != "." or p2 in k2: continue
                if p2[1] == 0 or H[t2][p2[1] - 1][p2[0]] == "#":   # başı tavana gelir: altı boşsa iner, değilse oda dönmez
                    if p2[1] + 1 >= n or H[t2][p2[1] + 1][p2[0]] == "#": continue
                p2 = dus(t2, p2, set(k2))
                if p2 is None: continue
                s = (t2, p2, k2)
                if s not in gor:
                    gor.add(s); Q.append((s, iz + [("yuru", S[y]), ("E" if d > 0 else "SE",)]))
    return None


def komut(yol, bas, c0):
    """Çözüm -> bot adımları (c0: tamburun odadaki sol sütunu)."""
    s, p = [], None
    for a in yol:
        if a[0] == "yuru":
            for q in a[1]:
                if p is None: p = bas
                s.append(f"{'atla' if q[1] < p[1] or abs(q[0] - p[0]) > 1 else 'git'} {c0 + q[0] + .5}; dur")
                p = q
        else:
            s += ["e" if a[0] == "E" else "se", "dur"]; p = (-9, 99)   # dönünce yer değişti: ilk adım yürüyüş değilse zıplar
    return "; ".join(s)
