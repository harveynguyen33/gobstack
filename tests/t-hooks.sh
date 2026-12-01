#!/usr/bin/env bash
# t-hooks.sh — the agent-hooks payload (v3 enhance layer). init --write merges the verify
# gate into an EXISTING .claude/ or .cursor/ directory ONLY (detection, never creation),
# at the vendor-documented PROJECT locations (.claude/settings.json for Claude Code —
# .claude/hooks.json is a plugin path the host never loads; .cursor/hooks.json with
# "version": 1 for Cursor), on BOTH ends (Claude SessionStart + Stop, Cursor sessionStart
# + stop), records one row per hook file in .gob/manifest/hooks.tsv, and --uninstall
# removes only what is ours. The behavioural contract, every clause exercised on disk:
#
#   H1  write  -> the exact bytes exist at .claude/settings.json / .cursor/hooks.json;
#                 no `|| true` anywhere; Cursor carries "version": 1 and both events
#   H2         -> a vendor dir is NEVER created (no .claude/, no hooks, named out loud)
#   H3         -> the hash record exists (vendor, file, sha256, origin) and names the file
#   H4  second write -> idempotent (same bytes, named no-op, the record is kept, not stacked)
#   H5  MERGE  -> foreign keys, values and key order survive; only our events are added;
#                 the record's origin says merged
#   H6  uninstall (created) -> removes ONLY the hash-identical hook (and the record)
#   H7  uninstall vs a MODIFIED created hook -> refuses: the file stays, the edit stays, named
#   H8  uninstall (merged) -> strips only our entries; foreign content stays byte-identical
#   H9  invalid JSON -> never overwritten, named, the hook step fails but the install does not
#   H10 --with-mcp-config is the opt-in it is named as: default writes no .mcp.json,
#       the flag writes the generated registration, and a customized one is never touched
#
# Run by tests/run-tests.sh.
set -uo pipefail

SRC=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
WORK=$(mktemp -d)
fail=0
note() { printf '      %s\n' "$*"; }
check() { if [ "$2" -eq 0 ]; then note "ok   $1"; else note "FAIL $1"; fail=1; fi; }

MCP_BYTES='{"mcpServers":{"gob":{"command":"npx","args":["-y","@techgoblin/gobstack","mcp"]}}}'

# The golden bytes — what init emits for a FRESH (created) hook file. Merging re-serializes
# with the same json.dumps call, so a created file is exactly this text, one trailing newline.
CLAUDE_GOLDEN="$WORK/claude-golden.json"
cat > "$CLAUDE_GOLDEN" <<'EOF'
{
  "hooks": {
    "SessionStart": [
      {
        "hooks": [
          {
            "type": "command",
            "command": "out=$(bash \"$CLAUDE_PROJECT_DIR/.gob/bin/goblin-verify\" --brief 2>&1); rc=$?; if [ \"$rc\" -eq 0 ]; then printf '%s\\n' \"$out\"; else printf '%s\\n' \"$out\" >&2; exit 2; fi"
          }
        ]
      }
    ],
    "Stop": [
      {
        "hooks": [
          {
            "type": "command",
            "command": "out=$(bash \"$CLAUDE_PROJECT_DIR/.gob/bin/goblin-verify\" --brief 2>&1); rc=$?; if [ \"$rc\" -eq 0 ]; then printf '%s\\n' \"$out\"; else printf '%s\\n' \"$out\" >&2; exit 2; fi"
          }
        ]
      }
    ]
  }
}
EOF
CURSOR_GOLDEN="$WORK/cursor-golden.json"
cat > "$CURSOR_GOLDEN" <<'EOF'
{
  "hooks": {
    "sessionStart": [
      {
        "command": "out=$(bash \"$CURSOR_PROJECT_DIR/.gob/bin/goblin-verify\" --brief 2>&1); rc=$?; if [ \"$rc\" -eq 0 ]; then printf '%s\\n' \"$out\"; else printf '%s\\n' \"$out\" >&2; exit 2; fi"
      }
    ],
    "stop": [
      {
        "command": "out=$(bash \"$CURSOR_PROJECT_DIR/.gob/bin/goblin-verify\" --brief 2>&1); rc=$?; if [ \"$rc\" -eq 0 ]; then printf '%s\\n' \"$out\"; else printf '%s\\n' \"$out\" >&2; exit 2; fi"
      }
    ]
  },
  "version": 1
}
EOF

