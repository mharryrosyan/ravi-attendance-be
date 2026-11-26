# Shared by up/down; do not follow a changing Docker context during a run.
cd "$(dirname "$0")/.."
checkout=$(pwd -P)
endpoint=${DOCKER_HOST:-$(docker context inspect -f '{{.Endpoints.docker.Host}}')}
case "$endpoint" in unix:///var/run/docker.sock|unix:///run/user/"$(id -u)"/docker.sock) ;; *) echo 'Local Docker socket required' >&2; exit 2;; esac
unset DOCKER_CONTEXT DOCKER_HOST
d() { docker --host "$endpoint" "$@"; }
daemon=$(d info -f '{{.ID}}'); test -n "$daemon"
umask 077
state="$checkout/.sandbox/active"
mkdir -p "$checkout/.sandbox"
exec 9>"$checkout/.sandbox/lock"; flock -n 9
