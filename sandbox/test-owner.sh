#!/usr/bin/env bash
# Real-daemon regression: copied state / foreign labels / remote endpoints must fail before deletion.
set -euo pipefail
source "$(dirname "$0")/local.sh"
dir=$(mktemp -d "$checkout/.sandbox/owner-test.XXXXXX"); mkdir "$dir/sandbox"
cp sandbox/{down.sh,local.sh} "$dir/sandbox/"
teststate="$dir/.sandbox/active"; mkdir -p "$teststate"
run=$(openssl rand -hex 16)
printf '%s\n' "$dir" "$daemon" "$run" >"$teststate/owner"
id=$(d network create --internal --label "ravi.checkout=$dir" --label "ravi.run=$run" --label ravi.resource=private "ravi-attendance-$run-private")
printf '%s\n' "$id" >"$teststate/private.id"
if DOCKER_HOST=tcp://127.0.0.1:1 bash "$dir/sandbox/down.sh"; then exit 1; fi
cp "$teststate/private.id" "$teststate/public.id"
if bash "$dir/sandbox/down.sh"; then exit 1; fi
[[ $(d network inspect -f '{{.Id}}' "$id") == "$id" ]]; rm "$teststate/public.id"
cp -r "$dir" "$dir-copy"
if bash "$dir-copy/sandbox/down.sh"; then exit 1; fi
[[ $(d network inspect -f '{{.Id}}' "$id") == "$id" ]]
bash "$dir/sandbox/down.sh"
if d network inspect "$id" >/dev/null 2>&1; then exit 1; fi
echo 'PASS: remote endpoint, copied checkout and incorrect resource label refused; owned network removed by ID.'
