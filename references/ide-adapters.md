# Como convocar o council em cada IDE

O princípio é sempre o mesmo: **cada membro roda com o seu próprio modelo, em paralelo,
sem ver a resposta dos outros**. Só muda o mecanismo.

## Claude Code
Use a tool `Agent` uma vez por membro, todas na mesma mensagem (paralelo):

```
Agent(description="Council: opus",   model="opus",   prompt="<papel architect + caminho do context.md + formato>")
Agent(description="Council: sonnet", model="sonnet", prompt="<papel tester + ...>")
Agent(description="Council: haiku",  model="haiku",  prompt="<papel sentinel + ...>")
```
Ou use os subagentes prontos `council-opus`, `council-sonnet`, `council-haiku`
(`adapters/claude-code/agents/` → `.claude/agents/`). O hook
`adapters/claude-code/council-on-commit.sh` faz o Claude rodar a skill sozinho
depois de cada `git commit` / `gh pr create` que ele mesmo executar.

Outros modelos: o campo `model` do subagente aceita o alias (`opus`, `sonnet`, `haiku`)
ou o ID completo (`claude-opus-5-5`). Modelos de outros fornecedores → runner headless.

## Cursor
- Subagentes em `.cursor/agents/council-<id>.md` com `model:` no frontmatter
  (`adapters/cursor/agents/`). Peça ao agente para convocá-los em paralelo.
- Regra `adapters/cursor/pr-council.mdc` → `.cursor/rules/` faz o agente rodar a skill
  após commits/PRs.
- Headless: `cursor-agent -p --model <modelo>` no `cmd` de cada membro.

## Codex (CLI / IDE)
Codex não troca de modelo dentro da sessão: use o runner com `codex exec -m <modelo> -`
(ou qualquer CLI) no `cmd` de cada membro. Snippet: `adapters/codex/AGENTS.snippet.md`.

## VS Code (Copilot)
Prompt file `adapters/vscode/council-review.prompt.md` → `.github/prompts/`.
Para 3 modelos reais, use o runner headless (o chat usa um modelo por vez).

## Antigravity
Workflow `adapters/antigravity/council-review.md` → `.agent/workflows/`. Cada membro é
uma tarefa de agente com seletor de modelo próprio; sem isso, runner headless.

## Qualquer outro (fallback universal)
`scripts/run-council.sh --pr <N>` — só precisa que o `cmd` de cada membro leia o prompt
do stdin e escreva no stdout. Exemplos de `cmd`:

| Ferramenta | cmd |
|---|---|
| Claude Code | `claude -p --model claude-opus-5-5` |
| Cursor CLI | `cursor-agent -p --model gpt-6-luna-high` |
| Codex CLI | `codex exec -m <modelo> -` |
| Gemini CLI | `gemini -m <modelo>` |
| Ollama (local) | `ollama run <modelo>` |
| llm (Simon Willison) | `llm -m <modelo>` |

> Os caminhos de pasta (`.cursor/agents`, `.agent/workflows`, `.github/prompts`...) seguem as
> convenções atuais de cada IDE; se a sua versão usar outro caminho, basta mover o arquivo.
