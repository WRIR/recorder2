#!/bin/bash
set -euo pipefail
source ./archive-config.sh
tmp=$(mktemp ./.work.XXXXXXXX)
trap 'rm -f -- "$tmp"' EXIT
# Never replace the last good index if a recent recording lacks valid metadata.
find ./moved_files -maxdepth 1 -type f -name '*.mp3' -mtime -14 -print0 |
    while IFS= read -r -d '' audio; do
        meta=${audio%.mp3}.archive.json
        jq -cse --arg root "${WRIR_ARCHIVE_URL%/}/" '
          if length != 1 then error("Expected one archive record") else .[0] end |
          {title,show,presenter,presenter2,datestamp,dateunix,mp3,type,poster,poster2,showurl} |
          if all(.[]; type == "string") and (.datestamp | test("^[0-9]{12}$"))
             and (.mp3 | startswith($root) and endswith(".mp3"))
             and (.title | length > 0) and (.type | length > 0)
          then . else error("Invalid archive record") end' "$meta" || exit 1
    done |
    jq -s 'map(select(.type == "local" or .type == "music")) | sort_by(.datestamp)' > "$tmp"
jq -e 'length > 0' "$tmp" >/dev/null || { echo "Refusing empty index" >&2; exit 1; }
if ! cmp -s "$tmp" moved_files/showlist.json; then
    "${store[@]}" put "$tmp" "s3://$WRIR_BUCKET/showlist.json" --acl-public
    mv -- "$tmp" moved_files/showlist.json
fi
