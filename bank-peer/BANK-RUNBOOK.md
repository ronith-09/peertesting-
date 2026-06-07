# Bank Runbook: Run ABC Peer

This guide is for the bank technical team. The bank owns and runs this peer on its own laptop/server.

This package contains only public/config/template material. It must not contain:

- Fabric wallet identity JSON files
- Production private keys
- JWT signing secrets
- Bank passwords

The bank may use JWT internally to authorize employees or systems. That JWT layer is bank-owned and is not part of this package.

## 1. Machine Requirements

Install these on the bank machine:

```bash
docker --version
docker compose version
tar --version
```

Recommended:

- Linux or WSL2 Ubuntu
- Docker Engine running
- Open inbound ports: 13051, 9449
- Same Wi-Fi/LAN or VPN reachability to the BetweenNetwork machine

## 2. Extract Package

```bash
tar -xzf abc-peer-package.tar.gz
cd abc-peer-package
```

## 3. Configure BetweenNetwork Endpoint

Ask BetweenNetwork admin for the reachable IP address or DNS name of the BetweenNetwork laptop/server. These values are provided by BetweenNetwork, not by the bank.

Edit `.env`:

```text
ORDERER_ADDRESS=<BETWEENNETWORK_IP>:18050
BETWEEN_PEER_ADDRESS=<BETWEENNETWORK_IP>:18051
BETWEENNETWORK_API_URL=http://<BETWEENNETWORK_IP>:3000
```

Example:

```text
ORDERER_ADDRESS=192.168.1.10:18050
BETWEEN_PEER_ADDRESS=192.168.1.10:18051
BETWEENNETWORK_API_URL=http://192.168.1.10:3000
```

For the current local Windows/WSL demo, this usually looks like:

```text
ORDERER_ADDRESS=192.168.0.106:18050
BETWEEN_PEER_ADDRESS=192.168.0.106:18051
BETWEENNETWORK_API_URL=http://192.168.0.106:3000
```

Do not use `127.0.0.1`, `localhost`, or a WSL/internal adapter IP such as `172.31.x.x` unless the peer is running inside that same network namespace.

## 4. Prepare MSP and TLS Material

For local demo, generate MSP/TLS on this bank laptop:

```bash
chmod +x setup-bank-crypto.sh
./setup-bank-crypto.sh
```

The script writes the values needed by the BetweenNetwork forms to:

```text
generated/betweennetwork-values.txt
```

For production, replace the generated demo material with certificates from the bank CA process. The expected folders are:

```text
crypto/msp/
crypto/tls/
```

Expected result:

```text
crypto/msp/signcerts/
crypto/msp/cacerts/
crypto/msp/tlscacerts/
crypto/msp/config.yaml
crypto/tls/server.crt
crypto/tls/server.key
crypto/tls/ca.crt
```

Do not put production private keys in this package and do not send private keys to BetweenNetwork.

## 5. Generate Values For BetweenNetwork Application

After MSP/TLS material is ready, generate the values needed by the BetweenNetwork form. The demo script already creates these in `generated/betweennetwork-values.txt`. To calculate them manually, use:

Certificate thumbprint:

```bash
openssl x509 -in crypto/msp/signcerts/cert.pem -noout -fingerprint -sha256
```

If your certificate file has a different name, replace `cert.pem` with the actual file under `crypto/msp/signcerts/`.

Public key hash:

```bash
openssl x509 -in crypto/msp/signcerts/cert.pem -pubkey -noout > bank-public-key.pem
openssl pkey -pubin -in bank-public-key.pem -outform DER | openssl dgst -sha256
```

Certificate fingerprint for Phase 4:

```bash
openssl x509 -in crypto/msp/signcerts/cert.pem -outform DER | openssl dgst -sha256
```

Submit these values in the BetweenNetwork bank application:

```text
Public Key Hash
Certificate Thumbprint
Certificate Fingerprint
```

For local demo only, placeholders such as `sha256-placeholder` are accepted. For real bank onboarding, use the real command outputs.

## 6. Step-by-step package flow

1. Extract the package:

```bash
tar -xzf abc-peer-package.tar.gz
cd abc-peer-package
```

2. Edit `.env` and set BetweenNetwork endpoints. BetweenNetwork admin provides these:

```text
ORDERER_ADDRESS=<BETWEENNETWORK_IP>:18050
BETWEEN_PEER_ADDRESS=<BETWEENNETWORK_IP>:18051
BETWEENNETWORK_API_URL=http://<BETWEENNETWORK_IP>:3000
```

For the current local demo, use:

```text
ORDERER_ADDRESS=192.168.0.106:18050
BETWEEN_PEER_ADDRESS=192.168.0.106:18051
BETWEENNETWORK_API_URL=http://192.168.0.106:3000
```

3. Prepare crypto/MSP for local software demo only:

```bash
ALLOW_DEMO_SOFTWARE_KEYS=true ./setup-bank-crypto.sh
```

4. Start the peer:

```bash
chmod +x start-bank-peer.sh stop-bank-peer.sh
./start-bank-peer.sh
```

5. Check the peer:

```bash
docker ps
docker logs peer0.abc.example.com --tail 100
```

6. Submit these values back to BetweenNetwork:

```text
bank_id
org_name
msp_id
org_domain
peer_host
peer_port
chaincode_port
operations_port
public_key_hash
certificate_thumbprint_hash
certificate_fingerprint_sha256
```

7. After BetweenNetwork adds the bank MSP to the channel, join the channel:

```bash
./join-bank-peer.sh
```

## 7. Start Peer

```bash
chmod +x setup-bank-crypto.sh start-bank-peer.sh stop-bank-peer.sh
./setup-bank-crypto.sh
./start-bank-peer.sh
```

Check:

```bash
docker ps
docker logs peer0.abc.example.com --tail 100
```

## 8. Give These Details Back To BetweenNetwork

After the peer starts, send these values to BetweenNetwork admin or enter them in the technical onboarding form:

```text
bank_id=ABC
org_name=ABC
msp_id=ABCMSP
org_domain=abc.example.com
peer_name=peer0
peer_host=peer0.abc.example.com
peer_port=13051
chaincode_port=13052
operations_port=9449
docker_network=fabric_test
certificate_fingerprint_sha256=7d31e0c1713e632ec1c94a23f23a65a35f08436e0bd0e8c550c4904bd0152a43
```

## 9. Channel Join

BetweenNetwork includes the channel block in this package after the organization is ready for chain onboarding:

```text
config/betweennetwork.block
```

Do not join the channel until BetweenNetwork confirms the organization MSP is added to the channel config.

## 10. Stop Peer

```bash
./stop-bank-peer.sh
```

## Troubleshooting

If the peer cannot connect:

```bash
ping <BETWEENNETWORK_IP>
nc -vz <BETWEENNETWORK_IP> 18050
nc -vz <BETWEENNETWORK_IP> 18051
docker logs peer0.abc.example.com --tail 200
```

Common mistakes:

- Using `127.0.0.1` for a different laptop
- Ports blocked by firewall
- MSP folder missing certificates
- BetweenNetwork has not added the bank MSP to the channel yet
