<p align="center">
  <img src="https://raw.githubusercontent.com/harveynguyen33/goblin-stack/main/assets/brand/lockup.svg#gh-dark-mode-only" alt="gobstack — a goblin who turns rules into gates" width="380">
  <img src="https://raw.githubusercontent.com/harveynguyen33/goblin-stack/main/assets/brand/lockup-light.svg#gh-light-mode-only" alt="gobstack — a goblin who turns rules into gates" width="380">
</p>
<p align="center"><sub>a goblin who turns rules into gates — and counts the ones he cannot check.</sub></p>

# gobstack

**An executable rule manifest for AI coding sessions.** One brief, answered by the agent already
running in your repo, puts a rule manifest, the verifier that runs it, and the config block your
agent reads into that repo. Every rule carries a
runnable check — and a rule nobody can check is **counted out loud**, never asserted.

The gate is vendored into the repo. It needs `bash` and `git`, not gobstack: a repo you initialized
keeps verifying on a machine where gobstack was never installed, after you change model, editor,
agent or laptop.

[`@techgoblin/gobstack`](https://www.npmjs.com/package/@techgoblin/gobstack) on npm ·
**v0.7.11** · 33 rules on by default (29 target + 4 source) · 37 more held in the library ·
0 advisory · 5 skills · MIT.

## Why this exists

Agent stacks are built to get you through the first week fast. They are honest about that: they are
prompt-shaped. That is exactly where the decay starts.

The first day, everything is fine. Then the repo grows, the spec grows, and the agent starts re-reading
the same instructions and still repeating yesterday's mistake — slower every week, adapting less to the
project it is supposed to know. When the session ends, so does anything it "learned".

A rule written in a prompt is a **sign on a wall**. A rule written as a gate is a **turnstile**: it either
lets the change through or it does not, and the agent has to face it before saying "done". gobstack is
the turnstile, plus the third thing most rule sets skip — a count of the rules that are only a sign,
because pretending they are enforced is how a harness rots quietly.

## Who does what

There is no wizard and no form. The install is a conversation with the coding agent you already run:

| Step | Who | What happens |
|---|---|---|
| 1 | **you** | one sentence: *"adopt gobstack in this repo"* |
| 2 | **your agent** | runs `gob init`, reads the brief, scans `package.json` / routes / tests / CI, decides the first gate command and the feature map, writes `.gob-init-proposal.md` |
| 3 | **your agent** | runs `gob init --write .gob-init-proposal.md` — the CLI validates and installs; it calls no AI API and scans nothing itself |
| 4 | **you** | read the gate command it picked and the `AGENTS.md` block, then approve: `gob approve-agents "<reason>"` |

**Do not fill the proposal in yourself, and do not run `gob init` and stop there.** The brief is a prompt
for a model, not a form for a human: the command only prints, and nothing is installed until an agent has
answered the brief. If you would rather not read 7 KB of instructions, that is the point — hand them to the
agent that is already in the repo.

## Start here — 60 seconds

`init` is the first verb and needs no global install:

    npx @techgoblin/gobstack init
    # prints an AGENT BRIEF (7 KB) — what to scan in this repo, what to decide, and the
    # schema of the proposal file. It is written for your agent to read, not for you:
    # running it and stopping here installs nothing. --heuristic appends scanned hints.

    npx @techgoblin/gobstack init --write .gob-init-proposal.md --yes
    # validates the proposal, then installs: AGENTS.md block, .gob/, HANDOFF.md,
    # checks/ scaffold, .gitignore block          →  created 23
    # the repo-root .mcp.json is opt-in: add --with-mcp-config

    git add -A && git commit        # the install is a change like any other
    .gob/bin/goblin-verify          # or: gob verify

Prefer a global command? `npm install -g @techgoblin/gobstack`, then drop the `npx` prefix. The agent
skills are opt-in: a default install vendors the 5 core procedure skills into `.gob/skills/`
(`init --skills no` to skip them entirely, `--skills all` for every skill in the library).

`gob init` refuses to install a gate command that does not exist (exit 127) and refuses a proposal with
no feature map. The installer writes only paths it records, hash-compares before writing, and prints
`no-op` on a second identical run. It never overwrites `HANDOFF.md`, `AGENTS.md`, a `*-SPEC.md`,
`reviews/`, or the `.gitignore` block — a repo that already owns one of those exits 1, and that is the
contract, not a failure ([docs/GUIDE.md](./docs/GUIDE.md)).

**The config is the AGENTS.md frontmatter.** There is no second config file: gates, ratchet, bans,
replay, opt-outs are `key: value` lines inside the `<!-- gob:begin --> … <!-- gob:end -->` block at the
top of `AGENTS.md`. The parser reads only that block, and the installer never rewrites it after the
first install.

## The first run, honestly

A default install into a repo that already has one commit measures this:

    20 passed, 0 failed, 0 advisory, 9 skipped
    library: 37 off-by-default row(s) held but NOT run - discover them with `gob verify --library`

**Nine rows skip**, and every one of them says why in its own line: `AG-01` has no approval record yet
(`gob approve-agents "<reason>"` writes the first one), the four ban rows (`BN-*`) match only
`.ts/.tsx/.js/.jsx` and report *not applicable* in a repo with no such source, `FM-01`/`FM-02` have no
feature map yet, and `A11Y-01`/`UI-01` have no tracked HTML or stylesheet. A skip is a statement about
applicability, never a pass.

Install into a repo with **no commit yet** and the run is `18 passed, 2 failed`: the tree is dirty until you
commit the install, and `HANDOFF.md` keeps the template's `0000000`. Committing clears the first; replacing
that placeholder with a real commit hash — one line — clears the second.

`37` is not a footnote. Those rows exist and are not running — discover them with
`gob verify --library`, switch one on in `.gob/manifest/enforcement.local.tsv`, and the next run names it
`enabled-locally`. A row that names no check the engine can run is **refused** (exit 3), never silently
green.

## What lands in your repo

| path | what it is | who owns it |
|---|---|---|
| `AGENTS.md` | rendered body plus the `gob:begin … gob:end` config block in the frontmatter | the project (the block is gobstack's) |
| `.gob/bin/` | the vendored engine — verifier, installer-facing scripts | gobstack, hash-pinned |
| `.gob/manifest/` | `enforcement.tsv` (rules), `library.tsv`, `bans.tsv`, `glossary.tsv` | gobstack, hash-pinned |
| `.gob/skills/` | the 5 core procedure skills, as project-local skills | gobstack, hash-pinned |
| `.gob/installed.json` | version + the hash of every file it wrote | gobstack's record |
| `HANDOFF.md` | the session-boundary contract: state, gates, next steps, NOT verified | the project |
| `checks/` | the harness scaffold: `assert()`, a failure counter, exit non-zero | the project |
| `.mcp.json` | repo-distributed MCP registration, ask-once — written only with `init --write --with-mcp-config` | the project once you edit it |

Of the 23 paths that line counts, **19 are hash-pinned** in `.gob/installed.json`; the other 4 are write-once
files that become the project's — never overwritten, never hash-checked. The two numbers are different
questions (what landed, what is pinned), and `IN-02` re-hashes the pinned set on every run, so a hand-edited
`.gob/` file is reported as drift with the remedy in the same line — not discovered a month later.

## The loop that makes it yours

This is the product, not the install:

1. **Work.** The agent does the change; before it reports done it runs the gate.
2. **The gate reds.** The row that fired prints its remedy in the same line. Fix or record the decision.
3. **Keep the lesson.** The mistake that reached you becomes a row — usually a ban pattern, or a check
   with an `if_not_why` that names what breaks in six months.
4. **Next project starts stronger.** Rows live in the library, so the next repo switches them on by data,
   not by re-engineering the tool. Repeat for a year and the stack is your stack: it knows the mistakes
   *you* actually make.

gobstack ships my library. You are meant to grow your own — a stack that only enforces someone else's
habits is a template, and templates are the thing this replaces.

## How a rule is written

One row per rule in `.gob/manifest/enforcement.tsv`:

| column | holds |
|---|---|
| `id` | `HP-05`, `AG-01`, `SK-03` … the id you read in the run output |
| `rule` | one sentence, in plain English |
| `enforced_by` | `script` · `harness` · `grep` · `advisory` |
| `check` | the actual command, or the literal marker `goblin-verify --only <ID>` |
| `if_not_why` | the remedy printed when it fails — what to do, not what went wrong |

Three real rows, the way a run reads them:

- **`HP-05`** — *the HANDOFF names the HEAD it describes.* A handoff that names a commit which no longer
  exists is a document about a different repo.
- **`AG-01`** — *an instruction file changes only with a recorded approval.* Edits to `AGENTS.md` are
  legitimate; silent edits are what let an agent's own brief drift under it.
- **`SK-03`** — *a rule with no mechanism is labelled advisory, and the advisory count is reported.* The
  count is capped (default 10). The number of unenforceable rules is itself a gate.

`IN-03` fails the manifest when a row has neither a command nor the word `advisory`. That is the row that
keeps the other 31 honest.

## Commands

| command | what it does |
|---|---|
| `gob init` | print the AGENT BRIEF + proposal schema; `--write <proposal> [--yes]` validates and installs; `--heuristic` appends scanned hints; `--target <dir>`, `--dry-run`, `--list-skills`, `--skills all\|<names>` |
| `gob verify` | run the matrix: `PASS`/`FAIL`/`SKIP` per row, remedy line on every FAIL; `--only <id[,id...]>`, `--brief` (one agent-actionable line, no payloads), `--explain <id>` (what a row wants, from the manifest), `--json`, `--list`, `--library`, `--verbose`, `--source <path>` |
| `gob bans` | run the ban list — per-pattern red lines over the source tree |
| `gob approve-agents "<reason>"` | record who approved the current `AGENTS.md`: date · sha256 · approver · reason in `.gob/agents.approved`; `AG-01` reds when the file changes with no approval |
| `gob mcp` | serve the harness to your coding agent over MCP stdio: 3 tools, local only |
| `gob uninstall --target .` | remove exactly what an install wrote, byte-exactly, from the recorded preimages |

Exit codes: `0` pass · `1` a check failed · `2` could not run · `3` the manifest is broken (`--only AG-01`
with no approval record is also 3: not policed yet, not red). `--brief` keeps the same codes and
shrinks the output to the one line an agent can act on: green `goblin-verify: PASS <n> · 0 failed ·
<k> skipped`; red the `FAIL <n>` count plus one `<ID> <title> — <fix>` line per failing row.

The install also wires the agent-driven surface — the gate runs inside the agent's session, not
only when you type. `gob init` writes hooks into the files your agent host already reads, and only
when the host's directory already exists (it never creates one): Claude Code gets `SessionStart` +
`Stop` in `.claude/settings.json` (a red gate makes the `Stop` hook exit 2, which per the vendor doc
blocks completion with the brief line as the reason), and Cursor gets `sessionStart` + `stop` in
`.cursor/hooks.json` (`"version": 1`; the vendor doc's blocking statement covers permission hooks,
so `stop` is registered but not claimed as gating — the conservative reading). Every hook runs
`.gob/bin/goblin-verify --brief`. Files are merged, never replaced — your own entries stay — and
`gob uninstall` removes only the entries the installer wrote (recorded in `.gob/manifest/hooks.tsv`).

`goblin` stays as a legacy alias for every command; new docs and commands use `gob`.

## Extending by data

- `gob verify --library` lists the 37 rows that ship off: spec/round rows (`SP-*`), ratchet (`GT-*`),
  replay (`HS-*`), commit hygiene (`CM-*`), PR gates (`PG-*`), runtime data (`DS-*`), docs (`DOC-*`),
  security (`SC-*`), perf baseline (`PF-01`), reference corpus (`RC-*`), archive (`CL-02`), portability
  (`PT-01`), doctor (`VA-01`), and the anti-slop copy row (`CW-01`).
- Turn one on by pasting the line it prints into `.gob/manifest/enforcement.local.tsv` — repo-local,
  committed with the repo, optional. The run then names it `enabled-locally` in the summary.
- A local row that names no check the engine can run is refused (exit 3). No silent green.
- The 5 advisory rows (a rule with a human reader) live in the library too, so a default run sits at
  **0 of 10** on the `SK-03` cap.

## Let the agent run its own gate (MCP)

`gob mcp` is a local MCP tool server: JSON-RPC 2.0 over stdin/stdout, hand-rolled — no SDK and no network.
It spawns nothing but the repo's vendored verifier.

| tool | what it does |
|---|---|
| `gob_verify` | run the discipline gate in the repo the agent has open — per-row `PASS`/`FAIL`, each FAIL carrying its remedy. The tool description is the trigger: *call this before reporting any coding task complete* |
| `gob_map_status` | read `features/` and the `feature_map:` key: which features exist, their `verified:` dates, and whether each declared entry path still resolves (the read-only half of `FM-02`) |
| `gob_init_status` | is this repo under the harness — the `AGENTS.md` gob block, its gates, the engine version |

    # per-user, Claude Code
    claude mcp add gob -- npx -y @techgoblin/gobstack mcp

    # per-user, Cursor — .cursor/mcp.json
    { "mcpServers": { "gob": { "command": "npx", "args": ["-y", "@techgoblin/gobstack", "mcp"] } } }

    # repo-distributed — nothing to run: `init --write` already wrote .mcp.json

The repo-root `.mcp.json` is opt-in: `init --write --with-mcp-config` writes it, and nothing else does. It
is ask-once — writing the same bytes again is a named no-op, and a registration you customized is the
project's and is never overwritten. `gob uninstall` removes it only when it still matches the generated
bytes.

## Day-to-day recipes

    gob verify --only AG-01          # one row, after touching AGENTS.md
    gob approve-agents "why"         # record the approval AG-01 wants
    gob verify --json                # machine-readable, for your own dashboard
    goblin-install --target . --re-pin   # the referenced standard was edited, on purpose
    gob uninstall --target .         # byte-exact removal; edited files are reported, never clobbered

`--re-pin` is the one command that touches the pin: editing the referenced standard reds `IN-02` in every
installed repo by design, and nothing re-pins automatically — not even a re-install. The failure line prints
this command. The whole contract is in [docs/GUIDE.md](./docs/GUIDE.md), *"An edited standard is not a dead
end"*.

## What it is not

Not a rules document — every rule carries a runnable check or is explicitly counted as advisory. Not a
port of any Cursor harness — `subagent_type`, `/loop`, `/goal`, cloud agents and vendored plugin paths do
not exist here. Not a replacement for a project standard — it **references** one by path and pins its hash,
and carries none of its text. Not a CI product — nothing is installed under `.github/`, ever.

## Trust and limits

The verifier prints what it **cannot** see at the end of every run: whether a check tests the right path
rather than merely passing, whether a human read the diff, whether the unsigned install record was
rewritten, and the blind spot of each lane it walked. Nothing here is a signature — the hashes are
tamper-evidence, not proof ([docs/LIMITS.md](./docs/LIMITS.md)).

The honest failure mode of this kind of tool is a harness that only ever prints green, so this repo runs a
control for its own rules: `tests/t-verify-red.sh` carries 161 over 66 target rows — 115 `expect_red` and
46 `expect_green` call sites — and every control has to be made to go RED on the pre-change tree and
GREEN after it.

    bash tests/run-tests.sh          # 33 test scripts, including t-verify-red.sh

This is **not a CI product: nothing is installed under `.github/`**, ever — the required-check list and the
bypass switch live on the forge, where no repo can read them.

## Docs

| file | what it decides |
|---|---|
| [docs/GUIDE.md](./docs/GUIDE.md) | **read this first after the README**: the first week in order, installer/verifier interface, the matrix, the skill payload, integration points |
| [docs/LIMITS.md](./docs/LIMITS.md) | where this is weaker than its sources, and what is unproven |
| [docs/RECORD-NOTES.md](./docs/RECORD-NOTES.md) | the wave codes the changelog and matrix parentheticals use |
| `manifest/enforcement.tsv` | source of truth for rules |
| `manifest/glossary.tsv` | source of truth for the vocabulary (rendered below) |

## Dependencies

`bash`, `git`, `awk`, `sed`, `grep`, `python3` for the engine; node ≥ 18 for the npm shim only. No `jq`, no
`yq`, no network at verify time.

---

## Design notes

Read this part if you are deciding whether to trust the thing, or building something like it. The short
version is above; from here on it is decisions and their reasons.

### The thesis

gobstack installs three artifacts into a target repo: an **executable rule manifest** (every rule carries
a runnable check or is counted as advisory), a set of **project-local skills** that carry the flows, and an
**installer and verifier** that prove the first two are still true.

It is not a rules document. A rules document has no enforcement, and the published evidence is that an
LLM-generated context file costs tokens and can reduce resolution. A rule that cannot be checked is counted
and capped instead of asserted.

It is not a port of any Cursor harness. The primitives that carry those harnesses do not exist in Hermes.
What transfers is the *shape*: an executable matrix, a bounded panel, a pinned-SHA verdict. What does not
transfer is cut, with the reason recorded in [docs/GUIDE.md](./docs/GUIDE.md).

### Three load-bearing decisions

**D1 — the enforcement matrix is an executable artifact, not a document.** `manifest/enforcement.tsv` has
one row per rule: the `check` column holds a real command, the literal `advisory`, prose that names its
reader (the library's `GT-06`/`EX-01`/`CW-01` end in ", read by a human"), or the marker
`goblin-verify --only <ID>` for a check that needs more than one shell line. `IN-03` fails the manifest when
a row has neither, and `SK-03` caps the advisory count. **The number of unenforceable rules is itself a
gate.**

**D2 — skills install as project-local skills, never into a profile.** Hermes discovers skills at
`<project-root>/.hermes/skills/` and gives the project tier the highest precedence — above
`~/.hermes/skills/` and above any profile copy. Project dirs are repo-owned, so autonomous skill
maintenance never rewrites them, and they are versioned with the code they govern. Two living copies of the
same rule with no equality check drift; one copy plus a recorded hash does not. `SK-02` hashes what it
installed.

**D3 — the gate is chosen by the change, not by the repo, and every review names its SHA.** The stakes
ladder S0–S4 was the `goblin-pr-gate` playbook (cut to `attic/`); its rows `PG-01`–`PG-03` remain in the
matrix and the review-note contract lives in [docs/GUIDE.md](./docs/GUIDE.md). The one-line upgrade that
applies at every tier — including a direct push — is that a review note names the SHA it reviewed:
`reviews/<slug>-<head7>.md` with `head:`, `base:`, `patch-id:`, `stakes:`, `checks-run:`. A verdict is a
claim about an artifact, not about a moment, and `PG-03` re-checks the patch-id so a new head voids it.

### The composition decision: the house style is referenced, never copied

The split is by **kind**, and it is checkable.

- The **standard this repo references** owns the house style: the HANDOFF shape and the stale-sentence rule,
  the SPEC lifecycle, the harness house style and the pinned-commit REPLAY, the gate vocabulary, commit
  discipline, the delegation tiers, data safety, the documentation duty, adopt-don't-replace.
- **gobstack owns the mechanism**: which rule is enforced by what, how it is installed, how it is verified,
  which flow applies, which role runs a flow.

gobstack carries **no copy** of the standard's text. The `AGENTS.md` gob block holds `practice:` and
`practice_sha256:`; `goblin-verify` re-checks the hash, so a silently edited standard is visible rather than
assumed. An intended edit is re-pinned by one explicit, printed command — never automatically. If no
standard is configured, the checks that depend on it report advisory, never a failure. That is what makes
the repo portable.

### Rejected alternatives

| Rejected | Why |
|---|---|
| A file-for-file port of a Cursor harness | Most playbooks are inert without a plugin that is not shipped, and its primitives do not exist here. |
| A "gobstack rules" document | The #1 anti-pattern: a rules doc with no enforcement is a measured net cost. |
| Copying the referenced standard into this repo | It is the strongest artifact on the box and must not be weakened; a second copy is exactly the duplication that already rots. |
| Replacing the referenced standard | Would discard the pinned-commit REPLAY rule, the stale-sentence rule, the data-safety rule and adopt-don't-replace — four things no imported source has. |
| Per-project bespoke harnesses | The *gate vocabulary* differs by language, not the harness. One default config plus a real off switch. |
| Fan-out by default, auto-merge, or an unattended hillclimb | The axis is read-versus-write, parallel lanes cost about N times the tokens, and no reviewed source ships unconditional auto-merge. |
| A plugin or marketplace package | There is no marketplace here. The portable unit is a `SKILL.md` plus a bash installer. |
| Shipping a workflow (the W4 position, reversed in v3) | Measured: a workflow file is not a gate (a required check can self-skip, and the forge settings are not in the repo), and CI and `goblin-verify` were free to report different truths about one SHA. v3 cut the lane and ships no workflow; a project that wants CI wires its own. |

### Risks

| # | Risk | Counter-measure | Status |
|---|---|---|---|
| K1 | **Model promotion churn** breaks a role binding | Roles are capabilities, never slugs; the harness names no model and reads no mapping file. | Handled by design |
| K2 | **Profile drift across the fleet** | The attack surface is removed, not managed: procedures live in the repo's `.hermes/skills/`. `SK-02` hashes what is installed. | Handled in scope |
| K3 | **Skills duplicating between profiles** | Same as K2; the precedence order is stated in `docs/GUIDE.md` so a future agent knows which copy wins. | Handled by design |
| K4 | **The vendored copy rots** | `installed.json` records version and hashes; `--upgrade` prints created/updated/unchanged. Accepted for repos that stop being worked on — a network call at verify time would violate the offline contract. | Accepted, with detection |
| K5 | **The harness decays into prose** | `IN-03` + `SK-03`: no command means the row must say `advisory`, and the count is capped (`advisory_ceiling`, default 10). | Handled by design |
| K6 | **A HANDOFF carries a stale number** | `HP-03` requires `measured <date>`; `HP-05` requires a commit that exists. | Partial: proves a date exists, not that the number is fresh |
| K7 | **The gate is theatre** (self-skipping checks, admin bypass) | The CI lane is cut; the hazard is documented in `docs/LIMITS.md` #13/#34, not mechanised. | Not solvable from a repo |
| K8 | **Cost** | Roles plus effort tokens; the panel only at S3+; sweeps are cron-and-one-line. | Handled by policy |
| K11 | **No git history to compare against** | Repos without `.git` are ordered after `git init`; `HS-02` is skipped with a reason rather than faked. | Handled by ordering |
| K12 | **A check green on both trees** | `HS-02` runs the harness set against the pinned pre-change commit and requires every harness to be RED there. | Handled by design |
| K14 | **A waiver becomes a permanent blind spot** | `SC-05` records dated decisions where the row runs, and the waiver count is printed on the gate line. | Handled by design |
| K15 | **Agent-authored skills are weaker than curated ones** | `P6` hands generated verification skills to `P12`; `verified:` does not advance until an eval record exists. Cited in `docs/LIMITS.md` #15. | Stated requirement, not enforced |
| K16 | **The feature map rots or overclaims** | `FM-01` (every feature file indexed, slug matches filename), `FM-02` (entry paths still resolve, unchanged since `verified:`), `VA-01` (declared doctor exits 0). | Handled for what the map lists; completeness is not checkable |

### The advisory rows, named

No row of the shipped matrix is labelled `advisory` — the five advisory rows live in the **library**, so a
default run sits at **0 of 10** on the `SK-03` cap (`gob verify --library` lists them). They carry no
executable check at all:

- **HP-04** — a stale sentence is corrected in place with a dated parenthetical, never deleted.
- **HS-03** — source probes read text with comments blanked first.
- **CM-02** — the commit message was written to a file, not passed inline.
- **DOC-01** — a significant change updates the docs that teach it.
- **DOC-02** — system-level changes are recorded wherever the project's standard says they live.

`HP-04` and `CM-02` print a heuristic when run with `--only`. A heuristic is not a check: it never fails a
run. A counted rule is still not an enforced one, and the cap is a policy, not a proof.

### Non-goals

Stated so no future reader infers them:

- not a plugin or a marketplace package; no slash commands;
- **no auto-merge** — no reviewed source ships it unconditionally, and merging is a different decision from
  a green gate;
- not a fleet orchestrator — the board owns that;
- does not provision, migrate or verify models;
- does not write the vault;
- does not replace any project's existing gate (adopt, don't replace);
- is not a monorepo tool and not a CI tool: it ships no workflow and reads none;
- does not manage profile skill libraries;
- writes nothing outside the target repo;
- does not attempt to make the *prose* rules enforceable — it counts them instead.

## Glossary

Every term of art in one table, rendered from `manifest/glossary.tsv` — that file is the source; edit it
there and re-render.

| term | definition |
|---|---|
| advisory | A rule with no executable check. Counted in the verify summary, capped by `advisory_ceiling`; never a silent pass. |
| archive | An opt-in flag: verify requires no HANDOFF and no gates, and the summary says so. |
| drift | A file whose current bytes no longer match the hash recorded at install time. `IN-02` reports it; the remedy column says how to recover. |
| engine | The bash programs plus the manifest a run actually resolved: per-repo (`.gob/bin`) or global (`engine_dir:`). Named in every run's footer. |
| forge | The hosting platform a repo pushes to. What the forge enforces — required checks, bypass switch, push identity — is not observable from inside a repo. |
| gate | A declared command that must exit 0. Declared per project, never inferred from the stack. |
| HANDOFF | The session-boundary contract at the repo root: START HERE / State / Gates / Next steps / NOT verified. |
| harness | An asserting check file: a failures counter, an `assert(name, ok, detail)` printer, and a non-zero exit on failure. |
| lane | A family of rules sharing a mechanism and a blind spot: the ban lane, the reference-corpus lane. The cannot-see footer reports per lane. |
| opt-out | A part recorded in `disabled:` so its required checks report SKIP instead of failing. |
| patch-id | `git patch-id --stable` of base..head. A new head voids a verdict; a matching commit message does not restore it. |
| preimage | The input that produces a known hash. The hashes here prove non-drift, not preimage resistance — tamper-evidence, not signatures. |
| ratchet | A count that must not rise, with a declared ceiling; a rise is allowed only when re-anchored with the arithmetic. |
| round | One full pass of the work cycle: plan, implement, gate, replay, hand off. |
| REPLAY | Re-running each assertion against the pinned pre-change commit and requiring it to be RED there. A check green on both trees proves nothing. |
| skill | A Hermes `SKILL.md` directory. gobstack installs its skills into the target repo at `.hermes/skills/` (project tier), never into a profile. |
| SPEC | A per-round document written before implementation: measured root cause plus an `AC:` list checkable without a human. |
| stakes | The S0–S4 ladder that chooses review gate strength by the change, not by the repo. |
| vendored | Copied into the repo rather than read from the package, so it survives offline and is hashed by `IN-02` like any installed file. |

## Author

[Harvey Nguyen](mailto:harvey.nguyen33@gmail.com) — the same address signs every commit and the LICENSE.

## Support

gobstack is free and MIT. If it saves you a review round, the goblin takes coffee:
[buymeacoffee.com/harveynguyen33](https://buymeacoffee.com/harveynguyen33).

## License

MIT.
