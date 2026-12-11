# Etapa 1 — Ambiente e ficha

- **Data / hora início:** AAAA-MM-DD hh:mm
- **Autor(es):**
- **Máquina:** (hostname / SO)
- **Ficha:** 07 — loja.mercado-cedro.lab

## Hipótese (escrita ANTES de executar)

Com o `.gitignore` configurado, nenhuma chave (`*.key.pem`), `.p12` ou `app.env` aparecerá em `git status` mesmo depois de gerada.

## Comandos executados

```bash
git init
cat ficha.env
git status --ignored
git check-ignore -v ca/raiz/private/raiz.key.pem servidor/segredos/app.env cliente/admin/admin.p12
```

## Evidência

> Cole a saída relevante ou a captura de tela. Mascare senhas e chaves privadas (ex.: `INT_PASS=****`).

```
(saída)
```

## Conclusão

- A hipótese se confirmou? ( ) sim ( ) parcialmente ( ) não
- Por quê:
