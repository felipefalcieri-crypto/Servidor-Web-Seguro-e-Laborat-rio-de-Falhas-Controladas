# Falha 4 — TLS antigo e suítes CBC

- **Data / hora início:** AAAA-MM-DD hh:mm
- **Autor(es):**
- **Máquina:** (hostname / SO)
- **Ficha:** 07 — loja.mercado-cedro.lab

## Hipótese (escrita ANTES de executar)

Com a config da falha, testssl.sh vai listar TLS 1.0, 1.1 e 1.2 como oferecidos e suítes CBC (ECDHE-RSA-AES128-SHA etc.), marcando 1.0/1.1 como obsoletos. Como o certificado é RSA, só as suítes `*-RSA-*` funcionam (as ECDSA não). Depois da correção, tudo abaixo de 1.3 volta a ser recusado com `alert protocol version`.

## Comandos executados

```bash
falhas/f4-tls-antigo.sh antes
cd servidor && NGINX_CONF=../falhas/nginx-falha4.conf docker compose up -d --force-recreate nginx && cd ..
falhas/f4-tls-antigo.sh falha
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
cd servidor && docker compose up -d --force-recreate nginx && cd ..
falhas/f4-tls-antigo.sh depois
```

## Reteste

```
(saída mostrando que voltou ao comportamento seguro)
```
