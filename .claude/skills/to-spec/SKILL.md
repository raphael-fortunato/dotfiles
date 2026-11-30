---
name: to-spec
description: Use when the user invokes /to-spec, or wants an epic planned as a living spec in specs/ with an epic issue and one child issue per feature, detailed enough for a less capable agent to implement test-first.
disable-model-invocation: true
---

# To Spec

Turns a request into `specs/<slug>.md`: an epic split into vertical-slice features, each
broken into atomic test-first tasks. Then mirrors it as one epic issue plus one issue per
feature. Writes no implementation code. Signatures, types and schemas are allowed; bodies
are `...`.

The reader is a weaker model with no memory of this conversation. If it would have to
guess a name, a path, a command or a rule, the spec is not finished.

The format in `spec-template.md` (same directory) is a contract. Read it before step 6.

## Branch

The spec lives on branch `spec-<slug>`, never on the default branch. `/to-implement`
picks the branch up, on this machine or another, builds on it and opens the PR from it.

- Steps 0 to 5 change no files in the repo.
- At the start of step 6, once the slug is settled: `git fetch origin`, then
  `git worktree add -b spec-<slug> ../<repo>-<slug> origin/<base>` (`<repo>`: the repo
  directory name; `<base>`: `git symbolic-ref --short refs/remotes/origin/HEAD` without
  `origin/`, else `main`). The branch or path already exists: stop and ask, another epic
  may own the slug. Every later file change and commit happens in that worktree.
- Push with `git push -u origin spec-<slug>` at the end of step 7, and again after every
  later commit. Never force-push.

## Phases

<step name="0-baseline">
Existing repos only, and only when `specs/000-baseline.md` does not exist. Follow the
`0b-baseline` step and baseline file format in `~/.copilot/skills/my-plan/SKILL.md`:
a read-only subagent inventories what is already built. Keep the result as text for the
research step; it becomes `specs/000-baseline.md` in the first commit on the spec branch
(step 6). If an `origin/spec-*` branch already has a baseline, reuse it
(`git show origin/spec-<x>:specs/000-baseline.md`). Never regenerate an existing
baseline.
</step>

<step name="1-stack-research">
Greenfield only (repo has no application code). Search the web for current stable
versions, breaking changes and deprecations of the default stack in AGENTS.md, plus
alternatives where it fits poorly. Present options with tradeoffs. The default wins ties;
any deviation needs the user's agreement. Also settle the exact commands the chosen stack
will use (every test suite and check for the gate, plus one test file and one test). Skip entirely for
existing repos.
</step>

<step name="2-codebase-research">
Existing repos only. Delegate to an `explore` subagent. It returns, briefly:
- relevant files and what each owns
- the pattern to copy for each layer touched, as a path to a concrete existing example
- data flow through the area
- what to reuse instead of rebuilding
- the exact commands: every test suite and check (backend, frontend, e2e, lint, types,
  pre-commit), one test file, one test by name (read the Makefile / package scripts / pyproject; never guess)
- the test conventions: test dirs, naming, fixtures, how the DB/services are set up
- the domain language: terms from `CONTEXT.md` (or `CONTEXT-MAP.md`) the epic touches,
  and the existing domain modules, boundary interfaces and fakes to reuse

It reads the baseline and active specs in `specs/` if present; it greps
`specs/archive/` only for a specific past decision. Epics in flight live on other
branches: `git branch -r --list 'origin/spec-*'`. It reads one of those specs
(`git show origin/spec-<x>:specs/<x>.md`) only when it touches the same area, and
reports the overlap for `Decisions`.
</step>

<step name="3-probe-integrations">
Only when the epic depends on an external API, service or data format. Run a throwaway
probe against the real thing (or a real fixture) and verify the assumptions the spec
will rely on: auth, rate limits, history windows, schema quirks. Anything the build will
need from outside (secrets, network, paid calls) is resolved now or becomes a blocking
open question. Delete the probe afterwards.
</step>

<step name="4-grill">
Hand off to the `my-grill-me` skill. Do not interview inline. Focus on:
- goals, and the non-goals a reader would wrongly assume are included
- the end state: what is observably true when the epic is done
- user-facing behaviour, screens, business rules, edge cases
- when touched: timezone source of truth, idempotency and retry results, pagination,
  error shapes, auth/permissions
