#!/bin/bash
# Resets ONE demo (its folder name as argument): volumes wiped, images pulled again, sample data reloaded on the
# demo's private network, and only then does it join the "demos" network that Caddy serves.
set -euo pipefail
demo=$(basename "$1"); cd "/opt/demos/$demo"
[ -f secrets.env ] && { set -a; . ./secrets.env; set +a; }
docker network inspect demos >/dev/null 2>&1 || docker network create demos >/dev/null
docker compose down -v --remove-orphans
docker compose pull -q --ignore-buildable 2>/dev/null || docker compose pull -q || true
docker compose up -d --build
if [ -x ./prepare.sh ]; then ./prepare.sh; set -a; . ./secrets.env; set +a; fi
docker run --rm --network "demo-${demo}_default" -v "$PWD/seed.sh:/seed.sh:ro" --env-file <(env | grep -E '^(SELFOSS|PHOTOVIEW|KANBOARD)_' || true) \
  --entrypoint sh curlimages/curl:8.11.1 /seed.sh
for c in $(docker compose ps -q app); do docker network connect --alias "$demo" demos "$c"; done
echo "$demo: reset done"
