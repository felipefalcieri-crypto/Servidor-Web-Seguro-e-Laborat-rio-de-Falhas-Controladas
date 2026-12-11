# Falha 7 — Cookie e token desprotegidos

- **Data / hora início:** 2026-12-11
- **Autor(es):** Felipe Macedo
- **Máquina:** Felipe — Windows 11 + WSL 2 (Ubuntu), Docker Desktop
- **Ficha:** 07 — loja.mercado-cedro.lab
- **Branch:** `falhas`

## Hipótese (escrita ANTES de executar)

Servindo por HTTP e sem Secure, o cookie `sessao` aparecerá em claro no Wireshark/tcpdump; sem HttpOnly, `document.cookie` o mostrará. Sem HMAC, um token com usuário trocado para `admin` e expiração estendida será aceito (HTTP 200); com HMAC, o mesmo token adulterado será recusado (HTTP 401). Atenção: se o navegador já recebeu HSTS, ele se recusará a abrir o site por HTTP — usar curl ou limpar o HSTS.

## Comandos executados

```bash
cd servidor
FALHA_COOKIE_INSEGURO=1 FALHA_TOKEN_SEM_HMAC=1 NGINX_CONF=../falhas/nginx-falha7.conf docker compose up -d --force-recreate
cd ..
# terminal 2 (captura):
sudo tcpdump -l -i any -A -s0 'tcp port 80' 2>/dev/null | grep -i "cookie:"
# terminal 1:
falhas/f7-cookie-token.sh falha
```

O modo de falha liga três problemas ao mesmo tempo:
- `nginx-falha7.conf`: porta 80 serve a aplicação em HTTP puro (sem redirecionar, sem HSTS);
- `FALHA_COOKIE_INSEGURO=1`: cookie sem `Secure` e sem `HttpOnly`;
- `FALHA_TOKEN_SEM_HMAC=1`: token emitido e aceito sem assinatura.

## Evidência

### Captura de rede (tcpdump na porta 80)

```
Set-Cookie: sessao=eyJ1IjoiZjd1c3VhcmlvIiwiZXhwIjoxNzk3MDE1Mjk3fQ.-; Expires=Fri, 11 Dec 2026 18:54:57 GMT; Max-Age=1800; Path=/; SameSite=Strict
Cookie: sessao=eyJ1IjoiZjd1c3VhcmlvIiwiZXhwIjoxNzk3MDE1Mjk3fQ.-
Cookie: sessao=eyJ1IjoiYWRtaW4iLCJleHAiOjE3OTcwOTk4OTh9.-
```

*(inserir print dos dois terminais lado a lado)*

### Saída do script

```
==== Login em http://loja.mercado-cedro.lab — cabeçalho Set-Cookie ====
Set-Cookie: sessao=eyJ1IjoiZjd1c3VhcmlvIiwiZXhwIjoxNzk3MDE1Mjk3fQ.-; ... Max-Age=1800; Path=/; SameSite=Strict

==== Token original ====
{"usuario":"f7usuario"}

==== Token alterado (usuário=admin, expiração +24 h) ====
original : {'u': 'f7usuario', 'exp': 1797015297} | assinatura: -…
alterado : {'u': 'admin', 'exp': 1797099898}
eyJ1IjoiYWRtaW4iLCJleHAiOjE3OTcwOTk4OTh9.-
Resposta do servidor: {"usuario":"admin"}
  [HTTP 200]
```

### Cookie legível por JavaScript

*(se feito: print do Console em `http://loja.mercado-cedro.lab`, aba anônima, mostrando `document.cookie` → `'sessao=eyJ...'`)*

## Conclusão

- A hipótese se confirmou? (x) sim ( ) parcialmente ( ) não
- Por quê:
  - **Sem Secure e via HTTP:** o cookie de sessão apareceu em texto puro na captura, tanto na resposta do login (`Set-Cookie`) quanto em cada requisição seguinte (`Cookie`). Qualquer pessoa na mesma rede (Wi-Fi público, por exemplo) poderia copiar o valor e usar a sessão.
  - **Sem HMAC:** o token alterado para `admin`, com expiração +24 h, foi aceito com HTTP 200, embora nenhum usuário `admin` exista. Sem assinatura, o servidor confia em qualquer texto que o cliente envie.
  - **Sem HttpOnly:** o cookie fica acessível a `document.cookie`, então um script injetado (XSS) poderia lê-lo e enviá-lo a um atacante.
- Observações:
  - Durante o teste, o Nginx voltou sozinho para a configuração segura (porta 80 com 301 para HTTPS) por causa de um `docker compose up` executado sem `NGINX_CONF`. O app continuou em modo de falha. Isso foi detectado porque o login deixou de retornar `Set-Cookie`, e corrigido subindo os dois contêineres juntos com as três variáveis. Mostra que o HTTPS + redirecionamento sozinho já impede o vazamento pela rede, mesmo com o app mal configurado.
  - O HSTS do site impede a versão normal do Chrome de abrir `http://loja.mercado-cedro.lab`. Por isso o teste usou curl e, no navegador, uma aba anônima.

## Correção

```bash
cd ~/ficha07/servidor && docker compose up -d --force-recreate && cd ..
sleep 5
falhas/f7-cookie-token.sh correto
```

## Reteste

```
==== Login em https://loja.mercado-cedro.lab — cabeçalho Set-Cookie ====
Set-Cookie: sessao=eyJ1IjoiZjd1c3VhcmlvIiwiZXhwIjoxNzk3MDE1MzQ0fQ.WHmbY2DdrmIhvAHzdUFMhpuSvoSqC5tEPIf1PLVtBho; Expires=Fri, 11 Dec 2026 18:55:44 GMT; Max-Age=1800; Secure; HttpOnly; Path=/; SameSite=Strict

==== Token original ====
{"usuario":"f7usuario"}

==== Token alterado (usuário=admin, expiração +24 h) ====
original : {'u': 'f7usuario', 'exp': 1797015344} | assinatura: WHmbY2DdrmIhvAHz…
alterado : {'u': 'admin', 'exp': 1797099944}
eyJ1IjoiYWRtaW4iLCJleHAiOjE3OTcwOTk5NDR9.WHmbY2DdrmIhvAHzdUFMhpuSvoSqC5tEPIf1PLVtBho
Resposta do servidor: {"erro":"token ausente, inválido ou expirado"}  [HTTP 401]
```

tcpdump na porta 80 durante o reteste: nenhuma linha `Cookie:`/`Set-Cookie:` capturada — a sessão passou a trafegar só por HTTPS.

## Incidente durante o teste

Ao depurar as variáveis do contêiner com `docker inspect`, a `SESSION_KEY` e a `MASTER_KEY` foram exibidas e copiadas para fora do ambiente. Por precaução, ambas foram rotacionadas:

```bash
rm servidor/segredos/app.env
servidor/gerar-segredos.sh
cd servidor && docker compose up -d --force-recreate
```

Efeitos: todas as sessões anteriores ficaram inválidas; os arquivos de teste das etapas 6 e 8 deixaram de poder ser decifrados (DEKs embrulhadas com a chave mestra antiga). Como eram dados sintéticos e as evidências já estavam registradas, isso foi aceito.