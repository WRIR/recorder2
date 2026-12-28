#!/bin/bash
set -euo pipefail
source ./archive-config.sh
shopt -s nullglob

publish_one() (
    marker=$1
    base=${marker%.pid}
    [[ $base =~ ^[0-9]{12}\..+ && ! -L $marker ]] || exit 1
    pid=$(<"$marker")
    [[ $pid =~ ^[1-9][0-9]*$ ]] || exit 1
    if [[ -d /proc/$pid ]] || kill -0 "$pid" 2>/dev/null; then exit 0; fi
    [[ -s $base.mp3 && ! -L $base.mp3 && -s $base.txt && ! -L $base.txt ]] || exit 1
    [[ ! -L $base.json && ! -L $base.archive.json ]] || exit 1

    # A resumed current show is still being captured. Never publish its partial file.
    [[ -s .current && $(<.current) != "$base" ]] || exit 0
    parts=("$base".*.mp3)
    if (( ${#parts[@]} )); then
        echo "Split recording held for manual recovery" >&2
        exit 1
    fi
    files=("$base.mp3" "$base.txt")
    if [[ -s $base.json ]]; then files+=("$base.json"); fi
    files+=("$base.archive.json")
    for file in "${files[@]}" "$marker"; do
        [[ ! -e moved_files/$file && ! -L moved_files/$file ]] || exit 1
    done
    tmp=$(mktemp ./.work.XXXXXXXX)
    trap 'rm -f -- "$tmp"' EXIT
    ./mkjson.sh "$base.mp3" > "$tmp"
    mv -- "$tmp" "$base.archive.json"

    # Keep the full local set available for a retry until every upload and ACL succeeds.
    for file in "${files[@]}"; do
        "${store[@]}" put "$file" "s3://$WRIR_BUCKET/$file" --acl-private
    done
    "${store[@]}" setacl "s3://$WRIR_BUCKET/$base.mp3" --acl-public
    mv -- "${files[@]}" "$marker" moved_files/
)

rc=0
for marker in *.pid; do
    # Do not place the function itself in an if/|| condition, which disables errexit.
    set +e
    ( set -e; publish_one "$marker" )
    result=$?
    set -e
    if (( result != 0 )); then rc=1; fi
done
exit "$rc"
