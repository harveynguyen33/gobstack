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
# 0.7.14 — a LIBRARY row that is OFF. A required id that is not in the run set is
# appended to the run set for this run only (no manifest write), so the row's real
# verdict is reported instead of a silent green lie:
#
#   RQ6  required_checks: <off library row> -> the row RUNS. If it fails, the run
#        fails with the row's own measured reason, never "did not execute"
#   RQ7  required_checks: <off library row that passes> -> green, and the PASS
#        count is exactly one higher than the same tree without the key
#        (proves the appended row actually ran and was counted)
#   RQ8  removing the key restores the exact baseline counts on the same tree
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

# ---- RQ6/7/8 (0.7.14): a LIBRARY row that is OFF ---------------------------------
# SP-01 and GT-05 live in library.tsv, not the run manifest: without --enable or
# --only they are never in the run set, and the 0.7.13 engine answered "PASS"
# without running them. The required id must be appended to the run set for this
# run only, and the row's real verdict reported.
#
# GT-05 (ratchet) needs the ratchet keys to be runnable: declare a wide ceiling on
# a one-word file so the row runs and passes.
awk 'BEGIN{done=0} /bans_disabled:/ && !done {
       print; print "ratchet.name: words"; print "ratchet.cmd: wc -w a.txt";
       print "ratchet.ceiling: 10"; done=1; next } { print }' \
  "$T/AGENTS.md" > "$WORK/agents.new" && mv "$WORK/agents.new" "$T/AGENTS.md"

brief_pass_n() { sed -n 's/^goblin-verify: PASS \([0-9]*\) · .*$/\1/p' <<< "$1" | head -1; }

OUT=$(eval "$V --brief" 2>&1); rc=$?
[ "$rc" -eq 0 ]
check "RQ6/7/8 fixture: ratchet declared, no required key, green" "$rc"
BASE=$(brief_pass_n "$OUT")
[ -n "$BASE" ]
check "RQ6/7/8 fixture: baseline PASS count parsed ($BASE)" "$?"

# RQ6: SP-01 is OFF and its check fails here (no *-SPEC.md). Requiring it must run
# the row and report SP-01's own measured failure — not a green lie, and not the
# required-skip message (the row DID execute).
awk 'BEGIN{done=0} /bans_disabled:/ && !done { print; print "required_checks: SP-01"; done=1; next } { print }' \
  "$T/AGENTS.md" > "$WORK/agents.new" && mv "$WORK/agents.new" "$T/AGENTS.md"
OUT=$(eval "$V" 2>&1); rc=$?
[ "$rc" -ne 0 ]
check "RQ6 required off-row that fails: the run exits non-zero" "$?"
grep -q 'FAIL.*SP-01' <<< "$OUT"
check "RQ6 the off library row reports its own FAIL" "$?"
grep -q '\*-SPEC.md' <<< "$OUT"
check "RQ6 the failure is SP-01's own measured reason (the row ran)" "$?"
grep -q 'required check did not execute' <<< "$OUT"
rc=$?
check "RQ6 no required-skip message: the row executed" "$([ "$rc" -eq 1 ] && echo 0 || echo 1)"
sed -i '/^required_checks:/d' "$T/AGENTS.md"

# RQ7: GT-05 is OFF and passes here. Requiring it must run the row and count the
# PASS: the brief count is exactly one higher than the same tree without the key.
awk 'BEGIN{done=0} /bans_disabled:/ && !done { print; print "required_checks: GT-05"; done=1; next } { print }' \
  "$T/AGENTS.md" > "$WORK/agents.new" && mv "$WORK/agents.new" "$T/AGENTS.md"
OUT=$(eval "$V --brief" 2>&1); rc=$?
[ "$rc" -eq 0 ]
check "RQ7 required off-row that passes: the run exits 0" "$rc"
# The brief is failures-only: a passing row has no row line. Its proof it ran is
# the absence of a GT-05 failure plus the PASS-count delta asserted below.
grep -q '^FAIL  GT-05' <<< "$OUT"
rc=$?
check "RQ7 the appended row does not fail" "$([ "$rc" -eq 1 ] && echo 0 || echo 1)"
N=$(brief_pass_n "$OUT")
[ "$N" -eq "$((BASE + 1))" ]
check "RQ7 the PASS count is one higher than baseline ($BASE -> $N)" "$?"

# RQ8: the key removed -> the exact baseline counts return (and GT-05 never ran:
# no manifest write happened — .gob/manifest/enforcement.local.tsv must not exist).
sed -i '/^required_checks:/d' "$T/AGENTS.md"
OUT=$(eval "$V --brief" 2>&1); rc=$?
[ "$rc" -eq 0 ]
check "RQ8 the key removed: the run exits 0" "$rc"
N=$(brief_pass_n "$OUT")
[ "$N" -eq "$BASE" ]
check "RQ8 the PASS count is back to baseline ($N)" "$?"
[ ! -e "$T/.gob/manifest/enforcement.local.tsv" ]
check "RQ8 no local manifest was written (required never enables)" "$?"

rm -rf "$WORK"
exit "$fail"
