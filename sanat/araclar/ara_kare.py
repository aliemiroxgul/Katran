"""Katran: animasyon ara kareleri (in-between) hattı.

Codex'e bir ailenin mevcut karelerini yan yana verir, her ardışık iki karenin tam ortasındaki pozu çizdirir;
çıkan kareleri mevcut karelerle aynı ölçek, taban çizgisi ve yatay çapaya oturtup araya dizer.

  python -I ara_kare.py hazirla [aile ...]   # sanat/codex_ara/<aile>/ işlerini kurar (ref.png, istem.txt, refs.txt)
  python -I ara_kare.py kes <aile>           # codex_ara/<aile>/ara.png -> kontrol görüntüsü + codex_ara/<aile>/cikti/
  python -I ara_kare.py yaz <aile>           # cikti/ karelerini sanat/kare'ye <aile>_0..2N-1 olarak yazar (eskiler yedeklenir)
"""
import sys, json, shutil, pathlib, re
import numpy as np, cv2
from PIL import Image

SANAT = pathlib.Path(__file__).resolve().parents[1]
KARE = SANAT / "kare"
ISLER = SANAT / "codex_ara"
YEDEK = SANAT / "revize" / "kare_yedek"

# aile: (döngü mü, sahne tarifi)
AILE = {
    "bekleme": (True, "the tar creature standing idle and breathing slowly, drips sliding down"),
    "yurumeb": (True, "the tar creature's slow heavy shuffling walk cycle"),
    "surunmeb": (True, "the liquid tar puddle crawling forward like a slug, a hump travelling along its body"),
    "gaz": (True, "the creature as a floating cloud of black smoke with two glowing eyes, churning slowly"),
    "inis": (False, "the tar creature landing from a fall: impact squash, splat, rebound, settle"),
    "damla": (False, "a falling tar drop with eyes stretching, rounding and splashing flat on the ground"),
    "cekme": (False, "the tar creature pulling a lever or handle down with both arms"),
    "irkilme": (False, "the tar creature flinching from hot light, shrinking and cowering more and more"),
    "erime": (False, "the tar creature melting from standing into a flat puddle"),
    "firlat": (False, "the tar creature throwing a paint drop forward overarm"),
    "firlaty": (False, "the tar creature throwing a paint drop straight upward"),
    "ziplamab": (False, "the tar creature's jump: crouch, launch stretch, rising, tucked top, falling stretch, pre-landing"),
    "fenerci": (True, "the pale white lantern keeper's slow sneaking walk cycle, holding a lantern on a stick"),
    "fenerf": (False, "the pale lantern keeper alerted and searching: startled, peering forward, peering back, raising the lantern high"),
    "fenersil": (False, "the pale lantern keeper wiping paint off the lantern glass, then holding it out again"),
    "fenerv": (False, "the pale lantern keeper being hit by tar paint, staggering and collapsing, lantern dropped"),
    "gardiyan": (True, "the pale bulky guard's heavy walk cycle behind a round shield with a bulb"),
    "gardv": (False, "the pale bulky guard being hit by tar paint, staggering and collapsing, shield falling"),
    "guve": (True, "a moth's wing flap cycle"),
    "ampul": (True, "a moth carrying a light bulb, flapping its wings in a loop"),
    "ampuld": (False, "a bulb-carrying moth charging, diving down and flaring"),
    "sican": (True, "a sewer rat's running gallop cycle"),
    "yolcu0": (True, "a pedestrian man in coat and hat walking cycle"),
    "yolcu1": (True, "a pedestrian woman in coat with umbrella walking cycle"),
    "yolcu2": (True, "a pedestrian man with shoulder bag walking cycle"),
    "yolcu3": (True, "a pedestrian man in coat and hat with briefcase walking cycle"),
}

def kareler(aile):
    fs = sorted(KARE.glob(f"{aile}_[0-9]*.png"), key=lambda p: int(p.stem.rsplit("_", 1)[1]))
    return [p for p in fs if re.fullmatch(rf"{re.escape(aile)}_\d+", p.stem)]

