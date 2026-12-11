#!/usr/bin/env bash
# Revoga um certificado e regenera as CRLs.
# Uso: ./06-revogar.sh <certificado.pem> [motivo]          (emitido pela intermediária)
#      ./06-revogar.sh --raiz <certificado.pem> [motivo]   (emitido pela raiz, ex.: intermediária ruim da falha 2)
# Motivos: unspecified keyCompromise cACompromise affiliationChanged superseded cessationOfOperation
source "$(dirname "$0")/lib.sh"

if [ "${1:-}" = "--raiz" ]; then
  shift; CNF=openssl-raiz.cnf; VAR=ROOT_PASS; DESC="chave RAIZ"; CRL_ARGS=(--raiz)
else
  CNF=openssl-intermediaria.cnf; VAR=INT_PASS; DESC="chave INTERMEDIÁRIA"; CRL_ARGS=()
fi
CERT="$(caminho_abs "${1:?informe o certificado a revogar}")"
MOTIVO="${2:-keyCompromise}"
pedir_senha "$VAR" "$DESC"

titulo "Revogando $(openssl x509 -in "$CERT" -noout -serial) ($MOTIVO)"
openssl ca -config "$CNF" -revoke "$CERT" -crl_reason "$MOTIVO" -passin env:"$VAR"
date '+Revogado em %F %T'
"$CA_DIR/05-gerar-crl.sh" ${CRL_ARGS[@]+"${CRL_ARGS[@]}"}
