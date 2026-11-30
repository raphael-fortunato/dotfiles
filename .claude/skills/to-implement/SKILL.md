---
name: to-implement
description: Use when the user invokes /to-implement with a spec written by /to-spec, to build its features in a worktree with test-first agents and a spec review after each feature.
disable-model-invocation: true
---

# To Implement

Builds a `/to-spec` spec to completion, one feature at a time, or until something only a
human can decide. This skill orchestrates; it never writes code or tests itself.

Per feature, three fresh agents:
1. **Test writer** writes the feature's tests from the spec's Red steps and commits them red.
2. **Builder** makes them green, task by task, with the `tdd` skill. It may not edit the
   red tests.
3. **Reviewer** checks the result against the spec, then against the convention skills.
   Every finding gets fixed.

Splitting tests from code stops the builder from weakening a test to get green.
`verify-feature.sh` enforces this; prose alone does not.

Usage: `/to-implement specs/<slug>.md`

## Tiers

Spawn each agent on a tier, never a hard-coded model: `light` = the runtime's small, fast
model; `standard` = its mid model; `deep` = its most capable model, reasoning effort high.
Test writer and builder run on the feature's `Model:`. Reviewers run on `standard`.
Epic fixers run on the highest `Model:` among the affected features.

## Files

- Briefs, same directory as this file: `test-brief.md`, `build-brief.md`,
  `review-brief.md`. Fill the `<...>` fields; send everything below the line.
- `verify-feature.sh`: the only proof a feature is done. `run-gate.sh`: runs every
  `Gate: yes` command in the spec's `Commands` table and writes the gate log. Both in
  the same directory.
- `/tmp/to-implement/<slug>/`: gate logs (`F<n>-gate.log`) and scratch notes. Never
  committed.

## The gate

After every feature, every test and check must pass: the gate is every `Gate: yes` row of
the spec's `Commands` table (backend, frontend, e2e, lint, types, pre-commit). It runs
whole, never a subset, and the feature is not done until it is green on the feature's
last commit. Only the user changes the `Commands` table.
- The spec is the only record in the repo: task and feature ticks, `Changelog`, `Status:`,
  `**BLOCKED**` markers. Every commit carries a trailer line `Spec: <slug> F<n>...` (see
  the briefs for the exact suffixes).

## Start

<step name="worktree">
Work in a worktree, never in the main checkout. `<repo>` is the repo directory name,
`<base>` the default branch (`git symbolic-ref --short refs/remotes/origin/HEAD`, else
`main`).

`/to-spec` pushed the spec on branch `spec-<slug>`; this run may be on another machine.

- `git fetch origin` first.
- Worktree `../<repo>-<slug>` exists, clean, on `spec-<slug>`: reuse it,
  `git pull --ff-only`, and run `reconcile`.
- No worktree, branch exists locally or as `origin/spec-<slug>`:
  `git worktree add ../<repo>-<slug> spec-<slug>` (git creates the tracking branch), then
  `git pull --ff-only`.
- No branch anywhere: halt; the spec must come from `/to-spec` first.
- Worktree on another branch, dirty outside the active feature's files, or local and
  remote branch diverged: halt and show `git worktree list`, `git status` or
  `git log --oneline --left-right HEAD...@{u}`.
- `specs/<slug>.md` must be committed on the branch; otherwise halt.

Every later path and command is relative to the worktree.

Push (`git push -u origin spec-<slug>`) after the start commit, after each feature's
`record`, after a halt commit and at the end of the epic, so another machine can resume.
A rejected push means someone else pushed to the branch: halt. Never force-push.
</step>

<step name="load">
Read the spec header (everything above the first `## - [` feature heading) and the
feature headings with their `Depends on:` and `Model:`. Do not read feature bodies.

Refuse to start when `Status:` is `draft`, or an unchecked `Open questions` box blocks an
unticked feature. `Status: in-progress` or `blocked`: run `reconcile`.
</step>

<step name="reconcile">
A previous run stopped. Ticked features are done. For the first unticked feature:
- Its start ref is the parent of its red commit (`git log --grep "^Spec: <slug> F<n> red$"`).
  No red commit: start it fresh.
- A `**BLOCKED**` marker: show it, ask the user for a ruling, write the ruling to
  `Changelog`, remove the marker, commit, continue.
- Uncommitted changes inside the feature's File map: hand them to the next agent of that
  feature as existing work. Anything else dirty: halt and show `git status`.
Resume at the phase the commits show: no red commit → tests; red but unticked tasks →
build; all tasks ticked → verify.
</step>

<step name="preflight">
Once per run:
1. Install dependencies in the worktree with the project's own tooling (Makefile target,
   `uv sync`, `npm ci`, playwright browsers, ...). Copy untracked env files the
   `Commands` need (e.g. `.env`) from the main checkout. Never commit them. Start the
   services the gate needs (database, containers) if its commands do not start them.
2. Refuse to start if the `Commands` table has no `Gate` column or no `Gate: yes` row;
   ask the user to add one.
3. Set `Status: in-progress`, commit `docs(spec): start <slug>` with trailer
   `Spec: <slug> start`.
4. Run the gate once on this commit into `/tmp/to-implement/<slug>/baseline-gate.log`.
   Red: halt and show the failing lines; the run never starts on a red base.
