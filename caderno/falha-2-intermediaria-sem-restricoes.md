# Falha 2 — Intermediária sem pathLen e keyUsage

- **Data / hora início:** AAAA-MM-DD hh:mm
- **Autor(es):**
- **Máquina:** (hostname / SO)
- **Ficha:** 07 — loja.mercado-cedro.lab

## Hipótese (escrita ANTES de executar)

Clientes com verificação padrão (curl, openssl s_client, Go) vão aceitar a cadeia, porque keyUsage ausente significa "sem restrição". Clientes estritos (Python 3.13 com VERIFY_X509_STRICT, `openssl -x509_strict`) vão recusar. Sem pathlen, a intermediária ruim consegue criar uma sub-CA cujos certificados são aceitos; com a intermediária correta (pathlen:0) a mesma cadeia falha com `path length constraint exceeded`.

## Comandos executados

```bash
falhas/f2-intermediaria-sem-restricoes.sh
cd servidor && TLS_DIR=../falhas/saida/f2/tls docker compose up -d --force-recreate nginx && ../falhas/testar-clientes.sh
# + navegador (Firefox e Chrome): anotar se aceita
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
ca/06-revogar.sh --raiz falhas/saida/f2/int-ruim.cert.pem cACompromise
servidor/instalar-certs.sh
cd servidor && docker compose up -d --force-recreate nginx && ../falhas/testar-clientes.sh
```

## Reteste

```
(saída mostrando que voltou ao comportamento seguro)
```
