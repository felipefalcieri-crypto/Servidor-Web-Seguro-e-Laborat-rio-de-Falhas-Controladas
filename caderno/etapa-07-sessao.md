# Etapa 7 — Sessão (cookie + token HMAC)

- **Data / hora início:** AAAA-MM-DD hh:mm
- **Autor(es):**
- **Máquina:** (hostname / SO)
- **Ficha:** 07 — loja.mercado-cedro.lab

## Hipótese (escrita ANTES de executar)

O cookie `sessao` aparecerá no navegador com Secure, HttpOnly, SameSite=Strict e Max-Age=1800. Alterar qualquer byte do corpo do token (ex.: trocar o usuário) fará `/api/eu` responder 401, porque a assinatura HMAC-SHA-256 deixa de bater (comparada com `hmac.compare_digest`).

## Comandos executados

```bash
TOK=$(curl -s --cacert $RAIZ -D - -o /dev/null https://$D/login -d usuario=ana -d senha=... | grep -o 'sessao=[^;]*' | cut -d= -f2)
curl --cacert $RAIZ -b "sessao=$TOK" https://$D/api/eu
FORJ=$(python3 falhas/f7_token.py "$TOK" | tail -1)
curl --cacert $RAIZ -b "sessao=$FORJ" https://$D/api/eu
# navegador: DevTools > Application/Armazenamento > Cookies
```

## Evidência

> Cole a saída relevante ou a captura de tela. Mascare senhas e chaves privadas (ex.: `INT_PASS=****`).

```
(saída)
```

## Conclusão

- A hipótese se confirmou? ( ) sim ( ) parcialmente ( ) não
- Por quê:
