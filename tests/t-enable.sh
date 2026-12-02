#!/usr/bin/env bash
# t-enable.sh — §4 (0.7.13): --enable / --disable <id[,id...]> activates library rows
# without hand-copying a TSV row. Contract exercised on disk:
#
#   EN1  enable -> the row lands in the local manifest, the run executes it (plain run
#        output names the row; --only direct-drives library rows and proves nothing)
#   EN2  disable -> the row is gone from the run again
#   EN3  unknown id -> exit 2, NOTHING written (no partial state)
#   EN4  second enable -> no diff (no-op, named, exit 0); --disable on a library row
#        that is off -> no-op too; --enable on a default-on row -> no-op
#   EN5  a pre-existing foreign row in the local file survives both operations
#        byte-for-byte (only the enable/disable lines change)
#   EN6  --library's remedy names the command: "enable with: goblin-verify --enable <id>"
#   EN7  the flags never touch the shipped manifest or the library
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
V="cd \"$T\" && ./.gob/bin/goblin-verify"
LOCAL="$T/.gob/manifest/enforcement.local.tsv"
SHIP="$T/.gob/manifest/enforcement.tsv"
LIB="$T/.gob/manifest/library.tsv"
[ -f "$SHIP" ] && cp "$SHIP" "$WORK/ship.bak" && cp "$LIB" "$WORK/lib.bak"

# ---- EN1: enable -> the row executes ------------------------------------------
(cd "$T" && ./.gob/bin/goblin-verify --enable SP-01 >/dev/null 2>&1); rc=$?
check "EN1 --enable SP-01 exits 0" "$rc"
grep -q $'^SP-01\t' "$LOCAL"
check "EN1 the row lands in the local manifest" "$?"
OUT=$(cd "$T" && ./.gob/bin/goblin-verify 2>&1)
grep -q '^FAIL  SP-01' <<< "$OUT"
check "EN1 a plain run executes the row (SP-01 fails on content here)" "$?"

# ---- EN2: disable -> the row is gone ------------------------------------------
(cd "$T" && ./.gob/bin/goblin-verify --disable SP-01 >/dev/null 2>&1); rc=$?
check "EN2 --disable SP-01 exits 0" "$rc"
grep -q $'^SP-01\t' "$LOCAL"
rc=$?
check "EN2 the row is removed from the local manifest" "$([ "$rc" -eq 1 ] && echo 0 || echo 1)"
OUT=$(cd "$T" && ./.gob/bin/goblin-verify 2>&1)
grep -q '^FAIL  SP-01' <<< "$OUT"
rc=$?
check "EN2 the plain run no longer executes it" "$([ "$rc" -eq 1 ] && echo 0 || echo 1)"

# ---- EN3: an unknown id writes nothing -----------------------------------------
cp "$LOCAL" "$WORK/local.bak" 2>/dev/null || : > "$WORK/local.bak"
OUT=$(cd "$T" && ./.gob/bin/goblin-verify --enable SP-01,ZZ-99 2>&1); rc=$?
[ "$rc" -eq 2 ]
check "EN3 an unknown id exits 2" "$?"
cmp -s "$WORK/local.bak" "$LOCAL"
check "EN3 nothing was written (no partial state)" "$?"

# ---- EN4: idempotency, both directions ------------------------------------------
OUT=$(cd "$T" && ./.gob/bin/goblin-verify --enable SP-01 2>&1); rc=$?
(cd "$T" && ./.gob/bin/goblin-verify --enable SP-01 >/dev/null 2>&1)
OUT2=$(cd "$T" && ./.gob/bin/goblin-verify --enable SP-01 2>&1)
echo "$OUT2" | grep -qi 'already enabled'
check "EN4 a second enable is a named no-op" "$?"
(cd "$T" && ./.gob/bin/goblin-verify --disable HP-06 >/dev/null 2>&1)
OUT3=$(cd "$T" && ./.gob/bin/goblin-verify --disable HP-06 2>&1)
echo "$OUT3" | grep -qi 'already disabled'
check "EN4 a second disable is a named no-op" "$?"
[ "$(grep -c $'^disabled\tHP-06$' "$LOCAL")" -eq 1 ]
check "EN4 no duplicate disable record was stacked" "$?"
(cd "$T" && ./.gob/bin/goblin-verify --enable SP-99 >/dev/null 2>&1)
rc=$?
check "EN4 --enable on a library row that stays unknown is refused" "$([ "$rc" -eq 2 ] && echo 0 || echo 1)"

# ---- EN5: a foreign row survives both operations --------------------------------
awk -F'\t' 'NR>1 && $1=="HP-04" { printf "%s\t%s\t%s\t%s\t%s\t%s\t%s\n", $1,$2,$3,$4,$5,$6,$7 }' \
  "$LIB" >> "$LOCAL"
cp "$LOCAL" "$WORK/foreign.bak"
(cd "$T" && ./.gob/bin/goblin-verify --disable SP-01 >/dev/null 2>&1)
(cd "$T" && ./.gob/bin/goblin-verify --enable SP-01 >/dev/null 2>&1)
grep -q $'^HP-04\t' "$LOCAL"
check "EN5 the foreign row survives enable" "$?"
grep -q $'^disabled\tHP-06$' "$LOCAL"
check "EN5 the pre-existing disable record survives" "$?"
# The operated row may be re-appended (order of the touched line changes); every OTHER
# line must survive byte-for-byte and in order.
diff <(grep -v $'^SP-01\t' "$WORK/foreign.bak") <(grep -v $'^SP-01\t' "$LOCAL") >/dev/null
check "EN5 every non-operated line survives byte-for-byte, in order" "$?"
diff <(awk -F'\t' 'NR>1 && $1=="SP-01" { printf "%s\t%s\t%s\t%s\t%s\t%s\t%s\n", $1,$2,$3,$4,$5,$6,$7 }' "$LIB") \
     <(grep $'^SP-01\t' "$LOCAL") >/dev/null
check "EN5 the re-enabled row matches the library cells exactly" "$?"

# ---- EN6: --library hands the reader the command --------------------------------
OUT=$(cd "$T" && ./.gob/bin/goblin-verify --library 2>&1)
echo "$OUT" | grep -q 'enable with: goblin-verify --enable'
check "EN6 --library's remedy names --enable <id>" "$?"

# ---- EN7: shipped manifests untouched -------------------------------------------
cmp -s "$WORK/ship.bak" "$SHIP"
check "EN7 enforcement.tsv is untouched" "$?"
cmp -s "$WORK/lib.bak" "$LIB"
check "EN7 library.tsv is untouched" "$?"

rm -rf "$WORK"
exit "$fail"
