#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")"

load_env() {
  if [[ -f .env ]]; then
    set -a
    . ./.env
    set +a
  fi
}

json_value() {
  local file="$1"
  local key="$2"
  if [[ ! -f "$file" ]]; then
    return 0
  fi
  if command -v jq >/dev/null 2>&1; then
    jq -r --arg key "$key" '.[$key] // empty' "$file"
  else
    sed -n "s/.*\"$key\"[[:space:]]*:[[:space:]]*\"\([^\"]*\)\".*/\1/p" "$file" | head -n 1
  fi
}

default_from_manifest() {
  local var_name="$1"
  local json_key="$2"
  local current_value="${!var_name:-}"
  if [[ -n "$current_value" ]]; then
    return 0
  fi
  local value
  value="$(json_value CHAINCODE-MANIFEST.json "$json_key")"
  if [[ -z "$value" ]]; then
    value="$(json_value PACKAGE-MANIFEST.json "$json_key")"
  fi
  if [[ -n "$value" ]]; then
    printf -v "$var_name" '%s' "$value"
    export "$var_name"
  fi
}

load_config() {
  load_env
  default_from_manifest CHANNEL_NAME channel_name
  default_from_manifest MSP_ID msp_id
  default_from_manifest PEER_HOST peer_host
  default_from_manifest PEER_PORT peer_port
  default_from_manifest ORDERER_ADDRESS orderer_address
  default_from_manifest ORDERER_CA orderer_ca
  default_from_manifest CC_NAME cc_name
  default_from_manifest CC_VERSION cc_version
  default_from_manifest CC_SEQUENCE cc_sequence
  default_from_manifest CC_LABEL cc_label
  default_from_manifest CC_END_POLICY cc_end_policy
  default_from_manifest CHAINCODE_PACKAGE_FILE chaincode_package_file

  : "${CHANNEL_NAME:?CHANNEL_NAME is required}"
  : "${MSP_ID:?MSP_ID is required}"
  : "${PEER_HOST:?PEER_HOST is required}"
  : "${PEER_PORT:?PEER_PORT is required}"
  : "${ORDERER_ADDRESS:?ORDERER_ADDRESS is required}"
  : "${ORDERER_CA:?ORDERER_CA is required}"
  : "${CC_NAME:?CC_NAME is required}"
  : "${CC_VERSION:?CC_VERSION is required}"
  : "${CC_SEQUENCE:?CC_SEQUENCE is required}"
  : "${CC_LABEL:?CC_LABEL is required}"
  : "${CHAINCODE_PACKAGE_FILE:?CHAINCODE_PACKAGE_FILE is required}"

  PACKAGE_ID_FILE="${PACKAGE_ID_FILE:-generated/chaincode-package-id.txt}"
  ORDERER_TLS_HOSTNAME_OVERRIDE="${ORDERER_TLS_HOSTNAME_OVERRIDE:-orderer.example.com}"
  BANK_PEER_PACKAGE_DIR="${BANK_PEER_PACKAGE_DIR:-..}"
  ADMIN_MSP_DIR="${ADMIN_MSP_DIR:-}"
  PEER_TLS_ROOTCERT_FILE="${PEER_TLS_ROOTCERT_FILE:-}"

  if [[ -z "$ADMIN_MSP_DIR" ]]; then
    for candidate in "crypto/admin-msp" "${BANK_PEER_PACKAGE_DIR}/crypto/admin-msp" "../crypto/admin-msp"; do
      if [[ -d "$candidate/signcerts" && -d "$candidate/keystore" ]]; then
        ADMIN_MSP_DIR="$candidate"
        break
      fi
    done
  fi

  if [[ -z "$PEER_TLS_ROOTCERT_FILE" ]]; then
    for candidate in "crypto/tls/ca.crt" "${BANK_PEER_PACKAGE_DIR}/crypto/tls/ca.crt" "../crypto/tls/ca.crt"; do
      if [[ -f "$candidate" ]]; then
        PEER_TLS_ROOTCERT_FILE="$candidate"
        break
      fi
    done
  fi

  : "${ADMIN_MSP_DIR:?Admin MSP not found. Extract this package inside the final peer package or set BANK_PEER_PACKAGE_DIR.}"
  : "${PEER_TLS_ROOTCERT_FILE:?Peer TLS CA not found. Extract this package inside the final peer package or set BANK_PEER_PACKAGE_DIR.}"

  mkdir -p generated

  export CORE_PEER_TLS_ENABLED=true
  export CORE_PEER_LOCALMSPID="$MSP_ID"
  export CORE_PEER_MSPCONFIGPATH="$ADMIN_MSP_DIR"
  export CORE_PEER_TLS_ROOTCERT_FILE="$PEER_TLS_ROOTCERT_FILE"
  export CORE_PEER_ADDRESS="${PEER_HOST}:${PEER_PORT}"
}

