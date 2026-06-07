#!/usr/bin/env bash
set -euo pipefail

cat <<'MSG'

====================================================
 BetweenNetwork - Bank Technical Onboarding Details
====================================================

1. Bank / Organization Details
------------------------------
BANK_ID=
ORG_NAME=
MSP_ID=
ORG_DOMAIN=
CHANNEL_NAME=betweennetwork

2. Peer Details
---------------
PEER_NAME=peer0
PEER_HOST=peer0.<bank-domain>
PEER_PORT=13051
CHAINCODE_PORT=13052
OPERATIONS_PORT=9449
DOCKER_NETWORK=fabric_test

3. Public Certificate Details
-----------------------------
ADMIN_CERTIFICATE_PATH=crypto/admin-msp/signcerts/cert.pem
PEER_CERTIFICATE_PATH=crypto/msp/signcerts/peer-cert.pem
TLS_CERTIFICATE_PATH=crypto/tls/server.crt
MSP_ROOT_CA_PATH=crypto/msp/cacerts/ca.pem
TLS_CA_CERTIFICATE_PATH=crypto/tls/ca.crt

4. Fingerprints / Hashes
------------------------
ADMIN_CERT_SHA256=
PEER_CERT_SHA256=
TLS_CERT_SHA256=
PUBLIC_KEY_HASH=

5. Important: Do NOT send these
-------------------------------
DO NOT send admin private key
DO NOT send peer private key
DO NOT send TLS private key
DO NOT send wallet private key

6. Details to Submit to BetweenNetwork
--------------------------------------
{
  "bankId": "",
  "orgName": "",
  "mspId": "",
  "orgDomain": "",
  "channelName": "betweennetwork",
  "peerName": "peer0",
  "peerHost": "",
  "peerPort": 13051,
  "chaincodePort": 13052,
  "operationsPort": 9449,
  "dockerNetwork": "fabric_test",
  "adminCertPem": "copy public PEM from crypto/admin-msp/signcerts/cert.pem",
  "peerCertPem": "copy public PEM from crypto/msp/signcerts/peer-cert.pem",
  "tlsServerCertPem": "copy public PEM from crypto/tls/server.crt",
  "rootCaPem": "copy public PEM from crypto/msp/cacerts/ca.pem",
  "tlsCaPem": "copy public PEM from crypto/tls/ca.crt",
  "adminCertSha256": "",
  "peerCertSha256": "",
  "tlsCertSha256": "",
  "publicKeyHash": ""
}

====================================================
 End of required details
====================================================
MSG
