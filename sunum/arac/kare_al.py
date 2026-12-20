# kare_al.py klip t1,t2,... -> kare/aday_<klip>.jpg (etiketli pafta) ; --al klip t ad -> kare/sunum/ad.jpg
import sys, subprocess, os
from PIL import Image, ImageDraw
import os; K = os.environ.get('KDIR', 'D:/Katran_sunum/kayit/'); O = 'D:/Katran_sunum/kare/'
def kare(klip, t, yol, q=2):
    subprocess.run(['ffmpeg','-v','error','-y','-ss',str(t),'-i',K+klip+'.mp4','-frames:v','1','-q:v',str(q),yol],check=True)
if sys.argv[1] == '--al':
    # --al klip t ad [x,y,w,h kırpma, 1920x1080 uzayında]
    os.makedirs(O+'sunum', exist_ok=True)
    yol = O+'sunum/'+sys.argv[4]+'.jpg'
    kare(sys.argv[2], sys.argv[3], yol, 1)
    if len(sys.argv) > 5:
        x, y, w, h = [int(v) for v in sys.argv[5].split(',')]
        im = Image.open(yol).crop((x, y, x + w, y + h))
        hedef_w = 1920 if w >= h else int(1920 * w / h * 0.6)
        im = im.resize((hedef_w, int(hedef_w * h / w)), Image.LANCZOS) if w < hedef_w else im
        im.save(yol, quality=93)
    print('ok', sys.argv[4], Image.open(yol).size)
else:
    klip = sys.argv[1]; ts = [float(x) for x in sys.argv[2].split(',')]
    ims = []
    for t in ts:
        kare(klip, t, O+'_tmp.jpg'); im = Image.open(O+'_tmp.jpg').resize((640,360)); d = ImageDraw.Draw(im)
        d.rectangle([0,0,70,22], fill='black'); d.text((4,4), '%.1f' % t, fill='yellow'); ims.append(im)
    W = 3; H = (len(ims)+W-1)//W; s = Image.new('RGB',(640*W,360*H))
    for i, im in enumerate(ims): s.paste(im, ((i%W)*640, (i//W)*360))
    s.save(O+'aday_'+klip+'.jpg', quality=85); print(O+'aday_'+klip+'.jpg')
