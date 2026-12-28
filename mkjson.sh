#!/bin/bash
set -euo pipefail
export TZ=America/New_York LC_ALL=C
base=${1%.mp3}
stamp=${base:0:12}
[[ $stamp =~ ^[0-9]{12}$ && "$base" != */* ]] || exit 1
if [[ -f $base.txt ]]; then
    row=$(<"$base.txt")
else
    row=$(awk -F '[|]' -v name="${base#*.}" '$3 == name {print; exit}' schedule.csv)
fi
IFS='|' read -r day clock title description kind presenter showurl image extra <<< "$row"
[[ -n $title && $clock == "${stamp:8:4}" ]] || exit 1
# Keep the existing archive format, including the human-readable dateunix field.
when=$(date -d "${stamp:0:4}/${stamp:4:2}/${stamp:6:2} ${clock:0:2}:${clock:2:2}")
spin='{}'
if [[ -s $base.json ]]; then
    spin=$(jq -ce '.items[0] // {}' "$base.json")
fi
jq -n --argjson spin "$spin" --arg title "$title" --arg presenter "$presenter" \
    --arg stamp "$stamp" --arg when "$when" --arg kind "$kind" \
    --arg image "$image" --arg showurl "$showurl" \
    --arg root "${WRIR_ARCHIVE_URL%/}" --arg file "$base.mp3" \
    '{title: ($spin.title // $title), show: ($spin.episode_name // ""),
      presenter: $presenter, presenter2: "", datestamp: $stamp, dateunix: $when,
      mp3: ($root + "/" + ($file | @uri)), type: $kind, poster: $image,
      poster2: ($spin.image // ""), showurl: $showurl}'
