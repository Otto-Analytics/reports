#!/bin/zsh
#
# Otto Analytics — one-command report publisher
#
# Usage:
#   ./publish.sh <slug> "<TICKER>" "<Company Name>" [path-to-pdf]
#
# Examples:
#   ./publish.sh nvda "NVDA" "NVIDIA Corporation" ~/Downloads/Otto_Analytics___NVDA_Research_Note.pdf
#   ./publish.sh nvda "NVDA" "NVIDIA Corporation"     # auto-finds newest matching PDF in ~/Downloads
#
# What it does: copies the PDF into reports/<slug>.pdf, registers the slug in
# viewer.html, adds a card to index.html (newest first), commits, and pushes.
# Run it from inside the reports repo directory.
#
# A deterministic QA gate (publish-qa.js) runs first and blocks publishing of a
# memo that would render broken. Override with SKIP_QA=1 for genuine edge cases.
#
set -e

# ── Args ──
SLUG="$1"
TICKER="$2"
COMPANY="$3"
PDF="$4"

if [ -z "$SLUG" ] || [ -z "$TICKER" ] || [ -z "$COMPANY" ]; then
  echo "Usage: ./publish.sh <slug> \"<TICKER>\" \"<Company Name>\" [path-to-pdf]"
  echo "Example: ./publish.sh nvda \"NVDA\" \"NVIDIA Corporation\""
  exit 1
fi

# ── Confirm we're in the repo root ──
if [ ! -f "index.html" ] || [ ! -f "viewer.html" ]; then
  echo "ERROR: run this from inside the reports repo (where index.html and viewer.html live)."
  exit 1
fi

# ── Pre-flight QA gate: refuse to publish a memo that would render broken ──
# Runs the deterministic gate (publish-qa.js) against the filed run for this
# ticker BEFORE any file is copied, registered, committed, or pushed. Mirrors
# server.js parseMemo(), so a pass here means the live renderer will not choke.
# Override for genuine edge cases with:  SKIP_QA=1 ./publish.sh ...
QA_SCRIPT="$HOME/.openclaw/workspace/mission-control/publish-qa.js"
if [ "${SKIP_QA:-0}" = "1" ]; then
  echo "• SKIP_QA=1 set — bypassing QA gate (override)."
elif [ -f "$QA_SCRIPT" ]; then
  echo "── Running publish QA gate for $TICKER ──"
  if ! node "$QA_SCRIPT" "$TICKER"; then
    echo "ERROR: $TICKER failed the QA gate. Nothing published."
    echo "Fix the memo and re-run, or override with SKIP_QA=1 if you are certain."
    exit 1
  fi
else
  echo "WARNING: QA script not found at $QA_SCRIPT — publishing without the gate."
fi

# ── Find the PDF if not given: newest in ~/Downloads matching the ticker ──
if [ -z "$PDF" ]; then
  PDF=$(ls -t ~/Downloads/*"$TICKER"*.pdf 2>/dev/null | head -1)
  if [ -z "$PDF" ]; then
    echo "ERROR: no PDF given and none matching '$TICKER' found in ~/Downloads."
    echo "Pass the path explicitly as the 4th argument."
    exit 1
  fi
  echo "Using PDF: $PDF"
fi

if [ ! -f "$PDF" ]; then
  echo "ERROR: PDF not found at: $PDF"
  exit 1
fi

# ── Guard: refuse to overwrite an already-published slug without confirmation ──
if [ -f "reports/$SLUG.pdf" ]; then
  echo "WARNING: reports/$SLUG.pdf already exists (republishing '$SLUG')."
  echo -n "Continue and overwrite? [y/N] "
  read confirm
  if [ "$confirm" != "y" ] && [ "$confirm" != "Y" ]; then
    echo "Aborted."
    exit 1
  fi
fi

TODAY=$(date "+%B %d, %Y")

# ── Step 1: copy the PDF ──
mkdir -p reports
cp "$PDF" "reports/$SLUG.pdf"
echo "✓ copied PDF → reports/$SLUG.pdf"

# ── Step 2: register slug in viewer.html (only if not already present) ──
if grep -q "$SLUG: 'reports/$SLUG.pdf'" viewer.html; then
  echo "• slug already in viewer.html, skipping"
else
  # insert a new line after the "var REPORTS = {" line
  perl -0pi -e "s/(var REPORTS = \{\n)/\$1    $SLUG: 'reports\/$SLUG.pdf',\n/" viewer.html
  echo "✓ registered slug in viewer.html"
fi

# ── Step 3: add a card to index.html (newest first, right after reports-label div) ──
if grep -q "viewer.html?r=$SLUG" index.html; then
  echo "• card already in index.html, skipping"
else
  CARD="    <a class=\"card\" href=\"viewer.html?r=$SLUG\">\n      <div class=\"card-top\">\n        <span class=\"ticker\">$TICKER<\/span>\n        <span class=\"company\">$COMPANY<\/span>\n      <\/div>\n      <div class=\"meta\">Investment Memorandum \xc2\xb7 $TODAY \&nbsp;\xc2\xb7\&nbsp; <span class=\"arrow\">Read note \xe2\x86\x92<\/span><\/div>\n    <\/a>\n\n"
  perl -0pi -e "s/(<div class=\"reports-label\">Published Notes<\/div>\n)/\$1\n$CARD/" index.html
  echo "✓ added card to index.html"
fi

# ── Step 4: commit and push ──
git add -A
git commit -m "Publish $TICKER research note"
git push
echo ""
echo "✓ Published. Live shortly at https://otto-analytics.github.io/reports/"