- domain terms: every new noun or verb the epic introduces, checked against
  `CONTEXT.md`; resolve synonyms and conflicts with the user
Leave internal naming to yourself unless it carries architectural risk. Domain names are
not internal naming.
</step>

<step name="5-propose">
Propose 3 to 6 features as numbered titles, each with one line of user outcome,
`AFK`/`HITL`, and a `Model:` tier (see `spec-template.md` Rules). Each is a vertical slice: storage, API and UI for one small capability,
usable or testable alone. F1 is the thinnest end-to-end path (greenfield: F1 is
scaffolding via `/my-setup-repo`). The user picks, reorders or rejects. Never build all
tables, then all endpoints, then all screens.
</step>

<step name="6-write">
Write `specs/<slug>.md` per `spec-template.md` with `Status: draft`, designed per the
`my-design` skill. Add the domain terms settled in the grill to `CONTEXT.md` (create it
if missing, in the `grill-me` format). Then run the self-check below and fix every
failure silently. Commit everything, with the baseline if step 0 produced one:
`docs(spec): <slug>`.
</step>

<step name="7-review">
Dispatch a fresh, read-only subagent on the `deep` tier with the brief in `review.md`
(same directory), filled in. It never saw this conversation; that is the point.

Handle its report:
- `blocking` and `should-fix` findings: fix them in the spec, or reject one with a
  one-line reason in `Changelog`. Rerun the self-check. Commit:
  `docs(spec): address review for <slug>`.
- If there were any `blocking` findings, dispatch one more fresh reviewer on the updated
  spec. Blocking findings again: stop and show them to the user. Never a third round.
- Open questions the reviewer raises that only the user can answer: ask the user.

Set `Status: ready` only after the review passes.
</step>

<step name="8-issues">
Detect GitHub or GitLab from `git remote get-url origin`; use `gh` or `glab`. Labels:
`epic` on the epic, `AFK` or `HITL` on features; create a missing label first.

1. **Epic issue**, titled with the spec title. Body: Goal, Non-goals, Requirements, End
   state (copied from the spec), an empty `## Features` heading, a link to
   `specs/<slug>.md` on branch `spec-<slug>`, and a last line:
   `Branch: spec-<slug>. Build with /to-implement <slug>.`
2. **Feature issues** in `Depends on:` order so blockers exist first, titled
   `F<n>: <title>`. Body follows the to-issues template
   (`~/.copilot/skills/to-issue/SKILL.md`), filled from the spec:
   - `Parent`: the epic number
   - `What to build`: the feature Goal, plus its Non-goals and its `Model:` tier
   - `Acceptance criteria`: the scenarios with their IDs and `R` tags, then each task's
     ID and title as checkboxes
   - `Files to modify`: each File map row with its "what changes" line and the relevant
     signatures as illustrative mock code
   - `Blocked by`: from `Depends on:`
   - a final line: `Spec: specs/<slug>.md` section `F<n>` (the spec wins any disagreement)
3. Edit the epic body: fill `## Features` with `- [ ] #<n> F<n>: <title>` per feature.
4. Write `**Issue:** #<n>` under each feature heading and `**Epic:** #<n>` in the header.
   Commit: `docs(spec): link issues for <slug>`, and push.
5. Report the epic issue, the branch, and the next step: `/to-implement <slug>`.

Skip the to-issues quiz: the user approved the features in step 5.
</step>

## Self-check

Before committing, fix anything that fails:

- **Unambiguous:** no "appropriate", "as needed", "etc.", "handle errors", "similar to",
  "update accordingly", "TBD". Every function, type, route, field, file and command is
  named exactly.
- **File map complete:** every path a task touches is in its feature's File map, with
  wiring included (router registration, app startup, DI, scheduler, generated API types,
  frontend API client, env/compose, migrations).
- **Interfaces exact:** every new or changed item in the File map has its full shape in
  Interfaces, as the template's Interfaces rules define: classes, functions, types,
  database schema, API contracts, frontend props. Changed items show before → after.
- **Atomic:** every task touches 1 to 3 files (the spec itself not counted), tests exactly
  one behaviour, and has Red, Green, Verify and Done when. Over 3 files is two tasks.
