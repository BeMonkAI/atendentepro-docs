# Exemplo: topologias multi-agente (hierarquia e ensemble)

Nao confundir com [`multi_agents/`](../multi_agents/README.md), que mostra
varios agentes da rede padrao (ex.: um interview e dois knowledge). Este
diretorio cobre as topologias opcionais configuradas por
`multiagent_config.yaml`.

| Diretorio | O que mostra | Setup |
|---|---|---|
| [`hierarchy/`](hierarchy/README.md) | Manager + 2 especialistas chamados via `call_agent` (`AgentMetadata`, `invoke_agent`). | [passo 12](../../setup_passo_a_passo/12_opcionais_multiagent_hierarquia.md) |
| [`ensemble/`](ensemble/README.md) | 3 personas em paralelo + coordenador (`ParallelNetwork`). | [passo 13](../../setup_passo_a_passo/13_opcionais_multiagent_ensemble.md) |

Os dois rodam sem credencial: usam respostas canned no lugar do LLM.
