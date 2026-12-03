#!/usr/bin/env bash
# Downloads Twemoji SVGs into assets/emoji so EmojiIcon can draw them on every platform.
# Usage: tool/fetch_emoji.sh [extra codepoints...]   e.g. tool/fetch_emoji.sh 1f9c1 1fad3
set -euo pipefail
cd "$(dirname "$0")/.."
out=assets/emoji
base=https://cdn.jsdelivr.net/gh/jdecked/twemoji@latest/assets/svg
mkdir -p "$out"

range() { for ((i = 16#$1; i <= 16#$2; i++)); do printf '%x\n' "$i"; done; }

codes() {
  range 1f300 1f321   # weather, sky, stars
  range 1f324 1f393   # plants, food, drink, celebration
  range 1f3a0 1f3ca   # activities
  range 1f400 1f4fd   # animals, people, hearts, objects, books
  range 1f500 1f53d   # symbols
  range 1f550 1f567   # clocks
  range 1f5a4 1f5ff
  range 1f600 1f64f   # faces
  range 1f680 1f6c5   # transport, bath
  range 1f6cb 1f6d2
  range 1f90c 1f93a   # more faces and gestures
  range 1f940 1f9ff   # food, animals, people, objects
  range 1fa70 1fa7c
  range 1fa80 1fa88
  range 1fa90 1fabd   # household objects (toothbrush, bucket...)
  range 1fac0 1facf
  range 1fad0 1fadb   # newer food
  range 1fae0 1fae8
  echo 231a 231b 23f0 23f1 23f2 23f3 2b06 2b07 2600 2601 2614 2615 2618 261d 263a 2640 2642 2648 2665 2668 267b 267f \
    26a1 26bd 26be 26c4 26c5 26ea 26f2 26f3 26fa 26fd 2705 270b 270c 270f 2728 \
    2744 274c 2753 2757 2763 2764 2795 27a1 2b50 2b55 | tr ' ' '\n'
  printf '%s\n' "$@"
}

before=$(ls "$out" | wc -l)
codes "$@" | sort -u | while read -r code; do
  if [[ -n "$code" && ! -f "$out/$code.svg" ]]; then echo "$code"; fi
done | xargs -P 24 -I{} sh -c \
  'curl -sfL "$1/$2.svg" -o "$3/$2.svg.tmp" && mv "$3/$2.svg.tmp" "$3/$2.svg" || rm -f "$3/$2.svg.tmp"' \
  _ "$base" {} "$out"
after=$(ls "$out" | wc -l)

echo "Added $((after - before)) emoji. Total: $((after))"
