---
name: pr-council-review
description: Council de review de PR e commit com 3 modelos de IA. Use SEMPRE que um commit for criado, um PR for aberto/atualizado, ou quando pedirem "review do PR", "revisar commit", "council review", "nota do PR/commit". Cada modelo analisa o diff com um papel diferente (arquitetura, testes, segurança/convenções), pode rodar testes e dá uma nota de 0 a 10; o presidente do council consolida tudo num comentário de review no GitHub com a nota final, o que cada modelo fez e quais alterações devem ser feitas.
---

# PR Council Review

Um **council** de 3 modelos revisa cada PR/commit. Cada membro tem um papel,
trabalha de forma independente, e o **presidente (chair)** consolida os votos num
único comentário no GitHub.

> **Os modelos são configuráveis.** Os padrões sugeridos são:
> - **Claude Code:** Opus 5.5 · Sonnet 5.5 · Haiku 5.5
> - **Cursor / Antigravity / VS Code / Codex (multi-fornecedor):** Opus 5.5 · GPT-6 Luna · Sonnet 5.5
>
> Mas **qualquer modelo serve** — o operador escolhe em `council.config.json`
> (campo `active_profile` e lista `members`). Pode até ser 2, 4 ou 5 membros.

## Quando usar

- Logo após `git commit` (review do commit `HEAD`).
- Quando um PR for aberto, atualizado (novo push) ou quando o usuário pedir review.
- Pedidos como: "faz o review desse PR", "council no commit abc123", "revisa o #42".

## Passo a passo (siga na ordem)

### 1. Identificar o alvo
- PR: número informado, ou `gh pr view --json number -q .number` no branch atual.
- Commit: SHA informado, ou `HEAD`.

### 2. Coletar o contexto
Rode o script (a partir da pasta da skill):

```bash
scripts/gather-context.sh --pr <N>        # ou
scripts/gather-context.sh --commit <SHA>
```

Ele gera `.council/<alvo>/context.md` com metadados, lista de arquivos e diff
(truncado em `review.max_diff_lines`, ignorando `review.ignore_paths`).
Leia esse arquivo. Se precisar, abra os arquivos completos do repositório para
entender o código em volta do diff.

### 3. Carregar a configuração
Leia `council.config.json` → perfil ativo (`active_profile`) → `members` e `chair`.
Se o usuário pedir outros modelos na conversa ("usa o GPT-x no lugar do Haiku"),
**obedeça o usuário** e registre a troca no comentário final.

### 4. Convocar o council (em paralelo, independente)
Para **cada membro**, dispare um subagente/execução **com o modelo daquele membro**,
passando: o papel dele (de `references/reviewer-roles.md`), a escala de notas
(`references/scoring.md`), o `context.md`, e o formato de saída obrigatório
(de `references/member-output.md`). Cada membro devolve uma **nota de 0 a 10**.

Como fazer em cada IDE está em `references/ide-adapters.md`. Resumo:

| IDE | Como rodar cada membro com o seu modelo |
|---|---|
| Claude Code | Tool `Agent` com `model: "opus" \| "sonnet" \| "haiku"` (ou os subagentes `council-*` de `adapters/claude-code/agents/`) |
| Cursor | Subagentes `.cursor/agents/council-*.md` com `model:` no frontmatter, ou `cursor-agent -p --model ...` |
| Codex | `codex exec -m <modelo>` por membro |
| Antigravity / VS Code | Agente/chat com seletor de modelo por tarefa; ou o runner headless |
| Qualquer um (fallback) | `scripts/run-council.sh` — usa o `cmd` de cada membro |

**Regras para os membros:**
- Não compartilham respostas entre si antes de terminar (evita viés de grupo).
- Podem e devem **rodar testes** quando fizer sentido (testes existentes,
  lint, type-check, ou um teste rápido novo num arquivo temporário). Registram
  exatamente o comando e o resultado. Nunca commitam nem dão push.
- Cada achado precisa de: severidade, arquivo:linha, evidência, correção sugerida.

> **Transparência obrigatória:** se o IDE não permitir trocar de modelo e você
> tiver que simular os 3 papéis com um único modelo, diga isso explicitamente no
> comentário ("modo degradado: 1 modelo executou os 3 papéis").

### 5. Deliberação do presidente (chair)
O membro `chair` (por padrão o Opus) recebe as 3 saídas e:
1. Agrupa achados duplicados; marca **consenso** (2+ membros) vs **voto isolado**.
2. Verifica achados isolados de severidade alta abrindo o código — descarta
   falsos positivos explicando o porquê.
3. Calcula a **nota final de 0 a 10** seguindo `references/scoring.md`:
   - nota base = média ponderada das notas dos membros (`scoring.weights`);
   - aplica os tetos (`scoring.caps`): bloqueante confirmado ⇒ máx. 4,0;
     importante ⇒ máx. 7,5; testes falhando ⇒ máx. 5,0.
4. Decide o veredito a partir da nota e dos achados: `APROVADO`,
   `APROVADO COM RESSALVAS` ou `MUDANÇAS NECESSÁRIAS` (nota abaixo de
   `scoring.min_score` ou qualquer `bloqueante` confirmado ⇒ `MUDANÇAS NECESSÁRIAS`).
5. Em PR, inclui a tabela com a nota de higiene de cada commit (dada pelo sentinela).
6. Escreve o comentário final **exatamente** no formato de
   `references/comment-template.md` — incluindo a seção "O que cada modelo fez"
   e a lista objetiva de **alterações a fazer**.

Salve em `.council/<alvo>/review.md`.

### 6. Publicar no GitHub
```bash
scripts/post-review.sh --pr <N>   .council/pr-<N>/review.md
scripts/post-review.sh --commit <SHA> .council/commit-<sha>/review.md
```
- PR → review no PR (`gh pr review`, evento definido em `review.pr_review_event`).
- Commit → comentário no commit (`gh api .../commits/<sha>/comments`). Se o commit
  ainda não estiver no remoto, o script espera o push (`--wait`) ou deixa na fila
  `.council/pending/`, publicada no próximo `post-review.sh --flush`.
- Se `review.post_to_github` for `false` ou não houver `gh` autenticado, apenas
  mostre o review ao usuário e diga onde está o arquivo.

### 7. Responder ao usuário
Resuma em 3–5 linhas: nota final (e a de cada modelo), veredito, nº de achados por
severidade, link do comentário.

## Regras gerais
- Nunca aprove automaticamente um PR com bloqueante; nunca faça merge.
- Nunca inclua segredos encontrados no diff no comentário — cite só arquivo:linha.
- Escreva no idioma de `review.language` (padrão pt-BR).
- Seja específico: "trocar X por Y em `a.ts:42`" > "melhorar tratamento de erro".
