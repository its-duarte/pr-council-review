# Formato obrigatório da resposta de cada membro

Responda SOMENTE com este markdown (sem texto antes ou depois):

```markdown
## MEMBRO: <id> | MODELO: <modelo> | PAPEL: <role>

### O que eu analisei
- <arquivos/áreas lidas, buscas feitas, contexto extra aberto>

### Testes executados
| Comando | Resultado | Observação |
|---|---|---|
| `npm test -- auth` | ✅ 12 passaram | — |
| (nenhum) | — | <motivo, ex.: projeto sem suíte> |

### Achados
1. **[bloqueante|importante|sugestão|nit]** `caminho/arquivo.ext:linha` — <título curto>
   - **Evidência:** <o que no código mostra o problema>
   - **Correção:** <o que mudar, com snippet se ajudar>

### Nota
NOTA: <inteiro de 0 a 10>/10 — <1–2 frases justificando pela escala de references/scoring.md>

### Notas dos commits (só o sentinela, só em PR)
| Commit | Nota | Motivo |
|---|---|---|
| `abc1234` | 8/10 | mensagem clara, mas mistura refactor com feature |

### Voto
APROVAR | APROVAR COM RESSALVAS | MUDANÇAS NECESSÁRIAS — <1 frase de justificativa>
```

Regras:
- Se não houver achados, escreva `Nenhum achado.` na seção Achados.
- A linha `NOTA: X/10` é lida por script: mantenha exatamente esse formato, com número inteiro.
- A nota precisa ser coerente com os achados (ex.: um bloqueante seu ⇒ nota ≤ 4).
- Quem não é sentinela, ou quando o alvo é um commit, omite a seção "Notas dos commits".
