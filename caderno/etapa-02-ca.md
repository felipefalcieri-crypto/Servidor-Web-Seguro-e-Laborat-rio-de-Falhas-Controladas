# Etapa 2 — CA raiz e intermediária

- **Data / hora início:** AAAA-MM-DD hh:mm
- **Autor(es):**
- **Máquina:** (hostname / SO)
- **Ficha:** 07 — loja.mercado-cedro.lab

## Hipótese (escrita ANTES de executar)

A raiz terá CA:TRUE e keyUsage keyCertSign+cRLSign; a intermediária terá pathlen:0. `openssl verify` aceitará a intermediária contra a raiz. Ambas usarão RSA 3072 e sha256WithRSAEncryption.

## Comandos executados

```bash
ca/01-criar-raiz.sh
ca/02-criar-intermediaria.sh
openssl x509 -in ca/raiz/certs/raiz.cert.pem -noout -text
openssl x509 -in ca/intermediaria/certs/intermediaria.cert.pem -noout -text
openssl verify -CAfile ca/raiz/certs/raiz.cert.pem ca/intermediaria/certs/intermediaria.cert.pem
# mover ca/raiz/private/ para mídia externa
```

## Evidência

> Cole a saída relevante ou a captura de tela. Mascare senhas e chaves privadas (ex.: `INT_PASS=****`).

```
(saída)
```

## Conclusão

- A hipótese se confirmou? ( ) sim ( ) parcialmente ( ) não
- Por quê:
