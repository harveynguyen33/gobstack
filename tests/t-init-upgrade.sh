#!/usr/bin/env bash
# t-init-upgrade.sh -- `gob init --write` day one is green, and the NEXT upgrade does not move
# the ground under it.
#
# Both halves were red on 0.7.9 while it was being released (measured 2026-11-30 on a clean
# repo, then again after each fix):
#
#   S1  after `gob init --write`, installed.json's AGENTS.md hash must equal the file on disk.
#       It did not: the installer emitted the record BEFORE init merged the proposal's block
#       into AGENTS.md, so the blessed path reported `IN-02 drift: AGENTS.md recorded <body>
#       now <merged>` on day one while a plain install of the same version was green.
#
#   S2  an --upgrade must not DECLARE a gate the project never chose. init drops the installer's
#       default gate keys on purpose; the installer had no matching rule, so the next upgrade
#       put them back - AGENTS.md changed, AG-01 (which pins that file) went red, and the run
#       printed "no-op: N files unchanged" over the change.
#
#   S3  when a re-install genuinely rewrites the block, it must say so (counted as updated) and
#       append the approval row AG-01 asks for, naming the installer as the actor.
set -uo pipefail

SRC=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT
fail=0
note() { printf '      %s\n' "$*"; }
check() { if [ "$2" -eq 0 ]; then note "ok   $1"; else note "FAIL $1"; fail=1; fi; }
ag_sha() { sha256sum "$1/AGENTS.md" | cut -d' ' -f1; }
rec_sha() { awk -F'"' '/^    "AGENTS\.md": / {print $4; exit}' "$1/.gob/installed.json"; }
gates() { sed -n '/gob:begin/,/gob:end/p' "$1/AGENTS.md" | grep -cE '^gate_[A-Za-z0-9_-]+_cmd:'; }
approvals() { [ -f "$1/.gob/agents.approved" ] && wc -l < "$1/.gob/agents.approved" || echo 0; }
verdict() { ( cd "$1" && bash .gob/bin/goblin-verify 2>&1 ); }

# ---- fixture: a repo whose feature map is valid FM-01/FM-02 --------------------------------
# The entry path is deliberately NOT a bare `t.js`: FM-02's resolution lane can match a short
# token inside the generated AGENTS.md text (measured on 0.7.8), which reports a file the map
# never named. A distinctive path keeps this control about init/upgrade and nothing else.
seed() { # seed <dir>
  local d="$1"
  mkdir -p "$d/features" "$d/src"
  (
    cd "$d"
    git init -q -b main
    git config user.email t@t
    git config user.name t
    printf '# t\n' > README.md
    printf 'console.log("ok")\n' > src/probe.js
    printf '# Features\n\n- [probe](./probe.md) - the one feature\n' > features/README.md
    cat > features/probe.md <<'EOF'
---
feature: probe
entry_paths:
  - src/probe.js
verified: never-driven (2026-11-30)
---
# Probe

ok.

## Sub-features

- ok

## How to get to it (user POV)

- run it

## Driving it with node

Preconditions: node.
**Run it.** Run `node src/probe.js`. One line.

## Gotchas

- none
EOF
    git add -A
    git commit -qm seed
  ) >/dev/null 2>&1
}

proposal() { # proposal <dir>
  ( cd "$1" && python3 - <<'PY'
import pathlib
fm = pathlib.Path('features/probe.md').read_text()
rd = pathlib.Path('features/README.md').read_text()
pathlib.Path('prop.md').write_text("""<!-- gob:begin (gobstack config — edit in place; the parser reads only this block) -->
gate_test_cmd: node src/probe.js
feature_map: features/README.md
source_root: .
<!-- gob:end -->

## gob init summary

- probe

## feature-map

### features/README.md

```md
%s```

### features/probe.md

```md
%s```
""" % (rd, fm))
PY
  )
}

init_write() { ( cd "$1" && node "$SRC/bin/goblin.js" init --write prop.md ) 2>&1; }
upgrade() { ( cd "$1" && bash "$SRC/bin/goblin-install" --target . --upgrade ) 2>&1; }

# ---- S1: day one is green --------------------------------------------------------------
seed "$WORK/r"
proposal "$WORK/r"
OUT=$(init_write "$WORK/r"); RC=$?
check "S1.0 gob init --write exits 0 (got $RC)" "$([ "$RC" = 0 ] && echo 0 || echo 1)"
[ "$RC" = 0 ] || printf '%s\n' "$OUT" | sed 's/^/      /'
check "S1.1 installed.json pins the AGENTS.md that is on disk (IN-02, day one)" \
  "$([ -n "$(rec_sha "$WORK/r")" ] && [ "$(rec_sha "$WORK/r")" = "$(ag_sha "$WORK/r")" ] && echo 0 || echo 1)"
