# Falha 3 — Certificado de cliente revogado

- **Data / hora início:** AAAA-MM-DD hh:mm
- **Autor(es):**
- **Máquina:** (hostname / SO)
- **Ficha:** 07 — loja.mercado-cedro.lab

## Hipótese (escrita ANTES de executar)

Gerar e publicar a CRL não basta: o Nginx só relê `ssl_crl` no reload, então o admin continuará entrando até o reload. Depois do reload, a primeira requisição será recusada (HTTP 400, "The SSL certificate error", porque a verificação falha no handshake). Tempo esperado entre revogar e rejeitar: ~1–2 s com reload imediato.

## Comandos executados

```bash
SEM_RELOAD=1 falhas/f3-cliente-revogado.sh admin   # opcional: mostra que sem reload nada muda (depois restaure o admin)
falhas/f3-cliente-revogado.sh admin
docker compose -f servidor/docker-compose.yml logs nginx | grep -i revoked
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
cliente/01-gerar-chave-csr.sh admin2
ca/04-assinar-cliente.sh cliente/admin2/admin2.csr.pem admin2
cliente/02-exportar-p12.sh admin2
curl --cacert $RAIZ --cert cliente/admin2/admin2.cert.pem --key cliente/admin2/admin2.curl.key.pem https://$D/admin
```

## Reteste

```
(saída mostrando que voltou ao comportamento seguro)
```
