# Arquitetura do atendentepro-docs (revisão 2026-12-05)

> **Atenção antes de mergear.** Este repositório é regenerado do zero a cada sync do repo fonte (`git init` + `git push --force`, `.github/workflows/sync-docs.yml:59-71` em `BeMonkAI/atendentepro`). Esta pasta some no próximo release se for mergeada aqui. O destino definitivo está em decisão na issue interna `BeMonkAI/atendentepro#641` (recomendação: mover para o repo fonte, fora do bundle público).

Fonte da verdade do modelo: [`workspace.dsl`](workspace.dsl) (Structurizr DSL, validado com `structurizr/cli validate` em 2026-12-05, exit 0).

## Resumo executivo

- O repo é um **mirror público, só leitura**, gerado por `scripts/build_docs_bundle.py` no repo privado `BeMonkAI/atendentepro` e publicado pelo workflow `sync-docs.yml`. Não há código de produto, CI, nem histórico próprio (`git log` = 1 commit; os snapshots vivem nas 155 refs de tag `vX.Y.Z`).
- **Sem drift** entre fonte e mirror: PyPI `0.78.0` = `VERSION` = `pyproject.toml` do fonte; último sync verde em 2026-10-29 (`522cd7e`), sem commit no fonte desde então.
- `llms-full.txt` e as tags `vX.Y.Z` são **contrato público**: o CLI `atendentepro docs bundle` baixa `v{versão}/llms-full.txt` com fallback para `main` (`atendentepro/cli/docs_cmd.py:37-42`).
- Nenhum risco P0. Os P1 são de **endurecimento da cadeia de publicação** (o conteúdo vai direto para assistentes de IA) e da localização desta própria documentação. Os P2 são links quebrados, nomes confusos e licença.
- Detalhes de segurança ficam nas issues do repo privado, não aqui (repo público).

## Scorecard

