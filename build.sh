#!/bin/bash
# Builds green-terminal.json from src/: the palette, the base CSS and the
# status-line CSS, with the threshold colour rules generated in place of the
# @@THRESHOLDS@@ marker.
set -euo pipefail
cd "$(dirname "$0")"

# One selector per usage percentage: T3 labels the rows "Weekly: 37% left" and
# "Context: 14% used", and CSS can only match on that text, not compare numbers.
sel() {
    local suffix=$1; shift
    local out=""
    for n in "$@"; do
        out="$out,\n.dark [data-thread-details-card] [aria-label\$=\": ${n}% ${suffix}\"]"
    done
    printf "%b" "${out#,\\n}"
}

thresholds=$(mktemp)
trap 'rm -f "$thresholds"' EXIT
{
    # Usage rows count what's left: red at 90%+ used (0-10% left), yellow at 70-89% used.
    printf '%s {\n  --sl: var(--sl-yellow);\n}\n' "$(sel left $(seq 11 30))"
    printf '%s {\n  --sl: var(--sl-red);\n}\n' "$(sel left $(seq 0 10))"
    # Context counts what's used.
    printf '%s {\n  --sl: var(--sl-yellow);\n}\n' "$(sel used $(seq 70 89))"
    printf '%s {\n  --sl: var(--sl-red);\n}\n' "$(sel used $(seq 90 100))"
} > "$thresholds"

css=$(mktemp)
trap 'rm -f "$thresholds" "$css"' EXIT
{
    cat src/base.css
    awk 'FNR==NR { t = t $0 "\n"; next } /\/\*@@THRESHOLDS@@\*\// { printf "%s", t; next } { print }' \
        "$thresholds" src/statusline.css
} > "$css"

jq --rawfile css "$css" '. + {css: $css}' src/palette.json > green-terminal.json
echo "Wrote green-terminal.json ($(wc -c < green-terminal.json | tr -d ' ') bytes)"
