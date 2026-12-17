#!/bin/bash
# Raises every too-quiet Vertex_audio_library file to a floor loudness, in place (16-bit PCM wav).
# Usage: tools/level_audio.sh <floor_db> <file.wav>...   e.g. -32. Never clips: gain is capped by the file's peak (-1 dB).
floor="$1"; shift
for f in "$@"; do
  o=$(ffmpeg -nostats -i "$f" -af "silenceremove=stop_periods=-1:stop_duration=0.15:stop_threshold=-45dB,volumedetect" -f null - 2>&1)
  mean=$(echo "$o" | grep -o 'mean_volume: [-0-9.]*' | cut -d' ' -f2)
  o2=$(ffmpeg -nostats -i "$f" -af volumedetect -f null - 2>&1)
  peak=$(echo "$o2" | grep -o 'max_volume: [-0-9.]*' | cut -d' ' -f2)
  gain=$(awk -v m="$mean" -v p="$peak" -v fl="$floor" 'BEGIN{g=fl-m; cap=-1-p; if(g>cap)g=cap; if(g<0)g=0; printf "%.1f",g}')
  echo "$(basename "$f"): mean $mean peak $peak gain +$gain"
  if awk -v g="$gain" 'BEGIN{exit !(g>0.5)}'; then
    ffmpeg -y -loglevel error -i "$f" -af "volume=${gain}dB" -c:a pcm_s16le "$f.tmp.wav" && mv "$f.tmp.wav" "$f"
  fi
done
