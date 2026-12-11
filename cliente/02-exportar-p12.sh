#!/usr/bin/env bash
# Etapa 3.2 (lado do ADMINISTRADOR): junta chave + certificado + cadeia em PKCS#12 com senha,
# para importar no navegador. Também gera um PEM sem senha para o curl dos testes (falha 3).
# Uso: ./02-exportar-p12.sh [nome]
set -euo pipefail
cd "$(dirname "$0")"
NOME="${1:-admin}"
CERT="../ca/emitidos/$NOME/$NOME.cert.pem"
CADEIA="../ca/intermediaria/certs/ca-chain.cert.pem"
cp "$CERT" "$NOME/$NOME.cert.pem"

if [ -z "${CLI_PASS:-}" ]; then read -r -s -p "Senha da chave do cliente: " CLI_PASS; echo; fi
if [ -z "${P12_PASS:-}" ]; then read -r -s -p "Senha do arquivo .p12: " P12_PASS; echo; fi
export CLI_PASS P12_PASS

# OpenSSL 3 usa AES-256 + PBKDF2 por padrão. Se um sistema antigo recusar, acrescente -legacy.
openssl pkcs12 -export -name "Admin Mercado Cedro (Ficha 07)" \
  -inkey "$NOME/$NOME.key.pem" -passin env:CLI_PASS \
  -in "$NOME/$NOME.cert.pem" -certfile "$CADEIA" \
  -passout env:P12_PASS -out "$NOME/$NOME.p12"

# Cópia sem senha só para os testes automatizados com curl; apague ao final do projeto.
openssl pkey -in "$NOME/$NOME.key.pem" -passin env:CLI_PASS -out "$NOME/$NOME.curl.key.pem"
chmod 600 "$NOME/$NOME.curl.key.pem"

openssl pkcs12 -in "$NOME/$NOME.p12" -passin env:P12_PASS -noout -info 2>&1 | head -5
echo "Importe $NOME/$NOME.p12 no navegador (Certificados > Seus certificados)."
