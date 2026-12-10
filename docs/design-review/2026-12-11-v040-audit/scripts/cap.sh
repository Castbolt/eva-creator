#!/usr/bin/env bash
# cap.sh <in> <out> <caption> [colour] : adds a caption bar above an image.
in="$1"; out="$2"; text="$3"; col="${4:-#FF453A}"
w=$(magick identify -format %w "$in")
magick \( -size ${w}x34 xc:'#000000' -fill "$col" -font DejaVu-Sans -pointsize 18 -gravity west -annotate +8+0 "$text" \) "$in" -append "$out"