- **Sized:** every feature has 2 to 8 tasks. More than 8 means two features.
- **Self-contained:** each feature section can be implemented by reading only the spec
  header (everything above the first feature) plus that one section. It never says "see
  F2" for a signature, rule or command; it repeats what it needs, or the item moves to
  the header.
- **Test-first:** every task's Red names the test file, the test name and the asserted
  outcome, and the failure expected before Green. Wiring-only tasks verify via an
  api/integration test or a command, never by inspection.
- **Deterministic:** every Verify is a command from the `Commands` table, with the
  expected result (exit 0, a status code, a line of output). Never "works", "looks done".
  Greenfield: the table holds the commands settled in stack research, and F1's last task
  runs each one, so later features rely on proven commands.
- **Gate complete:** the `Commands` table has a `Gate` column, and its `yes` rows cover
  every test suite and check the repo has (backend, frontend, e2e, lint, types,
  pre-commit). `/to-implement` runs all of them after every feature.
- **Conventions:** nothing in Interfaces, the File map or a task contradicts the
  convention skills for those files (routing: `~/.copilot/skills/my-review/SKILL.md`).
  A deliberate exception is written in `Decisions` with its reason.
- **Design:** Interfaces follow `my-design`. Every module and function has one
  responsibility, stated without "and". Each module's public surface is small and marked;
  helpers are private. Every boundary (DB, external API, clock, file system) has a
  Protocol/type, one adapter and one test fake listed. Services with business logic use
  a repository. Entity state changes are named methods. New code uses domain modules.
  Names match `CONTEXT.md`. No interface, factory or layer exists for a single case
  inside the domain, and nothing only forwards calls.
- **Needs before use:** everything a task reads exists in code already or is created by an
  earlier task. No feature depends on a later one.
- **Traceable:** every goal and end-state line maps to an `R<n>`; every `R<n>` is tagged
  on at least one scenario; every scenario is in at least one task's `Covers:`; every task
  covers at least one scenario. The `Traceability` table matches the tags exactly, and
  every `R<n>` has a `Verified by` command.
- **Fences:** every feature's Non-goals names the nearby files and modules it must not
  touch.
- **Cross-cutting:** if the epic touches time, retries, idempotency, pagination, errors or
  auth, `Cross-cutting rules` settles each one.

## Living document

The spec is the source of truth; issues point to it.

- Implementers tick a task's checkbox in the same commit as that task's code, so the spec
  never claims work git does not contain. A feature heading is ticked by `/to-implement`
  after the gate passes and the feature review is resolved.
- When the spec changes later (user request, or a gap found while implementing): edit the
  spec on its branch, add a line to `Changelog`, rerun the self-check, commit, push, then
  update the affected issue bodies to match.

### Implementer contract

`/to-implement` (or any agent building from the spec) follows these rules:

- Read the spec header plus the one feature being built. Not the other feature sections.
- Signatures and Red steps are the plan, not a cage. When the code shows a predefined
  signature is awkward, or a planned test would test imagined behaviour, the implementer
  may change it, if: requirements and scenarios still hold, no other feature's
  Interfaces break, and in the same commit it updates the spec's Interfaces or task text
  and adds a Changelog line `<date> (F<n>.T<n>): <what changed> — <why>`. Under
  `/to-implement` the red tests are locked: a change that needs a test changed goes back
  to the test writer as a dispute.
- It may not drop a scenario, weaken a Done when, or touch a Non-goals file. Those need
  the user.
- In each Green, write only the code the current test demands, even where Interfaces
  already show a later method.

## Never

- Never write implementation code, not even a stub or a probe kept in the repo.
- Never commit a spec to the default branch, or force-push.
- Never skip grilling, however clear the request seems.
- Never invent a requirement the user did not state or confirm. Ask instead.
- Never deviate from the default stack without the user's agreement.
- Never leave a feature without Model, Goal, Non-goals, Depends on, File map, scenarios
  and tasks.
- Never leave a task without Files, Red, Green, Verify and Done when.
- Never present or create issues from a spec that has not passed the self-check and the
  independent review.
- Never close or edit parent issues other than filling the epic's feature list.
