#!/usr/bin/env bash
# t-brief.sh — the `--brief` surface of goblin-verify: the one line an agent can act on.
# The behavioural contract (change 1, gobstack 0.7.12):
#
#   B1  green:  exactly one line `goblin-verify: PASS <n> · 0 failed · <k> skipped`, exit 0
#   B2  red:    line 1 `goblin-verify: FAIL <n> · <k> skipped`, then ONE line per failing
#               row `  <ID> <title> — <fix>`, exit 1 — no PASS payloads, no banner
#   B3  outside a gob project: one plain line, exit 2 (BRIEF2)
#   B4  broken manifest: first line says so plainly, exit 3 (BRIEF3)
#   B5  `--brief` + `--json` is an error with a clear message, exit 2
#   B6  the default (non-brief) output is UNCHANGED: full payloads still print
#   B7  the brief fix text is the row's check command (column 6, verbatim) — the
#       if_not_why prose (column 7) never appears in --brief (0.7.14)
#
# RED on 0.7.11: `--brief` did not exist there (`error: unknown option: --brief`, rc 2),
# so every assertion here fails on the pre-change tree.
#
# Run by tests/run-tests.sh.
set -uo pipefail

SRC=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
WORK=$(mktemp -d)
fail=0
note() { printf '      %s\n' "$*"; }
check() { if [ "$2" -eq 0 ]; then note "ok   $1"; else note "FAIL $1"; fail=1; fi; }

