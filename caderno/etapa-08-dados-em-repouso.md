# Etapa 8 — Dados em repouso (AES-GCM, DEK por arquivo)

- **Data / hora início:** AAAA-MM-DD hh:mm
- **Autor(es):**
- **Máquina:** (hostname / SO)
- **Ficha:** 07 — loja.mercado-cedro.lab

## Hipótese (escrita ANTES de executar)

O arquivo gravado em /dados/arquivos não conterá o texto claro; alterar 1 byte do .bin fará o download falhar com erro de integridade (InvalidTag) sem entregar nenhum byte.

## Comandos executados

```bash
# upload pelo navegador ou:
curl --cacert $RAIZ -b "sessao=$TOK" -F arquivo=@exemplo.txt https://$D/upload
docker compose -f servidor/docker-compose.yml exec app sh -c 'ls -l /dados/arquivos; grep -c TEXTO /dados/arquivos/*.bin'
# alterar 1 byte:
docker compose -f servidor/docker-compose.yml exec app python -c "import glob;p=glob.glob('/dados/arquivos/*.bin')[0];b=bytearray(open(p,'rb').read());b[-20]^=1;open(p,'wb').write(b)"
# baixar de novo pelo navegador → 'Falha de integridade'
```

## Evidência

> Cole a saída relevante ou a captura de tela. Mascare senhas e chaves privadas (ex.: `INT_PASS=****`).

```
(saída)
```

## Conclusão

- A hipótese se confirmou? ( ) sim ( ) parcialmente ( ) não
- Por quê:
