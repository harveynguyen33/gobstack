## 0.7.15 (the undefined-class lint ships as a library row, and four process lessons land in the standards)

- `manifest/library.tsv` + `bin/goblin-verify` — new OFF-by-default library row `UI-02`
  (`check_ui_02`): every class name a tracked script assigns as a literal (`class=`/`className=`,
  quoted or template-literal, the `classList` add/remove/toggle/replace arguments,
  `setAttribute('class', …)`) must match at least one selector in the tracked CSS — a name no
  selector matches renders the browser's default presentation, which a functional test cannot see.
  The probe reads comment-blanked source (the HS-03 contract: a class named only in a comment is
  not a hit), and the row's limits cell states what a text probe cannot see: concatenation and
  object/variant-map names carry no literal, an interpolated token is not a literal, a multi-line
  template literal is read a line at a time, framework class-object syntax is not parsed. No
  tracked stylesheet or script is a SKIP with the reason named (RED1/GREEN1/SKIP1 in
  `tests/t-verify-red.sh`; the row contract in `tests/t-ui02-rows.sh`, new, run by
  `tests/run-tests.sh`: fresh install GREEN with the row OFF, the direct drive, the opt-in path).
- census: the control matrix is now `163 over 67 target rows` (116 `expect_red`, 47
  `expect_green`); the library is 38 rows; the README counts and the GUIDE catalogue row follow
  the census, never lead it.
- `docs/GUIDE.md` — the verify standard (P6, `skills/goblin-verify-author/SKILL.md` step 8):
  a worker-reported gate line is UNTRUSTED evidence — the verifier's own full-suite run is the
  only evidence a gate line accepts; any commit that changes what the suite loads invalidates
  every partial green run; evidence carries an exact total and a total below the known baseline
  or any FAIL block is an automatic request for changes; the day a gate set is first adopted,
  one assertion is broken on purpose once to prove the verifier's run catches it.
- `docs/GUIDE.md` — steer protocol (§18): comments on a RUNNING card are informational only;
  ANY change of target or scope is a NEW card (or stop + new card). Upstream proposal, not
  implemented here: the kernel could inject pending comments into a running worker's next turn.
- `docs/GUIDE.md` (P9 step 5) + `templates/HANDOFF.md.tmpl` — scope fence as an optional
  HANDOFF slot: what the project declares frozen, one line per artefact with the gate that
  proves it untouched, and the rule that every later card touching a fenced artefact's
  neighbourhood repeats the fence and its gate verbatim.

## 0.7.14 (honesty fixes: a required off-row runs instead of passing silently, a foreign pack is one red not three, and --brief teaches the command)

- `bin/goblin-verify` — `required_checks`: a required id that is not in the run set (an OFF
  library row — SP-01, GT-05 — without `--enable`) is appended to the run set FOR THAT RUN ONLY,
  exactly the way `--only` appends a library row: a 7-cell line, no manifest write, `--enable`
  stays the only persistent switch. Before, the main loop (which walks the run manifest) never
  reached such a row, so a repo that named an off row "required" got a silent PASS. Now a
  required off-row that fails fails the run with the row's own measured reason (never "did not
  execute"); one that passes raises the PASS count by exactly one; removing the key restores the
  exact baseline counts (RQ6–RQ8 in `tests/t-required.sh`).
- `bin/goblin-verify` — SK-02 (reachability) and SK-04 (cannot-see) enumerate only the skills
  recorded in `.gob/installed.json` — the SHIPPED tier. A pack a user drops into `.gob/skills/`
  after install is not shipped by us; the 0.7.13 engine walked the directory in both cells, so
  one foreign file produced three reds (SK-02 "unreachable core procedure", SK-04 "missing
  cannot-see section", SK-05 "unrecorded") — one condition, three reds, two of them naming the
  wrong problem. Now a foreign pack is exactly ONE red: SK-05 "unrecorded skill". A shipped skill
  failing its hash still fails SK-02 — the scoping does not hollow the row out (FP1–FP3 in
  `tests/t-foreign-pack.sh`, new, run by `tests/run-tests.sh`).
- `bin/goblin-verify` — a `--brief` failing row's fix text is the row's check command
  (enforcement.tsv column 6, verbatim); the `if_not_why` prose (column 7) never appears in
  `--brief` and stays in `--explain` under "not covered:". Before, the brief fell back to
  column 7 whenever the row had no remedy — and the manifest has no remedy column, so the LIMIT
  prose was the NORMAL path: an agent read the thing-to-know as the thing-to-do (B7 in
  `tests/t-brief.sh`, re-proven against a failing SK-05).

## 0.7.13 (required_checks flips a listed skip to FAIL, --enable/--disable, .mcp.json default-on with host markers, a core-procedures block)

- `bin/goblin-verify` — `required_checks`: a listed row that would skip now FAILs the run with
  the required-skip verdict instead of being silently ignored, and a disabled record contradicting
  the required list is a manifest contradiction with exit 3.
- `bin/goblin-verify` — `--enable <ID>` / `--disable <ID>`: the persistent switch for library
  rows (`--disable` writes the disabled record, `--enable` removes it).
- `bin/goblin-install` — `.mcp.json` default-on with host markers: written into repos that
  already carry a host dir, recorded in the manifest, removed on uninstall only when
  hash-identical to the generated bytes (never over a user-customized file).
- `bin/goblin-init` + `templates/AGENTS.md.tmpl` — a core-procedures block: the install renders
  the core-procedures list (frontmatter name — purpose) into the gob block, the anchor SK-02's
  reachability half checks (tests/t-procedures-reachable.sh, new).
- Repairs: `--brief` row emission (a command substitution ate the newline, gluing rows onto one
  line) and the half-done version bump of the 0.7.12 series (four bin constants + package.json +
  the GUIDE stamp left at 0.7.12 while VERSION said 0.7.13 — IN-02 drift reded every fresh-install
  fixture).

## 0.7.12 (the agent-driven surface stops being a claim: a working --brief, real Claude Code and Cursor hooks, a Bash 3.2 ban traversal, and an --explain)

0.7.11 shipped hooks that ran a flag `goblin-verify` did not have, into files the hosts never
read, with the failure silenced by `|| true`. Every fix below was proven by a new test file, and
each new test file was run RED against the 0.7.11 tree before it went GREEN:

- `bin/goblin-verify` — `--brief`: the one line an agent can act on. Green:
  `goblin-verify: PASS <n> · 0 failed · <k> skipped`, exit 0. Red: a `FAIL <n> · <k> skipped`
  count line, then one `  <ID> <short title> — <fix>` line per failing row, exit 1. Could-not-run
  and broken-manifest keep 2 / 3 with a plain verdict line. No PASS payloads, no banner, no usage
  text; `--brief` with `--json` is a clear error; the default (non-brief) output is unchanged.
  Also `--explain <ID>`: id, title, `applies_when`, the exact check command, the row's own fix
  text (never invented), and the owning file; unknown ID is a clean exit-2 error; a library row
  says it is off by default and prints the line that turns it on.
- `bin/goblin-init` + `bin/goblin-lib.sh` — real hooks, right files, both ends. Claude Code:
  `SessionStart` AND `Stop` in `.claude/settings.json` (the project hook location per
  https://docs.claude.com/en/docs/claude-code/hooks — not the plugin-path `.claude/hooks.json`
  0.7.11 wrote). A red gate makes the `Stop` hook exit 2 — the vendor doc's decision-control
  mechanism — so the turn is blocked with the brief line as the reason; no `|| true` anywhere.
  Cursor: `sessionStart` + `stop` in `.cursor/hooks.json` with the required `"version": 1`
  (https://cursor.com/docs/hooks). The vendor doc's blocking statement covers permission hooks,
  so Cursor `stop` is registered but NOT claimed to gate — the conservative reading, stated in
  the emitted comment. Files are written only when `.claude/` / `.cursor/` already exists
  (detection, never creation), merged key-for-key (foreign keys, values and order survive), a
  second run changes nothing, invalid JSON is reported and skipped rather than overwritten, and
  each file is recorded in `.gob/manifest/hooks.tsv`.
- `bin/goblin-install` — `--uninstall` removes only our entries: `CREATED` files are removed
  while the recorded hash still matches, `MERGED` files keep every foreign byte and lose only the
  `.gob/bin/goblin-verify --brief` fragment (detection is quote-insensitive, so the emitted
  command always matches the fragment); the record is removed last; `--dry-run` is honored.
- `bin/goblin-bans` — the Bash 3.2 class is deleted, not patched: the `shopt -s globstar`
  traversal (E5: on Bash 3.2.57 the glob silently matched nothing and a broken setup was
  reported SKIP "not applicable") is replaced by a `find`-based match with no shell options —
  `**` still crosses directories, dotfiles included, with the same exclusions. A traversal that
  genuinely cannot run is now an ERROR row with exit 3, and that check outranks the ordinary
  FAIL exit: a broken setup is never an applicability answer, and never an ordinary red.
- `templates/AGENTS.md.tmpl` — the completion contract replaces the commit reminder: before your
  final message run `.gob/bin/goblin-verify --brief`, paste its last line verbatim (a green line
  you did not run is a false claim), fix named rows instead of silencing them, `--explain <ID>`
  when a row's ask is unclear; the exit codes 0/1/2/3 stay as the receipt.
- Tests: `tests/t-hooks.sh` (rewritten, 37 checks — exact emitted bytes, no `|| true`, Cursor
  `version: 1`, never-create vendor dirs, hooks.tsv records, idempotency, foreign-key merge
  survival, uninstall strips only ours), plus new `tests/t-brief.sh` (22 checks — green/red
  shapes and exit codes, the `--brief --json` conflict, default output unchanged) and
  `tests/t-bans-nested.sh` (9 checks — a match three directories deep is seen, no `shopt` call
  remains, an unreadable traversal exits 3 and is never "not applicable"). All three run RED on
  the 0.7.11 tree. `run-tests.sh` now runs 33 test scripts.
- Docs: README commands table carries `--brief` / `--explain`, the exit-code paragraph gains the
  brief shapes, and a new paragraph names the agent-driven surface; GUIDE gains the usage flags
  and a "The hooks surface (no MCP needed)" section. No manifest row was added or removed
  (enforcement stays 33 rows; bans BN-01/02/03/05; library PT-01).

## 0.7.11 (a baseline row, an adjudication that says what covers a decline, and a hash for skills added after install)

Three small changes, one from each measured gap:

- `manifest/categories.tsv` — a baseline row: `core-skills` / `gobstack core tier` names the 5 skills
  init always vendors plus the default enforcement rows, so the table reads "what you always have" +
  "what you may add". The header now states the rule: a `gobstack core tier` row is the baseline and
  is NOT adjudicated; every other row is optional and must be adjudicated. Vendored repos pick the
  row up on their next upgrade (the file is hash-pinned in `installed.json`).
- `bin/goblin-init` — two sentences in the brief's EXTERNAL CATEGORIES section: the `core-skills` row
  is skipped, not adjudicated; and if every optional row is declined, the record must end with a
  decision line naming what in the repo already covers the need (e.g. the core `practice` +
  `verify-author` skills cover spec-before-change) — "not applicable" is never a reason.
- `SK-05` — a skill vendored into `.gob/skills/` after install is hash-pinned in `.gob/skills.lock`
  (`<sha256>  <relative path>`, the `sha256sum -c` shape). SK-02 hashes only the paths recorded in
  `installed.json` (the 5-skill core tier), so editing a pack dropped in after install used to leave
  the run green. Missing entry = FAIL `unrecorded skill: <path>`; mismatch = FAIL
  `skill drift: <path>`; no `SKILL.md` under `.gob/skills/` at all = SKIP with the reason. New
  `tests/t-skills-lock.sh` proves the five lock-file scenarios.

## 0.7.10 (docs only: the install is a conversation, not a command you type)

No engine change. The install instructions taught the wrong thing:

- `README.md` — the one-line description said "one command puts a rule manifest … into any repo".
  It is one *brief*, answered by the agent already running in the repo. New §"Who does what"
  (you → your agent → your agent → you), and the `init` example now says the brief is written for
  the agent to read, not for you, and that stopping after it installs nothing.
- `docs/GUIDE.md` — dropped "you do not need an agent running … you can fill the proposal in by
  hand" (the opposite of how `init` is meant to be used), corrected "the one-shot path" for a
  command that installs nothing, marked `goblin-install` as checkout-only with `gob init` as the
  user surface, and removed the documented `--no-verify` flag, which does not exist in the code.
- `docs/LIMITS.md` — three "the wizard" references (v2 vocabulary) replaced with
  `gob init --write`; the README already says there is no wizard.

# Changelog

One line per released version. `goblin-install --upgrade` prints the delta between the
version recorded in a target's `.goblin/installed.json` and the source `VERSION`.

## 0.7.9 (rows + fix: an install record's own history parses, and a stale engine pair FAILs)

- **The install record is history, never command line.** A record carrying `"skills": "core"` —
  a value an earlier installer wrote and accepted — made every later `--upgrade` exit 2 before
  vendoring, freezing adopted repos on a stale engine that `goblin-verify` still reported green
  (measured: one repo sat on 0.7.2 through two upgrade sweeps at 0 failed). The installer now
  translates its own historical values before validation (`LEGACY_SKILLS_MAP`, a data table, not
  a chain of ifs) and prints the translation (`skills: recorded "core" now means the 5 core
  skills`); the record ends at the equivalent current value, and a second upgrade is a no-op
  again. An invented value the tool never wrote (`"wat"`) is still refused. IN-02 gained the
  stale-engine clause: the record's declared version must equal the running engine's, and a
  mismatch FAILs stating both versions — a half-done upgrade can no longer pass silently.
  `tests/t-install-legacy-skills.sh` holds the control (RED before the fix) and the negative
  half; the lesson is docs/LIMITS.md #78.
- **`AG-01`: an instruction file changes only with a recorded approval.** `AGENTS.md` — the file
  the gates are read from, editable by the very worker the gate polices — is now hash-pinned to
  `.gob/agents.approved` (append-only: date · sha256 · approver · one-line reason, latest row
  wins). New command `gob approve-agents "<reason>"` (`--approver` defaults to the repo's git
  `user.name`, then `$USER`), shipped in `.gob/bin/goblin-approve` and routed through the npm
  shim. `goblin-verify --only AG-01` passes when the hash matches, FAILs naming the file, both
  hashes and the fix command when it does not, and SKIPs (exit 3 under `--only AG-01` alone)
  when no record exists — an existing install never turns red by upgrading. `gob init --write`
  writes the first record, so a fresh install is green on day one; a re-run never re-approves.
  Only the hash is coverage: a record row carries no file name, so a reason naming another file
  clears nothing (the control pins it). What the row cannot see — a forged record, an unread
  diff, a record rewritten alongside the file — is docs/LIMITS.md #60.
- **A repo turns a library row on through a repo-local override.** `.gob/manifest/enforcement.local.tsv`
  (versioned with the repo) is merged into the run alongside the matrix: a row pasted there behaves
  exactly like a built-in row — PASS, FAIL with its `remedy:` line, or reported not-applicable — and
  the summary names it `enabled-locally`. The file is optional (absent = the default set, no noise).
  `gob verify --library` prints each off-by-default row's exact paste-ready line, not just its id.
  **The honesty gate:** a local row that names no check the engine can run is refused (exit 3, with a
  named remedy), never silently green — an id in neither the matrix nor the library, a
  `goblin-verify --only <ID>` marker whose builtin does not exist, a check that cannot execute, or a
  bare id with no check cell. `tests/t-extend.sh` proves the loop end to end through the real file:
  a library row off, then on and green, then red under its violation with its remedy, then refused
  when miswritten, then off again.
- **`gob init --write` leaves day one GREEN.** `installed.json` was emitted by the installer
  before init merged the proposal's block into AGENTS.md, so IN-02 read drift on the blessed
  path (`IN-02 drift: AGENTS.md recorded <body> now <merged>`) while a plain install of the same
  version was green. Init now re-pins the one record row it changed, and the row is rewritten in
  place (appending a second row emits a duplicate JSON key and the reader keeps the first).
- **An `--upgrade` never declares a gate the project did not choose, and never prints no-op over
  a change.** `gob init --write` drops the installer's default `gate_*_cmd` keys on purpose (a
  gate the config declares must be one the project picked). The installer had no matching rule,
  so the next upgrade put them back: AGENTS.md changed under a pin, AG-01 went red, and the run
  still said `no-op: N files unchanged`. The installer now keeps exactly the declared gates,
  counts a block rewrite as `updated`, and appends the AG-01 row naming itself as the actor.
  `tests/t-init-upgrade.sh` holds all of it (S1 record+day one, S2 true no-op, S3 counted +
  recorded rewrite).
- **A control that pins the current version goes vacuous on the next bump.**
  `tests/t-install-legacy-skills.sh` wrote its stale fixture with a hardcoded `0.7.8`, so bumping
  VERSION made the `sed` match nothing, left the record equal to the engine, and turned the
  guard on the stale-engine clause into a red that looked like a product defect. The fixture now
  matches any version.
- **Docs corrected to what the tree measures.** README said `v0.6.0 - stable, 34 rule rows, 23
  tests`; measured at this release: **32** on-by-default rows, **37** library rows, **30** test
  scripts. `package.json`'s `files` list shipped three paths that do not exist (`presets/`,
  `automations/`, `roles.yaml`) - removed, so the published tarball no longer names them - and
  `scripts.test` now names the one gate this repo runs (`bash tests/run-tests.sh`), so `npm test`
  is a command instead of a paragraph in the README.

## Unreleased (planned: a ~19-row default core - NOT implemented in this tree)

- **A ~19-row core, with the rest held off by default.** Designed and argued, **not built**: the
  shape is `verify` running only `IN-01..04`, `HP-01/02/03/05`, `GT-01/02/03`, `FM-01/02`,
  `SC-01`, `SK-01..04`, `BN-00` plus the `applies_when`-gated bans, with the remaining target
  rows off by default. This tree does NOT do that: `manifest/enforcement.tsv` carries all 32 rows
  and a default run executes every target-scope row a fresh install can execute (measured on a
  throwaway repo at 0.7.8: 23 passed, 5 skipped, 0 library rows touched, 37 library rows held).
  The library split itself (`enable_lib_row`, `enforcement.local.tsv`, `gob verify --library`) IS
  shipped and works - what is missing is the default set shrinking. Recorded here instead of
  leaving a shipped-sounding claim inside release notes.

## Unreleased (feat/extras-catalogue)

- **`gob extras`: the curated catalogue (the surface is seven verbs).** The catalogue
  (`extras-catalogue/catalogue.tsv`, 41 researched rows in 17 columns: 18 RECOMMEND incl.
  `impeccable`, MAYBE/SKIP carried with verdicts) is browsed (`list [category]`, `show <id>`)
  and installed (`install <id...>` — skills per the sync_platforms pattern or `.gob/extras/`,
  mcp rows as an ask-once `.mcp.json` merge, workflows into `.gob/playbooks/`). The catalogue
  is the ALLOWLIST: an unknown id or a SKIP verdict refuses; installs copy from the vendored
  `extras-catalogue/payload/` — no network, no download path.
- **`gob init` suggests extras; it never installs them.** The AGENT BRIEF carries
  `catalogue_suggestions` (matches-column rows; RECOMMEND pre-ticked, MAYBE visible and
  unticked, SKIP never) and the `discover_extras` tier: web-found candidates proposed under a
  fixed schema (`source_url`/`license`/`rationale`/`suggested_kind`), inert until the curator
  promotes them into catalogue.tsv by PR or edit. `--write` honours only the proposal's TICKED
  rows, through `gob extras install` itself — one allowlist, one code path.

## 0.7.8 (fix: a consumer that exits early makes its producer fail)

- **A match can no longer read as "no match" under `pipefail`.** Every verifier probe whose
  consumer exits at the first hit (`grep -q`, over a producer that can outwrite the pipe
  buffer) SIGPIPEs that producer — exit 141 — and `set -uo pipefail` makes "the producer died"
  and "the pattern is absent" the same exit status. Measured pair on one generated >200 KB
  stylesheet whose first line matches: `grep -qi` → rc=141 three runs of three, `grep -ci …
  >/dev/null` → rc=0; the old form failed a real 45-focus-rule stylesheet as "no :focus rule in
  the same file". Eight pipeline sites now drain (`-c` with output discarded — identical
  exit-code semantics); the sites left unchanged are the ones whose producer cannot outwrite
  the buffer (a file-argument grep, a single line, or a bounded one-line producer). The
  control: a generated first-line-match stylesheet must PASS, proven RED pre-fix and GREEN
  post-fix. docs/LIMITS.md #77.

## 0.7.7 (fix: the TODO ceiling counts only the repo's own tree)

- **The default `todo_ceiling` gate no longer counts vendored code.** The default gate command the
  installer writes had no `--exclude-dir`, so its TODO/FIXME probe walked dependency and build
  directories (`node_modules/`, `.git/`, `dist/`, `build/`, `.next/`); every repo that had installed
  its dependencies failed `GT-02` on day one on a count that was not its own code — six independent
  installs measured 1996/4273/3207/1650/921/364 TODO lines with the old default and 0/0/2/1/0/0
  once the dependency and build trees were excluded. The default command now carries
  `--exclude-dir=node_modules --exclude-dir=.git --exclude-dir=dist --exclude-dir=build --exclude-dir=.next`,
  and a new control in `tests/t-verify-red.sh` proves the gate stays green with 161 TODO lines
  under `node_modules/` at the untouched 160 ceiling (red before the fix, measured on the pre-change
  tree) while a TODO in a source file still fails it. Boundary recorded in docs/LIMITS.md #76.

## 0.7.6 (curation: a dependency floor resolves, a performance baseline is re-measured)

- **`DP-02` (library row, off by default): an override resolves, it is not just declared.** The
  `package.json` `overrides`/`resolutions` floor is certified against the tree that actually
  installs: `npm ls <pkg> --all --workspaces=false --json` must show every hit satisfying the
  floor (`sort -V`), each printed as `pkg@version (under ...)`, a resolver that cannot run is a
  FAIL of the row (never a pass), and the RED names the package, the floor, every offending
  version and the exact command that shows it. A repo opts in through
  `.gob/manifest/enforcement.local.tsv`; `goblin-verify --only DP-02` SKIPs when there is no
  `package.json` or no declared floor. What the resolver cannot see is docs/LIMITS.md #73
  (`ecosystem:node`).
- **`PF-02` (library row, off by default): a performance baseline is re-measured, not trusted.**
  `perf.cmd` is re-run in the repo root under `timeout 300`; the first integer it prints is the
  measurement and it must stay inside `perf.baseline_value` plus `perf.tolerance` (default 10,
  integer percent) — PASS prints metric, value, baseline and tolerance, RED names both numbers,
  a command that prints no number FAILs (`unknown` is never treated as fine), and an empty
  `perf.cmd` or `perf.baseline_value` SKIPs naming the missing half. A repo opts in through
  `.gob/manifest/enforcement.local.tsv`. One measurement is one sample and the tolerance is the
  row's whole honesty — docs/LIMITS.md #74.

## 0.7.5 (metadata: the repository URL, and the census that could hide)

- **`package.json` names the repo it ships from.** `repository.url` now points at
  `harveynguyen33/gobstack`; the GitHub repo was renamed from `goblin-stack`, and the old value
  only resolved through GitHub's redirect, so npm's repository link was pointing at a forwarder.
- **The spelled skip census can no longer be dodged by case.** `tests/t-doc-sync.sh` matches the
  count word case-insensitively and normalises it before the number lookup. A lowercase "nine rows
  skip" mid-sentence in the guide sat outside the pin's reach — it could have drifted to a wrong
  number with every test still green. Planting `ten rows skip` on that line now reds the control.

## 0.7.4 (rows: language, focus, and copy)

Three rows, and the engine corners they exposed.

- **`A11Y-01`: every shipped HTML document declares its language** (`script`, `target`, on by
  default). A tracked `*.html`/`*.htm` with an `<html` tag must carry a non-empty `lang` on it;
  `lang=""` fails, and `xml:lang` alone does not satisfy the rule. A file with no `<html` tag is
  counted *not a document* — never a pass — and zero tracked HTML skips with the stated reason
  instead of reporting an empty set as green. The probe reads the whole opening tag (up to 8 lines
  / 500 chars), so a prettier-formatted multi-line `<html lang="en">` passes.
- **`UI-01`: nothing hides the focus outline without replacing it** (`script`, `target`, on by
  default). A stylesheet that sets `outline: none`/`0` must carry a `:focus`, `:focus-visible` or
  `:focus-within` rule in the same file. Two text-probe corners, closed in both directions: `//`
  line comments are stripped only in the SCSS flavours, so a `url(//cdn…)` on the same line no
  longer blanks a real disable; and the matcher requires the exact property and value, so
  `$outline: none`, `--outline: none` and `outline: 0.5px solid` stop failing. `outline: none
  !important` is still a disable.
- **`CW-01`: public copy is written, not generated** (`library`, opt-in, read by a human).
  Fabricated proof, decorative status claims and sentences that restate the thing are the failure;
  clean grammar, mixed registers, dry prose and curly quotes are not evidence of a machine, and a
  secondhand quotation or an era-bound reference is left alone. The row states its own limit: no
  checker reaches copy, and grepping for em dashes or "AI words" produces false reds on prose that
  is simply correct.
- Matrix: **32 enforcement + 35 library rows, 152 checks over 63 control ids.**
- `tests/t-doc-sync.sh` now pins the spelled-out skip count in the docs to the live matrix, so the
  prose can no longer drift behind a row the way it did in the previous census.

If you maintain an existing install: A11Y-01 and UI-01 are on by default and run against
*target* repos, so a project whose HTML lacks `lang`, or whose stylesheet disables the outline,
will go red on the next `gobl verify`. That is the row working, not a regression — both rows name
the file and the line, and `docs/LIMITS.md` #71/#72 states what each probe cannot see.

## 0.7.3 (categories: the anti-slop filter is inventoried)

- **`manifest/categories.tsv` gains a fourth external pack: `anti-slop`.** MIT, v3.2.33,
  `github.com/miqdadbadjuber/anti-slop` — six `SKILL.md` packs (a 40-rule filter in three tiers
  behind a delivery gate, plus ui / copywriting / human / layoutmobile / code-comment) that catch
  the generic-output failure modes mechanical checks do not: fabricated proof, decorative status,
  comments that restate the line, uniform rhythm in copy. Its `fits_when` requires a target that
  ships a web surface or user-facing copy, so a repo with neither records `declined` with a
  reason. Data only — no executable line reads the file; the agent adjudicates the row at init and
  writes `compose-decisions.tsv`. Not vendored: a project installs the upstream skill files itself
  under the SK-01..04 lane every external pack uses, and a skipped pack stays visible as a
  decision rather than quietly missing.

## 0.7.2 (installer: a re-install keeps every line the project declared)

The carry in 0.7.1 was a LIST of seven names (`CARRY_KEYS`). Every other key the render drew
from a hardcoded literal was overwritten with the template default on a plain re-install, and
every key the render did not emit at all was silently deleted — comment lines included.
Measured on a fixture (kit 0.7.1, declare, then re-install with no flags): `ratchet.ceiling:
1105500` -> `0`; `gate_tsc_build_cmd: npx tsc --noEmit && npx vite build` -> line gone; three
`#` comment lines -> gone (same fixture against this build: all three kept, second consecutive
re-install byte-identical). Measured on `~/projects/tech-goblin/lab/diagram-studio`'s restored
AGENTS.md adopted into a fixture: `ratchet.ceiling: 1105500`, `gate_tsc_build_cmd`,
`perf.baseline_commit: 0bde816`, `perf.baseline_value: 831522`, `security.build_output:
dist/assets` and its 301-line ratchet comment block all kept through a re-install (`rc=0`);
the only change to the block is the three keys this template emits that the old block lacked,
appended at the end.

Two measured fixes round out the same carry: the `--opt-out` re-record stripped no brackets
(`${cur#[]}` is an empty glob class), so a fresh install with `--opt-out mcp` rendered the
malformed `disabled: [[mcp],mcp]` on 0.7.1 AND on this build — now the opt-out seeds from the
previous value with brackets stripped, appends its part once, dedupes and sorts: `[mcp]` stays
`[mcp]` across re-installs, `--opt-out skills` on top gives `[mcp,skills]`, and an empty set
renders `disabled: []`.

The carry is no longer a list: the previous block is read as LINES and
every line the new render did not reproduce under the same key is kept — a pair's previous
value replaces the rendered one, a pair the render does not emit is re-inserted, a comment
survives verbatim in its old relative position. Two rules sit above the merge: a flag is a
decision (`--gate`, `--archive`, `--opt-out` keep the rendered value), and a value the project
deliberately blanked stays blank. The practice pin's own contract is unchanged and sits above
the merge — an `--upgrade` never re-pins the standard by itself, even when `--practice` names a
file; `--re-pin` remains the deliberate path. Fresh installs render exactly as before. No row
changes: 26 enforcement + 32 library stays.

## 0.7.1 (installer: a re-install keeps the block's declared values)

Two fixes that landed after 0.7.0 was tagged, both about `goblin-install` erasing a value the
repo had declared. No row changes: 58 target rows, the same measured baseline.

### Fixed

- **A re-install no longer blanks a declared key.** The block is rendered from the template on every
  install and written wholesale, and the render call draws a set of keys from hardcoded literals
  (`feature_map`, `verify_doctor`, `reference_manifest`, `quarantine_root`, `source_root`, `max_dirty`,
  `bans_exempt` — `CARRY_KEYS`, the whole enumeration) — so a plain `goblin-install` (no `--upgrade`)
  erased every declared value and the gate reading it fell back to SKIP: `FM-01`/`FM-02`, `VA-01`,
  `RC-01`, `CM-03` and the `bans_exempt:` route were all rows a re-install could switch off by
  deleting their subject. The installer now carries each previous value forward through the
  round-trip reader (`g_agents_pairs`, so a value containing ": " or a raw tab survives), and the
  carry replaces the rendered line rather than appending a duplicate. A value the project blanked
  stays blank — the carry never resurrects one — and a key whose literal default is real
  (`source_root: .`, `max_dirty: 0`) re-renders that default, exactly as a fresh install does.
  `tests/t-install-feature-map-carry.sh` plants every key, re-installs twice, asserts the block is
  byte-identical, diffs a fresh install against the pre-change renderer, and carries the negative
  control (4 in -> 0 out with the carry switched off; on the previous engine the same plants measure
  0/6 and 4 in -> 1 out).

## 0.7.0 (curation: framework-agnostic)

Rows removed is a breaking change: a repo upgrading from 0.6.x loses six rows (see Removed) and
four rows stop passing vacuously (see Fixed). Measured default green after this change:
`19 passed, 0 failed, 0 advisory, 7 skipped` on a fresh install of every shape (Godot, Python,
docs-only) — was `20 passed, 0 failed, 0 advisory, 11 skipped`.

### Removed

- **`BN-06`..`BN-09` (Electron renderer isolation).** The four bans state Electron mechanics
  (`nodeIntegration`, `contextIsolation`+`sandbox`, `webPreferences`, `sendSync`+`@electron/remote`)
  that no repo in the fleet has. They were gated on a `dep:electron` predicate so other shapes
  skipped them, but the statement itself is framework-bound; the rule text moves to the audit doc
  for the project that needs it. Their `bans.tsv` rows went with them (`BN-00` recount: 4 bans).
- **`HV-02` (browser bounding box guard).** A `getBoundingClientRect` probe run through a Node
  child process — the web-automation surface of one project. On every other shape it graded the
  kit's own `checks/*.mjs` scaffold and passed by measuring nothing.
- **`SC-09` (auth consistency across sibling routes).** "Sibling routes" is web routing; the row
  was advisory prose with no check at all.

### Fixed

- **`SC-03` no longer passes without inspecting.** Zero JS-family source files and no declared
  build output used to print `PASS  0 client-visible secret-shaped name(s); no build output to
  scan for clause 2`; it now SKIPs with that reason. PASS requires at least one examined artifact.
- **`SC-04` no longer passes without inspecting.** Zero cookie writes examined now SKIPs
  (`no cookie write found in N examined file(s)`) instead of `PASS  0 cookie write(s) checked`;
  a non-JS repo's `set_cookie` is a named skip, not a green.
- **`SC-05` no longer passes on an undeclared or unmatched route surface.** Undeclared
  `security.write_routes` now SKIPs (`there is no route surface to check`); a declared surface
  matching zero handlers now SKIPs naming the declaration and the 0 matches, instead of
  `PASS  0 write handler(s), 0 waived`.
- **`HS-02` counts what it actually replayed.** Zero replayed harnesses now SKIPs
  (`no harness in <dir> matched the replay set`) instead of `PASS  every harness was RED at <sha>`;
  the PASS names the count, the commit and the extension set, and files outside the replay set
  are listed as `not replayed:` rather than silently ungraded.
- **`HV-01` no longer false-REDs a non-JS harness file.** A harness directory whose only files are
  not JS-family now SKIPs (`the text probe reads import/require syntax it cannot see in other
  languages`) instead of accusing the file.
- **Nine rows now name their ecosystem and prove their skip.** `BN-01`/`BN-02`/`BN-03`/`BN-05`,
  `HV-01`, `SC-02`, `SC-06`, `RC-02`, `RC-04` carry an `ecosystem:` token in the artifact cell,
  and a fixture of another shape must get SKIP(3) with a reason — never a PASS graded on nothing
  (controls in tests/t-verify-red.sh).

Method, class counts and the empirical baseline: docs/AUDIT-2026-11-25-framework-agnostic.md.

## 0.6.1

A crash fix in the front door. `gob init --write` with a flag and no value hung forever, printing nothing: the
flag loop called `shift 2` when only one argument remained, which fails silently under `set -uo pipefail`, so the
argument was never consumed and the loop spun. The same shape hit every value flag, not just `--write`.

Now a value flag with no value, an unknown option, and a proposal path that does not exist all print one line
naming the problem and `usage: gob init --write <proposal-path>`, then exit 2 — nothing is installed. The
documented path is unchanged: `gob init --write <proposal>` still installs (22 files on a bare repo) and the
verifier then reports green.

## 0.6.0

The first stable release of the v3 core: one `gob` verb set, an enforcement matrix that grows by data rather than by
code, a bash engine with no runtime dependencies, the npm shim that makes `npx @techgoblin/gobstack` work, and the
MCP surface an agent calls instead of a human running commands. Breaking against v2 by design (rows, docs and
playbooks were cut, not renamed).

