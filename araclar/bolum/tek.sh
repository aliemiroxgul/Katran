#!/bin/bash
# tek.sh level_99 oda_no... : seçili odaları ayrı ayrı (6'sı aynı anda) dener.  hep.sh gibi tüm bölüm için: tek.sh level_11
cd "$(dirname "$0")/../.."; export G="${GODOT:-$HOME/Downloads/Godot_v4.7-stable_win64_console.exe}"
kos() {   # oyuncunun gerçek kaydına dokunma: ayrı kullanıcı klasörü
  export APPDATA="$(cygpath -w /tmp)\\katran_bot_$BASHPID"; mkdir -p "$APPDATA"
  timeout ${SURE:-500} "$G" --headless --fixed-fps 60 --path . -s araclar/bolum/bot.gd -- $1 $2 $3 2>&1 | grep -E "TAKILDI|ZOR|olum |level_[0-9]+:|SCRIPT ERROR|^   [a-z]|\[0\] |FADE|adim=" | grep -v _initialize | head -${SATIR:-14} | cut -c1-${GEN:-300}
  rm -rf "$APPDATA"
}
export -f kos
L=$1; shift
if [ $# = 0 ]; then for l in $L; do echo $l; done | GEN=1500 xargs -P 5 -I{} bash -c 'kos {}'
else printf '%s\n' "$@" | xargs -P 6 -I{} bash -c "kos $L {} tek"; fi
