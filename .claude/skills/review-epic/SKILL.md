---
name: review-epic
description: Use when the user invokes /review-epic on an epic PR or branch built by /to-implement, to review the whole epic against its /to-spec spec and the coding conventions before merging.
disable-model-invocation: true
---

# Review Epic

Two fresh `deep` reviewers read the whole epic branch, in parallel and read-only. The
spec reviewer asks "was everything built as the spec says?" The code reviewer asks "is
the code correct, safe, fast enough, well tested and written to the conventions?" The
per-feature reviews in `/to-implement` saw one feature at a time; this review looks for
what only shows across the whole epic. This skill orchestrates; it never reviews or
fixes code itself.

Usage: `/review-epic <PR number | slug>`. Normally the PR `/to-implement` opened.
Nothing given: list open PRs from `spec-*` branches and ask which.

## Tiers

Spawn each agent on a tier, never a hard-coded model: `light` = the runtime's small, fast
model; `standard` = its mid model; `deep` = its most capable model, reasoning effort
high. Both reviewers run on `deep`. The fixer runs on the highest `Model:` among the
features its findings touch.

## Files

Same directory: `spec-review-brief.md`, `code-review-brief.md`, `fix-brief.md`. The gate
runner is `~/.copilot/skills/to-implement/run-gate.sh`.

## 1. Locate

- PR: given a number, `gh pr view <n> --json headRefName,baseRefName,state`; the branch
  is `spec-<slug>`. Given a slug, find the open PR with `gh pr list --head spec-<slug>`
  (`glab mr` on GitLab). No PR: review the branch anyway against the default branch,
  and say so in the report.
- `git fetch origin`. Branch `spec-<slug>` missing locally and on origin: stop.
- Checkout: the worktree that has the branch (`git worktree list`), updated with
  `git pull --ff-only`. None: `git worktree add ../<repo>-<slug> spec-<slug>` and note
  that you created it. Diverged from origin: stop and show both sides.
- Spec: `specs/<slug>.md`, else `specs/archive/<slug>.md`, read on the branch.
- Base: `git merge-base origin/<PR base> HEAD`.
- The tree must be clean. Otherwise stop: the user has work in progress.
- Unticked features or tasks in the spec: tell the user the epic is unfinished and ask
  whether to review it anyway.

## 2. Gate

Run `run-gate.sh <spec> <tmp>/review-gate.log` in the worktree. A red gate is not a
reason to stop: the log goes to both reviewers, and every failing command becomes a
`blocking` finding.

## 3. Review

Dispatch both reviewers in one response, each a fresh read-only agent on `deep`, with its
brief filled in:

- **Spec reviewer** (`spec-review-brief.md`): spec path, worktree path, base ref, gate log
  path.
- **Code reviewer** (`code-review-brief.md`): the same, plus the convention skills that
  apply. Take them from the Routing section of `~/.copilot/skills/my-review/SKILL.md`
  applied to `git diff --name-only <base>...HEAD`. `my-design` always applies.

Neither sees this conversation, the per-feature review results or the other reviewer's
report.

## 4. Collect

Merge both reports.

- Drop exact duplicates; when both reviewers raise one problem, keep the stronger
  severity and both pieces of evidence.
- Drop any finding with no `file:line` or spec-location evidence. Drop a convention
  finding without a verbatim rule quote.
- A deviation already recorded in the spec's `Changelog` with a reason is not a finding
  unless the reviewer argues the reason is wrong.

Present to the user, verdicts first, then the requirement status table from the spec
reviewer, then findings grouped `blocking`, `should-fix`, `optional`, each with an ID
(`E1`, `E2`, …), location, problem and proposed fix. Then `question` items.

Ask the user which findings to fix (multi-select; default all `blocking` and
`should-fix`), and for each `question`, the answer. A finding the user rejects as "the
spec is wrong" becomes a Changelog line in the spec, with the user's reason.

## 5. Fix

Only approved findings. Skip this step when none are approved.

1. Dispatch one fresh fixer with `fix-brief.md`, the approved findings in full and the
   user's answers. It makes one commit per round, with trailer `Spec: <slug> epic-review`.
2. Run the gate again. Red: send the failing output back to the same fixer, once. Still
   red: halt and report.
3. Dispatch one fresh reviewer on `standard`, read-only, with the approved findings and
   `git diff <pre-fix>..HEAD`: is each finding resolved, and did the fix introduce a new
   problem? Unresolved or new `blocking`: one more fixer round, then the check again.
   Still failing: halt and report. Never a third round.

Spec changes (Changelog lines, corrected Interfaces after a user ruling) go in a separate
commit: `docs(spec): epic review for <slug>`.

## 6. Log

Append one line per approved and per rejected finding to `specs/review-findings.log.md`,
in the format in the "Log findings" section of `~/.copilot/skills/my-review/SKILL.md`,
with `<slug> epic` in the slug field. Commit with the spec changes.

## 7. Report

Begin with `CLEAN` or `FINDINGS`. Then: both verdicts, counts per severity, what was
fixed (commit SHAs), what was rejected and why, the final gate result.

Push the fix and spec commits (`git push`). A rejected push means someone else pushed:
stop and report; never force-push. Post the report as a comment on the PR
(`gh pr comment <n> --body-file`), with the finding IDs, what was fixed with SHAs and
what was rejected. If the review created the worktree, remove it when the tree is clean.

## Never

- Never let a reviewer edit files or see the other reviewer's report.
- Never fix a finding the user did not approve, or an `optional` one by default.
- Never let the fixer edit a test to make it pass, unless the approved finding is about
  that test.
- Never force-push, or push before the gate is green.
- Never invent findings to justify the run; `CLEAN` is a valid result.
