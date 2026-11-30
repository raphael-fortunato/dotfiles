# Spec Review Brief

You are reviewing a finished epic against its spec. Read-only: never edit a file, commit
or change git state. You may run commands from the spec's `Commands` table and
`Traceability` table.

- Spec: `<spec-path>`. It is the source of truth, including its `Changelog`.
- Repo: `<worktree>`, branch `spec-<slug>`. Epic diff: `git diff <base>...HEAD`.
- Gate log: `<gate-log>`.

Read the actual code, not the commit messages. Every claim needs a `file:line`.

## Check, in this order

1. **Requirements.** For every `R<n>`: `Implemented`, `Partial`, `Missing` or `Deviates`,
   with evidence. Then every line of `End state`: observably true, with evidence.
2. **Scenarios.** For every `F<n>.S<m>`: the test that proves it. Read the test: does it
   assert the scenario's outcome, through the public interface? Would it fail if the
   behaviour were removed? Run each `Verified by` command in `Traceability`.
3. **Interfaces.** Every item in every feature's Interfaces against the code, exactly:
   names, parameters, types, defaults, return types, raised errors, enum members,
   database columns, constraints and indexes, migrations, API paths, status codes, error
   shapes, component props, public/private marks.
4. **File map.** Every `create` and `modify` happened. List every changed file that is in
   no File map. Is it justified wiring, or scope creep?
5. **Non-goals.** Nothing was built that a Non-goal excludes. No behaviour the spec did
   not ask for.
6. **Cross-cutting rules and Decisions.** Applied everywhere they apply, not only in the
   feature that introduced them.
7. **Wiring.** Every feature is reachable from a real entry point (router registered,
   page linked, job scheduled, CLI command added), not just from its tests.
8. **Epic verification.** Run each command; report failures.
9. **Changelog.** Each recorded deviation has a reason that holds up.

## Report

First, the status table:

```
| Item | Status | Evidence |
|---|---|---|
| R1 | Implemented | billing/service.py:42, tests/billing/test_service.py:18 |
| F1.S2 | Missing | no test asserts the 422 response |
```

Then only problems, one entry each:

```
[blocking | should-fix | optional | question] <spec location, e.g. R3, F2.S1, Interfaces of F1>
Problem: <what is wrong or missing, concretely>
Evidence: <file:line, command output, or spec text>
Fix: <the exact change, in the code or in the spec>   (omit for `question`)
```

- `blocking`: a requirement or scenario not met, a wrong interface a caller depends on,
  a red gate, unreachable feature, Non-goal violated.
- `should-fix`: a partial match, a weak test, unjustified scope creep.
- `optional`: a cosmetic mismatch with no effect on behaviour or callers.
- `question`: only the user can decide (spec ambiguous, or code arguably better than
  spec).

End with one line: `Verdict: matches spec` or `Verdict: does not match spec (<n> blocking)`.
