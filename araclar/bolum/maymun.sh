#!/bin/bash
# maymun.sh "6 7" 900 [tohumlar]: her odada rastgele oyuncu (sim sn)
cd "$(dirname "$0")/../.."; export G="${GODOT:-$HOME/Downloads/Godot_v4.7-stable_win64_console.exe}"
kos() { export APPDATA="$(cygpath -w /tmp)\\katran_may_$BASHPID"; mkdir -p "$APPDATA"
  timeout 580 "$G" --headless --fixed-fps 60 --path . -s araclar/bolum/maymun.gd -- $1 $2 $3 $4 2>&1 | grep -E "GECTI|gecemedi|SCRIPT ERROR"; rm -rf "$APPDATA"; }
export -f kos
for l in $1; do n=$(python -c "import json;print(len(json.load(open('araclar/bolum/plan/level_%02d.json'%$l,encoding='utf-8'))['oda']))")
 for ((i=0;i<n;i++)); do for t in ${3:-1 2}; do printf 'level_%02d %d %s %s\n' $l $i $2 $t; done; done; done | xargs -P ${IS:-6} -L1 bash -c 'kos $0 $1 $2 $3'