check "S1.2 the block declares ONE gate - the proposal's, not the installer's defaults (got $(gates "$WORK/r"))" \
  "$([ "$(gates "$WORK/r")" = 1 ] && echo 0 || echo 1)"
check "S1.3 init recorded the first AG-01 approval (got $(approvals "$WORK/r"))" \
  "$([ "$(approvals "$WORK/r")" = 1 ] && echo 0 || echo 1)"
( cd "$WORK/r" && git add -A && git commit -qm adopt ) >/dev/null 2>&1
DAY1=$(verdict "$WORK/r")
check "S1.4 day one verifies with 0 failed" \
  "$(printf '%s\n' "$DAY1" | grep -qE ' 0 failed,' && echo 0 || echo 1)"
printf '%s\n' "$DAY1" | grep -E '^FAIL' | sed 's/^/      /'

# ---- S2: the next upgrade is a true no-op ----------------------------------------------
SHA_BEFORE=$(ag_sha "$WORK/r"); GATES_BEFORE=$(gates "$WORK/r"); APP_BEFORE=$(approvals "$WORK/r")
OUT2=$(upgrade "$WORK/r"); RC2=$?
check "S2.0 --upgrade at the same version exits 0 (got $RC2)" "$([ "$RC2" = 0 ] && echo 0 || echo 1)"
check "S2.1 AGENTS.md is byte-identical after the upgrade" \
  "$([ "$(ag_sha "$WORK/r")" = "$SHA_BEFORE" ] && echo 0 || echo 1)"
check "S2.2 the upgrade declared no gate the project did not choose (gates $GATES_BEFORE -> $(gates "$WORK/r"))" \
  "$([ "$(gates "$WORK/r")" = "$GATES_BEFORE" ] && echo 0 || echo 1)"
check "S2.3 no approval row was added by a no-op run ($APP_BEFORE -> $(approvals "$WORK/r"))" \
  "$([ "$(approvals "$WORK/r")" = "$APP_BEFORE" ] && echo 0 || echo 1)"
check "S2.4 the run does not claim no-op over a change" \
  "$(printf '%s\n' "$OUT2" | grep -qE '^updated AGENTS\.md' && echo 1 || echo 0)"
V2=$(verdict "$WORK/r")
printf '%s\n' "$V2" | grep -E '^FAIL' | sed 's/^/      /'
check "S2.5 still 0 failed after the upgrade" \
  "$(printf '%s\n' "$V2" | grep -qE ' 0 failed,' && echo 0 || echo 1)"

# ---- S3: a genuine block rewrite is counted AND recorded --------------------------------
sed -i '/^max_dirty:/d' "$WORK/r/AGENTS.md"
APP_BEFORE=$(approvals "$WORK/r")
OUT3=$(upgrade "$WORK/r"); RC3=$?
check "S3.0 the upgrade over a changed block exits 0 (got $RC3)" "$([ "$RC3" = 0 ] && echo 0 || echo 1)"
check "S3.1 the rewritten key is back (max_dirty)" \
  "$(grep -qE '^max_dirty:' "$WORK/r/AGENTS.md" && echo 0 || echo 1)"
check "S3.2 the run counts it as updated, not unchanged" \
  "$(printf '%s\n' "$OUT3" | grep -qE '^created [0-9]+ . updated 1 ' && echo 0 || echo 1)"
check "S3.3 the approval record grew by one ($APP_BEFORE -> $(approvals "$WORK/r"))" \
  "$([ "$(approvals "$WORK/r")" = $((APP_BEFORE + 1)) ] && echo 0 || echo 1)"
check "S3.4 the new row names the installer as the actor" \
  "$(tail -1 "$WORK/r/.gob/agents.approved" | grep -q 'goblin-install v' && echo 0 || echo 1)"
V3=$(verdict "$WORK/r")
printf '%s\n' "$V3" | grep -E '^FAIL' | sed 's/^/      /'
printf '%s\n' "$V3" | tail -5 | sed 's/^/      | /'
check "S3.5 still 0 failed after the block rewrite" \
  "$(printf '%s\n' "$V3" | grep -qE ' 0 failed,' && echo 0 || echo 1)"

exit "$fail"
