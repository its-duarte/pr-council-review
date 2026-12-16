## Council review de PR/commit

Sempre que você criar um commit ou abrir/atualizar um PR, ou quando pedirem review,
use a skill `pr-council-review` (em `.agents/skills/pr-council-review/SKILL.md`).

O Codex não troca de modelo dentro de uma mesma sessão, então convoque o council pelo runner,
que chama `codex exec -m <modelo>` (ou qualquer outra CLI) para cada membro:

    .agents/skills/pr-council-review/scripts/run-council.sh --profile custom --commit HEAD
    .agents/skills/pr-council-review/scripts/run-council.sh --profile custom --pr <N>

Defina os modelos no perfil `custom` de `council.config.json` — qualquer modelo serve.
