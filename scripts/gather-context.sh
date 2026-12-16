#!/usr/bin/env bash
# Gera .council/<alvo>/context.md com metadados + diff do PR ou commit.
# Uso: gather-context.sh --pr <N> | --commit <SHA>
# Imprime o caminho do context.md no stdout.
set -euo pipefail
source "$(dirname "$0")/lib.sh"
need git; need jq

parse_target "$@"
OUT="$(target_dir "$TARGET_SLUG")"
CTX="$OUT/context.md"
RAW="$OUT/diff.raw"

MAX_LINES="$(cfg '.review.max_diff_lines // 4000')"
mapfile -t IGNORE < <(cfg '.review.ignore_paths // [] | .[]')

# Remove do diff os arquivos que batem com review.ignore_paths
filter_diff() {
  local line file skip=0 pat
  while IFS= read -r line || [[ -n "$line" ]]; do
    if [[ "$line" == "diff --git "* ]]; then
      file="${line##* b/}"; skip=0
      for pat in "${IGNORE[@]}"; do
        # shellcheck disable=SC2053
        [[ "$file" == $pat || "${file##*/}" == $pat ]] && { skip=1; break; }
      done
    fi
    (( skip )) || printf '%s\n' "$line"
  done
}

{
  if [[ "$TARGET_KIND" == pr ]]; then
    need gh
    META="$(gh pr view "$TARGET_ID" --json number,title,body,author,baseRefName,headRefName,url,additions,deletions,changedFiles)"
    echo "# Contexto do review — PR #$TARGET_ID"
    echo
    jq -r '"- **Título:** \(.title)\n- **Autor:** \(.author.login)\n- **Branch:** \(.headRefName) → \(.baseRefName)\n- **URL:** \(.url)\n- **Tamanho:** +\(.additions) −\(.deletions) em \(.changedFiles) arquivos\n\n## Descrição do PR\n\n\(.body // "(sem descrição)")"' <<<"$META"
    echo
    echo "## Commits"
    echo '```'
    gh pr view "$TARGET_ID" --json commits -q '.commits[] | "\(.oid[0:7]) \(.messageHeadline)"'
    echo '```'
    gh pr diff "$TARGET_ID" > "$RAW"
  else
    echo "# Contexto do review — commit ${TARGET_ID:0:7}"
    echo
    git show -s --format='- **Assunto:** %s%n- **Autor:** %an%n- **Data:** %ad%n- **SHA:** %H%n%n## Mensagem completa%n%n%B' "$TARGET_ID"
    git show --format= "$TARGET_ID" > "$RAW"
  fi

  echo
  echo "## Arquivos alterados"
  echo '```'
  grep '^diff --git ' "$RAW" | sed 's|.* b/||' || true
  echo '```'

  FILTERED="$(filter_diff < "$RAW")"
  TOTAL="$(printf '%s\n' "$FILTERED" | wc -l)"
  echo
  echo "## Diff"
  if (( ${#IGNORE[@]} )); then echo "_Ignorados: ${IGNORE[*]}_"; fi
  echo '```diff'
  head -n "$MAX_LINES" <<<"$FILTERED"
  echo '```'
  if (( TOTAL > MAX_LINES )); then
    echo
    echo "> ⚠️ Diff truncado: mostrando $MAX_LINES de $TOTAL linhas. Abra os arquivos no repositório para ver o resto."
  fi
} > "$CTX"

info "contexto salvo em $CTX"
echo "$CTX"
