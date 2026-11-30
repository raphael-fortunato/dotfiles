---
name: end-of-epic-review
description: Review a finished epic branch against its plan spec in specs/ and the code-review criteria, using a claude-opus-5.5 subagent at high reasoning effort. Checks that everything the spec says was implemented, and reports gaps. Use when the user invokes /end-of-epic-review or asks for an end-of-epic review, final epic review, or to verify an epic matches its plan.
---

# End of Epic Review

**Usage:** `/end-of-epic-review <spec-name>` (for example `closed-beta-readiness`). Defaults to the epic branch vs `main`.

## Workflow

### 1. Gather inputs

- [ ] Read the plan spec at `specs/<spec-name>.md`. If no name is given, list `specs/` and ask which epic.
- [ ] Read `CONTEXT.md` and `docs/adr/` if present.
- [ ] Get the diff: `git diff main...HEAD --stat` and the full diff for the epic branch.
- [ ] Note any spec items with no matching commit (`git log main..HEAD --oneline`).

### 2. Run the review subagent

Spawn one `general-purpose` subagent, mode `sync`, with `model: claude-opus-5.5` and `reasoning_effort: high`. Give it the full context, not a pointer:

```
You are reviewing a finished epic in the repo at <REPO_ROOT>, branch <BRANCH> vs main.

Spec (source of truth): <full text of specs/<spec-name>.md>
Domain language: <CONTEXT.md contents>
Diff: <diff or file list with paths to read>

Task 1, implementation correctness: for every requirement, feature, and acceptance criterion in the spec, decide Implemented / Partial / Missing / Deviates. Cite file:line. Flag behaviour the spec does not ask for.
Task 2, code-review criteria: acceptance coverage, architectural alignment (layers, dependency direction, ports/adapters, ADRs), security (secrets, input validation, authz, sensitive logs), clean code, performance hot paths, test coverage of each criterion, and doc updates.

Read the actual code; do not rely on commit messages. Do not edit files.
Return: a table of spec items with status and evidence, then findings grouped by severity (blocker / major / minor) with file:line, then a one-line verdict: ready to merge or not.
```

### 3. Report

- [ ] Present the subagent's report in chat, unchanged in substance, under 100 words of your own framing.
- [ ] Do not fix anything unless the user asks. Offer to fix blockers.
- [ ] If the verdict is "not ready", list the blockers first.

## Notes

- Opus at high effort is slower and costs more than the default model. Run it once per epic, at the end.
- The subagent is read-only by instruction; the parent agent makes no edits during the review.
