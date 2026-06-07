#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")"

KIT_DIR="$(cd .. && pwd)"
ENV_FILE="${KIT_DIR}/.env"
if [[ ! -f "${ENV_FILE}" ]]; then
  ENV_FILE="${KIT_DIR}/.env.template"
fi

if [[ ! -f "${ENV_FILE}" ]]; then
  echo "Missing ${KIT_DIR}/.env or ${KIT_DIR}/.env.template"
  exit 1
fi

set -a
. "${ENV_FILE}"
set +a

echo "Starting bank peer ${PEER_HOST} for ${BANK_ID}"
docker network inspect "${DOCKER_NETWORK}" >/dev/null 2>&1 || docker network create "${DOCKER_NETWORK}" >/dev/null
if docker ps -a --format '{{.Names}}' | grep -Fx "${PEER_HOST}" >/dev/null 2>&1; then
  echo "Removing existing container ${PEER_HOST}"
  docker rm -f "${PEER_HOST}" >/dev/null
fi
docker compose --env-file "${ENV_FILE}" up -d

cat <<MSG

Peer container started.

Next manual steps:
1. Confirm the peer is running:
   docker ps

2. Confirm Laptop 1 endpoints in .env are reachable from this laptop:
   ORDERER_ADDRESS=${ORDERER_ADDRESS}
   BETWEEN_PEER_ADDRESS=${BETWEEN_PEER_ADDRESS}

3. Join the channel with the prepackaged config/${CHANNEL_NAME}.block after BetweenNetwork admin approval.
MSG
