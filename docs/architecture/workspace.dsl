workspace "AtendentePro Docs Mirror" "Modelo C4 do mirror publico de documentacao do AtendentePro (revisao 2026-12-05)." {

    !identifiers hierarchical

    model {
        dev = person "Dev de cliente" "Integra a lib AtendentePro e le setup e exemplos."
        assistant = softwareSystem "Assistente de IA" "LLM do dev (Claude, ChatGPT, Copilot) que ingere llms.txt / llms-full.txt." "External"
        maintainer = person "Mantenedor MonkAI" "Edita docs/ e examples no repo privado e faz release."

        lib = softwareSystem "AtendentePro (repo privado)" "Lib Python multiagente. BeMonkAI/atendentepro." "Private" {
            docsSrc = container "Fontes de docs" "README.md, docs/setup_passo_a_passo, docs/examples (examples/ e gitignored)." "Markdown + Python" "Private"
            builder = container "Bundle builder" "Monta o bundle publico e gera llms.txt / llms-full.txt. scripts/build_docs_bundle.py" "Python 3.12" "Private"
            syncWf = container "Workflow sync-docs" "Em push na main (paths de docs) ou manual: build, commit orfao, force-push e tag vX.Y.Z. .github/workflows/sync-docs.yml" "GitHub Actions" "Private"
            cli = container "CLI atendentepro docs" "Baixa llms-full.txt da tag da versao instalada, fallback main. atendentepro/cli/docs_cmd.py" "Python, Typer, urllib" "Private"
        }

        mirror = softwareSystem "atendentepro-docs (repo publico)" "Mirror publico regenerado a cada sync. BeMonkAI/atendentepro-docs." {
            guide = container "Guia de setup" "setup_passo_a_passo/ (31 docs numerados)." "Markdown"
            examples = container "Exemplos por feature" "examples/ (16 diretorios, 75 arquivos .py)." "Python + YAML + Markdown"
            llmsIndex = container "llms.txt" "Indice curto (convencao llmstxt.org)." "Markdown"
            llmsFull = container "llms-full.txt" "Bundle concatenado, 626 KB. Contrato do CLI." "Texto"
            tags = container "Tags vX.Y.Z" "Snapshot por release do PyPI; main tem 1 commit." "Git refs"
        }

        github = softwareSystem "GitHub" "Hospeda os repos, raw.githubusercontent.com e Actions." "External"
        pypi = softwareSystem "PyPI" "Distribui o pacote atendentepro." "External"

        maintainer -> lib.docsSrc "Edita docs e exemplos" "git"
        lib.syncWf -> lib.builder "Executa" "python3"
        lib.builder -> lib.docsSrc "Le" "filesystem"
        lib.syncWf -> mirror "Force-push main e cria tag" "git over HTTPS, PAT DOCS_REPO_TOKEN (vault: GitHub Actions secrets)"
        lib.syncWf -> mirror.tags "Cria tag se nao existe" "git over HTTPS"
        lib.cli -> mirror.llmsFull "Baixa v{versao} e depois main" "HTTPS raw.githubusercontent.com"
        dev -> lib.cli "Roda atendentepro docs bundle" "shell"
        dev -> mirror.guide "Le" "HTTPS github.com"
        dev -> mirror.examples "Copia exemplos" "HTTPS github.com"
        dev -> assistant "Cola o bundle" "copy/paste"
        assistant -> mirror.llmsIndex "Le indice" "HTTPS"
        assistant -> mirror.llmsFull "Ingere" "HTTPS"
        mirror.llmsIndex -> mirror.guide "Aponta" "link relativo"
        mirror.llmsIndex -> mirror.examples "Aponta" "link relativo"
        dev -> pypi "pip install atendentepro" "HTTPS"
        mirror -> github "Hospedado em" "-"
        lib -> github "Hospedado em" "-"

        deploymentEnvironment "Producao" {
            deploymentNode "GitHub Actions runner" "ubuntu-latest" {
                containerInstance lib.syncWf
                containerInstance lib.builder
            }
            deploymentNode "github.com BeMonkAI/atendentepro (privado)" {
                containerInstance lib.docsSrc
            }
            deploymentNode "github.com BeMonkAI/atendentepro-docs (publico)" "branch main" {
                containerInstance mirror.guide
                containerInstance mirror.examples
                containerInstance mirror.llmsIndex
                containerInstance mirror.llmsFull
                containerInstance mirror.tags
            }
            deploymentNode "Maquina do dev" {
                containerInstance lib.cli
            }
        }
    }

    views {
        systemContext mirror "Contexto" {
            include *
            autolayout lr
        }
        container mirror "ContainersMirror" {
            include *
            autolayout lr
        }
        container lib "ContainersPipeline" {
            include *
            autolayout lr
        }
        deployment * "Producao" "Deployment" {
            include *
            autolayout lr
        }
        dynamic lib "SyncRelease" "Fluxo de publicacao a cada push de docs na main" {
            maintainer -> lib.docsSrc "Mergeia docs na main"
            lib.syncWf -> lib.builder "Executa build"
            lib.builder -> lib.docsSrc "Le fontes"
            lib.syncWf -> mirror "Force-push main + tag"
            autolayout lr
        }
        styles {
            element "Person" {
                shape person
            }
            element "External" {
                background #999999
                color #ffffff
            }
            element "Private" {
                background #1f4e79
                color #ffffff
            }
        }
    }
}
