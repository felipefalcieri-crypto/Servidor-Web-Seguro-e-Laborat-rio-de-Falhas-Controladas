#!/usr/bin/env bash
# FALHA 1 — certificado expirado e certificado com SAN errado.
# Gera dois certificados de servidor defeituosos (registrados na CA) e as pastas TLS para trocar no Nginx.
source "$(dirname "$0")/comum.sh"
pedir_senha INT_PASS "chave INTERMEDIÁRIA"

INICIO=$(date -u -d '30 days ago' +%Y%m%d%H%M%SZ 2>/dev/null || date -u -v-30d +%Y%m%d%H%M%SZ)
FIM=$(date -u -d '1 day ago' +%Y%m%d%H%M%SZ 2>/dev/null || date -u -v-1d +%Y%m%d%H%M%SZ)

titulo "1a) Certificado expirado ($INICIO → $FIM)"
INICIO="$INICIO" FIM="$FIM" "$CA/03-emitir-servidor.sh" f1-expirado >/dev/null
monta_tls "$SAIDA/f1-expirado/tls" "$CA/emitidos/f1-expirado/f1-expirado.chain.pem" "$CA/emitidos/f1-expirado/f1-expirado.key.pem"
openssl x509 -in "$CA/emitidos/f1-expirado/f1-expirado.cert.pem" -noout -dates

titulo "1b) Certificado com SAN errado (CN continua $DOMINIO, mas SAN só tem outro nome)"
SANS="DNS:outro.mercado-cedro.lab" "$CA/03-emitir-servidor.sh" f1-san-errado >/dev/null
monta_tls "$SAIDA/f1-san-errado/tls" "$CA/emitidos/f1-san-errado/f1-san-errado.chain.pem" "$CA/emitidos/f1-san-errado/f1-san-errado.key.pem"
openssl x509 -in "$CA/emitidos/f1-san-errado/f1-san-errado.cert.pem" -noout -subject -ext subjectAltName

cat <<EOF

Próximos passos (em servidor/):
  TLS_DIR=$SAIDA/f1-expirado/tls   docker compose up -d --force-recreate nginx && ../falhas/testar-clientes.sh
  TLS_DIR=$SAIDA/f1-san-errado/tls docker compose up -d --force-recreate nginx && ../falhas/testar-clientes.sh
Correção / reteste:
  docker compose up -d --force-recreate nginx && ../falhas/testar-clientes.sh
EOF
