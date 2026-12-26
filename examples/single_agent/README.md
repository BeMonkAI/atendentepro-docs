# Agente unico (single_agent mode)

Um agente so, com persona e ferramentas proprias, sem triagem nem handoff
(issue #677). Continua com tudo o que a rede ja tem: guardrails, memoria,
providers por agente, failover, trace e streaming.

## Quando usar

| Cenario | Modo |
|---|---|
| Assistente interno, copiloto, concierge com uma persona | `mode: single_agent` |
| Atendimento com fluxos, coleta de dados, base de conhecimento, escalonamento | default (multiagente) |

## Configuracao

`concierge/triage_config.yaml`:

```yaml
mode: single_agent
custom_prompt: |
  Voce e a concierge interna da empresa. ...
```

O que o modo faz:

- Desliga todos os outros agentes, mesmo com `include_*=True` (o service passa os defaults ligados).
- Exige `custom_prompt` (ou `triage_custom_instructions` no codigo): ele e o prompt inteiro do agente, sem o preambulo de handoff multiagente.
- `AgentNetwork.run_streamed` e o `/chat/stream` do service entregam os deltas em tempo real (no default, o texto da triagem fica em buffer ate um handoff).
- Nao emite o aviso de `routing_rules` ausente, pois nao ha nada para rotear.

Sem a chave `mode`, a rede e byte a byte a de sempre. As ferramentas entram por `custom_tools["triage"]` (ou `tool_schemas` com `bound_agent: triage` no service); os guardrails seguem a chave `triage_agent` em `guardrails_config.yaml`.

## Executando

```python
import asyncio
from pathlib import Path

from agents import function_tool

from atendentepro import create_standard_network


@function_tool
def lookup_room(room: str) -> str:
    """Return whether a meeting room is free."""
    return f"{room}: livre"


network = create_standard_network(
    templates_root=Path("docs/examples/single_agent"),
    client="concierge",
    custom_tools={"triage": [lookup_room]},
)
assert network.single_agent and network.triage.handoffs == []


async def main() -> None:
    async for event in network.run_streamed([{"role": "user", "content": "A sala Azul esta livre?"}]):
        if event.type == "delta":
            print(event.text, end="", flush=True)


asyncio.run(main())
```

Requer `ATENDENTEPRO_LICENSE_KEY` e credencial do provider (ver o README raiz).
