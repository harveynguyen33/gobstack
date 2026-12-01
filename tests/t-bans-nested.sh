#!/usr/bin/env bash
# t-bans-nested.sh — the bans traversal (change 6, gobstack 0.7.12).
#   N1  a ban whose applies_when glob matches a file THREE directories deep is SEEN
#       (matched, detected, its verdict printed) — no globstar required
#   N2  no `shopt` anywhere in bin/goblin-bans (the Bash 3.2 class is deleted, not patched)
#   N3  a traversal that genuinely cannot run is an ERROR with exit 3 — never SKIP, never
#       "not applicable" (a broken setup is never an applicability answer)
#
# RED on 0.7.11: line 190 did `shopt -s globstar ...` inside a subshell (N2 fails there),
# and on a tree where the only match hides in an unreadable directory the glob silently
# matched nothing, so the ban was reported SKIP "not applicable" — N3's discriminator.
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
add_ban() { # add_ban <dir> <id> <applies_when cell>
  printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n' \
    "$2" "Deep sentinel." "src" "echo deep-hit" "the only fix is to remove the sentinel" \
    "there is no escape hatch for a sentinel" "architecture" "t-bans-nested" "$3" \
    >> "$1/.gob/manifest/bans.tsv"
}

# ---- fixture: an installed gob project ---------------------------------------------------
seed "$WORK/repo"
write_install "$WORK/repo"
[ -f "$WORK/repo/.gob/manifest/bans.tsv" ]
check "F0 the fixture installed a ban table" "$?"

# ---- N2: the shopt class is gone ------------------------------------------------------------
# assert no shopt CALL (a command word); prose in a comment is documentation, not a call
grep -En '(^|[;&|(])[[:space:]]*shopt([[:space:]]|$)' "$SRC/bin/goblin-bans" > "$WORK/shopt.grep" 2>&1
check "N2 no shopt call anywhere in goblin-bans (the Bash 3.2 class is deleted)" "$([ -s "$WORK/shopt.grep" ] && echo 1 || echo 0)"

# ---- N1: a match three directories deep is seen ---------------------------------------------
mkdir -p "$WORK/repo/src/a/b/c"
printf 'export const deep = 1;\n' > "$WORK/repo/src/a/b/c/deep.ts"
add_ban "$WORK/repo" BN-99 '**/*.ts'
OUT=$( cd "$WORK/repo" && bash .gob/bin/goblin-bans 2>&1 ); RC=$?
printf '%s\n' "$OUT" | grep -q "BN-99"
check "N1a the deep ban is named in the output (got rc=$RC)" "$?"
printf '%s\n' "$OUT" | grep -v "not applicable" | grep -q "BN-99"
check "N1b it is a real verdict, not a SKIP" "$?"
printf '%s\n' "$OUT" | grep -q "not applicable: no file matches applies_when: \*\*/\*.ts"
check "N1c the glob did NOT silently match nothing" "$([ $? -ne 0 ] && echo 0 || echo 1)"

# ---- N3: an impossible traversal is an ERROR (exit 3), never "not applicable" ----------------
mkdir -p "$WORK/repo/src/vault"
printf 'export const secret = 1;\n' > "$WORK/repo/src/vault/hidden.ts"
chmod 000 "$WORK/repo/src/vault"
OUT=$( cd "$WORK/repo" && bash .gob/bin/goblin-bans 2>&1 ); RC=$?
chmod 755 "$WORK/repo/src/vault"
check "N3a the broken traversal exits 3 (got $RC)" "$([ "$RC" = 3 ] && echo 0 || echo 1)"
printf '%s\n' "$OUT" | grep -qiE "(traversal|ERROR)"
check "N3b the verdict names the traversal error" "$?"
printf '%s\n' "$OUT" | grep -q "not applicable: no file matches"
check "N3c a broken setup is NEVER reported as not applicable" "$([ $? -ne 0 ] && echo 0 || echo 1)"
printf '%s\n' "$OUT" | grep -qi "never \"not applicable\""
check "N3d the fail-closed wording is the printed one" "$?"

if [ "$fail" -eq 0 ]; then note "t-bans-nested: PASS"; else note "t-bans-nested: FAIL"; fi
exit "$fail"
