# Notas de 0 a 10

Todo commit e todo PR recebem uma **nota final de 0 a 10**, com uma casa decimal. Ela é
calculada em três passos.

## 1. Cada membro dá a sua nota (inteira, 0–10)

A nota avalia a mudança **pela lente do papel do membro**, usando a mesma escala:

| Nota | Significado |
|---|---|
| 10 | Exemplar: nada a mudar, poderia servir de referência para o time |
| 9 | Excelente: só nits |
| 8 | Bom: algumas sugestões, nenhum problema importante |
| 7 | Aceitável: 1–2 pontos importantes pequenos |
| 5–6 | Precisa de ajustes: pontos importantes que afetam comportamento ou manutenção |
| 3–4 | Tem bloqueante: bug, falha de segurança ou quebra |
| 0–2 | Grave: quebra produção, perda de dados ou falha de segurança crítica |

O que cada papel pesa:

| Papel | Critérios |
|---|---|
| `architect` | Corretude da lógica, design, impacto em quem chama o código, breaking changes |
| `tester` | Testes existentes passam, cobertura do comportamento novo, casos de borda |
| `sentinel` | Segurança, performance, convenções do repo **e higiene do commit/PR**: mensagem clara, mudança atômica, tamanho razoável, descrição do PR |

## 2. Nota base = média ponderada

Pesos por papel em `council.config.json` → `scoring.weights` (padrão: arquiteto 0,4 ·
testes 0,3 · sentinela 0,3). Membros que falharam ficam fora da média e os pesos dos
outros são redistribuídos. O runner headless calcula essa nota e entrega ao presidente.

## 3. Tetos aplicados pelo presidente

Depois de confirmar os achados, o presidente limita a nota base:

| Situação confirmada | Nota final máxima (`scoring.caps`) |
|---|---|
| 1+ bloqueante | 4,0 |
| 1+ importante | 7,5 |
| Testes do projeto falhando | 5,0 |

Nota final = menor valor entre a nota base e os tetos que se aplicam. O presidente
sempre diz qual teto usou (ou "nenhum").

## Nota → veredito

| Nota final | Veredito |
|---|---|
| ≥ 8,0 e nenhum importante | ✅ APROVADO |
| ≥ `scoring.min_score` (padrão 7,0) | ⚠️ APROVADO COM RESSALVAS |
| < `scoring.min_score` | ❌ MUDANÇAS NECESSÁRIAS |

Ícone da nota no comentário: 🟢 ≥ 8 · 🟡 ≥ `min_score` · 🔴 abaixo de `min_score`.

## Em PR: nota de cada commit

Em PRs, o sentinela também dá uma nota de **higiene** (0–10) para cada commit do PR:
mensagem descreve o que e o porquê, mudança atômica, sem arquivos estranhos.
Essas notas aparecem numa tabela própria e **não** entram na média da nota final.
