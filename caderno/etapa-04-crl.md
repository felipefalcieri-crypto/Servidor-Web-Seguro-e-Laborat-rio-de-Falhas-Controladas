# Etapa 4 — CRL

- **Data / hora início:** AAAA-MM-DD hh:mm
- **Autor(es):**
- **Máquina:** (hostname / SO)
- **Ficha:** 07 — loja.mercado-cedro.lab

## Hipótese (escrita ANTES de executar)

Depois de revogar o certificado descartável, `openssl crl -text` listará o serial dele e `openssl verify -crl_check_all` passará a responder `certificate revoked`.

## Comandos executados

```bash
ca/05-gerar-crl.sh
ca/07-teste-descartavel.sh
openssl crl -in ca/intermediaria/crl/intermediaria.crl.pem -noout -text
curl -sI http://loja.mercado-cedro.lab/crl/intermediaria.crl   # depois da etapa 5
```

## Evidência

> Cole a saída relevante ou a captura de tela. Mascare senhas e chaves privadas (ex.: `INT_PASS=****`).

```
(saída)
```

## Conclusão

- A hipótese se confirmou? ( ) sim ( ) parcialmente ( ) não
- Por quê:
