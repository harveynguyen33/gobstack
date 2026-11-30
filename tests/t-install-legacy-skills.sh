#!/usr/bin/env bash
# t-install-legacy-skills.sh — the install record is HISTORY, never command line (LIMITS #78).
# An earlier goblin-install wrote skills values the current one must keep parsing forever, or
# every later --upgrade exits 2 before vendoring and the repo freezes on a stale engine that
# still reports green — the one failure direction this product must never produce.
#
#   S1  a record carrying "skills": "core" (a value an earlier installer wrote) upgrades
#       cleanly: exit 0, one translation line names it, and the record ends at the
#       equivalent current value ("no")
#   S2  an invented value this tool never wrote ("wat") is STILL refused loudly, and the
#       record is left exactly as it was (the boundary: our history parses, anything goes does not)
#   S3  the stale-engine row: IN-02 FAILs — naming BOTH versions — when the record's declared
#       version differs from the running engine's, and passes when they agree
set -uo pipefail

SRC=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT
fail=0
note() { printf '      %s\n' "$*"; }
check() { if [ "$2" -eq 0 ]; then note "ok   $1"; else note "FAIL $1"; fail=1; fi; }

seed() { # seed <dir>
  mkdir -p "$1"
  ( cd "$1" && git init -q -b main && git config user.email t@t && git config user.name t \
    && printf '# t\n' > README.md && git add -A && git commit -qm seed ) >/dev/null 2>&1
}
install() { # install <dir> [args...]
  local d="$1"; shift
  ( cd "$d" && bash "$SRC/bin/goblin-install" --target . "$@" ) 2>&1
}
record_skills() { grep -o '"skills": "[^"]*"' "$1/.gob/installed.json"; }
record_version() { grep -o '"version": "[^"]*"' "$1/.gob/installed.json"; }
engine_version() { grep -o 'GOBLIN_VERIFY_VERSION="[^"]*"' "$1/.gob/bin/goblin-verify" | cut -d'"' -f2; }

# ---- S1: the legacy value "core" upgrades cleanly and lands on the current equivalent ------
seed "$WORK/legacy"
OUT0=$(install "$WORK/legacy"); RC0=$?
check "S1.0 the seed install exits 0 (got $RC0)" "$([ "$RC0" = 0 ] && echo 0 || echo 1)"
sed -i 's/"skills": "no"/"skills": "core"/' "$WORK/legacy/.gob/installed.json"
check "S1.0b the fixture record now carries the legacy value" \
  "$(record_skills "$WORK/legacy" | grep -qx '"skills": "core"' && echo 0 || echo 1)"
OUT1=$(install "$WORK/legacy" --upgrade); RC1=$?
check "S1.1 --upgrade with a legacy \"core\" record exits 0 (got $RC1)" "$([ "$RC1" = 0 ] && echo 0 || echo 1)"
check "S1.2 the run names the translation" \
  "$(printf '%s' "$OUT1" | grep -qF 'skills: recorded "core" now means the 5 core skills' && echo 0 || echo 1)"
check "S1.3 the record ends at the equivalent current value" \
  "$(record_skills "$WORK/legacy" | grep -qx '"skills": "no"' && echo 0 || echo 1)"
check "S1.4 a second upgrade stays a no-op (the translated record is stable)" "$( {
  OUT1B=$(install "$WORK/legacy" --upgrade); RC1B=$?
  [ "$RC1B" = 0 ] && printf '%s' "$OUT1B" | grep -q 'no-op:' && echo 0 || echo 1
} )"

# ---- S2: an invented value is still refused, loudly, and nothing is written ----------------
seed "$WORK/wat"
install "$WORK/wat" >/dev/null
sed -i 's/"skills": "no"/"skills": "wat"/' "$WORK/wat/.gob/installed.json"
OUT2=$(install "$WORK/wat" --upgrade); RC2=$?
check "S2.1 --upgrade with an invented \"wat\" record is refused (got rc $RC2)" "$([ "$RC2" != 0 ] && echo 0 || echo 1)"
check "S2.2 the refusal names the bad value" \
  "$(printf '%s' "$OUT2" | grep -q 'unknown --skills name(s): wat' && echo 0 || echo 1)"
check "S2.3 the record is left untouched" \
  "$(record_skills "$WORK/wat" | grep -qx '"skills": "wat"' && echo 0 || echo 1)"

# ---- S3: the stale-engine row — the record's version must equal the running engine's -------
seed "$WORK/fresh"
install "$WORK/fresh" >/dev/null
check "S3.1 an intact install passes IN-02" "$( ( cd "$WORK/fresh" && bash .gob/bin/goblin-verify --only IN-02 >/dev/null 2>&1 ); echo $? )"
# The stale value must be written without naming the CURRENT version: a fixture that pins the
# version string goes vacuous the moment VERSION moves (measured 2026-11-30: bumping 0.7.8 ->
# 0.7.9 made this sed match nothing, the record kept the engine's version, IN-02 passed, and
# the control that guards the stale-engine clause read as a defect in the product).
sed -i 's/"version": "[^"]*"/"version": "0.0.9"/' "$WORK/fresh/.gob/installed.json"
OUT3=$( cd "$WORK/fresh" && bash .gob/bin/goblin-verify --only IN-02 2>&1 ); RC3=$?
EV=$(engine_version "$WORK/fresh")
check "S3.2 a stale record version FAILs IN-02 (got rc $RC3)" "$([ "$RC3" != 0 ] && echo 0 || echo 1)"
check "S3.3 the FAIL names the record's version (0.0.9)" \
  "$(printf '%s' "$OUT3" | grep -q '0.0.9' && echo 0 || echo 1)"
check "S3.4 the FAIL names the engine's version ($EV)" \
  "$(printf '%s' "$OUT3" | grep -q "$EV" && echo 0 || echo 1)"
check "S3.5 the FAIL is the version pair on one line" \
  "$(printf '%s' "$OUT3" | grep -qE "record 0.0.9, engine $EV" && echo 0 || echo 1)"

echo
if [ "$fail" -eq 0 ]; then echo "t-install-legacy-skills: PASS"; else echo "t-install-legacy-skills: FAIL"; fi
exit "$fail"
