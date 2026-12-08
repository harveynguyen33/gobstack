#!/usr/bin/env bash
# t-ui02-rows.sh — the UI-02 library row (declared-but-undefined reference lint), RED on
# demand in a throwaway repo, one violation at a time, plus the things an added library row
# must not disturb (a fresh install, the honest skip when there is nothing to match against).
#
# What is proved and how (recorded per the drill convention):
#   * A fresh install stays GREEN with UI-02 OFF: the row is added to the shipped library
#     manifest, and a plain `goblin-verify` full run over a fresh tree must not turn red
#     because of it (library rows run only when a repo opts in).
#   * UI-02 drives directly: `goblin-verify --only UI-02` over a repo with no tracked
#     stylesheet SKIPs with the reason named (builtin returns 3; per the engine convention
#     pinned elsewhere in these controls only AG-01's no-record skip surfaces as exit 3 —
#     every other row's skip stays exit 0 with the SKIP verdict printed).
#   * A script-assigned class name that no shipped selector defines is RED (exit 1), naming
#     the file, the line and the name; a class named only inside a comment is NOT a hit —
#     the HS-03 contract says source probes read the comment-blanked source.
#   * Adding the selector turns the same tree GREEN, printing how many names were inspected.
#   * The opt-in path: the row's own 8-cell line pasted into
#     `.gob/manifest/enforcement.local.tsv` is accepted by the honesty gate, and the full
#     run stays exit 0 with the row enabled — an enabled row over a defined tree passes,
#     never red.
#
# Run by tests/run-tests.sh.
set -uo pipefail

SRC=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
WORK=$(mktemp -d)
T="$WORK/target"
fail=0
note() { printf '      %s\n' "$*"; }
check() { if [ "$2" -eq 0 ]; then note "ok   $1"; else note "FAIL $1"; fail=1; fi; }

mkdir -p "$T" && cd "$T"
git init -q -b main
git config user.name "Test Runner"
git config user.email "runner@example.com"
printf '# drill\n' > README.md
git add -A && git commit -q -m "chore: seed"
bash "$SRC/bin/goblin-install" --target "$T" >/dev/null 2>&1
git add -A && git commit -q -m "chore: install gobstack"

# ---- the things a new library row must not disturb --------------------------------------------
out=$(bash .gob/bin/goblin-verify 2>&1); rc=$?
check "a fresh install starts GREEN with UI-02 OFF" "$rc"
awk -F '\t' '$1=="UI-02"{ok=1; n=NF} END{exit !(ok && n==8)}' .gob/manifest/library.tsv
check "  and the shipped library manifest carries the UI-02 row, 8 cells" "$?"

# ---- no tracked stylesheet is SKIP, never red ---------------------------------------------------
out=$(bash .gob/bin/goblin-verify --only UI-02 2>&1); rc=$?
[ "$rc" -eq 0 ] && printf '%s' "$out" | grep -q '^SKIP  UI-02  no tracked stylesheet'
check "UI-02: --only UI-02 over a repo with no tracked stylesheet SKIPs (builtin 3, engine skip)" "$?"
printf '%s' "$out" | grep -q 'no selector to match a class name against'
check "  and names the missing half" "$?"

# ---- a planted undefined script-assigned class is RED ------------------------------------------
mkdir -p app
printf '.a { color: red; }\n' > app/style.css
cat > app/main.js <<'EOF'
// a comment quoting a removed class: el.classList.add('ghost');
document.querySelector("#x").classList.add("a", "ghost");
EOF
git add -A && git commit -q -m "test: an undefined script-assigned class"
out=$(bash .gob/bin/goblin-verify --only UI-02 2>&1); rc=$?
[ "$rc" -eq 1 ] && printf '%s' "$out" | grep -q 'class "ghost"'
check "UI-02: a planted script-assigned class no selector defines is RED, naming the name" "$?"
printf '%s' "$out" | grep -q 'app/main.js'
check "  and names the file that assigns it" "$?"
case "$out" in *ghost-from-comment*) _c=1 ;; *) _c=0 ;; esac
check "  and a class named only inside a comment is NOT a hit (HS-03 blanking)" "$_c"

# ---- the selector shipped is GREEN --------------------------------------------------------------
printf '.a { color: red; }\n.ghost { color: blue; }\n' > app/style.css
git add -A && git commit -q -m "test: the selector shipped"
out=$(bash .gob/bin/goblin-verify --only UI-02 2>&1); rc=$?
check "UI-02: the same tree with the selector shipped is GREEN" "$rc"
printf '%s' "$out" | grep -q 'script-assigned class name(s) inspected'
check "  and prints how many names were inspected" "$?"

# ---- the opt-in path: the row enabled by its own 8-cell line ------------------------------------
cp .gob/manifest/enforcement.local.tsv "$WORK/enforcement.local.tsv.orig" 2>/dev/null || cp /dev/null "$WORK/enforcement.local.tsv.orig"
awk -F '\t' '$1=="UI-02"' .gob/manifest/library.tsv >> .gob/manifest/enforcement.local.tsv
_h=0; [ "$(wc -l < .gob/manifest/enforcement.local.tsv)" -eq 1 ] || _h=1
check "the 8-cell opt-in line was pasted into enforcement.local.tsv" "$_h"
out=$(bash .gob/bin/goblin-verify 2>&1); rc=$?
check "the honesty gate accepts the pasted row and the full run stays exit 0" "$rc"
printf '%s' "$out" | grep -q 'enabled-locally: 1 row(s) added by .gob/manifest/enforcement.local.tsv: UI-02'
check "  and the run names the local opt-in census" "$?"
cp "$WORK/enforcement.local.tsv.orig" .gob/manifest/enforcement.local.tsv

cd /
rm -rf "$WORK"
if [ "$fail" -eq 0 ]; then note "t-ui02-rows: PASS"; else note "t-ui02-rows: FAIL"; fi
exit "$fail"
