#!/usr/bin/env bash
# t-skills-lock.sh — SK-05: a skill vendored into .gob/skills/ after install is hash-pinned
# in .gob/skills.lock.
#
# SK-02 hashes only the paths recorded in .gob/installed.json (the 5-skill core tier), so a
# pack dropped into .gob/skills/ AFTER install was invisible to every row (measured: editing
# such a pack left goblin-verify at "22 passed, 0 failed"). This file proves SK-05's body
# against a throwaway fixture repo, per the five scenarios:
#   a. a fresh install (core only, no lock file) passes;
#   b. a fake pack at .gob/skills/pack-x/SKILL.md turns SK-05 red with `unrecorded skill`;
#   c. writing its sha into .gob/skills.lock turns it green;
#   d. editing the pack afterwards turns it red with `skill drift`;
#   e. a lock line carrying a wrong hash is red.
set -uo pipefail

SRC=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
WORK=$(mktemp -d)
fail=0
note() { printf '      %s\n' "$*"; }
check() { if [ "$2" -eq 0 ]; then note "ok   $1"; else note "FAIL $1"; fail=1; fi; }

# fixture — a throwaway repo with the kit installed from source
fixture() {
  mkdir -p "$WORK/sk05" && cd "$WORK/sk05" || return 1
  git init -q -b main
  git config user.name "Test Runner"
  git config user.email "runner@example.com"
  printf '# fixture\n' > README.md
  git add -A && git commit -q -m "seed"
  bash "$SRC/bin/goblin-install" --target . >/dev/null 2>&1
}
# run — the row alone; leaves OUT and RC for the want/out_has helpers
run() { OUT=$(bash .gob/bin/goblin-verify --only SK-05 2>&1); RC=$?; }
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

# ==== a. fresh install: core only, no lock file ==============================================
# The core tier is SK-02's job, so SK-05 counts the shipped SKILL.md files, finds 0 outside
# the install record, and passes with no .gob/skills.lock present at all.
fixture
run
want "a fresh install (core only, no lock file) passes SK-05" PASS
out_has "the pass carries the counting detail" "0 outside the install record"

# ==== b. a pack vendored after install, unpinned =============================================
mkdir -p .gob/skills/pack-x
printf '# a pack vendored after install\n' > .gob/skills/pack-x/SKILL.md
run
want "an unpinned pack turns SK-05 red" FAIL
out_has "the red names the unrecorded skill" "unrecorded skill: .gob/skills/pack-x/SKILL.md"

# ==== c. pin its sha (the sha256sum -c shape) — green again =================================
sha256sum .gob/skills/pack-x/SKILL.md > .gob/skills.lock
run
want "a pinned pack is green" PASS

# ==== d. edit the pack after pinning — drift ================================================
printf '<!-- drift -->\n' >> .gob/skills/pack-x/SKILL.md
run
want "an edited pinned pack turns SK-05 red" FAIL
out_has "the red names the drift" "skill drift: .gob/skills/pack-x/SKILL.md"

# ==== e. a lock line with a wrong hash is red ===============================================
# Restore the pinned content, then corrupt the recorded hash: the verdict is the same drift,
# caught against the record instead of the edit.
printf '# a pack vendored after install\n' > .gob/skills/pack-x/SKILL.md
printf '0000000000000000000000000000000000000000000000000000000000000000  .gob/skills/pack-x/SKILL.md\n' > .gob/skills.lock
run
want "a lock line with a wrong hash is red" FAIL
out_has "the wrong-hash red names the drift" "skill drift: .gob/skills/pack-x/SKILL.md"

cd /
rm -rf "$WORK"
if [ "$fail" -eq 0 ]; then printf '  t-skills-lock: all checks passed\n'; else printf '  t-skills-lock: FAILURES\n'; exit 1; fi
