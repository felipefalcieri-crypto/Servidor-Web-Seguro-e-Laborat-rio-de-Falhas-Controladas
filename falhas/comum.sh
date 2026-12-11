#!/usr/bin/env bash
# Variáveis e funções comuns aos scripts de falhas.
set -euo pipefail
FALHAS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_DIR="$(cd "$FALHAS_DIR/.." && pwd)"
# shellcheck disable=SC1091
source "$REPO_DIR/ficha.env"
export DOMINIO SANS CRL_BASE
CA="$REPO_DIR/ca"
RAIZ="$CA/raiz/certs/raiz.cert.pem"
INT_CERT="$CA/intermediaria/certs/intermediaria.cert.pem"
INT_KEY="$CA/intermediaria/private/intermediaria.key.pem"
SAIDA="$FALHAS_DIR/saida"
URL="https://$DOMINIO"
mkdir -p "$SAIDA"

# Comando para recarregar o Nginx (troque se não usar Docker Compose)
RECARREGAR="${RECARREGAR:-docker compose --project-directory $REPO_DIR/servidor exec -T nginx nginx -s reload}"

pedir_senha() {
  local var="$1" desc="$2"
  if [ -z "${!var:-}" ]; then read -r -s -p "Senha da $desc: " v; echo; export "$var"="$v"; fi
}
titulo() { printf '\n==== %s ====\n' "$*"; }

# monta_tls <pasta> <chain.pem> <key.pem>: pasta pronta para TLS_DIR do docker compose
monta_tls() {
  mkdir -p "$1"
  cp "$2" "$1/servidor.chain.pem"; cp "$3" "$1/servidor.key.pem"
  cp "$CA/intermediaria/certs/ca-chain.cert.pem" "$1/ca-chain.pem"
  chmod 600 "$1/servidor.key.pem"
}
