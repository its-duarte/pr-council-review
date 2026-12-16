#!/usr/bin/env bash
# Hook PostToolUse do Claude Code: quando o próprio Claude roda `git commit` ou `gh pr create`,
# injeta um lembrete para ele executar a skill pr-council-review no alvo recém-criado.
# Registrado em .claude/settings.json (veja settings.snippet.json).
input="$(cat)"
cmd="$(jq -r '.tool_input.command // ""' <<<"$input")"

if grep -qE '(^|[;&| ])gh pr create' <<<"$cmd"; then
  msg="Um PR acabou de ser criado. Execute agora a skill pr-council-review no PR do branch atual (gh pr view --json number) e publique o review no GitHub."
elif grep -qE '(^|[;&| ])git commit' <<<"$cmd" && ! grep -q 'skip council' <<<"$cmd"; then
  msg="Um commit acabou de ser criado. Execute agora a skill pr-council-review no commit HEAD (se já houver PR aberto para este branch, revise o PR)."
else
  exit 0
fi

jq -n --arg m "$msg" '{hookSpecificOutput: {hookEventName: "PostToolUse", additionalContext: $m}}'