| Pilar | Nota | Evidência |
|---|---|---|
| Segurança | parcial | Secret scanning + push protection ligados no repo público (`gh api repos/BeMonkAI/atendentepro-docs`); endurecimento da publicação pendente (#642, #643, #645) |
| Confiabilidade | atende | 6 últimos syncs verdes (`gh run list --workflow sync-docs.yml`); tag criada de forma idempotente (`sync-docs.yml:77-83`) |
| Escala | parcial | `llms-full.txt` com 626.856 bytes (~150k tokens [inferido]) sem variante enxuta (#652) |
| Operação | atende | Publicação 100% automatizada a partir da `main` do fonte (`sync-docs.yml:13-22`) |
| Custo | atende | Só GitHub (repo público + Actions do fonte); sem infra própria |
| Manutenibilidade 5S | parcial | Link `run/` quebrado (#646), 34 links para repo privado (#647), `multiagent/` x `multi_agents/` (#649), sem gate de link (#650) |

## Diagramas

### Nível 1, System Context

```mermaid
C4Context
  title System Context: atendentepro-docs
  Person(dev, "Dev de cliente", "Integra a lib e lê setup e exemplos")
  Person(maint, "Mantenedor MonkAI", "Edita docs no repo privado")
  System_Ext(ai, "Assistente de IA", "Ingere llms.txt / llms-full.txt")
  System_Boundary(priv, "Fronteira privada MonkAI") {
    System(lib, "AtendentePro (repo privado)", "Lib + fontes de docs + workflow de sync + CLI")
  }
  System(mirror, "atendentepro-docs (público)", "Mirror regenerado a cada sync")
  System_Ext(pypi, "PyPI", "Pacote atendentepro")
  Rel(maint, lib, "Edita docs", "git")
  Rel(lib, mirror, "Force-push main + tag vX.Y.Z", "git/HTTPS")
  Rel(dev, mirror, "Lê guia e exemplos", "HTTPS")
  Rel(dev, ai, "Cola o bundle")
  Rel(ai, mirror, "Ingere llms-full.txt", "HTTPS raw")
  Rel(dev, pypi, "pip install", "HTTPS")
```

### Nível 2, Containers

```mermaid
C4Container
  title Containers: pipeline privado e mirror público
  Person(dev, "Dev de cliente")
  System_Boundary(priv, "BeMonkAI/atendentepro (privado)") {
    Container(src, "Fontes de docs", "Markdown + Python", "README, docs/setup_passo_a_passo, docs/examples")
    Container(builder, "Bundle builder", "Python 3.12", "scripts/build_docs_bundle.py")
    Container(wf, "sync-docs", "GitHub Actions", ".github/workflows/sync-docs.yml")
    Container(cli, "CLI atendentepro docs", "Python, Typer", "atendentepro/cli/docs_cmd.py")
  }
  System_Boundary(pub, "BeMonkAI/atendentepro-docs (público)") {
    Container(guide, "Guia de setup", "Markdown", "setup_passo_a_passo/, 31 docs")
    Container(ex, "Exemplos", "Python + YAML", "examples/, 16 dirs, 75 .py")
    Container(idx, "llms.txt", "Markdown", "Índice llmstxt.org")
    Container(full, "llms-full.txt", "Texto", "Bundle 626 KB, contrato do CLI")
    Container(tags, "Tags vX.Y.Z", "Git refs", "Snapshot por release")
  }
  Rel(wf, builder, "Executa", "python3")
  Rel(builder, src, "Lê", "filesystem")
  Rel(wf, full, "Force-push", "git/HTTPS, PAT DOCS_REPO_TOKEN")
  Rel(wf, tags, "Cria se não existe", "git/HTTPS")
  Rel(cli, full, "Baixa v{versão}, fallback main", "HTTPS raw")
  Rel(dev, cli, "atendentepro docs bundle", "shell")
  Rel(idx, guide, "Aponta", "link relativo")
  Rel(idx, ex, "Aponta", "link relativo")
```

### Deployment

Um único ambiente (produção). Runner `ubuntu-latest` do GitHub Actions executa builder e workflow; destino é `github.com/BeMonkAI/atendentepro-docs`, branch `main`. Não há dev/staging: o mirror publica direto da `main` do fonte (`sync-docs.yml:15-16`). Ver visão `Producao` no DSL.

### Dynamic, publicação

```mermaid
sequenceDiagram
  participant M as Mantenedor
  participant S as Repo privado (main)
  participant W as sync-docs.yml
  participant B as build_docs_bundle.py
  participant P as atendentepro-docs (público)
  M->>S: merge em docs/** ou README.md
  S->>W: push trigger (paths)
  W->>B: build --out build/docs-bundle
  B-->>W: bundle + llms.txt + llms-full.txt
  W->>P: git init, commit órfão, push --force main
  W->>P: tag vX.Y.Z (só se não existir)
```

## Inventário (medido)

| Dimensão | Achado | Fonte |
|---|---|---|
| Atores | Dev de cliente, assistente de IA, mantenedor | `README.md:8-21` (mirror) |
| Containers | Só arquivos estáticos; o código que gera vive no fonte | `build_docs_bundle.py:1-15` (fonte) |
| Dados | Markdown/Python/YAML; nenhum banco | `find . -type f` = 136 arquivos |
| Integrações | GitHub (hospedagem, raw), PyPI (link), CLI da lib | `docs_cmd.py:27-28` (fonte) |
| Deploy | GitHub Actions no fonte, force-push + tag | `sync-docs.yml:47-83` (fonte) |
| Segurança | PAT `DOCS_REPO_TOKEN` (vault: GitHub Actions secrets do fonte); secret scanning ligado no mirror | `sync-docs.yml:49`; `gh api repos/BeMonkAI/atendentepro-docs` |
| Fonte única | `VERSION`, `llms.txt`, `README.md` e `llms-full.txt` derivam do `version` do `pyproject.toml` do fonte | `sync-docs.yml:41-45`, `build_docs_bundle.py:111` |

### Parâmetros e config

| Nome | Onde | Leitores | Default |
|---|---|---|---|
| `DOCS_REPO_TOKEN` (secret) | `sync-docs.yml:49` | 1 (o job) | sem default, falha se vazio (`:54-57`) |
| `--out` do builder | `sync-docs.yml:39` | builder | `build/docs-bundle` |
| `PROVIDER_DEMO_RUNNERS` | `build_docs_bundle.py:45-55` | `_copy_examples_filtered` (`:99`) | 9 arquivos; nunca aplicado no CI porque `examples/` é gitignored |
| `EXCLUDE_GLOBS` / `EXCLUDE_SUFFIXES` | `build_docs_bundle.py:58-64` | `_ignore`, `_copy_examples_filtered` | só caches/binários |
| URLs do bundle | `docs_cmd.py:37-42` | CLI | `v{__version__}` depois `main` |

## Auditoria 5S

| Senso | Achado | Evidência | Impacto |
|---|---|---|---|
| Seiri | Nada no repo errado; o mirror não reimplementa lib | todo conteúdo vem do builder | n/a |
| Seiton | Estrutura plana coerente (setup numerado 01-31, examples por feature) | `ls setup_passo_a_passo` | ok |
| Seiso | Seção "Runner scripts" vazia e link `run/` inexistente | `llms.txt` seção vazia; `README.md:10`; `build_docs_bundle.py:87-93,164,215` | link quebrado na primeira tela (#646) |
| Seiso | 34 links para issues/blob do repo privado em 14 arquivos | `grep -rIoE 'github.com/BeMonkAI/atendentepro/(issues\|pull\|blob\|tree)'` | 404 para leitor público (#647) |
| Seiketsu | `examples/multiagent/` e `examples/multi_agents/` com conteúdo diferente | `ls examples` | dev escolhe o errado (#649) |
| Seiketsu | 3 exemplos sem README; `llms.txt` aponta diretório cru | `examples/dialect/`, `examples/multiagent/`, `examples/optim/` | (#649) |
| Shitsuke | Nenhum gate antes de publicar; builder sem teste | `sync-docs.yml:38-71`; `gh search code build_docs_bundle` | regressão passa direto (#650). Hoje os 75 `.py` compilam (`py_compile`, 2026-12-05) |

### Mapa de renomeação

| Atual | Proposto | Motivo | Ocorrências | Contrato público? | Migração |
|---|---|---|---|---|---|
| `examples/multiagent/` | `examples/multiagent_topologies/` | colide com `multi_agents/`; contém ensemble + hierarchy | `llms.txt`, `llms-full.txt` + docs 12/13 | sim (URL pública) | README de redirecionamento por 1 release (#649) |

Total: 0 internos, 1 contrato público. `llms-full.txt`, `llms.txt` e `vX.Y.Z` **não** renomear (CLI depende).

### Legado para remover

Nenhum item com zero leitores medido. `PROVIDER_DEMO_RUNNERS` (`build_docs_bundle.py:45`) não produz efeito no CI, mas é lido em `:99` e funciona em build local; a decisão fica em #646.

## Benchmark

| Prática | Fonte (acesso 2026-12-05) | O que a indústria faz | Aplica? |
|---|---|---|---|
| llms.txt curado | [llmstxt.org](https://llmstxt.org/) | Índice com links válidos + variantes `llms-ctx` enxutas | sim: #646, #652 |
| Proteção de tags/branch | [GitHub rulesets](https://docs.github.com/en/repositories/configuring-branches-and-merges-in-your-repository/managing-rulesets/available-rules-for-rulesets) | Restrict updates/deletions em tags de release, bypass só para o bot | sim: #643 |
| Actions por SHA | [GitHub changelog 2025-08-15](https://github.blog/changelog/2025-08-15-github-actions-policy-now-supports-blocking-and-sha-pinning-actions/) | Pin por SHA completo, policy de enforcement | sim: #642 |
| Token efêmero | [actions/create-github-app-token](https://github.com/actions/create-github-app-token) | App token de 1h escopado por repo no lugar de PAT | sim: #642 |
| Riscos de LLM | [OWASP Top 10 for LLM 2025](https://genai.owasp.org/llm-top-10/) | LLM01 prompt injection, LLM02 disclosure, LLM03 supply chain | sim: bundle é ingerido por LLM (#643, #645) |
| Verificar antes de liberar | [NIST SSDF SP 800-218](https://csrc.nist.gov/pubs/sp/800/218/final) | Gate de verificação do artefato antes do release | sim: #645, #650 |
| Link check | [lychee-action](https://github.com/lycheeverse/lychee-action) | Link check de Markdown em CI | sim: #650 |
| Licença explícita | [GitHub, licensing a repository](https://docs.github.com/en/repositories/managing-your-repositorys-settings-and-features/customizing-your-repository/licensing-a-repository) | Repo público declara licença | sim: #653 |
| 12-Factor / Well-Architected | n/a | Foco em serviço com runtime | não: repo estático sem runtime |

## Gaps e roadmap

Issues no repo privado `BeMonkAI/atendentepro` (onde vivem builder e workflow; detalhes de segurança não ficam em repo público). Prioridades padrão da revisão mensal (sem confirmação do usuário).

**Etapa 1, Contenção (P0):** nenhum gap. Sem épico.

**Etapa 2, Fundação (P1, Média, até 2027-01-31):** épico [#656](https://github.com/BeMonkAI/atendentepro/issues/656)

| Issue | Melhoria | Lente | Esforço | Depende |
|---|---|---|---|---|
| [#641](https://github.com/BeMonkAI/atendentepro/issues/641) | Onde vive o docs/architecture do mirror (ADR) | código | P | n/a |
| [#642](https://github.com/BeMonkAI/atendentepro/issues/642) | Endurecer workflow de sync | segurança | P | n/a |
| [#643](https://github.com/BeMonkAI/atendentepro/issues/643) | Proteger tags e branch do mirror | segurança | P | #642 |
| [#645](https://github.com/BeMonkAI/atendentepro/issues/645) | Gate de conteúdo antes do push público | segurança | M | n/a |

**Etapa 3, Evolução (P2, Baixa, até 2027-03-31):** épico [#657](https://github.com/BeMonkAI/atendentepro/issues/657)

| Issue | Melhoria | Lente | Esforço | Depende |
|---|---|---|---|---|
| [#646](https://github.com/BeMonkAI/atendentepro/issues/646) | Remover link `run/` quebrado | código | P | n/a |
| [#647](https://github.com/BeMonkAI/atendentepro/issues/647) | Tirar links para repo privado | código | P | n/a |
| [#650](https://github.com/BeMonkAI/atendentepro/issues/650) | Gate de link check + compile | código | P | #646, #647 |
| [#649](https://github.com/BeMonkAI/atendentepro/issues/649) | READMEs + rename `multiagent/` | código | P | n/a |
| [#652](https://github.com/BeMonkAI/atendentepro/issues/652) | Bundle LLM enxuto | escala | M | n/a |
| [#653](https://github.com/BeMonkAI/atendentepro/issues/653) | LICENSE no mirror | código | P | n/a |

## Sem medição / inferido

- Tokens do `llms-full.txt` estimados por bytes/4 `[inferido]`.
- Tráfego real do mirror e uso do CLI `docs bundle`: exige `gh api repos/BeMonkAI/atendentepro-docs/traffic/views` com permissão de admin.
- Validade e expiração do PAT `DOCS_REPO_TOKEN`: só visível nas settings do token.

## ADRs

- [0001, mirror público regenerado por force-push](adr/0001-mirror-publico-regenerado-por-force-push.md)
- [0002, llms-full.txt e tags vX.Y.Z como contrato do CLI](adr/0002-llms-full-e-tags-como-contrato-do-cli.md)
