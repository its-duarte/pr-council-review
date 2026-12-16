---
mode: agent
description: Council review (3 modelos) do PR ou commit atual, publicado no GitHub
---

Execute a skill `pr-council-review` (arquivo `.github/skills/pr-council-review/SKILL.md`) para
${input:alvo:PR número N, ou commit SHA (padrão: HEAD)}.

O chat do VS Code usa um modelo por vez. Para um council real com 3 modelos, rode no terminal:

    .github/skills/pr-council-review/scripts/run-council.sh --profile multi-vendor --pr <N>

e depois leia `.council/<alvo>/review.md`. Se rodar tudo neste chat com um único modelo,
marque o comentário como "modo degradado (1 modelo)".
