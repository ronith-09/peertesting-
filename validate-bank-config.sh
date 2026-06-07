#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")"

missing=0
for item in \
  .env.template \
  config/connection-profile-template.json \
  config/technical-requirements.json \
  crypto/msp/signcerts/peer-cert.pem \
  crypto/msp/admincerts/admin-cert.pem \
  crypto/msp/cacerts/ca.pem \
  crypto/admin-msp/signcerts/cert.pem \
  crypto/tls/server.crt \
  crypto/tls/ca.crt; do
  if [[ -e "$item" ]]; then
    echo "OK   $item"
  else
    echo "MISS $item"
    missing=$((missing + 1))
  fi
done

for private_dir in crypto/msp/keystore crypto/admin-msp/keystore; do
  if find "$private_dir" -type f 2>/dev/null | head -n 1 | grep -q .; then
    echo "OK   $private_dir contains bank-owned private key material"
  else
    echo "WARN $private_dir has no key material"
  fi
done

if [[ $missing -gt 0 ]]; then
  echo "Technical kit validation failed."
  echo "Run ./setup-bank-crypto.sh or place bank-owned crypto material before validation."
  exit 1
fi

if [[ -f generated/betweennetwork-values.txt ]]; then
  echo "OK   generated/betweennetwork-values.txt"
else
  echo "WARN generated/betweennetwork-values.txt not found"
fi

echo "Technical onboarding kit crypto files are valid for public-detail submission."
