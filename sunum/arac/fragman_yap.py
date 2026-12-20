# Fragman kurgucusu (v3): python fragman_yap.py kurgu.json muzik.json cikti.mp4
# kurgu.json: {"toplam": sn,
#   "cekimler": [{"t": başlangıç (fragmanda, esas alınır), "klip", "bas" (klipte), "hiz"?, "kirp"? [x,y,w,h],
#                 "ort"? [[x,y,w,h],...] (klipte boyanacak kutular), "zoom"? [z0,z1], "odak"? [fx,fy],
#                 "giris"/"cikis"? "kesme|karar|beyaz", "gecis_sn"?, "oyun_sesi_db"?}],
#   "yazilar": [{"metin","bas","son","stil": "slogan|logo","konum"?: "ust|alt"}]}
# Her çekimin süresi bir sonrakinin "t"sinden kare sayısı olarak hesaplanır: kesmeler kayma yapmaz.
# muzik.json: {"parcalar":[{"dosya","kaynak_bas","kaynak_son","fragman_bas","giris_gecis","cikis_gecis","ses_db","kuyruk"?}]}
import json, subprocess, sys, os, shutil, random, math
from PIL import Image, ImageDraw, ImageFont, ImageFilter

KLIPLER = ['D:/Katran_sunum/kayit_temiz/', 'D:/Katran_sunum/kayit/']
MUZIK = 'D:/Katran_dal/sunum/ses/muzik/'
FONT = 'D:/Katran_dal/sunum/sanat/font/Inter.ttf'
IS = 'D:/Katran_sunum/fragman/is/'
W, H, FPS = 1920, 1080, 30

def ff(*a):
    subprocess.run(['ffmpeg', '-nostdin', '-v', 'error', '-y', *a], check=True)

def klip_yolu(ad):
    for k in KLIPLER:
        if os.path.exists(k + ad + '.mp4'):
            return k + ad + '.mp4'
    raise FileNotFoundError(ad)

def font(boy, agirlik=700):
    f = ImageFont.truetype(FONT, boy)
    try:
        eks = f.get_variation_axes()
        f.set_variation_by_axes([32, agirlik] if len(eks) == 2 else [agirlik])
    except Exception:
        try:
            f.set_variation_by_name('Bold' if agirlik >= 650 else 'Regular')
        except Exception:
            pass
    return f

def tr_buyuk(s):
    return s.replace('i', 'İ').replace('ı', 'I').upper()

def aralikli(d, xy, metin, f, aralik, renk):
    x, y = xy
    for c in metin:
        d.text((x, y), c, font=f, fill=renk)
        x += d.textlength(c, font=f) + aralik

def aralikli_gen(d, metin, f, aralik):
    return sum(d.textlength(c, font=f) for c in metin) + aralik * (len(metin) - 1)

