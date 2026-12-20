import sys
from PIL import Image
ims=[Image.open(f"{a}/kontrol.png") for a in sys.argv[2:]]
W=max(i.width for i in ims); S=Image.new('RGB',(W,sum(i.height for i in ims)),(0,0,0)); y=0
for i in ims: S.paste(i,(0,y)); y+=i.height
S.save(sys.argv[1])
