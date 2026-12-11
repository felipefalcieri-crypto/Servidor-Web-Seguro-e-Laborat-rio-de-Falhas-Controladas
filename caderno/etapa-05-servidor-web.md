# Etapa 5 — Servidor web (Nginx, TLS 1.3, mTLS)

- **Data / hora início:** 2026-12-11
- **Autor(es):** Felipe Macedo
- **Máquina:** Felipe — Windows 11 + WSL 2 (Ubuntu), Docker Desktop; navegador Chrome no Windows
- **Ficha:** 07 — loja.mercado-cedro.lab

## Hipótese (escrita ANTES de executar)

`s_client` negociará TLSv1.3 com `Server Temp Key: ECDH, prime256v1`; `-tls1_2` e a suíte ChaCha20 serão recusados; `testssl.sh` listará só `TLS_AES_128_GCM_SHA256` e `TLS_AES_256_GCM_SHA384`. `/admin` dará 403 sem certificado e 200 com o do admin. Um cliente que oferece só X25519 falhará; o navegador (que oferece X25519 primeiro) funcionará via HelloRetryRequest.

## Comandos executados

```bash
servidor/instalar-certs.sh && servidor/gerar-segredos.sh
cd servidor && docker compose up -d --build && docker compose ps && cd ..
RAIZ=ca/raiz/certs/raiz.cert.pem; D=loja.mercado-cedro.lab
echo | openssl s_client -connect $D:443 -servername $D -CAfile $RAIZ -verify_hostname $D 2>&1 | grep -E "Protocol|Cipher is|Temp Key|Peer signature|Verify return"
echo | openssl s_client -connect $D:443 -tls1_2 2>&1 | grep -E "alert|error" | head -1
echo | openssl s_client -connect $D:443 -groups X25519 2>&1 | grep -E "alert|error" | head -1
echo | openssl s_client -connect $D:443 -ciphersuites TLS_CHACHA20_POLY1305_SHA256 2>&1 | grep -E "alert|error" | head -1
for c in TLS_AES_128_GCM_SHA256 TLS_AES_256_GCM_SHA384; do echo | openssl s_client -connect $D:443 -ciphersuites $c -CAfile $RAIZ 2>&1 | grep "Cipher is"; done
curl -sI --cacert $RAIZ https://$D/ | grep -i strict
curl -sI http://$D/ | grep -i location
curl -sI http://$D/crl/intermediaria.crl | head -3
curl -s -o /dev/null -w "%{http_code}\n" --cacert $RAIZ https://$D/admin
curl -s --cacert $RAIZ --cert cliente/admin/admin.cert.pem --key cliente/admin/admin.curl.key.pem https://$D/admin | grep -o "Certificado:.*</code>"
for h in pagamentos cdn; do curl -s -o /dev/null -w "$h: %{http_code}\n" --cacert $RAIZ https://$h.mercado-cedro.lab/; done
falhas/testssl.sh/testssl.sh --add-ca $RAIZ -p -E -f -S $D:443 | tee falhas/saida/testssl-etapa5.txt
openssl x509 -in ca/raiz/certs/raiz.cert.pem -noout -fingerprint -sha256
```

## Evidência

### Contêineres

```
NAME               IMAGE               SERVICE   STATUS          PORTS
servidor-app-1     servidor-app        app       Up 40 seconds   5000/tcp
servidor-nginx-1   nginx:1.27-alpine   nginx     Up 40 seconds   0.0.0.0:80->80/tcp, 0.0.0.0:443->443/tcp
```

### TLS com openssl s_client

```
--- conexão normal
Peer signature type: rsa_pss_rsae_sha256
Peer Temp Key: ECDH, prime256v1, 256 bits
New, TLSv1.3, Cipher is TLS_AES_256_GCM_SHA384
Protocol: TLSv1.3
Verify return code: 0 (ok)
--- TLS 1.2 (deve recusar)
error:0A00042E:SSL routines:ssl3_read_bytes:tlsv1 alert protocol version: SSL alert number 70
--- só X25519 (deve recusar)
error:0A000410:SSL routines:ssl3_read_bytes:ssl/tls alert handshake failure: SSL alert number 40
--- ChaCha20 (deve recusar)
error:0A000410:SSL routines:ssl3_read_bytes:ssl/tls alert handshake failure: SSL alert number 40
--- suítes da ficha
New, TLSv1.3, Cipher is TLS_AES_128_GCM_SHA256
New, TLSv1.3, Cipher is TLS_AES_256_GCM_SHA384
```

### HTTP, CRL e