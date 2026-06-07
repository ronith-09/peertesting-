# Bank Technical Onboarding Kit

This is the first bank technical package. It is used by the bank technical team after the normal bank application is approved by BetweenNetwork.

This kit now also contains `bank-peer/`, the runnable peer folder used after BetweenNetwork adds this bank MSP to the channel.

## What This Kit Does

This kit helps the bank prepare:

- MSP ID
- org domain
- peer host and ports
- peer MSP public certificate
- admin MSP public certificate
- TLS public certificate
- public certificate hashes/fingerprints

The demo script generates software keys locally on the bank machine for testing. BetweenNetwork does not generate or keep bank private keys.

## Step By Step

1. Unzip the package.

```bash
unzip bank-technical-onboarding-kit.zip -d bank-technical-onboarding-kit
cd bank-technical-onboarding-kit
```

2. Create the bank environment file.

```bash
cp .env.template .env
```

3. Edit `.env` and confirm every value.

Required values:

- `BANK_ID`
- `ORG_NAME`
- `MSP_ID`
- `ORG_DOMAIN`
- `CHANNEL_NAME`
- `PEER_NAME`
- `PEER_HOST`
- `PEER_PORT`
- `CHAINCODE_PORT`
- `OPERATIONS_PORT`
- `DOCKER_NETWORK`

4. Make scripts executable.

```bash
chmod +x setup-bank-crypto.sh show-required-details.sh validate-bank-config.sh validate-certificates.sh
```

5. Generate bank-local demo MSP, TLS, and admin MSP material.

```bash
./setup-bank-crypto.sh
```

This creates:

- `crypto/msp/`
- `crypto/tls/`
- `crypto/admin-msp/`
- `generated/betweennetwork-values.txt`
- `generated/betweennetwork-submit.json`

6. Validate the generated files.

```bash
./validate-bank-config.sh
./validate-certificates.sh
```

Do not submit certificates to BetweenNetwork until `validate-certificates.sh` passes.

Certificate checks to run before submitting:

```bash
openssl x509 -in crypto/msp/cacerts/ca.pem -noout -text | grep -A8 "Basic Constraints"
```

Expected:

```text
CA:TRUE
```

```bash
openssl verify -CAfile crypto/msp/cacerts/ca.pem crypto/msp/admincerts/admin-cert.pem
```

Expected:

```text
crypto/msp/admincerts/admin-cert.pem: OK
```

```bash
openssl verify -CAfile crypto/msp/cacerts/ca.pem crypto/msp/signcerts/peer-cert.pem
```

Expected:

```text
crypto/msp/signcerts/peer-cert.pem: OK
```

```bash
openssl x509 -in crypto/tls/ca.crt -noout -text | grep -A8 "Basic Constraints"
```

Expected:

```text
CA:TRUE
```

7. Review the values to submit.

```bash
cat generated/betweennetwork-values.txt
cat generated/betweennetwork-submit.json
```

8. Submit only public technical details to BetweenNetwork.

Submit:

- MSP ID
- org domain
- peer host and ports
- admin public cert from `crypto/admin-msp/signcerts/cert.pem`
- peer public cert from `crypto/msp/signcerts/peer-cert.pem`
- TLS public cert from `crypto/tls/server.crt`
- MSP root CA from `crypto/msp/cacerts/ca.pem`
- TLS CA from `crypto/tls/ca.crt`
- public hashes from `generated/betweennetwork-values.txt`

Do not submit certificates to BetweenNetwork until `validate-certificates.sh` passes.

## Do Not Send

Do not send these to BetweenNetwork:

- admin private key
- peer private key
- TLS private key
- any file under `crypto/*/keystore/`
- any file under `generated/private/`
- wallet private key
- passwords

## Run The Bank Peer

After BetweenNetwork validates the public details and adds the bank MSP to the channel, use the peer folder inside this same kit:

```bash
cd bank-peer
./validate-bank-config.sh
./start-bank-peer.sh
./join-bank-peer.sh
```

If a chaincode package is provided, it is inside the peer folder:

```bash
cd chaincode-package
./install-chaincode.sh
./approve-chaincode.sh
./check-chaincode-readiness.sh
./query-committed-chaincode.sh
```

`bank-peer/docker-compose.yml` mounts the single crypto source from this kit:

```text
../crypto/msp        -> /etc/hyperledger/fabric/msp
../crypto/admin-msp  -> /etc/hyperledger/fabric/admin-msp
../crypto/tls        -> /etc/hyperledger/fabric/tls
```

The peer container runs with the peer MSP. The channel join command uses the admin MSP only for `peer channel join`.
