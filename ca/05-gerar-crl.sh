#!/usr/bin/env bash
# Etapa 4: gera a CRL da intermediária (e a da raiz, se ainda não existir ou com --raiz).
# Saídas:
#   publicar/intermediaria.crl, publicar/raiz.crl  (DER, servidos por HTTP — CRL Distribution Points)
#   publicar/crl-chain.pem                          (PEM raiz+intermediária, usado pelo ssl_crl do Nginx)
# O Nginx exige CRL de TODOS os níveis da cadeia (CRL_CHECK_ALL), por isso as duas.
source "$(dirname "$0")/lib.sh"

mkdir -p publicar
pedir_senha INT_PASS "chave INTERMEDIÁRIA"

if [ "${1:-}" = "--raiz" ] || [ ! -f raiz/crl/raiz.crl.pem ]; then
  pedir_senha ROOT_PASS "chave RAIZ"
  titulo "CRL da raiz (180 dias)"
  openssl ca -config openssl-raiz.cnf -gencrl -crlexts crl_ext -passin env:ROOT_PASS \
    -out raiz/crl/raiz.crl.pem
fi

titulo "CRL da intermediária (7 dias)"
openssl ca -config openssl-intermediaria.cnf -gencrl -crlexts crl_ext -passin env:INT_PASS \
  -out intermediaria/crl/intermediaria.crl.pem

openssl crl -in raiz/crl/raiz.crl.pem -outform DER -out publicar/raiz.crl
openssl crl -in intermediaria/crl/intermediaria.crl.pem -outform DER -out publicar/intermediaria.crl
cat raiz/crl/raiz.crl.pem intermediaria/crl/intermediaria.crl.pem > publicar/crl-chain.pem

openssl crl -in intermediaria/crl/intermediaria.crl.pem -noout -lastupdate -nextupdate -crlnumber
openssl crl -in intermediaria/crl/intermediaria.crl.pem -noout -text | grep -A3 "Revoked Certificates" || echo "(nenhum certificado revogado)"
