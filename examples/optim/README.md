# Exemplo: cache de prompts otimizados

O AtendentePro nao embute otimizador de prompt. Estes scripts rodam
OFFLINE no ambiente de quem consome a lib (DSPy, monkai-tester) e gravam
o resultado com `atendentepro.optim.store_optimized_prompt`; em runtime a
lib so le o cache, nunca importa o compilador.

## Arquivos

| Arquivo | O que mostra |
|---|---|
| `dspy_external.py` | Loop minimo de compilacao DSPy: um agente, um modelo, persiste no cache. |
| `dspy_bulk.py` | Compila os 10 prompts canonicos para um modelo alvo numa passada so. |
| `with_tester_metric.py` | Usa o `ValidationEngine` do monkai-tester como metrica do DSPy (avaliacao contra o CSV do cliente). |

## Como rodar

```bash
# No SEU ambiente, nao no venv do atendentepro:
pip install atendentepro dspy-ai
python docs/examples/optim/dspy_external.py --prompt-file my_prompt.txt \
    --model gpt-4.1-mini --provider openai --trainset my_data.jsonl
```

Os tres scripts fazem chamada LLM real. Ver tambem o
[indice de exemplos](../README.md).
