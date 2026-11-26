#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
: "${FE_IMAGE:?local immutable FE image ID}" "${BE_IMAGE:?local immutable PHP image ID}" "${DB_IMAGE:?local immutable MariaDB image ID}" "${EDGE_IMAGE:?local immutable nginx image ID}"
for ref in "$FE_IMAGE" "$BE_IMAGE" "$DB_IMAGE" "$EDGE_IMAGE"; do
    [[ $ref =~ ^sha256:[0-9a-f]{64}$ && $(docker image inspect -f '{{.Id}}' "$ref") == "$ref" ]] || exit 2
done
for pair in "$FE_IMAGE assets" "$BE_IMAGE php"; do
    read -r image role <<< "$pair"
    [[ $(docker image inspect -f '{{index .Config.Labels "ravi.project"}}/{{index .Config.Labels "ravi.role"}}' "$image") == "attendance/$role" ]] || exit 2
done
umask 077
mkdir -p ../.sandbox
for secret in root app admin; do test -s "../.sandbox/$secret" || openssl rand -hex 24 >"../.sandbox/$secret"; done
docker network create --internal ravi-attendance-private >/dev/null
docker network create ravi-attendance-edge >/dev/null
docker run -d --name ravi-attendance-db --network ravi-attendance-private --network-alias db \
    -v "$PWD/../.sandbox/root:/run/secrets/root:ro" -e MARIADB_ROOT_PASSWORD_FILE=/run/secrets/root \
    "$DB_IMAGE" --innodb-buffer-pool-size=64M >/dev/null
for _ in {1..90}; do docker exec ravi-attendance-db healthcheck.sh --connect --innodb_initialized >/dev/null 2>&1 && break; sleep 1; done
docker exec ravi-attendance-db healthcheck.sh --connect --innodb_initialized >/dev/null
docker run -d --name ravi-attendance-php --network ravi-attendance-private --network-alias php \
    -e ATTENDANCE_FE_REVISION="${FE_IMAGE#sha256:}" "$BE_IMAGE" >/dev/null
paste -d' ' ../.sandbox/{root,app,admin} | docker exec -i ravi-attendance-php php sandbox/install.php >/dev/null
docker run -d --name ravi-attendance-assets --network ravi-attendance-private --network-alias assets "$FE_IMAGE" >/dev/null
docker create --name ravi-attendance-edge --network ravi-attendance-edge -p 127.0.0.1:18742:8080 \
    -v "$PWD/edge.conf:/etc/nginx/conf.d/default.conf:ro" "$EDGE_IMAGE" >/dev/null
docker network connect ravi-attendance-private ravi-attendance-edge
docker start ravi-attendance-edge >/dev/null
echo 'http://127.0.0.1:18742/attendance/index.php/auth/login'