This release adds the three rows curated from one shipped project: `HV-02`, `HP-06` and `HV-01` — an instrument
that must prove itself before it accuses the product, a handoff where `cancelled` is not a shape of `pending`, and
a check whose input is the input the user actually gets. Each is a text probe with its blind spot written into
`docs/LIMITS.md` (#57–#59), each is covered by `tests/t-hvhp-rows.sh` (red on demand, green when removed), and
`docs/CURATION-2026-11-07-gobigrams.md` records the twelve candidates behind them and why four stayed advisory
while two were refused.

Not in this release, on purpose: `AG-01` (instruction files need a recorded approval) changes the daily loop — every
`AGENTS.md` edit becomes red until re-approved — so it ships with its own command in 0.6.1; and the release family
`RL-01`/`VR-01` waits for a project that ships several artifacts, because its config surface must be designed against
that shape rather than against the single-artifact project it was mined from.

## 0.6.0-beta.2

The three curation rows from one project, and the sentence one of them had to lose after the drill.

- **Three rows adopted from one project's curation — an instrument, a queue, an input.** `HV-02` (a number taken
  from a live surface carries its guard: a bounding box is asserted inside the capture viewport, a number parsed
  from a Node child-process result is asserted finite), `HP-06` (every handoff next step is owned with a date, done
  with evidence, or cancelled with the decision — `open` is not a shape) and `HV-01` (a check that asserts a
  user-visible outcome builds its input through the producer the user's input comes through). All three are text
  probes of the `BN-01` class and each states in its why-cell and in `docs/LIMITS.md` what it cannot see.
  `tests/t-hvhp-rows.sh` plants one violation per row in a throwaway repo and requires red-then-green for each;
  the per-clause escapes (`guarded:`, `produced_by:`) are controlled in `t-verify-red.sh`. Adopted from
  `docs/CURATION-2026-11-07-gobigrams.md` §2 C1–C3.

## 0.6.0-beta.1

The v3 release: the goblin-stack rewrite merged to main (ce203953) — one verify command,
an enforcement matrix and LIMITS, bash engine, npm shim, skills library, feature map,
extras catalogue and license gate.

## 0.6.0-alpha.4

The v2 QA-fixes wave. Ten issues found against the v2 surface, all resolved: the extras
payload-aware pre-tick and a pre-flight validation so a partial install cannot happen; the
GUIDE's own `Version:` stamp caught up with the tree; v2 command names in every user-facing
string; neutral machine-defaults; `map --write` accepting the brief's own state and the
README-as-feature stem fix; the MCP `gob_verify` tool honouring its target and echoing the
verified path; and a gawk-5.2 fatal in the remedy word-fold.

## 0.6.0-alpha.3

The license gate for the curated extras catalogue. Every `catalogue.tsv` row carries a
`license_status` (`verified` / `pending` / `proprietary-confirmed-ok`) and install REFUSES any
row whose status is not `verified` - a data-driven gate that flips with a column edit, not a
code change. Two rows (vercel / anthropics) are held LICENSE-PENDING by decision.

## 0.6.0-alpha.2

The v2 breaking release: rules-first. The rules a repo is judged by move from a config file the
installer generated into the file a new session already reads, the folder the engine is vendored
into gets a name that cannot collide with the global one, and every command a reader could not
reach is cut from the surface rather than shipped half-wired. Nothing here is additive — a repo
on 0.5.x does not silently keep working through this version; run `gob init` again in the repo.

- **`goblin.yaml` is gone. AGENTS.md frontmatter is the single source of truth.** The gates, the
  bans enablement and the model mapping all read the frontmatter block of the root `AGENTS.md`
  (flat `gate_<name>_cmd:` keys beside the prose a teammate reads anyway). There is no second
  config file to drift out of sync with the prose, and the file a new session reads first is the
  file the rules live in. `gob init` prints the agent brief plus a proposal schema and the agent
  fills the frontmatter; `--write` installs the validated result.
- **`.goblin/` is renamed `.gob/`.** The vendored engine payload (`.gob/bin/`,
  `.gob/manifest/`, `.gob/installed.json`) sits one level deep under a short name, and the
  global `~/.goblin` tree no longer shares a prefix with it.
- **The CI lane is cut.** No shipped workflow file, no CI toggle in the config — the gate hook
  and `gob verify` are the enforcement paths.
- **The surface is six verbs: `init`, `map`, `verify`, `bans`, `mcp`, `uninstall`.** The dispatcher
  refuses everything else with exit 2 — `doctor`, `audit`, `upgrade`, `emit`, `sync` and
  `install` are unwired (their code is deleted or unreachable; see `docs/LIMITS.md` #54 for the
  engine-dir decision the upgrade command used to serve). `gob init` replaces `gob install`
  entirely.
- **npx-first, no global install.** The documented entry is
  `npx @techgoblin/gobstack init`; `uninstall` is the npm one-liner. Nothing asks for `-g`.
- **Remedy per FAIL.** A `FAIL` row prints its one-line `remedy:` at the point of failure and
  again under the summary payload, so a red run says what to do next without a docs trip. The
  mascot sign-off is a GREEN-run line only: a red run ends on
  `start with the first FAIL above — its remedy line says the fix.` — the verdict IS the FAIL
  list, and mascot noise on the run's one actionable moment is noise.
- **Framed for the new teammate.** The docs lead with what a person joining the repo reads
  first (`AGENTS.md`, `HANDOFF.md`), not with the toolchain that maintains them.

`VERSION`, `package.json` and all six `GOBLIN_*_VERSION` constants in `bin/` are this version.
No id, verdict or matrix cell moved in this release; the counts the docs quote are the ones
measured on this tree.

## 0.4.4

The five findings an independent verification of 0.4.3 left open (AB3). The blocker is the species
this campaign keeps meeting: a false statement about the artifact's own enforcement, written into the
guide **while** the wave that fixed five of the same kind was landing. No row was added, moved or
re-labelled — `advisory` stays at **10 of 10**, and `manifest/enforcement.tsv` and
`tests/t-verify-red.sh` are untouched, so the census cannot drift.

- **`docs/GUIDE.md` §8's rule sentence was false (AB3-1, the BLOCKER).** It said `IN-02` "hashes
  **every file the installer wrote**". Measured on a fresh class-A install: the installer writes
  **50** files and the row's `files` map covers **40** — ten sit outside it, including
  `.goblin/goblin.yaml`, the file §5 step 3 tells the reader to edit. Editing all ten at once still
  printed `PASS IN-02 40 installed files hashed` rc 0, so a reader who followed §5 and then §8 would
  watch REPLAY "confirm" a check that never moved. The sentence now names the 40, the 8 it `owns` and
  `.goblin/installed.json`, and points the exercise at `.goblin/bans/README.md`.
  `tests/t-doc-guide.sh` asserts the count the guide quotes equals the `files`-map length of the
  install it made, and that the universal is gone — both RED at `58a6fe6`.
- **The 9/10 in `docs/GUIDE.md` §11 was unversioned.** It presented a previous revision's score as
  "the current status" in a file stamped `0.4.3`, so the next pass made it false in silence. The
  sentence now carries the revision it was measured at (`0.4.2`, where AC1 measured 9.0), and
  `t-doc-guide.sh` reads it — RED at `58a6fe6`.
- **Two more live copies of the stale 9-of-10 advisory arithmetic.** `docs/GUARDRAILS.md`'s third
  design constraint carried the count with no dating at all; `docs/LIMITS.md` #26 said `SK-03`
  "reports that arithmetic **on every run** (`advisory 9 of ceiling 10 (1 free slot)`)" while the run
  prints `advisory 10 of ceiling 10 (0 free slots: the next advisory row FAILs)`. Both now state the
  measured value and date the correction, and `tests/t-doc-sync.sh` reads the two LIVE copies — RED at
  `58a6fe6` — while the dated history (the CHANGELOG entries, `docs/ENFORCEMENT.md`'s chronology,
  `t-verify-red.sh`'s pre-change note) keeps its own tense and is not read.
- **`CHANGELOG.md`'s 0.4.0 census is annotated, not rewritten.** It claimed "**105** controls and
  **19** `expect_green` — **124**", a figure that matched no tree even when it was written: 0.4.0's
  own tree (`63d62d2`) measures **112** + **22** = **134**, and the tree at 0.4.3 measures **121** +
  **28** = **149**. The released numbers stand and carry a dated correction beside them.
- **`VERSION` is `0.4.4`** — `VERSION`, the five `bin/` version constants and this entry agree. No
  logic changed in `bin/`, and no id, verdict or matrix cell moved.

## 0.4.3

Five defects an independent verification of 0.4.2 measured, and all five are the same species: a
sentence in a reader-facing artifact that a measurement contradicts. Four are prose, one is a row
that stayed GREEN under its own violation. No row was added, moved or re-labelled — `advisory` stays
at **10 of 10**.

- **`docs/GUIDE.md`'s only hands-on REPLAY exercise was false as written (D1, the BLOCKER).** §7 and
  the appendix both told the reader `git stash && .goblin/bin/goblin-verify --only GT-02 # expect
  FAIL`, and `GT-02` runs the gates the config declares (`commit`, `todo_ceiling`), whose exit status
  a stash cannot change: measured on the shipped class-A configuration, `PASS` rc 0 before, during
  and after — the guide taught the lesson backwards. The exercise REPLAYs `IN-02` now, the row that
  hashes the files the installer wrote: break one, watch the row go `FAIL` rc 1, put the file back,
  watch it go `PASS` rc 0. The restore is path-limited (`git stash push -- <path>`) so it cannot
  swallow the uncommitted `.goblin/goblin.yaml` edit step 3 leaves behind, and both copies carry the
  same block between sentinels.
- **`docs/GUIDE.md` had no control at all, which is how four false sentences survived in it (D1's
  cause).** `grep -rn GUIDE tests/*.sh` was **0** hits before this release. `tests/t-doc-guide.sh`
  now extracts the guide's own exercise and RUNS it — every `goblin-verify` line must do what its
  `# expect PASS|FAIL` annotation promises, verdict and exit code — and re-measures the guide's own
  numbers on a fresh class-A install (`created 49` against **50** files on disk; the day-one and
  green-path summary lines). RED on `d5424be`.
- **`GT-03` was GREEN under its own violation (D2).** Its freshness clause compared the gate line
  with `$(git rev-parse --git-dir)/HEAD`, and `.git/HEAD` is rewritten by **branch operations, never
  by a commit**: measured, its mtime was unchanged across a real commit and `--only GT-03` stayed
  `PASS` rc 0 while the round had moved on. The clause reads HEAD's **reflog** (`.git/logs/HEAD`) now,
  which a commit rewrites in an attached *and* a detached worktree and whatever the refs' packing
  state; the row's `—` why-cell became the two limits that remain (a disabled reflog passes
  vacuously, and any HEAD movement counts as staleness). `tests/t-gt03-freshness.sh` controls it in
  both directions: RED on `d5424be`.
- **"The four rows that do not skip" is two (D3).** `README.md` and `docs/CONTRACTS.md` both said
  four. Measured on the class-A run the paragraph describes: `PG-05` and `PG-06` PASS, and the four
  electron bans named in the same breath (`BN-06`..`BN-09`) **SKIP**. Both copies say **two** now and
  name them, and `docs/ADOPTION.md` and the shipped `skills/goblin-bootstrap/SKILL.md` no longer give
  the bans' reason as "no `src/`" when five of those eight rows skip as *not enabled in `bans:`*.
- **"`created 49` means it wrote 49 files" was one file short (D4).** The installer writes **50**
  files into an empty repo: the 49 it counts (40 `files` + 8 `owned` + `.gitignore`) plus
  `.goblin/installed.json`, the record it keeps for itself, which it writes and does not count. The
  guide says exactly that now. The counter is unchanged — moving it would have moved every derived
  number in every document that quotes a `created N` line.
- **"It adds no network calls" was unscoped, and false (D5).** Every other copy of that claim is
  scoped — `docs/GUARDRAILS.md` says "No network at **verify time**", README and `docs/CONTRACTS.md`
  put it under "**Dependencies**", and `bin/goblin-audit`'s own header calls itself "the ONE command
  in the toolchain that touches the network" — as does the guide itself in §8 and §11. §1, the first
  sentence a new reader meets, now says `no network call at verify time`.
- **`VERSION` is `0.4.3`** — `VERSION`, the five `bin/` version constants and this entry agree. The
  seven dated `0.4.2` statements (this file's own 0.4.2 entry, `docs/LIMITS.md`'s AA1 note,
  `docs/ENFORCEMENT.md`'s and `manifest/enforcement.tsv`'s SC-08 cells, and
  `tests/t-verify-red.sh`'s two "measured at …" notes) describe a past revision and keep their
  version.

## 0.4.2

- **`SC-08` no longer passes vacuously on a minified lockfile (Z2-2).** `check_sc_08` read
  `package-lock.json` with a line-anchored awk, so a **minified** (one-line) lockfile matched
  nothing and the row printed `0 install hook(s), 0 allowlisted` — **exit 0, a PASS** where the
  pnpm/yarn branch's SKIP is the honest shape. Measured on one tree: the same unlisted hook is
  `FAIL` rc 1 pretty-printed and was `PASS` rc 0 on one line. The text is normalised into the
  pretty shape before the reader sees it (a text transform — no npm, no jq, no parser) and the
  anchor accepts `": {` and `":{`; two controls hold it, and the FAIL half is RED against the
  0.4.1 verifier.
- **`HS-02` shell-quotes the harness file name it substitutes (Z2-3).** Z1-4 made the row run the
  DECLARED command instead of `node "$f"`, which put a file name from the harness dir into the
  command text `bash -c` parses — the same surface class as the G8-1 injection. Measured with a
  file named `z2;true;#.mjs`: unquoted, two commands ran and the trailing `true` decided the exit
  code (rc 1, "was GREEN on the pre-change tree"); quoted with `printf %q`, `node` receives one
  argument. The control carries that name.
- **Y1 §7's items 1, 2 and 6 have their direct controls, so the census moves (AA1).** The layer
  probe's `bans_exempt:` path, the engine→probe `GOBLIN_BANS_ID`/`GOBLIN_BANS_EXEMPT` contract,
  and the prefix's segment alignment (including the trailing-slash case) each have one now;
  `grep -c GOBLIN_BANS_EXEMPT tests/` was **0** before, and the five W5-1/W5-2 controls all drive
  `grep-ban.sh`, never `layer-check.sh`. The census is therefore **18 listed · 2 fixed · 2 closed ·
  3 controlled · 11 recorded**: three mechanisms left `LIMITS.md` #41's recorded set, which is the
  only direction that frees headroom, and no advisory row was spent — **10 of 10**.
- **`tests/t-verify-red.sh`'s census is re-counted, not carried: 121 `expect_red` + 28
  `expect_green` = 149 calls**, 78 distinct ids, 0 phantom, 0 uncovered. Its W5-1/W5-2 comment no
  longer says that all five of those controls are RED on the pre-fix tree — two of the five are
  (Z2-4). Measured on 7fec08f: the two `expect_green` halves fail there (the escape did nothing),
  the three `expect_red` halves report ok; all five name a row that is RED there.
- **`VERSION` is `0.4.2`** — `VERSION`, the five `bin/` version constants and this entry agree.

## 0.4.1

- **Y1's remaining defects, landed (Z1).** Eight MINOR/STYLE findings from an independent verification
  of 0.4.0, plus the carried W5 items that survived X1. The load-bearing one is `{{GATE2}}`, which
  leaked an unsubstituted token into **all six classes'** installed `.goblin/goblin.yaml` for two
  waves while `grep -rl '{{GATE2}}' tests docs manifest bin` was **0 files**: nothing rendered it and
  nothing saw it. It is deleted, and it now has the control that would have caught it —
  `tests/t-render-tokens.sh` renders all six classes and scans every installed file for a `{{…}}`
  token (RED on the pre-fix template: 6 leaks, 1 per class).
- **`replay.cmd` now runs.** `presets/*.yaml` declared `replay_cmd: node checks/{name}.mjs` and `HS-02`
  read it only to assert it was non-empty, then ran `node <file>` itself — so the declared command and
  its `{name}` placeholder were decorative and `replay.cmd: false` changed no verdict. The row
  executes the declared command with `{name}` substituted; measured, `false` now FAILs and the PASS
  line names the command it ran.
- **Also fixed:** `IN-03` now enforces the `enforced_by` enum it documented as closed (a `bogus` cell
  changed nothing before); `FM-02` refuses an entry path that resolves only to a file git does not
  track (the freshness clause used to skip silently); `SC-03` prints a hit count instead of the
  character count of the matching line (W5-11, a half-done fix); the summary prints the advisory
  arithmetic, so `advisory 10 of ceiling 10` beside 11 `ADV` lines is explained on screen (Z1-7);
  `--practice <path>` that does not resolve is now reported instead of silently dropped (W5-3);
  `CHANGELOG.md`'s own ban-lane claim is corrected to its measurement (two of five RED pre-fix, three
  pinning behaviour that was never broken, which is what X1 §5 reports); `docs/ENFORCEMENT.md` cites
  the right `LIMITS` entry; `tests/run-tests.sh`'s header counts five source rows, not four.
- **`docs/LIMITS.md` #41** records Y1 §7's census, and the arithmetic is stated separably so a
  reader can check it: Y1 listed **18** documented mechanisms with no control of their own; this
  wave **fixed** two (the unrendered token, `replay.cmd` — items 17 and 18, which by definition
  now HAVE controls and so sit **outside** the "carry no control" set), **closed** two more (the
  ban engine's `exit 2` paths and `--list` — items 4 and 5, three assertions in
  `tests/t-verify-red.sh`), and **recorded the remaining 14** with their reason. **18 listed ·
  2 fixed · 2 closed · 14 recorded.** (This sentence said *sixteen* and counted the two fixed
  mechanisms inside the no-control set, so `2 + 2 + 14` could not be reconciled from it —
  Z2-1; the corrected counts are the ones that add up.) W5-10's exemption (`docs/` is never
  installed) is stated there too. No advisory row was added: **10 of 10**, unchanged.
