# Falha 4 — TLS antigo e suítes CBC

- **Data / hora início:** 2026-12-11
- **Autor(es):** Felipe Macedo
- **Máquina:** Felipe — Windows 11 + WSL 2 (Ubuntu), Docker Desktop
- **Ficha:** 07 — loja.mercado-cedro.lab
- **Branch:** `falhas`

## Hipótese (escrita ANTES de executar)

Com a config da falha, testssl.sh vai listar TLS 1.0, 1.1 e 1.2 como oferecidos e suítes CBC (ECDHE-RSA-AES128-SHA etc.), marcando 1.0/1.1 como obsoletos. Como o certificado é RSA, só as suítes `*-RSA-*` funcionam (as ECDSA não). Depois da correção, tudo abaixo de 1.3 volta a ser recusado com `alert protocol version`.

## Comandos executados

```bash
falhas/f4-tls-antigo.sh antes
cd servidor && NGINX_CONF=../falhas/nginx-falha4.conf docker compose up -d --force-recreate nginx && cd ..
falhas/f4-tls-antigo.sh falha
sed -n '/Testing ciphers per protocol/,/Done/p' falhas/saida/f4/testssl-falha.txt
falhas/testssl.sh/testssl.sh --add-ca $RAIZ -B -L loja.mercado-cedro.lab:443 | tee falhas/saida/f4/testssl-falha-vulns.txt
```

Diferença da configuração insegura (`falhas/nginx-falha4.conf`) em relação à segura:

```nginx
ssl_protocols TLSv1 TLSv1.1 TLSv1.2 TLSv1.3;
ssl_ciphers 'ECDHE-RSA-AES128-SHA:ECDHE-RSA-AES256-SHA:ECDHE-RSA-AES128-SHA256:AES128-SHA:AES256-SHA:@SECLEVEL=0';
```

(`@SECLEVEL=0` foi necessário porque o OpenSSL 3 recusa TLS 1.0/1.1 por padrão.)

## Evidência

### Antes (configuração segura)

```
# Falha 4 — antes — 2026-12-11 13:38:54
tls1    RECUSADO alert protocol version
tls1_1  RECUSADO alert protocol version
tls1_2  RECUSADO alert protocol version
tls1_3  ACEITO   TLSv1.3  TLS_AES_256_GCM_SHA384

Suítes CBC oferecidas em TLS 1.2:
  ECDHE-RSA-AES128-SHA: recusada
  ECDHE-RSA-AES256-SHA: recusada
  ECDHE-RSA-AES128-SHA256: recusada
  AES128-SHA: recusada
  AES256-SHA: recusada

testssl: SSLv2/SSLv3/TLS 1/TLS 1.1/TLS 1.2 not offered · TLS 1.3 offered (OK)
         TLSv1.3: x1302 TLS_AES_256_GCM_SHA384 · x1301 TLS_AES_128_GCM_SHA256
```

### Com a falha

```
# Falha 4 — falha — 2026-12-11 13:40:56
tls1    ACEITO   TLSv1  ECDHE-RSA-AES256-SHA
tls1_1  ACEITO   TLSv1.1  ECDHE-RSA-AES256-SHA
tls1_2  ACEITO   TLSv1.2  ECDHE-RSA-AES128-SHA256
tls1_3  ACEITO   TLSv1.3  TLS_AES_256_GCM_SHA384

Suítes CBC oferecidas em TLS 1.2:
  ECDHE-RSA-AES128-SHA: aceita
  ECDHE-RSA-AES256-SHA: aceita
  ECDHE-RSA-AES128-SHA256: aceita
  AES128-SHA: aceita
  AES256-SHA: aceita
```

testssl.sh:

