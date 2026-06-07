#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")"

if [[ -f .env ]]; then
  set -a
  # shellcheck disable=SC1091
  source .env
  set +a
elif [[ -f .env.template ]]; then
  set -a
  # shellcheck disable=SC1091
  source .env.template
  set +a
else
  echo "Missing .env or .env.template"
  exit 1
fi

: "$BANK_ID"
: "$ORG_NAME"
: "$MSP_ID"
: "$ORG_DOMAIN"
: "$CHANNEL_NAME"
: "$PEER_NAME"
: "$PEER_HOST"

ALLOW_DEMO_SOFTWARE_KEYS="${ALLOW_DEMO_SOFTWARE_KEYS:-true}"

mkdir -p crypto/msp/{admincerts,cacerts,tlscacerts,signcerts,keystore}
mkdir -p crypto/tls
mkdir -p crypto/admin-msp/{admincerts,cacerts,tlscacerts,signcerts,keystore}
mkdir -p generated/private

if [[ "$ALLOW_DEMO_SOFTWARE_KEYS" != "true" ]]; then
  cat <<MSG
Demo software key generation is disabled.

Place bank-owned MSP/TLS/admin MSP material in:
  crypto/msp/
  crypto/tls/
  crypto/admin-msp/

Then run:
  ./validate-bank-config.sh
MSG
  exit 0
fi

echo "Generating bank-local demo MSP/TLS/admin MSP material..."
echo "Private keys stay on this bank machine. Do not send private keys to BetweenNetwork."

