#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")"

KIT_DIR="$(cd .. && pwd)"
ENV_FILE="${KIT_DIR}/.env"
if [[ ! -f "${ENV_FILE}" ]]; then
  ENV_FILE="${KIT_DIR}/.env.template"
fi

failures=0

check_file() {
  local path="$1"
  if [[ -f "$path" ]]; then
    echo "OK   $path"
  else
    echo "MISS $path"
    failures=$((failures + 1))
  fi
}

check_dir() {
  local path="$1"
  if [[ -d "$path" ]]; then
    echo "OK   $path/"
  else
    echo "MISS $path/"
    failures=$((failures + 1))
  fi
}

if [[ ! -f "${ENV_FILE}" ]]; then
  echo "MISS ${KIT_DIR}/.env or ${KIT_DIR}/.env.template"
  exit 1
fi

set -a
. "${ENV_FILE}"
set +a

: "${CHANNEL_NAME:?CHANNEL_NAME is required in ${ENV_FILE}}"

check_file "${ENV_FILE}"
check_file "docker-compose.yml"
check_file "config/orderer-ca.pem"
check_file "config/connection-profile.json"
check_file "config/${CHANNEL_NAME}.block"
check_dir "${KIT_DIR}/crypto/msp"
check_dir "${KIT_DIR}/crypto/tls"
check_dir "${KIT_DIR}/crypto/admin-msp"

if [[ ${failures} -gt 0 ]]; then
  echo ""
  echo "Validation failed: ${failures} required item(s) missing."
  exit 1
fi

echo ""
echo "Final bank peer package structure is valid."
