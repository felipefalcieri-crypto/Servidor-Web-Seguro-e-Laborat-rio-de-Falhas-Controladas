# Etapa 2 — CA raiz e intermediária

- **Data / hora início:** 2026-12-11 11:58
- **Autor(es):** Felipe Macedo
- **Máquina:** Felipe — Windows 11 + WSL 2 (Ubuntu)
- **Ficha:** 07 — loja.mercado-cedro.lab

## Hipótese (escrita ANTES de executar)

A raiz terá `CA:TRUE` e keyUsage `keyCertSign, cRLSign`; a intermediária terá `pathlen:0`. `openssl verify` aceitará a intermediária contra a raiz. Ambas usarão RSA 3072 e `sha256WithRSAEncryption`, e as chaves privadas ficarão cifradas com senha.

## Comandos executados

```bash
ca/01-criar-raiz.sh
ca/02-criar-intermediaria.sh          # 1ª tentativa: senha da raiz errada
openssl pkey -in ca/raiz/private/raiz.key.pem -noout   # conferência da senha
rm -rf ca/intermediaria
ca/02-criar-intermediaria.sh          # 2ª tentativa
# evidências:
openssl x509 -in ca/raiz/certs/raiz.cert.pem -noout -subject -issuer -dates -ext basicConstraints,keyUsage
openssl x509 -in ca/raiz/certs/raiz.cert.pem -noout -text | grep -E "Public-Key|Signature Algorithm" | head -2
head -1 ca/raiz/private/raiz.key.pem ca/intermediaria/private/intermediaria.key.pem
ls -l ca/raiz/private ca/intermediaria/private
```

## Evidência

### Raiz

```
$ openssl x509 -in ca/raiz/certs/raiz.cert.pem -noout -subject -issuer -dates -ext basicConstraints,keyUsage
subject=C=BR, O=Mercado Cedro LAB, OU=Seguranca de Dados - Ficha 07, CN=Mercado Cedro Raiz LAB
issuer=C=BR, O=Mercado Cedro LAB, OU=Seguranca de Dados - Ficha 07, CN=Mercado Cedro Raiz LAB
notBefore=Dec 11 16:00:26 2026 GMT
notAfter=Dec  8 16:00:26 2036 GMT
X509v3 Basic Constraints: critical
    CA:TRUE
X509v3 Key Usage: critical
    Certificate Sign, CRL Sign

$ openssl x509 -in ca/raiz/certs/raiz.cert.pem -noout -text | grep -E "Public-Key|Signature Algorithm" | head -2
        Signature Algorithm: sha256WithRSAEncryption
                Public-Key: (3072 bit)
```

### Proteção das chaves privadas

```
$ head -1 ca/raiz/private/raiz.key.pem ca/intermediaria/private/intermediaria.key.pem
==> ca/raiz/private/raiz.key.pem <==
-----BEGIN ENCRYPTED PRIVATE KEY-----

==> ca/intermediaria/private/intermediaria.key.pem <==
-----BEGIN ENCRYPTED PRIVATE KEY-----

$ ls -l ca/raiz/private ca/intermediaria/private
ca/intermediaria/private:
-r-------- 1 felipe_macedo felipe_macedo 2666 Dec 11 12:04 intermediaria.key.pem

ca/raiz/private:
-r-------- 1 felipe_macedo felipe_macedo 2666 Dec 11 12:00 raiz.key.pem
```

### Primeira tentativa da intermediária (erro)

```
==== Raiz assina a intermediária (1825 dias, pathlen:0) ====
Using configuration from openssl-raiz.cnf
Could not find CA private key from ./raiz/private/raiz.key.pem
error:1C800064:Provider routines:ossl_cipher_unpadblock:bad decrypt
error:11800074:PKCS12 routines:PKCS12_pbe_crypt_ex:pkcs12 cipherfinal error: maybe wrong password
```

Causa: senha da raiz digitada errado. A chave da intermediária foi criada, mas não assinada, e o script recusou rodar de novo ("Intermediária já existe"). Correção: conferir a senha com `openssl pkey`, apagar `ca/intermediaria/` e repetir.

### Segunda tentativa da intermediária (sucesso)

```
Certificate is to be certified until Dec 10 16:04:09 2031 GMT (1825 days)
Write out database with 1 new entries
Database updated

==== Verificação ====
        Signature Algorithm: sha256WithRSAEncryption
        Issuer: C=BR, O=Mercado Cedro LAB, OU=Seguranca de Dados - Ficha 07, CN=Mercado Cedro Raiz LAB
            Not Before: Dec 11 16:04:09 2026 GMT
            Not After : Dec 10 16:04:09 2031 GMT
        Subject: C=BR, O=Mercado Cedro LAB, OU=Seguranca de Dados - Ficha 07, CN=Mercado Cedro Intermediaria LAB
                Public-Key: (3072 bit)
            X509v3 Basic Constraints: critical
                CA:TRUE, pathlen:0
            X509v3 Key Usage: critical
                Certificate Sign, CRL Sign
            X509v3 CRL Distribution Points:
                Full Name:
intermediaria/certs/intermediaria.cert.pem: OK
```

## Conclusão

- A hipótese se confirmou? (x) sim ( ) parcialmente ( ) não
- Por quê: a raiz é autoassinada (subject = issuer), com `CA:TRUE` e keyUsage `Certificate Sign, CRL Sign` críticos, RSA 3072 e SHA-256. A intermediária, assinada pela raiz, tem `CA:TRUE, pathlen:0` crítico (não pode criar outras CAs), keyUsage restrito a assinar certificados e CRLs, validade de 5 anos e verifica `OK` contra a raiz. As duas chaves privadas estão cifradas (`BEGIN ENCRYPTED PRIVATE KEY`) e com permissão `r--------` (só o dono lê). A senha errada na primeira tentativa mostrou na prática que a chave da raiz não pode ser usada sem a senha.
- Observação: 3650 dias = 10 anos menos os 3 dias bissextos do período (2028, 2032, 2036), por isso o vencimento da raiz é 08/12/2036. Pelo mesmo motivo, os 1825 dias da intermediária terminam em 10/12/2031.
- Próximo passo: depois da falha 2, mover `ca/raiz/private/` para mídia externa (raiz offline).