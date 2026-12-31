#!/bin/bash
# Surface Swift diagnostics in the GitHub check even without a downloadable log.
set -eu
log=$(mktemp)
trap 'rm -f "$log"' EXIT
if "$@" >"$log" 2>&1; then
    cat "$log"
else
    status=$?
    cat "$log"
    awk '/error:|[Ff]atal error|[Pp]recondition failed/ && count++ < 10 {
        gsub(/%/, "%25"); gsub(/\r/, "%0D")
        print "::error::" $0
    }' "$log"
    exit "$status"
fi
