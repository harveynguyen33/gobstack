#!/usr/bin/env bash
# t-required.sh — §3 (0.7.13): `required_checks:` in the AGENTS.md gob block makes a
# SKIP a FAIL — a skip is not a pass when the repo says so. Contract exercised on one
# tree, both directions measured:
#
#   RQ1  key absent (the default) -> the row SKIPs, the run is green: no behaviour
#        change for repos without the key
#   RQ2  key present, row skips  -> FAIL "required check did not execute", exit
#        non-zero, --brief lists it as a failure, one line
#   RQ3  key present, row runs   -> still PASS (required only flips skips)
#   RQ4  an unknown id in the key -> exit 3 naming the id (manifest-broken), never a
#        silent ignore
#   RQ5  removing the key restores the exact prior result on the same tree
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

# BN-01 skips on this tree: no TypeScript file matches its applies_when.
V="cd \"$T\" && ./.gob/bin/goblin-verify"

# ---- RQ1: absent key = green --------------------------------------------------
OUT=$(eval "$V" 2>&1); rc=$?
grep -q 'SKIP' <<< "$OUT"
check "RQ1 the tree does skip rows (fixture sane)" "$?"
[ "$rc" -eq 0 ]
check "RQ1 absent key: the run exits 0" "$rc"
grep -q 'required' <<< "$OUT"
rc=$?
check "RQ1 absent key: no 'required' machinery in the output" "$([ "$rc" -eq 1 ] && echo 0 || echo 1)"

# ---- RQ2: present key flips the skip to FAIL -----------------------------------
awk 'BEGIN{done=0} /bans_disabled:/ && !done { print; print "required_checks: BN-01"; done=1; next } { print }' \
  "$T/AGENTS.md" > "$WORK/agents.new" && mv "$WORK/agents.new" "$T/AGENTS.md"
OUT=$(eval "$V" 2>&1); rc=$?
[ "$rc" -ne 0 ]
check "RQ2 required skip: the run exits non-zero" "$?"
grep -q 'FAIL.*BN-01' <<< "$OUT"
check "RQ2 the skipped row reports FAIL" "$?"
grep -q 'required check did not execute' <<< "$OUT"
check "RQ2 the failure names why the row did not execute" "$?"
OUT=$(eval "$V --brief" 2>&1)
grep -q 'BN-01' <<< "$OUT"
rc=$?
check "RQ2 --brief reports the row (failures only) as a line" "$rc"

# ---- RQ4: unknown id in the key is manifest-broken ------------------------------
sed -i 's/^required_checks: BN-01/required_checks: BN-01, ZZ-99/' "$T/AGENTS.md"
OUT=$(eval "$V" 2>&1); rc=$?
[ "$rc" -eq 3 ]
check "RQ4 an unknown id exits 3" "$?"
grep -q 'ZZ-99' <<< "$OUT"
check "RQ4 the message names the unknown id" "$?"

# ---- RQ5: removing the key restores the prior result ----------------------------
sed -i '/^required_checks:/d' "$T/AGENTS.md"
OUT=$(eval "$V" 2>&1); rc=$?
[ "$rc" -eq 0 ]
check "RQ5 the key removed: green again on the same tree" "$rc"

# ---- RQ3: a required row that RUNS still passes ---------------------------------
# IN-02 (install integrity) runs and passes on this fresh kit. Requiring it must not
# change anything: required only flips SKIPS, never a row that executes.
awk 'BEGIN{done=0} /bans_disabled:/ && !done { print; print "required_checks: IN-02"; done=1; next } { print }' \
  "$T/AGENTS.md" > "$WORK/agents.new" && mv "$WORK/agents.new" "$T/AGENTS.md"
OUT=$(eval "$V" 2>&1); rc=$?
[ "$rc" -eq 0 ]
check "RQ3 a required row that runs keeps the run green" "$rc"
grep -q 'PASS.*IN-02' <<< "$OUT"
check "RQ3 the required row still reports PASS" "$?"
grep -q 'required check did not execute' <<< "$OUT"
rc=$?
check "RQ3 no required-skip failure is reported" "$([ "$rc" -eq 1 ] && echo 0 || echo 1)"
sed -i '/^required_checks:/d' "$T/AGENTS.md"

rm -rf "$WORK"
exit "$fail"
