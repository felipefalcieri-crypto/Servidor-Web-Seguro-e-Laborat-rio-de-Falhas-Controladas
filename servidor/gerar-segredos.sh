#!/usr/bin/env bash
# Gera a chave HMAC da sessão e a chave mestra (KEK) dos arquivos.
# Ficam em servidor/segredos/app.env, fora do Git (.gitignore). Nunca copie para o caderno.
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p segredos; chmod 700 segredos
[ -f segredos/app.env ] && { echo "segredos/app.env já existe; não sobrescrevo."; exit 0; }
umask 077
{
  echo "SESSION_KEY=$(openssl rand -hex 32)"
  echo "MASTER_KEY=$(openssl rand -hex 32)"
} > segredos/app.env
echo "Criado segredos/app.env (permissão 600)."
