#!/usr/bin/env bash
# FALHA 3 — certificado de cliente revogado.
# Revoga o certificado do administrador, gera nova CRL, publica, recarrega o Nginx
# e mede o tempo entre a revogação e a primeira recusa em /admin.
# Uso: ./f3-cliente-revogado.sh [nome]   (padrão: admin)
#      SEM_RELOAD=1 ./f3-cliente-revogado.sh   → mostra que sem recarregar o Nginx nada muda
source "$(dirname "$0")/comum.sh"
NOME="${1:-admin}"
CERT="$REPO_DIR/cliente/$NOME/$NOME.cert.pem"
KEY="$REPO_DIR/cliente/$NOME/$NOME.curl.key.pem"
pedir_senha INT_PASS "chave INTERMEDIÁRIA"

acessa() { curl -s -o /dev/null -w "%{http_code}" --cacert "$RAIZ" --cert "$CERT" --key "$KEY" "$URL/admin" || true; }
agora() { date +%s.%N 2>/dev/null | sed 's/N$/0/'; }

titulo "Antes: /admin com o certificado de $NOME"
echo "HTTP $(acessa)"

T0=$(agora); date '+T0 (início da revogação): %F %T'
"$CA/06-revogar.sh" "$CERT" affiliationChanged >/dev/null
cp "$CA/publicar/crl-chain.pem" "$CA/publicar/raiz.crl" "$CA/publicar/intermediaria.crl" "$REPO_DIR/servidor/crl/"
T1=$(agora); echo "CRL gerada e publicada em $(echo "$T1 - $T0" | bc) s"
echo "Ainda aceito antes do reload? HTTP $(acessa)"

if [ "${SEM_RELOAD:-0}" != "1" ]; then
  $RECARREGAR
  T2=$(agora); echo "Nginx recarregado em $(echo "$T2 - $T0" | bc) s"
fi

for i in $(seq 1 60); do
  C=$(acessa)
  if [ "$C" != "200" ]; then
    T3=$(agora)
    echo "Primeira recusa: HTTP $C após $(echo "$T3 - $T0" | bc) s desde a revogação (tentativa $i)"
    break
  fi
  sleep 1
done
[ "${C:-200}" = "200" ] && echo "Ainda aceito após 60 s (o Nginx só relê a CRL no reload)."

titulo "Evidências"
openssl crl -in "$CA/intermediaria/crl/intermediaria.crl.pem" -noout -text | sed -n '/Revoked Certificates/,/Signature Algorithm/p' | head -8
openssl verify -crl_check_all -CAfile "$RAIZ" -untrusted "$INT_CERT" -CRLfile "$CA/publicar/crl-chain.pem" "$CERT" 2>&1 | grep -E "error|OK" | head -2 || true
echo "Log do Nginx (Docker): docker compose logs nginx | grep -i revoked"
cat <<EOF

Correção: emitir um certificado novo para o administrador (nova chave), por exemplo:
  cliente/01-gerar-chave-csr.sh admin2 && ca/04-assinar-cliente.sh cliente/admin2/admin2.csr.pem admin2 && cliente/02-exportar-p12.sh admin2
EOF
