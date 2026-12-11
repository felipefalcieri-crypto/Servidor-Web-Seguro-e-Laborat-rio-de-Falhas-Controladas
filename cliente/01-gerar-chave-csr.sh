#!/usr/bin/env bash
# Etapa 3.2 (lado do ADMINISTRADOR — rodar na máquina dele):
# gera a chave localmente (ela nunca sai desta máquina) e a CSR que vai para a CA.
# Uso: ./01-gerar-chave-csr.sh [nome]   (padrão: admin)
set -euo pipefail
cd "$(dirname "$0")"
source ../ficha.env

NOME="${1:-admin}"
mkdir -p "$NOME"; chmod 700 "$NOME"
if [ -z "${CLI_PASS:-}" ]; then read -r -s -p "Senha para proteger a chave do cliente: " CLI_PASS; echo; fi
export CLI_PASS

openssl genpkey -quiet -algorithm RSA -pkeyopt rsa_keygen_bits:"$RSA_BITS" \
  -aes-256-cbc -pass env:CLI_PASS -out "$NOME/$NOME.key.pem"
chmod 400 "$NOME/$NOME.key.pem"

openssl req -new -sha256 -key "$NOME/$NOME.key.pem" -passin env:CLI_PASS \
  -subj "/O=Mercado Cedro LAB/OU=Administradores/CN=$NOME" \
  -out "$NOME/$NOME.csr.pem"

echo "Envie SOMENTE $PWD/$NOME/$NOME.csr.pem para a CA:"
echo "  ca/04-assinar-cliente.sh cliente/$NOME/$NOME.csr.pem $NOME"
