# Template do comentário final (escrito pelo presidente)

Preencha e publique exatamente nesta estrutura. Mantenha o marcador HTML na
primeira linha: o `post-review.sh` usa ele para atualizar o comentário anterior
em vez de criar outro a cada push.

```markdown
<!-- pr-council-review -->
## 🏛️ Council Review — <PR #N: título | Commit abc1234: assunto>

### Nota do council: 🟢|🟡|🔴 <X.X>/10
<sub>Nota base <B.B> (média ponderada) · teto aplicado: <nenhum | bloqueante (máx. 4,0) | importante (máx. 7,5) | testes falhando (máx. 5,0)></sub>

**Veredito:** ✅ APROVADO | ⚠️ APROVADO COM RESSALVAS | ❌ MUDANÇAS NECESSÁRIAS
**Council:** <modelo 1> (arquiteto, presidente) · <modelo 2> (testes) · <modelo 3> (sentinela)

| Modelo | Papel | Nota | Voto |
|---|---|---|---|
| <modelo 1> | Arquiteto | <n>/10 | <voto> |
| <modelo 2> | Testes | <n>/10 | <voto> |
| <modelo 3> | Sentinela | <n>/10 | <voto> |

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

### 📝 Notas dos commits <!-- só em PR; remova esta seção em review de commit -->
| Commit | Nota | Motivo |
|---|---|---|
| `abc1234` feat: ... | 9/10 | mensagem clara e mudança atômica |
| `def5678` wip | 4/10 | mensagem não diz o que mudou |

<details>
<summary>🧠 O que cada modelo fez</summary>

#### <modelo 1> — Arquiteto (presidente)
- **Analisou:** <...>
- **Achados:** <n> (<x> bloqueantes) · **Nota:** <n>/10 · **Voto:** <...>

#### <modelo 2> — Testes
- **Analisou:** <...>
- **Achados:** <n> · **Nota:** <n>/10 · **Voto:** <...>

#### <modelo 3> — Sentinela
- **Analisou:** <...>
- **Achados:** <n> · **Nota:** <n>/10 · **Voto:** <...>

#### Deliberação do presidente
- Achados descartados como falso positivo: <lista com motivo, ou "nenhum">
- Divergências entre membros e como foram resolvidas: <...>
- Cálculo da nota: <ex.: (8×0,4 + 9×0,3 + 7×0,3) = 8,0 → teto importante 7,5 → 7,5>
</details>

<sub>Gerado pela skill `pr-council-review` · modelos configuráveis em `council.config.json` · <modo: IDE | headless | degradado (1 modelo)></sub>
```

Regras:
- A nota segue `references/scoring.md`; a linha "### Nota do council" é lida por script, mantenha o formato `<X.X>/10`.
- "Alterações necessárias" vazia ⇒ escreva "Nenhuma — pode seguir. 🚀".
- Nunca cole segredos, só arquivo:linha.
- Comentário total idealmente < 600 linhas; resuma se passar disso.
