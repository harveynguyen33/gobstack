#!/usr/bin/env bash
# t-verify-red.sh — PR-03, the negative control. Every target-scope row must go RED under its
# own violation. A verifier that only ever prints GREEN is a failure, and this is the file that
# proves it is not one. Run by tests/run-tests.sh.
#
# One control per target-scope row: 116 `expect_red` call sites and 47 `expect_green`
# — 163 calls over all 67 of the rule set's target rows (the four source-scope rows
# carry controls of their own in tests/run-tests.sh). Batch 2b-ii: 38 of those 67 rows are
# off-by-default (the LIBRARY, manifest/library.tsv); this file drives them by first enabling
# them (enable_lib_row) exactly as a repo would, so no moved check loses its control. Measured at
# this revision: 67 distinct ids against the matrix+library, 0 phantom ids and 0 target row left
# The census is recomputed from this file by tests/t-doc-promises.sh;
# README's census sentence must read `163 over 67 target rows`.
#
# The rows whose check column is literally `advisory` carry a WIRE control: it replaces the row's
# check with a command that fails and proves the row is wired into the runner, not that the rule
# bites (there is nothing to bite). The `--only <id>` form is used so a mutation in one row cannot
# be masked by another row failing first. For a row whose check a later pass rewrote, the control
# is RED on the pre-fix tree as well as after (D4/PT-01, D5/SP-03, D6/CL-02, D7/HS-01, D10/CL-01,
# D12/DS-01, D13/SK-03).

set -uo pipefail

SRC=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
WORK=$(mktemp -d)
TARGET="$WORK/target"
fail=0
note() { printf '      %s\n' "$*"; }
check() { if [ "$2" -eq 0 ]; then note "ok   $1"; else note "FAIL $1"; fail=1; fi; }

printf '# a fixture standard\nthe house style lives here\n' > "$WORK/standard.md"

mkdir -p "$TARGET" && cd "$TARGET"
git init -q -b main
git config user.name "Test Runner"
git config user.email "runner@example.com"
printf '# target\n' > README.md
git add -A && git commit -q -m "chore: seed"
PRE_CHANGE=$(git rev-parse --short HEAD)

# W6 neutral-first: the default install is skills=no, and this fixture's SK-*/AU-* controls
# need their subjects — the installed skills are what the
# mutations below violate. So the fixture opts in explicitly.
bash "$SRC/bin/goblin-install" --target "$TARGET" --skills yes --practice "$WORK/standard.md" >/dev/null 2>&1
git add -A && git commit -q -m "chore: install gobstack"
sed -i "s/^- HEAD when this file was written: .*/- HEAD when this file was written: \`$(git rev-parse --short HEAD)\`/" HANDOFF.md
git add -A && git commit -q -m "docs: HANDOFF names the HEAD it describes"

bash .gob/bin/goblin-verify >/dev/null 2>&1
check "the fixture starts GREEN (nothing below is measured against a broken baseline)" "$?"

# V3-1: the ban lane has to reach the WRITER, not only the post-mortem. AGENTS.md is the file a
# session reads first in an adopted repo, so the engine and the `bans:` switch are named there.
# RED on the pre-change tree (0 mentions), which is what the assertion is for.
grep -q 'goblin-bans' AGENTS.md
check "the installed AGENTS.md names the ban engine (V3-1)" "$?"

BK="$WORK/backup"
mkdir -p "$BK"
cp -a HANDOFF.md "$BK/HANDOFF.md"
cp -a AGENTS.md "$BK/agents.md"
cp -a .gob/installed.json "$BK/installed.json"
cp -a .gob/manifest/enforcement.tsv "$BK/enforcement.tsv"
cp -a .gob/skills/goblin-handoff/SKILL.md "$BK/SKILL.md"
cp -a "$WORK/standard.md" "$BK/standard.md"
cp -a .gob/skills/goblin-verify-author/SKILL.md "$BK/verify-author-SKILL.md"
cp -a .gob/boundary-waivers "$BK/boundary-waivers"
cp -a .gob/manifest/bans.tsv "$BK/bans.tsv"
# v2 DELETION NOTE (wave B): the CI lane is gone product-wide - no .github/workflows is
# installed and CL-01 no longer names ci-gate. The W4 backup of .github and the whole PG-05/
# PG-06 workflow-mutation family it served are deleted with it (the same treatment
# t-verify-green gave the CI controls).
# .gitignore is mutated by m_sc_02 and must come back byte-for-byte: the fixture-green check at
# the end of this file is what caught its absence.
cp -a .gitignore "$BK/gitignore"
# Z1-4: the harness set. The replay controls below REPLACE checks/*.mjs with a harness that is
# RED on both trees - they have to, because the shipped scaffold (`assert.mjs`) asserts something
# true by construction and so is GREEN on the pre-change tree, which would make HS-02 FAIL for a
# reason unrelated to the declared command. The scaffold comes back byte-for-byte.
cp -a checks/assert.mjs "$BK/assert.mjs"
# W1: the IN-02 clause-2 control deletes .gob/bin and .gob/manifest wholesale, so
# the whole engine payload is backed up (once, here) and rebuilt by restore_all.
cp -a .gob/bin "$BK/bin"
cp -a .gob/manifest "$BK/manifest"

restore_all() {
  cp -a "$BK/HANDOFF.md" HANDOFF.md
  cp -a "$BK/agents.md" AGENTS.md
  cp -a "$BK/installed.json" .gob/installed.json
  # W1: the IN-02 clause-2 control deletes .gob/bin and .gob/manifest wholesale,
  # so the restore rebuilds them from the backup before the per-file copies below.
  rm -rf .gob/bin .gob/manifest
  cp -a "$BK/bin" .gob/bin
  cp -a "$BK/manifest" .gob/manifest
  cp -a "$BK/SKILL.md" .gob/skills/goblin-handoff/SKILL.md
  cp -a "$BK/standard.md" "$WORK/standard.md"
  cp -a "$BK/verify-author-SKILL.md" .gob/skills/goblin-verify-author/SKILL.md
  cp -a "$BK/gitignore" .gitignore
  rm -f checks/green.mjs checks/red.mjs newfile.txt todo-marker.mjs ROUND-001-SPEC.md stray.txt \
        ROUND-000-SPEC.md .gob/state.json .gob/last-gate-line .gob/.ds-report \
        .envrc package.json reference-manifest.json node_modules/a-package/index.js
  # P15: the four RC- controls declare a corpus in directories a class-A install does not have, so
  # the last thing each leaves behind is removed here (the r_rc03_git hook only handles the index).
  rm -rf manifests refs notes node_modules
  # Z2-3's harness carries shell metacharacters in its NAME, so it needs its own rm: `checks/*.mjs`
  # would expand to it, but an unquoted glob in a restore path is exactly the habit that control
  # exists to break.
  rm -f 'checks/z2;true;#.mjs'
  rm -f checks/hv01-lit.mjs checks/harness.py
  # AG-01's controls leave an approval record behind (the fixture ships none by design):
  # untracked, so no backup copy exists to restore over it.
  rm -f .gob/agents.approved
  cp -a "$BK/assert.mjs" checks/assert.mjs
  rm -f reviews/fixture-*.md
  rm -rf reports
  rm -rf dist src app features
  git add -A >/dev/null 2>&1
  git commit -q -m "test: restore fixture" >/dev/null 2>&1 || true
}

# enable_lib_row <id> — batch 2b-ii: a moved row is OFF by default, so its negative control must
# first ENABLE it the way a repo would: append the row (from library.tsv, its 7 matrix columns)
# to the matrix the run reads. Called BEFORE the mutation so m_row_fails — which edits a row of
# the matrix — can find the row it means. The restore (restore_all rebuilds .gob/manifest from
# $BK, which holds library.tsv too) removes it again, so no control leaks a row into the next.
enable_lib_row() {
  local id="$1"
  awk -F'\t' -v x="$id" 'NR>1 && $1==x {f=1} END{exit !f}' .gob/manifest/enforcement.tsv && return 0
  awk -F'\t' -v x="$id" 'NR>1 && $1==x {print $1"\t"$2"\t"$3"\t"$4"\t"$5"\t"$6"\t"$7}' \
    .gob/manifest/library.tsv >> .gob/manifest/enforcement.tsv
}

# expect_red <label> <row id> <expected exit> <mutate fn> [workdir] [restore fn]
# (declared with `function` so that `grep -c '^expect_red'` counts controls, not the definition)
function expect_red {
  local label="$1" id="$2" want="$3" mutate="$4" dir="${5:-}" restore="${6:-restore_all}"
  local out rc
  if [ -n "$dir" ]; then ( cd "$dir" && enable_lib_row "$id" && "$mutate" ); else enable_lib_row "$id"; "$mutate"; fi
  if [ -n "$dir" ]; then out=$( cd "$dir" && bash .gob/bin/goblin-verify --only "$id" 2>&1 ); rc=$?
  else out=$(bash .gob/bin/goblin-verify --only "$id" 2>&1); rc=$?; fi
  if [ "$rc" = "$want" ]; then
    note "ok   $label -> $id exit $rc ($(printf '%s' "$out" | grep -m1 -E '^FAIL|^error' | cut -c1-88))"
  else
    note "FAIL $label -> $id exit $rc, wanted $want"
    printf '%s\n' "$out" | sed 's/^/        /'
    fail=1
  fi
  if [ -n "$dir" ]; then ( cd "$dir" && "$restore" ); else "$restore"; fi
}

# expect_green <label> <row id> <mutate fn> [workdir] [restore fn]
# The mirror of expect_red: F4 gave HP-02 a closed alias set and scoped HP-03 to the Gates
# section, so two of its controls assert that a HANDOFF the pre-change rows rejected now passes.
# Declared with `function` for the same reason expect_red is.
function expect_green {
  local label="$1" id="$2" mutate="$3" dir="${4:-}" restore="${5:-restore_all}"
  local out rc
  if [ -n "$dir" ]; then ( cd "$dir" && enable_lib_row "$id" && "$mutate" ); else enable_lib_row "$id"; "$mutate"; fi
  if [ -n "$dir" ]; then out=$( cd "$dir" && bash .gob/bin/goblin-verify --only "$id" 2>&1 ); rc=$?
  else out=$(bash .gob/bin/goblin-verify --only "$id" 2>&1); rc=$?; fi
  if [ "$rc" = "0" ]; then
    note "ok   $label -> $id exit 0 ($(printf '%s' "$out" | grep -m1 -E '^PASS' | cut -c1-88))"
  else
    note "FAIL $label -> $id exit $rc, wanted 0"
    printf '%s\n' "$out" | sed 's/^/        /'
    fail=1
  fi
  if [ -n "$dir" ]; then ( cd "$dir" && "$restore" ); else "$restore"; fi
}

