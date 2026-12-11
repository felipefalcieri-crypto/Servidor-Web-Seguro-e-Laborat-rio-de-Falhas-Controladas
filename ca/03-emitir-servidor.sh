#!/usr/bin/env bash
# Etapa 3.1 e 3.3: chave + CSR do servidor com os SANs da ficha, assinada pela intermediária.
# Uso: ./03-emitir-servidor.sh [nome]   (padrão: servidor)
# Variáveis opcionais (usadas pelas falhas): SANS, INICIO/FIM (AAAAMMDDhhmmssZ), DIAS_SRV
source "$(dirname "$0")/lib.sh"

NOME="${1:-servidor}"
OUT="emitidos/$NOME"
mkdir -p "$OUT"
pedir_senha INT_PASS "chave INTERMEDIÁRIA"

titulo "Chave RSA $RSA_BITS do servidor (sem senha: o Nginx precisa lê-la)"
openssl genpkey -quiet -algorithm RSA -pkeyopt rsa_keygen_bits:"$RSA_BITS" -out "$OUT/$NOME.key.pem"
chmod 600 "$OUT/$NOME.key.pem"

titulo "CSR com SANs: $SANS"
openssl req -new -sha256 -key "$OUT/$NOME.key.pem" \
  -subj "/C=BR/O=Mercado Cedro LAB/CN=$DOMINIO" \
  -addext "subjectAltName=$SANS" \
  -out "$OUT/$NOME.csr.pem"

DATAS=(-days "$DIAS_SRV")
if [ -n "${INICIO:-}" ] && [ -n "${FIM:-}" ]; then DATAS=(-startdate "$INICIO" -enddate "$FIM"); fi

titulo "Intermediária assina (serverAuth)"
openssl ca -config openssl-intermediaria.cnf -batch -notext -md sha256 \
  -extensions v3_servidor "${DATAS[@]}" -passin env:INT_PASS \
  -in "$OUT/$NOME.csr.pem" -out "$OUT/$NOME.cert.pem"

# Cadeia que o servidor apresenta: folha + intermediária (a raiz fica no cliente)
cat "$OUT/$NOME.cert.pem" intermediaria/certs/intermediaria.cert.pem > "$OUT/$NOME.chain.pem"

titulo "Verificação"
openssl x509 -in "$OUT/$NOME.cert.pem" -noout -subject -dates -ext subjectAltName,extendedKeyUsage
openssl verify -CAfile raiz/certs/raiz.cert.pem -untrusted intermediaria/certs/intermediaria.cert.pem "$OUT/$NOME.cert.pem" || true
