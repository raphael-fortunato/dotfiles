# Issue template

Title: `Fix: <the cause in one line>`. Fill every section; write `none` where nothing
applies. No placeholders left in the filed issue.

````markdown
## Bug

**Observed:** <what happens, concretely>
**Expected:** <what should happen>
**Trigger:** <steps, input, IDs, environment, version>
**Original ticket:** #<old>

## Root cause

<Two to five sentences: the defect and why it produces the symptom, in domain terms from
CONTEXT.md.>

**Where:** `path/to/file.py:123` (`function_name`)
**Since:** <commit or release that introduced it, or `always`>

### Evidence

1. <Log line, trace, query result or test output, redacted, with its source: command,
   file, request ID, timestamp.>
2. <Next artifact.>

### Ruled out

- <Candidate cause>: <evidence that excludes it>

## Fix spec

**Model:** <light | standard | deep>
**Goal:** <what is true after the fix>
**Non-goals:** <nearby behaviour and files that must not change>

### Acceptance scenarios

- **S1:** Given <state>, when <action>, then <outcome>. (the bug)
- **S2:** <a neighbouring behaviour that must keep working>

### File map

| Path | Action | What changes |
|---|---|---|
| `path/to/file.py` | modify | <one line> |
| `tests/test_file.py` | modify | Regression test for S1 |

### Interfaces

<Exact signatures, types and schemas, bodies as `...`. Changed items as `before` and
`after`. Write `none` when no interface changes.>

### Commands

| What | Command | Gate |
|---|---|---|
| One test | `<command>` | no |
| Full suite and checks | `<command>` | yes |

### Tasks

#### - [ ] T1: <regression test and fix>

**Files:** `tests/test_file.py`, `path/to/file.py`
**Red:** <test name and the assertion; it fails now with `<expected failure message>`>
**Green:** <the minimal change, naming the function from Interfaces>
**Verify:** `<command>` → <expected result>
**Done when:** S1 passes and S2 still passes.

#### - [ ] T2: <next cycle, if any>

### Verification

- Every `Gate: yes` command → exit 0.
- <How to confirm the original symptom is gone: command, request or log line.>
````
