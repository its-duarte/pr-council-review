---
description: Council review de PR/commit com 3 modelos, publicado no GitHub
---

1. Leia `.agent/skills/pr-council-review/SKILL.md` e siga todos os passos.
2. Identifique o alvo: PR do branch atual (`gh pr view --json number`) ou commit `HEAD`.
3. Rode `.agent/skills/pr-council-review/scripts/gather-context.sh --pr <N>` (ou `--commit <SHA>`).
4. Para cada membro do perfil `multi-vendor` (Opus 5.5, GPT-6 Luna, Sonnet 5.5 — troque à vontade em
   `council.config.json`), crie uma tarefa de agente separada escolhendo o modelo daquele membro.
   Sem seletor de modelo por tarefa? Use `scripts/run-council.sh --profile multi-vendor ...`.
5. Consolide como presidente no formato de `references/comment-template.md`.
6. Publique com `scripts/post-review.sh` e mostre o link ao usuário.
