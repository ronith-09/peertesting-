# Bank Technical Onboarding

## Purpose

Use this kit to prepare:

- MSP ID
- org domain
- admin public certificate
- peer public certificate
- TLS public certificate or fingerprint
- peer host and ports

## Bank-Side Demo Setup

This first package can generate local demo Fabric crypto on the bank machine.
BetweenNetwork does not generate or keep bank private keys.

Run:

```bash
cp .env.template .env
chmod +x setup-bank-crypto.sh show-required-details.sh validate-bank-config.sh
./setup-bank-crypto.sh
./validate-bank-config.sh
cat generated/betweennetwork-values.txt
```

The generated private keys stay with the bank. Send only the public values printed in
`generated/betweennetwork-values.txt`.

For production, replace this demo software-key generation with bank CA or
bank-owned key custody processes before submitting public certificates.

## Submit To BetweenNetwork

Submit only public technical details:

- MSP ID
- org domain
- admin public cert
- peer public cert
- TLS public cert/fingerprint
- peer host/port

## Do Not Submit

- admin private key
- peer private key
- TLS private key
- wallet private key
- bank passwords

After BetweenNetwork validates these details, BetweenNetwork adds the bank MSP to the channel and generates the Final Bank Peer Package.
