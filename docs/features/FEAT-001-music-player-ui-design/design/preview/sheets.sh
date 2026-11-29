#!/bin/sh
# Writes one contact sheet per screen group for a variant. usage: sh preview/sheets.sh A acoustic <outdir>
V=$1; NAME=$2; OUT=$3; i=0
for G in first main collections playback tools personal states; do
  i=$((i+1))
  FILES=$(node -e "const b=require('./project/boards.json');console.log(b.filter(x=>x.variant==='$V'&&x.group==='$G').map(x=>x.file).join(' '))")
  [ -z "$FILES" ] && continue
  node preview/render.js "$OUT/$NAME-$i-$G.png" $FILES --cols 12 >/dev/null
done
ls -la "$OUT" | awk '{print $5, $9}' | grep "$NAME"
