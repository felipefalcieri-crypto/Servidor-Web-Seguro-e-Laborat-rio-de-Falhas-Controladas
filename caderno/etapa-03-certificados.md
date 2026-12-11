# Etapa 3 — Certificados de servidor e cliente

- **Data / hora início:** 2026-12-11 12:05
- **Autor(es):** Felipe Macedo
- **Máquina:** Felipe — Windows 11 + WSL 2 (Ubuntu)
- **Ficha:** 07 — loja.mercado-cedro.lab

## Hipótese (escrita ANTES de executar)

O certificado do servidor terá os 3 SANs da ficha (loja, pagamentos e cdn.mercado-cedro.lab), EKU `serverAuth` e validade de 60 dias; o do cliente terá EKU `clientAuth` e 30 dias. A chave do cliente é gerada na máquina do administrador e só a CSR chega à CA.

## Comandos executados

```bash
ca/03-emitir-servidor.sh
cliente/01-gerar-chave-csr.sh admin
ca/04-assinar-cliente.sh cliente/admin/admin.csr.pem admin
cliente/02-exportar-p12.sh admin
# evidências:
openssl x509 -in ca/emitidos/servidor/servidor.cert.pem -noout -subject -issuer -dates -ext subjectAltName,basicConstraints,keyUsage,extendedKeyUsage
openssl verify -CAfile ca/raiz/certs/raiz.cert.pem -untrusted ca/intermediaria/certs/intermediaria.cert.pem ca/emitidos/servidor/servidor.cert.pem ca/emitidos/admin/admin.cert.pem
ls cliente/admin/ ca/emitidos/admin/
```

## Evidência

### Certificado do servidor

```
$ openssl x509 -in ca/emitidos/servidor/servidor.cert.pem -noout -subject -issuer -dates -ext subjectAltName,basicConstraints,keyUsage,extendedKeyUsage
subject=C=BR, O=Mercado Cedro LAB, CN=loja.mercado-cedro.lab
issuer=C=BR, O=Mercado Cedro LAB, OU=Seguranca de Dados - Ficha 07, CN=Mercado Cedro Intermediaria LAB
notBefore=Dec 11 16:05:04 2026 GMT
notAfter=Feb  9 16:05:04 2027 GMT
X509v3 Basic Constraints: critical
    CA:FALSE
X509v3 Key Usage: critical
    Digital Signature, Key Encipherment
X509v3 Extended Key Usage:
    TLS Web Server Authentication
X509v3 Subject Alternative Name:
    DNS:loja.mercado-cedro.lab, DNS:pagamentos.mercado-cedro.lab, DNS:cdn.mercado-cedro.lab
```

### Cliente (administrador)

Geração da chave e da CSR, na máquina do admin:

```
$ cliente/01-gerar-chave-csr.sh admin
Senha para proteger a chave do cliente:
Envie SOMENTE /home/felipe_macedo/ficha07/cliente/admin/admin.csr.pem para a CA:
  ca/04-assinar-cliente.sh cliente/admin/admin.csr.pem admin
```

Assinatura pela intermediária, que recebe só a CSR:

```
$ ca/04-assinar-cliente.sh cliente/admin/admin.csr.pem admin
Certificate request self-signature verify OK
subject=O=Mercado Cedro LAB, OU=Administradores, CN=admin
Signature ok
Certificate is to be certified until Jan 10 16:07:22 2027 GMT (30 days)
Database updated
subject=O=Mercado Cedro LAB, OU=Administradores, CN=admin
serial=432504AADD15C2FA2F4392BD3FE50463
notBefore=Dec 11 16:07:22 2026 GMT
notAfter=Jan 10 16:07:22 2027 GMT
X509v3 Extended Key Usage:
    TLS Web Client Authentication
```

Exportação do PKCS#12:

```
$ cliente/02-exportar-p12.sh admin
MAC: sha256, Iteration 2048
MAC length: 32, salt length: 8
PKCS7 Encrypted data: PBES2, PBKDF2, AES-256-CBC, Iteration 2048, PRF hmacWithSHA256
Certificate bag
Certificate bag
```

### Verificação da cadeia

```
$ openssl verify -CAfile ca/raiz/certs/raiz.cert.pem -untrusted ca/intermediaria/certs/intermediaria.cert.pem ca/emitidos/servidor/servidor.cert.pem ca/emitidos/admin/admin.cert.pem
ca/emitidos/servidor/servidor.cert.pem: OK
ca/emitidos/admin/admin.cert.pem: OK
```

### Onde fica a chave do administrador

```
$ ls cliente/admin/ ca/emitidos/admin/
ca/emitidos/admin/:
admin.cert.pem

cliente/admin/:
admin.cert.pem  admin.csr.pem  admin.curl.key.pem  admin.key.pem  admin.p12
```

## Conclusão

- A hipótese se confirmou? (x) sim ( ) parcialmente ( ) não
- Por quê:
  - **Servidor:** emitido pela intermediária, com exatamente os 3 SANs da ficha (`cdn.mercado-cedro.lab` com hífen incluído), `CA:FALSE` crítico, keyUsage `Digital Signature, Key Encipherment`, EKU `TLS Web Server Authentication` e validade de 60 dias (11/12/2026 → 09/02/2027).
  - **Administrador:** EKU `TLS Web Client Authentication` e validade de 30 dias (11/12/2026 → 10/01/2027).
  - **Cadeia:** os dois certificados verificam `OK` pela cadeia raiz → intermediária.
  - **Separação de chaves:** a chave privada do admin (`admin.key.pem`) existe só em `cliente/admin/`. Em `ca/emitidos/admin/` há apenas o certificado, o que mostra que a CA recebeu só a CSR e nunca teve acesso à chave.
  - **PKCS#12:** protegido com AES-256-CBC + PBKDF2 (HMAC-SHA256) e contém o certificado do admin e a cadeia (2 "Certificate bag" de CA além da chave).
- Observação: `admin.curl.key.pem` é uma cópia sem senha usada só nos testes automatizados com curl (falha 3); será apagada ao final do projeto.