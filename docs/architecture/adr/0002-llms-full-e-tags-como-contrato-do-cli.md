# 0002. llms-full.txt e tags vX.Y.Z são contrato público do CLI

- Status: aceita (decisão já em vigor, descoberta na revisão de 2026-12-05)

## Contexto

O comando `atendentepro docs bundle` entrega a documentação para o assistente de IA do dev. Ele precisa de um endereço estável e versionado.

## Decisão

O CLI tenta `https://raw.githubusercontent.com/BeMonkAI/atendentepro-docs/v{__version__}/llms-full.txt` e cai para `.../main/llms-full.txt` (`atendentepro/cli/docs_cmd.py:37-42`). O mirror segue a convenção [llms.txt](https://llmstxt.org/) (acesso 2026-12-05): `llms.txt` como índice curto e `llms-full.txt` como bundle completo.

## Consequências

- Renomear `llms-full.txt`, mudar o formato das tags ou apagar tags quebra versões já instaladas do CLI. Qualquer mudança segue expand/contract: publicar o novo nome ao lado do antigo e manter o antigo enquanto houver versão suportada que o lê.
- Variante enxuta do bundle entra como arquivo novo, nunca no lugar do atual (`BeMonkAI/atendentepro#652`).
- Como o conteúdo é ingerido por LLM, integridade das tags e da `main` é requisito de segurança (`BeMonkAI/atendentepro#643`).
