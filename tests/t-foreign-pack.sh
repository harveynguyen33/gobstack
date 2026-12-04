#!/usr/bin/env bash
# t-foreign-pack.sh — 0.7.14 Q3: ONE condition, ONE red. A pack a user dropped into
# .gob/skills/ after install is not SHIPPED by us — SK-04's own rule text says "every
# shipped skill". The 0.7.13 engine enumerated the directory in SK-02 (reachability
# half) and SK-04 (cannot-see cell), so one dropped file produced three reds (SK-02
# "unreachable core procedure", SK-04 "missing cannot-see section", SK-05 "unrecorded"),
# two of them naming the wrong problem. Contract after the fix:
#
#   FP1  SK-02 and SK-04 enumerate only the skills recorded in .gob/installed.json
#        (the shipped core tier); a foreign pack leaves them GREEN
#   FP2  the foreign pack produces exactly ONE red: SK-05 "unrecorded skill"
#   FP3  the shipped core tier keeps its own checks: a shipped skill failing its
#        hash still fails SK-02 (the scoping did not hollow the row out)
#
# RED on 12761ea: FP1/FP2 fail (three reds, two wrong ids); FP3 is the non-hollowing
# control and is green on both trees by design.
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
bash "$SRC/bin/goblin-install" --target "$T" --yes >/dev/null 2>&1
check "install exits 0" "$?"

V="cd \"$T\" && ./.gob/bin/goblin-verify"

# FP0 fixture sanity: the fresh install is green and SK-05 has nothing to pin.
OUT=$(eval "$V" 2>&1); rc=$?
[ "$rc" -eq 0 ]
check "FP0 the fresh install is green" "$rc"

# ---- drop a foreign pack (valid frontmatter, valid content, just not ours) ------
mkdir -p "$T/.gob/skills/pack-x"
printf -- '---\nname: pack-x\ndescription: a foreign pack dropped in after install\n---\n\n# pack-x\n\nVendored content.\n' \
  > "$T/.gob/skills/pack-x/SKILL.md"

# FP1: the shipped-core rows must not see the foreign pack.
OUT=$(eval "$V" 2>&1); RUN_RC=$?
for id in SK-01 SK-02 SK-04; do
  grep -E "^PASS  $id " <<< "$OUT"
  check "FP1 $id stays green with a foreign pack present" "$?"
done
grep -q 'unreachable core procedure' <<< "$OUT"
rc=$?
check "FP1 SK-02 no longer names a foreign pack unreachable" "$([ "$rc" -eq 1 ] && echo 0 || echo 1)"
grep -q 'missing cannot-see section' <<< "$OUT"
rc=$?
check "FP1 SK-04 no longer names a foreign pack's missing section" "$([ "$rc" -eq 1 ] && echo 0 || echo 1)"

# FP2: exactly one red, and it is SK-05 naming the pack.
grep -q 'unrecorded skill: .gob/skills/pack-x/SKILL.md' <<< "$OUT"
check "FP2 SK-05 reports the pack as unrecorded" "$?"
N_FAIL=$(printf '%s\n' "$OUT" | grep -cE '^FAIL  [A-Za-z]')
[ "$N_FAIL" -eq 1 ]
check "FP2 exactly one row fails (got $N_FAIL)" "$?"
[ "$RUN_RC" -ne 0 ]
check "FP2 the run is red" "$?"
OUT=$(eval "$V --brief" 2>&1)
printf '%s\n' "$OUT" | grep -qE '^  SK-05 '
check "FP2 the brief's only row line is SK-05" "$?"
N_ROWS=$(printf '%s\n' "$OUT" | sed '1d' | grep -cE '^  [A-Za-z]')
[ "$N_ROWS" -eq 1 ]
check "FP2 the brief carries exactly one failure line (got $N_ROWS)" "$?"

# ---- cleanup, then FP3: the scoping must not hollow SK-02 out --------------------
mv "$T/.gob/skills/pack-x/SKILL.md" "$WORK/packx-skill.bak"
rmdir "$T/.gob/skills/pack-x"
SHIPPED=$(grep -oE '\.gob/skills/[^"]*SKILL\.md' "$T/.gob/installed.json" | head -1)
[ -n "$SHIPPED" ]
check "FP3 fixture: a shipped skill path parsed from installed.json ($SHIPPED)" "$?"
cp "$T/$SHIPPED" "$WORK/shipped.bak"
printf '\nforeign edit\n' >> "$T/$SHIPPED"
OUT=$(eval "$V" 2>&1)
grep -q 'FAIL.*SK-02' <<< "$OUT"
check "FP3 a drifted SHIPPED skill still fails SK-02" "$?"
mv "$WORK/shipped.bak" "$T/$SHIPPED"
OUT=$(eval "$V" 2>&1); rc=$?
[ "$rc" -eq 0 ]
check "FP3 the tree is green again after restore" "$rc"

rm -rf "$WORK"
exit "$fail"
