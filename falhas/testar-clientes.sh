#!/usr/bin/env bash
# Testa o servidor com vários clientes e mostra como cada um reage (falhas 1 e 2).
# Uso: ./testar-clientes.sh [host]   (padrão: domínio da ficha)
source "$(dirname "$0")/comum.sh"
HOST="${1:-$DOMINIO}"

titulo "curl (OpenSSL, verificação padrão)"
curl -sS -o /dev/null -w "HTTP %{http_code}\n" --cacert "$RAIZ" "https://$HOST/" 2>&1 || true

titulo "openssl s_client (verifica nome e encerra no erro)"
echo | openssl s_client -connect "$HOST:443" -servername "$HOST" -CAfile "$RAIZ" \
  -verify_hostname "$HOST" -verify_return_error 2>&1 \
  | grep -E "verify error|Verify return code|alert|depth=" | head -6 || true

titulo "openssl s_client -x509_strict"
echo | openssl s_client -connect "$HOST:443" -servername "$HOST" -CAfile "$RAIZ" \
  -verify_hostname "$HOST" -verify_return_error -x509_strict 2>&1 \
  | grep -E "verify error|Verify return code|alert" | head -3 || true

titulo "Python $(python3 -c 'import sys;print(sys.version.split()[0])') (ssl.create_default_context; 3.13+ usa VERIFY_X509_STRICT)"
python3 - "$HOST" "$RAIZ" <<'EOF' || true
import socket, ssl, sys
host, raiz = sys.argv[1], sys.argv[2]
ctx = ssl.create_default_context(cafile=raiz)
print("flags estritas:", bool(ctx.verify_flags & getattr(ssl.VerifyFlags, "VERIFY_X509_STRICT", 0)))
try:
    with socket.create_connection((host, 443), timeout=5) as s, ctx.wrap_socket(s, server_hostname=host) as t:
        print("ACEITO:", t.version(), t.cipher()[0])
except ssl.SSLCertVerificationError as e:
    print("RECUSADO:", e.verify_message)
except Exception as e:
    print("ERRO:", e)
EOF

if command -v go >/dev/null; then
  titulo "Go (crypto/x509)"
  TMP=$(mktemp -d); cat > "$TMP/main.go" <<'EOF'
package main
import ("crypto/tls";"crypto/x509";"fmt";"os")
func main(){ p:=x509.NewCertPool(); b,_:=os.ReadFile(os.Args[2]); p.AppendCertsFromPEM(b)
 c,err:=tls.Dial("tcp",os.Args[1]+":443",&tls.Config{RootCAs:p,ServerName:os.Args[1]})
 if err!=nil{fmt.Println("RECUSADO:",err);return}; fmt.Println("ACEITO"); c.Close()}
EOF
  (cd "$TMP" && go run main.go "$HOST" "$RAIZ") || true; rm -rf "$TMP"
fi
echo
echo "Navegador: abra https://$HOST/ e anote a mensagem exata (Firefox e Chrome)."
