#!/usr/bin/env bash
# Etapa 2.3: chave + CSR da intermediária, assinada pela raiz com pathlen:0.
source "$(dirname "$0")/lib.sh"

prepara_ca intermediaria
[ -f intermediaria/private/intermediaria.key.pem ] && { echo "Intermediária já existe."; exit 1; }
pedir_senha ROOT_PASS "chave RAIZ"
pedir_senha INT_PASS "chave INTERMEDIÁRIA"

titulo "Chave RSA $RSA_BITS da intermediária"
openssl genpkey -quiet -algorithm RSA -pkeyopt rsa_keygen_bits:"$RSA_BITS" \
  -aes-256-cbc -pass env:INT_PASS -out intermediaria/private/intermediaria.key.pem
chmod 400 intermediaria/private/intermediaria.key.pem

titulo "CSR da intermediária"
openssl req -config openssl-intermediaria.cnf -new -sha256 \
  -key intermediaria/private/intermediaria.key.pem -passin env:INT_PASS \
  -out intermediaria/csr/intermediaria.csr.pem

titulo "Raiz assina a intermediária ($DIAS_INT dias, pathlen:0)"
openssl ca -config openssl-raiz.cnf -batch -notext -md sha256 \
  -extensions v3_intermediaria -days "$DIAS_INT" -passin env:ROOT_PASS \
  -in intermediaria/csr/intermediaria.csr.pem \
  -out intermediaria/certs/intermediaria.cert.pem

cat intermediaria/certs/intermediaria.cert.pem raiz/certs/raiz.cert.pem \
  > intermediaria/certs/ca-chain.cert.pem

titulo "Verificação"
openssl x509 -in intermediaria/certs/intermediaria.cert.pem -noout -text \
  | grep -A1 -E "Basic Constraints|Key Usage|CRL Distribution|Not (Before|After)|Public-Key|Signature Algorithm" | head -20
openssl verify -CAfile raiz/certs/raiz.cert.pem intermediaria/certs/intermediaria.cert.pem
