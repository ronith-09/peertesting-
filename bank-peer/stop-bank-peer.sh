#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"

KIT_DIR="$(cd .. && pwd)"
ENV_FILE="${KIT_DIR}/.env"
if [[ ! -f "${ENV_FILE}" ]]; then
  ENV_FILE="${KIT_DIR}/.env.template"
fi

if [[ -f "${ENV_FILE}" ]]; then
  set -a
  . "${ENV_FILE}"
  set +a
fi

docker compose --env-file "${ENV_FILE}" down
if [[ -n "${PEER_HOST:-}" ]] && docker ps -a --format '{{.Names}}' | grep -Fx "${PEER_HOST}" >/dev/null 2>&1; then
  docker rm -f "${PEER_HOST}" >/dev/null
fi
