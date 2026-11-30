#!/usr/bin/env bash
# WI-019 spike: generate fictional test audio and (optionally) push it to an
# Android emulator. Never commit the generated files.
#
#   tool/make_test_audio.sh [--push] [out_dir]
#
# Makes 60 short sine-wave MP3s (6 artists x 2 albums x 5 tracks) with ID3v2
# title / artist / album / track tags. Albums with an odd number get an
# embedded JPEG cover, so the spike can show embedded artwork. Default
# out_dir: build/test_audio (ignored by git).
#
# --push copies the files to /sdcard/Music/OffbeatSpike on the one connected
# device and asks MediaStore to scan the volume.
set -euo pipefail

push=false
if [[ "${1:-}" == "--push" ]]; then
  push=true
  shift
fi
out_dir="${1:-build/test_audio}"
remote_dir="/sdcard/Music/OffbeatSpike"

command -v ffmpeg >/dev/null || { echo "ffmpeg is required" >&2; exit 1; }

rm -rf "$out_dir"
mkdir -p "$out_dir"

colours=(8a5a2b 2b5a8a 5a8a2b 8a2b5a 2b8a7a 7a2b8a)
count=0
for artist in 1 2 3 4 5 6; do
  for album in 1 2; do
    album_no=$(( (artist - 1) * 2 + album ))
    album_name=$(printf "Test Album %02d" "$album_no")
    artist_name=$(printf "Test Artist %d" "$artist")
    cover=""
    if (( album_no % 2 == 1 )); then
      cover="$out_dir/cover_${album_no}.jpg"
      ffmpeg -loglevel error -y -f lavfi \
        -i "color=c=0x${colours[$((artist - 1))]}:s=300x300" \
        -frames:v 1 "$cover"
    fi
    for track in 1 2 3 4 5; do
      count=$((count + 1))
      title=$(printf "Test Song %02d" "$count")
      freq=$(( 220 + count * 11 ))
      seconds=$(( 3 + count % 6 ))
      file="$out_dir/$(printf "%02d" "$count") ${title}.mp3"
      inputs=(-f lavfi -i "sine=frequency=${freq}:duration=${seconds}")
      maps=(-map 0:a)
      if [[ -n "$cover" ]]; then
        inputs+=(-i "$cover")
        maps+=(-map 1:v -c:v copy -disposition:v attached_pic
          -metadata:s:v "title=Album cover" -metadata:s:v "comment=Cover (front)")
      fi
      ffmpeg -loglevel error -y "${inputs[@]}" "${maps[@]}" \
        -c:a libmp3lame -b:a 64k -id3v2_version 3 \
        -metadata "title=$title" -metadata "artist=$artist_name" \
        -metadata "album=$album_name" -metadata "album_artist=$artist_name" \
        -metadata "track=$track/5" -metadata "genre=Test" \
        "$file"
    done
  done
done
rm -f "$out_dir"/cover_*.jpg
echo "Generated $count files in $out_dir"

if $push; then
  adb shell mkdir -p "$remote_dir"
  adb shell rm -f "$remote_dir/*.mp3"
  adb push "$out_dir"/. "$remote_dir/" >/dev/null
  # Ask MediaProvider to index the new files (Android 11+).
  adb shell content call --uri content://media --method scan_volume \
    --arg external_primary >/dev/null || true
  echo "Pushed to $remote_dir: $(adb shell ls "$remote_dir" | grep -c '\.mp3$') files"
fi
