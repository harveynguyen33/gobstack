# Curation — what the tech-goblin dependency and perf rounds taught gobstack (2026-11-29)

One project, mined for rules that are true beyond it. This file is the analysis, not the adoption: every
proposal is stated so it can be argued with, priced, or refused on the record. It follows
`CURATION-2026-11-25-preview-surfaces.md` and is held to the same standing rule.

**Evidence base.** `tech-goblin.com` frontend, 2026-11-29: one dependency round (a security advisory in a
transitive build-time package, resolved through an `overrides` pin — commit `e6710f1`, Vercel deployment
`8143879900`) and one measurement round (a zero-dependency CDP performance harness, run against production
three times). A delegation round ran alongside both and produced the process evidence in §3. Numbers quoted
here were measured on that machine on that day; every failure named below has an artifact that shows it.

**What makes this round worth mining.** Both technical failures were *audit* failures, not code failures: the
scanner reported eight vulnerabilities where the shipped graph had none, and the first harness reported a
byte table that was mostly cache fiction waiting to happen. A tool that measures the wrong tree produces
confident, well-formatted, wrong numbers — and it is believed precisely because it looks like a measurement.

---

## 0. The standing rule this file is held to

Unchanged from the 2026-11-25 curation §0: a lesson may enter gobstack only if it is true regardless of
framework. A mechanism may read per-ecosystem conventions (a lockfile, a `package.json`, a `perf.cmd`) ONLY
as heuristics — a repo without those conventions gets `SKIP` with the reason, never a RED.

Everything adopted below is therefore a **library** row (off by default), so an existing install cannot turn
red by upgrading, and a repo opts in by pasting one line into `.gob/manifest/enforcement.local.tsv`.

---

## 1. The six candidates, ranked by leverage

| # | Lesson | Class | Mechanisable today | Verdict |
|---|---|---|---|---|
| D1 | The tree you audit must be the tree you ship | dependency / verification | shape only (needs a `deploy_root` declaration) | **advisory** — candidate `DP-01` |
| D2 | A security pin is proven resolved, never declared | dependency / security | yes, builtin + `npm ls` | **adopt as `DP-02`** (library, `ecosystem:node`) |
| D3 | The installed tree must still match the lockfile | dependency / integrity | partly, slow and shallow | **advisory** — candidate `DP-03` |
| P1 | A perf ratchet must be measured, not declared | performance / verification | yes, `perf.cmd` + tolerance | **adopt as `PF-02`** (library, gate) |
| J1 | A cause is a cause only when the event stream names it | judgement / review | no (a reading discipline) | **doc only** — LIMITS + skill sentence |
| K1 | A deferral written in prose is not a lock | delegation / process | no | **advisory** — belongs to the delegation standard |

---

## 2. The adoptions, with the failure that justifies each

### D2 — `DP-02`: a security pin is proven resolved, never declared

**Failure.** The shipped graph carried `postcss-selector-parser@6.0.10` (`< 6.1.5`, GHSA-rj75-hqrm-r3gf,
build-time only, reached through `@tailwindcss/typography`). The fix is one line —
`"overrides": { "postcss-selector-parser": "^6.1.5" }` — and the interesting part is what "fixed" means. An
override is a *request*: it is honoured when npm re-resolves, ignored when the tree it is declared in is not
the tree npm resolves, and silently inert when the declaration sits in the wrong workspace. The only proof
that existed was a measurement: three resolution hits all at `6.1.6`, `cssesc` gone from the lockfile, and
the audit count for the shipped tree falling from 2 moderate to 0.

**Rule (project-independent).** *A declared version floor for a transitive dependency is proven by the
version that resolves at every hit, not by the line that was written.*

**Mechanism (`DP-02`, library, `script`, `ecosystem:node`).** For each entry in `overrides` (and
`resolutions` when a repo uses that convention) whose value carries a floor, resolve the package with the
ecosystem's own resolver in the package root the lockfile governs, and require **every** resolution to satisfy
the floor. Failures name the package, the floor, the resolved version, and the resolver command that shows
it. A repo with no `package.json`, or no declared floor, is `SKIP` with that reason — never a pass, because
"nothing to check" and "checked, fine" are different sentences (the lesson `SC-03` learned in 0.7.0).

**Honest limit.** The resolver shows what is installed under the package root it is asked about; a duplicate
behind a peer resolution, or a pin consumed by a different workspace root, can sit outside the listing. The
row proves the tree it can see, and says which tree that was.

### P1 — `PF-02`: a perf ratchet must be measured, not declared

**Failure.** `PF-01` already requires a perf baseline to name the commit it was measured on. Nothing
*produces* that number, and nothing re-measures it — so the ratchet can only ratchet a value a human typed.
The measurement round produced the numbers a gate needs, and three of them are traps: a cold TTFB of
1103 ms against a warm 593 ms on the same URL (edge cache, not an optimisation); a CLS of `0` on desktop
against a visible `<UL>` shift on a throttled phone; and a TBT of 250 ms that exists only under 4× CPU —
i.e. the desktop-only run says "fine" about a page whose real mobile budget is already breached.

**Rule (project-independent).** *A performance gate is a measured baseline plus a tolerance, re-measured by
the command the repo declares — never a ceiling someone typed, because a ceiling is edited to green and a
baseline has to be overwritten by a measurement.*

**Mechanism (`PF-02`, library, `gate`).** When `perf.cmd` is declared, run it and require the printed number
to stay within the declared baseline plus tolerance (`perf.tolerance`, default 10 %). No `perf.cmd`, or no
baseline: `SKIP` naming which half is missing, because a fresh install must not be red for not having
measured yet. A number that cannot be parsed is a FAIL of the row, not a pass of the page — a gate that reads
"unknown" as "fine" is the decorative guard `HV-02` already refuses to be.

