#!/usr/bin/env bash
# Etapa 4.3: emite um certificado de cliente descartável, revoga e prova que a CRL o lista.
source "$(dirname "$0")/lib.sh"
pedir_senha INT_PASS "chave INTERMEDIÁRIA"

OUT=emitidos/descartavel; mkdir -p "$OUT"
openssl genpkey -quiet -algorithm RSA -pkeyopt rsa_keygen_bits:"$RSA_BITS" -out "$OUT/descartavel.key.pem"
openssl req -new -key "$OUT/descartavel.key.pem" -subj "/O=Mercado Cedro LAB/CN=descartavel" -out "$OUT/descartavel.csr.pem"
"$CA_DIR/04-assinar-cliente.sh" "$CA_DIR/$OUT/descartavel.csr.pem" descartavel

titulo "Antes de revogar"
openssl verify -crl_check_all -CAfile raiz/certs/raiz.cert.pem \
  -untrusted intermediaria/certs/intermediaria.cert.pem \
  -CRLfile publicar/crl-chain.pem "$OUT/descartavel.cert.pem" || true

"$CA_DIR/06-revogar.sh" "$CA_DIR/$OUT/descartavel.cert.pem" cessationOfOperation

titulo "Depois de revogar"
openssl crl -in intermediaria/crl/intermediaria.crl.pem -noout -text | sed -n '/Revoked/,$p'
openssl verify -crl_check_all -CAfile raiz/certs/raiz.cert.pem \
  -untrusted intermediaria/certs/intermediaria.cert.pem \
  -CRLfile publicar/crl-chain.pem "$OUT/descartavel.cert.pem" || true
