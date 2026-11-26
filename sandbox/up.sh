#!/usr/bin/env bash
set -euo pipefail
source "$(dirname "$0")/local.sh"
: "${FE_IMAGE:?}" "${BE_IMAGE:?}" "${DB_IMAGE:?}" "${EDGE_IMAGE:?}"
for ref in "$FE_IMAGE" "$BE_IMAGE" "$DB_IMAGE" "$EDGE_IMAGE"; do
    [[ $ref =~ ^sha256:[0-9a-f]{64}$ && $(d image inspect -f '{{.Id}}' "$ref") == "$ref" ]] || exit 2
done
for pair in "$FE_IMAGE assets" "$BE_IMAGE php"; do
    read -r image role <<< "$pair"
    [[ $(d image inspect -f '{{index .Config.Labels "ravi.project"}}/{{index .Config.Labels "ravi.role"}}' "$image") == "attendance/$role" ]] || exit 2
done
mkdir "$state" # never adopt or overwrite a previous run
run=$(openssl rand -hex 16); prefix=ravi-attendance-$run
printf '%s\n' "$checkout" "$daemon" "$run" >"$state/owner"
labels=(--label "ravi.checkout=$checkout" --label "ravi.run=$run")
for secret in root app admin; do openssl rand -hex 24 >"$state/$secret"; done
net() { local role=$1; shift; d network create "${labels[@]}" --label "ravi.resource=$role" "$@" "$prefix-$role" >"$state/$role.id"; }
create() { local role=$1; shift; d create "${labels[@]}" --label "ravi.resource=$role" --name "$prefix-$role" "$@" >"$state/$role.id"; }
net private --internal; net public
private=$(cat "$state/private.id"); public=$(cat "$state/public.id")
create db --network "$private" --network-alias db --tmpfs /var/lib/mysql:size=512m \
    -v "$state/root:/run/secrets/root:ro" -e MARIADB_ROOT_PASSWORD_FILE=/run/secrets/root "$DB_IMAGE" --innodb-buffer-pool-size=64M
db=$(cat "$state/db.id"); d start "$db" >/dev/null
for _ in {1..90}; do d exec "$db" healthcheck.sh --connect --innodb_initialized >/dev/null 2>&1 && break; sleep 1; done
d exec "$db" healthcheck.sh --connect --innodb_initialized >/dev/null
create php --network "$private" --network-alias php -e ATTENDANCE_FE_REVISION="${FE_IMAGE#sha256:}" "$BE_IMAGE"
php=$(cat "$state/php.id"); d start "$php" >/dev/null
paste -d' ' "$state"/{root,app,admin} | d exec -i "$php" php sandbox/install.php >/dev/null
create assets --network "$private" --network-alias assets "$FE_IMAGE"
d start "$(cat "$state/assets.id")" >/dev/null
create edge --network "$public" -p 127.0.0.1:18743:8080 -v "$checkout/sandbox/edge.conf:/etc/nginx/conf.d/default.conf:ro" "$EDGE_IMAGE"
edge=$(cat "$state/edge.id"); d network connect "$private" "$edge"; d start "$edge" >/dev/null
echo 'http://127.0.0.1:18743/attendance/index.php/auth/login'
