#!/bin/bash

export LC_ALL=C
export TZ=America/New_York

sStream=${WRIR_STREAM_URL:?Set the station stream URL in the service environment}
if [[ ! $sStream =~ ^https?://[a-zA-Z0-9.-]+(:[0-9]+)?/wrir$ ]]; then
    echo "Expected an HTTP(S) station /wrir URL without credentials" >&2
    exit 1
fi
command -v ffmpeg >/dev/null || { echo "FFmpeg unavailable" >&2; exit 1; }
sWRIRSchedule=schedule.csv
mkdir -p garbage || exit 1
./refresh-schedule.sh || echo "Schedule refresh failed, checking cached schedule" >&2

if [[ ! -r "${sWRIRSchedule}" ]]
then
  echo "Missing schedule, quitting"
  exit 1
fi
sNow=$(date "+%H%M")
sToday=$(grep "^$(date "+%A")|" ${sWRIRSchedule} | sort)

sAnswer=$(grep "^$(date -d yesterday "+%A")|" ${sWRIRSchedule} | sort| tail -1)
sDate=$(date -d yesterday "+%Y%m%d")
while read -r sRow
do
	IFS="|" read -r sDay sTime sRest <<< "${sRow}"
	[[ -n "$sTime" ]] || continue
	[[ 10#${sTime} -gt 10#${sNow} ]] && break
	sAnswer="${sRow}"
        sDate=$(date "+%Y%m%d")
done <<< "$sToday"

IFS='|' read -r sShowDay sShowTime sShowName sShowDesc sShowType sShowDJ sShowURL sShowIMG extra <<< "$sAnswer"
[[ $sShowTime =~ ^([01][0-9]|2[0-3])[0-5][0-9]$ && -n $sShowName && $sShowName != */* ]] || exit 1
sShowFileName="${sDate}${sShowTime}.${sShowName}"
printf '%s\n' "$sShowFileName" > ".work.$$" && mv ".work.$$" .current || exit 1

# Only manage jobs started here. An unrelated or reused PID must never be signalled.
for marker in ./*.pid; do
  [[ -f $marker ]] || continue
  pid=$(<"$marker")
  [[ $pid =~ ^[1-9][0-9]*$ && -d /proc/$pid ]] || continue
  [[ /proc/$pid/cwd -ef . && $(<"/proc/$pid/comm") == ffmpeg ]] || continue
  output=${marker#./}
  output=${output%.pid}.mp3
  grep -Fzxq -- "$output" "/proc/$pid/cmdline" || continue
  if [[ $output == "$sShowFileName.mp3" ]]; then
    echo "recording the correct show"
    exit 0
  fi
  kill -TERM "$pid" || exit 1
done

if [[ -f "$sShowFileName.mp3" ]]; then
  fragment="$sShowFileName.$(date +%s%N).mp3"
  [[ ! -e $fragment ]] && mv "$sShowFileName.mp3" "$fragment" || exit 1
fi
ffmpeg -n -v error -nostdin -reconnect 1 -reconnect_at_eof 1 -reconnect_streamed 1 -i "${sStream}" -c copy "${sShowFileName}".mp3 &
pid=$!
if ! printf '%s\n' "$pid" > "$sShowFileName.pid"; then
  kill -TERM "$pid" 2>/dev/null
  exit 1
fi
sleep 1
if ! kill -0 "$pid" 2>/dev/null; then
  echo "FFmpeg exited during startup" >&2
  exit 1
fi

printf "%s\n" "${sAnswer}" > "${sShowFileName}.txt"

[[ -s spinitronkey.txt ]] || exit 0
sKey=$(<spinitronkey.txt)
printf 'Authorization: Bearer %s\n' "$sKey" | curl -fsS --max-time 12 -H @- 'https://spinitron.com/api/playlists?count=1' -o $$."${sShowFileName}.json"

meta=$$."$sShowFileName.json"
[[ -f $meta ]] || exit 0
now=$(date +%s)
if start=$(jq -er '.items | select(length == 1) | .[0].start | strings | select(length > 0)' "$meta") &&
   end=$(jq -er '.items[0].end | strings | select(length > 0)' "$meta") &&
   first=$(date -d "$start" +%s) && last=$(date -d "$end" +%s) &&
   (( first <= now && now <= last )); then
  mv "$meta" "$sShowFileName.json"
else
  mv "$meta" garbage/
fi
