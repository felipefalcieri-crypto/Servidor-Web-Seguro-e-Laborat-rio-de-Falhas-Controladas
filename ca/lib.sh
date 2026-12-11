#!/usr/bin/env bash
# Funções comuns aos scripts da CA. Use: source "$(dirname "$0")/lib.sh"
set -euo pipefail

CA_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_DIR="$(cd "$CA_DIR/.." && pwd)"
_SANS_AMBIENTE="${SANS:-}"   # permite que as falhas sobrescrevam os SANs
# shellcheck disable=SC1091
source "$REPO_DIR/ficha.env"
[ -n "$_SANS_AMBIENTE" ] && SANS="$_SANS_AMBIENTE"
export DOMINIO SANS CRL_BASE
PWD_ORIGINAL="$(pwd)"
cd "$CA_DIR"

# caminho_abs <arq>: resolve caminhos relativos à pasta de onde o script foi chamado.
caminho_abs() { case "$1" in /*) echo "$1";; *) echo "$PWD_ORIGINAL/$1";; esac; }

# pedir_senha VAR "descrição": lê do ambiente; se vazio, pergunta sem eco.
pedir_senha() {
  local var="$1" desc="$2"
  if [ -z "${!var:-}" ]; then
    read -r -s -p "Senha da $desc: " valor; echo
    export "$var"="$valor"
  fi
}

prepara_ca() { # prepara_ca <pasta>
  mkdir -p "$1"/{certs,crl,newcerts,private,csr}
  chmod 700 "$1/private"
  [ -f "$1/index.txt" ] || touch "$1/index.txt"
  [ -f "$1/serial" ] || openssl rand -hex 16 > "$1/serial"
  [ -f "$1/crlnumber" ] || echo 1000 > "$1/crlnumber"
}

titulo() { printf '\n==== %s ====\n' "$*"; }
