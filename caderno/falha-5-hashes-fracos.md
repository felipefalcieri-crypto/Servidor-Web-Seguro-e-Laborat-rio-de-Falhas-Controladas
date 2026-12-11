# Falha 5 — MD5 e SHA-256 sem sal

- **Data / hora início:** 2026-12-11
- **Autor(es):** Felipe Macedo
- **Máquina:** Felipe — Windows 11 + WSL 2 (Ubuntu) — mesma CPU do benchmark da etapa 6
- **Ficha:** 07 — Argon2id t=7, m=128 MiB, p=2
- **Branch:** `falhas`

## Hipótese (escrita ANTES de executar)

MD5 e SHA-256 sem sal permitirão milhões de tentativas por segundo em CPU, e cada tentativa testa todos os usuários de uma vez (mesma senha → mesmo hash). Argon2id com os parâmetros da etapa 6 ficará na ordem de poucas tentativas por segundo, e cada tentativa vale para um único usuário (sal próprio). Diferença esperada: 5 a 6 ordens de grandeza.

## Comandos executados

```bash
python3 falhas/f5_senhas_fracas.py --usuarios 200 --tempo-argon2 20
cat falhas/saida/f5/resultado.md
```

Base e dicionário **sintéticos**, gerados pelo próprio script (nenhum dado real): 200 usuários, ~70% com senha tirada de um dicionário de 20.000 palavras e ~30% com senha aleatória de 16 caracteres. As mesmas senhas foram guardadas em MD5, SHA-256 sem sal e Argon2id.

## Evidência

```
Base sintética: 200 usuários · dicionário de 20000 palavras
Sem sal: 8 usuários têm hash idêntico a pelo menos outro (mesma senha → mesmo hash).
Argon2id: 0 hashes repetidos (o sal aleatório torna cada hash único).
```

| Esquema | Tentativas | Tempo (s) | Tentativas/s | Usuários quebrados | Observação |
|---|---|---|---|---|---|
| MD5 | 20,000 | 0.010 | 2,105,059.7 | 133/200 | cada tentativa testa todos os usuários |
| SHA-256 sem sal | 20,000 | 0.009 | 2,205,476.5 | 133/200 | cada tentativa testa todos os usuários |
| Argon2id (t=7, m=128 MiB, p=2) | 60 | 20.124 | 3.0 | 0/200 | parou em 20 s; dicionário inteiro × todos os usuários levaria ~15.5 dias nesta máquina |

```
MD5 é ~706,037× mais rápido de atacar que o Argon2id nesta máquina.
```

Amostra dos três formatos: `falhas/saida/f5/amostra_base.json`.

## Conclusão

- A hipótese se confirmou? (x) sim ( ) parcialmente ( ) não
- Por quê: contra MD5 e SHA-256 sem sal, o dicionário inteiro foi testado em 0,01 s e quebrou 133 dos 200 usuários, todos os que usavam senha do dicionário. Sem sal, cada palavra é calculada uma vez e comparada com a base inteira, e senhas iguais aparecem como hashes iguais (8 usuários), revelando quem compartilha senha. Contra o Argon2id, o mesmo ataque fez só 3 tentativas/s, cada uma válida para um único usuário. Em 20 s, nenhuma senha foi quebrada, e o dicionário completo levaria cerca de 15,5 dias. A diferença medida, de ~706 mil vezes (quase 6 ordens de grandeza), ficou na faixa prevista.
- Observações:
  - SHA-256 foi um pouco mais rápido que MD5 nesta CPU, que tem instruções dedicadas a SHA-256. Isso mostra que um hash "mais forte" não ajuda: SHA-256 também é feito para ser rápido, e o que protege senha é um KDF lento e com sal.
  - O teste é em CPU, com um processo. Com GPU, MD5 e SHA-256 chegam a bilhões de tentativas por segundo, enquanto os 128 MiB por tentativa do Argon2id limitam muito o paralelismo em GPU. A diferença real seria ainda maior.
  - Os 67 usuários com senha aleatória forte não foram quebrados nem no MD5: o hash fraco é perigoso principalmente para senhas fracas ou reutilizadas, que são a maioria na prática.

## Correção

O app já usa a correção (etapa 6): Argon2id com sal aleatório de 16 bytes e parâmetros calibrados, guardados no próprio hash. Para migrar uma base antiga em MD5/SHA-256, as duas saídas são: refazer o hash com Argon2id no próximo login (o app já faz isso com `check_needs_rehash`) ou, imediatamente, aplicar Argon2id sobre o hash antigo e trocar depois.

## Reteste

Hashes armazenados pelo app (etapa 6), já no formato corrigido:

```
ana $argon2id$v=19$m=131072,t=7,p=2$Z9d45kiGQI8vDYyZT5tctg$YUpfCq2cOY7FuPIqRo6hpe4JzT4kTZzAhvQ+TFs2hG0

mesma senha, dois hashes:
$argon2id$v=19$m=131072,t=7,p=2$E4+JocC2KcSKHuqz2rdm/A$fq9gME6E+ZdBDZXQN7443wiJ7UVcHHqwztuVOg2CL2w
$argon2id$v=19$m=131072,t=7,p=2$pB1Bdj+/o5cIM3L8/N7ZBA$BVzCFCHTTO36YF6vJGFBgXw6Ycr7PAytzIRjLy9tl5U
```