**Honest limit.** A single measurement is a sample: the honest form records the date, the profile and the
variance of repeat runs, and `PF-02` can only re-run the command the repo declared. It cannot tell a real
regression from a noisy machine, so the tolerance is the row's whole honesty.

---

## 3. The advisory set (no mechanism yet, and why)

- **D1 — the tree you audit must be the tree you ship.** `npm audit` at the monorepo root reported **8
  findings (6 high, 2 moderate)**; the deployed graph reported **0**. Seven of the eight came from **914
  extraneous packages** left in the root `node_modules` by an earlier workspace layout — `js-yaml@3.x`,
  `postcss@8.4.x`, `nanoid@<3.3.18`, `source-map-js@<1.2.2`, `sharp@0.32.6` — none of them in the artifact
  that ships, because the deploy builds `frontend/` with `frontend/package-lock.json`. The general rule is
  strong (*audit the tree the build ships*), but the mechanism needs a declaration gobstack does not have:
  a `deploy_root:` the row can resolve, plus a proof that the deploy config actually uses it. That is a
  design decision, not a probe, and it should be designed against a second project. Candidate `DP-01`,
  held advisory.
- **D3 — the installed tree must still match the lockfile.** A delegated agent ran
  `npm install --workspace=frontend` **from the monorepo root**: npm walked up, pruned **574 packages** out of
  `frontend/node_modules`, left `frontend/package-lock.json` untouched, and printed no error. The tree and
  the lockfile silently disagreed until every gate was re-run against it. The obvious check —
  `npm ls --depth=0` — is shallow, and a package-count comparison is a heuristic dressed as an equality.
  Held advisory as `DP-03` until someone states a cheap, honest form.
- **J1 — a cause is a cause only when the event stream names it.** A worker's two failed runs were recorded
  `crashed [worker lost: EOFError, exit_code 15]`. The event stream said something else entirely: run 3 was
  `reclaimed [manual: "card deferred by Harvey, dispatcher started it without go"]`, and the cause was a
  second orchestrator session enforcing a deferral that the scheduler does not read. `SIGTERM` followed by
  `EOF` on a managed pipe is what **every** external `kill` looks like — it is not a crash signature. No row
  can read intent out of a log; what gobstack can carry is the sentence and the blind spot: *an exit code
  names how a process ended, never why, and the why lives in the event log next to it.* Goes to `docs/LIMITS.md`
  and one line in the judge-facing skill, not to the matrix.
- **K1 — a deferral written in prose is not a lock.** The same card carried "explicitly deferred … do NOT
  start this until Harvey says go" in its body. The dispatcher does not read bodies; it promoted the card to
  `running` on the next tick. Two different actors then disagreed about what "deferred" meant, and the
  disagreement cost two runs. The rule (*a machine that can start work must read the same field the human
  wrote the veto in*) is real but belongs to the delegation standard, not to a repo gate. Advisory.

---

## 4. Where these should live, concretely

| Proposal | Matrix row | Skill touch | Doc touch |
|---|---|---|---|
| D2 | `DP-02` (library, script, `ecosystem:node`) | `goblin-verify-author`: a pin is a request; the resolver is the proof | LIMITS: what the resolver cannot see |
| P1 | `PF-02` (library, gate) | `goblin-verify-author`: baseline + tolerance, two profiles, cache off | LIMITS: a sample is a sample |
| D1, D3 | — (advisory, named candidates) | — | LIMITS: audit on the shipped root; the prune that prints nothing |
| J1 | none | `goblin-judge`: exit code is not a cause | LIMITS: the event log is the evidence |
| K1 | none | delegation standard | — |

Cost estimate from the shape of the existing checks: `DP-02` is the `SC-06` class (a builtin that returns
3 on a non-node repo, then reads one lockfile) — half a day including a negative control that proves it RED
under a real unresolved floor; `PF-02` is cheaper (it runs a declared command and compares one number) but
carries the most risk of being written as a decorative guard, so its control must plant both a rise *and* an
unparseable output.

---

## 5. What this project must NOT push into gobstack

Next.js / Vercel / Strapi / Cloudflare facts, the specific advisories and their GHSA ids, the flag names
(`--workspaces=false`), the measured numbers (1103/593 ms, 2349 ms, 250 ms, 363.7 KB), the workspace layout
(`frontend/` + `backend/`), the kanban tooling and its scheduler all stay in the project skill. What travels
is only what survived being separated from them: *resolve, don't declare* (D2) and *measure, then ratchet the
measurement* (P1). The npm-specific invocation appears in `DP-02` only as a mechanism detail behind an
`ecosystem:` token, and a repo without that ecosystem records a named SKIP.

---

## 6. What this file leaves open for the next curation

1. **Is "the shipped tree" a declaration or a derivation?** `DP-01` needs `deploy_root:`; the alternative is
   deriving it from the CI config, which is one vendor's YAML. A second project with a different build shape
   decides.
2. **How many samples make a perf ratchet honest?** Three runs gave TTFB 1103, 593 and 406 ms on the same
   URL — the spread is larger than any tolerance worth setting. Until a project records variance, `PF-02`
   only catches gross regressions, and it should say so out loud.
3. **Does a process lesson ever earn a row?** J1 and K1 are both real, both measured, both unmechanisable —
   the same shape as `HP-04` (advisory, semantic judgement). The next curation should decide whether the
   advisory lane is an acceptable permanent home or whether these belong in the skills only.

The general rule this file is built on, unchanged from the first curation: a lesson earns a row only when its
failure has been *measured* somewhere, and a rule earns a mechanism only when the mechanism can be proven red
on demand.
