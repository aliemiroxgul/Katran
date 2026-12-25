#!/bin/bash
# izle.sh level_18 1 "ifade" : botu oynatır, ifadeyi 0.25 sn'de bir yazar (değişen satırlar)
cd "$(dirname "$0")/../.."; export APPDATA="$(cygpath -w /tmp)\\katran_foto"
IZ="$3" timeout 100 "${GODOT:-$HOME/Downloads/Godot_v4.7-stable_win64_console.exe}" --headless --fixed-fps 60 --path . -s araclar/bolum/iz.gd -- $1 $2 tek 2>&1 | grep "^[0-9.]* k[0-9]" | awk '{a=$0; sub(/^[0-9.]* /,"",a); if(a!=o)print; o=a}' | cut -c1-170 | head -${SATIR:-60}
