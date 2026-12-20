#!/bin/bash
# kullanım: kaydet.sh liste.txt   (satır: ad|godot kullanıcı argümanları)
G=/c/Users/OZGUL/Desktop/Godot_v4.7.1-stable_win64_console.exe
OUT=${OUT:-/d/Katran_sunum/kayit}
cd /d/Katran_dal/sunum
while IFS='|' read -r ad args; do
  [ -z "$ad" ] && continue
  [[ "$ad" == \#* ]] && continue
  echo ">> $ad"
  eval "timeout 300 $G --path . --write-movie $OUT/$ad.avi --fixed-fps 30 --resolution 1920x1080 -s _kayit/kayit.gd -- $args" > $OUT/$ad.log 2>&1
  if [ -f $OUT/$ad.avi ]; then
    ffmpeg -y -loglevel error -i $OUT/$ad.avi -c:v libx264 -preset medium -crf 17 -pix_fmt yuv420p -c:a aac -b:a 192k $OUT/$ad.mp4 && rm $OUT/$ad.avi
    d=$(ffprobe -v error -show_entries format=duration -of csv=p=0 $OUT/$ad.mp4)
    # inceleme için 12 karelik pafta
    ffmpeg -y -loglevel error -i $OUT/$ad.mp4 -vf "fps=12/$d,scale=480:-1,tile=4x3" -frames:v 1 $OUT/${ad}_pafta.jpg
    echo "   ok $d sn"
  else
    echo "   AVI YOK"; tail -5 $OUT/$ad.log
  fi
done < "$1"
