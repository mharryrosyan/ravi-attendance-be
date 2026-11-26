#!/usr/bin/env bash
set -euo pipefail
source "$(dirname "$0")/local.sh"
mapfile -t owner <"$state/owner"
[[ ${#owner[@]} == 3 && ${owner[0]} == "$checkout" && ${owner[1]} == "$daemon" && ${owner[2]} =~ ^[0-9a-f]{32}$ ]] || exit 2
run=${owner[2]}; declare -A ids kinds
for role in edge assets php db public private; do
    # An empty file means create failed; never look up the colliding name.
    test -s "$state/$role.id" || continue
    id=$(cat "$state/$role.id"); [[ $id =~ ^[0-9a-f]{64}$ ]] || exit 2
    case $role in
    private|public) kind=network; obj=.Labels;;
    *) kind=container; obj=.Config.Labels;;
    esac
    actual=$(d "$kind" inspect -f "{{.Id}}|{{index $obj \"ravi.checkout\"}}|{{index $obj \"ravi.run\"}}|{{index $obj \"ravi.resource\"}}" "$id")
    [[ $actual == "$id|$checkout|$run|$role" ]] || exit 2
    ids[$role]=$id; kinds[$role]=$kind
done
# No deletion until the entire recorded set passed. No volume removal, even on partial startup.
for role in edge assets php db public private; do
    [[ -v ids[$role] ]] || continue
    if [[ ${kinds[$role]} == container ]]; then d container rm -f "${ids[$role]}" >/dev/null
    else d network rm "${ids[$role]}" >/dev/null; fi
    rm "$state/$role.id"
done
mv "$state" "$checkout/.sandbox/closed-$run"
