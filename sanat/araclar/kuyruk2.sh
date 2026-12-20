#!/bin/bash
# kullanim: kuyruk2.sh <is_klasoru> <cikti.png> [<is_klasoru> <cikti.png> ...]
# refs.txt'deki dosya klasörde yoksa sanat/hikaye2/<ad>/<ad>.png'den kopyalanır (sheet'ler bitene kadar bekler).
H2=/d/Katran_dal/gorsel-revize/sanat/hikaye2
while [ $# -ge 2 ]; do
  d=$1; out=$2; shift 2
  [ -f $d/$out ] && { echo "$(basename $d) zaten var"; continue; }
  for r in $(tr -d '\r' < $d/refs.txt); do
    [ -f $d/$r ] && continue
    src=$H2/${r%.png}/$r
    while [ ! -f $src ]; do sleep 20; done
    cp $src $d/
  done
  echo "$(date +%T) basla $(basename $d)"
  powershell -NoProfile -ExecutionPolicy Bypass -File "D:\\Katran_dal\\gorsel-revize\\sanat\\araclar\\codex_tek.ps1" -d "$(cygpath -w $d)" > /dev/null
  if [ ! -f $d/$out ]; then
    f=$( (iconv -f utf-16 -t utf-8 $d/log.txt 2>/dev/null || cat $d/log.txt) | grep -o "[A-Za-z]:[^\"' ]*generated_images[^\"' ]*\.png" | tail -1)
    [ -n "$f" ] && cp "$f" $d/$out
  fi
  [ -f $d/$out ] && echo "$(date +%T) TAMAM $(basename $d)" || { echo "$(date +%T) YOK $(basename $d)"; tail -3 $d/log.txt; }
done
echo KUYRUK_BITTI
