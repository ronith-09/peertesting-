#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")"

fail() {
  echo "FAIL $*" >&2
  exit 1
}

require_file() {
  local file="$1"
  [[ -f "$file" ]] || fail "$file is missing"
}

assert_ca_true() {
  local file="$1"
  local label="$2"

  require_file "$file"
  if openssl x509 -in "$file" -noout -text | grep -A8 "Basic Constraints" | grep -q "CA:TRUE"; then
    echo "OK   $label is CA:TRUE"
  else
    openssl x509 -in "$file" -noout -text | grep -A8 "Basic Constraints" || true
    fail "$label is not an X509v3 CA certificate with CA:TRUE"
  fi
}

assert_verifies() {
  local ca_file="$1"
  local cert_file="$2"
  local label="$3"

  require_file "$ca_file"
  require_file "$cert_file"
  if openssl verify -CAfile "$ca_file" "$cert_file"; then
    echo "OK   $label verifies"
  else
    fail "$label does not verify with $ca_file"
  fi
}

assert_msp_identity_usage() {
  local cert_file="$1"
  local label="$2"
  local text

  require_file "$cert_file"
  text="$(openssl x509 -in "$cert_file" -noout -text)"

  if ! grep -A2 "X509v3 Key Usage" <<<"$text" | grep -q "Digital Signature"; then
    fail "$label must have Key Usage: Digital Signature"
  fi

  if grep -q "X509v3 Extended Key Usage" <<<"$text"; then
    openssl x509 -in "$cert_file" -noout -text | grep -A2 "X509v3 Extended Key Usage" || true
    fail "$label must not contain Extended Key Usage"
  fi

  echo "OK   $label has MSP identity key usage only"
}

assert_tls_server_usage() {
  local cert_file="$1"
  local label="$2"
  local text

  require_file "$cert_file"
  text="$(openssl x509 -in "$cert_file" -noout -text)"

  if ! grep -A2 "X509v3 Key Usage" <<<"$text" | grep -q "Digital Signature"; then
    fail "$label must have Key Usage: Digital Signature"
  fi

  if ! grep -A2 "X509v3 Key Usage" <<<"$text" | grep -q "Key Encipherment"; then
    fail "$label must have Key Usage: Key Encipherment"
  fi

  if ! grep -A2 "X509v3 Extended Key Usage" <<<"$text" | grep -q "TLS Web Server Authentication"; then
    fail "$label must have Extended Key Usage: TLS Web Server Authentication"
  fi

  echo "OK   $label has TLS server key usage"
}

assert_ca_true crypto/msp/cacerts/ca.pem "MSP CA"
assert_ca_true crypto/tls/ca.crt "TLS CA"
assert_verifies crypto/msp/cacerts/ca.pem crypto/msp/admincerts/admin-cert.pem "admin cert"
assert_verifies crypto/msp/cacerts/ca.pem crypto/msp/signcerts/peer-cert.pem "peer cert"
assert_verifies crypto/tls/ca.crt crypto/tls/server.crt "TLS server cert"
assert_msp_identity_usage crypto/msp/admincerts/admin-cert.pem "admin MSP cert"
assert_msp_identity_usage crypto/msp/signcerts/peer-cert.pem "peer MSP cert"
assert_tls_server_usage crypto/tls/server.crt "TLS server cert"

echo "Certificate validation passed. Public certificates are ready for BetweenNetwork submission."
