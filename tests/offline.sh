#!/bin/bash
# Shell fixtures only. Never copy the checked-in schedule or use live integrations.
set -euo pipefail
cd "$(dirname "$0")/.."
for script in ./*.sh; do bash -n "$script"; done
work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT
cp ./*.sh "$work/"
cd "$work"
mkdir fake
export PATH="$PWD/fake:$PATH" LC_ALL=C TZ=America/New_York
unset WRIR_BUCKET WRIR_STREAM_URL WRIR_ARCHIVE_URL WRIR_PUBLISH
export REAL_DATE=$(command -v date)
cat > fake/date <<'STUB'
#!/bin/bash
case "$*" in
    +%H%M) echo "${CLOCK:-0805}" ;;
    +%A) echo Monday ;;
    "-d yesterday +%A") echo Sunday ;;
    "-d yesterday +%Y%m%d") echo 20261227 ;;
    +%Y%m%d) echo 20261228 ;;
    +%s) time=${CLOCK:-0805}; "$REAL_DATE" -d "2026-12-28 ${time:0:2}:${time:2:2}" +%s ;;
    *) exec "$REAL_DATE" "$@" ;;
esac
STUB
cat > fake/curl <<'STUB'
#!/bin/bash
if [[ "$*" == *generate-schedule-csv* ]]; then
    [[ ! -e offline ]] || exit 22
    cat fixture
else
    cat >/dev/null
    cp spin "${!#}"
fi
STUB
cat > fake/ffmpeg <<'STUB'
#!/bin/bash
printf '%s\n' "$@" >> arguments
[[ ! -e fail-start ]] || exit 1
printf 'fixture' > "${!#}"
exec sleep 3
STUB
cat > fake/s3cmd <<'STUB'
#!/bin/bash
printf '%s\n' "$*" >> uploads
[[ ! -f fail || "$*" != *"$(<fail)"* ]]
STUB
chmod +x fake/*
for b in curl ffmpeg s3cmd date; do [[ $(command -v "$b") == "$PWD/fake/$b" ]]; done
reject() { if "$@" > /dev/null 2>&1; then echo "Expected failure from $1" >&2; exit 1; fi; }
reject ./whatson.sh
reject env WRIR_STREAM_URL=https://invalid.example/other ./whatson.sh
reject ./publish.sh
reject ./mkshowlist.sh
[[ ! -e arguments && ! -e uploads ]]
echo 'PASS missing configuration and publishing disabled'
export WRIR_STREAM_URL=http://station.invalid:8000/wrir
cat > fixture <<'ROWS'
Saturday|0000|Fixture|Description|music|Host|URL|Image|Tag
Sunday|2200|Overnight|Description|music|Host|URL|Image|Tag
Monday|0800|Day Show|Description|local|Host|URL|Image|Tag
Monday|0900|Morning|Description|other|Host|URL|Image|Tag
ROWS
echo fixture > spinitronkey.txt
echo '{"items":[{"start":"2026-12-28T08:00:00-05:00","end":"2026-12-28T09:00:00-05:00","title":"Day"}]}' > spin
base='202612280800.Day Show'
touch fail-start
reject ./whatson.sh
[[ ! -s $base.mp3 ]]
rm fail-start
echo 'PASS failed FFmpeg startup'

./whatson.sh
for i in {1..30}; do [[ -s $base.mp3 ]] && break; sleep .1; done
[[ -s $base.mp3 && -s $base.json && $(<.current) == "$base" ]]
grep -Fxq "$WRIR_STREAM_URL" arguments
cmp fixture schedule.csv
echo 'PASS configured input, show boundary and valid metadata'
cp fixture valid
echo 'Saturday|9999|bad' > fixture
reject ./refresh-schedule.sh
cmp valid schedule.csv
touch offline
CLOCK=0005 ./whatson.sh
night=202612272200.Overnight
[[ $(<.current) == "$night" && ! -e $night.json ]]
[[ -n $(find garbage -name '*.json' -print -quit) ]]
cmp valid schedule.csv
echo 'PASS invalid download, cached schedule, overnight and stale metadata'
export WRIR_PUBLISH=1 WRIR_BUCKET=fixture WRIR_ARCHIVE_URL=https://archive.invalid
reject ./publish.sh
echo fixture > do-archive.s3cfg
echo 2147483647 > "$base.pid"
echo 2147483647 > "$night.pid"
echo '.txt' > fail
reject ./publish.sh
[[ -e $base.pid && -s $base.mp3 && ! -e moved_files/$base.mp3 ]]
if grep -q -- '--acl-public' uploads; then exit 1; fi
echo 'setacl' > fail
reject ./publish.sh
[[ -e $base.pid && -s $base.mp3 ]]
rm fail
touch "$base.123.mp3"
reject ./publish.sh
[[ -e $base.123.mp3 && -s $base.mp3 ]]
rm "$base.123.mp3"
echo $$ > "$base.pid"
./publish.sh
[[ -e $base.pid && ! -e moved_files/$base.mp3 ]]
echo 2147483647 > "$base.pid"
./publish.sh
[[ -s moved_files/$base.mp3 && -s moved_files/$base.archive.json && -f $night.pid ]]
jq -e '.title=="Day" and .type=="local" and .poster=="Image" and .presenter=="Host" and (.mp3|endswith("Day%20Show.mp3"))' "moved_files/$base.archive.json" >/dev/null
echo 'PASS active, current and split file safeguards, upload and ACL retries'
./mkshowlist.sh
jq -e 'length==1 and .[0].title=="Day"' moved_files/showlist.json >/dev/null
cp moved_files/showlist.json snapshot
cp uploads before
./mkshowlist.sh
cmp uploads before
touch moved_files/other.mp3
reject ./mkshowlist.sh
cmp moved_files/showlist.json snapshot
jq 'del(.mp3)' "moved_files/$base.archive.json" > moved_files/other.archive.json
reject ./mkshowlist.sh
cmp moved_files/showlist.json snapshot
jq '.type="other" | .datestamp="202612281000"' "moved_files/$base.archive.json" > moved_files/other.archive.json
./mkshowlist.sh
cmp uploads before
jq '.type="music" | .datestamp="202612281000" | .privateNote="fixture"' "moved_files/$base.archive.json" > moved_files/other.archive.json
echo showlist.json > fail
reject ./mkshowlist.sh
cmp moved_files/showlist.json snapshot
rm fail
./mkshowlist.sh
jq -e 'length==2 and all(.[]; has("privateNote") | not)' moved_files/showlist.json >/dev/null
if grep -E -- '--acl-public' uploads | grep -vE '(\.mp3|/showlist\.json) --acl-public$'; then exit 1; fi
echo 'PASS index filtering, unchanged index, missing metadata and publication retry'
