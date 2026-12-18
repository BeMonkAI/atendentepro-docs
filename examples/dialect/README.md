# Exemplo: dialetos de prompt

Mostra como o AtendentePro adapta o prompt canonico de cada agente ao
dialeto do modelo (gpt, claude, gemini, grok, llama).

## Arquivos

| Arquivo | O que mostra |
|---|---|
| `compare.py` | Renderiza o prompt canonico de um agente em todos os dialetos e grava um arquivo por dialeto, mais `byte_counts.json`, para comparar lado a lado. |
| `runtime_override.py` | Forca um dialeto especifico numa unica chamada de chat, util para A/B do mesmo modelo com framings diferentes. Faz chamada LLM real. |

## Como rodar

```bash
python docs/examples/dialect/compare.py --agent triage --output ./dialect_debug/

OPENAI_API_KEY=... python docs/examples/dialect/runtime_override.py \
    --client my_client --message "oi" --dialect claude
```

O mesmo preview existe no CLI: `atendentepro dialect preview <agent> --output ./dialect_debug/`.
