# Relatório — Servidor Web Seguro e Laboratório de Falhas Controladas

**Equipe:** ____________________ · **Ficha:** 07 (loja.mercado-cedro.lab)

> Rascunho. As decisões e justificativas abaixo seguem a ficha. Os resultados numéricos (tempos,
> tentativas/s, mensagens de erro) devem ser preenchidos com o que foi medido nas máquinas da equipe
> e conferidos com o caderno.

## 1. Parâmetros da ficha e como foram aplicados

| Parâmetro | Ficha 07 | Onde está |
|---|---|---|
| SANs | loja / pagamentos / cdn.mercado-cedro.lab | `ficha.env` → extensão `v3_servidor` |
| Validade | 3650 / 1825 / 60 / 30 dias | `ficha.env`, scripts `ca/0*.sh` |
| Algoritmos | RSA 3072 em tudo, SHA-256 | `genpkey rsa_keygen_bits:3072`, `default_md = sha256` |
| TLS | só 1.3, `prime256v1`, AES-128-GCM e AES-256-GCM | `servidor/nginx/nginx.conf` |
| Argon2id | ~350 ms, ≤ 192 MiB, p = 2 | `app/argon2_params.json` (benchmark) |

## 2. Decisões de projeto

**Hierarquia de CA.** A raiz só assina a intermediária e a CRL da raiz; sua chave fica fora do
servidor (mídia externa). A intermediária tem `pathlen:0` e `keyUsage = keyCertSign, cRLSign`
críticos, então não pode criar outras CAs nem ser usada como certificado de servidor. Se ela vazar,
revoga-se só ela na CRL da raiz e emite-se outra, sem trocar a raiz instalada nos clientes.

**RSA 3072 + SHA-256.** RSA 3072 oferece ~128 bits de segurança (NIST SP 800-57), o mesmo nível do
AES-128-GCM e da P-256 exigidos pela ficha, então nenhum elo é muito mais fraco que os outros. No
TLS 1.3 a assinatura do handshake (CertificateVerify) usa RSA-PSS (`rsa_pss_rsae_sha256`), visível
no `s_client` como `Peer signature type: RSA-PSS`.

**Só secp256r1.** Navegadores atuais oferecem X25519 (ou o híbrido X25519MLKEM768) como primeiro
*key share*; como o servidor só aceita P-256, ele responde com HelloRetryRequest e o handshake custa
uma ida e volta a mais. Um cliente que ofereça apenas X25519 é recusado
(`handshake failure`). Isso foi aceito por ser exigência da ficha.

**Suítes.** Apenas `TLS_AES_128_GCM_SHA256` e `TLS_AES_256_GCM_SHA384` (sem ChaCha20), definidas por
`ssl_conf_command Ciphersuites`, porque `ssl_ciphers` não afeta o TLS 1.3.

**mTLS.** O Nginx não faz autenticação pós-handshake do TLS 1.3, então o certificado de cliente é
pedido no handshake de todo o site (`ssl_verify_client optional`) e exigido em `/admin`
(`$ssl_client_verify = SUCCESS`, senão 403). O app confere de novo o cabeçalho, que o Nginx limpa
nas demais rotas para que o cliente não possa forjá-lo. Um certificado revogado ou inválido faz o
Nginx responder 400 já no primeiro request.

**Chave do cliente.** Gerada na máquina do administrador (`cliente/01-gerar-chave-csr.sh`); a CA
recebe só a CSR. O `.p12` usa AES-256 + PBKDF2 (padrão do OpenSSL 3).

## 3. CRL e intervalo de atualização

- CRL da intermediária: `nextUpdate` = **7 dias**, regenerada **diariamente** (cron) e
  **imediatamente** após cada revogação, seguida de `nginx -s reload`.
- CRL da raiz: `nextUpdate` = **180 dias**; a raiz fica offline e só revoga intermediárias.

Justificativa:
1. O certificado de cliente vale 30 dias, então uma CRL com validade longa deixaria um certificado
   revogado utilizável por boa parte da vida dele em clientes que fazem cache. Uma janela de 7 dias é
   curta em relação aos 30.
2. A regeneração diária com validade de 7 dias dá margem para falhas: se o cron falhar alguns dias,
   a CRL ainda não venceu. Isso importa porque, com `ssl_crl`, o Nginx recusa **todos** os
   certificados de cliente quando a CRL expira (`CRL has expired`), o que tiraria os
   administradores do ar.
