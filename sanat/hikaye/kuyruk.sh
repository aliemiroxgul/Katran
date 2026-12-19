#!/bin/bash
# kullanim: kuyruk.sh agy|codex is1 is2 ...   (Katran sheet gerekenler sheet_katran.png'yi bekler)
H=/d/Katran/sanat/hikaye; kim=$1; shift
for is in "$@"; do
  d=$H/$is; [ -f $d/$is.png ] && { echo "$is zaten var"; continue; }
  if grep -q sheet_katran $d/refs.txt; then
    while [ ! -f $H/sheet_katran/sheet_katran.png ]; do sleep 15; done
    cp $H/sheet_katran/sheet_katran.png $d/
  fi
  if grep -q g1_renkli_sehir.png $d/refs.txt; then
    while [ ! -f $H/g1_renkli_sehir/g1_renkli_sehir.png ]; do sleep 15; done
    cp $H/g1_renkli_sehir/g1_renkli_sehir.png $d/
  fi
  echo "$(date +%T) basla $is"
  if [ $kim = agy ]; then
    (cd $d && agy -p "$(cat istem.txt)" --model gemini-4-neon-high --mode auto --output-format json < /dev/null > agy.json 2> agy.err)
    if [ ! -f $d/$is.png ]; then  # brain klasorunde kalmis olabilir
      cid=$(python -c "import json,sys;print(json.load(open(sys.argv[1])).get('conversation_id',''))" $d/agy.json 2>/dev/null)
      f=$(ls -t /c/Users/OZGUL/.gemini/antigravity-cli/brain/$cid/*.{png,jpg} 2>/dev/null | head -1)
      [ -n "$f" ] && python -c "from PIL import Image;import sys;Image.open(sys.argv[1]).convert('RGB').save(sys.argv[2])" "$f" $d/$is.png
    fi
  else
    powershell -NoProfile -ExecutionPolicy Bypass -File "D:\\Katran\\sanat\\araclar\\codex_tek.ps1" "D:\\Katran\\sanat\\hikaye\\$is"
    if [ ! -f $d/$is.png ]; then
      f=$( (iconv -f utf-16 -t utf-8 $d/log.txt 2>/dev/null || cat $d/log.txt) | grep -o "[A-Za-z]:[^\"' ]*generated_images[^\"' ]*\.png" | tail -1)
      [ -n "$f" ] && cp "$f" $d/$is.png
    fi
  fi
  [ -f $d/$is.png ] && echo "$(date +%T) TAMAM $is" || { echo "$(date +%T) YOK $is"; tail -3 $d/log.txt $d/agy.err 2>/dev/null; }
done
echo KUYRUK_BITTI $kim
