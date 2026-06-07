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

CHANNEL_BLOCK_FILE="config/${CHANNEL_NAME}.block"
CONTAINER_CHANNEL_BLOCK_FILE="/etc/hyperledger/peercfg/${CHANNEL_NAME}.block"
ADMIN_MSP_DIR="../crypto/admin-msp"

if [[ ! -f "${CHANNEL_BLOCK_FILE}" ]]; then
  echo "Channel block file not found: ${CHANNEL_BLOCK_FILE}"
  echo "Download the latest bank peer package generated after BetweenNetwork admin approval."
  exit 1
fi

if [[ ! -d "${ADMIN_MSP_DIR}" || ! -d "${ADMIN_MSP_DIR}/signcerts" || ! -d "${ADMIN_MSP_DIR}/keystore" ]]; then
  echo "Admin MSP is not ready: ${ADMIN_MSP_DIR}"
  echo "Place the bank-owned admin MSP in ${KIT_DIR}/crypto/admin-msp before joining."
  echo "BetweenNetwork must not generate or package bank admin private keys."
  exit 1
fi

if ! docker ps --format '{{.Names}}' | grep -Fx "${PEER_HOST}" >/dev/null 2>&1; then
  echo "Peer container ${PEER_HOST} is not running. Run ./start-bank-peer.sh first."
  exit 1
fi

echo "Joining ${PEER_HOST} to ${CHANNEL_NAME}"
docker exec \
  -e CORE_PEER_TLS_ENABLED=true \
  -e CORE_PEER_LOCALMSPID="${MSP_ID}" \
  -e CORE_PEER_MSPCONFIGPATH=/etc/hyperledger/fabric/admin-msp \
  -e CORE_PEER_TLS_ROOTCERT_FILE=/etc/hyperledger/fabric/tls/ca.crt \
  -e CORE_PEER_ADDRESS="${PEER_HOST}:${PEER_PORT}" \
  "${PEER_HOST}" \
  peer channel join -b "${CONTAINER_CHANNEL_BLOCK_FILE}"

docker exec \
  -e CORE_PEER_TLS_ENABLED=true \
  -e CORE_PEER_LOCALMSPID="${MSP_ID}" \
  -e CORE_PEER_MSPCONFIGPATH=/etc/hyperledger/fabric/msp \
  -e CORE_PEER_TLS_ROOTCERT_FILE=/etc/hyperledger/fabric/tls/ca.crt \
  -e CORE_PEER_ADDRESS="${PEER_HOST}:${PEER_PORT}" \
  "${PEER_HOST}" \
  peer channel list
