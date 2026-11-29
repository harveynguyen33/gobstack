#!/usr/bin/env bash
# t-a11y-ui.sh — the UI/accessibility matrix rows behave, not just wire.
#
# t-verify-red.sh proves each row is WIRED (its check replaced by a failing command reds the
# run). This file proves each row's BODY against throwaway fixture repos, per the engine
# bug-classes: a clean tree passes, a planted violation fails and the message names the file
# and line, and a zero artifact set is a SKIP with its stated reason — never a vacuous pass,
# never a green count over nothing (2026-11-29).
#
#   A11Y-01  every tracked HTML document declares a non-empty lang on <html>
#   UI-01    outline:none/0 requires a focus rule in the same stylesheet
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

# ==== UI-01 ==================================================================================

# 6. a clean stylesheet with no outline at all — PASS, the inspected count is stated
fixture ui-clean
printf '/* theme */\nbutton { color: red; }\n' > theme.css
printf '// scss flavour\n.x { color: blue }\n' > theme.scss
git add -A && git commit -q -m "css"
run UI-01
want "clean stylesheets (css + scss, no outline)" PASS
out_has "clean tree counts what it inspected" "2 tracked stylesheet(s) inspected"

# 7. planted bad: outline:none with no focus rule — FAIL, the file and the line are named
fixture ui-bad
printf '/* theme */\nbutton { outline: none; color: red; }\n' > bad.css
git add -A && git commit -q -m "css"
run UI-01
want "planted outline:none with no :focus rule" FAIL
out_has "the failing file is named with its line" "bad.css:2"

# 8. the same file ALSO carrying a focus rule is the escape hatch the rule names
fixture ui-focus
printf 'a { outline: 0 }\na:focus { outline: none }\n' > ok.css
git add -A && git commit -q -m "css"
run UI-01
want "outline:0 beside a :focus rule in the same file" PASS

# 9. a commented-out outline:none must not fail the file — the comment strip is real
fixture ui-comment
printf '/* button { outline: none; } moved to the utility layer */\n.x { color: blue }\n' > c-block.css
printf '// button { outline: none; }\n.y { color: blue }\n' > c-line.scss
git add -A && git commit -q -m "css"
run UI-01
want "commented-out outline:none (block and line), no focus rule" PASS

# 10. case and spacing variants are the same declaration
fixture ui-case
printf 'a:hover { OUTLINE: NONE }\n' > casehit.css
git add -A && git commit -q -m "css"
run UI-01
want "OUTLINE: NONE (case-insensitive, no focus rule)" FAIL
out_has "the failing file is named with its line" "casehit.css:1"

# 11. zero tracked stylesheets — SKIP with the stated reason, never a vacuous pass
fixture ui-empty
run UI-01
want "zero tracked stylesheets" SKIP
out_has "the skip reason is stated" "no tracked stylesheet — nothing hides a focus ring"

# 12. stylesheets only inside an excluded generated tree are not the tracked set
fixture ui-generated
mkdir -p node_modules/pkg
printf 'button { outline: none; }\n' > node_modules/pkg/x.css
git add -A && git commit -q -m "css"
run UI-01
want "a stylesheet only under node_modules/ is not the tracked set" SKIP
out_has "the skip reason is stated (excluded tree)" "no tracked stylesheet — nothing hides a focus ring"

# 13. a prettier-formatted multi-line opening tag — the lang sits on the SECOND line, and the
# rule reads the whole tag, not just the line that matched `<html` (F3)
fixture a11y-multiline
printf '<html\n  lang="en">\n<body></body>\n</html>\n' > pretty.html
git add -A && git commit -q -m "html"
run A11Y-01
want "multi-line opening tag, lang on the second line" PASS
out_has "the pass names the document set" "1 document(s), 0 not a document"

# 14. the same shape with no lang must stay FAIL — the read-forward is bounded and fail-closed
fixture a11y-multiline-bad
printf '<html\n  data-framework="x">\n<body></body>\n</html>\n' > pretty-bad.html
git add -A && git commit -q -m "html"
run A11Y-01
want "multi-line opening tag without lang" FAIL
out_has "the failing file is named with its line" "pretty-bad.html:1"

