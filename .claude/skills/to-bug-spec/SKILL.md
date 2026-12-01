---
name: to-bug-spec
description: Use when the user invokes /to-bug-spec with a bug ticket (issue number or URL), or asks to investigate a bug, find its root cause and write a fix spec as a new issue.
disable-model-invocation: true
---

# To Bug Spec

Turns a bug ticket into a confirmed root cause and a fix spec, filed as a new issue that
replaces the ticket. Writes no fix code. The new issue is detailed enough for a weaker
agent to fix test-first with the `tdd` skill.

Usage: `/to-bug-spec <issue number or URL>`.

A root cause that is only plausible is a guess. A guess never becomes a spec.

## 1. Read the ticket

Detect GitHub or GitLab from `git remote get-url origin`; use `gh` or `glab`.
`gh issue view <n> --comments`; follow linked issues, PRs, and attached logs or traces.
Read `CONTEXT.md` for domain terms. Search open and closed issues for the same symptom;
a duplicate of an open issue: tell the user and stop.

## 2. Is it clear enough?

Write down, from the ticket and its links:

- **Observed** vs **Expected** behaviour
- the **trigger**: steps, input, user or record IDs, time, environment, version
- the **evidence**: error text, log line, trace, screenshot, request ID

Fill gaps from logs and code first. What only a person knows, ask with `ask_user`, in
one batch, at most 5 questions, each with the likely answers as options. Typical gaps:
the exact steps, which environment, when it started, whether it is always or sometimes,
what the user expected. After the answers, still unclear: one more batch, then stop and
post the open questions as a comment on the ticket. Create nothing.

## 3. Gather evidence

Delegate wide reads (large logs, many files) to an `explore` subagent with a bounded
question; read the cited lines yourself afterwards.

- **Logs.** Use whatever the ticket or repo points to: application logs, `docker logs`,
  `gh run view --log-failed`, a cloud or error-tracker CLI that is installed. Filter on
  the request, user or record ID and the time window. No access: ask the user how to
  get the logs; do not proceed on code reading alone when logs exist.
- **Code.** Trace from the symptom to the code that produces it, through each layer.
  `git log` and `git blame` on the suspect lines: when did it start, what changed?
- **Reproduce** when it is cheap: a failing test, a script or a request that shows the
  symptom. A reproduction is the strongest evidence.
- Temporary logging or probes are allowed. Revert them; the tree ends clean.

Follow the `systematic-debugging` skill: no fix before the cause.

## 4. Confirm the root cause

List at least two candidate causes. For each, state what you would observe if it were
true, then look for exactly that. Eliminate candidates with evidence, not with plausibility.

The root cause is **confirmed** only when all four hold:

1. It names `file:line` and the mechanism: why that code produces the symptom.
2. At least one observed artifact matches the mechanism: a log line or trace, a query
   result, a failing test or script output, a recorded value. Reading code is not an
   artifact.
3. It explains every symptom in the ticket, including when it does not happen.
4. Each other candidate is ruled out by named evidence.

It is the cause, not a symptom: ask why until the answer is a defect in our code or
config. "Null pointer in X" is a symptom; "X receives null because `Y` returns early
without validating" is a cause.

Not confirmed: go back to step 3 or ask the user for what is missing (more logs,
access, a reproduction). Stuck after two rounds: post a comment on the ticket with the
evidence so far, the eliminated candidates and what is needed, and stop. Create no issue,
and never close the ticket.

## 5. Write the fix spec

Fill `issue-template.md` (same directory). The bar: an agent that never saw this
conversation can fix the bug test-first from the issue alone.

- Interfaces follow the exact-shape rules in `~/.copilot/skills/to-spec/spec-template.md`
  (full signatures, types, schemas; `before` and `after` for changed items).
- Tasks are TDD cycles. The first Red is the regression test that reproduces the bug and
  fails for the stated reason. Fewer tasks than a feature: usually 1 to 4.
- Fix the cause, not the symptom, and nothing else. Non-goals fences the nearby code.
- Follow `my-design` and the language convention skills for the touched files.
- Every command is real: read the Makefile, package scripts or pyproject.
- Redact secrets, tokens and personal data from every log excerpt.

Also give a `Model:` tier (`light`, `standard`, `deep`) as in the `to-spec` template.

## 6. Verify the evidence

Dispatch a fresh, read-only subagent on `standard` with only the drafted issue body and
the repo. It re-checks every cited `file:line` and re-runs every cited command, and
reports for each claim `holds`, `fails` or `cannot check`, plus any step where it would
have to guess. It does not see this conversation.

Fix every failure in the draft. A claim that fails twice: the root cause is not
confirmed; return to step 4.

## 7. File and close

1. `gh issue create` the new issue, titled `Fix: <the cause in one line>`, label `bug`
   (create a missing label first), body from the template, ending with `Replaces #<old>`.
2. Comment on the old ticket: `Root cause found and a fix spec written in #<new>.
   Continuing there.` plus the one-line cause.
3. Close the old ticket as not planned (`gh issue close <old> --reason "not planned"`;
   `glab issue close` on GitLab).
4. Report: both issue numbers, the root cause in two sentences, the evidence it rests
   on, and the next step: `/tdd` on the new issue.

## Never

- Never write or commit fix code, or leave probes, debug logging or scratch files behind.
- Never present a guess as a root cause, or file a spec for an unconfirmed one.
- Never close the old ticket before the new issue exists and links to it.
- Never close or modify the ticket when stopping unconfirmed, other than commenting.
- Never ask a question the logs or code can answer.
- Never paste secrets, tokens or personal data into an issue or comment.
