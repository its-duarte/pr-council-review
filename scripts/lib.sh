#!/usr/bin/env bash
# Funções compartilhadas pelos scripts do pr-council-review.
# shellcheck disable=SC2034

SKILL_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

die()  { echo "council: erro: $*" >&2; exit 1; }
info() { echo "council: $*" >&2; }

need() { command -v "$1" >/dev/null 2>&1 || die "comando '$1' não encontrado (instale-o)"; }

repo_root() { git rev-parse --show-toplevel 2>/dev/null || die "não estou dentro de um repositório git"; }

# Ordem: $COUNCIL_CONFIG > <repo>/council.config.json > <repo>/.council/config.json > <skill>/council.config.json
config_path() {
  local root; root="$(repo_root)"
  for c in "${COUNCIL_CONFIG:-}" "$root/council.config.json" "$root/.council/config.json" "$SKILL_DIR/council.config.json"; do
    [[ -n "$c" && -f "$c" ]] && { echo "$c"; return; }
  done
  die "council.config.json não encontrado"
}

cfg() { jq -r "$1" "$(config_path)"; }

active_profile() { echo "${COUNCIL_PROFILE:-$(cfg '.active_profile')}"; }

profile_json() {
  local p; p="$(active_profile)"
  jq -e --arg p "$p" '.profiles[$p]' "$(config_path)" 2>/dev/null || die "perfil '$p' não existe em $(config_path)"
}

# Diretório de trabalho de um alvo: pr-12 / commit-abc1234
target_dir() {
  local slug="$1" d
  d="$(repo_root)/.council/$slug"
  mkdir -p "$d"
  # .council nunca deve ir para o git
  local gi; gi="$(repo_root)/.council/.gitignore"
  [[ -f "$gi" ]] || echo '*' > "$gi"
  echo "$d"
}

# Recebe "--pr N" ou "--commit SHA" e define TARGET_KIND, TARGET_ID, TARGET_SLUG
parse_target() {
  case "${1:-}" in
    --pr)     [[ -n "${2:-}" ]] || die "--pr precisa de um número"; TARGET_KIND=pr; TARGET_ID="$2"; TARGET_SLUG="pr-$2" ;;
    --commit) local sha; sha="$(git rev-parse --verify "${2:-HEAD}^{commit}")" || die "commit inválido: ${2:-HEAD}"
              TARGET_KIND=commit; TARGET_ID="$sha"; TARGET_SLUG="commit-${sha:0:7}" ;;
    *) die "informe --pr <N> ou --commit <SHA>" ;;
  esac
}