peer_cmd() {
  if ! docker ps --format '{{.Names}}' | grep -Fx "$PEER_HOST" >/dev/null 2>&1; then
    echo "Peer container $PEER_HOST is not running. Run ./start-bank-peer.sh first."
    exit 1
  fi

  docker exec \
    -e CORE_PEER_TLS_ENABLED=true \
    -e CORE_PEER_LOCALMSPID="$MSP_ID" \
    -e CORE_PEER_MSPCONFIGPATH=/etc/hyperledger/fabric/admin-msp \
    -e CORE_PEER_TLS_ROOTCERT_FILE=/etc/hyperledger/fabric/tls/ca.crt \
    -e CORE_PEER_ADDRESS="localhost:${PEER_PORT}" \
    "$PEER_HOST" \
    peer "$@"
}

report_status() {
  local status="$1"
  local result_file="${2:-}"
  if [[ -z "${CHAINCODE_STATUS_CALLBACK_URL:-}" || -z "${CHAINCODE_STATUS_CALLBACK_TOKEN:-}" ]]; then
    return 0
  fi
  if ! command -v curl >/dev/null 2>&1; then
    echo "curl not found; skipping backend status callback"
    return 0
  fi
  local payload
  payload="$(printf '{"request_id":"%s","token":"%s","status":"%s","result_file":"%s"}' "${CHAINCODE_PACKAGE_REQUEST_ID:-}" "$CHAINCODE_STATUS_CALLBACK_TOKEN" "$status" "$result_file")"
  curl -fsS -X POST "$CHAINCODE_STATUS_CALLBACK_URL" \
    -H "Content-Type: application/json" \
    -d "$payload" >/dev/null || echo "Backend status callback failed; continuing"
}


load_config

if [[ ! -f "$CHAINCODE_PACKAGE_FILE" ]]; then
  echo "Chaincode package file not found: $CHAINCODE_PACKAGE_FILE"
  exit 1
fi

CONTAINER_CHAINCODE_PACKAGE_FILE="/tmp/$(basename "$CHAINCODE_PACKAGE_FILE")"

if ! docker ps --format '{{.Names}}' | grep -Fx "$PEER_HOST" >/dev/null 2>&1; then
  echo "Peer container $PEER_HOST is not running. Run ../start-bank-peer.sh first."
  exit 1
fi

echo "Copying $CHAINCODE_PACKAGE_FILE to $PEER_HOST:$CONTAINER_CHAINCODE_PACKAGE_FILE"
docker cp "$CHAINCODE_PACKAGE_FILE" "$PEER_HOST:$CONTAINER_CHAINCODE_PACKAGE_FILE"

echo "Installing $CHAINCODE_PACKAGE_FILE on $CORE_PEER_ADDRESS for $MSP_ID"
set +e
INSTALL_OUTPUT="$(peer_cmd lifecycle chaincode install "$CONTAINER_CHAINCODE_PACKAGE_FILE" 2>&1)"
INSTALL_RC=$?
set -e
echo "$INSTALL_OUTPUT"

if [[ $INSTALL_RC -ne 0 ]] && ! echo "$INSTALL_OUTPUT" | grep -qi "already successfully installed"; then
  exit "$INSTALL_RC"
fi

echo "Querying installed chaincode packages"
QUERY_OUTPUT="$(peer_cmd lifecycle chaincode queryinstalled 2>&1)"
echo "$QUERY_OUTPUT"
PACKAGE_ID="$(echo "$QUERY_OUTPUT" | sed -n "s/Package ID: \(.*\), Label: ${CC_LABEL}$/\1/p" | head -n 1)"

if [[ -z "$PACKAGE_ID" ]]; then
  PACKAGE_ID="$(echo "$QUERY_OUTPUT" | sed -n "s/Package ID: \(.*\), Label: ${CC_LABEL},.*/\1/p" | head -n 1)"
fi

if [[ -z "$PACKAGE_ID" ]]; then
  echo "Could not resolve package ID for label $CC_LABEL"
  exit 1
fi

printf '%s\n' "$PACKAGE_ID" > "$PACKAGE_ID_FILE"
echo "Saved PACKAGE_ID to $PACKAGE_ID_FILE"