def hazirla(aile):
    loop, tarif = AILE[aile]
    fs = kareler(aile)
    n = len(fs)
    m = n if loop else n - 1
    ims = [Image.open(f).convert("RGBA") for f in fs]
    cw, ch = ims[0].size
    gap = max(24, cw // 4)
    W = n * cw + (n + 1) * gap
    H = ch + 2 * gap
    ref = Image.new("RGB", (W, H), (0, 255, 0))
    for i, im in enumerate(ims):
        ref.paste(im, (gap + i * (cw + gap), gap), im)
    d = ISLER / aile
    d.mkdir(parents=True, exist_ok=True)
    ref.save(d / "ref.png")
    (d / "refs.txt").write_text("ref.png\n", encoding="utf-8")
    satir = 1 if m * cw * 1.35 < 1500 or m <= 3 else 2
    cifts = []
    for k in range(m):
        cifts.append(f"new frame {k + 1} = exactly halfway between reference frame {k + 1} and reference frame {(k + 1) % n + 1}")
    duzen = ("one single row" if satir == 1 else f"two rows ({(m + 1) // 2} frames in the top row, the rest in the bottom row, read left to right, top row first)")
    istem = (
        f"Using your image generation tool, create one image and save it as ara.png in the current directory. "
        f"The attached image ref.png shows {n} existing animation frames of a 2D game sprite, in order from left to right: {tarif}. "
        f"Your job is classic 2D animation in-betweening: draw ONLY the {m} missing in-between frames that make the motion smooth. "
        + "; ".join(cifts) + ". "
        "Each in-between pose must sit visually exactly halfway: limbs, body, drips, wings, cloth and eyes halfway between the two "
        "neighbouring key poses, following arcs, not a blend or ghosted double image. "
        "Copy the character EXACTLY from the reference: identical design, proportions, head size, eye placement, surface shading, "
        "drips, brush texture and painting style; same size on the page as the reference frames, same facing direction, strict side view. "
        f"Layout: {duzen} of {m} separate complete figures, in the order listed, each with wide empty green space around it, "
        "nothing touching or overlapping, nothing cut off by the image edge, all figures of a row resting on the same invisible ground line. "
        "Art style: hand-painted 2D game art in ink and gouache, STRICTLY MONOCHROME grayscale exactly like the reference, "
        "NOT pixel art, NOT 3D render, no motion blur, no speed lines, no ghosting, no extra limbs, no text, no frame numbers, no watermark. "
        "Background: one perfectly flat uniform pure chroma green (#00FF00) everywhere, no gradient, no shadow on the green, no floor line; "
        "the sprite contains no green."
    )
    (d / "istem.txt").write_text(istem, encoding="utf-8")
    json.dump({"aile": aile, "n": n, "m": m, "loop": loop, "hucre": [cw, ch]}, open(d / "is.json", "w"))
    print(aile, n, "->", m, "ara kare", "satir", satir)

def key(path):
    rgb = np.array(Image.open(path).convert("RGB")).astype(np.float32)
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    gx = g - np.maximum(r, b)
    alpha = np.clip(1 - (gx - 30) / (100 - 30), 0, 1)
    gray = 0.3 * r + 0.59 * np.minimum(g, np.maximum(r, b)) + 0.11 * b
    a8 = (alpha * 255).astype(np.uint8)
    a8 = cv2.erode(a8, np.ones((2, 2), np.uint8))
    a8 = cv2.GaussianBlur(a8, (3, 3), 0)
    return np.dstack([gray, gray, gray, a8]).clip(0, 255).astype(np.uint8)

def parcalar(img, want, min_area=900):
    m = (img[..., 3] > 20).astype(np.uint8)
    m = cv2.dilate(m, np.ones((13, 13), np.uint8))
    n, lab, st, cen = cv2.connectedComponentsWithStats(m)
    big = sorted([i for i in range(1, n) if st[i][4] >= min_area], key=lambda i: -st[i][4])[:want]
    small = [i for i in range(1, n) if i not in big and st[i][4] > 20]
    owner = {i: [i] for i in big}
    for i in small:
        j = min(big, key=lambda k: np.hypot(cen[k][0] - cen[i][0], (cen[k][1] - cen[i][1]) * 2))
        owner[j].append(i)
    # okuma sırası: satırlar
    big.sort(key=lambda i: cen[i][1])
    rows, cur = [], []
    for i in big:
        if cur and cen[i][1] - np.mean([cen[k][1] for k in cur]) > img.shape[0] * 0.18:
            rows.append(cur); cur = []
        cur.append(i)
    if cur: rows.append(cur)
    out = []
    for r in rows:
        for i in sorted(r, key=lambda i: cen[i][0]):
            mask = np.isin(lab, owner[i]) & (img[..., 3] > 0)
            ys, xs = np.where(mask)
            part = img.copy(); part[~mask] = 0
            out.append(part[ys.min():ys.max() + 1, xs.min():xs.max() + 1])
    return out

def olc(a):
    """alfa sınır kutusu, alt taban ve kütle merkezi x."""
    al = a[..., 3].astype(np.float32)
    ys, xs = np.where(al > 8)
    col = al.sum(0)
    cx = (col * np.arange(len(col))).sum() / max(col.sum(), 1)
    return xs.min(), ys.min(), xs.max() + 1, ys.max() + 1, cx, al.sum()

UCAN = {"guve", "ampul", "ampuld"}

def yerlestir(p, axp, ayp, tx, ty, cw, ch, pay=2):
    """p çizimini, içindeki (axp, ayp) noktası hücrede (tx, ty)'ye gelecek şekilde koyar.
    Hücreden taşacaksa kırpmak yerine o noktanın çevresinde sığacak kadar küçültür."""
    ys, xs = np.where(p[..., 3] > 8)
    x0, x1, y0, y1 = xs.min(), xs.max() + 1, ys.min(), ys.max() + 1
    f = 1.0
    for ihtiyac, yer in ((axp - x0, tx - pay), (x1 - axp, cw - pay - tx), (ayp - y0, ty - pay), (y1 - ayp, ch - pay - ty)):
        if ihtiyac > 0 and yer < ihtiyac:
            f = min(f, max(yer, 1) / ihtiyac)
    if f < 1.0:
        p = cv2.resize(p, (max(1, int(round(p.shape[1] * f))), max(1, int(round(p.shape[0] * f)))), interpolation=cv2.INTER_AREA)
        axp, ayp = axp * f, ayp * f
    ox, oy = int(round(tx - axp)), int(round(ty - ayp))
    cell = np.zeros((ch, cw, 4), np.uint8)
    a0, b0 = max(0, ox), max(0, oy); a1, b1 = min(cw, ox + p.shape[1]), min(ch, oy + p.shape[0])
    if a1 > a0 and b1 > b0:
        cell[b0:b1, a0:a1] = p[b0 - oy:b1 - oy, a0 - ox:a1 - ox]
    return cell, f

def bas(a):
    """uçan böcek: sağdaki %25'lik şeridin (baş + anten) alfa ağırlık merkezi ve sağ uç."""
    al = a[..., 3].astype(np.float32)
    ys, xs = np.where(al > 8)
    x0, x1 = xs.min(), xs.max() + 1
    serit = al[:, int(x1 - (x1 - x0) * 0.25):x1]
    row = serit.sum(1)
    cy = (row * np.arange(len(row))).sum() / max(row.sum(), 1)
    return x1, cy

def kes(aile):
    d = ISLER / aile
    js = json.load(open(d / "is.json"))
    n, m, loop = js["n"], js["m"], js["loop"]
    cw, ch = js["hucre"]
    # asıl kareler: yaz() bir kez çalıştıysa sanat/kare yeni numaralıdır, yedekten oku
    yd = [YEDEK / f"{aile}_{i}.png" for i in range(n)]
    kaynak = yd if all(f.exists() for f in yd) else kareler(aile)[:n]
    orig = [np.array(Image.open(f).convert("RGBA")) for f in kaynak]
    yeni = parcalar(key(d / "ara.png"), m)
    if len(yeni) != m:
        print(f"UYARI {aile}: {len(yeni)} parça, {m} bekleniyordu");
    # ölçek: komşu karelerin ortalama alfa kütlesinin kökü / yeni karenin kökü (boy yerine alan: poz değişse de kararlı)
    oran = []
    for k, p in enumerate(yeni):
        a, b = orig[k], orig[(k + 1) % n]
        ka = (olc(a)[5] + olc(b)[5]) / 2
        oran.append(np.sqrt(ka / max(olc(p)[5], 1)))
    s = float(np.median(oran))
    print(aile, "ölçek", round(s, 3), "tekil", [round(o, 2) for o in oran])
    out = d / "cikti"; shutil.rmtree(out, ignore_errors=True); out.mkdir()
    seq = []
    for k in range(n):
        seq.append(orig[k])
        if k < len(yeni):
            p = yeni[k]
            p = cv2.resize(p, (max(1, int(p.shape[1] * s)), max(1, int(p.shape[0] * s))), interpolation=cv2.INTER_AREA)
            a, b = orig[k], orig[(k + 1) % n]
            ma, mb = olc(a), olc(b)
            taban = int(round((ma[3] + mb[3]) / 2))
            cx = (ma[4] + mb[4]) / 2
            pm = olc(p)
            axp, ayp, tx, ty = pm[4], pm[3], cx, taban
            if aile in UCAN:
                (ax, ay), (bx, by), (px, py) = bas(a), bas(b), bas(p)
                axp, ayp, tx, ty = px, py, (ax + bx) / 2, (ay + by) / 2
            cell, f = yerlestir(p, axp, ayp, tx, ty, cw, ch)
            if f < 1.0: print(f"  not: ara {k} hücreye sığsın diye {f:.3f} küçültüldü")
            seq.append(cell)
    for i, c in enumerate(seq):
        Image.fromarray(c).save(out / f"{aile}_{i}.png")
    # kontrol görüntüsü
    H = 160
    row = Image.new("RGB", (len(seq) * (int(cw * H / ch) + 6) + 6, H + 30), (80, 130, 80))
    x = 6
    for i, c in enumerate(seq):
        im = Image.fromarray(c).resize((int(cw * H / ch), H))
        bg = Image.new("RGB", im.size, (60, 100, 60) if i % 2 else (90, 140, 90))
        bg.paste(im, (0, 0), im); row.paste(bg, (x, 4)); x += im.width + 6
    row.save(d / "kontrol.png")
    print(aile, "->", len(seq), "kare")

def yaz(aile):
    d = ISLER / aile / "cikti"
    fs = sorted(d.glob(f"{aile}_*.png"), key=lambda p: int(p.stem.rsplit("_", 1)[1]))
    YEDEK.mkdir(parents=True, exist_ok=True)
    for f in kareler(aile):
        if not (YEDEK / f.name).exists():
            shutil.copy2(f, YEDEK / f.name)
    for f in fs:
        shutil.copy2(f, KARE / f.name)
    print(aile, len(fs), "kare yazıldı")

def tek(aile, k):
    """Tek ara kareyi yeniden çizdir: codex_ara/<aile>_k<k>/ (komşu iki asıl kare yan yana)."""
    loop, tarif = AILE[aile]
    js = json.load(open(ISLER / aile / "is.json")); n = js["n"]
    m2 = 2 * n if loop else 2 * n - 1
    A = Image.open(KARE / f"{aile}_{k - 1}.png").convert("RGBA"); B = Image.open(KARE / f"{aile}_{(k + 1) % m2}.png").convert("RGBA")
    cw, ch = A.size; gap = max(40, cw // 3)
    ref = Image.new("RGB", (2 * cw + 3 * gap, ch + 2 * gap), (0, 255, 0))
    ref.paste(A, (gap, gap), A); ref.paste(B, (2 * gap + cw, gap), B)
    d = ISLER / f"{aile}_k{k}"; d.mkdir(exist_ok=True); ref.save(d / "ref.png")
    (d / "refs.txt").write_text("ref.png\n", encoding="utf-8")
    ek = (ISLER / aile / "duzelt.txt").read_text(encoding="utf-8").strip() if (ISLER / aile / "duzelt.txt").exists() else ""
    (d / "istem.txt").write_text(
        f"Using your image generation tool, create one image and save it as ara.png in the current directory. "
        f"The attached ref.png shows two consecutive key frames of a 2D game sprite ({tarif}): frame A on the left, frame B on the right. "
        "Draw exactly ONE new figure: the in-between pose exactly halfway between A and B (classic 2D animation in-betweening, "
        "following arcs, not a blend or ghost). It must be the very same character as A and B: identical design, proportions, "
        "head, eyes, surface texture, drips, hair/cloth, brush style, same size and same facing direction. " + ek +
        " One single complete figure centered with wide empty green space around it, nothing cut off. STRICTLY MONOCHROME grayscale "
        "hand-painted 2D game art exactly like the reference; no text, no numbers, no motion blur, no ghosting. Background: one flat "
        "uniform pure chroma green (#00FF00), no shadow, no floor line; the sprite contains no green.", encoding="utf-8")
    json.dump({"aile": aile, "k": k, "hucre": [cw, ch]}, open(d / "is.json", "w"))
    print("tek is", d.name)

def tekkes(aile, k):
    d = ISLER / f"{aile}_k{k}"
    js = json.load(open(ISLER / aile / "is.json")); n = js["n"]; loop = js["loop"]
    m2 = 2 * n if loop else 2 * n - 1
    a = np.array(Image.open(KARE / f"{aile}_{k - 1}.png").convert("RGBA")); b = np.array(Image.open(KARE / f"{aile}_{(k + 1) % m2}.png").convert("RGBA"))
    p = parcalar(key(d / "ara.png"), 1)[0]
    s_ = float(np.sqrt(((olc(a)[5] + olc(b)[5]) / 2) / max(olc(p)[5], 1)))
    p = cv2.resize(p, (max(1, int(p.shape[1] * s_)), max(1, int(p.shape[0] * s_))), interpolation=cv2.INTER_AREA)
    ch, cw = a.shape[:2]
    ma, mb, pm = olc(a), olc(b), olc(p)
    taban = int(round((ma[3] + mb[3]) / 2))
    axp, ayp, tx, ty = pm[4], pm[3], (ma[4] + mb[4]) / 2, taban
    if aile in UCAN:
        (ax, ay), (bx, by), (px, py) = bas(a), bas(b), bas(p)
        axp, ayp, tx, ty = px, py, (ax + bx) / 2, (ay + by) / 2
    cell, f = yerlestir(p, axp, ayp, tx, ty, cw, ch)
    if f < 1.0: print("  hücreye sığsın diye ek ölçek", round(f, 3))
    Image.fromarray(cell).save(KARE / f"{aile}_{k}.png")
    if (ISLER / aile / "cikti").exists():
        Image.fromarray(cell).save(ISLER / aile / "cikti" / f"{aile}_{k}.png")
    print("tekkes", aile, k, "ölçek", round(s_, 3))

if __name__ == "__main__":
    c = sys.argv[1]
    if c in ("tek", "tekkes"):
        {"tek": tek, "tekkes": tekkes}[c](sys.argv[2], int(sys.argv[3])); sys.exit()
    ad = sys.argv[2:] or list(AILE)
    for a in ad:
        {"hazirla": hazirla, "kes": kes, "yaz": yaz}[c](a)