- **`VERSION` is `0.4.1`** — `VERSION`, the five `bin/` version constants and this entry agree.

## 0.4.0

- **W5's regression is closed: the ban lane's two documented escapes now work (X1).** `bans_exempt:`
  was a **permanent RED** after W1's V3-2 fix — the engine filtered the probe's stdout *after* the
  probe had already chosen its exit code, so the filter was decorative and a violation inside an
  exempted path had no remedy (measured `rc 0` at `72490f0` → `rc 1` at `7fec08f`, and
  `grep -rn bans_exempt tests/` was **0 hits**, which is why nothing caught it). The engine now
  exports `GOBLIN_BANS_ID` and `GOBLIN_BANS_EXEMPT` and the shipped probes filter the **file list
  before judging**; the manifest's `escape` column is now true — `// BAN-OK(<id>): <reason>` on the
  offending line clears that line, and a non-empty reason is required. Five controls, both
  directions — **two of the five RED on the pre-fix tree; the other three pin behaviour that was
  never broken** (Y1 measured the ban-lane half at 2, which is what X1 §5 itself reports);
  the residual (a project's own `detect` that ignores the
  variables keeps the old, closed failure) is `docs/LIMITS.md` #36.
- **W5's four half-instrumentations: closed where closable, recorded where not (X1).** `FM-02` no
  longer resolves a token that occurs only in the harness — `.goblin/`, `.hermes/`, the declared
  `harness_dir` and the map's own directory are skipped, so a stub map that echoes the template
  FAILs (W5-4, `docs/LIMITS.md` #37). `MD-02` now resolves the **judge** lane and compares its model
  with the code lane's, instead of leaving the judge distinct by profile name only; it stays
  advisory, and the measured state is recorded (#38 — on this box the live mapping names **no
  `judge:` profile at all**, so the judge lane reads unresolved, while every profile it does name
  resolves to one model: map a judge and it is the author's family). `LP-02`
  requires a close-and-reopen to archive the predicate **and** the pin it was closed under and to
  name the archived digest on a `previous:` line, so a silent relaxation FAILs while a real re-scope
  costs one line (#39 — whether the new bar is *weaker* is not decidable from a digest). And
  `PG-06`'s why-cell now says plainly that the CI lane's enforcement is the **target repo's**, not
  goblin-stack's (#34), rather than reading as enforcement.
- **The control census is counted, not carried.** `tests/t-verify-red.sh` now carries **112**
  `expect_red` and **22** `expect_green` — **134** call sites over all 78 target rows, 78 distinct
  ids, 0 uncovered, 0 phantom (W5-9 measured the header sentence one count behind at 105+19).
- **`VERSION` is `0.4.0`.** It read `0.3.0` at `7fec08f` while the board and four build passes
  called the wave v0.4 — this section is the entry the wave lacked, and the artifact no longer
  calls itself a version its own build passes did not.

The wave proper (W1–W4) built on **0.3.0**'s ban list and added:

- **V3's four 9/10 blockers closed (W1).** `GT-01` FAILs when a declared gate carries no `cmd:` —
  deleted, blanked or re-indented — instead of silently counting the survivors (G8-3, the third
  condition of G8's own 9/10 sentence); the ban engine and the `bans:` switch are named in the
  installed `AGENTS.md`, so a ban is discoverable while the code is written and not only in the
  post-mortem (V3-1); `bin/goblin-bans` reads a detect's exit 1 as VIOLATED even when stdout is
  empty, so the code matches the exit contract it documents instead of failing open (V3-2); and
  `PF-01` FAILs when `ratchet.ceiling` and `perf.baseline_value` disagree, so a hand-raised
  ceiling no longer passes while printing the contradiction (G8-6b). The verifier's "cannot see"
  footer now names the ban lane's own blind spots (V3-8), and `docs/ROLES.md`'s "exactly two
  scripts" is corrected to the four an install actually writes (V3-6).
- **The feature map, the P6↔P12 wiring, and the skills evidence (G1, W2).**
  `skills/goblin-feature-map/SKILL.md` is the map's contract — the README index, the four-H2 entry
  contract, the rot table, the upkeep pass — and three **declared** config keys drive it:
  `feature_map:` (the map's README; **empty means both FM rows SKIP with that reason**, so a fresh
  install is not born RED), `source_root:` and `verify_doctor:`. Three new rows: `FM-01` (every
  feature file indexed and linked, `feature:` equal to the filename stem, at least one
  `entry_paths:`, the four H2s in order), `FM-02` (every declared entry path still resolves under
  `source_root:` and none changed after its `verified:` date — a tripwire, never a proof) and
  `VA-01` (the declared doctor exits 0, the executable half of P6's "never executed is a draft").
  `P6` gains step 5 (seed the map) and step 6 (hand the generated skill to `P12`: `verified:` does
  not advance until an eval record exists); `P12` gains the record format (`evals/<slug>/`), the
  eleven-token ban, the cheap-checks-first ladder, the merge rule and the pass condition. The eval
  **runner is not shipped** and no row reads a lane (`docs/LIMITS.md` #31). `docs/LIMITS.md` #15 is
  corrected: the controlled evidence now exists — SkillsBench 1.1 measures curated Skills at
  **+16.6 points (33.9% → 50.5%, 18 model–harness configurations, 87 tasks)**, and its
  **self-generated condition put all three tested configurations BELOW their no-Skills baseline**
  (`docs/RISKS.md` K15) — a warning about this repo's own agent-authored output, not someone
  else's.
- **The judge role and the loop contract (G2, W3).** `role-judge` in `roles.yaml` — a capability,
  never a model — plus `skills/goblin-judge` (what a judge is, and what it must refuse) and
  `skills/goblin-loop` (the record it leaves). `docs/LOOP.md` is the contract **and** the measured
  reading of Hermes's own `goal_mode`: the judge is called as `judge_goal(goal_text,
  last_response)`, with **no contract, no subgoals and no quality gates**
  (`hermes_cli/goals.py:1660`); it sees the card's goal (2000 chars) and the worker's own most
  recent response (4000) (`:38`, `:901-905`); and the loop has **no progress detector at all** —
  its whole state is `last_response`, `turns_used`, `nudged_to_finalize` (`:1634-1636`). Eight new
  rows. `JG-01`: a `done` verdict may only cite a **handle the repo can resolve** (`sha:` a commit
  in `git rev-list --all`, `file:` a path under the root, `sha256:` a file under `.goblin/loop/`) —
  a `cmd:` token resolves **nothing**, because the command's output is not in the record.
  `JG-02`: the declared judge lane must be **disjoint** from the author's — a FAIL, not a report;
  an unresolved lane is an `ADV` with a one-line remedy, because a repo cannot choose the fleet's
  routing. `JG-03`: a judge lane with no non-`done` verdict is escalated — **counted, never gated**,
  and the advisory slot W2 left free for G2. `LP-01`..`LP-05`: one predicate command, run and
  recorded (`exit=<n> ts=<ISO8601>`) **before iteration 1**; pinned by digest and never relaxed;
  a budget under the new `loop_max_turns_ceiling` (default **20** — the engine's own
  `DEFAULT_MAX_TURNS`, so the two numbers agree); no three consecutive rows on one evidence
  pointer without reaching `predicate:green`; and a `.goblin/loop/stuck.md` naming the predicate
  when the loop ends red. `templates/loop/` ships a copy-ready predicate and record header, and
  **nothing installs them**: a fresh install must not be born with a loop record. `P10`'s role is
  now `code + judge`, `P7` gains the S3+ foreman (`role-judge`, one decision from N lane verdicts),
  and `docs/INTEGRATION.md`'s claim that the auxiliary judge "is the predicate re-check" is
  corrected in place with the measured calls. `docs/LIMITS.md` #32 and #33 and `docs/RISKS.md` K17
  record what the lane cannot see.
- **The CI lane and the desktop-shell class (G6, W4).** `PG-05` is **re-declared**, not patched: it
  counted "every step is guarded", which passed the shape G8 measured — a single **job-level**
  `if:`, a job with no step, and one *unguarded* step deciding whether the guarded gate step runs —
  all of which reach the end of the job without running the gate while the required check reports
  Success. It now FAILs all four. **`PG-06` is new**: the gate CI runs must be the gate the project
  declares, read from the same `g_yaml_gates` reader `GT-01` uses so a gate cannot vanish from the
  comparison in silence; a workflow satisfies it by running the verifier with no `--only`, or by
  running every declared gate command verbatim, with comments blanked first. A `ci-gate` **part**
  joins `manifest/classes.tsv` (`R` for A/F, `O` for C/E, `-` for B/D) and the installer renders
  `templates/ci/goblin-gate.yml.tmpl` into `.github/workflows/goblin-gate.yml` — one job, no `if:`
  anywhere, one step that runs the repo's own gate set. `CL-01`'s artifact for the part is that
  exact path, never the `.github/` directory, so a repo that forbids `ci-gate` may still carry CI of
  its own. `bin/goblin-install --uninstall` now walks **every** ancestor directory, because that
  workflow empties two levels. **Class F (desktop shell)** is the new preset: five electron bans
  (`BN-06` `nodeIntegration: true`, `BN-07` context isolation/sandbox off, `BN-08` the dangerous
  `webPreferences`, `BN-09` synchronous IPC / `@electron/remote`) and the FPS number as a **host
  gate** — the instrument needs Playwright or Electron plus a display, which no shipped rule may
  depend on, so the ratchet carries the hermetic `app_bundle_bytes` instead. **A stated deviation
  from G6 §B.3**, recorded in `docs/LIMITS.md` #35; a `ratchet.cmd` that cannot run would make a
  fresh install born RED. `docs/CI.md` is the new contract: what makes a workflow a gate (required
  check, no admin bypass, a push identity that is not the sole admin, never conditional), why frame
  time is the wrong metric (measured p50 flat at 16.70 ms while the main thread went 1.8 % → 54.5 %
  busy), and what is deliberately not mechanised. `docs/LIMITS.md` #13 and #34, `docs/RISKS.md` K7
  and the new K18, `docs/DESIGN.md`'s "no CI workflow" invariant (amended as an architecture change)
  and the verifier's "cannot see" footer all carry it.
- `manifest/enforcement.tsv` is **83 rules** (78 target, 5 source); the advisory count is **10 of
  ceiling 10 — full**, unchanged (both new rows are real commands, so no slot was spent);
  `tests/t-verify-red.sh` carries **105** controls and **19** `expect_green` — **124** over all 78
  target rows, 0 uncovered and 0 phantom. (Superseded 2026-09-25: this line read 78 rules / 73
  target / 93 controls / 14 green before W4's five rows landed. **Corrected 2026-09-25 (AB3):** the
  census above was wrong when it was written — 0.4.0's own tree (`63d62d2`) carries **112**
  `expect_red` + **22** `expect_green` = **134**, not 105 + 19 = 124, and the tree at 0.4.3 measures
  **121** + **28** = **149**. The released numbers stand as written; this is their correction.)
- A fresh class-A install verifies **`43 passed, 0 failed, 11 advisory, 24 skipped`**, exit 0
  (twenty-four rows skip with a reason: `HS-02`, `AU-02`, `AU-03`, `SC-06`, `SC-07`, `SC-08`,
  `PF-01`, `BN-01`/`BN-02`/`BN-03`/`BN-05` plus `BN-06`..`BN-09` on a repo with no `src/`,
  `FM-01`/`FM-02`/`VA-01` with no map
  and no doctor declared, and `JG-01` + `LP-01`..`LP-05` with no `.goblin/loop/` record); `PG-05`
  and `PG-06` do **not** skip, because this class installs the workflow they read. A fresh
  class-B install (`bans: []`) verifies `37 passed, 0 failed, 10 advisory, 31 skipped`; class-C
  verifies `43 passed, 0 failed, 11 advisory, 24 skipped`; class-E (`bans: [BN-02]`) verifies
  `42 passed, 0 failed, 11 advisory, 25 skipped`; the new **class-F** verifies
  `43 passed, 0 failed, 11 advisory, 24 skipped`; class-A with `--skills no` verifies
  `39 passed, 0 failed, 11 advisory, 28 skipped`. All measured on fresh installs, committed with no
  hand edit. (Superseded 2026-09-25: these lines read 42/0/9/14, 37/0/8/20, 42/0/9/14, 41/0/9/15
  and 38/0/9/18 before G2's eight rows landed, and 42/0/11/20, 37/0/10/26, 42/0/11/20, 41/0/11/21
  and 38/0/11/24 before W4's five.)

## 0.3.0

- **The ban list (G5).** `manifest/bans.tsv`, `bin/goblin-bans` and `bans/` install as
  `.goblin/manifest/bans.tsv`, `.goblin/bin/goblin-bans` and `.goblin/bans/` — Dune rule 2 made
  a gate: **a ban without a mechanism is a wish.** Four bans ship with a real command each
  (`BN-01` no `any`, `BN-02` no `@ts-ignore`/`@ts-expect-error`, `BN-03` no `fetch` from a
  component, `BN-05` no import across a declared layer boundary), plus `BN-00` (the coherence
  row: every ban has an enforcement row, every row names a replacement, the table is not empty).
  The config gains `bans:` (which bans this project turns on — an unlisted ban SKIPs with a
  reason), `bans_exempt:` (narrow, explicit exceptions) and `layers:` (what `BN-05` reads).
  Class A and C turn on `BN-01 BN-02 BN-05`; E turns on `BN-02`.
- The ban probes are **text probes** (`grep`, no npm, no AST — `docs/CONTRACTS.md`), so G5's
  `BN-04` (the nine named unnecessary-effect patterns) is **not shipped**: it cannot be
  mechanised without a parser, and a ban that cannot go red is worse than advisory. Recorded in
  `docs/LIMITS.md` #27 rather than spent as the last advisory slot. Advisory stays **9 of 10**.
- `manifest/enforcement.tsv` is **67 rules** (62 target, 5 source); `tests/t-verify-red.sh`
  carries **68** controls over the 62 target rows.
- A fresh class-A install verifies **`42 passed, 0 failed, 9 advisory, 11 skipped`**, exit 0
  (eleven rows skip with a reason: `HS-02`, `AU-02`, `AU-03`, `SC-06`, `SC-07`, `SC-08`,
  `PF-01`, and `BN-01`/`BN-02`/`BN-03`/`BN-05` on a repo with no `src/`). A fresh class-B install
  (`bans: []`) verifies `37 passed, 0 failed, 8 advisory, 17 skipped` — the four BN rows SKIP with
  "not enabled in `bans:`"; class-C verifies `42 passed, 0 failed, 9 advisory, 11 skipped`; class-E
  (`bans: [BN-02]`) verifies `41 passed, 0 failed, 9 advisory, 12 skipped`. All measured on fresh
  installs, committed with no hand edit.

## 0.2.0

- **Automation agents (G3).** `P13 goblin-bugreporter` and `P14 goblin-drift-audit`, plus the
  producer half in `automations/` — `drift-audit.sh` (deterministic, network-free, silent when
  clean, with a kill switch and a run ceiling) and `bugreporter-intake.sh` (the intake gate: a
  missing key is a refusal card with **no assignee**, so it is structurally un-spawnable). The
  files install to `.goblin/automations/`; the fleet steps are printed by `goblin-install` and
  argued in `automations/README.md`. Six new rules: `AU-01`, `AU-02`, `AU-03`, `AU-04`,
  `SK-04` ("every shipped skill says what it cannot see") and the source row `PR-05`
  (`tests/t-automation-silent.sh` — the mutation is the control). Advisory was **8 of 10** after
  G3 and is **9 of 10** once `SC-09` lands with G4.
- **Guard rails (G4).** `SC-01`..`SC-09` and `PF-01`: secrets and the config surface, input
  boundaries and dependencies, and the performance lane. The perf budget stays `GT-04`/`GT-05`
  (no second mechanism): the class-A preset's metric is now `client_js_bytes` and the TODO count
  moved into a `todo_ceiling` gate. `bin/goblin-audit` installs to `.goblin/bin/` and is the ONE
  tool allowed to touch the network - run deliberately, it writes the record `SC-07` reads
  offline, and it refuses (exit 5) to write an empty record rather than let "nothing parsed" read
  as "clean". A class declares its security surface and perf baseline in `security:` / `perf:`;
  the guard rails are argued in `docs/GUARDRAILS.md`, and `tests/t-audit.sh` exercises the whole
  producer offline against a canned npm-audit report.
- `manifest/enforcement.tsv` is **62 rules** (57 target, 5 source); playbooks are **14**;
  `tests/t-verify-red.sh` carries **60** controls over the 57 target rows.
- A fresh class-A install verifies **`41 passed, 0 failed, 9 advisory, 7 skipped`**, exit 0
  (seven rows skip with a reason: `HS-02`, `AU-02`, `AU-03`, `SC-06`, `SC-07`, `SC-08`,
  `PF-01`); a fresh class-E install verifies `40 passed, 0 failed, 9 advisory, 8 skipped`.
  Advisory is **9 of ceiling 10**.

## 0.1.0

- First version. Ships `bin/goblin-install`, `bin/goblin-verify`, `bin/goblin-model`,
  `bin/goblin-lib.sh`; `manifest/enforcement.tsv` (46 rules); 12 playbooks + `goblin-mode`
  + `practice` as Hermes project-local skills; 5 class presets; the templates; and
  `tests/run-tests.sh` with the negative control for every target-scope check class.
