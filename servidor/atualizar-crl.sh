#!/usr/bin/env bash
# Regenera a CRL, publica e recarrega o Nginx (o Nginx só lê a CRL no start/reload).
# Agendar diariamente (cron), ex.:  15 3 * * *  INT_PASS=... /caminho/servidor/atualizar-crl.sh
set -euo pipefail
cd "$(dirname "$0")"
../ca/05-gerar-crl.sh
cp ../ca/publicar/crl-chain.pem ../ca/publicar/raiz.crl ../ca/publicar/intermediaria.crl crl/
docker compose exec -T nginx nginx -s reload
date '+CRL publicada e Nginx recarregado em %F %T'
