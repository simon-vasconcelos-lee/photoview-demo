#!/bin/bash
# Resets ONE demo (its folder name as argument): images pulled while the current copy still serves, then volumes wiped,
# sample data reloaded on the demo's private network, and only then does it join the "demos" network that Caddy serves.
set -euo pipefail
demo=$(basename "$1"); cd "/opt/demos/$demo"
load_secrets() { if [ -f secrets.env ]; then set -a; . ./secrets.env; set +a; fi; }
load_secrets
docker compose pull -q --ignore-buildable || echo "$demo: pull failed, going on with the images already here"
# The containers take their logs away with them: keep 14 days, to read the cause of a failure (a retry adds to the file).
mkdir -p /var/log/demos
docker compose logs --no-color --timestamps >> "/var/log/demos/$demo-$(date -u +%F).log" 2>&1 || true
find /var/log/demos -type f -mtime +14 -delete
docker rm -f "demo-$demo-seed" >/dev/null 2>&1 || true
docker compose down -v --remove-orphans
docker compose up -d --build
# A container that could still forge packets is never served: every service drops that capability (cap_drop).
for c in $(docker compose ps -aq); do
  docker inspect -f '{{.HostConfig.CapDrop}}' "$c" | grep -Eq 'ALL|NET_RAW' && continue
  echo "$demo: $(docker inspect -f '{{.Name}}' "$c") keeps NET_RAW, add cap_drop to its service"; exit 1
done
if [ -x ./prepare.sh ]; then ./prepare.sh; load_secrets; fi
# The seed container gets the variables named in secrets.env, and nothing else.
names=$(sed -n 's/^\([A-Za-z_][A-Za-z0-9_]*\)=.*/\1/p' secrets.env 2>/dev/null | paste -sd'|' || true)
docker run --rm --init --name "demo-$demo-seed" --network "demo-${demo}_default" -v "$PWD/seed.sh:/seed.sh:ro" \
  --env-file <(env | grep -E "^(${names:-none})=" || true) --entrypoint sh curlimages/curl:8.11.1 /seed.sh
for c in $(docker compose ps -q app); do docker network connect --alias "$demo" demos "$c"; done
echo "$demo: reset done"
