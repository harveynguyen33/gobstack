#!/usr/bin/env bash
# t-a11y-ui.sh — the UI/accessibility matrix rows behave, not just wire.
#
# t-verify-red.sh proves each row is WIRED (its check replaced by a failing command reds the
# run). This file proves each row's BODY against throwaway fixture repos, per the engine
# bug-classes: a clean tree passes, a planted violation fails and the message names the file
# and line, and a zero artifact set is a SKIP with its stated reason — never a vacuous pass,
# never a green count over nothing. The UI-01 half lands with the UI-01 row (2026-11-29).
#
#   A11Y-01  every tracked HTML document declares a non-empty lang on <html>
#   UI-01    outline:none/0 requires a focus rule in the same stylesheet   (added with UI-01)
set -uo pipefail

SRC=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
WORK=$(mktemp -d)
fail=0
note() { printf '      %s\n' "$*"; }
check() { if [ "$2" -eq 0 ]; then note "ok   $1"; else note "FAIL $1"; fail=1; fi; }

# fixture <name> — a throwaway repo with the kit installed from source
fixture() {
  mkdir -p "$WORK/$1" && cd "$WORK/$1" || return 1
  git init -q -b main
  git config user.name "Test Runner"
  git config user.email "runner@example.com"
  printf '# fixture\n' > README.md
  git add -A && git commit -q -m "seed"
  bash "$SRC/bin/goblin-install" --target . >/dev/null 2>&1
}
# run <ID> — the row alone; leaves OUT and RC for the want_ helpers
run() { OUT=$(bash .gob/bin/goblin-verify --only "$1" 2>&1); RC=$?; }
# want <label> <verdict> — assert the row's verdict. `--only` maps the builtin's returns to
# run exit codes the way the dispatch does: PASS 0, FAIL 1, SKIP 0-with-a-SKIP verdict line
# (a skip never fails the run — the 3 the builtin returns is the dispatcher's signal).
want() {
  local got
  case "$OUT" in
    "PASS "*|*$'\n'"PASS "*) got=PASS ;;
    "FAIL "*|*$'\n'"FAIL "*) got=FAIL ;;
    "SKIP "*|*$'\n'"SKIP "*) got=SKIP ;;
    *) got="rc$RC" ;;
  esac
  if [ "$got" = "$2" ] && { [ "$2" != FAIL ] || [ "$RC" -eq 1 ]; } \
                   && { [ "$2" != PASS ] && [ "$2" != SKIP ] || [ "$RC" -eq 0 ]; }; then
    note "ok   $1 -> $2"
  else
    note "FAIL $1 -> $got (rc=$RC), wanted $2"; printf '%s\n' "$OUT" | sed 's/^/       | /'; fail=1
  fi
}
# out_has <label> <substring> — assert the message carries it (a named file, a reason, a count)
out_has() {
  case "$OUT" in *"$2"*) note "ok   $1 (message carries: $2)" ;;
    *) note "FAIL $1 — message lacks: $2"; printf '%s\n' "$OUT" | sed 's/^/       | /'; fail=1 ;; esac
}

# ==== A11Y-01 ================================================================================

# 1. a clean tree: one document with lang, one not-a-document — PASS, both counted
fixture a11y-clean
printf '<!doctype html>\n<html lang="en">\n<body></body>\n</html>\n' > index.html
printf 'a text snippet saved with an html extension — it names no root element at all\n' > notes.html
git add -A && git commit -q -m "html"
run A11Y-01
want "clean tree (one document, one not-a-document)" PASS
out_has "clean tree counts what it inspected" "1 document(s), 1 not a document"
out_has "clean tree names the not-a-document" "not a document"

# 2. planted bad: <html> with no lang — FAIL, the file and the line are named
fixture a11y-bad
printf '<html>\n<body></body>\n</html>\n' > nolang.html
git add -A && git commit -q -m "html"
run A11Y-01
want "planted <html> without lang" FAIL
out_has "the failing file is named with its line" "nolang.html:1"

# 3. the corners the rule names: empty lang, xml:lang alone, case-insensitive tag
fixture a11y-corners
printf '<html xml:lang="fr" lang="">\n</html>\n' > emptylang.html
git add -A && git commit -q -m "html"
run A11Y-01
want "lang=\"\" with only xml:lang beside it" FAIL
out_has "the empty-lang file is named" "emptylang.html:1"
git rm -q emptylang.html
printf '<HTML LANG="de">\n</HTML>\n' > upper.html
git add -A && git commit -q -m "html"
run A11Y-01
want "uppercase <HTML LANG=..> counts (case-insensitive tag, non-empty value)" PASS

# 4. zero tracked HTML — SKIP with the stated reason, never a vacuous pass
fixture a11y-empty
run A11Y-01
want "zero tracked HTML files" SKIP
out_has "the skip reason is stated" "no tracked HTML document — nothing declares a language"

# 5. HTML only inside an excluded generated tree is not tracked HTML for this probe
fixture a11y-generated
mkdir -p dist
printf '<html>\n</html>\n' > dist/bundle.html
git add -A && git commit -q -m "html"
run A11Y-01
want "a document only under dist/ is not the tracked set" SKIP
out_has "the skip reason is stated (excluded tree)" "no tracked HTML document — nothing declares a language"

echo
if [ "$fail" -eq 0 ]; then echo "t-a11y-ui: PASS"; else echo "t-a11y-ui: FAIL"; fi
rm -rf "$WORK"
exit "$fail"
