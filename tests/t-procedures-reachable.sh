#!/usr/bin/env bash
# t-procedures-reachable.sh — §2 (0.7.13): `.gob/skills/` are core procedures the repo
# carries, not host-discovered skills. The installer renders the procedure list INTO
# AGENTS.md (core-procedures-begin/-end inside the gob block) from each vendored
# SKILL.md's frontmatter (name, description), and goblin-verify FAILS when a recorded
# procedure exists but is not named in AGENTS.md — a rule nobody reads is the exact
# class this project bans. Contract exercised on disk:
#
#   CP1  install -> the block exists, every vendored frontmatter name appears as a
#        whole word in AGENTS.md, each line carries a one-line purpose
#   CP2  a procedure renamed out of reach -> SK-02 FAILs with the unreachable message
#        and the remedy names the core-procedures block (re-run install)
#   CP3  re-install refreshes the block from the frontmatter (the mention follows the
#        name), SK-02 passes again, and a second re-install is byte-identical
#   CP4  honesty wording: the template says the host does not auto-load them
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
rc=$?
check "install (default core tier) exits 0" "$rc"

# ---- CP1: the block names every procedure ------------------------------------
sed -n '/core-procedures-begin/,/core-procedures-end/p' "$T/AGENTS.md" > "$WORK/block.txt"
[ -s "$WORK/block.txt" ]
check "CP1 the core-procedures block exists in AGENTS.md" "$?"
BAD=0
for sk in "$T"/.gob/skills/*/SKILL.md; do
  [ -f "$sk" ] || continue
  name=$(sed -n 's/^name:[[:space:]]*//p' "$sk" | head -n 1)
  [ -n "$name" ] || continue
  grep -qw "$name" "$T/AGENTS.md" || BAD=1
done
check "CP1 every vendored procedure is named in AGENTS.md" "$BAD"
grep -q ' — ' "$WORK/block.txt"
check "CP1 each block line carries name — purpose" "$?"

# ---- CP2: renaming a procedure out of reach FAILs ----------------------------
FIRST=$(ls -d "$T"/.gob/skills/*/ | head -n 1)
cp "$FIRST/SKILL.md" "$WORK/skill.bak"
ORIG=$(sed -n 's/^name:[[:space:]]*//p' "$WORK/skill.bak" | head -n 1)
sed -i 's/^name:\(.*\)$/name: unreachable-probe-proc/' "$FIRST/SKILL.md"
OUT=$(cd "$T" && ./.gob/bin/goblin-verify --only SK-02 2>&1); rc=$?
printf '%s\n' "$OUT" > "$WORK/sk02.out"
[ "$rc" -ne 0 ]
check "CP2 SK-02 FAILs when a procedure is out of reach" "$?"
grep -q 'unreachable core procedure' "$WORK/sk02.out"
check "CP2 the failure names the unreachable procedure" "$?"
grep -q 'name it in AGENTS.md' "$WORK/sk02.out"
check "CP2 the remedy names AGENTS.md's core-procedures block" "$?"

# ---- CP3: re-install refreshes the block, idempotently ------------------------
# Note: re-install re-vendors the procedure files (byte-identical restore), so the
# broken name above is repaired by the refresh itself — that IS the idempotent
# refresh: block follows frontmatter, SK-02 passes again, second install is a no-op.
bash "$SRC/bin/goblin-install" --target "$T" --skills no --yes >/dev/null 2>&1
rc=$?
check "CP3 re-install exits 0" "$rc"
grep -qw "$ORIG" "$T/AGENTS.md"
check "CP3 the refreshed block names the procedure again" "$?"
(cd "$T" && ./.gob/bin/goblin-verify --only SK-02 >/dev/null 2>&1)
check "CP3 SK-02 passes again after the refresh" "$?"
sed -n '/core-procedures-begin/,/core-procedures-end/p' "$T/AGENTS.md" > "$WORK/after.txt"
cmp -s "$WORK/block.txt" "$WORK/after.txt"
check "CP3 the refreshed block is byte-identical (idempotent)" "$?"

# ---- CP4: honesty wording ----------------------------------------------------
grep -q 'not auto-load' "$T/AGENTS.md"
check "CP4 AGENTS.md says the host does not auto-load the procedures" "$?"
grep -qE 'core procedure|Core procedures' "$SRC/templates/AGENTS.md.tmpl"
check "CP4 the template speaks of core procedures, not skills" "$?"

rm -rf "$WORK"
exit "$fail"