3. No nosso servidor, quem decide quando a revogação vale é o reload, não o `nextUpdate`: o Nginx só
   relê a CRL no start/reload. Por isso a revogação dispara regeneração + reload na hora. Tempo
   medido entre revogar e rejeitar: ____ s (falha 3).
4. O Nginx verifica CRL em todos os níveis da cadeia (`CRL_CHECK_ALL`), por isso o arquivo
   `crl-chain.pem` contém a CRL da raiz e a da intermediária.

## 4. Argon2id

Hardware: ____________________ (ver `caderno/etapa-06-argon2-medicoes.md`).

Parâmetros escolhidos: t = __, m = ___ MiB, p = 2 → mediana ___ ms (meta 350 ms). Em empate, foi
preferida a combinação com mais memória, porque o custo de memória é o que mais encarece ataques
com GPU/ASIC. Sal de 16 bytes aleatório por hash; os parâmetros ficam no próprio hash
(`$argon2id$v=19$m=...,t=...,p=...`), e o app refaz o hash no login se os parâmetros mudarem
(`check_needs_rehash`). Usuário inexistente também paga o custo do Argon2id, para que o tempo de
resposta não revele quais usuários existem.

## 5. Sessão e dados em repouso

- Cookie `sessao`: `Secure; HttpOnly; SameSite=Strict; Max-Age=1800`.
- Token: `base64url(json{u, exp}).base64url(HMAC-SHA-256)`, com chave de 256 bits em variável de
  ambiente (`servidor/segredos/app.env`, fora do Git). Comparação com `hmac.compare_digest`.
- Arquivos: DEK aleatória de 256 bits por upload, AES-256-GCM com nonce de 96 bits novo, id do
  arquivo como AAD (trocar dois arquivos de lugar também é detectado). A DEK é embrulhada com a
  chave mestra (AES-GCM). No download, `AESGCM.decrypt` verifica a tag antes de devolver qualquer
  byte.

## 6. Falhas controladas — resultados

| # | Falha | Evidência obtida | Correção | Reteste |
|---|---|---|---|---|
| 1 | Expirado / SAN errado | curl: ___ · s_client: ___ · navegador: ___ | volta ao cert correto | ok? |
| 2 | Intermediária sem restrições | aceitam: ___ · recusam: ___ | revogar int-ruim na CRL da raiz | |
| 3 | Cliente revogado | /admin → HTTP ___ após ___ s | novo cert de cliente | |
| 4 | TLS antigo / CBC | testssl antes/falha/depois | config original | |
| 5 | MD5 / SHA-256 sem sal | ___ t/s vs ___ t/s (Argon2id) | Argon2id + sal | |
| 6 | Nonce reutilizado | C1⊕C2 = P1⊕P2: ___ | nonce aleatório | |
| 7 | Cookie/token | cookie em claro no Wireshark; token alterado HTTP 200 → 401 | Secure/HttpOnly + HMAC | |

Observações que vale discutir:
- **Falha 1:** com SAN presente, o CN é ignorado — o certificado com CN correto e SAN errado é recusado.
- **Falha 2:** a diferença entre clientes vem do modo estrito: `keyUsage` ausente em CA e
  `basicConstraints` não crítico são aceitos pelo OpenSSL/curl/Go padrão, mas recusados por
  `-x509_strict` e pelo Python 3.13+ (`VERIFY_X509_STRICT` ligado por padrão).
- **Falha 6:** como o app usa uma DEK por arquivo, fixar só o nonce não reproduz a falha; foi preciso
  fixar também a DEK. É um argumento a favor da cifragem envelope.
- **Falha 7:** depois de o navegador receber HSTS, ele se recusa a abrir o site por HTTP — o HSTS
  protege mesmo quando o servidor é mal configurado depois.

## 7. Limitações

- CRL sem OCSP: a revogação depende do reload do Nginx e do intervalo de atualização.
- Certificado de servidor de 60 dias exige renovação manual (`ca/03-emitir-servidor.sh` +
  `servidor/instalar-certs.sh` + reload) antes do vencimento.
- Chave mestra em variável de ambiente; em produção seria um KMS/HSM.

## Referências

Ristić, *Bulletproof TLS and PKI* · Aumasson, *Serious Cryptography* · RFC 5280, 8446, 9106 ·
Mozilla Server Side TLS · NIST SP 800-52 Rev. 2 · NIST SP 800-57 Parte 1.
