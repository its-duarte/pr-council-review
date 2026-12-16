#!/usr/bin/env bash
# Extrai a nota final (0–10) de um review.md do council. Imprime só o número (ex.: 7.5).
# Uso: score.sh <review.md>     · sai com código 1 se não encontrar a nota.
set -euo pipefail
line="$(grep -m1 -E '^#+ *Nota do council' "${1:?informe o review.md}" || true)"
n="$(grep -oE '[0-9]+([.,][0-9]+)?/10' <<<"$line" | head -n1 | cut -d/ -f1 | tr , .)"
[[ -n "$n" ]] || exit 1
echo "$n"
