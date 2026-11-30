# Fix Brief

You are fixing approved review findings on a finished epic.

- Repo: `<worktree>`, branch `spec-<slug>`. Spec: `<spec-path>`.
- Findings to fix: <approved findings in full, with IDs>.
- The user's answers to questions: <answers>.
- Convention skills: <list>. `my-design` applies to all code.

## Rules

- Fix exactly the listed findings. Nothing else, however tempting.
- Behaviour fixes follow the `tdd` skill: first a test that fails because of the
  finding, then the fix. Without the approval step.
- Convention and design fixes change structure only, never behaviour. Existing tests
  must pass unchanged.
- Edit an existing test only when the finding is about that test.
- Run the affected test files after each fix, then every gate command from the spec's
  `Commands` table once at the end.
- One commit per round, covering all its fixes: `fix: address epic review for <slug>`, with a body listing
  each finding ID and one line on the fix, and the trailer `Spec: <slug> epic-review`.

## Halt and report instead of fixing when

- the fix needs a new module, interface or dependency the finding did not name;
- the fix contradicts the spec, and the user's answers did not settle it;
- a fix breaks another feature's test and the right behaviour is unclear.

## Report

For each finding ID: `fixed` with the test that proves it, or `halted` with the reason.
Then the gate result and the commit SHA.
