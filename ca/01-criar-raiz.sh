#!/usr/bin/env bash
# Etapa 2.1–2.2: chave da raiz (RSA 3072, protegida por senha) e certificado autoassinado.
source "$(dirname "$0")/lib.sh"

prepara_ca raiz
[ -f raiz/private/raiz.key.pem ] && { echo "Raiz já existe; apague ca/raiz/ para recriar."; exit 1; }
pedir_senha ROOT_PASS "chave RAIZ"

titulo "Gerando chave RSA $RSA_BITS da raiz (AES-256)"
openssl genpkey -quiet -algorithm RSA -pkeyopt rsa_keygen_bits:"$RSA_BITS" \
  -aes-256-cbc -pass env:ROOT_PASS -out raiz/private/raiz.key.pem
chmod 400 raiz/private/raiz.key.pem

titulo "Certificado autoassinado da raiz ($DIAS_RAIZ dias)"
openssl req -config openssl-raiz.cnf -new -x509 -sha256 \
  -key raiz/private/raiz.key.pem -passin env:ROOT_PASS \
  -days "$DIAS_RAIZ" -extensions v3_raiz \
  -out raiz/certs/raiz.cert.pem

openssl x509 -in raiz/certs/raiz.cert.pem -noout -subject -dates -ext basicConstraints,keyUsage
echo
echo "Lembrete: depois da etapa 2, mova ca/raiz/private/ para um pendrive (raiz 'offline')."
