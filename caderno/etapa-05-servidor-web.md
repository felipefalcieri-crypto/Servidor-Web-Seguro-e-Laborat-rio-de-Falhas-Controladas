# Etapa 5 — Servidor web (Nginx, TLS 1.3, mTLS)

- **Data / hora início:** AAAA-MM-DD hh:mm
- **Autor(es):**
- **Máquina:** (hostname / SO)
- **Ficha:** 07 — loja.mercado-cedro.lab

## Hipótese (escrita ANTES de executar)

`s_client` negociará TLSv1.3 com `Server Temp Key: ECDH, prime256v1`; `-tls1_2` e a suíte ChaCha20 serão recusados; `testssl.sh` listará só TLS_AES_128_GCM_SHA256 e TLS_AES_256_GCM_SHA384. `/admin` dará 403 sem certificado e 200 com o do admin. Um cliente que oferece só X25519 falhará; o navegador (X25519 primeiro) funcionará via HelloRetryRequest.

## Comandos executados

```bash
servidor/instalar-certs.sh && servidor/gerar-segredos.sh
cd servidor && docker compose up -d --build && cd ..
RAIZ=ca/raiz/certs/raiz.cert.pem; D=loja.mercado-cedro.lab
echo | openssl s_client -connect $D:443 -servername $D -CAfile $RAIZ -verify_hostname $D | grep -E 'Protocol|Cipher|Temp Key|Verify'
echo | openssl s_client -connect $D:443 -tls1_2
echo | openssl s_client -connect $D:443 -groups X25519
echo | openssl s_client -connect $D:443 -ciphersuites TLS_CHACHA20_POLY1305_SHA256
falhas/testssl.sh/testssl.sh --add-ca $RAIZ -p -E -f -S $D:443
curl --cacert $RAIZ -I https://$D/ | grep -i strict
curl --cacert $RAIZ -o /dev/null -w '%{http_code}\n' https://$D/admin
curl --cacert $RAIZ --cert cliente/admin/admin.cert.pem --key cliente/admin/admin.curl.key.pem https://$D/admin
```

## Evidência

> Cole a saída relevante ou a captura de tela. Mascare senhas e chaves privadas (ex.: `INT_PASS=****`).

```
(saída)
```

## Conclusão

- A hipótese se confirmou? ( ) sim ( ) parcialmente ( ) não
- Por quê:
