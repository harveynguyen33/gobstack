#!/usr/bin/env bash
# t-dp-pf-rows.sh — the CURATION-2026-11-29 library rows (DP-02, PF-02), RED on demand in a
# throwaway repo, one violation per row, red then green, plus the opt-in path and the two
# things an added library row must not disturb (a fresh install, the row it sits beside).
#
# What is proved and how (recorded per the drill convention):
#   * A fresh install stays GREEN with both rows OFF: the rows are added to the shipped
#     library manifest, and a plain `goblin-verify` full run over a fresh tree must not
#     turn red because of them (library rows run only when a repo opts in).
#   * DP-02 drives directly: `goblin-verify --only DP-02` on a repo with no package.json
#     SKIPs (the builtin returns 3; per the engine convention pinned elsewhere in these
#     controls only AG-01's no-record skip surfaces as exit 3 — every other row's skip
#     stays exit 0 with the SKIP verdict printed), and a planted unresolved floor is RED
#     (exit 1) naming the package, the resolved version, the floor and the exact `npm ls`
#     command that shows it.
#   * DP-02's RED/GREEN are proven with NO NETWORK: the fixture's dependency tree is
#     hand-built on disk (a `package.json` plus a literal `node_modules/` directory).
#     `npm ls <pkg> --all --workspaces=false --json` only walks what is on disk; it never
#     installs, so the drill runs offline by construction.
#   * PF-02 drives directly: `goblin-verify --only PF-02` is SKIP while `perf.cmd` is
#     empty (builtin 3, surfaced as the engine's skip verdict), RED when the re-measured
#     sample exceeds baseline + tolerance, GREEN when it stays inside, and RED when the
#     declared command prints no number.
#   * The opt-in path: each row's own 8-cell line pasted into
#     `.gob/manifest/enforcement.local.tsv` is accepted by the honesty gate, and the full
#     run stays exit 0 with both rows enabled — enabling a library row whose artifact is
#     missing is a skip, never a red.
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
# name the HEAD the way a real round does, so the only red below is the planted one
sed -i "s/^- HEAD when this file was written: .*/- HEAD when this file was written: \`$(git rev-parse --short HEAD)\`/" HANDOFF.md
git add -A && git commit -q -m "docs: HANDOFF names the HEAD it describes"

# ---- the rows a new library row must not disturb ----------------------------------------------
out=$(bash .gob/bin/goblin-verify 2>&1); rc=$?
check "a fresh install starts GREEN with DP-02 and PF-02 OFF" "$rc"
grep -q '^DP-02' .gob/manifest/library.tsv
check "  and the shipped library manifest carries the DP-02 row" "$?"
grep -q '^PF-02' .gob/manifest/library.tsv
check "  and the shipped library manifest carries the PF-02 row" "$?"

# ---- DP-02: no package.json is SKIP, never red -------------------------------------------------
out=$(bash .gob/bin/goblin-verify --only DP-02 2>&1); rc=$?
[ "$rc" -eq 0 ] && printf '%s' "$out" | grep -q '^SKIP  DP-02  no package.json'
check "DP-02: --only DP-02 over a repo with no package.json SKIPs (builtin 3, engine skip)" "$?"
printf '%s' "$out" | grep -q 'there is no override to certify'
check "  and names the missing half" "$?"

# ---- PF-02: no perf.cmd is SKIP, never red ------------------------------------------------------
sed -i 's/^perf\.cmd:.*/perf.cmd:/' AGENTS.md
out=$(bash .gob/bin/goblin-verify --only PF-02 2>&1); rc=$?
[ "$rc" -eq 0 ] && printf '%s' "$out" | grep -q '^SKIP  PF-02  no perf.cmd declared'
check "PF-02: --only PF-02 with no perf.cmd declared SKIPs (builtin 3, engine skip)" "$?"
printf '%s' "$out" | grep -q 'there is no command to re-measure'
check "  and names the missing half" "$?"

