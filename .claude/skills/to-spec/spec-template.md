# Spec template

The exact shape of `specs/<slug>.md`. Section order and field names are fixed so
`/to-implement` can parse them. Angle brackets are placeholders; everything else is literal.

## Rules

- IDs: requirements `R<n>`, features `F<n>`, scenarios `F<n>.S<n>`, tasks `F<n>.T<n>`.
  Never renumber after issues exist; append. A dropped requirement stays, struck through,
  with a Changelog line.
- Traceability: each scenario names the requirements it proves; each task names the
  scenarios it covers; the `Traceability` table at the end collects both.
- Checkboxes: on feature headings and task headings only. Nowhere else.
- `Model:` is required on every feature, one tier, chosen by where the difficulty lies.
  `/to-implement` maps the tier to a model.
  - `light`: closely copies an existing `Pattern:` file; little new logic.
  - `standard`: everything that is neither light nor deep. The default.
  - `deep`: the difficulty is reasoning: concurrency, idempotency, retries, recovery,
    races, migrations of existing data, auth or permissions.
- Tasks run in file order. Each task is one TDD cycle: one failing test, the minimal code
  to pass it, then refactor (see the `tdd` skill). 2 to 8 tasks per feature.
- Each feature section is self-contained: header + that section is all an implementer
  reads. Shared rules, commands and types live in the header, not in another feature.
- The first task of every feature is its tracer bullet: the thinnest test that runs
  through every layer the feature touches.
