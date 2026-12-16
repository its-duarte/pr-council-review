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

### Voto
APROVAR | APROVAR COM RESSALVAS | MUDANÇAS NECESSÁRIAS — <1 frase de justificativa>
```

Se não houver achados, escreva `Nenhum achado.` na seção Achados.
