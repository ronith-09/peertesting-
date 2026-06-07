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
  if command -v peer >/dev/null 2>&1; then
    peer "$@"
    return
  fi
  echo "peer binary not found in PATH. Install Hyperledger Fabric binaries or add peer to PATH."
  exit 1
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

if [[ ! -f "$PACKAGE_ID_FILE" ]]; then
  echo "Package ID file not found: $PACKAGE_ID_FILE"
  echo "Run ./install-chaincode.sh first."
  exit 1
fi

PACKAGE_ID="$(tr -d '[:space:]' < "$PACKAGE_ID_FILE")"
: "${PACKAGE_ID:?PACKAGE_ID is empty}"

ARGS=(
  lifecycle chaincode approveformyorg
  -o "$ORDERER_ADDRESS"
  --ordererTLSHostnameOverride "$ORDERER_TLS_HOSTNAME_OVERRIDE"
  --channelID "$CHANNEL_NAME"
  --name "$CC_NAME"
  --version "$CC_VERSION"
  --package-id "$PACKAGE_ID"
  --sequence "$CC_SEQUENCE"
  --tls
  --cafile "$ORDERER_CA"
)

if [[ -n "${CC_END_POLICY:-}" ]]; then
  ARGS+=(--signature-policy "$CC_END_POLICY")
fi

echo "Approving chaincode definition for $MSP_ID on $CHANNEL_NAME"
peer_cmd "${ARGS[@]}"
cat > generated/chaincode-approval-result.json <<JSON
{
  "status": "CHAINCODE_APPROVED",
  "bank_id": "${BANK_ID:-}",
  "msp_id": "$MSP_ID",
  "channel_name": "$CHANNEL_NAME",
  "cc_name": "$CC_NAME",
  "cc_version": "$CC_VERSION",
  "cc_sequence": "$CC_SEQUENCE",
  "cc_label": "$CC_LABEL",
  "package_id": "$PACKAGE_ID",
  "approved_at": "$(date -u +"%Y-%m-%dT%H:%M:%SZ")"
}
JSON
echo "Wrote generated/chaincode-approval-result.json"
report_status "CHAINCODE_APPROVED" "generated/chaincode-approval-result.json"
