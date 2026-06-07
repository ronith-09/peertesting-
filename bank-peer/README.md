# ABC Bank Peer Runtime

This folder is the runnable peer inside the ABC technical onboarding kit.

The crypto is not duplicated here. The peer runtime uses the single crypto source owned by the technical onboarding kit:

```text
../crypto/msp/          # peer runtime MSP
../crypto/admin-msp/    # admin MSP, used only for channel join
../crypto/tls/          # peer TLS material
```

## Run Order

From the technical onboarding kit root, prepare crypto first if needed:

```bash
./setup-bank-crypto.sh
```

Then run the peer from this folder:

```bash
cd bank-peer
./validate-bank-config.sh
./start-bank-peer.sh
./join-bank-peer.sh
```

`start-bank-peer.sh` runs the peer with:

```text
CORE_PEER_MSPCONFIGPATH=/etc/hyperledger/fabric/msp
```

`join-bank-peer.sh` runs `peer channel join` with:

```text
CORE_PEER_MSPCONFIGPATH=/etc/hyperledger/fabric/admin-msp
```

## Chaincode

The chaincode package is included at:

```text
chaincode-package/
```

Run it after the peer has joined the channel:

```bash
cd chaincode-package
./install-chaincode.sh
./approve-chaincode.sh
./check-chaincode-readiness.sh
./query-committed-chaincode.sh
```

The copied chaincode package uses `BANK_PEER_PACKAGE_DIR=../..`, so it reads admin MSP and TLS material from the technical onboarding kit root `crypto/` folder.

## Config

The scripts read `../.env` if it exists. If not, they fall back to `../.env.template`.

Confirm these runtime values before starting the peer:

```text
ORDERER_ADDRESS
BETWEEN_PEER_ADDRESS
BETWEENNETWORK_API_URL
PEER_IMAGE
```

## Security

For demo mode, `../crypto/admin-msp/keystore/` may contain the file-based admin private key. For production/HSM mode, do not place production admin signing keys in this folder; keep signing material in the bank HSM/KMS and update the join flow for PKCS11.