def slogan_png(y, yol):
    """Oyunun başlığı gibi: kalın, geniş aralıklı büyük harf, hafif ışıma; arkasında yumuşak koyu bant."""
    metin = tr_buyuk(y['metin'])
    konum = y.get('konum', 'ust')
    f = font(68, 700)
    aralik = 9
    bant = Image.new('L', (W, H), 0)
    bd = ImageDraw.Draw(bant)
    yuk = 340
    for i in range(yuk):
        a = int(215 * (1 - i / yuk) ** 1.4)
        yy = i if konum == 'ust' else H - 1 - i
        bd.line([(0, yy), (W, yy)], fill=a)
    im = Image.new('RGBA', (W, H), (0, 0, 0, 0))
    im.putalpha(bant)
    yazi = Image.new('RGBA', (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(yazi)
    gen = aralikli_gen(d, metin, f, aralik)
    x = (W - gen) / 2
    ty = 118 if konum == 'ust' else H - 190
    aralikli(d, (x, ty), metin, f, aralik, (242, 242, 238, 255))
    isima = yazi.filter(ImageFilter.GaussianBlur(14))
    isima.putalpha(isima.getchannel('A').point(lambda v: int(v * 0.55)))
    im = Image.alpha_composite(im, isima)
    im = Image.alpha_composite(im, yazi)
    im.save(yol)

# --- KATRAN logosu: oyunun menüsündeki gibi harf harf tutuşan neon, ayaklarından damlayan katran (scripts/menu.gd) ---
BASLIK = "K A T R A N"
AKINTI = [[0, 0.16, 0.11, 2.6], [2, 0.12, 0.16, 2.0], [2, 0.9, 0.09, 3.0], [4, 0.5, 0.13, 3.2], [6, 0.17, 0.1, 2.4],
          [8, 0.9, 0.14, 2.6], [10, 0.16, 0.12, 3.0], [10, 0.86, 0.08, 2.0]]

def smooth(a, b, x):
    x = min(1.0, max(0.0, (x - a) / (b - a)))
    return x * x * (3 - 2 * x)

def logo_kareleri(y, klasor, n):
    os.makedirs(klasor, exist_ok=True)
    rnd = random.Random(7)
    boy = int(y.get('boy', 150))
    s = boy / 78.0
    f = font(boy, 700)
    f_alt = font(int(19 * s), 400)
    f_jam = font(int(15 * s), 600)
    x0, y0 = W * 0.09, H * 0.43           # taban çizgisi (menüdeki gibi solda)
    ac = [0.5 + i * 0.09 + rnd.uniform(0.0, 0.25) for i in range(len(BASLIK))]
    olcu = ImageDraw.Draw(Image.new('L', (8, 8)))
    gen = [olcu.textlength(c, font=f) for c in BASLIK]
    kiv = [0.0] * len(BASLIK)
    for k in range(n):
        t = k / FPS
        for i in range(len(BASLIK)):
            d = t - ac[i]
            if 0.0 < d < 0.35:
                kiv[i] = rnd.uniform(0.1, 1.0)
            elif d >= 0.35:
                kiv[i] = 1.0
        yazi = Image.new('RGBA', (W, H), (0, 0, 0, 0))
        dr = ImageDraw.Draw(yazi)
        x = x0
        for i, ch in enumerate(BASLIK):
            kk = kiv[i] if t >= ac[i] else 0.0
            v = 0.08 + 1.5 * kk if kk > 0.0 else 0.06
            g = int(255 * min(1.0, v))
            renk = (g, g, g, 255)
            if ch != ' ':
                dr.text((x, y0), ch, font=f, fill=renk, anchor='ls')
            for a in AKINTI:
                if a[0] == i and t > 2.0:
                    u = math.fmod((t - 2.0) * a[2] + a[1] * 3.0, 1.0)
                    px, py = x + gen[i] * a[1], y0 - 2.0 * s
                    kal = a[3] * s
                    b = (smooth(0.0, 0.72, u) * 20.0 if u < 0.72 else 20.0 * (1.0 - smooth(0.72, 0.86, u))) * s
                    if b > 0.5 * s:
                        dr.rectangle([px - kal * 0.5, py, px + kal * 0.5, py + b], fill=renk)
                        r = kal * 0.75
                        dr.ellipse([px - r, py + b - r, px + r, py + b + r], fill=renk)
                    if u >= 0.72:
                        dd = (u - 0.72) / 0.28
                        al = int(255 * (1.0 - smooth(0.2, 0.55, dd)))
                        r = kal * 0.8
                        cy = py + (20.0 + 130.0 * dd * dd) * s
                        if al > 0:
                            dr.ellipse([px - r, cy - r, px + r, cy + r], fill=(g, g, g, al))
            x += gen[i]
        isima = yazi.filter(ImageFilter.GaussianBlur(18))
        isima.putalpha(isima.getchannel('A').point(lambda q: int(q * 0.6)))
        im = Image.alpha_composite(Image.new('RGBA', (W, H), (0, 0, 0, 0)), isima)
        im = Image.alpha_composite(im, yazi)
        da = ImageDraw.Draw(im)
        sa = smooth(1.4, 2.4, t)
        if sa > 0 and y.get('alt'):
            da.text((x0 + 4 * s, y0 + 48 * s), y['alt'], font=f_alt, fill=(232, 232, 230, int(255 * sa)), anchor='ls')
        ja = smooth(1.9, 2.9, t)
        if ja > 0 and y.get('jam'):
            aralikli(da, (x0 + 5 * s, y0 + 66 * s), tr_buyuk(y['jam']), f_jam, 5, (205, 205, 210, int(255 * ja)))
        im.save(os.path.join(klasor, f'{k:04d}.png'))

def cekim_yap(c, kare, yol):
    sure = kare / FPS
    hiz = float(c.get('hiz', 1.0))
    vf = []
    for (x, y, w, h) in c.get('ort', []) or []:
        vf.append(f'drawbox=x={x}:y={y}:w={w}:h={h}:color=0x0c0c0c:t=fill')
    if c.get('kirp'):
        x, y, w, h = c['kirp']
        vf.append(f'crop={w}:{h}:{x}:{y}')
    vf += [f'fps={FPS}', f'setpts=(PTS-STARTPTS)/{hiz}', f'fps={FPS}']
    if c.get('zoom'):
        z0, z1 = c['zoom']
        fx, fy = c.get('odak', [0.5, 0.5])
        vf += [f'scale={W * 2}:{H * 2}:flags=lanczos',
               f"zoompan=z='{z0}+({z1}-{z0})*on/{max(1, kare - 1)}':x='(iw-iw/zoom)*{fx}':y='(ih-ih/zoom)*{fy}':d=1:s={W}x{H}:fps={FPS}"]
    else:
        vf.append(f'scale={W}:{H}:flags=lanczos')
    vf.append('setsar=1')
    db = float(c.get('oyun_sesi_db', -10))
    af = [f'atempo={hiz}'] if hiz != 1.0 else []
    af.append(f'volume={db}dB')
    gs = float(c.get('gecis_sn', 0.35))
    for uc, ad in (('giris', 'in'), ('cikis', 'out')):
        g = c.get(uc, 'kesme')
        if g in ('karar', 'beyaz'):
            st = 0 if ad == 'in' else max(0.0, sure - gs)
            renk = 'white' if g == 'beyaz' else 'black'
            vf.append(f'fade=t={ad}:st={st:.3f}:d={gs}:color={renk}')
            af.append(f'afade=t={ad}:st={st:.3f}:d={gs}')
    if c.get('ses_cikis'):
        sc = float(c['ses_cikis'])
        af.append(f'afade=t=out:st={max(0.0, sure - sc):.3f}:d={sc}')
    af += ['aresample=48000', 'aformat=channel_layouts=stereo', f'apad=whole_dur={sure:.4f}', f'atrim=0:{sure:.4f}']
    cikis = ['-frames:v', str(kare), '-c:v', 'libx264', '-preset', 'fast', '-crf', '16', '-pix_fmt', 'yuv420p', '-c:a', 'pcm_s16le', yol]
    if c['klip'] == 'SIYAH':
        # oyun kayıtları tam aralık (pc): siyah da tam aralık olsun, yoksa 16 gri görünür
        ff('-f', 'lavfi', '-i', f'color=black:s={W}x{H}:r={FPS}', '-f', 'lavfi', '-i', 'anullsrc=r=48000:cl=stereo',
           '-vf', 'scale=out_range=full,format=yuv420p', '-color_range', 'pc', '-af', f'atrim=0:{sure:.4f}', *cikis)
    else:
        oku = sure * hiz + 0.5
        ek = c.get('ek_ses')   # başka klipten bindirilen ses: {"klip", "bas", "db"}
        if ek:
            fc = (f"[0:v]{','.join(vf)}[v];[0:a]{','.join(af)}[a0];"
                  f"[1:a]volume={float(ek.get('db', 0))}dB,aresample=48000,aformat=channel_layouts=stereo,"
                  f"apad=whole_dur={sure:.4f},atrim=0:{sure:.4f}[a1];"
                  f"[a0][a1]amix=inputs=2:normalize=0:duration=first[a]")
            ff('-ss', f"{float(c['bas']):.3f}", '-t', f'{oku:.3f}', '-i', klip_yolu(c['klip']),
               '-ss', f"{float(ek['bas']):.3f}", '-t', f'{sure + 0.5:.3f}', '-i', klip_yolu(ek['klip']),
               '-filter_complex', fc, '-map', '[v]', '-map', '[a]', *cikis)
        else:
            ff('-ss', f"{float(c['bas']):.3f}", '-t', f'{oku:.3f}', '-i', klip_yolu(c['klip']),
               '-vf', ','.join(vf), '-af', ','.join(af), *cikis)

def main(kurgu_yol, muzik_yol, cikti):
    kurgu = json.load(open(kurgu_yol, encoding='utf-8'))
    muzik = json.load(open(muzik_yol, encoding='utf-8'))
    cek = kurgu['cekimler']
    sinir = [round(float(c['t']) * FPS) for c in cek] + [round(float(kurgu['toplam']) * FPS)]
    toplam_kare = sinir[-1]
    toplam = toplam_kare / FPS
    if os.environ.get('SADECE_SES') and os.path.exists(IS + 'yazili.mkv'):
        return muzik_ve_karisim(muzik, toplam, cikti)
    shutil.rmtree(IS, ignore_errors=True)
    os.makedirs(IS)
    # 1) çekimler: kare sayısı kesin, 1080p30, oyun sesiyle
    parcalar = []
    for i, c in enumerate(cek):
        kare = sinir[i + 1] - sinir[i]
        assert kare > 0, (i, c)
        yol = IS + f'c{i:02d}.mkv'
        cekim_yap(c, kare, yol)
        parcalar.append(yol)
    with open(IS + 'liste.txt', 'w') as f:
        for p in parcalar:
            f.write(f"file '{p}'\n")
    ff('-f', 'concat', '-safe', '0', '-i', IS + 'liste.txt', '-c', 'copy', IS + 'goruntu.mkv')
    # 2) yazılar ve logo, en sonda genel kararma
    girdi = ['-i', IS + 'goruntu.mkv']
    zincir, son = [], '[0:v]'
    n = 1
    for j, y in enumerate(kurgu.get('yazilar', [])):
        b, s = float(y['bas']), min(float(y['son']), toplam)
        if y.get('stil') == 'logo':
            kl = IS + f'logo{j}'
            logo_kareleri(y, kl, int(round((s - b) * FPS)) + 1)
            girdi += ['-framerate', str(FPS), '-i', kl + '/%04d.png']
            zincir.append(f'[{n}:v]format=rgba,setpts=PTS-STARTPTS+{b:.3f}/TB[t{j}]')
        else:
            png = IS + f'y{j:02d}.png'
            slogan_png(y, png)
            girdi += ['-loop', '1', '-t', f'{toplam:.3f}', '-i', png]
            fd = 0.3
            zincir.append(f'[{n}:v]format=rgba,fade=t=in:st={b:.3f}:d={fd}:alpha=1,fade=t=out:st={s - fd:.3f}:d={fd}:alpha=1[t{j}]')
        zincir.append(f"{son}[t{j}]overlay=0:0:eof_action=pass:enable='between(t,{b:.3f},{s:.3f})'[v{j}]")
        son = f'[v{j}]'
        n += 1
    kd = float(kurgu.get('son_kararma', 1.3))
    zincir.append(f'{son}fade=t=out:st={toplam - kd:.3f}:d={kd}:color=black,format=yuv420p[vson]')
    ff(*girdi, '-filter_complex', ';'.join(zincir), '-map', '[vson]', '-map', '0:a', '-frames:v', str(toplam_kare),
       '-c:v', 'libx264', '-preset', 'medium', '-crf', '16', '-c:a', 'copy', IS + 'yazili.mkv')
    muzik_ve_karisim(muzik, toplam, cikti)

def muzik_ve_karisim(muzik, toplam, cikti):
    # 3) müzik: AGY planındaki parçalar, gecikme + giriş/çıkış geçişi (+ isteğe bağlı yankı kuyruğu)
    mgir, mfilt, metik = [], [], []
    for k, p in enumerate(muzik['parcalar']):
        mgir += ['-i', MUZIK + p['dosya']]
        ks, ke = float(p['kaynak_bas']), float(p['kaynak_son'])
        d = ke - ks
        gi, ci = float(p.get('giris_gecis', 0)), float(p.get('cikis_gecis', 0))
        x = f'[{k}:a]atrim={ks:.3f}:{ke:.3f},asetpts=PTS-STARTPTS,aresample=48000,aformat=channel_layouts=stereo,volume={float(p.get("ses_db", 0))}dB'
        if gi > 0:
            x += f',afade=t=in:st=0:d={gi}'
        if ci > 0:
            x += f',afade=t=out:st={d - ci:.3f}:d={ci}'
        if p.get('kuyruk'):
            x += ',apad=pad_dur=1.2,aecho=0.8:0.55:140|290|450:0.35|0.22|0.12'
        ms = int(round(float(p['fragman_bas']) * 1000))
        x += f',adelay={ms}|{ms}[m{k}]'
        mfilt.append(x)
        metik.append(f'[m{k}]')
    mfilt.append(''.join(metik) + f'amix=inputs={len(metik)}:normalize=0,apad=whole_dur={toplam:.3f},atrim=0:{toplam:.3f}[muz]')
    ff(*mgir, '-filter_complex', ';'.join(mfilt), '-map', '[muz]', '-c:a', 'pcm_s16le', IS + 'muzik.wav')
    # 4) karışım: müzik + oyun sesi, -14 LUFS, süre görüntüyle birebir
    ff('-i', IS + 'yazili.mkv', '-i', IS + 'muzik.wav', '-filter_complex',
       f'[1:a][0:a]amix=inputs=2:normalize=0:duration=first,loudnorm=I=-14:TP=-1.5:LRA=11,aresample=48000,atrim=0:{toplam:.4f}[a]',
       '-map', '0:v', '-map', '[a]', '-c:v', 'copy', '-c:a', 'aac', '-b:a', '256k', '-t', f'{toplam:.4f}', '-movflags', '+faststart', cikti)
    print('fragman:', cikti, f'{toplam:.3f} sn')

if __name__ == '__main__':
    main(*sys.argv[1:4])
