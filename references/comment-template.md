# Template do comentário final (escrito pelo presidente)

Preencha e publique exatamente nesta estrutura. Mantenha o marcador HTML na
primeira linha: o `post-review.sh` usa ele para atualizar o comentário anterior
em vez de criar outro a cada push.

```markdown
<!-- pr-council-review -->
## 🏛️ Council Review — <PR #N: título | Commit abc1234: assunto>

**Veredito:** ✅ APROVADO | ⚠️ APROVADO COM RESSALVAS | ❌ MUDANÇAS NECESSÁRIAS
**Council:** <modelo 1> (arquiteto, presidente) · <modelo 2> (testes) · <modelo 3> (sentinela)
**Placar:** <modelo 1>: <voto> · <modelo 2>: <voto> · <modelo 3>: <voto>

> <2–3 frases resumindo a mudança e a decisão do council>

### 🔧 Alterações necessárias
<lista numerada, ordenada por severidade, SOMENTE com bloqueantes e importantes confirmados>
1. 🔴 `src/auth.ts:42` — <o que mudar e por quê> _(consenso: opus, sonnet)_
2. 🟠 `src/api.ts:88` — <...> _(apontado por: haiku, confirmado pelo presidente)_

### 💡 Sugestões (opcionais)
- 🟡 `...` — <...>
- ⚪ `...` — <...>

### 🧪 Testes executados pelo council
| Membro | Comando | Resultado |
|---|---|---|
| sonnet | `npm test` | ✅ 48/48 |
| opus | `tsc --noEmit` | ❌ 2 erros (ver item 1) |

<details>
<summary>🧠 O que cada modelo fez</summary>

#### <modelo 1> — Arquiteto (presidente)
- **Analisou:** <...>
- **Achados:** <n> (<x> bloqueantes) · **Voto:** <...>

#### <modelo 2> — Testes
- **Analisou:** <...>
- **Achados:** <n> · **Voto:** <...>

#### <modelo 3> — Sentinela
- **Analisou:** <...>
- **Achados:** <n> · **Voto:** <...>

#### Deliberação do presidente
- Achados descartados como falso positivo: <lista com motivo, ou "nenhum">
- Divergências entre membros e como foram resolvidas: <...>
</details>

<sub>Gerado pela skill `pr-council-review` · modelos configuráveis em `council.config.json` · <modo: IDE | headless | degradado (1 modelo)></sub>
```

Regras:
- "Alterações necessárias" vazia ⇒ escreva "Nenhuma — pode seguir. 🚀".
- Nunca cole segredos, só arquivo:linha.
- Comentário total idealmente < 600 linhas; resuma se passar disso.
