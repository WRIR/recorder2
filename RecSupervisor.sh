#!/bin/bash
set -u
: "${WRIR_STREAM_URL:?Set the station stream URL before starting}"
cd -- "$(dirname -- "$0")" || exit 1
# One recorder loop per spool. Slow archive transfers must not delay the next show.
exec 9>.supervisor.lock
flock -n 9 || exit 1
while true; do
    if ! ./whatson.sh 9>&-; then
        echo "Recorder check failed" >&2
    elif [[ ${WRIR_PUBLISH:-0} == 1 ]]; then
        ( flock -n 8 || exit 0
          ./publish.sh || echo "Recording held or upload failed" >&2
          ./mkshowlist.sh || echo "Index refresh failed" >&2
        ) 8>.publisher.lock 9>&- &
    fi
    sleep $(( 60 - 10#$(date +%S) ))
done
