#!/usr/bin/env bash
# Runner HEADLESS do council (hooks de git, CI, ou IDEs sem subagentes).
# Cada membro é executado com o 'cmd' do council.config.json: qualquer comando
# que leia o prompt no stdin e escreva a resposta no stdout (claude -p, codex exec,
# cursor-agent -p, ollama run, llm -m ...). Os membros rodam em paralelo.
#
# Uso: run-council.sh --pr <N> | --commit <SHA>
#        [--profile <nome>] [--no-post] [--wait-post <seg>] [--member-timeout <seg>]
set -euo pipefail
source "$(dirname "$0")/lib.sh"
need jq; need git

ARGS=("$1" "${2:-}"); shift 2 || die "informe --pr <N> ou --commit <SHA>"
POST=1; WAIT_POST=0; MEMBER_TIMEOUT="${COUNCIL_MEMBER_TIMEOUT:-900}"
while (( $# )); do
  case "$1" in
    --profile)        export COUNCIL_PROFILE="$2"; shift 2 ;;
    --no-post)        POST=0; shift ;;
    --wait-post)      WAIT_POST="$2"; shift 2 ;;
    --member-timeout) MEMBER_TIMEOUT="$2"; shift 2 ;;
    *) die "opção desconhecida: $1" ;;
  esac
done

parse_target "${ARGS[@]}"
OUT="$(target_dir "$TARGET_SLUG")"
PROFILE="$(profile_json)"
CHAIR="$(jq -r '.chair' <<<"$PROFILE")"
info "perfil '$(active_profile)' · alvo $TARGET_SLUG · presidente '$CHAIR'"

# 1. Contexto ------------------------------------------------------------------
CTX="$("$SKILL_DIR/scripts/gather-context.sh" "${ARGS[@]}")"

# 2. Testes compartilhados (opcional) ------------------------------------------
TEST_CMD="$(cfg '.review.test_command // ""')"
TESTS_MD="$OUT/tests.md"
: > "$TESTS_MD"
if [[ -n "$TEST_CMD" ]]; then
  info "rodando testes: $TEST_CMD"
  T_OUT="$OUT/tests.log"; set +e
  (cd "$(repo_root)" && timeout "$(cfg '.review.test_timeout_seconds // 600')" bash -c "$TEST_CMD") > "$T_OUT" 2>&1
  T_RC=$?; set -e
  {
    echo "## Testes executados pelo runner (compartilhados com todos os membros)"
    echo "- Comando: \`$TEST_CMD\`"
    echo "- Exit code: $T_RC ($([[ $T_RC == 0 ]] && echo 'passou' || echo 'FALHOU'))"
    echo '```'; tail -n 80 "$T_OUT"; echo '```'
  } > "$TESTS_MD"
fi

# 3. Membros em paralelo ---------------------------------------------------------
build_member_prompt() { # id model role
  cat <<EOF
Você é o membro "$1" (modelo $2) de um council de code review. Seu papel é **$3**.
Idioma da resposta: $(cfg '.review.language // "pt-BR"').
Trabalhe de forma independente. Não invente arquivos ou linhas: cite apenas o que está no diff/contexto.
Se você tiver ferramentas para ler arquivos e rodar comandos neste repositório, use-as para confirmar achados
e rodar testes relevantes (nunca faça commit/push). Se não tiver, diga "(nenhum)" na tabela de testes.

=== PAPÉIS E SEVERIDADES ===
$(cat "$SKILL_DIR/references/reviewer-roles.md")

=== ESCALA DE NOTAS (0 a 10) ===
$(cat "$SKILL_DIR/references/scoring.md")

=== FORMATO OBRIGATÓRIO DA SUA RESPOSTA ===
$(cat "$SKILL_DIR/references/member-output.md")

=== CONTEXTO DO PR/COMMIT ===
$(cat "$CTX")

$(cat "$TESTS_MD")
EOF
}

rm -f "$OUT"/member-*.md "$OUT"/member-*.err "$OUT/review.md"
declare -A PIDS=()
while IFS=$'\t' read -r id model role cmd; do
  build_member_prompt "$id" "$model" "$role" > "$OUT/prompt-$id.md"
  info "convocando $id ($model, $role)"
  ( cd "$(repo_root)" && timeout "$MEMBER_TIMEOUT" bash -c "$cmd" < "$OUT/prompt-$id.md" > "$OUT/member-$id.md" 2> "$OUT/member-$id.err" ) &
  PIDS[$id]=$!
done < <(jq -r '.members[] | [.id, .model, .role, .cmd] | @tsv' <<<"$PROFILE")

OK=0
for id in "${!PIDS[@]}"; do
  if wait "${PIDS[$id]}" && [[ -s "$OUT/member-$id.md" ]]; then
    OK=$((OK+1)); info "$id concluiu"
  else
    info "$id FALHOU (veja $OUT/member-$id.err)"
    printf '## MEMBRO: %s\n\n⚠️ Este membro falhou ou não respondeu. Erro:\n```\n%s\n```\n' \
      "$id" "$(tail -n 20 "$OUT/member-$id.err" 2>/dev/null)" > "$OUT/member-$id.md"
  fi
done
(( OK > 0 )) || die "nenhum membro do council respondeu — confira os 'cmd' em $(config_path)"

