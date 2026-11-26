#!/usr/bin/env bash
# Disposable sandbox only; delete containers and their anonymous volumes, not images.
set -eu
for role in edge assets php db; do
    if docker container inspect "ravi-attendance-$role" >/dev/null 2>&1; then docker rm -fv "ravi-attendance-$role" >/dev/null; fi
done
for net in private edge; do
    if docker network inspect "ravi-attendance-$net" >/dev/null 2>&1; then docker network rm "ravi-attendance-$net" >/dev/null; fi
done
