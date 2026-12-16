#!/usr/bin/env bash
# Instala a skill pr-council-review num repositório.
# Uso: ./install.sh --repo <caminho> --ide claude|cursor|codex|vscode|antigravity|all [--hook] [--action]
#   --hook    instala o git hook post-commit (council automático a cada commit)
#   --action  copia o workflow do GitHub Actions (council automático em PRs e pushes)
set -euo pipefail
SRC="$(cd "$(dirname "$0")" && pwd)"
REPO="" IDES=() HOOK=0 ACTION=0
while (( $# )); do
  case "$1" in
    --repo) REPO="$2"; shift 2 ;;
    --ide)  [[ "$2" == all ]] && IDES=(claude cursor codex vscode antigravity) || IDES+=("$2"); shift 2 ;;
    --hook) HOOK=1; shift ;;
    --action) ACTION=1; shift ;;
    *) echo "opção desconhecida: $1" >&2; exit 1 ;;
  esac
done
[[ -n "$REPO" && ${#IDES[@]} -gt 0 ]] || { sed -n '2,6p' "$0"; exit 1; }
REPO="$(cd "$REPO" && git rev-parse --show-toplevel)"

skill_dir_for() {
  case "$1" in
    claude) echo .claude/skills/pr-council-review ;;
    cursor) echo .cursor/skills/pr-council-review ;;
    codex)  echo .agents/skills/pr-council-review ;;
    vscode) echo .github/skills/pr-council-review ;;
    antigravity) echo .agent/skills/pr-council-review ;;
    *) echo "IDE desconhecido: $1" >&2; exit 1 ;;
  esac
}

# Uma cópia real (primeiro IDE) + symlinks para os demais: uma só config para todos.
PRIMARY="$(skill_dir_for "${IDES[0]}")"
mkdir -p "$REPO/$(dirname "$PRIMARY")"
rm -rf "${REPO:?}/$PRIMARY"
cp -R "$SRC" "$REPO/$PRIMARY"
rm -rf "$REPO/$PRIMARY/.git"
chmod +x "$REPO/$PRIMARY"/scripts/*.sh "$REPO/$PRIMARY"/hooks/* "$REPO/$PRIMARY"/adapters/claude-code/*.sh "$REPO/$PRIMARY/install.sh"
echo "✔ skill em $PRIMARY"

for ide in "${IDES[@]}"; do
  d="$(skill_dir_for "$ide")"
  if [[ "$d" != "$PRIMARY" ]]; then
    mkdir -p "$REPO/$(dirname "$d")"; rm -rf "${REPO:?}/$d"
    ln -s "$(realpath --relative-to="$REPO/$(dirname "$d")" "$REPO/$PRIMARY")" "$REPO/$d"
    echo "✔ link $d → $PRIMARY"
  fi
  case "$ide" in
    claude)
      mkdir -p "$REPO/.claude/agents"; cp "$SRC"/adapters/claude-code/agents/*.md "$REPO/.claude/agents/"
      echo "✔ subagentes council-* em .claude/agents/"
      echo "  ➜ para o Claude rodar a skill sozinho após commits, mescle adapters/claude-code/settings.snippet.json em .claude/settings.json" ;;
    cursor)
      mkdir -p "$REPO/.cursor/rules" "$REPO/.cursor/agents"
      cp "$SRC/adapters/cursor/pr-council.mdc" "$REPO/.cursor/rules/"
      cp "$SRC"/adapters/cursor/agents/*.md "$REPO/.cursor/agents/"
      echo "✔ regra e subagentes do Cursor" ;;
    codex)
      touch "$REPO/AGENTS.md"
      grep -q 'Council review de PR/commit' "$REPO/AGENTS.md" || { echo; cat "$SRC/adapters/codex/AGENTS.snippet.md"; } >> "$REPO/AGENTS.md"
      echo "✔ AGENTS.md atualizado" ;;
    vscode)
      mkdir -p "$REPO/.github/prompts"; cp "$SRC/adapters/vscode/council-review.prompt.md" "$REPO/.github/prompts/"
      echo "✔ prompt file em .github/prompts/" ;;
    antigravity)
      mkdir -p "$REPO/.agent/workflows"; cp "$SRC/adapters/antigravity/council-review.md" "$REPO/.agent/workflows/"
      echo "✔ workflow em .agent/workflows/" ;;
  esac
done

# Perfil padrão: claude se só Claude Code foi escolhido, senão multi-vendor
if [[ "${IDES[*]}" != "claude" ]]; then
  tmp="$(mktemp)"; jq '.active_profile="multi-vendor"' "$REPO/$PRIMARY/council.config.json" > "$tmp" && mv "$tmp" "$REPO/$PRIMARY/council.config.json"
fi

grep -qxF '.council/' "$REPO/.gitignore" 2>/dev/null || echo '.council/' >> "$REPO/.gitignore"

if (( HOOK )); then
  HOOKS_DIR="$(git -C "$REPO" rev-parse --git-path hooks)"; [[ "$HOOKS_DIR" = /* ]] || HOOKS_DIR="$REPO/$HOOKS_DIR"
  mkdir -p "$HOOKS_DIR"
  [[ -e "$HOOKS_DIR/post-commit" ]] && mv "$HOOKS_DIR/post-commit" "$HOOKS_DIR/post-commit.bak" && echo "  (post-commit antigo salvo como .bak)"
  cp "$SRC/hooks/post-commit" "$HOOKS_DIR/post-commit"; chmod +x "$HOOKS_DIR/post-commit"
  echo "$REPO/$PRIMARY" > "$REPO/.council-skill-path"
  grep -qxF '.council-skill-path' "$REPO/.gitignore" || echo '.council-skill-path' >> "$REPO/.gitignore"
  echo "✔ git hook post-commit instalado"
fi

if (( ACTION )); then
  mkdir -p "$REPO/.github/workflows"
  sed "s#COUNCIL_SKILL_DIR: .claude/skills/pr-council-review#COUNCIL_SKILL_DIR: $PRIMARY#" \
    "$SRC/workflows/pr-council.yml" > "$REPO/.github/workflows/pr-council.yml"
  echo "✔ workflow .github/workflows/pr-council.yml (adicione o secret da API do provedor no GitHub)"
fi

echo
echo "Pronto. Ajuste os modelos em $PRIMARY/council.config.json (qualquer modelo serve)."