seed() { # seed <dir>
  mkdir -p "$1"
  ( cd "$1" && git init -q -b main && git config user.email t@t && git config user.name t \
    && printf '# t\n' > README.md && git add -A && git commit -qm seed ) >/dev/null 2>&1
}
# The proposal file: the minimal shape --write accepts (one gate + a resolvable map).
proposal() { # proposal <dir>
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
write_install() { # write_install <dir> [extra args...]
  local d="$1"; shift
  proposal "$d"
  ( cd "$d" && bash "$SRC/bin/goblin-init" --write .gob-init-proposal.md --yes "$@" ) 2>&1
}

# ---- H1: write -> the exact bytes exist ---------------------------------------------
seed "$WORK/claude"; mkdir -p "$WORK/claude/.claude"
OUT1=$(write_install "$WORK/claude"); RC1=$?
check "H1a --write with an existing .claude/ exits 0 (got $RC1)" "$([ "$RC1" = 0 ] && echo 0 || echo 1)"
cmp -s "$WORK/claude/.claude/settings.json" "$CLAUDE_GOLDEN"
check "H1b the exact bytes exist at .claude/settings.json" "$?"
printf '%s' "$OUT1" | grep -q "wrote .claude/settings.json"
check "H1c the write is named out loud" "$?"
grep -q '|| true' "$WORK/claude/.claude/settings.json"
check "H1d no \`|| true\` anywhere in the emitted hook" "$([ $? -ne 0 ] && echo 0 || echo 1)"
grep -q '"Stop"' "$WORK/claude/.claude/settings.json"
check "H1e the completion end (Stop) is registered, not just session start" "$?"

# both vendors, one run; the Cursor file carries "version": 1 and both events
seed "$WORK/both"; mkdir -p "$WORK/both/.claude" "$WORK/both/.cursor"
write_install "$WORK/both" >/dev/null 2>&1
cmp -s "$WORK/both/.claude/settings.json" "$CLAUDE_GOLDEN" && \
  cmp -s "$WORK/both/.cursor/hooks.json" "$CURSOR_GOLDEN"
check "H1f an existing .claude/ AND .cursor/ both get their exact vendor shape" "$?"
grep -q '"version": 1' "$WORK/both/.cursor/hooks.json"
check "H1g the Cursor file carries \"version\": 1" "$?"

# ---- H2: a vendor dir is never created ----------------------------------------------
seed "$WORK/none"
OUT2=$(write_install "$WORK/none"); RC2=$?
check "H2a --write with NO vendor dir exits 0 (got $RC2)" "$([ "$RC2" = 0 ] && echo 0 || echo 1)"
[ ! -e "$WORK/none/.claude" ] && [ ! -e "$WORK/none/.cursor" ]
check "H2b no .claude/ or .cursor/ was created" "$?"
[ ! -e "$WORK/none/.claude/settings.json" ] && [ ! -e "$WORK/none/.cursor/hooks.json" ]
check "H2c no hook file anywhere" "$?"
printf '%s' "$OUT2" | grep -q "no .claude/ or .cursor/ directory"
check "H2d the absence is named out loud, not silent" "$?"

# ---- H3: the hash record --------------------------------------------------------------
[ -f "$WORK/claude/.gob/manifest/hooks.tsv" ]
check "H3a the hash record exists next to the mcp preimage clause" "$?"
awk -F'\t' 'NR>1 && $1=="claude" && $2==".claude/settings.json" && $3!="" && $4=="created" {ok=1} END{exit !ok}' \
  "$WORK/claude/.gob/manifest/hooks.tsv"
check "H3b the record names the vendor, the file, a sha256, and origin=created" "$?"
REC_SHA=$(awk -F'\t' '$1=="claude" && $2==".claude/settings.json" {print $3}' "$WORK/claude/.gob/manifest/hooks.tsv")
[ "$REC_SHA" = "$(sha256sum "$WORK/claude/.claude/settings.json" | awk '{print $1}')" ]
check "H3c the recorded hash IS the file-on-disk's sha256" "$?"

# ---- H4: a second write is idempotent --------------------------------------------------
OUT3=$(write_install "$WORK/claude")
check "H4a the second --write exits 0" "$?"
cmp -s "$WORK/claude/.claude/settings.json" "$CLAUDE_GOLDEN"
check "H4b the bytes are unchanged (idempotent)" "$?"
printf '%s' "$OUT3" | grep -q "already carries the generated hooks"
check "H4c the repeat is a named no-op" "$?"
[ "$(awk 'END{print NR}' "$WORK/claude/.gob/manifest/hooks.tsv")" = "2" ]
check "H4d the record still has exactly one data row (never stacked)" "$?"

# ---- H5: MERGE preserves foreign keys, values and key order -----------------------------
seed "$WORK/merge"; mkdir -p "$WORK/merge/.claude"
cat > "$WORK/merge/.claude/settings.json" <<'EOF'
{
  "model": "sonnet",
  "permissions": {"deny": ["Read(.env)"]},
  "hooks": {
    "PreToolUse": [{"hooks": [{"type": "command", "command": "echo foreign"}]}]
  }
}
EOF
write_install "$WORK/merge" >/dev/null 2>&1
python3 - "$WORK/merge/.claude/settings.json" "$SRC/bin/goblin-lib.sh" <<'PY'
import json, re, sys
data = json.load(open(sys.argv[1]))
lib = open(sys.argv[2]).read()
frag = re.search(r'GOB_HOOK_FRAGMENT=["\x27]([^"\x27]+)', lib).group(1)
keys = list(data.keys())
ok = (keys == ["model", "permissions", "hooks"]
      and data["model"] == "sonnet"
      and data["permissions"] == {"deny": ["Read(.env)"]}
      and data["hooks"]["PreToolUse"][0]["hooks"][0]["command"] == "echo foreign"
      and any(frag in h["command"].replace('"', '') for h in data["hooks"].get("SessionStart", [{"hooks": []}])[0]["hooks"])
      and any(frag in h["command"].replace('"', '') for h in data["hooks"].get("Stop", [{"hooks": []}])[0]["hooks"])
      and frag not in json.dumps(data["hooks"]["PreToolUse"]))
sys.exit(0 if ok else 1)
PY
check "H5a merge keeps foreign keys/values/order, adds only our events" "$?"
awk -F'\t' '$1=="claude" && $2==".claude/settings.json" && $4=="merged" {ok=1} END{exit !ok}' \
  "$WORK/merge/.gob/manifest/hooks.tsv"
check "H5b the record says origin=merged" "$?"

# ---- H6: uninstall removes ONLY the hash-identical created hook -------------------------
seed "$WORK/unin"; mkdir -p "$WORK/unin/.claude" "$WORK/unin/.cursor"
write_install "$WORK/unin" >/dev/null 2>&1
( cd "$WORK/unin" && bash "$SRC/bin/goblin-install" --target . --uninstall ) >"$WORK/unin.out" 2>&1
[ ! -e "$WORK/unin/.claude/settings.json" ] && [ ! -e "$WORK/unin/.cursor/hooks.json" ]
check "H6a uninstall removes the hash-identical hooks" "$?"
[ ! -e "$WORK/unin/.gob/manifest/hooks.tsv" ]
check "H6b and the hook record goes with them" "$?"
grep -q "removed .claude/settings.json" "$WORK/unin.out" && grep -q "removed .cursor/hooks.json" "$WORK/unin.out"
check "H6c the removals are named per vendor" "$?"

# ---- H7: uninstall REFUSES a modified created hook ---------------------------------------
seed "$WORK/mod"; mkdir -p "$WORK/mod/.claude"
write_install "$WORK/mod" >/dev/null 2>&1
printf '{"hooks":{"SessionStart":[{"hooks":[{"type":"command","command":"echo mine"}]}]}}' \
  > "$WORK/mod/.claude/settings.json"
( cd "$WORK/mod" && bash "$SRC/bin/goblin-install" --target . --uninstall ) >"$WORK/mod.out" 2>&1; RC7=$?
check "H7a uninstall with a modified hook exits 0 (it is not a failure, it is a keep)" "$([ "$RC7" = 0 ] && echo 0 || echo 1)"
[ "$(cat "$WORK/mod/.claude/settings.json")" = '{"hooks":{"SessionStart":[{"hooks":[{"type":"command","command":"echo mine"}]}]}}' ]
check "H7b the modified hook is untouched on disk" "$?"
grep -q "kept .claude/settings.json (not the recorded bytes: a hook you customized stays)" "$WORK/mod.out"
check "H7c the keep is named with the reason" "$?"
grep -q "removed .gob/manifest/hooks.tsv" "$WORK/mod.out"
check "H7d the record still goes (it is goblin-stack's own file)" "$?"

# ---- H8: uninstall (merged) strips ONLY our entries --------------------------------------
( cd "$WORK/merge" && bash "$SRC/bin/goblin-install" --target . --uninstall ) >"$WORK/merge.out" 2>&1
python3 - "$WORK/merge/.claude/settings.json" "$SRC/bin/goblin-lib.sh" <<'PY'
import json, re, sys
data = json.load(open(sys.argv[1]))
lib = open(sys.argv[2]).read()
frag = re.search(r'GOB_HOOK_FRAGMENT=["\x27]([^"\x27]+)', lib).group(1)
blob = json.dumps(data)
ok = (data["model"] == "sonnet"
      and data["permissions"] == {"deny": ["Read(.env)"]}
      and data["hooks"]["PreToolUse"][0]["hooks"][0]["command"] == "echo foreign"
      and "SessionStart" not in data["hooks"]
      and "Stop" not in data["hooks"]
      and frag not in blob)
sys.exit(0 if ok else 1)
PY
check "H8a uninstall strips our entries; foreign keys and entries stay" "$?"
grep -q "removed the recorded claude hooks from .claude/settings.json (your own entries stay)" "$WORK/merge.out"
check "H8b the strip is named out loud" "$?"

# ---- H9: invalid JSON is never overwritten; install survives the hook step ---------------
seed "$WORK/bad"; mkdir -p "$WORK/bad/.claude"
printf '{ this is not json' > "$WORK/bad/.claude/settings.json"
OUT9=$(write_install "$WORK/bad"); RC9=$?
check "H9a the install still exits 0 (the hook STEP failed, not the install)" "$([ "$RC9" = 0 ] && echo 0 || echo 1)"
[ "$(cat "$WORK/bad/.claude/settings.json")" = '{ this is not json' ]
check "H9b the invalid file is untouched" "$?"
printf '%s' "$OUT9" | grep -qi "not valid JSON"
check "H9c the parse problem is named out loud" "$?"

# ---- H10: --with-mcp-config is a real opt-in --------------------------------------------
[ ! -e "$WORK/claude/.mcp.json" ] && [ ! -e "$WORK/none/.mcp.json" ]
check "H10a the default --write writes NO .mcp.json (the named removal)" "$?"
seed "$WORK/mcp"
OUT7=$(write_install "$WORK/mcp" --with-mcp-config)
[ "$(cat "$WORK/mcp/.mcp.json")" = "$MCP_BYTES" ]
check "H10b --with-mcp-config writes the generated registration" "$?"
OUT8=$(write_install "$WORK/mcp" --with-mcp-config)
printf '%s' "$OUT8" | grep -q "already carries the generated registration"
check "H10c a second run is the named no-op" "$?"
printf '{"mcpServers":{"gob":{"command":"node","args":["/team/own/gob.js"]}}}' > "$WORK/mcp/.mcp.json"
OUT9=$(write_install "$WORK/mcp" --with-mcp-config)
[ "$(cat "$WORK/mcp/.mcp.json")" = '{"mcpServers":{"gob":{"command":"node","args":["/team/own/gob.js"]}}}' ]
check "H10d a customized registration is never overwritten" "$?"
( cd "$WORK/mcp" && bash "$SRC/bin/goblin-install" --target . --uninstall ) >"$WORK/mcp.out" 2>&1
[ "$(cat "$WORK/mcp/.mcp.json")" = '{"mcpServers":{"gob":{"command":"node","args":["/team/own/gob.js"]}}}' ]
check "H10e uninstall keeps a customized registration too" "$?"

if [ "$fail" -eq 0 ]; then note "t-hooks: PASS"; else note "t-hooks: FAIL"; fi
exit "$fail"
