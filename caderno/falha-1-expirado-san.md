# Falha 1 — Certificado expirado e SAN errado

- **Data / hora início:** AAAA-MM-DD hh:mm
- **Autor(es):**
- **Máquina:** (hostname / SO)
- **Ficha:** 07 — loja.mercado-cedro.lab

## Hipótese (escrita ANTES de executar)

Expirado: curl → `certificate has expired`; s_client → `verify error:num=10`; navegador → ERR_CERT_DATE_INVALID / SEC_ERROR_EXPIRED_CERTIFICATE. SAN errado: mesmo com CN=loja.mercado-cedro.lab, os clientes vão ignorar o CN e acusar *hostname mismatch* (curl: `no alternative certificate subject name matches`; s_client: `num=62`; navegador: ERR_CERT_COMMON_NAME_INVALID / SSL_ERROR_BAD_CERT_DOMAIN).

## Comandos executados

```bash
falhas/f1-expirado-san.sh
cd servidor
TLS_DIR=../falhas/saida/f1-expirado/tls docker compose up -d --force-recreate nginx && ../falhas/testar-clientes.sh
TLS_DIR=../falhas/saida/f1-san-errado/tls docker compose up -d --force-recreate nginx && ../falhas/testar-clientes.sh
```

## Evidência

> Cole a saída relevante ou a captura de tela. Mascare senhas e chaves privadas (ex.: `INT_PASS=****`).

```
(saída)
```

## Conclusão

- A hipótese se confirmou? ( ) sim ( ) parcialmente ( ) não
- Por quê:

## Correção

```bash
cd servidor && docker compose up -d --force-recreate nginx && ../falhas/testar-clientes.sh
```

## Reteste

```
(saída mostrando que voltou ao comportamento seguro)
```
