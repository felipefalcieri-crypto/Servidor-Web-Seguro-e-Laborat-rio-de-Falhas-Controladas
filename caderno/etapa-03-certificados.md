# Etapa 3 — Certificados de servidor e cliente

- **Data / hora início:** AAAA-MM-DD hh:mm
- **Autor(es):**
- **Máquina:** (hostname / SO)
- **Ficha:** 07 — loja.mercado-cedro.lab

## Hipótese (escrita ANTES de executar)

O certificado do servidor terá os 3 SANs da ficha (loja, pagamentos, cdn.mercado-cedro.lab), EKU serverAuth e validade de 60 dias; o do cliente terá EKU clientAuth e 30 dias. A chave do cliente é gerada na máquina do administrador e só a CSR chega à CA.

## Comandos executados

```bash
ca/03-emitir-servidor.sh
openssl x509 -in ca/emitidos/servidor/servidor.cert.pem -noout -ext subjectAltName,extendedKeyUsage -dates
openssl verify -CAfile ca/raiz/certs/raiz.cert.pem -untrusted ca/intermediaria/certs/intermediaria.cert.pem ca/emitidos/servidor/servidor.cert.pem
cliente/01-gerar-chave-csr.sh admin
ca/04-assinar-cliente.sh cliente/admin/admin.csr.pem admin
cliente/02-exportar-p12.sh admin
```

## Evidência

> Cole a saída relevante ou a captura de tela. Mascare senhas e chaves privadas (ex.: `INT_PASS=****`).

```
(saída)
```

## Conclusão

- A hipótese se confirmou? ( ) sim ( ) parcialmente ( ) não
- Por quê:
