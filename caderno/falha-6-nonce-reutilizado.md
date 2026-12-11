# Falha 6 — Nonce reutilizado no AEAD

- **Data / hora início:** 2026-12-11 13:52
- **Autor(es):** Felipe Macedo
- **Máquina:** Felipe — Windows 11 + WSL 2 (Ubuntu), Docker Desktop
- **Ficha:** 07 — loja.mercado-cedro.lab
- **Branch:** `falhas`

## Hipótese (escrita ANTES de executar)

Com chave e nonce fixos, o AES-GCM gera o mesmo fluxo de chave, então C1 ⊕ C2 = P1 ⊕ P2 e, conhecendo P1, recupera-se P2 sem a chave. Observação: só fixar o nonce no app NÃO reproduz a falha, porque cada arquivo tem DEK própria; o modo de falha fixa também a DEK.

## Comandos executados

```bash
# 1) demonstração isolada
python3 falhas/f6_nonce_reutilizado.py

# 2) app em modo de falha (FALHA_NONCE_FIXO=1: DEK fixa + nonce 000…0)
cd servidor && FALHA_NONCE_FIXO=1 docker compose up -d --force-recreate app && cd ..
echo "PEDIDO 0001 | cliente0007 | cartao final 4242 | R\$ 159,90" > falhas/saida/f6/p1.txt
echo "PEDIDO 0002 | cliente0042 | cartao final 1881 | R\$ 873,15" > falhas/saida/f6/p2.txt
# login como ana → TOK; upload de p1 e p2
docker compose -f servidor/docker-compose.yml cp app:/dados/arquivos falhas/saida/f6/copia
python3 falhas/f6_nonce_reutilizado.py --app falhas/saida/f6/copia/<p1>.bin falhas/saida/f6/copia/<p2>.bin --conhecido falhas/saida/f6/p1.txt
```

Atacante modelado: tem acesso de leitura ao disco do servidor (`/dados/arquivos`) e conhece o conteúdo de um dos arquivos (P1), mas **não** tem a chave mestra nem as DEKs.

## Evidência

### Demonstração isolada (mesma chave, nonce fixo × nonce aleatório)

```
== Nonce FIXO (falha) ==
C1 ⊕ C2                    0000000000000000000003000000000000000000000000040500000000000000000000000000000000050a0c03000000…
P1 ⊕ P2                    0000000000000000000003000000000000000000000000040500000000000000000000000000000000050a0c03000000…
C1 ⊕ C2 == P1 ⊕ P2 ? True
P2 recuperado sem a chave: PEDIDO 0002 | cliente0042 | cartao final 1881 | R$ 873,15

== Nonce ALEATÓRIO (correção) ==
C1 ⊕ C2 == P1 ⊕ P2 ? False
Tentativa de recuperar P2: b'\xf5Rf8\xc2\x0e\xd5\x07\xde\x8dm\x1e-8{P\xa0\xdc\x10\x0cUy...'
```

### Ataque contra os arquivos gravados pelo app (modo de falha)

```
$ docker compose exec app sh -c 'ls -lt /dados/arquivos'
-rw-r--r-- 1 app app 150 Dec 11 17:53 17580fcba6014e75a69a96edbe205fd9.bin    ← p2
-rw-r--r-- 1 app app 150 Dec 11 17:53 0668c3ed402a4b5a9854daa4a08d0b30.bin    ← p1
-rw-r--r-- 1 app app 149 Dec 11 17:08 28828e6835c64a2f968627b0ea83ccf8.bin    ← etapa 8

p1=0668c3ed402a4b5a9854daa4a08d0b30.bin  p2=17580fcba6014e75a69a96edbe205fd9.bin
nonce 1: 000000000000000000000000
nonce 2: 000000000000000000000000
Nonces iguais? True
C1 ⊕ C2                    0000000000000000000003000000000000000000000000040500000000000000000000000000000000050a0c03000000…
P2 recuperado (primeiros bytes): b'PEDIDO 0002 | cliente0042 | cartao final 1881 | R$ 873,15\n'
```

## Conclusão

- A hipótese se confirmou? (x) sim ( ) parcialmente ( ) não
- Por quê: o GCM cifra em modo contador, gerando um fluxo de chave que depende só de (chave, nonce), e o texto cifrado é o texto claro XOR esse fluxo. Com o mesmo par (chave, nonce), o fluxo se repete e se cancela no XOR: C1 ⊕ C2 = P1 ⊕ P2. Conhecendo P1, o atacante obteve P2 inteiro (`cartao final 1881 | R$ 873,15`) a partir dos arquivos em disco, sem nenhuma chave. O mesmo ocorreu na demonstração isolada e nos arquivos reais do app.
- Observações:
  - Os primeiros bytes de C1 ⊕ C2 são `00`: onde P1 e P2 são iguais (`PEDIDO 000`), o XOR é zero. Mesmo sem conhecer P1, o atacante já descobre que os arquivos têm a mesma estrutura e em que posições diferem.
  - No GCM, repetir o nonce também vaza a chave de autenticação H, permitindo forjar tags válidas, ou seja, quebra também a integridade, não só o sigilo.
  - Só fixar o nonce no app **não** bastaria para reproduzir a falha: cada arquivo recebe uma DEK aleatória, então o par (chave, nonce) continuaria único. O modo de falha precisou fixar também a DEK. É um argumento a favor da cifragem envelope: uma DEK por arquivo torna a colisão de nonce praticamente irrelevante.
  - O AAD (id do arquivo) diferente em cada upload não impediu o ataque: o AAD entra só no cálculo da tag, não no fluxo de chave.

## Correção

```bash
cd servidor && docker compose up -d --force-recreate app && cd ..
sleep 5    # app leva alguns segundos para subir (sem isso, login e upload receberam 502/401)
# novo login como ana → TOK; upload de p1 e p2 de novo
docker compose -f servidor/docker-compose.yml cp app:/dados/arquivos falhas/saida/f6/copia2
python3 falhas/f6_nonce_reutilizado.py --app falhas/saida/f6/copia2/<p1>.bin falhas/saida/f6/copia2/<p2>.bin --conhecido falhas/saida/f6/p1.txt
```

## Reteste

```
app: HTTP 200
p1: HTTP 303
p2: HTTP 303
p1=091d696bec08449991ed6a286f180e74.bin  p2=b082306097e34a888df821d29ddd3587.bin
nonce 1: bb4c8cf42cf8c890c89e4181
nonce 2: cfe9c7a201c2cde70e1af653
Nonces iguais? False
C1 ⊕ C2                    737f87b6ba552e1253e87fe1d0f596e851fc28530202391d823990062a3ff0958c69a3604697b4cae5664579f1e5737e…
P2 recuperado (primeiros bytes): b'#:\xc3\xff\xfe\x1a\x0e"c\xd8N\xc1\xac\xd5\xf5\x848\x99F\'g2\t-\xb5\x19\xec&I^...'
```

Com DEK aleatória por arquivo e nonce aleatório de 96 bits, o XOR dos textos cifrados é ruído e não revela nada sobre P2.

Nota operacional: a primeira tentativa de reteste falhou (`p1: HTTP 502`, `p2: HTTP 401`) porque o login rodou antes de o contêiner do app terminar de subir. Recriar o contêiner causa alguns segundos de indisponibilidade.