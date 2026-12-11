# Etapa 4 — CRL

- **Data / hora início:** 2026-12-11 12:10
- **Autor(es):** Felipe Macedo
- **Máquina:** Felipe (Windows + WSL Ubuntu)

## Hipótese (escrita ANTES de executar)

Depois de revogar o certificado descartável, `openssl crl -text` listará o serial dele e `openssl verify -crl_check_all` passará a responder `certificate revoked`.

## Comandos executados

```bash
ca/05-gerar-crl.sh
ca/07-teste-descartavel.sh
openssl crl -in ca/intermediaria/crl/intermediaria.crl.pem -noout -text
curl -sI http://loja.mercado-cedro.lab/crl/intermediaria.crl   # depois da etapa 5
```

## Evidência

> Cole a saída relevante ou a captura de tela. Mascare senhas e chaves privadas (ex.: `INT_PASS=****`).

```
==== Antes de revogar ====
emitidos/descartavel/descartavel.cert.pem: OK

==== Revogando serial=432504AADD15C2FA2F4392BD3FE50464 (cessationOfOperation) ====
Revoking Certificate 432504AADD15C2FA2F4392BD3FE50464.
Database updated
Revogado em 2026-12-11 12:11:13

==== CRL da intermediária (7 dias) ====
lastUpdate=Dec 11 16:11:13 2026 GMT
nextUpdate=Dec 18 16:11:13 2026 GMT
crlNumber=0x1001

==== Depois de revogar ====
Revoked Certificates:
    Serial Number: 432504AADD15C2FA2F4392BD3FE50464
        Revocation Date: Dec 11 16:11:13 2026 GMT
            X509v3 CRL Reason Code:
                Cessation Of Operation
    Signature Algorithm: sha256WithRSAEncryption
    Signature Value: 6a:c6:f4:a2:... (truncado)
O=Mercado Cedro LAB, CN=descartavel
error 23 at 0 depth lookup: certificate revoked
error emitidos/descartavel/descartavel.cert.pem: verification failed
```

## Conclusão

- A hipótese se confirmou? (x) sim ( ) parcialmente ( ) não
- Por quê: depois da revogação, o serial 432504AA...0464 passou a constar na CRL
  (número 0x1001, motivo cessationOfOperation) e o `openssl verify -crl_check_all`
  recusou o certificado com "error 23: certificate revoked".