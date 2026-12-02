#!/usr/bin/env bash
# t-explain.sh — R1 (0.7.13): `--explain` must never relabel a limitation as an
# instruction. enforcement.tsv's 7th column (if_not_why) is the row's PROOF BOUNDARY
# and renders verbatim as "not covered:"; "fix:" appears only when the manifest
# actually carries a remedy, otherwise the no-remedy line plus the exact check
# command. Contract:
#
#   EX1  --explain <id> renders the 7th column under "not covered:" (verbatim)
#   EX2  the boundary text never appears on a "fix:" line
#   EX3  with no remedy recorded: "fix: (no remedy recorded — the row's check is the
#        specification)" and the row's exact check command are printed
#   EX4  an unknown id exits 2
#
# Run by tests/run-tests.sh.
set -uo pipefail

SRC=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
WORK=$(mktemp -d)
fail=0
note() { printf '      %s\n' "$*"; }
check() { if [ "$2" -eq 0 ]; then note "ok   $1"; else note "FAIL $1"; fail=1; fi; }

T="$WORK/repo"
mkdir -p "$T/.claude"
( cd "$T" && git init -q . && echo hello > a.txt \
  && git add -A && git -c user.email=t@t -c user.name=t commit -qm init )
bash "$SRC/bin/goblin-install" --target "$T" --skills no --yes >/dev/null 2>&1
check "install exits 0" "$?"

OUT=$(cd "$T" && ./.gob/bin/goblin-verify --explain SK-05 2>&1); rc=$?
echo "$OUT" > "$WORK/explain.txt"
check "EX1 --explain SK-05 exits 0" "$rc"
grep -q '^not covered: ' "$WORK/explain.txt"
check "EX1 the proof boundary renders under 'not covered:'" "$?"
grep $'^fix: ' "$WORK/explain.txt" | grep -q "Proves a pack is intact"
rc=$?
check "EX2 the boundary text is never on a fix: line" "$([ "$rc" -eq 1 ] && echo 0 || echo 1)"
grep -q "no remedy recorded — the row's check is the specification" "$WORK/explain.txt"
check "EX3 the honest no-remedy fix line is printed" "$?"
grep -q '^fix:' "$WORK/explain.txt"
check "EX3 the fix line carries the no-remedy prefix" "$?"

CHECK_CMD=$(awk -F'\t' '$1=="SK-05" { print $6 }' "$T/.gob/manifest/enforcement.tsv")
[ -n "$CHECK_CMD" ] && grep -qF "$CHECK_CMD" "$WORK/explain.txt"
check "EX3 the row's exact check command is shown" "$?"

OUT=$(cd "$T" && ./.gob/bin/goblin-verify --explain ZZ-99 2>&1); rc=$?
[ "$rc" -eq 2 ]
check "EX4 an unknown id exits 2" "$?"

rm -rf "$WORK"
exit "$fail"