- Interfaces hold signatures, types and schemas only. Bodies are `...`. No logic. Every new
  or changed item in the File map appears there, in full:
  - **Classes:** name, base classes, every field with type and default, every public
    method signature.
  - **Functions:** full signature with parameter types, defaults and return type, plus
    the exceptions it raises.
  - **Types:** enums with all members, type aliases, TypedDicts/interfaces with all fields.
  - **Database:** table, every column with type, nullability and default, primary/foreign
    keys, unique constraints, indexes. Migrations named by purpose, not numbered.
  - **API:** method and path, query/path params with types, request body schema,
    response schema per status code, error shape per status code.
  - **Frontend:** component props type, hook signatures, route paths.
  - **Boundaries:** each boundary Protocol/type with its methods, the adapter that
    implements it, and the test fake. Tests use the fake, never a mock of internals.
  - **Visibility:** mark each item `public` (the module's API) or `private`. Python
    private names start with `_`.
  - **Domain:** value objects with their validation rules, entities with their domain
    methods, and the errors each raises. Names from `CONTEXT.md`.
  - **Changed items:** show the current signature, then the new one, labelled
    `before` and `after`.
- `Pattern:` points at an existing file to copy the shape of. Prefer it to prose.
- Commands come from the codebase research. Write them out in full; no aliases.

## Template

````markdown
# <Epic title>

> Status: draft | ready | in-progress | done
> Created: <YYYY-MM-DD>
> Epic: #<n>

## Goal

<2–3 sentences: what this epic achieves and for whom.>

## Non-goals

- <Thing a reader would assume is included and is not.>
- <Module, file or behaviour that must not be changed by any feature.>

## Requirements

One testable statement each. Every Goal sentence and End state line maps to at least one.
- **R1:** <e.g. "An authenticated user can download their invoices as CSV.">
- **R2:** <e.g. "The export only contains invoices issued on or after `since`, when given.">

## End state

When this epic is done, all of these are true and checkable:
- <Observable fact, e.g. "A user can export invoices as CSV from /invoices".> (R1)
- <Observable fact, e.g. "`GET /api/v1/invoices/export?since=2026-01-01` omits older invoices".> (R2)
- Every `Gate: yes` command in `Commands` exits 0.

## Context

<What exists today in the area, with paths. Why the change is needed. 3–6 lines.>

## Decisions

- <Decision> — <why>. (Stack choices for greenfield go here with rejected options.)

## Cross-cutting rules

Only rules this epic needs. One line each.
- Time: <e.g. store UTC aware datetimes; display in user's `tz` setting>
- Idempotency: <what identifies a repeat; what a retry returns>
- Pagination: <cursor or offset; default and max page size>
- Errors: <error response shape and status codes>
- Auth: <who may call what>

## Commands

Existing repos: copied from the Makefile / package scripts / pyproject. Greenfield: the
commands settled in stack research; F1's last task proves each one runs.

`Gate: yes` rows run after every feature, all of them, and must all pass: they cover
every test suite and check the repo has (backend, frontend, e2e, lint, types,
pre-commit). Single-target rows are `no`. Escape a pipe inside a command as `\|`.

| Purpose | Command | Gate |
|---|---|---|
| Backend tests | `<e.g. uv run pytest>` | yes |
| Frontend tests | `<e.g. npm --prefix frontend test>` | yes |
| E2E | `<e.g. npx playwright test>` | yes |
| Lint | `<command>` | yes |
| Typecheck | `<command>` | yes |
| Pre-commit | `<e.g. pre-commit run --all-files>` | yes |
| One test file | `<e.g. uv run pytest path/to/test_file.py>` | no |
| One test | `<e.g. uv run pytest path/to/test_file.py::test_name>` | no |

## Open questions

- [ ] <question> (blocks: F<n>)

---

## - [ ] F1: <Feature title>

**Issue:** #<n>
**Type:** AFK | HITL
**Model:** light | standard | deep — <one-line reason>
**Depends on:** none | F<n>, F<n>
**Pattern:** `<path/to/existing/example>` — <what to copy from it>

### Goal

<One or two sentences: the user-visible capability this slice delivers.>

### Non-goals

- Do not modify `<path>` — <reason>.
- Do not add <behaviour>; that is F<n> / out of scope.

### Acceptance scenarios

- **F1.S1** (R1): Given <state>, when <action>, then <observable result>.
- **F1.S2** (R2): Given <state>, when <action>, then <observable result>.

### File map

| Path | Action | What changes |
|---|---|---|
| `billing/domain.py` | modify | Add `Invoice.exported_at: datetime \| None` and `Invoice.mark_exported(at)` |
| `<path/to/migrations/>` | create | Migration `add_invoice_exported_at` (builder numbers it) |
| `billing/repository.py` | modify | `InvoiceRepository.list_for_user` gains `since` |
| `billing/queries.py` | modify | `PgInvoiceRepository.list_for_user` filters on `since` |
| `billing/service.py` | create | `export_invoices()` |
| `billing/router.py` | modify | Add `GET /api/v1/invoices/export` |
| `tests/billing/fakes.py` | modify | `FakeInvoiceRepository.list_for_user` filters on `since` |
| `tests/billing/test_service.py` | create | Tests for `export_invoices()` using the fake |

### Interfaces

```python
# billing/domain.py  public
@dataclass
class Invoice:  # entity, existing fields unchanged
    exported_at: datetime | None = None  # added
    def mark_exported(self, at: datetime) -> None: ...
    # raises: InvoiceAlreadyExportedError when exported_at is set
```

```python
# billing/service.py  public
async def export_invoices(invoices: InvoiceRepository, user_id: UUID, since: date | None = None) -> bytes: ...
# raises: InvoiceNotFoundError when the user has no invoices
def _to_csv_row(invoice: Invoice) -> str: ...  # private
```

```python
# billing/repository.py  public, boundary
class InvoiceRepository(Protocol):
    # CHANGED
    # before
    async def list_for_user(self, user_id: UUID) -> list[Invoice]: ...
    # after
    async def list_for_user(self, user_id: UUID, since: date | None = None) -> list[Invoice]: ...
# adapter: billing/queries.py  PgInvoiceRepository(session: AsyncSession)
# fake:    tests/billing/fakes.py  FakeInvoiceRepository(invoices: list[Invoice])
```

```python
# billing/schemas.py  public
class InvoiceExportParams(BaseModel):
    since: date | None = None

class ExportFormat(StrEnum):
    CSV = "csv"
```

```http
GET /api/v1/invoices/export?since=2026-01-01
  query: since: date (ISO 8601), optional
200 text/csv            body: header `id,number,amount,issued_at` + one row per invoice
401 {"detail": str}     when unauthenticated
422 {"detail": [...]}   when `since` is not a date
```

```sql
-- table invoices: add column + index
exported_at TIMESTAMPTZ NULL DEFAULT NULL
CREATE INDEX ix_invoices_user_id_exported_at ON invoices (user_id, exported_at);
```

```ts
// <path/to/ExportButton.tsx>
type ExportButtonProps = { since?: string; onDone?: () => void };
```

### Tasks

#### - [ ] F1.T1: <behaviour, phrased like the test name>

**Covers:** F1.S1
**Files:** `<test file>`, `<impl file>` (1–3 files)
**Red:** In `<test file>` write `<test_name>`: given <setup>, when <call>, assert <exact
outcome>. Expected failure before Green: <e.g. `ImportError: export_invoices`, or
`AssertionError: 404 != 200`>.
**Green:** <The minimal change, naming the function/route from Interfaces. Nothing the
test does not demand.>
**Verify:** `<one-test command>` → exit 0.
**Done when:** the test above passes and `<one-test-file command>` exits 0.

#### - [ ] F1.T2: <next behaviour>

...

### Feature verification

- Every `Gate: yes` command in `Commands` → exit 0.
- `<command exercising the scenario, e.g. curl or an e2e spec>` → <expected output>.

---

## - [ ] F2: <Feature title>

...

---

## Epic verification

- Every `Gate: yes` command in `Commands` → exit 0.
- `<E2E command>` → exit 0.
- <Each End state line, as the command that checks it.>

## Traceability

| Req | Scenarios | Tasks | Verified by |
|---|---|---|---|
| R1 | F1.S1 | F1.T1, F1.T3 | `<one-test or e2e command>` |
| R2 | F1.S2 | F1.T2 | `<command>` |

## Changelog

- <YYYY-MM-DD>: Spec written.
````
