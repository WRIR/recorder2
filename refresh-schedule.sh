#!/bin/bash
sSchedURL="https://www.wrir.org/generate-schedule-csv"
mkdir -p garbage || exit 1
candidate=$(mktemp ./XXXXXXXX.schedule.csv) || exit 1
if ! curl -fsS --max-time 12 "$sSchedURL" > "$candidate"; then
    rm -f "$candidate"
    exit 1
fi
if awk -F '[|]' '
    NF != 9 || $2 !~ /^([01][0-9]|2[0-3])[0-5][0-9]$/ || !$3 || $3 ~ /[[:cntrl:]\/]/ { bad=1 }
    $1 == "Saturday" { sat=1 }
    END { exit (bad || !sat) }
' "$candidate"; then
    mv "$candidate" schedule.csv
else
    mv "$candidate" garbage/
    exit 1
fi
