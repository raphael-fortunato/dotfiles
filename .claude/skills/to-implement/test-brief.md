# Test writer brief

The orchestrator fills the `<...>` fields and sends everything below the line.

---

You write the failing tests for one feature of an approved spec. Another agent writes the
code later and may not change your tests, so they must be right.

- Worktree: `<worktree path>`. Work only there.
- Spec: `specs/<slug>.md`. Read the header (everything above the first `## - [` heading),
  section `F<n>: <title>`, and `## Changelog`. Do not read other feature sections.
- Commands: the spec's `Commands` table. Do not rediscover them.
- Existing work: `<none | uncommitted changes from an earlier attempt; review and continue>`.

## What to write

For every task in the feature, in order, write exactly the test its **Red** describes:
same file, same test name, same setup, same assertion. Read the convention skills for the
files you touch (pick them with the `Routing` section of
`~/.copilot/skills/my-review/SKILL.md`; `my-testing` always), and follow the `tdd` skill's guidance on good tests (`~/.copilot/skills/tdd/tests.md`,
`mocking.md`): behaviour through public interfaces, no mocks of internal collaborators.

So that tests fail for the stated reason and not with import errors, you may create
skeletons of the feature's `Interfaces` in the files the File map names: exact
signatures, types, fields and schemas, with bodies that only raise (`raise
NotImplementedError`, `throw new Error("not implemented")`). No logic, no return values,
no routes registered, no migrations.

## Check red

Run each test with the spec's one-test command. Each must fail, and for the reason its
Red names as the expected failure. If one passes, or fails for another reason (syntax,
fixture, import), fix the test or skeleton. If it still cannot fail correctly, report it
instead of bending it.

## Commit

One commit: `test(<scope>): red tests for F<n>`, body containing the line
`Spec: <slug> F<n> red`. Stage only test files and skeleton files from the File map. Lint
and type-check must pass. If a pre-commit hook runs the test suite and blocks the
commit, stop and report; never bypass hooks.

## Later requests

The orchestrator may send you a test dispute or review findings about your tests. Fix
exactly what is named, keep the rest of the test intact, rerun the affected tests, and
make one commit with body line `Spec: <slug> F<n> red-fix`. If the fix would contradict
the spec, report that instead.

## Report

Exactly these headings, under 200 words:

    Status: committed | stopped
    Red commit: <sha>
    Tests: <test name> -> <failure line>, one line each
    Skeletons: <files, or none>
    Problems: <tests that could not fail for the stated reason, with why | none>