```
 Service detected:       HTTP
 SSLv2      not offered (OK)
 SSLv3      not offered (OK)
 TLS 1      offered (deprecated)
 TLS 1.1    offered (deprecated)
 TLS 1.2    offered (OK)
 TLS 1.3    offered (OK): final
 FS is offered (OK)           TLS_AES_256_GCM_SHA384 ECDHE-RSA-AES256-SHA TLS_AES_128_GCM_SHA256 ECDHE-RSA-AES128-SHA256 ECDHE-RSA-AES128-SHA
 TLS 1.2 sig_algs offered:    RSA-PSS-RSAE+SHA512 RSA-PSS-RSAE+SHA384 RSA-PSS-RSAE+SHA256 RSA+SHA512 RSA+SHA384 RSA+SHA256 RSA+SHA224 RSA+SHA1
 Client Authentication        optional
 CA List for Client Auth      CN=Mercado Cedro Intermediaria LAB,...
                              CN=Mercado Cedro Raiz LAB,...

Hexcode  Cipher Suite Name (OpenSSL)       KeyExch.   Encryption  Bits     Cipher Suite Name (IANA/RFC)
TLSv1
 xc014   ECDHE-RSA-AES256-SHA              ECDH 256   AES         256      TLS_ECDHE_RSA_WITH_AES_256_CBC_SHA
 x35     AES256-SHA                        RSA        AES         256      TLS_RSA_WITH_AES_256_CBC_SHA
 xc013   ECDHE-RSA-AES128-SHA              ECDH 256   AES         128      TLS_ECDHE_RSA_WITH_AES_128_CBC_SHA
 x2f     AES128-SHA                        RSA        AES         128      TLS_RSA_WITH_AES_128_CBC_SHA
TLSv1.1
 (mesmas 4 suítes)
TLSv1.2
 xc014   ECDHE-RSA-AES256-SHA              ECDH 256   AES         256      TLS_ECDHE_RSA_WITH_AES_256_CBC_SHA
 x35     AES256-SHA                        RSA        AES         256      TLS_RSA_WITH_AES_256_CBC_SHA
 xc027   ECDHE-RSA-AES128-SHA256           ECDH 256   AES         128      TLS_ECDHE_RSA_WITH_AES_128_CBC_SHA256
 xc013   ECDHE-RSA-AES128-SHA              ECDH 256   AES         128      TLS_ECDHE_RSA_WITH_AES_128_CBC_SHA
 x2f     AES128-SHA                        RSA        AES         128      TLS_RSA_WITH_AES_128_CBC_SHA
TLSv1.3
 x1302   TLS_AES_256_GCM_SHA384            ECDH 256   AESGCM      256      TLS_AES_256_GCM_SHA384
 x1301   TLS_AES_128_GCM_SHA256            ECDH 256   AESGCM      128      TLS_AES_128_GCM_SHA256
```

Vulnerabilidades associadas:

```
 LUCKY13 (CVE-2013-0169), experimental     potentially VULNERABLE, uses cipher block chaining (CBC) ciphers with TLS. Check patches
(cole aqui a saída do grep -A3 BEAST)
```

### O que a configuração insegura introduziu

| Problema | Onde aparece | Risco |
|---|---|---|
| TLS 1.0 e 1.1 | `offered (deprecated)` | protocolos descontinuados (RFC 8996); TLS 1.0 com CBC é alvo do BEAST |
| Suítes CBC + HMAC-SHA1 | todas as suítes de 1.0/1.1/1.2 | construção *MAC-then-encrypt*, sujeita a ataques de *padding oracle* e de tempo (Lucky13) |
| Troca de chave RSA estática | `x35 AES256-SHA`, `x2f AES128-SHA` (KeyExch. `RSA`) | **sem forward secrecy**: quem obtiver a chave privada do servidor decifra tráfego gravado no passado |
| Assinaturas fracas no TLS 1.2 | `RSA+SHA1`, `RSA+SHA224` | SHA-1 não é mais resistente a colisões |

## Conclusão

- A hipótese se confirmou? (x) sim ( ) parcialmente ( ) não
- Por quê: com a configuração insegura, o servidor passou a aceitar TLS 1.0, 1.1 e 1.2 com suítes CBC (o testssl marcou 1.0 e 1.1 como `deprecated` e o Lucky13 como `potentially VULNERABLE`), e incluiu suítes com troca de chave RSA estática, sem forward secrecy. Como o certificado é RSA, só as suítes `*-RSA-*` foram negociadas; nenhuma ECDSA apareceu. Com a configuração da ficha, só TLS 1.3 com AES-GCM (AEAD) é aceito, o que elimina de uma vez CBC, MAC-then-encrypt, RSA estático e SHA-1.
- Observações:
  - Com o TLS 1.2 aberto, o testssl passou a mostrar `Service detected: HTTP` e `Client Authentication: optional`. Na configuração segura ele não mostrava isso porque usa um OpenSSL 1.0.2 embutido, sem TLS 1.3. Isso confirma a observação da etapa 5.
  - O script `f4-tls-antigo.sh` teve dois erros de leitura da saída do OpenSSL novo (o TLS 1.3 aparecia como recusado, e as suítes CBC como aceitas quando a resposta era `(NONE)`). Os dois foram detectados porque contradiziam o testssl e foram corrigidos (commits `0ba4fde` e `fcec7b1`) antes de os relatórios valerem como evidência.

## Correção

```bash
cd servidor && docker compose up -d --force-recreate nginx && cd ..
falhas/f4-tls-antigo.sh depois
```

## Reteste

```
# Falha 4 — depois — 2026-12-11 13:42:17
tls1    RECUSADO alert protocol version
tls1_1  RECUSADO alert protocol version
tls1_2  RECUSADO alert protocol version
tls1_3  ACEITO   TLSv1.3  TLS_AES_256_GCM_SHA384

Suítes CBC oferecidas em TLS 1.2:
  ECDHE-RSA-AES128-SHA: recusada
  ECDHE-RSA-AES256-SHA: recusada
  ECDHE-RSA-AES128-SHA256: recusada
  AES128-SHA: recusada
  AES256-SHA: recusada
```

Relatórios completos em `falhas/saida/f4/` (`antes.txt`, `falha.txt`, `depois.txt` e os `testssl-*.txt/html/json`).