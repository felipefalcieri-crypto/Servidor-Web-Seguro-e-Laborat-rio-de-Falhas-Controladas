#!/usr/bin/env bash
# Copia do ca/ para servidor/ apenas o que o Nginx precisa (nunca as chaves das CAs).
set -euo pipefail
cd "$(dirname "$0")"
CA=../ca
mkdir -p tls crl
cp "$CA/emitidos/servidor/servidor.chain.pem" tls/servidor.chain.pem
cp "$CA/emitidos/servidor/servidor.key.pem"   tls/servidor.key.pem
cp "$CA/intermediaria/certs/ca-chain.cert.pem" tls/ca-chain.pem
cp "$CA/publicar/crl-chain.pem" "$CA/publicar/raiz.crl" "$CA/publicar/intermediaria.crl" crl/
chmod 600 tls/servidor.key.pem
chmod 644 tls/*.pem crl/* 2>/dev/null; chmod 600 tls/servidor.key.pem
ls -l tls crl
