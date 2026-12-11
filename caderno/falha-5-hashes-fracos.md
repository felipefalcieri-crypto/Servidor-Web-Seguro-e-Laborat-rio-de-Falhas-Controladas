# Falha 5 — MD5 e SHA-256 sem sal

- **Data / hora início:** AAAA-MM-DD hh:mm
- **Autor(es):**
- **Máquina:** (hostname / SO)
- **Ficha:** 07 — loja.mercado-cedro.lab

## Hipótese (escrita ANTES de executar)

MD5 e SHA-256 sem sal permitirão milhões de tentativas por segundo em CPU, e cada tentativa testa todos os usuários de uma vez (mesma senha → mesmo hash). Argon2id com os parâmetros da etapa 6 ficará na ordem de poucas tentativas por segundo por núcleo, e cada tentativa vale para um único usuário (sal próprio). Diferença esperada: 5 a 6 ordens de grandeza.

## Comandos executados

```bash
python3 falhas/f5_senhas_fracas.py --usuarios 200 --tempo-argon2 20
cat falhas/saida/f5/resultado.md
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
# Correção = o que o app já faz: Argon2id com sal aleatório e parâmetros no próprio hash.
# Para bases antigas: re-hash no próximo login (check_needs_rehash) ou embrulhar o hash antigo em Argon2id.
```

## Reteste

```
(saída mostrando que voltou ao comportamento seguro)
```