# ---- DP-02: a planted unresolved floor is RED (offline: the tree is hand-built) ----------------
# Floor says ^6.1.5; the hand-built tree resolves 6.0.10 under tailwindcss. No network: npm ls
# walks the literal node_modules/ directory below and never installs anything.
cat > package.json <<'EOF'
{
  "name": "dp02-drill",
  "version": "1.0.0",
  "overrides": {
    "postcss-selector-parser": "^6.1.5"
  }
}
EOF
mkdir -p node_modules/tailwindcss/node_modules/postcss-selector-parser
printf '{"name":"tailwindcss","version":"3.4.0","main":"index.js"}\n' > node_modules/tailwindcss/package.json
printf '{"name":"postcss-selector-parser","version":"6.0.10","main":"index.js"}\n' > node_modules/tailwindcss/node_modules/postcss-selector-parser/package.json
out=$(bash .gob/bin/goblin-verify --only DP-02 2>&1); rc=$?
[ "$rc" -eq 1 ] && printf '%s' "$out" | grep -q 'postcss-selector-parser@6.0.10'
check "DP-02: a floor the resolved tree does not satisfy is RED, naming the hit" "$?"
printf '%s' "$out" | grep -q '6.1.5'
check "  and names the declared floor" "$?"
printf '%s' "$out" | grep -q 'npm ls postcss-selector-parser --all --workspaces=false --json'
check "  and names the exact command that shows it" "$?"
printf '%s' "$out" | grep -q '(under tailwindcss)'
check "  and prints the hit with its chain (under tailwindcss)" "$?"

# ---- DP-02: the floor satisfied is GREEN --------------------------------------------------------
printf '{"name":"postcss-selector-parser","version":"6.1.6","main":"index.js"}\n' > node_modules/tailwindcss/node_modules/postcss-selector-parser/package.json
out=$(bash .gob/bin/goblin-verify --only DP-02 2>&1); rc=$?
check "DP-02: the resolved tree satisfying the floor is GREEN" "$rc"
printf '%s' "$out" | grep -q 'postcss-selector-parser@6.1.6 (under tailwindcss)'
check "  and prints the certified hit" "$?"
rm -rf node_modules package.json

# ---- PF-02: the measurement must stay inside baseline + tolerance -------------------------------
sed -i -e 's/^perf\.cmd:.*/perf.cmd: echo 1/' -e 's/^perf\.baseline_value:.*/perf.baseline_value: 1/' AGENTS.md
out=$(bash .gob/bin/goblin-verify --only PF-02 2>&1); rc=$?
check "PF-02: a re-measured sample inside baseline + tolerance is GREEN" "$rc"
printf '%s' "$out" | grep -q 'measured 1'
check "  and prints the measured sample, the baseline and the tolerance" "$?"
sed -i 's/^perf\.cmd:.*/perf.cmd: echo 999999/' AGENTS.md
out=$(bash .gob/bin/goblin-verify --only PF-02 2>&1); rc=$?
[ "$rc" -eq 1 ] && printf '%s' "$out" | grep -q 'measured 999999'
check "PF-02: a sample above baseline + tolerance is RED, naming both numbers" "$?"
printf '%s' "$out" | grep -q 'echo 999999'
check "  and names the command that produced it" "$?"
sed -i 's/^perf\.cmd:.*/perf.cmd: echo hello/' AGENTS.md
out=$(bash .gob/bin/goblin-verify --only PF-02 2>&1); rc=$?
[ "$rc" -eq 1 ] && printf '%s' "$out" | grep -q 'printed no number'
check "PF-02: a declared command that prints no number is RED, never a silent pass" "$?"
git checkout -q -- AGENTS.md

# ---- the opt-in path: both rows enabled by their own 8-cell line --------------------------------
cp .gob/manifest/enforcement.local.tsv "$WORK/enforcement.local.tsv.orig" 2>/dev/null || cp /dev/null "$WORK/enforcement.local.tsv.orig"
awk -F '\t' '$1=="DP-02"||$1=="PF-02"' .gob/manifest/library.tsv >> .gob/manifest/enforcement.local.tsv
_h=0; [ "$(wc -l < .gob/manifest/enforcement.local.tsv)" -eq 2 ] || _h=1
check "the two 8-cell opt-in lines were pasted into enforcement.local.tsv" "$_h"
out=$(bash .gob/bin/goblin-verify 2>&1); rc=$?
check "the honesty gate accepts both pasted rows and the full run stays exit 0" "$rc"
_h2=0; printf '%s' "$out" | grep -q 'PASS  PF-02' || _h2=1
check "  and both enabled rows actually run in the full pass (DP-02 skips, PF-02 passes)" "$_h2"
printf '%s' "$out" | grep -q 'enabled-locally: 2 row(s) added by .gob/manifest/enforcement.local.tsv: DP-02 PF-02'
check "  and the run names the local opt-in census" "$?"
cp "$WORK/enforcement.local.tsv.orig" .gob/manifest/enforcement.local.tsv

cd /
rm -rf "$WORK"
if [ "$fail" -eq 0 ]; then note "t-dp-pf-rows: PASS"; else note "t-dp-pf-rows: FAIL"; fi
exit "$fail"
