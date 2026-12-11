#!/usr/bin/env bash
# Etapa 3.2 (lado da CA): assina a CSR do administrador com clientAuth (30 dias).
# A chave do cliente NÃO passa por aqui: só a CSR.
# Uso: ./04-assinar-cliente.sh <arquivo.csr.pem> [nome]
source "$(dirname "$0")/lib.sh"

CSR="$(caminho_abs "${1:?informe a CSR gerada em cliente/01-gerar-chave-csr.sh}")"
NOME="${2:-$(basename "$CSR" .csr.pem)}"
OUT="emitidos/$NOME"
mkdir -p "$OUT"
pedir_senha INT_PASS "chave INTERMEDIÁRIA"

openssl req -in "$CSR" -noout -verify -subject
openssl ca -config openssl-intermediaria.cnf -batch -notext -md sha256 \
  -extensions v3_cliente -days "$DIAS_CLI" -passin env:INT_PASS \
  -in "$CSR" -out "$OUT/$NOME.cert.pem"

openssl x509 -in "$OUT/$NOME.cert.pem" -noout -subject -serial -dates -ext extendedKeyUsage
echo "Entregue ao administrador: $OUT/$NOME.cert.pem e intermediaria/certs/ca-chain.cert.pem"
