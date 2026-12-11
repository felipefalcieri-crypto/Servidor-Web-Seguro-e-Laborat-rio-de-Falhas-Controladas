# Falha 6 — Nonce reutilizado no AEAD

- **Data / hora início:** AAAA-MM-DD hh:mm
- **Autor(es):**
- **Máquina:** (hostname / SO)
- **Ficha:** 07 — loja.mercado-cedro.lab

## Hipótese (escrita ANTES de executar)

Com chave e nonce fixos, o AES-GCM gera o mesmo fluxo de chave, então C1 ⊕ C2 = P1 ⊕ P2 e, conhecendo P1, recupera-se P2 sem a chave. Observação: só fixar o nonce no app NÃO reproduz a falha, porque cada arquivo tem DEK própria; o modo de falha fixa também a DEK.

## Comandos executados

```bash
python3 falhas/f6_nonce_reutilizado.py
cd servidor && FALHA_NONCE_FIXO=1 docker compose up -d --force-recreate app && cd ..
# enviar dois arquivos de texto conhecidos pelo app
docker compose -f servidor/docker-compose.yml cp app:/dados/arquivos ./falhas/saida/f6
python3 falhas/f6_nonce_reutilizado.py --app falhas/saida/f6/<arq1>.bin falhas/saida/f6/<arq2>.bin --conhecido arquivo1.txt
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
cd servidor && docker compose up -d --force-recreate app
# enviar de novo dois arquivos e repetir o --app: nonces diferentes, XOR sem sentido
```

## Reteste

```
(saída mostrando que voltou ao comportamento seguro)
```
