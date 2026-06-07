#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")"
KIT_DIR="$(cd .. && pwd)"

if [[ ! -x "${KIT_DIR}/setup-bank-crypto.sh" ]]; then
  echo "Missing or non-executable ${KIT_DIR}/setup-bank-crypto.sh"
  exit 1
fi

cd "${KIT_DIR}"
./setup-bank-crypto.sh

cat <<MSG

Crypto is ready in the technical onboarding kit:
  crypto/msp
  crypto/admin-msp
  crypto/tls

Next:
  cd bank-peer
  ./start-bank-peer.sh
MSG