5. Report the unticked features in order.
</step>

## The loop

Repeat until every feature is ticked or the run halts.

<step name="select">
The first unticked feature in file order. Every feature in its `Depends on:` must be
ticked; if not, halt (the spec is misordered). Record the start ref (`git rev-parse HEAD`).
</step>

<step name="tests">
Dispatch the test writer with `test-brief.md`. Keep it alive until the feature is ticked;
it owns the red tests.

Check its report: one red commit exists, and every test failed for the reason its task's
Red expected. A test that passed already, or failed for another reason, goes back to the
test writer once; still wrong: halt.
</step>

<step name="build">
Dispatch a fresh builder with `build-brief.md`. Handle what it reports back:
- **File request** for wiring, a test helper, generated types or a migration rename:
  routine. Add the path to the feature's File map, add a `Changelog` line, commit with
  trailer `Spec: <slug> F<n> amend`, send the builder on.
- **Test dispute:** read the test and the spec. Test contradicts the spec: send the
  dispute to the test writer, which fixes it in a `red-fix` commit. Test matches the
  spec: tell the builder to make it pass. Unclear: halt.
- Anything in `What needs a human`: halt.
</step>

<step name="verify">
Run, and trust only its output:

    ~/.copilot/skills/to-implement/verify-feature.sh specs/<slug>.md <slug> <n> <start-ref> /tmp/to-implement/<slug>/F<n>-gate.log

Fail: send the output to the builder once (`write_agent`). Fails again: halt.
</step>

<step name="review">
Dispatch a fresh reviewer with `review-brief.md`. `Verdict: pass` with no findings: go to
`record`.

Otherwise route every finding; none is skipped:
- Findings in red test files → the test writer, one `red-fix` commit.
- All other findings → the builder, one commit with trailer `Spec: <slug> F<n> review`.
- `question` findings → ask the user, write the answer to `Changelog`, then route the
  resulting fix.
The builder then reruns the gate, and `verify` runs again.

Then one more fresh reviewer, told to check only that the previous findings are resolved
and that the fix commits broke nothing. Findings again: halt. Never a third round.
</step>

<step name="record">
Tick the feature heading (`## - [x] F<n>`). Commit `docs(spec): F<n> done`, trailer
`Spec: <slug> F<n> done`. If the feature has an `**Issue:** #<n>` line:
- close it: `gh issue close <n> --comment "Built on spec-<slug> in <first>..<last>; review passed."`
  (`glab issue close` on GitLab)
- tick it in the epic issue body: `- [ ] #<n>` → `- [x] #<n>` via `gh issue edit <epic> --body-file`.

Print one line: `Progress: <done>/<total> — F<n> <title> done <sha>`. Then end the test
writer and builder; the next feature gets fresh agents.
</step>

## End of epic

1. Run every command in `Epic verification` and every `Verified by` command in
   `Traceability`. Failures: one fresh fixer with all failing output, one commit with
   trailer `Spec: <slug> epic-fix`, rerun only what failed. Still failing: halt.
2. Set `Status: done`. If `specs/000-baseline.md` exists, append under
   `## Built since baseline` (create the heading if missing):
   `- <date> <spec title> (specs/archive/<slug>.md): <one line on what now exists>`.
   `git mv specs/<slug>.md specs/archive/<slug>.md`. Commit `docs(spec): finish <slug>`.
3. Update the epic issue's spec link to the archive path.
4. Push, then open one PR into `<base>` (`gh pr create` / `glab mr create`) titled with
   the spec title. Body: Goal, the features with `#<issue>` refs, the verification
   commands with results, `Closes #<epic>`, and a last line
   `Review with /review-epic <slug>`. A PR for the branch already exists: update its body.
5. Remove the worktree from the main checkout: `git worktree remove ../<repo>-<slug>`.
   The branch stays. Only when clean; never force it.
6. Report: features done, commits, Changelog lines added during the run, the PR link or
   the branch name. Suggest `/review-epic <PR number>` before merging.

## What needs a human

Halt for these and nothing else:
- a schema or migration change, or a new dependency, the spec does not contain
- a change to auth, permissions, or secrets
- dropping a scenario, weakening a `Done when`, or touching a `Non-goals` file
- a choice between two defensible approaches the spec does not settle
- a test dispute the spec does not settle
- any second failure: verify, red check, second review, epic fix
- the gate still red after 3 runs in one builder session, or red on the base commit

To halt: leave the feature unticked, put a marker under its heading, set
`Status: blocked`, commit the spec with trailer `Spec: <slug> F<n> blocked`, and report.

    **BLOCKED**: <what needs deciding, one or two sentences>
    Attempted: <what was tried>
    Last output: <the relevant lines only>

Uncommitted work stays in the worktree for `reconcile`.

## Never

- Never write code, tests or fixes in this context. Always dispatch.
- Never reuse an agent across features, or reuse a reviewer.
- Never let the builder edit red tests. Disputes go through `build`.
- Never tick a feature before `verify-feature.sh` passes and the review is resolved.
- Never skip a review finding.
- Never work in the main checkout, force-push, or remove the worktree on a halt.
- Never continue past a halt to other features.