seed() { # seed <dir>
  mkdir -p "$1"
  ( cd "$1" && git init -q -b main && git config user.email t@t && git config user.name t \
    && printf '# t\n' > README.md && git add -A && git commit -qm seed ) >/dev/null 2>&1
}
proposal() { # proposal <dir> — the minimal shape --write accepts
  cat > "$1/.gob-init-proposal.md" <<EOF
<!-- gob:begin (gobstack config) -->
gate_smoke_cmd: true
feature_map: features/README.md
source_root: .
<!-- gob:end -->

## gob init summary

- seeded

## feature-map

### features/README.md

\`\`\`md
# Features

- [seed](./seed.md) — seed
\`\`\`

### features/seed.md

\`\`\`md
---
feature: seed
entry_paths:
  - README.md
verified: never-driven (<2026-10-10>)
---
# seed

A seed feature.

## Sub-features

- none

## How to get to it (user POV)

- README.

## Driving it with harness

Preconditions: none.
**Run.** Run \`cat README.md\`. Shows the readme.

## Gotchas

- none
\`\`\`
EOF
}
write_install() { # write_install <dir>
  proposal "$1"
  ( cd "$1" && bash "$SRC/bin/goblin-init" --write .gob-init-proposal.md --yes ) >/dev/null 2>&1
}
brief() { # brief <dir> [args...] -> (stdout+stderr captured by caller via $OUT; rc via $RC)
  local d="$1"; shift
  OUT=$( cd "$d" && bash .gob/bin/goblin-verify --brief "$@" 2>&1 ); RC=$?
}

# ---- fixture: an installed gob project (some rows green, some red) ----------------------
seed "$WORK/repo"
write_install "$WORK/repo"
[ -f "$WORK/repo/.gob/bin/goblin-verify" ]
check "F0 the fixture installed the verify surface" "$?"

# ---- B1: green ---------------------------------------------------------------------------
brief "$WORK/repo" --only GT-01
check "B1a --brief --only GT-01 exits 0 (got $RC)" "$([ "$RC" = 0 ] && echo 0 || echo 1)"
[ "$(printf '%s\n' "$OUT" | grep -c .)" = "1" ]
check "B1b green is exactly ONE line" "$?"
printf '%s\n' "$OUT" | grep -Eq '^goblin-verify: PASS 1 · 0 failed · [0-9]+ skipped$'
check "B1c the green line matches the contract shape" "$?"

# ---- B2: red -----------------------------------------------------------------------------
brief "$WORK/repo"
check "B2a --brief on a red tree exits 1 (got $RC)" "$([ "$RC" = 1 ] && echo 0 || echo 1)"
N_ROWS=$(printf '%s\n' "$OUT" | sed '1d' | grep -c '^  [A-Za-z][A-Za-z0-9]*-[0-9][0-9] ')
[ "$N_ROWS" -ge 1 ]
check "B2b at least one failing-row line" "$?"
printf '%s\n' "$OUT" | head -1 | grep -Eq '^goblin-verify: FAIL [0-9]+ · [0-9]+ skipped$'
check "B2c line 1 is the FAIL summary" "$?"
if [ "$N_ROWS" = "$(printf '%s\n' "$OUT" | head -1 | sed -E 's/^goblin-verify: FAIL ([0-9]+) ·.*/\1/')" ]; then
  note "ok   B2d the summary count equals the number of row lines"
else
  note "FAIL B2d the summary count equals the number of row lines (summary=$(printf '%s\n' "$OUT" | head -1 | sed -E 's/^goblin-verify: FAIL ([0-9]+) ·.*/\1/') row_lines=$N_ROWS)"
  fail=1
fi
printf '%s\n' "$OUT" | sed '1d' | grep -Eq '^  [A-Za-z][A-Za-z0-9]*-[0-9][0-9] .+ — .+$'
check "B2e every row line is an ID + title + em-dash fix" "$?"
printf '%s\n' "$OUT" | sed '1d' | grep -vE '^  [A-Za-z][A-Za-z0-9]*-[0-9][0-9] .+ — .+$' | grep -q .
check "B2f NOTHING else on the red path (no payloads, no banner)" "$([ $? -ne 0 ] && echo 0 || echo 1)"

# ---- B3: outside a gob project -------------------------------------------------------------
OUT=$( cd "$WORK" && bash "$SRC/bin/goblin-verify" --brief 2>&1 ); RC=$?
check "B3a outside a project exits 2 (got $RC)" "$([ "$RC" = 2 ] && echo 0 || echo 1)"
printf '%s\n' "$OUT" | tail -1 | grep -qi "could not run"
check "B3b the LAST line is the plain brief verdict" "$?"
printf '%s\n' "$OUT" | tail -1 | grep -c . | grep -qx 1
check "B3c the verdict is one line, not a stack trace" "$?"

# ---- B4: broken manifest -------------------------------------------------------------------
cp "$WORK/repo/.gob/manifest/enforcement.tsv" "$WORK/enforcement.bak"
printf 'not\ta\ttsv\n' >> "$WORK/repo/.gob/manifest/enforcement.tsv"   # append AFTER the header — the header row is NR=1 and is not validated
OUT=$( cd "$WORK/repo" && bash .gob/bin/goblin-verify --brief 2>&1 ); RC=$?
check "B4a a broken manifest exits 3 (got $RC)" "$([ "$RC" = 3 ] && echo 0 || echo 1)"
printf '%s\n' "$OUT" | tail -1 | grep -Eq '^goblin-verify: .*manifest is broken'
check "B4b the brief verdict names the broken manifest, plainly" "$?"
printf '%s\n' "$OUT" | tail -1 | grep -qi "without --brief"
check "B4c it points at the detail the default run carries" "$?"
mv "$WORK/enforcement.bak" "$WORK/repo/.gob/manifest/enforcement.tsv"

# ---- B5: --brief with --json is an error ----------------------------------------------------
brief "$WORK/repo" --json
check "B5a --brief --json exits 2 (got $RC)" "$([ "$RC" = 2 ] && echo 0 || echo 1)"
printf '%s\n' "$OUT" | grep -qi "brief"
check "B5b the conflict names --brief" "$?"

# ---- B6: the default output is UNCHANGED ----------------------------------------------------
DEF=$( cd "$WORK/repo" && bash .gob/bin/goblin-verify --only GT-01 2>&1 ); RC6=$?
check "B6a the default (non-brief) run still exits 0 on a green row" "$([ "$RC6" = 0 ] && echo 0 || echo 1)"
[ "$(printf '%s\n' "$DEF" | grep -c .)" -gt 1 ]
check "B6b the default output keeps its full payload (not collapsed by --brief's shape)" "$?"
printf '%s\n' "$DEF" | grep -q "GT-01"
check "B6c the default output names the row with its payload" "$?"

# ---- B7: the fix is the check command, never the if_not_why prose (0.7.14) --------------------
# brief_row fell back to enforcement.tsv column 7 (if_not_why — the row's declared LIMIT)
# whenever it had no remedy, and the manifest has no remedy column, so the prose was the
# NORMAL path. An agent reads the brief as the thing to DO. Contract: a failing row's fix
# text is column 6, the row's check command, verbatim; column 7 stays in --explain under
# "not covered:". Pinned on SK-05, whose column 7 is prose: an unrecorded pack is dropped
# into the fixture so SK-05 fails and takes a brief row line.
mkdir -p "$WORK/repo/.gob/skills/pack-x"
printf 'vendored after init\n' > "$WORK/repo/.gob/skills/pack-x/SKILL.md"
brief "$WORK/repo"
ROW=$(printf '%s\n' "$OUT" | grep -E '^  SK-05 ')
[ -n "$ROW" ]
check "B7a the fixture: SK-05 fails and takes a brief row line" "$?"
FIX=$(printf '%s\n' "$ROW" | sed -E 's/.* — //')
[ "$FIX" = "goblin-verify --only SK-05" ]
check "B7b the fix text is the row's check command (column 6, verbatim)" "$?"
printf '%s\n' "$OUT" | grep -q 'Proves a pack is intact'
rc=$?
check "B7c the if_not_why prose (column 7) never appears in the brief" "$([ "$rc" -eq 1 ] && echo 0 || echo 1)"
mv "$WORK/repo/.gob/skills/pack-x/SKILL.md" "$WORK/packx-skill.bak"
rmdir "$WORK/repo/.gob/skills/pack-x"

if [ "$fail" -eq 0 ]; then note "t-brief: PASS"; else note "t-brief: FAIL"; fi
exit "$fail"
