#!/bin/bash
# Rebuild ../pdf/研究概要_<ID>.pdf from 研究概要.html (A4 portrait, must stay 4 pages, about 2 MB or less).
#   bash build.sh            -> ../pdf/研究概要_DS8005051.pdf
#   bash build.sh OTHER_ID   -> ../pdf/研究概要_OTHER_ID.pdf
# Needs Chrome or Edge, and the Yu Mincho / Yu Gothic fonts that ship with Windows.
set -euo pipefail
cd "$(dirname "$0")"
id="${1:-DS8005051}"
mkdir -p ../pdf
pdf="$(cd ../pdf && pwd)/研究概要_${id}.pdf"

chrome="${CHROME:-}"
for c in "/c/Program Files/Google/Chrome/Application/chrome.exe" \
         "/c/Program Files (x86)/Microsoft/Edge/Application/msedge.exe" \
         "/c/Program Files/Microsoft/Edge/Application/msedge.exe"; do
  if [ -z "$chrome" ] && [ -x "$c" ]; then chrome="$c"; fi
done
[ -n "$chrome" ] || { echo "Chrome or Edge not found; set CHROME=/path/to/browser" >&2; exit 1; }

native() { if command -v cygpath >/dev/null 2>&1; then cygpath -m "$1"; else printf '%s' "$1"; fi; }
profile="$(mktemp -d)"
trap 'rm -rf "$profile"' EXIT

# Print from an ASCII-named copy: a non-ASCII file URL is not reliable on every setup.
cp "研究概要.html" "$profile/summary.html"
src="$(native "$profile/summary.html")"
tmp="$profile/out.pdf"
"$chrome" --headless --disable-gpu --no-pdf-header-footer --user-data-dir="$(native "$profile/ud")" \
  --virtual-time-budget=10000 --print-to-pdf="$(native "$tmp")" "file:///${src// /%20}" >/dev/null 2>&1
prev=-1
for _ in $(seq 60); do
  size=$( [ -f "$tmp" ] && wc -c < "$tmp" | tr -d ' ' || echo 0 )
  if [ "$size" -gt 0 ] && [ "$size" = "$prev" ]; then break; fi
  prev=$size; sleep 0.5
done
cp "$tmp" "$pdf"
pages=$(python -c "import fitz,sys; print(len(fitz.open(sys.argv[1])))" "$(native "$pdf")" 2>/dev/null || echo "?")
echo "wrote $pdf ($pages pages, $(wc -c < "$pdf" | tr -d ' ') bytes)"
[ "$pages" = "4" ] || echo "WARNING: expected 4 pages" >&2
