# Passo 32 (opcional): réplica local de MCP antes de prod

> **Base:** [Passo 25](25_opcionais_mcp.md) (`mcp_config.yaml`, issue #491).
> **Status:** só documentação (issue #678). Nenhuma mudança na lib.

## Por que HTTP e não `stdio`

A lib aceita `sse` e `streamable_http` com a URL vinda de env (`url_env`) e
não bloqueia `localhost`. Só `stdio` é recusado no parse (um template de
tenant não pode iniciar processo no host).

Para testar as tools MCP numa réplica local, sirva o servidor por HTTP em
`localhost` e troque **só o valor da env**:

- o `mcp_config.yaml` é o mesmo em teste e em prod;
- o `config_hash` não muda (ele cobre a declaração YAML, não a URL);
- a regra de segurança do serviço continua intacta.

Com `stdio` o teste rodaria uma config que nunca vai para prod.

## 32.1 — Servidor com modo HTTP próprio

Se o servidor MCP já fala `streamable_http` (ou `sse`), suba ele em
`localhost` e aponte a env:

```bash
# exemplo genérico: cada servidor tem a sua flag de porta/transporte
meu-servidor-mcp --transport streamable-http --host 127.0.0.1 --port 8931
export CRM_MCP_URL="http://127.0.0.1:8931/mcp"
```

Use `transport: streamable_http` no YAML para endpoints `/mcp` e
`transport: sse` para endpoints `/sse`.

## 32.2 — Servidor só `stdio`: ponte stdio→HTTP

Muitos servidores MCP só falam `stdio`. Uma ponte roda o processo no Mac
ou no servidor de teste e expõe HTTP para a lib. Duas opções:

- [`supergateway`](https://github.com/supercorp-ai/supergateway) (Node, `npx`);
- [`mcp-proxy`](https://github.com/sparfenyuk/mcp-proxy) (Python, `uvx mcp-proxy`).

Exemplo com `supergateway` e o servidor oficial de arquivos
(`@modelcontextprotocol/server-filesystem`):

```bash
SUPERGATEWAY_API_KEY=local-test-key npx -y supergateway \
  --stdio "npx -y @modelcontextprotocol/server-filesystem /tmp/mcp-replica/dados" \
  --outputTransport streamableHttp \
  --host 127.0.0.1 --port 8931
# [supergateway] StreamableHttp endpoint: http://127.0.0.1:8931/mcp
```

Cuidados:

- `--host 127.0.0.1`: sem ele a ponte escuta em todas as interfaces e
  qualquer máquina da rede usa o servidor.
- Se prod exige header de autenticação, exija na ponte também
  (`SUPERGATEWAY_API_KEY`, aceito como `Authorization: Bearer <chave>`).
  Assim o `header_env` do YAML é exercitado no teste. A chave vai em env,
  não no argumento do comando (que aparece no `ps`).

## 32.3 — Um YAML, dois `.env`

`client_templates/<cliente>/mcp_config.yaml` (igual nos dois ambientes):

```yaml
mcp_servers:
  - name: arquivos
    transport: streamable_http
    url_env: ARQUIVOS_MCP_URL
    header_env:
      Authorization: ARQUIVOS_MCP_TOKEN
    bound_agents: [knowledge]
    allowed_tool_names: [list_directory, read_text_file]
```

| Variável | `.env` de teste | `.env` de prod |
|---|---|---|
| `ARQUIVOS_MCP_URL` | `http://127.0.0.1:8931/mcp` | `https://mcp.example/mcp` |
| `ARQUIVOS_MCP_TOKEN` | `Bearer local-test-key` | `Bearer <token do vault>` |

Regras:

- `allowed_tool_names` e `bound_agents` são os mesmos nos dois ambientes.
  Eles estão no YAML, então isso vale de graça se o YAML é o mesmo. Não
  mantenha um `mcp_config.yaml` "de teste" com mais tools liberadas.
- O transporte também é o mesmo: se prod é `streamable_http`, a ponte
  local sai em `streamableHttp`.
- Nenhum `.env` vai para o git. O de prod vive no vault do deploy.

## 32.4 — Teste de fumaça antes de publicar

Três checagens, nesta ordem:

1. `connect_mcp` conecta (URL, env e header ok);
2. `list_tools` traz as tools esperadas, já filtradas por
   `allowed_tool_names`;
3. uma chamada real de leitura responde.

```python
"""Smoke test of a local MCP replica through the AtendentePro MCP path."""
import asyncio
import sys
from pathlib import Path

from agents import RunContextWrapper

from atendentepro import create_standard_network

EXPECTED = {"list_directory", "read_text_file"}


async def main(templates_root: str, client: str, path: str) -> None:
    network = create_standard_network(templates_root=Path(templates_root), client=client)
    await network.connect_mcp()
    print("connect_mcp: ok")
    try:
        for bound in network.mcp_runtime:
            # allowed_tool_names is applied per agent: list as the bound agent sees it
            agent = getattr(network, bound.bound_agents[0])
            listed = await bound.server.list_tools(RunContextWrapper(context=None), agent)
            tools = sorted(t.name for t in listed)
            print(f"list_tools[{bound.spec.name}] -> agents={list(bound.bound_agents)}: {tools}")
            missing = EXPECTED - set(tools)
            assert not missing, f"missing tools: {missing}"
            result = await bound.server.call_tool("list_directory", {"path": path})
            print("call_tool list_directory:", result.content[0].text)
    finally:
        await network.cleanup_mcp()


asyncio.run(main(*sys.argv[1:4]))
```

Rodando com o `.env` de teste carregado (licença, `OPENAI_API_KEY` e as
duas vars acima):

```bash
python smoke_mcp.py ./client_templates meu_cliente /tmp/mcp-replica/dados
```

Saída esperada:

```text
connect_mcp: ok
list_tools[arquivos] -> agents=['knowledge']: ['list_directory', 'read_text_file']
call_tool list_directory: [FILE] pedidos.txt
```

O servidor de arquivos expõe 16 tools; só as duas de
`allowed_tool_names` aparecem.

Gotchas:

- `list_tools()` sem argumentos levanta `run_context and agent are required
  for dynamic tool filtering` quando `allowed_tool_names` está preenchido.
  O SDK aplica o filtro por agente: passe `RunContextWrapper(context=None)`
  e o agente bound, como no script.
- Token errado ou ponte fora do ar falha o `connect_mcp` (fail-loud, ex.:
  `401 Unauthorized`). É o mesmo comportamento do `/setup` em prod.
- `create_standard_network` não conecta sozinho. `network.run()`,
  `TenantManager.setup` e o `/chat` stateless chamam `connect_mcp`; num
  script, chame você.

Passou local? Troque só o `.env` para o de prod e rode o mesmo script uma
vez contra o endpoint real (só leitura) antes de publicar o tenant.
