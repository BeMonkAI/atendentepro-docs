# 0001. Mirror público regenerado do zero por force-push

- Status: aceita (decisão já em vigor, descoberta na revisão de 2026-12-05)

## Contexto

A lib AtendentePro vive em repo privado (`BeMonkAI/atendentepro`), mas clientes e assistentes de IA precisam ler setup e exemplos sem acesso ao código. Os fontes de docs ficam no repo privado (`README.md`, `docs/setup_passo_a_passo`, `docs/examples`).

## Decisão

O workflow `sync-docs.yml` do repo privado monta o bundle com `scripts/build_docs_bundle.py`, faz `git init` num diretório limpo, um commit órfão e `git push --force origin main` no `atendentepro-docs` (`sync-docs.yml:59-71`). Cada versão do `pyproject.toml` ganha uma tag `vX.Y.Z` criada só se não existir (`sync-docs.yml:77-83`).

## Consequências

- O mirror não tem histórico próprio: `main` sempre tem 1 commit; a linha do tempo vive nas tags.
- Nada pode ser editado ou mergeado direto no mirror: o próximo sync apaga. Isso inclui `docs/architecture/` (destino em `BeMonkAI/atendentepro#641`).
- Correção de doc publicada depois do release, sem bump de versão, move `main` mas não a tag já criada: quem tem a versão instalada recebe pelo CLI o snapshot do primeiro sync daquela versão.
- Fonte única: todo conteúdo e a versão vêm do repo privado; drift mirror x fonte só acontece se o sync falhar.
