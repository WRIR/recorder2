# Recorder2

This branch is a recovery candidate for the station recorder. It requires an explicit Icecast program feed. A checkout alone cannot reproduce a deployed recorder. Keep operating settings and recordings outside Git.

## Run the offline tests

Use Bash, GNU date and mktemp, awk, grep, find, coreutils and jq 1.6 or later. Linux is the target. Run the following from the repository root.

```sh
bash tests/offline.sh
```

The suite uses an empty temporary spool, a synthetic schedule and fake curl, FFmpeg and s3cmd commands. It exercises schedule fallback, overnight selection, startup failure, metadata bounds, recording holds, upload retries and public index generation. It never reads the checked-in schedule or calls a real service.

## Runtime contract

Use a dedicated Linux account and a private, writable spool on a single filesystem. Copy only the runtime shell scripts into it. Use Bash, GNU utilities, procfs, flock, curl with header input support, jq and FFmpeg. The recorder uses America/New_York. Run a single `./RecSupervisor.sh` from the spool. It checks the schedule each minute and starts a recorder when needed. A one-second process check catches immediate exits. Monitor actual file growth independently.

- Set `WRIR_STREAM_URL` in the service environment to the approved direct station input ending in `/wrir`. The repository has no default host. Verify the input and its mount against the operational record before starting. Do not embed credentials in URLs.
- Seed the spool with a verified current `schedule.csv`. The historical repository copy is unsuitable for recovery. Bad downloads go to `garbage/` or are discarded on transfer failure. Keep the last good schedule. Optional Spinitron metadata uses an owner-readable `spinitronkey.txt`.
- Publishing is disabled by default. An operator must configure `WRIR_PUBLISH=1`, a bucket name in `WRIR_BUCKET`, the HTTPS object base in `WRIR_ARCHIVE_URL`, s3cmd and a restricted `do-archive.s3cfg`. Confirm the endpoint and account separately. These settings enable external writes and public access to completed MP3s and `showlist.json`. Require private bucket defaults and verify that metadata sidecars remain private.
- The index covers local and music shows from the last 14 days. Preserve the previous index if input is missing, malformed or empty. A failed upload leaves local inputs for retry. Check remote objects after any partial upload.
- Split recordings remain local for manual reconciliation. Preserve all parts, verify their order and duration, and review the combined file before releasing it. Automatic concatenation and destructive housekeeping are intentionally excluded. Establish disk monitoring and a separately reviewed retention procedure before cutover.

## Release and recovery

1. Preserve a private snapshot of the active scripts, service or supervisor launcher, modes, settings, schedule, pending markers, recording fragments, existing index and retention configuration. Verify restore access. Keep the active spool intact.
2. Rehearse in a separate Linux spool with test-only credentials, a synthetic Icecast source and isolated schedule, metadata and object storage endpoints. Block external traffic and replace the external HTTP calls with fixtures. Verify one capture per show, boundary handoff, reconnection, indexing, permissions, failed transfers, free space and recovery. Confirm that the archive consumer accepts the generated records.
3. Before any approved change, compare the running configuration with the candidate and agree on the handoff and retention policy. Stage scripts separately. Never overwrite the live directory or copy test data into it. At a supervised boundary, pause the old launcher, confirm its last capture has closed, and start exactly one candidate supervisor with publishing disabled. Verify source, file growth and the next show before enabling approved publication.
4. For rollback, pause publishing, stop the candidate launcher and its identified capture process, preserve partial files, and restore the original launcher and scripts with their original settings. Resume the prior supervisor once. Confirm source, growth, handoff and archive access. Reconcile pending uploads by object key before retrying. Restore a previous public index only after comparing it with newer publications.