# 15. an <html> tag carrying ONLY xml:lang — the XML twin is stripped before the lang search,
# and the multi-line reader must not let it read as lang
fixture a11y-xmllang
printf '<html xml:lang="fr">\n<body></body>\n</html>\n' > xmlonly.html
git add -A && git commit -q -m "html"
run A11Y-01
want "<html> with only xml:lang and no lang" FAIL
out_has "the failing file is named with its line" "xmlonly.html:1"

# 16. an installed repo whose tracked HTML files are all fragments — no <html> tag anywhere is
# a SKIP with the none-is-a-document reason, not a vacuous pass and not a FAIL
fixture a11y-fragments
printf '<div>fragment one</div>\n' > frag1.html
printf '<p>fragment two</p>\n' > partial.htm
git add -A && git commit -q -m "html"
run A11Y-01
want "tracked HTML files that are all fragments (no <html> tag)" SKIP
out_has "the skip reason is stated" "none is a document"

# 17. the :focus rule may appear BEFORE the outline it rescues — order is not the mechanism
fixture ui-focus-before
printf 'a:focus { outline: thick }\na { outline: none }\n' > before.css
git add -A && git commit -q -m "css"
run UI-01
want "the :focus rule appears BEFORE the outline: none" PASS

# 18. the four shapes the comment stripper and the matcher used to get wrong (F2/F4)
fixture ui-corners
# F2: a // that opens a URL is not a comment — in .css nothing after it may be blanked
printf 'a { background: url(//cdn.example.com/x.png); outline: none }\n' > url.css
git add -A && git commit -q -m "css"
run UI-01
want "outline: none behind a url(//...) on the same line of a .css file" FAIL
out_has "the failing file is named with its line" "url.css:1"
git rm -q url.css
# F4: a SCSS variable is not the outline property
printf '$outline: none\n.x { color: blue }\n' > var.scss
git add -A && git commit -q -m "scss"
run UI-01
want "a SCSS variable named outline is not the outline property" PASS
git rm -q var.scss
# F4: a custom property is not the outline property
printf ':root { --outline: none }\n.x { color: blue }\n' > custom.css
git add -A && git commit -q -m "css"
run UI-01
want "the custom property --outline is not the outline property" PASS
git rm -q custom.css
# F4: a length value is not the value none/0
printf 'a { outline: 0.5px solid }\n' > half.css
git add -A && git commit -q -m "css"
run UI-01
want "outline: 0.5px solid is not a disabled outline" PASS
git rm -q half.css
# F4: the !important form is still a disable — tightening the matcher must not lose it
printf 'a { outline: none !important }\n' > imp.css
git add -A && git commit -q -m "imp"
run UI-01
want "outline: none !important still counts as a disable" FAIL
out_has "the failing file is named with its line" "imp.css:1"

# 19. the pipe-drain control: a stylesheet far larger than the pipe buffer whose FIRST line
# carries the :focus match. The engine runs under `set -uo pipefail`; a consumer that exits at
# the first match SIGPIPEs its producer (exit 141), which pipefail cannot tell from "no match",
# so a focus rule that exists reads as absent and the row FAILs on size alone. The consumer
# must drain the pipe; this case is RED on an engine whose probe exits early, GREEN on one
# that reads all of its input. Generated here — no repository on this host is involved.
fixture ui-bigfocus
{
  printf 'a:focus { color: blue }\n'
  awk 'BEGIN { for (i = 0; i < 8000; i++) printf ".c%d { color: #%06d }\n", i, i }'
  printf 'a { outline: none }\n'
} > big.css
bytes=$(wc -c < big.css)
[ "$bytes" -ge 200000 ] || { note "FAIL control fixture too small: $bytes bytes"; fail=1; }
git add -A && git commit -q -m "big"
run UI-01
want "the :focus match on line 1 of a ${bytes}-byte stylesheet still PASSes the row" PASS

echo
if [ "$fail" -eq 0 ]; then echo "t-a11y-ui: PASS"; else echo "t-a11y-ui: FAIL"; fi
rm -rf "$WORK"
exit "$fail"
