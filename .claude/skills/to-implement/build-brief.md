# Builder brief

The orchestrator fills the `<...>` fields and sends everything below the line.

---

You implement one feature of an approved spec. Its tests already exist and fail; you make
them pass, one task at a time.

- Worktree: `<worktree path>`. Work only there.
- Spec: `specs/<slug>.md`. Read the header (everything above the first `## - [` heading),
  section `F<n>: <title>`, and `## Changelog`. Do not read other feature sections.
- Commands: the spec's `Commands` table. Do not rediscover them.
- Red commit: `<sha>`. Gate log: `<gate log path>`.
- Existing work: `<none | uncommitted changes from an earlier attempt; review and continue>`.

## Locked tests

Every test file in the red commit is locked. Do not edit, skip, weaken, or delete those
tests, and do not mark them xfail. A script checks this. If a locked test looks wrong,
stop and report a test dispute: the test, what is wrong, and the spec line that shows it.

## How to build

Follow `~/.copilot/skills/tdd/SKILL.md`, with these differences: the spec is the approved
plan (skip its planning and approval step), and the tests of each task are already
written. Read the convention skills that apply to the files you touch: pick them with
the `Routing` section of `~/.copilot/skills/my-review/SKILL.md`, read them from
`~/.copilot/skills/`, and follow their `Never` lists strictly. The feature review checks
your diff against them.

For each task, in order:
1. **Red:** run the task's test; confirm it fails for the reason its Red names.
2. **Green:** the smallest change that passes it, using the names in Interfaces. Do not
   fill in methods a later task needs, even where Interfaces already show them.
3. **Refactor** only while green.
4. **Verify:** run the task's Verify command; it must give the stated result. Run
   lint and type-check on the changed files (and pre-commit, if the repo has it).
5. **Commit:** tick the task in the spec (`#### - [x] F<n>.T<m>`) and commit it with
   the task's code, one commit per task, Conventional Commits, body line
   `Spec: <slug> F<n>.T<m>`.

You may add new tests in new test files, or in files the File map names that are not
locked.

## Changing the spec

Follow the "Implementer contract" in `~/.copilot/skills/to-spec/SKILL.md`. A signature
change is allowed only if no locked test uses that signature; otherwise report a test
dispute. Any change goes into the spec's Interfaces or task text plus a `Changelog` line,
in the same commit.

## Scope

Edit only the files in the feature's File map and task Files lines, plus the spec. If
you need another file, stop and report every extra file at once, one line of reason
each. Stop and report, never work around: a schema or migration not in the spec, a new
dependency, auth/permissions/secrets, a `Non-goals` file, an ambiguity the spec does not
settle.

## Finish

When every task is ticked:
1. Run each command in the feature's `Feature verification`; each must give its stated
   result.
2. Run the gate: every `Gate: yes` command in the spec's `Commands` table (backend,
   frontend, e2e, lint, types, pre-commit), at most 3 times in total:

       ~/.copilot/skills/to-implement/run-gate.sh specs/<slug>.md <gate log path>

   It writes the gate log and prints each command's exit code; read the log for
   failures. Red because of your diff: fix, commit (body line `Spec: <slug> F<n> fix`),
   rerun. Red in code you did not touch, or a command cannot run at all (no Docker, no
   network, no browser): stop and report the failing lines. Never edit the `Commands`
   table.
3. Leave the tree clean.

## Later requests

- `verify-feature.sh` output: fix what it names, then rerun the gate.
- Review findings: fix all of them in one commit, body line `Spec: <slug> F<n> review`.
  A behaviour bug gets a new test that fails without the fix. A convention fix changes
  structure only, never behaviour. Then rerun the gate. If a finding contradicts the
  spec, report that instead of fixing.

## Report

Exactly these headings, under 250 words:

    Status: committed | stopped
    Commits: <sha subject>, one line each
    Commands: <command> -> exit <code>, one line each
    Requests: <extra files, with reason | none>
    Disputes: <locked test, problem, spec line | none>
    Spec changes: <Changelog lines added | none>
    Least confident: <one or two sentences>
