#!/bin/bash
# bak.sh 6 [cikti.jpg]: bölümü kurar, çözüm botunu koşar, oda karelerini tek resimde toplar
cd "$(dirname "$0")/../.."; N=$(printf %02d $1); C=${2:-/tmp/bak_$N.jpg}; T=$(mktemp -d)
python araclar/bolum/yap.py $1 || exit 1
[ -z "$BOTSUZ" ] && SURE=300 bash araclar/bolum/tek.sh level_$N | grep -vE "^ +at:"
export APPDATA="$(cygpath -w /tmp)\\katran_foto"; mkdir -p /tmp/katran_foto
"${GODOT:-$HOME/Downloads/Godot_v4.7-stable_win64_console.exe}" --path . -s araclar/bolum/odafoto.gd --resolution 1280x720 -- level_$N "$(cygpath -m $T)" ${ODA} 2>&1 | grep -E "SCRIPT ERROR|Parse" | head
python - "$(cygpath -m $T)" "$(cygpath -m $C)" <<'P'
import sys,glob
from PIL import Image
f=sorted(glob.glob(sys.argv[1]+"/*.jpg")); n=len(f)
W=Image.new("RGB",(1920,540*((n+1)//2)))
for i,a in enumerate(f): W.paste(Image.open(a),((i%2)*960,(i//2)*540))
W.save(sys.argv[2],quality=85)
P
rm -rf "$T"
