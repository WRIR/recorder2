#!/bin/bash

#ffmpeg is a dependency

sWRIRSchedule=schedule.csv
sUntrustedSchedule=$$.${sWRIRSchedule}
sSchedURL="https://www.wrir.org/generate-schedule-csv"

if curl -s "${sSchedURL}" > ${sUntrustedSchedule}
then
        if awk -F\| '
	  BEGIN { sat_found = 0 }
	  # Check if line starts with Saturday
	  /^Saturday/ { sat_found = 1 }
	  # Check for exactly 8 pipes (9 fields)
	  NF != 9 { print "Error: Line " NR " does not have 9 pipes"; exit 1 }
	  END {
	    if (!sat_found) 
	      {
	      print "Error: No line starts with Saturday"
	      exit 1
	     }
	  }' ${sUntrustedSchedule}
        then    
	  mv ${sUntrustedSchedule} ${sWRIRSchedule}
        fi
else
	echo "retrieve failed"
fi

if [[ ! -r "${sWRIRSchedule}" ]]
then
  echo "Missing schedule, quitting"
  exit 1
fi
sNow=$(date "+%H%M")
sToday=$(grep "^$(date "+%A")|" ${sWRIRSchedule} | sort)

sAnswer=$(grep "^$(date -d yesterday "+%A")|" ${sWRIRSchedule} | sort| tail -1)
sDate=$(date -d yesterday "+%Y%m%d")
while read sRow
do
	IFS=\| read sDay sTime sRest <<< "${sRow}"
	[[ 10#${sTime} -gt 10#${sNow} ]] && break 
	sAnswer="${sRow}"
        sDate=$(date "+%Y%m%d")
done <<< "$sToday"

sStream="http://files.wrir.org:8000/wrir"

#Wednesday|0100|FREQUENCY|FREQUENCY|music|joannao|https://www.wrir.org/show/frequency/|https://www.wrir.org/wp-content/uploads/2015/07/Frequency_Promo_bw-150x150.png|

IFS=\| read sShowDay sShowTime sShowName sShowDesc sShowType sShowDJ sShowURL sShow IMG <<< "${sAnswer}"


sShowFileName="${sDate}${sShowTime}.${sShowName}"

if pgrep -fu "${USER}" "ffmpeg.*${sShowFileName}\.mp3"
then
  echo "recording the correct show"
else
  echo "recording the wrong show, or none at all"
  pkill -15 -fu "${USER}" "ffmpeg.*${sStream}.*\.mp3"
  
  [[ -f "${sShowFileName}".mp3 ]] && mv "${sShowFileName}".mp3 "${sShowFileName}".$$.mp3
  ffmpeg -v quiet -nostdin -reconnect 1 -reconnect_at_eof 1 -reconnect_streamed 1 -i "${sStream}" -c copy "${sShowFileName}".mp3 &
  echo $! > "${sShowFileName}.pid"

  printf "%s\n" "${sAnswer}" > "${sShowFileName}.txt" 

  sKey=$(<spinitronkey.txt)
  curl -s -H "Authorization: Bearer ${sKey}" 'https://spinitron.com/api/playlists?count=1' -o $$."${sShowFileName}.json"

  #check json is for this show by confirming start <= now <= end
  sStart=$( jq '.items[].start' < $$."${sShowFileName}.json" )
  sEnd=$( jq '.items[].end' < $$."${sShowFileName}.json" )
  sEPStart=$(date +%s -d ${sStart//\"/})
  sEPEnd=$(date +%s -d ${sEnd//\"/})
  sEPNow=$(date +%s)

  [[ $sEPStart -le $sEPNow ]] && [[ $sEPNow -le $sEPEnd ]] && mv $$."${sShowFileName}.json" "${sShowFileName}.json"
fi