# expect_skip <label> <row id> <mutate fn> [workdir] [restore fn]
# The gate contract the SC/HS fixes enforce: a row that inspected ZERO items returns SKIP(3)
# with a non-empty reason naming what it could not see - never a green count, never a FAIL.
# Every row's skip except AG-01's stays exit 0 under --only (the engine's single-selection
# rule), so the control reads the LINE, not the code: it wants a SKIP verdict and a reason.
# Declared with `function` so `grep -c '^expect_skip'` counts controls, not the definition.
function expect_skip {
  local label="$1" id="$2" mutate="$3" dir="${4:-}" restore="${5:-restore_all}"
  local out rc line
  if [ -n "$dir" ]; then ( cd "$dir" && enable_lib_row "$id" && "$mutate" ); else enable_lib_row "$id"; "$mutate"; fi
  if [ -n "$dir" ]; then out=$( cd "$dir" && bash .gob/bin/goblin-verify --only "$id" 2>&1 ); rc=$?
  else out=$(bash .gob/bin/goblin-verify --only "$id" 2>&1); rc=$?; fi
  line=$(printf '%s\n' "$out" | grep -m1 -E "^SKIP +$id  ")
  if [ "$rc" = "0" ] && [ -n "$line" ] && [ -n "$(printf '%s' "$line" | sed -E "s/^SKIP +$id  //")" ]; then
    note "ok   $label -> $id skip ($(printf '%s' "$line" | cut -c1-88))"
  else
    note "FAIL $label -> $id exit $rc, wanted a SKIP with a non-empty reason"
    printf '%s\n' "$out" | sed 's/^/        /'
    fail=1
  fi
  if [ -n "$dir" ]; then ( cd "$dir" && "$restore" ); else "$restore"; fi
}

# ---- mutations: the exact violation each row exists to catch ------------------
m_in_01()         { sed -i '/"version"/d' .gob/installed.json; }
m_edit_practice() { printf '# an edited byte\n' >> "$WORK/standard.md"; }
m_blank_row()     { sed -i -E 's/^(HP-05\t[^\t]*\t[^\t]*\t[^\t]*\t[^\t]*\t)[^\t]*/\1/' .gob/manifest/enforcement.tsv; }
m_in_04()         { sed -i 's|^  "refused": {|  "refused": {\n    "checks/gone.mjs": "deadbeef",|' .gob/installed.json; }
# Z1-5: a typo in the `enforced_by` cell. docs/GUIDE.md calls the enum closed; before the
# fix NOTHING read the column, so this changed no verdict anywhere in the run.
m_bad_enum()      { awk -F'\t' -v OFS='\t' '{ if ($1=="BN-01") $4="bogus"; print }' .gob/manifest/enforcement.tsv > .gob/manifest/enforcement.tsv.n && mv .gob/manifest/enforcement.tsv.n .gob/manifest/enforcement.tsv; }

m_drop_handoff()  { rm -f HANDOFF.md; git add -A >/dev/null 2>&1; git commit -q -m "test: drop handoff" >/dev/null 2>&1; }
m_drop_heading()  { sed -i 's/^## Gates$/#### Gates/' HANDOFF.md; git add -A >/dev/null 2>&1; git commit -q -m "test: demote the Gates heading" >/dev/null 2>&1; }
# The row's WIRING control: it strips every date in the file, so it is RED on the pre-change row
# and on the new one alike. Kept for that reason - it proves the id is honoured and the row can
# still go red - and it proves nothing about which line the row reads (see the two G8-2 controls).
m_no_date()       { sed -i -E 's/measured [0-9]{4}-[0-9]{2}-[0-9]{2}/measured/g' HANDOFF.md; }
# G8-2, direction 1: the date goes from every line EXCEPT the template's example, i.e. from the
# REAL gate line the row is supposed to check. Measured at 43f7f69 this left the row GREEN: the
# old matcher's keyword list (tsc|build|hex|safelist|n/n) did not contain the shipped gate name
# `commit`, so the only gate-shaped line it could see was the example prose.
m_no_date_real()  { sed -i -E '/Example of the required form/!s/measured [0-9]{4}-[0-9]{2}-[0-9]{2}/-/g' HANDOFF.md; }
# G8-2, direction 2: the date goes from the EXAMPLE only. Measured at 43f7f69 this made the row
# FAIL - the fault was the other way round, and that is the proof the row tested the template
# rather than the artifact. Prose is not a gate number, so it now PASSES.
m_no_date_example() { sed -i -E '/Example of the required form/s/measured [0-9]{4}-[0-9]{2}-[0-9]{2}/-/g' HANDOFF.md; }

# ---- F4's four controls: HP-02 slot-based, HP-03 scoped to the Gates section ------------------
# Each is RED on the pre-change rows (the shipped `for h in 'State' 'Gates' ...` grep and the
# whole-file awk), which is what makes it a control rather than a restatement:
#   m_phantom_state  a heading that merely CONTAINS "State" - the old grep passed it (phantom);
#   m_hist_lines     the record PROJECT-PRACTICE section 1 requires, which the old awk reddened;
#   m_alias_vocab    the model repo's own vocabulary, which the old literal strings rejected;
#   m_no_gate_line   a Gates section with nothing in it - the old awk had no n==0 clause.
m_phantom_state() { sed -i 's|^## State$|## ⚠️ BOARD STATE|' HANDOFF.md; }
m_alias_vocab()   { sed -i -e 's|^## State$|## Status|' -e 's|^## Gates$|## Gate|' \
                         -e 's|^## Next steps$|### NEXT|' \
                         -e 's|^## NOT verified$|## Pending his device test|' HANDOFF.md; }
m_hist_lines()    { awk '
  /^## Next steps$/ && !d {
    print "## Round log"
    for (i = 1; i <= 20; i++) print "- round " i ": tsc=0 · build=0 · " i "/" i " harnesses green"
    print ""
    d = 1
  }
  { print }
' HANDOFF.md > HANDOFF.md.new && mv HANDOFF.md.new HANDOFF.md; }
m_no_gate_line()  { awk '
  /^## Gates$/ {print; inG = 1; next}
  inG && /^#{1,3}[[:space:]]/ {inG = 0}
  inG && /Example of the required form/ {print; next}
  inG && /^[[:space:]]*[-*][[:space:]]/ {next}
  {print}
' HANDOFF.md > HANDOFF.md.new && mv HANDOFF.md.new HANDOFF.md; }
m_row_fails()     { awk -F'\t' -v OFS='\t' -v x="$1" 'NR==1{print;next} {if ($1==x) $6="false"; print}' .gob/manifest/enforcement.tsv > .gob/manifest/enforcement.tsv.new; mv .gob/manifest/enforcement.tsv.new .gob/manifest/enforcement.tsv; }
m_hp_04()         { m_row_fails HP-04; }
m_no_head()       { sed -i -E 's/`[0-9a-f]{7,40}`/`deadbee`/' HANDOFF.md; }

m_drop_spec()     { rm -f ./*-SPEC.md; git add -A >/dev/null 2>&1; git commit -q -m "test: drop spec" >/dev/null 2>&1; }
m_untracked_spec() { printf '# a round nobody committed\n\n- AC1: `x` prints `y`\n' > ROUND-001-SPEC.md; }
# FIX 3: a default install ships no *-SPEC.md (the SP-* rows are library rows). The control
# therefore PLANTS the artefact the row reads, with the exact defect, rather than appending to an
# installed file. SP-03 scans ./*-SPEC.md for an AC bullet that is uncheckable (no backticks/ops).
m_feely_ac()      { printf '# a round spec\n\n- AC9: the panel feels right\n' > ROUND-000-SPEC.md; }

# v2 gate shape: one flat `gate_<name>_cmd:` line per gate, so dropping the gates is
# dropping every such line (GT-01: `no gate declared`).
m_no_gates()      { sed -i '/^gate_[A-Za-z0-9_-]*_cmd:/d' AGENTS.md; }
# G8-3: a DECLARED gate that loses its `cmd:` used to survive as a silent drop from GT-01's
# count (`1 declared gate(s)` for a config that declares two). Three forms, all of them a
# one-line edit: the cmd line deleted, re-indented out of the gate block, and blanked.
# G8-3's three yaml-era forms map onto the flat shape like this: the deleted-cmd form is
# the key line deleted; the blanked-cmd form is the key with a value-less line (the reader
# stores exactly that form, so it is a distinct state, and g_agents_gates hands GT-01 an
# empty cmd for it). The re-indented form has NO flat analogue - a gate's name and its cmd
# are one line, so there is nothing to indent out of anything - and that control is
# DELETED with the shape rather than faked: a fake would be a mutation that merely
# duplicates the blank form under an old name.
m_gate_blank_cmd(){ sed -i 's/^gate_commit_cmd: .*/gate_commit_cmd:/' AGENTS.md; }
m_break_gate()    { sed -i 's|^gate_commit_cmd: .*|gate_commit_cmd: false|' AGENTS.md; }
m_drop_gate_line(){ rm -f .gob/last-gate-line; }
# The class-A ratchet is the PERF metric (G4 D2): the TODO count moved into the `todo_ceiling`
# gate. So m_no_ratchet strips the metric name and m_ratchet_rise grows the measured number.
m_no_ratchet()    { sed -i 's/^ratchet\.name:.*/ratchet.name:/' AGENTS.md; }
m_ratchet_rise()  { mkdir -p dist/assets; printf 'console.log("a byte that was not there before")\n' > dist/assets/chunk.js; }
m_todo_gate()     { sed -i 's/-le 160/-le 0/' AGENTS.md; printf '// TODO: over the ceiling\n' > todo-marker.mjs; }
# The default todo_ceiling command is a text probe over the working tree. Before it grew its
# --exclude-dir flags it walked dependency and build directories too, so a fresh install with
# its dependencies on disk failed GT-02 on a count that was not the repo's own code. The GREEN
# half below is the failure mode the excludes remove: 161 TODO lines under node_modules/ at the
# untouched 160 ceiling. The RED half above (m_todo_gate) is unchanged and proves a TODO in a
# source file still bites - that one must stay RED after the excludes, or the fix over-corrected.
m_todo_vendored() { mkdir -p node_modules/a-package; for i in $(seq 1 161); do printf '// TODO: vendored, not the repos own code\n'; done > node_modules/a-package/index.js; }

m_no_harness_dir() { sed -i 's|^harness_dir: .*|harness_dir: nowhere|' AGENTS.md; }
pin_pre_change() { sed -i "s/^replay\.commit:.*/replay.commit: $PRE_CHANGE/" AGENTS.md; }
m_green_harness() { printf 'console.log("PASS  nothing\\n"); process.exit(0);\n' > checks/green.mjs; git add -A >/dev/null 2>&1; git commit -q -m "test: a harness green on both trees" >/dev/null 2>&1; pin_pre_change; }
m_hs_03()         { m_row_fails HS-03; }
# Z1-4: `replay.cmd` was read only to assert it was non-empty, and the row ran `node <file>`
# itself - so the declared command and its `{name}` placeholder were decorative and `false`
# changed no verdict. The harness set has to be RED on the pre-change tree for the difference to
# be visible at all: the shipped scaffold `assert.mjs` asserts something TRUE by construction and
# is therefore GREEN on the pre-change tree, which would make HS-02 fail for an unrelated reason.
#   m_replay_all_red   the GREEN half: a harness RED on both trees, run by the declared command
#                      (`node checks/{name}.mjs`) -> PASS, so the row is not always-red;
#   m_replay_cmd_false the RED half: the same tree with `replay.cmd: false`, a command that
#                      interpolates no `{name}` and so replayed nothing.
m_replay_all_red()   { rm -f checks/*.mjs; printf 'process.exit(1)\n' > checks/red.mjs; pin_pre_change; }
m_replay_cmd_false() { m_replay_all_red; sed -i 's/^replay\.cmd:.*/replay.cmd: false/' AGENTS.md; }
# Z2-3: the harness FILE NAME is part of the command text the shell parses, because Z1-4 made the
# row run the DECLARED command instead of `node "$f"`. The name is therefore substituted shell-
# quoted, and this is the measurement: the file is named with `;` and `#`. Unquoted, the name
# split into two commands and the trailing `true` decided the exit code, so the row reported the
# file GREEN on the pre-change tree and FAILed - measured on 846c132's bin/goblin-verify: rc 1,
# "z2;true;#.mjs was GREEN on the pre-change tree". Quoted, `node` receives ONE argument, the
# harness runs, exits 1, and the row passes - which is what this control asserts.
m_replay_meta_name() { rm -f checks/*.mjs; printf 'process.exit(1)\n' > 'checks/z2;true;#.mjs'; pin_pre_change; }
# D-row gates (audit 2026-11-25): a surface the row cannot see into used to answer with a green
# count of things it never read. Each mutation strips the surface to zero; the expect_skip
# controls below assert the SKIP with a reason, and the mirror controls above keep the shapes
# the row CAN see passing and failing exactly as before.
m_no_js_files()      { rm -f checks/assert.mjs; }
# The audit's second defect (found reviewing the SC-03 fix above): the zero-inspection gate
# counted the kit's OWN scaffold, so a fresh install with zero application JS answered
# `PASS  SC-03  0 client-visible secret-shaped name(s); no build output to scan for clause 2`
# over the checks/assert.mjs file the installer itself wrote. The fixture's resting state IS
# that shape - scaffold installed, no application source - so this control's mutation is a
# no-op, like m_sc_05_no_handler; js_source_count now excludes the declared harness dir.
m_sc_03_scaffold_only() { :; }
m_sc_05_noroutes()   { sed -i 's|^security\.write_routes:.*|security.write_routes:|' AGENTS.md; }
# SC-05's default-fixture shape: the declaration stands (installed default `app src/app`) and
# the fixture plants no route file, so the row matches nothing.
m_sc_05_no_handler() { :; }
m_hs_02_no_harness() { rm -f checks/*.mjs; pin_pre_change; }
m_hs_02_py_harness() { rm -f checks/*.mjs; printf 'def test_placeholder():\n    pass\n' > checks/harness.py; pin_pre_change; }
# HV-01's false-RED fix: the probe reads import/require syntax, so a non-JS harness file is
# not examined; a dir with only non-JS files is a zero-inspection SKIP.
m_hv01_py_harness()  { rm -f checks/*.mjs; printf 'doc = {"nodes": [{"id": "a"}]}\nassert doc["nodes"], "has nodes"\n' > checks/harness.py; }

m_cm_02()         { m_row_fails CM-02; }
m_dirty_tree()    { printf 'untracked\n' > newfile.txt; }


m_review_no_sha() { mkdir -p reviews; printf 'head: 0000000000000000000000000000000000000000\nbase: %s\npatch-id: x\nstakes: S1\n' "$PRE_CHANGE" > reviews/fixture-def5678.md; }
m_bad_stakes()    { mkdir -p reviews; printf 'head: %s\nbase: %s\npatch-id: x\nstakes: S9\n' "$(git rev-parse HEAD)" "$PRE_CHANGE" > reviews/fixture-pg02.md; }
m_bad_review()    { mkdir -p reviews; printf 'head: %s\nbase: %s\npatch-id: deadbeef\nstakes: S2\nchecks-run:\n' "$(git rev-parse HEAD)" "$PRE_CHANGE" > reviews/fixture-abc1234.md; }

m_tracked_runtime() { sed -i 's|^runtime_data: .*|runtime_data: [README.md]|' AGENTS.md; }
m_drop_ds_report()  { rm -f .gob/.ds-report; }

m_doc_01()        { m_row_fails DOC-01; }
m_doc_02()        { m_row_fails DOC-02; }

# ---- the security and perf rows (G4): SC-01..SC-05, PF-01 --------------------------------------
# (SC-09 was a library advisory and is withdrawn 2026-11-25; see
# docs/AUDIT-2026-11-25-framework-agnostic.md.)
# Every mutation is the exact failure the row's why-cell names, and every one is a file a real
# repo produces by accident: a dotenv-family file that got added, an ignore rule narrowed by
# hand, a client-visible key name, a cookie written without flags, a write route with no
# validator, a manifest with no lockfile, an audit record nobody re-took, an install hook nobody
# decided on.
m_sc_01()  { printf 'export TOKEN=x\n' > .envrc; git add -A >/dev/null 2>&1; git commit -q -m "test: a tracked dotenv-family file" >/dev/null 2>&1; }
m_sc_02()  { sed -i '/^\.env$/d' .gitignore; }
m_sc_03()  { mkdir -p src; printf 'export const k = process.env.NEXT_PUBLIC_API_SECRET_KEY;\n' > src/config.ts; }
m_sc_04()  { mkdir -p src; printf 'document.cookie = "theme=dark";\n' > src/cookie.ts; }
m_sc_05()  { mkdir -p app/api/contact; printf 'export async function POST(req) {\n  const b = await req.json();\n  await save(b);\n}\n' > app/api/contact/route.ts; }
m_sc_06()  { printf '{"name":"fixture","version":"1.0.0"}\n' > package.json; }
m_pf_01()  { sed -i -e 's/^perf\.metric:.*/perf.metric: client_js_bytes/' -e 's/^perf\.baseline_commit:.*/perf.baseline_commit: 0000000000000000000000000000000000000000/' -e 's/^perf\.baseline_value:.*/perf.baseline_value: 1/' -e 's/^perf\.measured:.*/perf.measured: 2026-01-01/' AGENTS.md; }
# G8-6b: the budget and the measurement have to be the SAME number. Two controls - the honest
# record passes, and a one-line `ceiling:` raise that leaves the baseline alone FAILs. Before the
# fix both were GREEN: the passing line printed `baseline_value 0 ... (ceiling 100000)` and
# nothing cross-checked it.
m_pf_ceiling_match() { sed -i -e 's/^perf\.metric:.*/perf.metric: client_js_bytes/' -e "s/^perf\.baseline_commit:.*/perf.baseline_commit: $PRE_CHANGE/" -e 's/^perf\.baseline_value:.*/perf.baseline_value: 0/' -e 's/^perf\.measured:.*/perf.measured: 2026-01-01/' AGENTS.md; }
m_pf_ceiling_raise() { m_pf_ceiling_match; sed -i 's/^ratchet\.ceiling:.*/ratchet.ceiling: 100000/' AGENTS.md; }

# ---- the 2026-11-29 library rows: DP-02 (override resolved, not declared), PF-02 (re-measured) --
# DP-02's tree is HAND-BUILT on disk (a literal node_modules/ directory): `npm ls
# <pkg> --all --workspaces=false --json` only walks what is on disk and never installs, so the
# controls carry no network dependency. The floor says ^6.1.5; the dishonest tree resolves
# 6.0.10 under tailwindcss, the honest one 6.1.6. restore_all removes package.json but not
# node_modules, so the DP-02 controls restore through dp_restore.
m_dp_02_floor() {
  printf '{"name":"fixture","version":"1.0.0","overrides":{"postcss-selector-parser":"^6.1.5"}}\n' > package.json
  mkdir -p node_modules/tailwindcss/node_modules/postcss-selector-parser
  printf '{"name":"tailwindcss","version":"3.4.0","main":"index.js"}\n' > node_modules/tailwindcss/package.json
  printf '{"name":"postcss-selector-parser","version":"6.0.10","main":"index.js"}\n' > node_modules/tailwindcss/node_modules/postcss-selector-parser/package.json
}
m_dp_02_honest()  { m_dp_02_floor; printf '{"name":"postcss-selector-parser","version":"6.1.6","main":"index.js"}\n' > node_modules/tailwindcss/node_modules/postcss-selector-parser/package.json; }
dp_restore()      { rm -rf node_modules; restore_all; }
# PF-02 re-runs the command the repo declares: one `echo` is the whole measurement, so the
# mutations are the three honest failures — a sample outside baseline + tolerance, a command
# that prints no number, and a perf.cmd with nothing declared.
m_pf_02_over()    { sed -i -e 's/^perf\.cmd:.*/perf.cmd: echo 999999/' -e 's/^perf\.baseline_value:.*/perf.baseline_value: 1/' AGENTS.md; }
m_pf_02_inside()  { sed -i -e 's/^perf\.cmd:.*/perf.cmd: echo 1/' -e 's/^perf\.baseline_value:.*/perf.baseline_value: 1/' AGENTS.md; }
m_pf_02_nonum()   { sed -i -e 's/^perf\.cmd:.*/perf.cmd: echo hello/' -e 's/^perf\.baseline_value:.*/perf.baseline_value: 1/' AGENTS.md; }
m_pf_02_nocmd()   { sed -i 's/^perf\.cmd:.*/perf.cmd:/' AGENTS.md; }

# ---- the ban list (G5): BN-00..BN-03, BN-05 ------------------------------------------------
# Every mutation is the exact move a ban forbids. The bans are TEXT probes (no npm, no AST), so
# the violation is a real line of source the probe reads - not a mocked tool.
m_bn_00_orphan()   { sed -i '/^BN-05\t/d' .gob/manifest/bans.tsv; }
m_bn_00_norepl()   { awk -F'\t' -v OFS='\t' '{ if ($1=="BN-01") $5=""; print }' .gob/manifest/bans.tsv > .gob/manifest/bans.tsv.n && mv .gob/manifest/bans.tsv.n .gob/manifest/bans.tsv; }
m_bn_01()          { mkdir -p src; printf 'export const a: any = 1;\n' > src/bn01.ts; }
# V3-2: the engine judged by stdout emptiness, so a detect that reports a violation through its
# EXIT CODE alone was read as clean - fail-open, in the lane whose whole job is failing closed.
# The ban really is violated on disk (`: any`), and the detect says so only with exit 1.
m_bn_exit1_detect() { awk -F'\t' -v OFS='\t' '{ if ($1 == "BN-01") $4 = "exit 1"; print }' .gob/manifest/bans.tsv > .gob/manifest/bans.tsv.n && mv .gob/manifest/bans.tsv.n .gob/manifest/bans.tsv; mkdir -p src; printf 'export const a: any = 1;\n' > src/bn01.ts; }
# W5-12: a DEFANGED probe - `BN-01`'s detect set to `true`, so it always reports clean. Both ban
# rows then PASS vacuously (measured), because neither can read a table whose rows were weakened.
# The decision (Z1) is to RECORD that rather than fix it: the guard that holds is IN-02's drift
# check over `.gob/manifest/bans.tsv` (docs/LIMITS.md #28), and this control is that guard -
# the defanging is caught, one row over, by the only row that can see it.
m_bn_defang()      { awk -F'\t' -v OFS='\t' '{ if ($1 == "BN-01") $4 = "true"; print }' .gob/manifest/bans.tsv > .gob/manifest/bans.tsv.n && mv .gob/manifest/bans.tsv.n .gob/manifest/bans.tsv; }
m_bn_02()          { mkdir -p src; printf '// @ts-expect-error\nexport const b = 1;\n' > src/bn02.ts; }
m_bn_03()          { mkdir -p src/components; printf 'export const P = () => { fetch("/api/x"); return null; };\n' > src/components/panel.tsx; }
# v2: `layers:` is a flat key INSIDE the marker block, so the mutation sets it in place
# (an append would land after the end marker, where the parser never reads).
m_bn_05()          { sed -i 's|^layers:\([[:space:]]*\).*|layers: [src/renderer src/main]|' AGENTS.md; mkdir -p src/renderer src/main; printf "import { db } from '../main/db';\nexport const r = db;\n" > src/renderer/p.ts; }
# A tree BN-05 can read (so its globs match) but with no `layers:` declared: the row must SKIP
# with that reason, never pass vacuously.
m_bn_05_nolayers() { mkdir -p src/renderer; printf 'export const r = 1;\n' > src/renderer/p.ts; }

# ---- W5-1/W5-2: the two documented escapes, in BOTH directions ---------------------------------
# `bans_exempt:` and the inline `// BAN-OK(<id>): <reason>` were documented in three places and
# exercised by NOTHING (`grep -rn bans_exempt tests/` = 0 hits at 7fec08f), which is why W5's
# regression - a documented escape that produced a permanent RED - shipped unnoticed. These five
# controls are that missing pair. Every one of them NAMES a row that is RED on the pre-fix tree,
# and TWO of the five controls themselves FAIL there - measured at 7fec08f, the two `expect_green`
# halves (the exempt path's PASS and the inline marker's PASS both come back rc 1, because the
# escape did nothing there) while the three `expect_red` halves report ok, the row they drive
# being red for the old reason. This comment claimed "every one of them is RED on the pre-fix
# tree" without that distinction (Z2-4); the CHANGELOG's corrected sentence - in the 0.4.0 entry,
# corrected by 0.4.1 - says which sense it means.
m_bn_01_exempt()      { m_bn_01; sed -i 's|^bans_exempt:\([[:space:]]*\).*|bans_exempt: [BN-01 src]|' AGENTS.md; }
# The other direction: the exception names a DIFFERENT path, so the same violation still counts.
# Without this half, an engine that exempted everything would pass the control above.
m_bn_01_exempt_else() { m_bn_01; sed -i 's|^bans_exempt:\([[:space:]]*\).*|bans_exempt: [BN-01 app]|' AGENTS.md; }
m_bn_01_banok()       { mkdir -p src; printf 'export const a: any = 1; // BAN-OK(BN-01): the value is narrowed at the boundary\n' > src/bn01.ts; }
# The documented form carries a reason. A bare marker is not an escape, and the line stays RED.
m_bn_01_banok_noreason() { mkdir -p src; printf 'export const a: any = 1; // BAN-OK(BN-01)\n' > src/bn01.ts; }
# The marker names the ban it clears. A BAN-OK for another ban must not clear this one - which is
# what stops a sloppy `BAN-OK\(` matcher from becoming a blanket escape.
m_bn_01_banok_other() { mkdir -p src; printf 'export const a: any = 1; // BAN-OK(BN-02): another ban\n' > src/bn01.ts; }

# ---- AA1: Y1 §7 items 1, 2 and 6 - the LAYER probe, the env contract, the alignment ------------
# Y1 §7 named eighteen documented mechanisms with no control; Z1 fixed 2 and closed 2, and its
# own note said "a later wave that wants more controls should start with items 1, 2 and 6, which
# are the cluster with a real engine underneath". These are those three. Helpers rather than
# copies, because every case needs the same `layers:` pair and an entry appended to the
# `bans_exempt:` key the installer wrote.
add_layers() { sed -i 's|^layers:\([[:space:]]*\).*|layers: [src/renderer src/main]|' AGENTS.md; mkdir -p src/renderer src/main; }
add_exempt() { sed -i "s|^bans_exempt:\([[:space:]]*\).*|bans_exempt: [$1]|" AGENTS.md; }
# item 1 - `bans_exempt:` honoured by the LAYER probe. This is bans/layer-check.sh, a different
# file from grep-ban.sh, which is the only probe the five W5-1/W5-2 controls above reach; and it
# is the sibling of the probe whose regression (a documented escape that produced a permanent
# RED) started this chain. The crossing import sits INSIDE the exempted path...
m_bn_05_exempt()      { add_layers; mkdir -p src/renderer/legacy; printf "import { db } from '../../main/db';\nexport const r = db;\n" > src/renderer/legacy/p.ts; add_exempt "BN-05 src/renderer/legacy"; }
# ...and the SAME violation with the exemption naming another path still counts. Without this
# half, a probe that exempted everything would pass the first one.
m_bn_05_exempt_else() { add_layers; mkdir -p src/renderer/legacy; printf "import { db } from '../../main/db';\nexport const r = db;\n" > src/renderer/legacy/p.ts; add_exempt "BN-05 src/renderer/app"; }
# item 6, both directions: an exempt prefix covers its OWN subtree, and it does not swallow a
# sibling whose name merely starts with it (`src/ok` vs `src/okay`).
m_bn_05_exempt_subtree() { add_layers; mkdir -p src/renderer/ok; printf "import { db } from '../../main/db';\n" > src/renderer/ok/a.ts; add_exempt "BN-05 src/renderer/ok"; }
m_bn_05_exempt_align()   { add_layers; mkdir -p src/renderer/ok src/renderer/okay; printf "import { db } from '../../main/db';\n" > src/renderer/ok/a.ts; printf "import { db } from '../../main/db';\n" > src/renderer/okay/y.ts; add_exempt "BN-05 src/renderer/ok"; }
# ...and the documented form needs no trailing slash: `src/legacy/` strips nothing, so it matches
# no file and exempts nothing (a prefix is compared as written).
m_bn_05_exempt_slash()   { add_layers; mkdir -p src/renderer/legacy; printf "import { db } from '../../main/db';\n" > src/renderer/legacy/q.ts; add_exempt "BN-05 src/renderer/legacy/"; }
# item 2 - the engine->probe env contract itself, which nothing in tests/ has ever asserted
# (`grep -c GOBLIN_BANS_EXEMPT tests/` = 0). The detect column is replaced by a probe a PROJECT
# could write: it exits 0 only when the engine put BOTH GOBLIN_BANS_ID and GOBLIN_BANS_EXEMPT in
# its environment. The exemption supplies the prefix, so with it the probe passes; with none
# declared the same probe FAILs, which is the half that proves the value is config-driven and not
# ambient.
m_bn_01_probe_env()      { set_bn01_probe; mkdir -p src; printf 'export const a: number = 1;\n' > src/clean.ts; add_exempt "BN-01 src"; }
m_bn_01_probe_env_none() { set_bn01_probe; mkdir -p src; printf 'export const a: number = 1;\n' > src/clean.ts; }
set_bn01_probe() { awk -F'\t' -v OFS='\t' '{ if ($1 == "BN-01") $4 = "test \"$GOBLIN_BANS_ID\" = BN-01 && test \"$GOBLIN_BANS_EXEMPT\" = src"; print }' .gob/manifest/bans.tsv > .gob/manifest/bans.tsv.n && mv .gob/manifest/bans.tsv.n .gob/manifest/bans.tsv; }

m_skill_frontmatter() { sed -i '1d' .gob/skills/goblin-handoff/SKILL.md; }
m_skill_drift()   { printf '\n<!-- drift -->\n' >> .gob/skills/goblin-handoff/SKILL.md; }
# batch 2b-ii: the default matrix carries NO advisory rows — every advisory row (HP-04, HS-03,
# CM-02, DOC-01/02) moved to the library. So the ceiling can only be exceeded once an
# advisory row is present in the run. This control enables the advisory library row HP-04 and
# sets the ceiling BELOW the resulting count (1) — the exact condition SK-03 must FAIL on.
m_adv_ceiling()   { awk -F'\t' -v x="HP-04" 'NR>1 && $1==x {print $1"\t"$2"\t"$3"\t"$4"\t"$5"\t"$6"\t"$7}' .gob/manifest/library.tsv >> .gob/manifest/enforcement.tsv; sed -i 's/^advisory_ceiling: .*/advisory_ceiling: 0/' AGENTS.md; }
# V1/G8-5: a ceiling that is not a number made `[ n -le ten ]` return 2, and the runner reads 2
# as ADV - so the cap silently stopped capping and the run still exited 0. It is a FAIL now.
m_adv_ceiling_bad() { sed -i 's/^advisory_ceiling: .*/advisory_ceiling: ten/' AGENTS.md; }

m_sk_04()         { sed -i 's|^## What this cannot see$|## Not seen|' .gob/skills/goblin-verify-author/SKILL.md; }

# The tenant string is built at run time. A literal here would be the repo's only tenant hit
# (measured at f23b371: 1 repo-wide, 0 at b100b44) and PT-01, the rule that exists to catch
# exactly that, does not scan tests/ - so the control was the leak it was meant to catch (F2-5).
# $HOME expands to the same /home/<user>/projects the rule matches.
m_tenant_leak()   { printf '\nsee %s/projects for the tenant list\n' "$HOME" >> .gob/skills/goblin-handoff/SKILL.md; }

m_archive_flip()  { sed -i 's/^archive: false/archive: true/' AGENTS.md; }

# ---- the 67 target-scope rows, in manifest order ------------------------------
expect_red "a manifest with no version"            IN-01 1 m_in_01
expect_red "one edited byte of the standard"       IN-02 1 m_edit_practice
expect_red "a manifest row with no check"          IN-03 3 m_blank_row
# Z1-5: the third clause. A typo in `enforced_by` used to change NO verdict in the whole run -
# the enum was documented as closed in docs/GUIDE.md and read by nothing.
expect_red "Z1-5: an enforced_by outside the closed enum" IN-03 1 m_bad_enum
expect_red "a pre-existing file the install recorded has vanished" IN-04 1 m_in_04

expect_red "a missing HANDOFF"                     HP-01 1 m_drop_handoff
expect_red "a required HANDOFF heading demoted"     HP-02 1 m_drop_heading
expect_red "a gate number with no measured date"   HP-03 1 m_no_date
# V1/G8-2: the row used to be satisfied by the template's own example sentence, so the REAL gate
# line could lose its `measured <date>` and the row stayed GREEN. Two controls pin the two
# directions, and neither is green on both trees: the first is RED at 43f7f69 as a control (the
# old row returned PASS where the control wants exit 1), the second is RED there too (the old row
# returned FAIL where the control wants exit 0). Both transcripts are in V1.md.
expect_red   "G8-2: the REAL gate line loses its date while the example keeps its" HP-03 1 m_no_date_real
expect_green "G8-2: the template's example line loses its date (prose is not a gate number)" HP-03 m_no_date_example
expect_red "HP-04 (advisory row: wired, not biting)" HP-04 1 m_hp_04
expect_red "a HANDOFF naming no commit in the repo" HP-05 1 m_no_head

# ---- F4's controls for the two rows whose bodies moved ---------------------------------------
# The five required sections become slots (first word of an H2/H3, closed alias set) and HP-03 is
# scoped to the Gates section. Two of these assert the new leniency (a HANDOFF the old rows
# rejected is correct), two assert the new strictness (a violation the old rows let through).
expect_red   "F4: the only 'State' is a heading that merely contains the word" HP-02 1 m_phantom_state
expect_green "F4: 20 historical undated gate lines outside the dated Gates section" HP-03 m_hist_lines
expect_green "F4: the repo's own vocabulary (Status, Gate, NEXT, Pending ...)" HP-02 m_alias_vocab
expect_red   "F4: a Gates section carrying no gate-bearing line" HP-03 1 m_no_gate_line

expect_red "no SPEC"                               SP-01 1 m_drop_spec
expect_red "an untracked SPEC"                     SP-02 1 m_untracked_spec
expect_red "an AC that is a feeling, not a check"  SP-03 1 m_feely_ac

expect_red "no gate declared"                      GT-01 1 m_no_gates
# G8-3: the third condition of G8's own 9/10 sentence - "G8-3's parser made to fail loudly".
# Each of the three forms is RED at 72490f0, where GT-01 reported the surviving gate(s).
# v2: the re-indent and deleted-line controls are DELETED with the yaml shape. A gate is one
# flat line, so deleting the line deletes the GATE (that is m_no_gates above, already covered)
# and re-indenting is not a state the reader can even represent; the blanked form below is the
# only way a declared gate can lose its cmd and keep its name.
expect_red "G8-3: a declared gate whose cmd value was blanked"   GT-01 1 m_gate_blank_cmd
expect_red "a gate that exits non-zero"            GT-02 1 m_break_gate
expect_red "no measured gate line"                 GT-03 1 m_drop_gate_line
expect_red "a ratchet with no name"                GT-04 1 m_no_ratchet
expect_red "the ratchet above its ceiling"         GT-05 1 m_ratchet_rise
# G4 D2 moved the TODO count out of the ratchet and into a gate. One control for the row that
# still holds it, so the move is measured rather than asserted.
expect_red "the TODO ceiling gate, moved from the ratchet" GT-02 1 m_todo_gate
# The exclude flags on the default todo_ceiling command: the GREEN half is the false RED the
# fix removes — a vendored tree above the ceiling must not fail GT-02 — and it is RED on the
# pre-fix tree, where the probe counted the vendored lines (161 > 160). The RED half directly
# above proves the excludes did not blind the gate to a TODO in the repo's own source.
expect_green "a vendored TODO tree does not fail the ceiling" GT-02 m_todo_vendored

expect_red "a declared harness dir that is absent"  HS-01 1 m_no_harness_dir
expect_red "a harness green on both trees"         HS-02 1 m_green_harness
# Z1-4: the declared command has to be what RUNS the harness. Two halves - the GREEN one proves
# the row is not always-red when the command is the shipped one, the RED one is `replay.cmd:
# false`. `false` interpolates no `{name}`, so it cannot be running the harness it names and
# nothing was replayed; the row FAILs instead of reporting "every harness was RED" from a command
# that never ran one.
expect_green "a harness set RED on the pre-change tree, run as the declared command" HS-02 m_replay_all_red
expect_red   "Z1-4: a replay.cmd that interpolates no {name}"                       HS-02 1 m_replay_cmd_false
# Z2-3: the name is shell-quoted before it is substituted into the declared command. This control
# is the measurement - unquoted, the name split and the row reported the file GREEN pre-change (rc
# 1, measured on 846c132's verifier); quoted, the name is ONE argument and the row passes.
expect_green "Z2-3: a harness file name carrying shell metacharacters reaches node as ONE argument" HS-02 m_replay_meta_name
expect_red "HS-03 (advisory row: wired, not biting)" HS-03 1 m_hs_03

expect_red "CM-02 (advisory row: wired, not biting)" CM-02 1 m_cm_02
expect_red "an uncommitted file"                   CM-03 1 m_dirty_tree


expect_red "a review naming no real SHA"           PG-01 1 m_review_no_sha
expect_red "a review with an unknown stakes tier"  PG-02 1 m_bad_stakes
expect_red "a review with a wrong patch-id"        PG-03 1 m_bad_review

expect_red "a runtime_data path that is git-tracked" DS-01 1 m_tracked_runtime
expect_red "no DS-01 snapshot to verify"           DS-02 1 m_drop_ds_report

expect_red "DOC-01 (advisory row: wired, not biting)" DOC-01 1 m_doc_01
expect_red "DOC-02 (advisory row: wired, not biting)" DOC-02 1 m_doc_02

expect_red "a skill with no frontmatter"           SK-01 1 m_skill_frontmatter
expect_red "an edited installed skill"             SK-02 1 m_skill_drift
expect_red "the advisory count above the ceiling"  SK-03 1 m_adv_ceiling
expect_red "an advisory ceiling that is not a number" SK-03 1 m_adv_ceiling_bad
expect_red "a shipped skill with no cannot-see section" SK-04 1 m_sk_04

# SK-05 (0.7.11): a skill vendored into .gob/skills/ AFTER install is invisible to every
# existing row — SK-02 hashes only the paths recorded in installed.json (the 5-skill core
# tier), so editing such a pack left the run at 22 passed, 0 failed (measured across 15
# carrying repos). The wiring controls below prove the row bites on a real unpinned pack and
# stays green once pinned; its full body — all five lock-file scenarios — is
# tests/t-skills-lock.sh.
m_sk_05_drop() {
  mkdir -p .gob/skills/pack-x
  printf '# a pack vendored after install\n' > .gob/skills/pack-x/SKILL.md
}
m_sk_05_pin() {
  m_sk_05_drop
  sha256sum .gob/skills/pack-x/SKILL.md > .gob/skills.lock
}
m_sk_05_drift() {
  m_sk_05_pin
  printf '<!-- drift -->\n' >> .gob/skills/pack-x/SKILL.md
}
# Neither pack-x nor the lock file is in $BK, so restore_all cannot clean them — these
# controls carry their own restore.
m_sk_05_restore() {
  rm -rf .gob/skills/pack-x .gob/skills.lock
  restore_all
}
expect_red   "a pack vendored after install is unrecorded" SK-05 1 m_sk_05_drop  "" m_sk_05_restore
expect_green "a pack pinned in .gob/skills.lock"           SK-05   m_sk_05_pin  "" m_sk_05_restore
expect_red   "an edited pack after pinning is drift"       SK-05 1 m_sk_05_drift "" m_sk_05_restore

expect_red "a tenant string in an installed rule"  PT-01 1 m_tenant_leak


expect_red "a tracked dotenv-family file"           SC-01 1 m_sc_01
expect_red "an ignore rule narrowed to .env.* only" SC-02 1 m_sc_02
expect_red "a client-visible secret-shaped name"    SC-03 1 m_sc_03
# W5-11: the informative line printed a CHARACTER count as a hit count (`${#hits}` on a multiline
# string), so ONE matching line was reported as "the length of that line client-visible
# secret-shaped name(s)". The half-done fix left these two lines behind.
m_sc_03
enable_lib_row SC-03
out=$(bash .gob/bin/goblin-verify --only SC-03 2>&1)
printf '%s' "$out" | grep -q '1 client-visible secret-shaped name(s)'
check "W5-11: SC-03 reports ONE hit, not the character count of the matching line" "$?"
restore_all
expect_red "a JS cookie write with no flags"        SC-04 1 m_sc_04
expect_red "a write route with no validator"        SC-05 1 m_sc_05
# ---- D-row gates: zero inspection is SKIP(3) with a reason, never a vacuous green -----------
# Each of these rows used to answer a foreign shape with a green count of things it never read
# (measured pre-change: `PASS SC-03 0 client-visible secret-shaped name(s); no build output to
# scan for clause 2`, `PASS SC-04 0 cookie write(s) checked`, `PASS SC-05 0 write handler(s),
# 0 waived; 2 dir(s) declared`, and HS-02 `PASS every harness was RED` over zero harnesses).
# The controls assert the new SKIP; the expect_red/expect_green controls above stay, so a shape
# the row genuinely inspects still PASSes and FAILs as before.
expect_skip "a repo whose only JS-family file is the kit's own scaffold" SC-03 m_sc_03_scaffold_only
expect_skip "a repo with no JS-family file and no build output"        SC-03 m_no_js_files
expect_skip "a repo with no JS-family file to scan for cookies"        SC-04 m_no_js_files
expect_skip "a declared route surface with no matching handler"        SC-05 m_sc_05_no_handler
expect_skip "an undeclared security.write_routes"                      SC-05 m_sc_05_noroutes
expect_skip "a pinned replay over a harness dir holding no harness"    HS-02 m_hs_02_no_harness
expect_skip "a pinned replay whose only harness is outside the replay set" HS-02 m_hs_02_py_harness
expect_red "a manifest with no lockfile"           SC-06 1 m_sc_06
expect_red "a perf baseline naming no real commit" PF-01 1 m_pf_01
expect_green "G8-6b: the ceiling matches the recorded baseline"        PF-01 m_pf_ceiling_match
expect_red   "G8-6b: the ceiling raised by hand, the baseline untouched" PF-01 1 m_pf_ceiling_raise
expect_red   "an override floor the resolved tree does not satisfy" DP-02 1 m_dp_02_floor "" dp_restore
expect_green "the resolved tree satisfying the declared override floor" DP-02 m_dp_02_honest "" dp_restore
expect_red   "a re-measured sample above baseline + tolerance"      PF-02 1 m_pf_02_over
expect_green "a re-measured sample inside baseline + tolerance"     PF-02 m_pf_02_inside
expect_red   "a declared perf command that prints no number"        PF-02 1 m_pf_02_nonum
expect_skip  "no perf.cmd declared - nothing to re-measure"         PF-02 m_pf_02_nocmd

# ---- G5: the ban list is a gate, not a wish - one control per row -----------------------------
expect_red   "the ban table loses a row the matrix still names" BN-00 1 m_bn_00_orphan
expect_red   "a ban that names no replacement"                  BN-00 1 m_bn_00_norepl
expect_red   "an any type in application TypeScript"               BN-01 1 m_bn_01
expect_red   "V3-2: a ban violated by exit code alone (no stdout)"  BN-01 1 m_bn_exit1_detect
# W5-12: a defanged probe is INVISIBLE to the ban lane - with `BN-01`'s detect set to `true`, BN-00
# and BN-01 both PASS (measured). Z1's decision is to keep that as RECORDED, because the row that
# can see it is the drift guard over the table itself: this control pins the guard that actually
# holds. BN-00's own why-cell and docs/LIMITS.md #28 name the limitation.
expect_red   "W5-12: a defanged ban probe is caught by the drift guard, one row over" IN-02 1 m_bn_defang
# ---- Y1 §7 items 4 and 5: the ban ENGINE's own contract, closed here --------------------------
# Z1's census (docs/LIMITS.md #41) records the documented mechanisms with no control. Two are
# closeable from this fixture and are closed: the engine's `exit 2` (a table it cannot read must
# FAIL CLOSED, never report a clean lane) and `--list`. Neither had any control before -
# `grep -c goblin-bans tests/` was 0 invocations, only `ls`/`grep` over the file. PR-03's second
# branch applies rather than the pre-change tree: the mechanism WORKED before (that is why the
# census calls it "verified working, control missing"), so the RED direction is a deliberately
# broken copy of the engine - its table made unreadable (the missing-table path) and its `--list`
# output emptied - which is what turns each of these three assertions red.
BANS=.gob/bin/goblin-bans
out=$($BANS --list 2>&1); rc=$?
printf '%s' "$out" | grep -q '^BN-01' && [ "$rc" -eq 0 ]
check "Y1-§7 item 5: --list prints the table (BN-01 named)" "$?"
mv .gob/manifest/bans.tsv "$WORK/bans.tsv.parked"
out=$($BANS 2>&1); rc=$?
printf '%s' "$out" | grep -qi 'no ban table' && [ "$rc" -eq 2 ]
check "Y1-§7 item 4a: a missing ban table is exit 2, not a silent pass" "$?"
printf 'id\tscope\tban\tdetect\n' > .gob/manifest/bans.tsv
out=$($BANS 2>&1); rc=$?
printf '%s' "$out" | grep -qi 'holds no bans' && [ "$rc" -eq 2 ]
check "Y1-§7 item 4b: an empty ban table is exit 2, not a silent pass" "$?"
mv "$WORK/bans.tsv.parked" .gob/manifest/bans.tsv
expect_red   "a ts-expect-error suppression"                 BN-02 1 m_bn_02
expect_red   "a fetch() called from a component"                BN-03 1 m_bn_03
expect_red "an import across a declared layer boundary"       BN-05 1 m_bn_05
# BN-05 is a SKIP (not a FAIL) when no layers are declared - the HS-01 precedent: nothing to
# read is reported as a reason, never as a pass.
expect_green "no layers declared -> BN-05 skips with a reason"  BN-05 m_bn_05_nolayers
# ---- the ecosystem-gate half of the B rows (CURATION-2026-11-25 audit) -------------------------
# A B row names its ecosystem in its artifact cell (an `ecosystem:<token>`), and a fixture of
# ANOTHER shape must get SKIP(3) with the reason named - never a PASS graded on nothing, never a
# FAIL. The base fixture carries no TS-family source, so the typescript bans need only a no-op
# mutation to pin the gate; the library rows get their own foreign-shape deletions.
m_foreign_noop()    { :; }
m_sc_02_foreign()   { rm -f .gitignore; }
m_sc_06_foreign()   { rm -f package.json; }
expect_skip "a typescript ban over a tree with no typescript source"     BN-01 m_foreign_noop
expect_skip "  BN-02 under the same gate"                                BN-02 m_foreign_noop
expect_skip "  BN-03 under the same gate"                                BN-03 m_foreign_noop
expect_skip "  BN-05 under the same gate"                                BN-05 m_foreign_noop
expect_skip "the secret surface with no ignore/dependency surface"       SC-02 m_sc_02_foreign
expect_skip "the lockfile row over a repo with no dependency manifest"   SC-06 m_sc_06_foreign
expect_skip "the reference row with no declared corpus"                  RC-02 m_foreign_noop
expect_skip "the acquisition row with no declared manifest"              RC-04 m_foreign_noop
# ---- W5-1/W5-2: both documented escapes, both directions --------------------------------------
# The exempt path must PASS with a real violation inside it, and the SAME violation must still
# FAIL when the exception names another path. That pair is the control whose absence let W5-1 ship.
expect_green "W5-1: a bans_exempt path holding a real violation PASSES"      BN-01 m_bn_01_exempt
expect_red   "W5-1: the same violation outside the exempt path still FAILs"  BN-01 1 m_bn_01_exempt_else
expect_green "W5-2: inline BAN-OK(<id>): <reason> clears the offending line" BN-01 m_bn_01_banok
expect_red   "W5-2: a BAN-OK with no reason is not an escape"                BN-01 1 m_bn_01_banok_noreason
expect_red   "W5-2: a BAN-OK naming another ban does not clear this one"     BN-01 1 m_bn_01_banok_other

# ---- AA1: Y1 §7 items 1, 2 and 6 - the direct controls for the ban cluster --------------------
# LIMITS #41 recorded these three as exercised only INDIRECTLY, and `grep -c GOBLIN_BANS_EXEMPT
# tests/` was 0: the five W5-1/W5-2 controls above all drive BN-01, i.e. grep-ban.sh. Item 1 is a
# different file (bans/layer-check.sh), item 2 is the contract between the engine and ANY probe a
# project writes, and item 6 is the predicate both shipped probes implement. PR-03's second branch
# applies rather than the pre-change tree - Y1 measured each of the three WORKING, which is why the
# census calls them "verified working, control missing", so the RED direction is a deliberately
# broken copy of the module under test; each has one below, and the measurement is in AA1.md.
#
# item 1: the crossing import is inside the exempted path, and reaches the LAYER probe.
expect_green "AA1 §7-1: bans_exempt is honoured by the LAYER probe (not only grep-ban)" BN-05 m_bn_05_exempt
expect_red   "AA1 §7-1: the same crossing import outside the exempt path still FAILs"   BN-05 1 m_bn_05_exempt_else
# item 6, both directions: the prefix covers its own subtree; `src/ok` does not swallow `src/okay`.
expect_green "AA1 §7-6: an exempt prefix covers its own subtree"                        BN-05 m_bn_05_exempt_subtree
expect_red   "AA1 §7-6: an exempt src/ok does not swallow a violation in src/okay"      BN-05 1 m_bn_05_exempt_align
# The alignment claim is about WHICH line survives the filter, not only about the exit code, so it
# is asserted on the reported line as well: the exempted hit is dropped, the sibling's is printed.
m_bn_05_exempt_align
out=$(bash .gob/bin/goblin-verify --only BN-05 2>&1)
printf '%s' "$out" | grep -q 'src/renderer/okay/y.ts'; hit=$?
printf '%s' "$out" | grep -q 'src/renderer/ok/a.ts' && hit=1
check "AA1 §7-6: the exempt subtree's hit is dropped, the sibling's is the one reported" "$hit"
restore_all
# ...and a prefix written with a TRAILING SLASH strips nothing, so it exempts nothing.
expect_red   "AA1 §7-6: a prefix written with a trailing slash exempts nothing"         BN-05 1 m_bn_05_exempt_slash
# item 2: a probe of the project's own reading both variables out of its environment. The engine
# has to put them there - with the exemption declared the probe passes, with none declared the SAME
# probe fails, which is the half that proves the value comes from the config and not from ambient
# state.
expect_green "AA1 §7-2: the engine hands the probe GOBLIN_BANS_ID and GOBLIN_BANS_EXEMPT" BN-01 m_bn_01_probe_env
expect_red   "AA1 §7-2: with no exemption declared the probe sees an EMPTY GOBLIN_BANS_EXEMPT" BN-01 1 m_bn_01_probe_env_none

# ---- G1: the feature map (FM-01, FM-02) and the generated skill's doctor (VA-01) --------------
# P6 authors the map (skills/goblin-feature-map); FM-01 is the entry contract + index hygiene,
# FM-02 the source tripwire, VA-01 the declared doctor. All three are NEW rows, so there is no
# pre-change tree to be RED on: PR-03's other branch is "a deliberately broken copy of the module
# under test", which is what these mutations are. The map is SEEDED first - a contract map that
# passes both FM rows, which is the half of the control that proves the rows are not always-red -
# and then one clause is broken at a time.
#
# The empty-config case is asserted first, because it is the state every fresh install is in: a
# declared value that is empty must report SKIP with its own reason, never a vacuous PASS (the
# shape PROJECT-PRACTICE section 3 calls out and PG-01..PG-03 still have).
# v2: the map CANNOT live under .hermes/ any more - FM-02 excludes the harness directories
# (.gob/, .hermes/, the declared harness_dir) from its source search (W5-4), so a map seeded
# there could never resolve a token and every FM control below would be vacuously RED. The
# map is repo content and lives at the repo root; only its restore stays with the hygiene.
MAPDIR="features"
FM_SRC="src/panel/index.ts"
plant_map() {
  mkdir -p "$MAPDIR" "$(dirname "$FM_SRC")"
  printf 'panel-root\n' > "$FM_SRC"
  cat > "$MAPDIR/README.md" <<'MAPEOF'
# Features

## Baseline preconditions
- the app builds

## Driving conventions
- literal commands only

## Proof and skip reporting
- a skip names the feature id and the entry point

## Features
- [Panel](./panel.md) covers the side panel
MAPEOF
  cat > "$MAPDIR/panel.md" <<MAPEOF
---
feature: panel
entry_paths:
  - panel-root
verified: $(date +%F)
---
# Panel
The panel shows the total for the current selection.

## Sub-features
- the running total

## How to get to it (user POV)
- open the app and select a row

## Driving it with node
Preconditions: the app is built.
Select a row. Run \`node -e 'process.stdout.write("1")'\`. The total updates.

## Gotchas
- a row with no children shows no total
MAPEOF
  sed -i "s|^feature_map:\([[:space:]]*\).*|feature_map: $MAPDIR/README.md|" AGENTS.md
  git add -A >/dev/null 2>&1; git commit -q -m "test: seed the feature map" >/dev/null 2>&1
}
# Every mutation below seeds the map first and then breaks exactly one clause.
m_fm_plant()        { plant_map; }
m_fm_01_unindex()   { plant_map; sed -i '/^- \[Panel\](\.\/panel\.md)/d' "$MAPDIR/README.md"; }
m_fm_01_dangling()  { plant_map; printf -- '- [Gone](./gone.md) covers nothing\n' >> "$MAPDIR/README.md"; }
m_fm_01_h2()        { plant_map; sed -i 's/^## Gotchas$/### Gotchas/' "$MAPDIR/panel.md"; }
m_fm_01_slug()      { plant_map; sed -i 's/^feature: panel$/feature: sidebar/' "$MAPDIR/panel.md"; }
m_fm_02_token()     { plant_map; printf 'route-renamed\n' > "$FM_SRC"; }
m_fm_02_stale()     { plant_map; sed -i 's/^verified: .*/verified: 2020-01-01/' "$MAPDIR/panel.md"; }
# W5-4: the STUB map. `entry_paths` naming a token that occurs only inside the harness (this one
# occurs in .gob/bin/goblin-verify and nowhere else in the fixture) passed both FM rows before
# the fix, because `source_root: .` walked the install: the map merely echoed the template. The
# token has to be one the harness demonstrably holds - the control below is measured, not assumed.
m_fm_02_stub()      { plant_map; sed -i 's|^  - panel-root$|  - g_yaml_block_scalar|' "$MAPDIR/panel.md"; }
# Z1-6: the resolved file is UNTRACKED. `git log -1 --format=%cs` prints nothing for a file git
# cannot date, and the freshness clause used to skip on that empty string - so a map could claim
# `verified: 2020-01-01` and PASS. The token is moved to a file created AFTER plant_map's commit,
# so it is the only source occurrence (the map's own directory is excluded from the search).
m_fm_02_untracked() { plant_map; printf 'untracked-panel-root\n' > src/panel/late.ts; \
                      sed -i 's|^  - panel-root$|  - untracked-panel-root|' "$MAPDIR/panel.md"; \
                      sed -i 's|^verified: .*|verified: 2020-01-01|' "$MAPDIR/panel.md"; }
m_va_01_fail()      { sed -i 's|^verify_doctor:\([[:space:]]*\).*|verify_doctor: false|' AGENTS.md; }

# The empty config is the fresh-install state: each row SKIPs (the builtin returns 3, which the
# runner counts as a SKIP; the process still exits 0 - only FAIL or a broken manifest exits
# non-zero), and the reason names WHY.
# v2: VA-01's empty-config reason still says "no doctor is declared"; FM-01/FM-02 name
# the config key itself now.
for pair in "FM-01:feature_map: is empty" "FM-02:feature_map: is empty" "VA-01:no doctor is declared"; do
  rid=${pair%%:*}; want=${pair#*:}
  enable_lib_row "$rid"
  out=$(bash .gob/bin/goblin-verify --only "$rid" 2>&1); rc=$?
  printf '%s' "$out" | grep -q "^SKIP  $rid.*$want"; hit=$?
  check "$rid with an empty config SKIPs with its reason (not a vacuous pass)" \
    "$([ "$rc" -eq 0 ] && [ "$hit" -eq 0 ] && echo 0 || echo 1)"
done
restore_all

# The fixture is GREEN again after the last of these: every mutation is reverted by restore_all,
# which also removes the seeded map (nothing below is measured against a planted tree).
expect_green "a seeded feature map passes FM-01"  FM-01 m_fm_plant
expect_red   "a feature file that is not indexed" FM-01 1 m_fm_01_unindex
expect_red   "an index link that does not resolve" FM-01 1 m_fm_01_dangling
expect_red   "an entry H2 demoted to H3"           FM-01 1 m_fm_01_h2
expect_red   "a feature: that is not the filename stem" FM-01 1 m_fm_01_slug
expect_green "a seeded feature map resolves under source_root" FM-02 m_fm_plant
expect_red   "a declared entry path renamed in source"  FM-02 1 m_fm_02_token
# W5-4: the stub map. RED before the fix too - `source_root: .` resolved the token against the
# install, so the map passed while naming nothing in source.
expect_red   "W5-4: a stub map whose token occurs only in the harness" FM-02 1 m_fm_02_stub
expect_red   "an entry path changed after the map was verified" FM-02 1 m_fm_02_stale
# Z1-6: an entry path that resolves only to a file git does not track. The freshness clause used
# to SKIP when `git log -1 --format=%cs` printed nothing, so `verified: 2020-01-01` passed over
# source that was never committed. "Resolves" must not imply "is tracked".
expect_red   "Z1-6: an entry path only an untracked file holds" FM-02 1 m_fm_02_untracked
expect_red   "a verify_doctor that exits non-zero" VA-01 1 m_va_01_fail
expect_red "the archive waiver flipped by hand"    CL-02 1 m_archive_flip

# ---- the curation wave (CURATION-2026-11-07 §6 phase 1): HP-06, HV-01 ----------------------
# HP-06: the bullet is planted INSIDE the Next steps section (an append to the file end would
# land in NOT verified, a different section the row never reads).
m_hp06_open()    { awk '/^## Next steps$/ && !d { print; print "- Ship the thing."; d = 1; next } { print }' HANDOFF.md > HANDOFF.md.new && mv HANDOFF.md.new HANDOFF.md; }
m_hp06_owned()   { awk '/^## Next steps$/ && !d { print; print "- Ship the thing — owner: Test Runner, since 2026-11-07."; d = 1; next } { print }' HANDOFF.md > HANDOFF.md.new && mv HANDOFF.md.new HANDOFF.md; }
m_hv01_lit()     { printf '%s\n' 'const doc = { nodes: [{ id: "a", x: 0, y: 0 }] };' 'assert("has nodes", doc.nodes.length === 1);' > checks/hv01-lit.mjs; }
m_hv01_import()  { printf '%s\n' 'import { toBoardDoc } from "@fixture/core";' 'const doc = toBoardDoc({});' 'assert("has nodes", Array.isArray(doc.nodes));' > checks/hv01-lit.mjs; }
m_hv01_marker()  { printf '%s\n' '// produced_by: compileGobi pinned-9c3b0cc' 'const doc = { nodes: [{ id: "a" }] };' 'assert("one node", doc.nodes.length === 1);' > checks/hv01-lit.mjs; }

expect_red   "an open item with no date and no owner"                 HP-06 1 m_hp06_open
expect_green "the same item owned with a date"                        HP-06 m_hp06_owned
expect_green "no HANDOFF.md is a SKIP, never red"                     HP-06 m_drop_handoff
expect_red   "a hand-written doc literal with no producer"            HV-01 1 m_hv01_lit
expect_green "the doc built through a package import"                 HV-01 m_hv01_import
expect_green "a produced_by marker with a pinned id"                  HV-01 m_hv01_marker
expect_skip  "a harness dir whose only file is not JS-family"         HV-01 m_hv01_py_harness

# ---- AG-01 (CURATION-2026-11-07 §2 C6): an instruction file changes only with a recorded
# approval. The fixture is a plain install, so every control plants its own record first
# (goblin-approve writes one), then the violation. The different-file control pins that the
# row's coverage is the HASH alone: a latest row whose reason names another file clears
# nothing, because rows carry no file name and the reason is never parsed.
m_ag01_edit()      { bash .gob/bin/goblin-approve "day one" >/dev/null 2>&1; printf '\n# a quiet gate edit\n' >> AGENTS.md; }
m_ag01_ok()        { bash .gob/bin/goblin-approve "raised the test gate" >/dev/null 2>&1; }
m_ag01_otherfile() {
  bash .gob/bin/goblin-approve "approved the docs/LIMITS.md rewrite" >/dev/null 2>&1
  printf '\n# a quiet gate edit\n' >> AGENTS.md
}

expect_red   "AGENTS.md edited with no new approval"                 AG-01 1 m_ag01_edit
expect_green "the same file, deliberately re-approved"               AG-01 m_ag01_ok
expect_red   "a record whose reason names a different file"          AG-01 1 m_ag01_otherfile

# ---- P15: the reference-corpus rows, RC-01..RC-04 ------------------------------------------------
# Four rows over two DECLARED values (`reference_manifest:`, and the `security: build_output:` key
# SC-03 already owns - reused, never duplicated) and a lab repo's `manifests/`. The corpus payload
# lives OUTSIDE the fixture ($RP, under $WORK): a control that dropped a payload into the tree
# would dirty it for every control after it. The one control that DOES track a payload (NC-5)
# takes it back out of the index in r_rc03_git, because a staged file is exactly what it tests.
RP="$WORK/rcpayload.raw"
printf 'the reference corpus payload, byte-identical\n' > "$RP"
RP_HASH=$(sha256sum "$RP" | awk '{print $1}')
# rc_manifest <file>: a well-shaped `reference-manifest/1`, naming the corpus payload's real hash.
rc_manifest() {
  printf '{"schema":"reference-manifest/1","generated_from":"sha256sum over the quarantine","reference_app":{"package":"com.example.app","version":"1.0.9","apk_sha256":"%s"},"entries":[{"path":"refs/1.0.9/payloads/a/payload.raw","sha256":"%s","bytes":42}],"entry_count":1}\n' "$RP_HASH" "$RP_HASH" > "$1"
}
# Declare the corpus, and a build output this fixture does not otherwise have.
rc_declare() {
  sed -i 's|^security\.build_output:.*|security.build_output: dist|' AGENTS.md
  sed -i 's|^reference_manifest:\([[:space:]]*\).*|reference_manifest: reference-manifest.json|' AGENTS.md
  rc_manifest reference-manifest.json
}
m_rc_key_empty() { sed -i 's|^reference_manifest:\([[:space:]]*\).*|reference_manifest:|' AGENTS.md; }
# The declared-but-empty control: the corpus is declared and its manifest is well-shaped, but the
# fixture has no build output for RC-01 to scan - RC-01 must still exit 0 (nothing to check), and
# RC-02 must pass the well-shaped manifest. Declared as a function because expect_green invokes it.
m_rc_declare() { rc_declare; }
# RC-01 clause 3 (NC-1) and clause 4 (NC-2): a corpus payload inside the build output, then the
# manifest itself there. Same exit, two different clauses - the second is the corpus's own shape
# shipping, not one payload of it.
m_rc01_payload()       { rc_declare; mkdir -p dist; cp "$RP" dist/payload.raw; }
m_rc01_manifest_copy() { rc_declare; mkdir -p dist; cp reference-manifest.json dist/reference-manifest.json; }
# RC-01 clause 2 (NC-4): declared but gone, then declared but unreadable. FAIL, never a SKIP.
m_rc01_absent()        { rc_declare; rm -f reference-manifest.json; }
m_rc01_unparseable()   { rc_declare; printf 'not json at all\n' > reference-manifest.json; }
# RC-02 (NC-3), the vacuous-pass control: `entries` truncated to [] is what a "it parsed, ship it"
# check would pass. RC-02 must reject it AND RC-01 must still accept it - that pair is what makes
# these two rows rather than one check wearing two ids.
m_rc02_empty_entries() {
  rc_declare
  printf '{"schema":"reference-manifest/1","generated_from":"x","reference_app":{"package":"com.example.app","version":"1.0.9","apk_sha256":"%s"},"entries":[],"entry_count":0}\n' "$RP_HASH" > reference-manifest.json
}
m_rc02_count_mismatch() { rc_declare; sed -i 's/"entry_count":1/"entry_count":7/' reference-manifest.json; }
# RC-03 (NC-5) and RC-04: the lab tree, and the acquisition record's header. `manifests/` is what
# makes RC-03 and RC-04 applicable at all - a class-A install has neither it nor `refs/`.
m_rc03_clean() { mkdir -p manifests; printf '# lab corpus\n%s  apk/x.apk\n' "$RP_HASH" > manifests/lab.sha256; }
m_rc03_tracked_payload() {  # NC-5: a payload git-added under an ALLOWED path (clause 2, not clause 1)
  m_rc03_clean
  mkdir -p notes; cp "$RP" notes/payload.raw
  git add notes/payload.raw >/dev/null 2>&1
}
m_rc03_outside() {          # clause 1: a tracked path no allowlist entry covers
  m_rc03_clean
  mkdir -p refs; printf 'some bytes\n' > refs/payload.bin
  git add refs/payload.bin >/dev/null 2>&1
}
rc04_header() {
  printf '# lab reference corpus manifest\n# target : edotownsL-1.0.9.apk (com.example v1.0.9 vercode 10)\n# source : Aptoide pool.apk.aptoide.com ; md5 23974f8582359aa32eac30ad42a7744e\n# anchor : relative to the quarantine root\n%s  apk/edotownsL-1.0.9.apk\n' "$RP_HASH" > manifests/lab.sha256
}
m_rc04_valid()     { mkdir -p manifests; rc04_header; }
m_rc04_no_source() { m_rc04_valid; sed -i '/^# source :/d' manifests/lab.sha256; }
m_rc04_no_apk()    { m_rc04_valid; sed -i 's|apk/edotownsL-1.0.9.apk|payloads/a/payload.raw|' manifests/lab.sha256; }
# The index is the one part of the tree restore_all cannot put back by copying a file, so the two
# staged-file controls carry their own undo.
r_rc03_git() {
  git rm -q --cached notes/payload.raw >/dev/null 2>&1
  git rm -q --cached refs/payload.bin >/dev/null 2>&1
  rm -f reference-manifest.json
  rm -rf manifests refs notes
  # batch 2b-ii: this is the one restore that does NOT go through restore_all, and RC-03 is a
  # library row — the control enabled it by appending to the matrix, so put the matrix back.
  rm -rf .gob/manifest
  cp -a "$BK/manifest" .gob/manifest
  git add -A >/dev/null 2>&1
  git commit -q -m "test: restore fixture" >/dev/null 2>&1 || true
}

expect_red   "a reference-corpus payload in the build output (NC-1)"         RC-01 1 m_rc01_payload
expect_red   "a copy of the manifest itself in the build output (NC-2)"      RC-01 1 m_rc01_manifest_copy
expect_red   "the file reference_manifest: names has been deleted (NC-4)"    RC-01 1 m_rc01_absent
expect_red   "a declared manifest that is not parseable"                     RC-01 1 m_rc01_unparseable
expect_green "reference_manifest: empty -> RC-01 SKIPs with a reason"        RC-01 m_rc_key_empty
expect_green "a declared corpus with no build output to scan"                RC-01 m_rc_declare
expect_red   "entries truncated to [] (NC-3: RC-02 RED)"                     RC-02 1 m_rc02_empty_entries
expect_green "entries truncated to [] leaves RC-01 GREEN (NC-3: the pair)"   RC-01 m_rc02_empty_entries
expect_red   "an entry_count that disagrees with entries"                    RC-02 1 m_rc02_count_mismatch
expect_green "a well-shaped reference manifest"                              RC-02 m_rc_declare
expect_red   "a corpus payload git-added under an allowed path (NC-5)"       RC-03 1 m_rc03_tracked_payload "" r_rc03_git
expect_red   "a tracked path outside the lab allowlist"                      RC-03 1 m_rc03_outside "" r_rc03_git
expect_green "a manifests/ tree with no tracked payload in it"               RC-03 m_rc03_clean
expect_red   "an acquisition record whose header names no source store"      RC-04 1 m_rc04_no_source
expect_red   "an acquisition record with no apk row"                         RC-04 1 m_rc04_no_apk
expect_green "a well-formed acquisition record"                              RC-04 m_rc04_valid

# ---- V1/G8-5: the advisory budget is reported, not left to arithmetic --------------------------
# The ceiling is the one scarce resource a rule author spends, and SK-03 printed the COUNT
# with no remaining budget, so the author had to work the arithmetic out. Both statements below
# are RED against 43f7f69, where the line was `advisory 9 of ceiling 10` and nothing else -
# measured in V1.md. The numbers come from the fixture, not from this file, so the control still
# holds if a later card legitimately spends the slot.
ADV_N=$(awk -F'\t' 'NR>1 && ($4=="advisory" || $6=="advisory") {n++} END{print n+0}' .gob/manifest/enforcement.tsv)
ADV_C=$(sed -n 's/^advisory_ceiling:[[:space:]]*//p' AGENTS.md | head -n 1)
: "${ADV_C:=10}"
out=$(bash .gob/bin/goblin-verify --only SK-03 2>&1)
printf '%s' "$out" | grep -qE "advisory $ADV_N of ceiling $ADV_C \((0 free slots: the next advisory row FAILs|[0-9]+ free slots?)\)"
check "SK-03 reports the advisory count AND the remaining budget ($ADV_N of $ADV_C)" "$?"
sed -i "s/^advisory_ceiling: .*/advisory_ceiling: $ADV_N/" AGENTS.md
out=$(bash .gob/bin/goblin-verify --only SK-03 2>&1)
printf '%s' "$out" | grep -qE "advisory $ADV_N of ceiling $ADV_N \(0 free slots: the next advisory row FAILs\)"
check "  at the ceiling it says so, and names what the next row does" "$?"
sed -i "s/^advisory_ceiling: .*/advisory_ceiling: $ADV_C/" AGENTS.md


# ---- W1: the engine split, the chain, and the global-mode clauses -------------
# Controls for the engine_path re-point (W1-SPEC §2.5), each shown RED then restored.
# The declaration-only probe itself lives in tests/t-engine-dir.sh; these stay on the
# class-A fixture, where the engine is vendored and the install record is full.

# The W1 footer: EVERY run names its judge - the running verifier and the manifest that
# judged this run (LIMITS #43: the statement is unsigned, and that hole is recorded).
W1_FOOTER=$(bash .gob/bin/goblin-verify --only SK-03 2>&1 | grep -c 'cli_sha256=.*enforcement_tsv_sha256=')
[ "$W1_FOOTER" -ge 1 ]
check "W1: every run's footer names cli_sha256 and enforcement_tsv_sha256" "$?"

# IN-02 clause 2/3 (§2.2): with engine.mode=global in the record, a MISSING engine file
# is not drift (W3 removes them by design), and a repo-local recorded file that drifts
# still FAILs. The engine: block is planted by hand (the migration that writes it is
# W3). Both runs go through the CHECKOUT's verifier with --source: the control deletes
# the repo's own .gob/bin + .gob/manifest, so the installed interpreter and the
# vendored fallback must not be the thing being tested here.
w1_plant_engine_record() {
  python3 -c '
import json
rec = json.load(open(".gob/installed.json"))
rec["engine"] = {"mode": "global", "engine_dir": "/tmp/w1-engine-gmode",
                 "cli_version": "0.6.0", "cli_sha256": "a", "enforcement_tsv_sha256": "b"}
json.dump(rec, open(".gob/installed.json", "w"), indent=2)
'
}
m_in_02_global_local_drift() {
  w1_plant_engine_record
  printf '# an edited byte\n' >> "$WORK/standard.md"
}
m_in_02_global_engine_gone() {
  w1_plant_engine_record
  rm -rf .gob/bin .gob/manifest
}
# Clause 3 (§2.2): a global repo whose files map is EMPTY hashes nothing and passes - the
# lenient reader (g_installed_files) leaks the engine: block's key/value pairs as phantom
# file entries and reports drift on keys that were never files (measured pre-fix: '8
# installed files hashed' with rc 1). The strict reader must keep clause 3 at 0 files, rc 0.
m_in_02_global_files_empty() {
  w1_plant_engine_record
  python3 -c '
import json
rec = json.load(open(".gob/installed.json"))
rec["files"] = {}
rec["owned"] = {}
json.dump(rec, open(".gob/installed.json", "w"), indent=2)
'
}
m_in_02_global_files_empty
out=$(bash "$SRC/bin/goblin-verify" --source "$SRC" --only IN-02 2>&1); rc=$?
if [ "$rc" = "0" ] && printf '%s' "$out" | grep -qE '0 repo-local files hashed \(global engine mode\)'; then
  note "ok   W1: an empty files map under mode=global hashes nothing and passes (clause 3)"
else
  note "FAIL W1: an empty files map under mode=global hashes nothing and passes (clause 3) (rc=$rc)"
  printf '%s\n' "$out" | sed 's/^/        /'
  fail=1
fi
restore_all
m_in_02_global_engine_gone
out=$(bash "$SRC/bin/goblin-verify" --source "$SRC" --only IN-02 2>&1); rc=$?
if [ "$rc" = "0" ] && printf '%s' "$out" | grep -qE '[0-9]+ installed files hashed'; then
  note "ok   W1: in global mode the engine payload's absence is NOT drift (clause 2)"
else
  note "FAIL W1: in global mode the engine payload's absence is NOT drift (clause 2) (rc=$rc)"
  printf '%s\n' "$out" | sed 's/^/        /'
  fail=1
fi
restore_all
m_in_02_global_local_drift
out=$(bash "$SRC/bin/goblin-verify" --source "$SRC" --only IN-02 2>&1); rc=$?
if [ "$rc" = "1" ]; then
  note "ok   W1: in global mode a repo-local recorded file that drifts still FAILs"
else
  note "FAIL W1: in global mode a repo-local recorded file that drifts still FAILs (rc=$rc)"
  printf '%s\n' "$out" | sed 's/^/        /'
  fail=1
fi
restore_all


# ---- F2-6: --only must refuse a selection that runs no target row -------------
# A valid SOURCE-scope id selects nothing in an installed repo, so the run printed
# "0 passed, 0 failed" and exited 0: a pipeline gate built on `--only PR-01` was a no-op.
out=$(bash .gob/bin/goblin-verify --only PR-01 2>&1); rc=$?
check "--only <source-scope id> refuses instead of reporting 0 passed" "$([ "$rc" -eq 2 ] && echo 0 || echo 1)"
printf '%s' "$out" | grep -q 'selects no target-scope row'
check "  and the refusal says why" "$?"
out=$(bash .gob/bin/goblin-verify --only IN-01,PR-02 2>&1); rc=$?
check "--only <target id mixed with a source id> still runs the target row" "$([ "$rc" -eq 0 ] && echo 0 || echo 1)"

# ---- UX pass: the RED direction of the five print contracts ---------------------------------
# (review 1 scope 4-7) t-verify-green pins the green direction (none of it on a green run);
# these produce the violations and pin that the lines APPEAR. Each mutates the fixture's own
# copy of the matrix/bytes and restores it, the way the controls above do.

# UX-1: the remedy column rides a FAIL. The class-A matrix carries no remedy prose except the
# rows named in g_fail's comment, so the control plants a remedy on a row it can fail on
# demand: GT-02, via a gate that cannot run. Whole under --only (the mode that reads),
# width-truncated in the default listing - the same two-mode contract the row printers keep.
m_ux_remark() {
  # the class-A fixture gates are flat keys in AGENTS.md: fail GT-02 via a gate that cannot
  # run, and give the row a remedy to print (the fixture TSV is restored from $BK afterwards)
  sed -i 's#^gate_commit_cmd: .*#gate_commit_cmd: false#' AGENTS.md
  awk -F'\t' -v OFS='\t' '$1=="GT-02" { $7 = "re-run the gate by hand: bash -c \047false\047, fix the tree, then gob verify again" } { print }' "$BK/enforcement.tsv" > .gob/manifest/enforcement.tsv
}
expect_red "UX-1: a planted remedy prints with the FAIL" GT-02 1 m_ux_remark
m_ux_remark
out=$(bash .gob/bin/goblin-verify --only GT-02 2>&1)
printf '%s' "$out" | grep -q '^remedy: re-run the gate by hand'
check "UX-1a the planted remedy prints whole under --only" "$?"
out=$(bash .gob/bin/goblin-verify 2>&1)
printf '%s' "$out" | grep -q '^remedy: re-run the gate by hand'
check "UX-1b the remedy prints in the default listing too (under the fold width, whole)" "$?"
cp -a "$BK/enforcement.tsv" .gob/manifest/enforcement.tsv
restore_all

# UX-2: GT-02's failing-gate tail. A gate that prints to stdout AND stderr and fails must have
# its last non-blank output lines carried indented under the FAIL, from the merged capture -
# so even a gate that swallows its own exit code cannot hide what it printed.
m_ux_gate_noise() {
  cat > .gob/ux-noise.sh <<'EOF_NOISE'
echo "ux stdout noise line"
echo "ux stderr noise line" >&2
exit 3
EOF_NOISE
  sed -i 's#^gate_commit_cmd: git rev-parse --verify --quiet HEAD#gate_commit_cmd: bash .gob/ux-noise.sh#' AGENTS.md
}
r_ux_gate_noise() { restore_all; rm -f .gob/ux-noise.sh; }
expect_red "UX-2: a noisy gate's tail rides the FAIL" GT-02 1 m_ux_gate_noise "" r_ux_gate_noise
m_ux_gate_noise
out=$(bash .gob/bin/goblin-verify --only GT-02 2>&1)
printf '%s' "$out" | grep -q 'gate commit output (last 20 lines):'
check "UX-2a the tail header names the gate and the 20-line window" "$?"
printf '%s' "$out" | grep -q '^  ux stdout noise line'
check "UX-2b the gate stdout line rides indented under the FAIL" "$?"
printf '%s' "$out" | grep -q '^  ux stderr noise line'
check "UX-2c the gate stderr line rides indented under the FAIL (merged capture)" "$?"
r_ux_gate_noise

# UX-4: the fresh-clone banner, red direction. The green half (R5 in t-verify-green) proved
# commit-count keying in both directions; this fixture's own history is long, so the control
# is a seed probe: 2 commits, planted failure, banner present.
UX4="$WORK/ux4-fresh"
rm -rf "$UX4"; mkdir -p "$UX4"
( cd "$UX4" \
  && git init -q -b main \
  && git config user.name "Test Runner" && git config user.email "runner@example.com" \
  && printf '# ux4\n' > README.md && git add -A && git commit -qm seed \
  && bash "$SRC/bin/goblin-install" --target . >/dev/null 2>&1 \
  && rm HANDOFF.md \
  && git add -A && git commit -qm install )
out=$( cd "$UX4" && bash .gob/bin/goblin-verify 2>&1 ); rc=$?
check "UX-4a the 2-commit probe is RED" "$([ "$rc" -eq 1 ] && echo 0 || echo 1)"
printf '%s' "$out" | grep -q 'fresh clone detected: some of these fails are not yours'
check "UX-4b the fresh-clone banner prints under the red run" "$?"
printf '%s' "$out" | grep -q 'docs/GUIDE.md .9'
check "UX-4c the banner points at the GUIDE section" "$?"
rm -rf "$UX4"

# UX-5: GT-03's failure line is the sentence, not the raw test(1) dump. Measure, commit, and
# the staleness the row exists to catch is on screen - as the reader-facing sentence with the
# recovery verb, never the `(test -f .gob/last-gate-line && [ ...` invocation text.
m_ux_gt03() { bash .gob/bin/goblin-verify --only GT-02 >/dev/null 2>&1; git commit -q --allow-empty -m "the commit that ages the gate line"; }
r_ux_gt03() { git reset -q --hard HEAD~1; restore_all; }
expect_red "UX-5: an aged gate line fails GT-03" GT-03 1 m_ux_gt03 "" r_ux_gt03
bash .gob/bin/goblin-verify --only GT-02 >/dev/null 2>&1
git commit -q --allow-empty -m "the commit that ages the gate line"
out=$(bash .gob/bin/goblin-verify --only GT-03 2>&1)
printf '%s' "$out" | grep -q 'the gate line is older than the last commit — re-run gob verify to refresh it'
check "UX-5a the staleness line is the reader-facing sentence" "$?"
printf '%s' "$out" | grep -qF 'test -f .gob/last-gate-line'
check "UX-5b the raw test(1) dump is gone from the failure line" "$([ $? -ne 0 ] && echo 0 || echo 1)"
git reset -q --hard HEAD~1
restore_all

# ---- PV-01 (CURATION-2026-11-25): opt-in preview-surface row ----------------------------
# The row lives in the library and is OFF here by default. Its fixtures plant an app/
# route tree; restore_all already removes it (rm -rf dist src app features), so no control
# leaks a route tree into the next.

# Opt-in first: plant the row's violation and run the FULL suite with the row not enabled —
# a repo that never turns the row on must be untouched (green, and no PV- line anywhere).
m_pv_optin() {
  mkdir -p app/preview
}
m_pv_optin
_pv_out=$(bash .gob/bin/goblin-verify 2>&1)
_pv_rc=$?
check "opt-in: a full run over the row's violation, row not enabled, stays GREEN" "$([ "$_pv_rc" -eq 0 ] && echo 0 || echo 1)"
[ -z "$(printf '%s' "$_pv_out" | grep -E '^(FAIL|SKIP|PASS)  PV-')" ]
check "opt-in: that run prints no PV- line at all" "$?"
restore_all

# PV-01 red: a review surface whose layout imports nothing the public layout imports,
# and carries no preview_differs: marker.
m_pv01_red() {
  mkdir -p app/preview
  printf "import { SiteShell } from './site-shell'\n" > app/layout.tsx
  printf "import { OwnShell } from './own-shell'\n" > app/preview/layout.tsx
}
expect_red "PV-01: a review surface rendering its own shell is RED" PV-01 1 m_pv01_red

# PV-01 green, both directions: the SAME specifier (relative paths resolved, so ../site-shell
# from the surface equals ./site-shell from the root), and the declared-difference hatch.
m_pv01_green() {
  mkdir -p app/preview
  printf "import { SiteShell } from './site-shell'\n" > app/layout.tsx
  printf "import { SiteShell } from '../site-shell'\n" > app/preview/layout.tsx
}
expect_green "PV-01: a review surface importing the published shell is GREEN" PV-01 m_pv01_green
m_pv01_declared() {
  mkdir -p app/preview
  printf "import { SiteShell } from './site-shell'\n" > app/layout.tsx
  printf "import { OwnShell } from './own-shell'\n// preview_differs: preview keeps its own chrome\n" > app/preview/layout.tsx
}
expect_green "PV-01: a surface declaring preview_differs: is GREEN" PV-01 m_pv01_declared

# Prettier wraps a brace list across lines, so the specifier lives on a `} from` line that the
# old line-anchored extractor never matched: a compliant surface was falsely RED (PR #2 review).
m_pv01_multiline() {
  mkdir -p app/preview
  printf "import { SiteShell } from './site-shell'\n" > app/layout.tsx
  printf "import {\n  SiteShell,\n} from '../site-shell'\n" > app/preview/layout.tsx
}
expect_green "PV-01: a prettier multi-line import of the published shell is GREEN" PV-01 m_pv01_multiline

# A dynamic import() in any position pulls the shell in too.
m_pv01_dynamic() {
  mkdir -p app/preview
  printf "import { SiteShell } from './site-shell'\n" > app/layout.tsx
  printf "export default async function Layout() {\n  const m = await import('../site-shell')\n  return null\n}\n" > app/preview/layout.tsx
}
expect_green "PV-01: a dynamic import() of the published shell is GREEN" PV-01 m_pv01_dynamic

# A multi-line export { ... } from names the shell too.
m_pv01_exportfrom() {
  mkdir -p app/preview
  printf "import { SiteShell } from './site-shell'\n" > app/layout.tsx
  printf "export {\n  SiteShell,\n} from '../site-shell'\nexport default function Layout() { return null }\n" > app/preview/layout.tsx
}
expect_green "PV-01: a multi-line export { } from the published shell is GREEN" PV-01 m_pv01_exportfrom

# The negative control survives the broader extractor: a surface whose only import is an
# unrelated module, formatted the same prettier way, must stay RED — a fix that turns this
# green is a regression, not a fix.
m_pv01_multiline_red() {
  mkdir -p app/preview
  printf "import { SiteShell } from './site-shell'\n" > app/layout.tsx
  printf "import {\n  OwnShell,\n} from './own-shell'\n" > app/preview/layout.tsx
}
expect_red "PV-01: a prettier-formatted surface importing only an unrelated module is still RED" PV-01 1 m_pv01_multiline_red

# PR #2 review round 2: a bare specifier used to pass through unchanged, so two layouts both
# importing `react` cleared the surface — a package is not a shell, and the intersection now
# counts PROJECT-RESOLVABLE modules only. Each of these three was a false GREEN before the fix.
m_pv01_pkg_react() {
  mkdir -p app/preview
  printf "import { useState } from 'react'\n" > app/layout.tsx
  printf "import { useState } from 'react'\n" > app/preview/layout.tsx
}
expect_red "PV-01: two layouts importing only the react package are RED (an installed package is never evidence)" PV-01 1 m_pv01_pkg_react
m_pv01_pkg_link() {
  mkdir -p app/preview
  printf "import Link from 'next/link'\n" > app/layout.tsx
  printf "import Link from 'next/link'\n" > app/preview/layout.tsx
}
expect_red "PV-01: two layouts importing only next/link are RED" PV-01 1 m_pv01_pkg_link
m_pv01_builtin() {
  mkdir -p app/preview
  printf "import { readFileSync } from 'node:fs'\n" > app/layout.tsx
  printf "import { readFileSync } from 'node:fs'\n" > app/preview/layout.tsx
}
expect_red "PV-01: two layouts importing only a node: builtin are RED" PV-01 1 m_pv01_builtin

# The theme is not the shell (PR #2 review round 2, measured pre-fix on a reporting tenant): the
# pre-fix row counted a SHARED STYLESHEET as proof the review surface renders the published
# shell — the two layouts shared globals.css (one via a side-effect import) and PV-01 PASSED
# on the exact file that shipped the bug. The intersection now counts project CODE modules
# only: a style/asset import is the theme, a side-effect import is wiring that never names
# what renders, and neither is evidence. These three controls were GREEN (false) before the
# fix — proven RED-failing on the pre-change tree in the round log.
m_pv01_css_se() {
  mkdir -p app/preview
  printf '' > app/globals.css
  printf "import '../globals.css'\n" > app/layout.tsx
  printf "import '../../globals.css'\n" > app/preview/layout.tsx
}
expect_red "PV-01: two layouts sharing only a stylesheet via side-effect import are RED - the theme is not the shell (the 8ea81ec shape)" PV-01 1 m_pv01_css_se
m_pv01_css_from() {
  mkdir -p app/preview
  printf '' > app/globals.css
  printf "import styles from '../globals.css'\n" > app/layout.tsx
  printf "import styles from '../../globals.css'\n" > app/preview/layout.tsx
}
expect_red "PV-01: two layouts sharing only a stylesheet through a from-import are RED too" PV-01 1 m_pv01_css_from
m_pv01_se_code() {
  mkdir -p app/preview
  printf 'export const SiteShell = 1\n' > app/site-shell.tsx
  printf "import './site-shell'\n" > app/layout.tsx
  printf "import '../site-shell'\n" > app/preview/layout.tsx
}
expect_red "PV-01: a side-effect import of a code module is not evidence either - wiring proves no render" PV-01 1 m_pv01_se_code
m_pv01_code_green() {
  mkdir -p app/preview
  printf 'export const Nav = 1\nexport const Footer = 2\nexport const FloatingActions = 3\nexport const Lang = 4\n' > app/shell.tsx
  printf "import { Nav, Footer } from './shell'\n" > app/layout.tsx
  printf "import { Nav, Footer, FloatingActions, Lang } from '../shell'\n" > app/preview/layout.tsx
}
expect_green "PV-01: two layouts sharing project CODE modules are GREEN and the PASS names them" PV-01 m_pv01_code_green

# PR #2 review round 3: the from-clause keyword scan had an off-by-one in its dynamic-import(
# guard (`we = p + RSTART + RLENGTH - 1` landed on the keyword, not past it), so every segment
# containing import/export was called static on the first hit — and a specifier-shaped STRING
# literal could vouch for an in-string ` from '<spec>'`. The scan now masks quoted runs before
# it looks for keywords. Both fixtures are one line whose only import-ish text lives inside a
# string; each was GREEN (false) before the fix.
m_pv01_str_dyn() {
  mkdir -p app/preview
  printf "import './shared-a';\n" > app/layout.tsx
  printf "const s = \"await import('./x') from '../shared-a'\";\n" > app/preview/layout.tsx
}
expect_red "PV-01: an in-string dynamic import(...) after a from is RED (the off-by-one fixture)" PV-01 1 m_pv01_str_dyn
m_pv01_str_kw() {
  mkdir -p app/preview
  printf "import './shared-a';\n" > app/layout.tsx
  printf "const s = \"import x from '../shared-a'\";\n" > app/preview/layout.tsx
}
expect_red "PV-01: an in-string 'import x from ...' without parens is RED (the masking fixture)" PV-01 1 m_pv01_str_kw

# Green preserved: a REAL import standing after a string that merely mentions the word — the
# mask must eat the string only, not the statement outside it.
m_pv01_str_then_real() {
  mkdir -p app/preview
  printf "import { b } from './shared-a';\n" > app/layout.tsx
  printf "const a = \"import x\"; import { b } from '../shared-a';\n" > app/preview/layout.tsx
}
expect_green "PV-01: a real import after a string that merely mentions the word is GREEN" PV-01 m_pv01_str_then_real

# The other side of the same rule: a bare specifier DOES count when it resolves to a file
# inside the repo, so a shared import through a tsconfig paths alias is still evidence.
# The fixture ships no tsconfig.json, so the control's own copy is removed on restore.
m_pv01_alias() {
  mkdir -p app/preview src
  printf '{"compilerOptions":{"baseUrl":".","paths":{"@/*":["./src/*"]}}}' > tsconfig.json
  printf 'export const SiteShell = 1\n' > src/site-shell.ts
  printf "import { SiteShell } from '@/site-shell'\n" > app/layout.tsx
  printf "import { SiteShell } from '@/site-shell'\n" > app/preview/layout.tsx
}
m_pv01_alias_restore() { rm -f tsconfig.json; restore_all; }
expect_green "PV-01: a shared import through a tsconfig paths alias resolves and is GREEN" PV-01 m_pv01_alias '' m_pv01_alias_restore

# PV-01 round 4 (2026-11-25 preview-surfaces): the relative branch's normalisation keyed on the
# ABSOLUTE path (cur = the layout's absolute dir) while the alias branch keyed ROOT-relative —
# keys from two different spaces never intersect, so two layouts naming the SAME module in
# different styles was a guaranteed false RED in any repo with tsconfig paths. Every branch now
# emits one canonical key: ROOT-relative, extension stripped, trailing /index stripped. Four
# controls: mixed styles both directions (GREEN), a directory entry named two ways (GREEN), and
# the guard against the fix going style-blind (RED — genuinely different modules stay RED).
# The fixture ships no tsconfig.json, so the controls' own copy is removed on restore.
m_pv01_rel_vs_alias() {
  mkdir -p app/preview
  printf '{"compilerOptions":{"baseUrl":".","paths":{"@/*":["./app/*"]}}}' > tsconfig.json
  printf 'export const SiteShell = 1\n' > app/site-shell.tsx
  printf "import { SiteShell } from './site-shell';\n" > app/layout.tsx
  printf "import { SiteShell } from '@/site-shell'\n" > app/preview/layout.tsx
}
expect_green "PV-01: a preview naming the shared module through a resolvable alias while the public layout names it relative is GREEN" PV-01 m_pv01_rel_vs_alias '' m_pv01_alias_restore
m_pv01_alias_vs_rel() {
  mkdir -p app/preview
  printf '{"compilerOptions":{"baseUrl":".","paths":{"@/*":["./app/*"]}}}' > tsconfig.json
  printf 'export const SiteShell = 1\n' > app/site-shell.tsx
  printf "import { SiteShell } from '@/site-shell'\n" > app/layout.tsx
  printf "import { SiteShell } from '../site-shell';\n" > app/preview/layout.tsx
}
expect_green "PV-01: the reverse direction - public layout through the alias, preview relative - is GREEN" PV-01 m_pv01_alias_vs_rel '' m_pv01_alias_restore
m_pv01_rel_vs_alias_dir() {
  mkdir -p app/preview app/site-dir
  printf '{"compilerOptions":{"baseUrl":".","paths":{"@/*":["./app/*"]}}}' > tsconfig.json
  printf 'export const SiteShell = 1\n' > app/site-dir/index.tsx
  printf "import { SiteShell } from './site-dir';\n" > app/layout.tsx
  printf "import { SiteShell } from '@/site-dir/index.tsx'\n" > app/preview/layout.tsx
}
expect_green "PV-01: a directory entry named relative in one layout and as @/dir/index.tsx in the other keys as one module and is GREEN" PV-01 m_pv01_rel_vs_alias_dir '' m_pv01_alias_restore
m_pv01_rel_vs_alias_red() {
  mkdir -p app/preview
  printf '{"compilerOptions":{"baseUrl":".","paths":{"@/*":["./app/*"]}}}' > tsconfig.json
  printf 'export const A = 1\n' > app/site-a.tsx
  printf 'export const B = 1\n' > app/site-b.tsx
  printf "import './site-a';\n" > app/layout.tsx
  printf "import { B } from '@/site-b'\n" > app/preview/layout.tsx
}
expect_red "PV-01: a relative in one layout and an alias naming a DIFFERENT file in the other is still RED" PV-01 1 m_pv01_rel_vs_alias_red '' m_pv01_alias_restore

# Sibling-group fallback (2026-11-25 preview-surfaces round 5): the rule's only real-world
# instance had NO layout above the review surface - the public shell lived in a SIBLING route
# group (app/(frontend)/[locale]/layout.tsx beside app/(preview)/preview/layout.tsx), where
# the ancestor-only walk printed `not judged` and still returned PASS. The check now falls
# back to sibling route groups' layouts; these controls pin the fallback's three directions.
# RED: a surface in a group with no ancestor layout whose sibling group's shell shares nothing.
m_pv01_sib_red() {
  mkdir -p 'app/(frontend)/site' 'app/(preview)/preview'
  printf 'export const SiteShell = 1\n' > 'app/(frontend)/site/site-shell.tsx'
  printf 'export const OwnShell = 1\n' > 'app/(preview)/preview/own-shell.tsx'
  printf "import { SiteShell } from './site-shell'\n" > 'app/(frontend)/site/layout.tsx'
  printf "import { OwnShell } from './own-shell'\n" > 'app/(preview)/preview/layout.tsx'
}
expect_red "PV-01: a group-less surface falls back to sibling groups - a sibling sharing nothing is still RED" PV-01 1 m_pv01_sib_red

# GREEN: the same topology, but the sibling group's shell shares a project-resolvable module.
m_pv01_sib_green() {
  mkdir -p 'app/(frontend)/site' 'app/(preview)/preview'
  printf 'export const Shell = 1\n' > app/shell.tsx
  printf "import { Shell } from '../../shell'\n" > 'app/(frontend)/site/layout.tsx'
  printf "import { Shell } from '../../shell'\n" > 'app/(preview)/preview/layout.tsx'
}
expect_green "PV-01: the sibling fallback is GREEN when a sibling group's shell shares a module" PV-01 m_pv01_sib_green

# GREEN: the hatch clears the sibling fallback's RED too.
m_pv01_sib_declared() {
  mkdir -p 'app/(frontend)/site' 'app/(preview)/preview'
  printf 'export const SiteShell = 1\n' > 'app/(frontend)/site/site-shell.tsx'
  printf 'export const OwnShell = 1\n' > 'app/(preview)/preview/own-shell.tsx'
  printf "import { SiteShell } from './site-shell'\n" > 'app/(frontend)/site/layout.tsx'
  printf "import { OwnShell } from './own-shell'\n// preview_differs: preview keeps its own chrome\n" > 'app/(preview)/preview/layout.tsx'
}
expect_green "PV-01: the sibling fallback honours the preview_differs: hatch" PV-01 m_pv01_sib_declared

# ---- PV-01 layout selection: exact code basenames only ---------------------------------------
# The route layout is chosen by EXACT code basename (_pv01_layout_in), never by globbing
# layout.* and never by suffix blacklist: a stylesheet, a type declaration or a test beside a
# layout is a different basename, so it is never a candidate. Before the exact-name list,
# `ls layout.* | head -1` picked the sibling (layout.css, layout.d.ts and layout.test.tsx all
# sort before layout.tsx) and the RED message told the reader to compare a stylesheet against
# code. Each of these four was a false RED before the fix, proven RED-failing on the
# pre-change tree from the same fixtures.
m_pv01_css_sib() {
  mkdir -p app/preview
  printf '' > app/layout.css
  printf "import { SiteShell } from './site-shell'\n" > app/layout.tsx
  printf "import { SiteShell } from '../site-shell'\n" > app/preview/layout.tsx
}
expect_green "PV-01: a layout.css beside the public layout is not compared - the shell still matches" PV-01 m_pv01_css_sib
m_pv01_mcss_sib() {
  mkdir -p app/preview
  printf '' > app/layout.module.css
  printf "import { SiteShell } from './site-shell'\n" > app/layout.tsx
  printf "import { SiteShell } from '../site-shell'\n" > app/preview/layout.tsx
}
expect_green "PV-01: a layout.module.css beside the public layout is not compared either" PV-01 m_pv01_mcss_sib
m_pv01_dts_sib() {
  mkdir -p app/preview
  printf '' > app/layout.d.ts
  printf "import { SiteShell } from './site-shell'\n" > app/layout.tsx
  printf "import { SiteShell } from '../site-shell'\n" > app/preview/layout.tsx
}
expect_green "PV-01: a layout.d.ts beside the public layout is not compared either" PV-01 m_pv01_dts_sib
m_pv01_test_sib() {
  mkdir -p app/preview
  printf "import { SiteShell } from './site-shell'\n" > app/layout.tsx
  printf "import { SiteShell } from '../site-shell'\n" > app/preview/layout.tsx
  printf '' > app/preview/layout.test.tsx
}
expect_green "PV-01: a layout.test.tsx beside the preview layout is not compared either" PV-01 m_pv01_test_sib

# A preview directory whose ONLY layout.* file is a stylesheet has NO route layout at all -
# a different failure from "imports no module it shares", and the RED message must say which,
# so a reader is never told to compare a stylesheet. This is a text assertion rather than
# part of expect_red because the claim is about the MESSAGE, not just the exit.
m_pv01_nolayout() {
  mkdir -p app/preview
  printf "import { SiteShell } from './site-shell'\n" > app/layout.tsx
  printf '' > app/preview/layout.css
}
expect_red "PV-01: a preview dir whose only layout.* is a stylesheet is RED - no layout, not an import mismatch" PV-01 1 m_pv01_nolayout
m_pv01_nolayout
out=$(bash .gob/bin/goblin-verify --only PV-01 2>&1)
printf '%s' "$out" | grep -qF 'no layout file was found in app/preview'
check "PV-01: that RED says no layout file was found (the empty/absent-layout failure)" "$?"
printf '%s' "$out" | grep -qF 'imports no module'
check "PV-01: and that RED never accuses the surface of an import mismatch" "$([ $? -ne 0 ] && echo 0 || echo 1)"
restore_all

# SKIP paths, each printing its reason — never a bare pass.
out=$(bash .gob/bin/goblin-verify --only PV-01 2>&1)
printf '%s' "$out" | grep -q '^SKIP  PV-01  no route tree'
check "PV-01 SKIPs with its reason on a repo with no route tree" "$?"
m_pv01_nolane() {
  mkdir -p app/p
  printf "export default function P() { return null }\n" > app/p/page.tsx
}
m_pv01_nolane
out=$(bash .gob/bin/goblin-verify --only PV-01 2>&1)
printf '%s' "$out" | grep -q '^SKIP  PV-01  no candidate review surface directory'
check "PV-01 SKIPs with its reason when the route tree has no candidate surface" "$?"
restore_all

# ---- GT-06/EX-01 (the 2026-11-27 lessons): the two new advisory rows, wired not biting --------
# The check column names a READER, not a command ("assertion bodies, read by a human"), so the
# engine's advisory branch recognises checks ending in ", read by a human" instead of executing
# the prose as a shell command (which exits 127 — a false RED). These two controls prove the
# rows are still WIRED: with the row enabled and its check replaced by a failing command, the
# run goes RED. Same shape as the HP-04 control.
m_gt_06()         { m_row_fails GT-06; }
m_ex_01()         { m_row_fails EX-01; }
m_cw_01()         { m_row_fails CW-01; }
expect_red "GT-06 (advisory row: wired, not biting)" GT-06 1 m_gt_06
expect_red "EX-01 (advisory row: wired, not biting)" EX-01 1 m_ex_01
expect_red "CW-01 (advisory row: wired, not biting)" CW-01 1 m_cw_01
# A11Y-01 is an ON-BY-DEFAULT matrix row (first UI/a11y row, added 2026-11-29). The wiring
# control: with its check replaced by a failing command the run must go RED. The row's real
# behaviour (clean green, planted bad, named file, zero-file skip) is tests/t-a11y-ui.sh.
m_a11y_01()       { m_row_fails A11Y-01; }
expect_red "A11Y-01 (wired, not biting)" A11Y-01 1 m_a11y_01
m_ui_01()         { m_row_fails UI-01; }
expect_red "UI-01 (wired, not biting)" UI-01 1 m_ui_01

# ---- UI-02: the library's declared-but-undefined reference lint (batch F4) ----
# The planted app/ tree is removed wholesale by restore_all (same shape as the PV-01
# controls). A planted script-assigned class that no shipped selector defines must be RED;
# the same tree with the selector defined must be GREEN; a tree with no tracked stylesheet
# has nothing to match against and must SKIP, not pass by accident.
m_ui02_undef() {
  mkdir -p app
  printf '.a { color: red; }\n' > app/style.css
  printf 'document.querySelector("#x").classList.add("a", "ghost");\n' > app/main.js
  git add -A >/dev/null 2>&1; git commit -q -m "test: an undefined script-assigned class" >/dev/null 2>&1
}
m_ui02_ok() {
  mkdir -p app
  printf '.a { color: red; }\n.ghost { color: blue; }\n' > app/style.css
  printf 'document.querySelector("#x").classList.add("a", "ghost");\n' > app/main.js
  git add -A >/dev/null 2>&1; git commit -q -m "test: every script-assigned class defined" >/dev/null 2>&1
}
m_ui02_nocss()    { rm -f app/style.css; git add -A >/dev/null 2>&1; git commit -q -m "test: drop the stylesheet" >/dev/null 2>&1; }
expect_red "UI-02: a planted script-assigned class no selector defines" UI-02 1 m_ui02_undef
expect_green "UI-02: the same tree with the selector shipped" UI-02 m_ui02_ok
expect_skip "UI-02: no tracked stylesheet — nothing to match against" UI-02 m_ui02_nocss
restore_all

FINAL=$(bash .gob/bin/goblin-verify 2>&1); FINAL_RC=$?
[ "$FINAL_RC" -eq 0 ] || printf '%s\n' "$FINAL" | grep -E '^(FAIL|SKIP|ADV)' | sed 's/^/        /'
check "the fixture is GREEN again after every mutation was restored" "$FINAL_RC"

# ---- Z1-7: the summary's advisory arithmetic, over the same full run -------------------------
# The line `advisory N of ceiling C` counts the rows the MATRIX labels advisory (SK-03); a
# non-advisory row can also print an `ADV` line when its lane cannot be resolved here, so the two
# numbers can differ by design. This is a text assertion rather than an `expect_*` call because
# the row exits 0 either way and the claim is about the LINE it prints.
ADV_LABELLED=$(awk -F'\t' 'NR>1 && ($4=="advisory" || $6=="advisory") {n++} END{print n+0}' .gob/manifest/enforcement.tsv)
ADV_PRINTED=$(printf '%s\n' "$FINAL" | grep -cE '^ADV')
printf '%s\n' "$FINAL" | grep -q "of those $ADV_PRINTED advisory: the matrix labels $ADV_LABELLED row(s) advisory"
check "Z1-7: the summary prints the advisory arithmetic ($ADV_PRINTED ADV lines vs $ADV_LABELLED labelled)" "$?"

# ---- UX-vi: the sign-off's red direction (locked v2 decision) ------------------------------
# The mascot is a GREEN-run line only: every red run ends on the concrete first-FAIL remedy.
# Pinned on a controlled red capture (the HANDOFF removed, so HP-01 fails) plus the green FINAL
# run; the green direction lives in t-verify-green.sh.
mv HANDOFF.md "$WORK/handoff.ux6.bak"
out=$(bash .gob/bin/goblin-verify 2>&1); UX6_RC=$?
mv "$WORK/handoff.ux6.bak" HANDOFF.md
check "UX-6a the controlled capture is red (HANDOFF gone, exit 1)" "$([ "$UX6_RC" -eq 1 ] && echo 0 || echo 1)"
printf '%s' "$out" | grep -qF 'start with the first FAIL above — its remedy line says the fix.'
check "UX-6b the red run ends on the first-FAIL remedy tail" "$?"
printf '%s' "$out" | grep -qF 'the goblin sees you'
check "UX-6c and the mascot is gone from a red run" "$([ $? -ne 0 ] && echo 0 || echo 1)"
printf '%s' "$FINAL" | grep -qF '▙ the goblin sees you. keep the gate green.'
check "UX-6d the green FINAL run carries the mascot instead" "$?"
printf '%s' "$FINAL" | grep -qF 'start with the first FAIL above'
check "UX-6e and no remedy tail on the green run" "$([ $? -ne 0 ] && echo 0 || echo 1)"

if [ "$fail" -eq 0 ]; then note "t-verify-red: PASS"; else note "t-verify-red: FAIL"; fi
exit "$fail"
