# Sourced by the publishing tools. Publishing requires explicit operator opt-in.
[[ ${WRIR_PUBLISH:-0} == 1 ]] || { echo "Publishing disabled" >&2; exit 1; }
[[ ${WRIR_BUCKET:-} =~ ^[a-z0-9][a-z0-9.-]+$ &&
   ${WRIR_ARCHIVE_URL:-} =~ ^https://[a-zA-Z0-9.-]+(/[a-zA-Z0-9._/-]*)?$ &&
   -s do-archive.s3cfg ]] || { echo "Missing or invalid archive configuration" >&2; exit 1; }
store=(s3cmd -c ./do-archive.s3cfg)
mkdir -p moved_files