# 3b. Nota base = média ponderada das notas dos membros (references/scoring.md) --------
SCORES_TSV="$OUT/scores.tsv"; : > "$SCORES_TSV"
while IFS=$'\t' read -r id role; do
  s="$(grep -oE '^NOTA: *[0-9]+([.,][0-9]+)?/10' "$OUT/member-$id.md" 2>/dev/null | head -n1 | grep -oE '[0-9]+([.,][0-9]+)?' | head -n1 | tr , .)"
  w="$(cfg ".scoring.weights.\"$role\" // 1")"
  [[ -n "$s" ]] && printf '%s\t%s\t%s\t%s\n' "$id" "$role" "$s" "$w" >> "$SCORES_TSV"
done < <(jq -r '.members[] | [.id, .role] | @tsv' <<<"$PROFILE")
if [[ -s "$SCORES_TSV" ]]; then
  BASE_SCORE="$(LC_ALL=C awk -F'\t' '{s+=$3*$4; w+=$4} END {printf "%.1f", (w>0 ? s/w : 0)}' "$SCORES_TSV")"
  BASE_CALC="$(LC_ALL=C awk -F'\t' '{printf "%s%s=%s×%s", (NR>1?" + ":""), $1, $3, $4}' "$SCORES_TSV")"
  info "nota base: $BASE_SCORE/10 ($BASE_CALC)"
else
  BASE_SCORE=""; BASE_CALC=""
  info "nenhum membro devolveu 'NOTA: X/10' — o presidente vai estimar a nota"
fi

# 4. Presidente consolida -----------------------------------------------------------
CHAIR_CMD="$(jq -r --arg c "$CHAIR" '.members[] | select(.id==$c) | .cmd' <<<"$PROFILE")"
[[ -n "$CHAIR_CMD" ]] || die "presidente '$CHAIR' não está na lista de membros"
COUNCIL_LINE="$(jq -r '[.members[] | "\(.model) (\(.role)\(if .id == "'"$CHAIR"'" then ", presidente" else "" end))"] | join(" · ")' <<<"$PROFILE")"

{
  cat <<EOF
Você é o PRESIDENTE do council de code review. Abaixo estão as análises independentes de cada membro.
Sua tarefa:
1. Agrupar achados duplicados e marcar consenso (2+ membros) vs voto isolado.
2. Validar contra o diff os achados isolados de severidade alta; descartar falsos positivos explicando o motivo.
3. Calcular a nota final 0–10 pela escala abaixo: parta da NOTA BASE e aplique os tetos
   (scoring.caps: $(cfg '.scoring.caps // {} | to_entries | map("\(.key) máx. \(.value)") | join(", ")')).
4. Decidir o veredito pela nota e pelos achados (nota < $(cfg '.scoring.min_score // 7') ou bloqueante confirmado => MUDANÇAS NECESSÁRIAS).
5. Responder SOMENTE com o comentário final no template abaixo (sem texto antes/depois, sem cercas \`\`\` em volta).
Composição do council: $COUNCIL_LINE
Modo de execução: headless ($OK de $(jq '.members|length' <<<"$PROFILE") membros responderam).
Idioma: $(cfg '.review.language // "pt-BR"').

Tipo de alvo: $TARGET_KIND$([[ "$TARGET_KIND" == commit ]] && echo " (remova a seção 'Notas dos commits')").
NOTA BASE calculada pelo runner: ${BASE_SCORE:-indisponível}/10 ${BASE_CALC:+(pesos: $BASE_CALC)}

=== ESCALA DE NOTAS ===
$(cat "$SKILL_DIR/references/scoring.md")

=== TEMPLATE ===
$(cat "$SKILL_DIR/references/comment-template.md")

=== CONTEXTO ===
$(cat "$CTX")

$(cat "$TESTS_MD")

=== ANÁLISES DOS MEMBROS ===
EOF
  for f in "$OUT"/member-*.md; do cat "$f"; echo; echo '---'; done
} > "$OUT/prompt-chair.md"

info "presidente '$CHAIR' deliberando"
( cd "$(repo_root)" && timeout "$MEMBER_TIMEOUT" bash -c "$CHAIR_CMD" < "$OUT/prompt-chair.md" > "$OUT/review.md" 2> "$OUT/chair.err" ) \
  || die "presidente falhou (veja $OUT/chair.err)"
[[ -s "$OUT/review.md" ]] || die "presidente não gerou resposta"

# Garante o marcador usado para atualizar o comentário em vez de duplicar
if ! grep -q '<!-- pr-council-review -->' "$OUT/review.md"; then
  { echo '<!-- pr-council-review -->'; cat "$OUT/review.md"; } > "$OUT/review.tmp" && mv "$OUT/review.tmp" "$OUT/review.md"
fi
info "review salvo em $OUT/review.md"

FINAL_SCORE="$("$SKILL_DIR/scripts/score.sh" "$OUT/review.md" || true)"
if [[ -n "$FINAL_SCORE" ]]; then
  echo "$FINAL_SCORE" > "$OUT/score.txt"
  info "nota final do council: $FINAL_SCORE/10 (base ${BASE_SCORE:-?})"
else
  info "aviso: não encontrei a linha '### Nota do council: X/10' no review"
fi

# 5. Publicar -----------------------------------------------------------------
if (( POST )) && [[ "$(cfg '.review.post_to_github')" != "false" ]]; then
  if [[ "$TARGET_KIND" == pr ]]; then
    "$SKILL_DIR/scripts/post-review.sh" --pr "$TARGET_ID" "$OUT/review.md"
  else
    "$SKILL_DIR/scripts/post-review.sh" --commit "$TARGET_ID" "$OUT/review.md" --wait "$WAIT_POST"
  fi
else
  info "publicação desativada — review apenas local"
fi
echo "$OUT/review.md"
