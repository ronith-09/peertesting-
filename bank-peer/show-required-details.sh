#!/usr/bin/env bash
set -euo pipefail

echo ""
echo "===================================================="
echo " BetweenNetwork - Bank Technical Onboarding Details"
echo "===================================================="
echo ""

echo "1. Bank / Organization Details"
echo "------------------------------"
echo "BANK_ID="
echo "ORG_NAME="
echo "MSP_ID="
echo "ORG_DOMAIN="
echo "CHANNEL_NAME=betweennetwork"
echo ""

echo "2. Peer Details"
echo "---------------"
echo "PEER_NAME=peer0"
echo "PEER_HOST=peer0.<bank-domain>"
echo "PEER_PORT=13051"
echo "CHAINCODE_PORT=13052"
echo "OPERATIONS_PORT=9449"
echo "DOCKER_NETWORK=fabric_test"
echo ""

echo "3. Public Certificate Details"
echo "-----------------------------"
echo "ADMIN_CERTIFICATE_PATH=crypto/admin-msp/signcerts/cert.pem"
echo "PEER_CERTIFICATE_PATH=crypto/msp/signcerts/cert.pem"
echo "TLS_CERTIFICATE_PATH=crypto/tls/server.crt"
echo ""

echo "4. Required Local Crypto Folder Layout"
echo "-------------------------------------"
echo "crypto/admin-msp/    # bank-owned admin MSP, used only by join-bank-peer.sh"
echo "crypto/msp/          # bank-owned peer MSP, used by peer runtime"
echo "crypto/tls/          # bank-owned peer TLS material"
echo ""
echo "Required admin MSP shape:"
echo "crypto/admin-msp/cacerts/"
echo "crypto/admin-msp/signcerts/"
echo "crypto/admin-msp/keystore/        # private key stays with bank-owned custody"
echo "crypto/admin-msp/tlscacerts/      # if used"
echo "crypto/admin-msp/config.yaml      # if NodeOUs are used"
echo ""

echo "5. Runtime / Join Usage"
echo "----------------------"
echo "Peer runtime uses:"
echo "CORE_PEER_MSPCONFIGPATH=/etc/hyperledger/fabric/msp"
echo ""
echo "Channel join uses bank-owned admin MSP:"
echo "CORE_PEER_MSPCONFIGPATH=/etc/hyperledger/fabric/admin-msp"
echo "peer channel join -b /etc/hyperledger/peercfg/${CHANNEL_NAME}.block"
echo ""
echo "join-bank-peer.sh must NOT run peer channel fetch."
echo ""

echo "6. Fingerprints / Hashes"
echo "------------------------"
echo "ADMIN_CERT_SHA256="
echo "PEER_CERT_SHA256="
echo "TLS_CERT_SHA256="
echo "PUBLIC_KEY_HASH="
echo ""

echo "7. Important: Do NOT send these"
echo "-------------------------------"
echo "DO NOT send admin private key"
echo "DO NOT send peer private key"
echo "DO NOT send TLS private key"
echo "DO NOT send wallet private key"
echo "DO NOT ask BetweenNetwork to generate bank private keys"
echo ""

echo "8. Details to Submit to BetweenNetwork"
echo "--------------------------------------"
cat <<EOF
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
  "adminCertSha256": "",
  "peerCertSha256": "",
  "tlsCertSha256": "",
  "publicKeyHash": ""
}
EOF

echo ""
echo "===================================================="
echo " End of required details"
echo "===================================================="
