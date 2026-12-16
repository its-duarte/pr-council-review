# 🏛️ pr-council-review

Skill para IDEs com agentes de IA (**Claude Code, Cursor, Codex, Antigravity, VS Code** e
outros) que coloca um **council de 3 modelos** para revisar cada PR e commit e publica o
resultado como **comentário de review no GitHub**: o que cada modelo analisou, quais
testes rodou, como votou, e a lista do que precisa ser alterado.

```
 commit / PR ──► gather-context ──►  ┌─ Membro 1 · arquiteto  (ex.: Opus 5.5)  ─┐
                                     ├─ Membro 2 · testes     (ex.: Sonnet 5.5) ─┤──► Presidente ──► comentário no GitHub
                 (testes opcionais)  └─ Membro 3 · sentinela  (ex.: Haiku 5.5)  ─┘   consolida
```

## Modelos: são só sugestões
| Ambiente | Padrão sugerido (`active_profile`) |
|---|---|
| Claude Code | `claude` → Opus 5.5 · Sonnet 5.5 · Haiku 5.5 |
| Cursor, Antigravity, VS Code, Codex | `multi-vendor` → Opus 5.5 · GPT-6 Luna · Sonnet 5.5 |
| Qualquer coisa | `custom` → os modelos/CLIs que você quiser (inclusive locais) |

**Quem opera a skill escolhe qualquer modelo**: edite `council.config.json`. Dá para ter
2, 4 ou 5 membros, trocar papéis, trocar o presidente (`chair`). Confira o ID exato de cada
modelo no seu IDE (ex.: o ID de "GPT-6 Luna" no seu Cursor) e ajuste.

## Instalação
```bash
./install.sh --repo ~/meu-projeto --ide claude --hook --action
```
- `--ide`: `claude`, `cursor`, `codex`, `vscode`, `antigravity` ou `all` (pode repetir).
  Instala uma cópia só e cria links para os outros IDEs → uma configuração para todos.
- `--hook`: git hook `post-commit` → council automático em segundo plano a cada commit.
- `--action`: GitHub Action → council automático em todo PR aberto/atualizado e push na `main`
  (adicione o secret `ANTHROPIC_API_KEY`, ou o do provedor que usar).

## Os 3 jeitos de disparar
1. **Dentro do IDE (melhor qualidade):** o agente segue o `SKILL.md`, convoca cada membro
   como subagente com o seu modelo (ex.: tool `Agent` com `model: opus|sonnet|haiku` no
   Claude Code), os membros podem rodar testes de verdade, e o presidente publica.
   Peça "faz o council review do PR 42" ou deixe a regra/hook do IDE disparar após commits.
2. **Git hook (automático local):** a cada commit, roda `scripts/run-council.sh` em
   segundo plano. O comentário entra no commit no GitHub assim que você der push
   (espera até 30 min; depois fica na fila `.council/pending/` e sai no próximo review).
   Pular: `COUNCIL_SKIP=1 git commit ...` ou `[skip council]` na mensagem.
3. **GitHub Action (automático no CI):** roda o mesmo runner em todo PR/push.

## Arquivos
| Caminho | Para quê |
|---|---|
| `SKILL.md` | Instruções que o agente do IDE segue |
| `council.config.json` | Perfis, membros, modelos, papéis, presidente, opções de review |
| `references/reviewer-roles.md` | Papéis (arquiteto, testes, sentinela) e severidades |
| `references/member-output.md` | Formato da resposta de cada membro |
| `references/comment-template.md` | Formato do comentário final no GitHub |
| `references/ide-adapters.md` | Como convocar membros em cada IDE |
| `scripts/gather-context.sh` | Gera o contexto (metadados + diff filtrado/truncado) |
| `scripts/run-council.sh` | Runner headless: membros em paralelo + presidente + publicação |
| `scripts/post-review.sh` | Publica/atualiza o comentário (PR) ou comenta no commit |
| `hooks/post-commit` | Git hook |
| `adapters/` | Subagentes, regras, prompts e workflows de cada IDE |
| `workflows/pr-council.yml` | GitHub Action (o `install.sh --action` copia para `.github/workflows/`) |

## Opções de `review` no config
| Campo | Padrão | Efeito |
|---|---|---|
| `post_to_github` | `true` | `false` = só gera `.council/<alvo>/review.md` |
| `pr_review_event` | `COMMENT` | `COMMENT` atualiza um único comentário; `REQUEST_CHANGES`/`APPROVE` criam review formal |
| `request_changes_on_blocker` | `false` | Se `true`, veredito "MUDANÇAS NECESSÁRIAS" vira *request changes* |
| `test_command` | `""` | Comando de teste rodado uma vez e compartilhado com o council (headless) |
| `max_diff_lines` | `4000` | Trunca diffs grandes |
| `ignore_paths` | lockfiles, dist | Arquivos fora do review |

## Requisitos
`git`, `jq`, `gh` autenticado (`gh auth login` ou `GH_TOKEN`) e a(s) CLI(s) dos modelos
usados no modo headless (`claude`, `cursor-agent`, `codex`, `ollama`...).
Tudo que o council gera fica em `.council/` (já no `.gitignore`).
