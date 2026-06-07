# Chaincode Setup

This package is generated for ABC after BetweenNetwork has added ABCMSP to betweennetwork and the bank peer package is ready.

Run from this directory:

```bash
./install-chaincode.sh
./approve-chaincode.sh
./check-chaincode-readiness.sh
./query-committed-chaincode.sh
```

The scripts read values from `.env`, `PACKAGE-MANIFEST.json`, and `CHAINCODE-MANIFEST.json`. Do not edit variables manually for the normal onboarding flow.

If this package is extracted outside the final bank peer package, set `BANK_PEER_PACKAGE_DIR` to the extracted final peer package directory before running scripts.

## Chaincode

- Name: participant
- Version: 1.0
- Sequence: 1
- Label: participant_chaincode_1
- Package: chaincode/participant_chaincode_1.tar.gz

The install script saves the resolved package ID to `generated/chaincode-package-id.txt`. The approve script reads that file automatically.

## Docker Build Error During Install

If `peer lifecycle chaincode install` fails with:

```text
failed to invoke backing implementation of 'InstallChaincode': could not build chaincode
docker image build failed: write unix @->/run/host-services/docker.proxy.sock: write: broken pipe
```

that means the peer identity/admin MSP was accepted, but the peer container could not complete the Docker image build for the Go chaincode. The package already mounts Docker with:

```text
CORE_VM_ENDPOINT=unix:///host/var/run/docker.sock
/var/run/docker.sock:/host/var/run/docker.sock
```

Try these recovery steps on the bank laptop:

```bash
# 1. Restart Docker Desktop from the macOS menu bar.

# 2. Recreate only the peer container after Docker is back.
cd ../
./stop-bank-peer.sh
./start-bank-peer.sh

# 3. Retry chaincode install from this folder.
cd chaincode-package
./install-chaincode.sh
```

If it still fails, clean only Docker build cache and retry:

```bash
docker builder prune -f
./install-chaincode.sh
```

Do not rerun `join-bank-peer.sh` if the peer is already joined.

## Docker API Version Error

If install fails with:

```text
API error (400): client version 1.25 is too old. Minimum supported API version is 1.40
```

Docker Desktop is too new for Fabric's internal Docker chaincode builder. The peer process may show `DOCKER_API_VERSION=1.40`, but Fabric's embedded Docker client can still call the daemon using API `1.25`.

Fix one of these ways:

1. In Docker Desktop, open Settings -> Docker Engine and add:

```json
{
  "min-api-version": "1.25"
}
```

Apply and restart Docker Desktop, then recreate the peer container and rerun `./install-chaincode.sh`.

2. Or install/downgrade Docker Desktop to a version whose Docker Engine supports API `1.25`.

Do not rerun `join-bank-peer.sh` if this peer is already joined.

If the API error changes to:

```text
docker image build failed: unexpected EOF
```

the Docker min API setting worked, but Docker Engine 29 is still incompatible with Fabric's legacy chaincode Docker build stream. Use Docker Desktop with Docker Engine 28 or earlier, then recreate the peer container and rerun `./install-chaincode.sh`.
