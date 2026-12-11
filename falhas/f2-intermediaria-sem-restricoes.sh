#!/usr/bin/env bash
# FALHA 2 — intermediária sem pathLen e sem keyUsage.
#  a) A raiz assina uma "intermediária ruim" (só CA:TRUE, sem keyUsage, sem pathlen).
#  b) Ela emite o certificado do servidor → clientes diferentes reagem de formas diferentes.
#  c) Ela também consegue criar uma sub-CA que emite certificados aceitos (o que pathlen:0 impede).
source "$(dirname "$0")/comum.sh"
pedir_senha ROOT_PASS "chave RAIZ"
pedir_senha INT_PASS "chave INTERMEDIÁRIA"
D="$SAIDA/f2"; mkdir -p "$D"; cd "$CA"

titulo "a) Intermediária ruim assinada pela raiz (registrada no índice da raiz)"
openssl genpkey -quiet -algorithm RSA -pkeyopt rsa_keygen_bits:"$RSA_BITS" -out "$D/int-ruim.key.pem"
openssl req -new -key "$D/int-ruim.key.pem" -subj "/O=Mercado Cedro LAB/CN=Intermediaria RUIM (falha 2)" -out "$D/int-ruim.csr.pem"
openssl ca -config openssl-raiz.cnf -batch -notext -extensions v3_intermediaria_ruim \
  -days 365 -passin env:ROOT_PASS -in "$D/int-ruim.csr.pem" -out "$D/int-ruim.cert.pem" 2>/dev/null
openssl x509 -in "$D/int-ruim.cert.pem" -noout -text | grep -A2 -E "X509v3 (Basic|Key Usage)" || true
echo "(note a ausência de Key Usage e de pathlen)"

titulo "b) Servidor emitido pela intermediária ruim"
openssl genpkey -quiet -algorithm RSA -pkeyopt rsa_keygen_bits:"$RSA_BITS" -out "$D/srv-ruim.key.pem"
openssl req -new -key "$D/srv-ruim.key.pem" -subj "/O=Mercado Cedro LAB/CN=$DOMINIO" -out "$D/srv-ruim.csr.pem"
openssl x509 -req -in "$D/srv-ruim.csr.pem" -CA "$D/int-ruim.cert.pem" -CAkey "$D/int-ruim.key.pem" \
  -set_serial "0x$(openssl rand -hex 16)" -days "$DIAS_SRV" -sha256 \
  -extfile openssl-intermediaria.cnf -extensions v3_servidor -out "$D/srv-ruim.cert.pem" 2>/dev/null
cat "$D/srv-ruim.cert.pem" "$D/int-ruim.cert.pem" > "$D/srv-ruim.chain.pem"
monta_tls "$D/tls" "$D/srv-ruim.chain.pem" "$D/srv-ruim.key.pem"

echo "openssl verify (padrão):"
openssl verify -CAfile "$RAIZ" -untrusted "$D/int-ruim.cert.pem" "$D/srv-ruim.cert.pem" 2>&1 | tail -1 || true
echo "openssl verify -x509_strict:"
openssl verify -x509_strict -CAfile "$RAIZ" -untrusted "$D/int-ruim.cert.pem" "$D/srv-ruim.cert.pem" 2>&1 | grep -E "error|OK" | head -2 || true

titulo "c) A intermediária ruim cria uma sub-CA, que emite um certificado de servidor"
openssl genpkey -quiet -algorithm RSA -pkeyopt rsa_keygen_bits:"$RSA_BITS" -out "$D/subca.key.pem"
openssl req -new -key "$D/subca.key.pem" -subj "/O=Atacante/CN=Sub-CA nao autorizada" -out "$D/subca.csr.pem"
openssl x509 -req -in "$D/subca.csr.pem" -CA "$D/int-ruim.cert.pem" -CAkey "$D/int-ruim.key.pem" \
  -set_serial "0x$(openssl rand -hex 16)" -days 30 -sha256 \
  -extfile openssl-intermediaria.cnf -extensions v3_subca -out "$D/subca.cert.pem" 2>/dev/null
openssl genpkey -quiet -algorithm RSA -pkeyopt rsa_keygen_bits:"$RSA_BITS" -out "$D/folha-subca.key.pem"
openssl req -new -key "$D/folha-subca.key.pem" -subj "/CN=$DOMINIO" -out "$D/folha-subca.csr.pem"
openssl x509 -req -in "$D/folha-subca.csr.pem" -CA "$D/subca.cert.pem" -CAkey "$D/subca.key.pem" \
  -set_serial "0x$(openssl rand -hex 16)" -days 30 -sha256 \
  -extfile openssl-intermediaria.cnf -extensions v3_servidor -out "$D/folha-subca.cert.pem" 2>/dev/null
cat "$D/subca.cert.pem" "$D/int-ruim.cert.pem" > "$D/nao-confiaveis-ruim.pem"
echo "Cadeia raiz → int-ruim → sub-CA → folha:"
openssl verify -CAfile "$RAIZ" -untrusted "$D/nao-confiaveis-ruim.pem" "$D/folha-subca.cert.pem" 2>&1 | tail -1 || true

titulo "c') Mesma tentativa com a intermediária correta (pathlen:0)"
openssl x509 -req -in "$D/subca.csr.pem" -CA "$INT_CERT" -CAkey "$INT_KEY" -passin env:INT_PASS \
  -set_serial "0x$(openssl rand -hex 16)" -days 30 -sha256 \
  -extfile openssl-intermediaria.cnf -extensions v3_subca -out "$D/subca-sob-boa.cert.pem" 2>/dev/null
openssl x509 -req -in "$D/folha-subca.csr.pem" -CA "$D/subca-sob-boa.cert.pem" -CAkey "$D/subca.key.pem" \
  -set_serial "0x$(openssl rand -hex 16)" -days 30 -sha256 \
  -extfile openssl-intermediaria.cnf -extensions v3_servidor -out "$D/folha-subca-boa.cert.pem" 2>/dev/null
cat "$D/subca-sob-boa.cert.pem" "$INT_CERT" > "$D/nao-confiaveis-boa.pem"
openssl verify -CAfile "$RAIZ" -untrusted "$D/nao-confiaveis-boa.pem" "$D/folha-subca-boa.cert.pem" 2>&1 | grep -E "error|OK" | head -2 || true

cat <<EOF

Próximos passos (em servidor/):
  TLS_DIR=$D/tls docker compose up -d --force-recreate nginx && ../falhas/testar-clientes.sh
Correção: revogar a intermediária ruim na CRL da raiz e voltar ao certificado correto:
  ca/06-revogar.sh --raiz $D/int-ruim.cert.pem cACompromise && servidor/instalar-certs.sh
  (em servidor/) docker compose up -d --force-recreate nginx && ../falhas/testar-clientes.sh
EOF
