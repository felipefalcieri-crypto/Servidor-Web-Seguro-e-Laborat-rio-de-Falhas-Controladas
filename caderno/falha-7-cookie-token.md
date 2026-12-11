# Falha 7 — Cookie e token desprotegidos

- **Data / hora início:** AAAA-MM-DD hh:mm
- **Autor(es):**
- **Máquina:** (hostname / SO)
- **Ficha:** 07 — loja.mercado-cedro.lab

## Hipótese (escrita ANTES de executar)

Servindo por HTTP e sem Secure, o cookie `sessao` aparecerá em claro no Wireshark/tcpdump; sem HttpOnly, `document.cookie` o mostrará. Sem HMAC, um token com usuário trocado para `admin` e expiração estendida será aceito (HTTP 200); com HMAC, o mesmo token adulterado será recusado (HTTP 401). Atenção: se o navegador já recebeu HSTS, ele se recusará a abrir o site por HTTP — usar curl ou limpar o HSTS.

## Comandos executados

```bash
cd servidor && FALHA_COOKIE_INSEGURO=1 FALHA_TOKEN_SEM_HMAC=1 NGINX_CONF=../falhas/nginx-falha7.conf docker compose up -d --force-recreate && cd ..
sudo tcpdump -i any -A -s0 'tcp port 80' | grep -i -E 'cookie|set-cookie'   # outro terminal (ou Wireshark: http.cookie || http.set_cookie)
falhas/f7-cookie-token.sh falha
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
cd servidor && docker compose up -d --force-recreate && cd ..
falhas/f7-cookie-token.sh correto
```

## Reteste

```
(saída mostrando que voltou ao comportamento seguro)
```
