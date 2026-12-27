#!/usr/bin/env bash
run="${XDG_RUNTIME_DIR:-/tmp}/bite-hacker"
id="$1"
shift
while [ -d "$run" ]; do
    sh -c 'echo $$ > "$0"; exec "$@"' "$run/pid-$id" "$@" 2>/dev/null
    act="$(cat "$run/act-$id" 2>/dev/null)" || exit
    rm -f "$run/act-$id" "$run/pid-$id"
    stty sane
    bash "$(dirname "$0")/acts.sh" "$act"
done
