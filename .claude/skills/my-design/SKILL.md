---
name: my-design
description: Design conventions for this codebase, for all languages. Covers domain-driven design, deep modules, single responsibility and the rest of SOLID, interfaces at boundaries, dependency injection, reuse, extensibility, and keeping it simple. Read before designing, writing or modifying any code, and before writing the Interfaces of a spec.
---

# Design

The code is organised around the business domain, in deep modules: each hides a lot of
logic behind a small interface. Inside a module, small units with one job each. Between
modules and at the edge of the process, interfaces. Simple beats clever: every
abstraction must pay for itself today. Language-specific rules live in `my-python`,
`my-cpp` and `my-nextjs`; this skill wins where they would allow a design it forbids.

## Domain language

- `CONTEXT.md` is the glossary (`CONTEXT-MAP.md` when the repo has several domain
  areas, called bounded contexts; see the `grill-me` skill). Module, type, function,
  route and table names use its terms exactly. No synonyms, no technical stand-ins:
  `Invoice`, not `BillingRecord` or `InvoiceData`.
- A new domain term is added to `CONTEXT.md` in the same change that introduces it.
- Code reads like the business rule it implements: `invoice.mark_paid(payment)`, not
  `update_status(invoice_id, 3)`.

## Modules by domain

- Top-level modules are bounded contexts or domain concepts (`billing/`, `ordering/`),
  not technical layers (`services/`, `models/`, `utils/`). Layers live inside a module.
- A module owns its data. Other modules use its public interface; they never import its
  internals or query its tables directly.
- Between bounded contexts, pass IDs and plain values, not each other's entities.
- New code uses this layout. Existing code keeps its layout unless a spec migrates it;
  extend it in its current shape.

<example name="python-domain-module">
  billing/
    __init__.py     public API only: what other modules may import
    domain.py       entities, value objects, domain errors
    service.py      use cases; takes the repository Protocol as a parameter
    repository.py   InvoiceRepository Protocol
    queries.py      SQL adapter implementing it, plus logic-free reads
    schemas.py      API request and response models
    router.py       FastAPI routes
</example>

Frontend: `features/<domain>/` (see `my-nextjs`).

## Deep modules

A module's public interface is small and its implementation large (see
`~/.copilot/skills/tdd/deep-modules.md`). Callers should learn little to get a lot.

- Few public functions, simple parameters, sensible defaults. Hide sequencing,
  validation, retries and edge cases inside.
- Public surface is explicit: Python marks internals with a leading `_`; TypeScript
  exports only the public API from the module's entry file.
- A function or class that only forwards to another is shallow: merge it into its
  caller or its callee.
- Single responsibility and deep modules do not conflict: many small private functions,
  one small public surface.

## Domain model

Use only the pieces the domain needs; no pattern for its own sake.

- **Value objects:** immutable, compared by value, valid on construction (`Money`,
  `EmailAddress`, `DateRange`). Use one instead of a primitive whenever a value has
  rules or a unit.
  Python: `@dataclass(frozen=True)` or a frozen Pydantic model, validated in
  `__post_init__` or a validator.
- **Entities:** have an identity and enforce their own rules. State changes go through
  named domain methods on the entity (`invoice.mark_paid(payment)`), not by setting
  fields from outside. Python: a dataclass or Pydantic model with methods; no I/O in them.
- **Aggregates:** a cluster changed together and saved as one unit through its root.
  Rules spanning the cluster live on the root. Refer to other aggregates by ID.
- **Repositories:** one per aggregate, a boundary interface (below) speaking domain
  types, never rows or ORM objects. A service with business logic reaches the database
  only through a repository. A logic-free read (fetch by ID, plain filter) may call the
  queries module directly from the router.
- **Domain services:** plain functions for rules that belong to no single entity.
- Domain events, CQRS and event sourcing only when the spec asks for them.

## Single responsibility

A function, module or component has one reason to change. Test: describe it in one
sentence without "and". If you cannot, split it.

- Keep I/O, business rules and formatting in separate functions. A business rule takes
  values and returns values; it does not fetch or save.
- A module owns one concept (`invoices/queries.py`, `invoices/pricing.py`), not one
  layer of everything.
- A React component either fetches/arranges data or renders it, not both.

## Interfaces at boundaries

A boundary is anything outside the process or outside our control: database and other
storage, external APIs, LLMs, queues, email, the file system, the clock, randomness.

- Every boundary is reached through an interface, defined by the side that uses it, and
  named for what the caller needs (`InvoiceStore`, `Mailer`, `Clock`), not for the tool
  (`PostgresHelper`).
- Python: `typing.Protocol`. Implementations do not inherit from it; they just match it.
  TypeScript: a `type` or `interface` for the dependency. C++: a pure virtual class
  (see `my-cpp`).
- The concrete implementation lives in one adapter module. Business code imports the
  interface, never the adapter, and never the vendor SDK.
- Tests use a small fake implementing the same interface, not a mock of internals.

Inside the domain, add an interface only when a second implementation or a test fake
needs it now. Never for a possible future one.

## Dependency inversion

Dependencies are passed in, never reached for. A function receives the store, client or
clock it uses as a parameter; it does not construct it or import a global instance.
Construction happens once, at the composition edges: app startup, lifespan, FastAPI
dependencies, the page or provider that wires a feature.

## The rest of SOLID

- **Open/closed:** a new variant (payment provider, export format, notification
  channel) is added by adding code, not by editing a growing `if/elif` on a type. Use a
  mapping from an `Enum` to a function, or a Protocol with one implementation per
  variant. Do this once the second variant exists, or the spec names more than one.
- **Liskov:** every implementation of an interface honours its full contract: same
  inputs accepted, same errors raised, no extra preconditions. A fake that behaves
  differently from the real adapter is a bug.
- **Interface segregation:** an interface has only the methods its callers use. Two
  callers needing different subsets get two small Protocols, not one wide one.

## Reuse

- Search the module, its siblings and shared modules for an existing function, type,
  hook or component before writing one.
- Something is shared when the second caller appears: move it to the owning module, not
  a `utils` or `helpers` dump.
- Reusable units take their inputs explicitly and return results; they do not read
  settings, globals or request state.

## Keep it simple

- The simplest design that meets the spec and these rules wins. Extensibility means a
  change lands in one place, not that every future case is pre-built.
- No layer that only forwards calls. No factory, registry, plugin system, generic base
  or config switch for a single case.
- Three similar lines beat a premature abstraction. Abstract on the third repetition, or
  the second when the duplicated logic is a business rule.
- Prefer composition and plain functions over inheritance.

## Never

- Never put I/O inside an entity or value object.
- Never call a vendor SDK, database driver or `datetime.now` from business logic; go
  through the boundary interface.
- Never name code with a term that is missing from, or contradicts, `CONTEXT.md`.
- Never import another module's internals or query another module's tables.
- Never write a pass-through function, class or layer.
- Never let an entity's state change except through its own domain operations.
- Never construct a dependency inside the function that uses it.
- Never mix fetching, deciding and formatting in one function or component.
- Never add an interface, factory or registry for a single case inside the domain.
- Never write a fake or implementation that breaks its interface's contract.
- Never create a `utils`, `helpers` or `common` module.
