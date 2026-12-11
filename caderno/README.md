# Caderno de laboratório — Ficha 07

Um arquivo por etapa ou falha, em ordem cronológica. Cada entrada tem: identificação
(etapa, data, hora, autor), hipótese escrita **antes** de executar, comandos exatos, evidência,
conclusão e, nas falhas, correção e reteste.

As hipóteses já preenchidas são um ponto de partida: revisem e ajustem com as palavras da dupla
antes de rodar. Evidências só valem se vierem dos comandos executados nas máquinas da equipe.

Nunca registrar chaves privadas ou senhas: mascarem com `****`.

| Arquivo | Conteúdo |
|---|---|
| [etapa-01-ambiente.md](etapa-01-ambiente.md) | Etapa 1 — Ambiente e ficha |
| [etapa-02-ca.md](etapa-02-ca.md) | Etapa 2 — CA raiz e intermediária |
| [etapa-03-certificados.md](etapa-03-certificados.md) | Etapa 3 — Certificados de servidor e cliente |
| [etapa-04-crl.md](etapa-04-crl.md) | Etapa 4 — CRL |
| [etapa-05-servidor-web.md](etapa-05-servidor-web.md) | Etapa 5 — Servidor web (Nginx, TLS 1.3, mTLS) |
| [etapa-06-login-argon2.md](etapa-06-login-argon2.md) | Etapa 6 — Login com Argon2id |
| [etapa-07-sessao.md](etapa-07-sessao.md) | Etapa 7 — Sessão (cookie + token HMAC) |
| [etapa-08-dados-em-repouso.md](etapa-08-dados-em-repouso.md) | Etapa 8 — Dados em repouso (AES-GCM, DEK por arquivo) |
| [falha-1-expirado-san.md](falha-1-expirado-san.md) | Falha 1 — Certificado expirado e SAN errado |
| [falha-2-intermediaria-sem-restricoes.md](falha-2-intermediaria-sem-restricoes.md) | Falha 2 — Intermediária sem pathLen e keyUsage |
| [falha-3-cliente-revogado.md](falha-3-cliente-revogado.md) | Falha 3 — Certificado de cliente revogado |
| [falha-4-tls-antigo.md](falha-4-tls-antigo.md) | Falha 4 — TLS antigo e suítes CBC |
| [falha-5-hashes-fracos.md](falha-5-hashes-fracos.md) | Falha 5 — MD5 e SHA-256 sem sal |
| [falha-6-nonce-reutilizado.md](falha-6-nonce-reutilizado.md) | Falha 6 — Nonce reutilizado no AEAD |
| [falha-7-cookie-token.md](falha-7-cookie-token.md) | Falha 7 — Cookie e token desprotegidos |
| etapa-06-argon2-medicoes.md | gerado por `app/benchmark_argon2.py` |
