#!/usr/bin/env bash
# Publica o review do council no GitHub.
#   post-review.sh --pr <N> <review.md>
#   post-review.sh --commit <SHA> <review.md> [--wait <seg>]   # espera o commit chegar ao remoto
#   post-review.sh --flush                                     # publica a fila .council/pending/
# PR com evento COMMENT: cria OU atualiza o comentário marcado com <!-- pr-council-review -->.
# Commit: comentário no commit (precisa que o commit já esteja no GitHub; senão vai para a fila).
set -euo pipefail
source "$(dirname "$0")/lib.sh"
need gh; need jq; need git
gh auth status >/dev/null 2>&1 || die "gh não autenticado (rode 'gh auth login' ou defina GH_TOKEN)"

MARKER='<!-- pr-council-review -->'
PENDING="$(repo_root)/.council/pending"

commit_on_remote() { gh api "repos/{owner}/{repo}/commits/$1" --silent >/dev/null 2>&1; }

post_commit() { # sha file
  gh api -X POST "repos/{owner}/{repo}/commits/$1/comments" -F "body=@$2" -q .html_url
}

post_pr() { # n file
  local n="$1" file="$2" event blocker
  event="$(cfg '.review.pr_review_event // "COMMENT"')"
  blocker="$(cfg '.review.request_changes_on_blocker // false')"
  if [[ "$blocker" == true ]] && grep -qiE '^\*\*Veredito:\*\*.*MUDANÇAS NECESSÁRIAS' "$file"; then
    event=REQUEST_CHANGES
  fi
  # Nota abaixo de scoring.min_score => request changes (se scoring.request_changes_below_min=true)
  local score min
  score="$("$SKILL_DIR/scripts/score.sh" "$file" 2>/dev/null || true)"
  min="$(cfg '.scoring.min_score // 7')"
  if [[ "$(cfg '.scoring.request_changes_below_min // false')" == true && -n "$score" ]] \
     && LC_ALL=C awk -v s="$score" -v m="$min" 'BEGIN{exit !(s<m)}'; then
    info "nota $score < mínimo $min — publicando como request changes"
    event=REQUEST_CHANGES
  fi

  case "$event" in
    REQUEST_CHANGES) gh pr review "$n" --request-changes -F "$file"; return ;;
    APPROVE)         gh pr review "$n" --approve -F "$file"; return ;;
  esac

  # COMMENT: upsert de um comentário único no PR
  local me id
  me="$(gh api user -q .login)"
  id="$(gh api "repos/{owner}/{repo}/issues/$n/comments" --paginate \
        -q ".[] | select(.user.login==\"$me\" and (.body | contains(\"$MARKER\"))) | .id" | tail -n1)"
  if [[ -n "$id" ]]; then
    gh api -X PATCH "repos/{owner}/{repo}/issues/comments/$id" -F "body=@$file" -q .html_url
  else
    gh api -X POST "repos/{owner}/{repo}/issues/$n/comments" -F "body=@$file" -q .html_url
  fi
}

flush() {
  [[ -d "$PENDING" ]] || { info "fila vazia"; return; }
  local f sha
  for f in "$PENDING"/*.md; do
    [[ -e "$f" ]] || continue
    sha="$(basename "$f" .md)"
    if commit_on_remote "$sha"; then
      post_commit "$sha" "$f" && rm -f "$f" && info "publicado review pendente de ${sha:0:7}"
    else
      info "${sha:0:7} ainda não está no remoto — continua na fila"
    fi
  done
}

case "${1:-}" in
  --flush) flush ;;
  --pr)
    [[ -f "${3:-}" ]] || die "arquivo de review não encontrado: ${3:-}"
    url="$(post_pr "$2" "$3")"; info "publicado no PR #$2 ${url}"; echo "$url"
    flush ;;
  --commit)
    [[ -f "${3:-}" ]] || die "arquivo de review não encontrado: ${3:-}"
    sha="$(git rev-parse --verify "$2^{commit}")"; WAIT=0
    [[ "${4:-}" == --wait ]] && WAIT="${5:-0}"
    deadline=$(( SECONDS + WAIT ))
    until commit_on_remote "$sha"; do
      if (( SECONDS >= deadline )); then
        mkdir -p "$PENDING"; cp "$3" "$PENDING/$sha.md"
        info "commit ${sha:0:7} ainda não foi enviado ao GitHub — review na fila ($PENDING). Será publicado no próximo 'post-review.sh --flush' ou review."
        exit 0
      fi
      sleep 15
    done
    url="$(post_commit "$sha" "$3")"; info "publicado no commit ${sha:0:7} ${url}"; echo "$url"
    flush ;;
  *) die "uso: post-review.sh --pr <N> <arquivo> | --commit <SHA> <arquivo> [--wait <seg>] | --flush" ;;
esac
