#!/usr/bin/env bash
set -Eeuo pipefail

# Se ejecuta en el checkout dedicado del servidor (/opt/portafolio/app).
cd "$(dirname "${BASH_SOURCE[0]}")/.."
mkdir -p /var/lib/portafolio
exec > >(tee -a /var/lib/portafolio/deploy.log) 2>&1
echo "=== $(date -u +%FT%TZ) deploy uid=$(id -u) ==="
exec 9>/var/lock/portafolio-deploy.lock
flock -w 600 9 || { echo 'Otro despliegue no termino en 10 min.' >&2; exit 1; }

[[ $(git branch --show-current) == main ]] || { echo 'El checkout debe estar en main.' >&2; exit 1; }
[[ -z $(git status --porcelain --untracked-files=no) ]] || { echo 'Hay cambios locales; se cancela el despliegue.' >&2; exit 1; }

git fetch --quiet origin main
git merge --ff-only origin/main
revision=$(git rev-parse HEAD)
state_file=/var/lib/portafolio/deployed-revision
if [[ -f $state_file && $(cat "$state_file") == "$revision" ]] \
   && [[ $(docker inspect -f '{{.State.Health.Status}}' portafolio-web 2>/dev/null || true) == healthy ]]; then
  echo 'El sitio ya esta actualizado.'
  exit 0
fi

docker compose config --quiet
docker compose up -d --build --no-deps portafolio-web

# Espera el healthcheck del contenedor (no usa curl a 127.0.0.1: dentro del runner no es el servidor).
health=starting
for _ in $(seq 1 30); do
  health=$(docker inspect -f '{{if .State.Health}}{{.State.Health.Status}}{{else}}none{{end}}' portafolio-web 2>/dev/null || echo missing)
  echo "health=$health"
  [[ $health == healthy ]] && break
  sleep 2
done
[[ $health == healthy ]] || { echo "El contenedor no quedo healthy (estado: $health)." >&2; docker compose logs --tail 30 portafolio-web >&2; exit 1; }

printf '%s\n' "$revision" > "$state_file.tmp"
mv "$state_file.tmp" "$state_file"
echo "Desplegada la revision $revision"
