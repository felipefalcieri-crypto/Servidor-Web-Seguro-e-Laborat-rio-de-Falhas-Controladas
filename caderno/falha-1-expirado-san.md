# Falha 1 — Certificado expirado e SAN errado

- **Data / hora início:** 2026-12-11
- **Autor(es):** Felipe Macedo
- **Máquina:** Felipe — Windows 11 + WSL 2 (Ubuntu), Docker Desktop; Chrome no Windows
- **Ficha:** 07 — loja.mercado-cedro.lab
- **Branch:** `falhas`

## Hipótese (escrita ANTES de executar)

Expirado: curl → `certificate has expired`; s_client → `verify error:num=10`; navegador → `ERR_CERT_DATE_INVALID`. SAN errado: mesmo com CN=loja.mercado-cedro.lab, os clientes vão ignorar o CN e acusar *hostname mismatch* (curl: `no alternative certificate subject name matches`; s_client: `num=62`; navegador: `ERR_CERT_COMMON_NAME_INVALID`).

## Comandos executados

```bash
git switch -c falhas
falhas/f1-expirado-san.sh
cd servidor
TLS_DIR=../falhas/saida/f1-expirado/tls docker compose up -d --force-recreate nginx
../falhas/testar-clientes.sh 2>&1 | tee ../falhas/saida/f1-expirado/clientes.txt
TLS_DIR=../falhas/saida/f1-san-errado/tls docker compose up -d --force-recreate nginx
../falhas/testar-clientes.sh 2>&1 | tee ../falhas/saida/f1-san-errado/clientes.txt
# navegador: aba anônima nova para cada caso → "Avançadas"
```

## Evidência

### Certificados gerados

```
==== 1a) Certificado expirado (20261111171554Z → 20261210171554Z) ====
Certificate is to be certified until Dec 10 17:15:54 2026 GMT (-1 days)
error 10 at 0 depth lookup: certificate has expired
notBefore=Nov 11 17:15:54 2026 GMT
notAfter=Dec 10 17:15:54 2026 GMT

==== 1b) Certificado com SAN errado ====
Certificate is to be certified until Feb  9 17:15:54 2027 GMT (60 days)
subject=C=BR, O=Mercado Cedro LAB, CN=loja.mercado-cedro.lab
X509v3 Subject Alternative Name:
    DNS:outro.mercado-cedro.lab
```

### 1a — Expirado

```
==== curl (OpenSSL, verificação padrão) ====
curl: (60) SSL certificate OpenSSL verify result: certificate has expired (10)
HTTP 000

==== openssl s_client (verifica nome e encerra no erro) ====
depth=2 C=BR, O=Mercado Cedro LAB, OU=Seguranca de Dados - Ficha 07, CN=Mercado Cedro Raiz LAB
depth=1 C=BR, O=Mercado Cedro LAB, OU=Seguranca de Dados - Ficha 07, CN=Mercado Cedro Intermediaria LAB
depth=0 C=BR, O=Mercado Cedro LAB, CN=loja.mercado-cedro.lab
verify error:num=10:certificate has expired
Verify return code: 10 (certificate has expired)

==== openssl s_client -x509_strict ====
verify error:num=10:certificate has expired
Verify return code: 10 (certificate has expired)

==== Python 3.14.4 (ssl.create_default_context; 3.13+ usa VERIFY_X509_STRICT) ====
flags estritas: True
RECUSADO: certificate has expired
```

Chrome: **`NET::ERR_CERT_DATE_INVALID`**, "O certificado de segurança dele expirou… O relógio do seu computador está definido para sexta-feira, 11 de dezembro de 2026."

*(inserir print)*

### 1b — SAN errado

```
==== curl (OpenSSL, verificação padrão) ====
curl: (60) SSL: no alternative certificate subject name matches target hostname 'loja.mercado-cedro.lab'
HTTP 000

==== openssl s_client (verifica nome e encerra no erro) ====
depth=0 C=BR, O=Mercado Cedro LAB, CN=loja.mercado-cedro.lab
verify error:num=62:hostname mismatch
Verify return code: 62 (hostname mismatch)

==== openssl s_client -x509_strict ====
verify error:num=62:hostname mismatch
Verify return code: 62 (hostname mismatch)

==== Python 3.14.4 ====
flags estritas: True
RECUSADO: Hostname mismatch, certificate is not valid for 'loja.mercado-cedro.lab'.
```

Chrome: **`NET::ERR_CERT_COMMON_NAME_INVALID`**, "O certificado de segurança é de **outro.mercado-cedro.lab**."

*(inserir print)*

### Resumo

| Cliente | Expirado | SAN errado |
|---|---|---|
| curl | recusa — `certificate has expired (10)` | recusa — `no alternative certificate subject name matches` |
| openssl s_client | recusa — `num=10` | recusa — `num=62 hostname mismatch` |
| openssl -x509_strict | recusa — `num=10` | recusa — `num=62` |
| Python 3.14 (strict) | recusa — `certificate has expired` | recusa — `Hostname mismatch` |
| Chrome | `NET::ERR_CERT_DATE_INVALID` | `NET::ERR_CERT_COMMON_NAME_INVALID` |

## Conclusão

- A hipótese se confirmou? (x) sim ( ) parcialmente ( ) não
- Por quê: todos os clientes recusaram os dois certificados, mesmo sendo emitidos pela CA confiável. Validade e nome são verificados independentemente da assinatura: uma cadeia correta não basta. No caso do SAN errado, o CN continuava `loja.mercado-cedro.lab` e mesmo assim todos os clientes recusaram, o que confirma que, quando o certificado tem a extensão SAN, o CN é ignorado na verificação do nome (RFC 6125; requisito dos navegadores desde 2017).
- Observações:
  - Na aba anônima, o Chrome ofereceu "Ir para loja.mercado-cedro.lab (não seguro)". A aba anônima não tinha recebido o cabeçalho HSTS do site; numa aba que já recebeu o HSTS, o navegador não permite ignorar o erro de certificado.
  - Os certificados com defeito ficaram registrados no índice da intermediária (`ca/intermediaria/index.txt`), como qualquer emissão real.

## Correção

```bash
cd servidor
docker compose up -d --force-recreate nginx      # volta a montar ./tls (certificado correto)
../falhas/testar-clientes.sh 2>&1 | tee ../falhas/saida/f1-correcao.txt
```

## Reteste

```
==== curl (OpenSSL, verificação padrão) ====
HTTP 200

==== openssl s_client (verifica nome e encerra no erro) ====
depth=2 C=BR, O=Mercado Cedro LAB, OU=Seguranca de Dados - Ficha 07, CN=Mercado Cedro Raiz LAB
depth=1 C=BR, O=Mercado Cedro LAB, OU=Seguranca de Dados - Ficha 07, CN=Mercado Cedro Intermediaria LAB
depth=0 C=BR, O=Mercado Cedro LAB, CN=loja.mercado-cedro.lab
Verify return code: 0 (ok)

==== openssl s_client -x509_strict ====
Verify return code: 0 (ok)

==== Python 3.14.4 ====
flags estritas: True
ACEITO: TLSv1.3 TLS_AES_256_GCM_SHA384
```

Chrome (aba anônima nova): página carregada sem aviso. *(inserir print)*