rm -f generated/private/*.key generated/private/*.csr generated/private/*.srl
rm -f crypto/msp/keystore/*.pem crypto/msp/signcerts/*.pem crypto/msp/admincerts/*.pem crypto/msp/cacerts/*.pem crypto/msp/tlscacerts/*.pem
rm -f crypto/admin-msp/keystore/*.pem crypto/admin-msp/signcerts/*.pem crypto/admin-msp/admincerts/*.pem crypto/admin-msp/cacerts/*.pem crypto/admin-msp/tlscacerts/*.pem
rm -f crypto/tls/*.key crypto/tls/*.crt crypto/tls/*.csr crypto/tls/*.pem

cat > generated/private/msp-ca-openssl.cnf <<CFG
[ req ]
prompt = no
default_md = sha256
distinguished_name = dn
x509_extensions = v3_ca

[ dn ]
O = $ORG_NAME
OU = ca
CN = $ORG_NAME MSP CA

[ v3_ca ]
basicConstraints = critical, CA:true
keyUsage = critical, keyCertSign, cRLSign
subjectKeyIdentifier = hash
authorityKeyIdentifier = keyid:always,issuer
CFG

cat > generated/private/tls-ca-openssl.cnf <<CFG
[ req ]
prompt = no
default_md = sha256
distinguished_name = dn
x509_extensions = v3_ca

[ dn ]
O = $ORG_NAME
OU = tls
CN = $ORG_NAME TLS CA

[ v3_ca ]
basicConstraints = critical, CA:true
keyUsage = critical, keyCertSign, cRLSign
subjectKeyIdentifier = hash
authorityKeyIdentifier = keyid:always,issuer
CFG

cat > generated/private/admin-openssl.cnf <<CFG
[ v3_admin ]
basicConstraints = critical, CA:false
keyUsage = critical, digitalSignature
subjectKeyIdentifier = hash
authorityKeyIdentifier = keyid,issuer
CFG

cat > generated/private/peer-openssl.cnf <<CFG
[ v3_peer ]
basicConstraints = critical, CA:false
keyUsage = critical, digitalSignature
subjectKeyIdentifier = hash
authorityKeyIdentifier = keyid,issuer
CFG

cat > generated/private/tls-server-openssl.cnf <<CFG
[ v3_server ]
basicConstraints = critical, CA:false
keyUsage = critical, digitalSignature, keyEncipherment
extendedKeyUsage = serverAuth
subjectKeyIdentifier = hash
authorityKeyIdentifier = keyid,issuer
subjectAltName = @alt_names

[ alt_names ]
DNS.1 = $PEER_HOST
DNS.2 = $PEER_NAME.$ORG_DOMAIN
DNS.3 = localhost
IP.1 = 127.0.0.1
CFG

openssl ecparam -name prime256v1 -genkey -noout -out generated/private/msp-ca.key
openssl req -x509 -new -key generated/private/msp-ca.key -sha256 -days 3650 \
  -config generated/private/msp-ca-openssl.cnf \
  -extensions v3_ca \
  -out crypto/msp/cacerts/ca.pem \
  -subj "/CN=$ORG_NAME MSP CA/O=$ORG_NAME"

openssl ecparam -name prime256v1 -genkey -noout -out crypto/admin-msp/keystore/admin-key.pem
openssl req -new -key crypto/admin-msp/keystore/admin-key.pem \
  -out generated/private/admin.csr \
  -subj "/CN=Admin@$ORG_DOMAIN/OU=admin/O=$ORG_NAME"
openssl x509 -req -in generated/private/admin.csr \
  -CA crypto/msp/cacerts/ca.pem -CAkey generated/private/msp-ca.key -CAcreateserial \
  -extfile generated/private/admin-openssl.cnf -extensions v3_admin \
  -out crypto/admin-msp/signcerts/cert.pem -days 3650 -sha256

openssl ecparam -name prime256v1 -genkey -noout -out crypto/msp/keystore/peer-key.pem
openssl req -new -key crypto/msp/keystore/peer-key.pem \
  -out generated/private/peer.csr \
  -subj "/CN=$PEER_NAME.$ORG_DOMAIN/OU=peer/O=$ORG_NAME"
openssl x509 -req -in generated/private/peer.csr \
  -CA crypto/msp/cacerts/ca.pem -CAkey generated/private/msp-ca.key -CAcreateserial \
  -extfile generated/private/peer-openssl.cnf -extensions v3_peer \
  -out crypto/msp/signcerts/cert.pem -days 3650 -sha256

openssl ecparam -name prime256v1 -genkey -noout -out generated/private/tls-ca.key
openssl req -x509 -new -key generated/private/tls-ca.key -sha256 -days 3650 \
  -config generated/private/tls-ca-openssl.cnf \
  -extensions v3_ca \
  -out crypto/tls/ca.crt \
  -subj "/CN=$ORG_NAME TLS CA/O=$ORG_NAME"

openssl ecparam -name prime256v1 -genkey -noout -out crypto/tls/server.key
openssl req -new -key crypto/tls/server.key \
  -out generated/private/tls-server.csr \
  -subj "/CN=$PEER_HOST/O=$ORG_NAME"
openssl x509 -req -in generated/private/tls-server.csr \
  -CA crypto/tls/ca.crt -CAkey generated/private/tls-ca.key -CAcreateserial \
  -extfile generated/private/tls-server-openssl.cnf -extensions v3_server \
  -out crypto/tls/server.crt -days 3650 -sha256

cp crypto/msp/cacerts/ca.pem crypto/admin-msp/cacerts/ca.pem
cp crypto/admin-msp/signcerts/cert.pem crypto/msp/admincerts/admin-cert.pem
cp crypto/admin-msp/signcerts/cert.pem crypto/admin-msp/admincerts/admin-cert.pem
cp crypto/msp/signcerts/cert.pem crypto/msp/signcerts/peer-cert.pem
cp crypto/tls/ca.crt crypto/msp/tlscacerts/tlsca.pem
cp crypto/tls/ca.crt crypto/admin-msp/tlscacerts/tlsca.pem
cp crypto/tls/ca.crt crypto/tls/tlsca.pem

cat > crypto/msp/config.yaml <<'YAML'
NodeOUs:
  Enable: true
  ClientOUIdentifier:
    Certificate: cacerts/ca.pem
    OrganizationalUnitIdentifier: client
  PeerOUIdentifier:
    Certificate: cacerts/ca.pem
    OrganizationalUnitIdentifier: peer
  AdminOUIdentifier:
    Certificate: cacerts/ca.pem
    OrganizationalUnitIdentifier: admin
  OrdererOUIdentifier:
    Certificate: cacerts/ca.pem
    OrganizationalUnitIdentifier: orderer
YAML

cp crypto/msp/config.yaml crypto/admin-msp/config.yaml

cert_sha256() {
  openssl x509 -in "$1" -outform DER | openssl dgst -sha256 -binary | od -An -tx1 | tr -d ' \n'
}

public_key_hash() {
  openssl x509 -in "$1" -pubkey -noout | openssl pkey -pubin -outform DER | openssl dgst -sha256 -binary | od -An -tx1 | tr -d ' \n'
}

ADMIN_CERT_SHA256="$(cert_sha256 crypto/admin-msp/signcerts/cert.pem)"
PEER_CERT_SHA256="$(cert_sha256 crypto/msp/signcerts/peer-cert.pem)"
TLS_CERT_SHA256="$(cert_sha256 crypto/tls/server.crt)"
PUBLIC_KEY_HASH="$(public_key_hash crypto/msp/signcerts/peer-cert.pem)"

cat > generated/betweennetwork-values.txt <<VALUES
BANK_ID=$BANK_ID
ORG_NAME=$ORG_NAME
MSP_ID=$MSP_ID
ORG_DOMAIN=$ORG_DOMAIN
CHANNEL_NAME=$CHANNEL_NAME
PEER_NAME=$PEER_NAME
PEER_HOST=$PEER_HOST
PEER_PORT=${PEER_PORT:-13051}
CHAINCODE_PORT=${CHAINCODE_PORT:-13052}
OPERATIONS_PORT=${OPERATIONS_PORT:-9449}
DOCKER_NETWORK=${DOCKER_NETWORK:-fabric_test}
ADMIN_CERTIFICATE_PATH=crypto/admin-msp/signcerts/cert.pem
PEER_CERTIFICATE_PATH=crypto/msp/signcerts/peer-cert.pem
TLS_CERTIFICATE_PATH=crypto/tls/server.crt
MSP_ROOT_CA_PATH=crypto/msp/cacerts/ca.pem
TLS_CA_CERTIFICATE_PATH=crypto/tls/ca.crt
ADMIN_CERT_SHA256=$ADMIN_CERT_SHA256
PEER_CERT_SHA256=$PEER_CERT_SHA256
TLS_CERT_SHA256=$TLS_CERT_SHA256
PUBLIC_KEY_HASH=$PUBLIC_KEY_HASH
VALUES

cat > generated/betweennetwork-submit.json <<VALUES
{
  "bankId": "$BANK_ID",
  "orgName": "$ORG_NAME",
  "mspId": "$MSP_ID",
  "orgDomain": "$ORG_DOMAIN",
  "channelName": "$CHANNEL_NAME",
  "peerName": "$PEER_NAME",
  "peerHost": "$PEER_HOST",
  "peerPort": ${PEER_PORT:-13051},
  "chaincodePort": ${CHAINCODE_PORT:-13052},
  "operationsPort": ${OPERATIONS_PORT:-9449},
  "dockerNetwork": "${DOCKER_NETWORK:-fabric_test}",
  "adminCertPemPath": "crypto/admin-msp/signcerts/cert.pem",
  "peerCertPemPath": "crypto/msp/signcerts/peer-cert.pem",
  "tlsServerCertPemPath": "crypto/tls/server.crt",
  "rootCaPemPath": "crypto/msp/cacerts/ca.pem",
  "tlsCaPemPath": "crypto/tls/ca.crt",
  "adminCertSha256": "$ADMIN_CERT_SHA256",
  "peerCertSha256": "$PEER_CERT_SHA256",
  "tlsCertSha256": "$TLS_CERT_SHA256",
  "publicKeyHash": "$PUBLIC_KEY_HASH"
}
VALUES

cat <<MSG
Bank-local demo crypto generated.

Generated material:
  crypto/msp/
  crypto/tls/
  crypto/admin-msp/
  generated/betweennetwork-values.txt
  generated/betweennetwork-submit.json

Submit only public certs, peer details, and hashes to BetweenNetwork.
Do NOT send files under any keystore directory or generated/private.
MSG
