---
name: my-cpp
description: C++ conventions for this codebase. Covers tooling (CMake, clang-format, clang-tidy, sanitizers), modern C++, RAII and ownership, no naked new or delete, readability, naming, const correctness, interfaces and abstraction, errors, headers, and concurrency. Read before writing or modifying any C++.
---

# C++

Modern C++ that reads like the problem it solves. Every resource has exactly one owner,
and its lifetime is managed by a type, never by hand. Design rules (single
responsibility, deep modules, interfaces at boundaries) are in `my-design`; this skill
says how to express them in C++.

## Tooling

- C++20, or the standard the project pins if newer. Never below C++17.
- CMake with targets: `target_compile_features`, `target_include_directories`,
  `target_link_libraries`. Never set global flags or `include_directories`.
- Warnings: `-Wall -Wextra -Wpedantic -Wconversion -Wshadow -Werror` (MSVC: `/W4 /WX`).
- `clang-format` for all formatting; `clang-tidy` with `modernize-*`, `bugprone-*`,
  `cppcoreguidelines-*`, `performance-*` and `readability-*`. Fix the code, not the
  check. A suppression is one line, names the check, and says why.
- Test builds run with AddressSanitizer and UndefinedBehaviorSanitizer.
- Pre-commit hooks: see the `setup-repository-guardrails` skill.

## Readability comes first

- Functions are small: one job, roughly 20 lines of body at most. A name that says what
  it does beats a comment that explains it.
- Files are small: past roughly 400 lines, the file is doing two things.
- Prefer the obvious version over the clever one: no nested ternaries, no template
  tricks, no operator overloading unless the meaning is mathematical or standard
  (`==`, `<=>`, `<<` for streams).
- Early returns over deep nesting.
- Use `<algorithm>` and `std::ranges` when the name of the algorithm states the intent
  (`std::ranges::any_of`); a plain range-`for` when it is clearer.

## Naming

Follow the repo's existing style if it has one. Otherwise:

- Types and concepts: `PascalCase`. Functions, variables, namespaces: `snake_case`.
- Data members: trailing underscore, `count_`. Constants: `kMaxRetries`.
- Files: `snake_case.hpp` / `snake_case.cpp`, one main type per file, named after it.
- Names from `CONTEXT.md`; no abbreviations except universal ones (`id`, `url`).

## Ownership and RAII

Every resource (memory, file, socket, lock, handle, thread) is owned by an object whose
destructor releases it. Cleanup never depends on reaching a particular line.

- No `new` or `delete` in application code. Use `std::make_unique`; `std::make_shared`
  only when ownership is really shared. No `malloc`/`free`.
- Raw pointers and references never own. `T*` means "optional, non-owning"; `T&` means
  "required, non-owning".
- C APIs are wrapped once, in an adapter: `std::unique_ptr<FILE, FileCloser>` or a small
  RAII class. Business code never sees the raw handle.
- Rule of zero: members that manage themselves, no user-written destructor, copy or
  move. A class that owns a raw resource directly writes all five, and marks moves and
  the destructor `noexcept`. Delete copy when copying makes no sense.
- Locks: `std::scoped_lock` / `std::unique_lock`. Never call `lock()`/`unlock()` by hand.
- Containers own their elements: `std::vector`, `std::array`, `std::string`. No C arrays,
  no `char*` strings.

## Passing and returning

- Read-only: `const T&` for expensive types, by value for cheap ones (ints, enums, small
  structs, `string_view`, `span`).
- Sink (the callee keeps it): by value, then `std::move`.
- Transfer ownership: `std::unique_ptr<T>` by value.
- Views: `std::string_view` and `std::span` for parameters. Never store a view in a
  member or return one into data that may die first.
- Return values, not out-parameters. Several results: a named struct, not `std::pair`
  or `std::tuple`.
- `[[nodiscard]]` on every function whose result must be used.

## Modern idioms

- `std::optional` for "maybe a value", `std::variant` + `std::visit` instead of unions
  or type tags, `enum class` instead of plain `enum`.
- `const` by default; `constexpr` for compile-time values; member functions that don't
  modify are `const`.
- `auto` when the type is visible on the right or irrelevant; spell it out otherwise.
- `nullptr`, `using` aliases, structured bindings, `override` on every override,
  `final` on classes not designed for inheritance.
- `static_cast` and friends only; no C-style casts, no `reinterpret_cast` outside an
  adapter.
- `std::chrono` types for durations and time points, never raw integers.
- No macros except where the language offers nothing else; use `#pragma once`,
  `constexpr` and templates.

## Abstraction

- Free functions in a namespace for logic without state. No classes with only static
  members.
- A class exists to keep an invariant; its fields are private and its constructor
  establishes the invariant. Otherwise it is a plain `struct` with public fields.
- Boundary interfaces (see `my-design`): a class with only pure virtual functions and a
  `virtual ~Interface() = default;`, named for what the caller needs. Implementations
  are `final`. One level: interface, then implementation. No deep hierarchies, no
  implementation inheritance.
- A hot path may use a template constrained by a concept (`template <InvoiceStore S>`)
  instead of virtual dispatch, only when profiling shows it matters.
- Dependencies come in through the constructor, as a reference or `std::unique_ptr` to
  the interface. No singletons, no mutable globals.
- Templates only when two or more types use them now, always constrained by a concept.

## Errors

- Expected failures (not found, invalid input, I/O failure) return
  `std::expected<T, Error>` (or the project's `Result` type before C++23). Unexpected
  ones (broken invariants, out of memory) throw. One style per module.
- Error types are domain types (`enum class InvoiceError`), not raw `int` codes.
- Destructors and move operations are `noexcept` and never throw.
- Catch only what you can handle. Never `catch (...)` without rethrowing.
- `assert` for internal invariants, never for input validation.

## Headers

- A header is the module's public API: keep it minimal. Internals go in the `.cpp`, an
  anonymous namespace, or a `detail` namespace.
- Include what you use; forward-declare in headers where it is enough.
- Never `using namespace` in a header.
- Pimpl only for ABI stability or a measured compile-time problem.

## Concurrency

- `std::jthread` with a `std::stop_token`; never `detach()`.
- Shared mutable state is guarded by a mutex declared next to the data it guards, or
  is `std::atomic`. Never `volatile` for synchronisation.
- Prefer passing messages or immutable data between threads over sharing.

## Tests

Use the repo's framework (GoogleTest if none). Test through the public interface; for
boundaries, write a fake implementing the interface, not a mock of internals. Tests
run under the sanitizers.

## Never

- Never write `new`, `delete`, `malloc` or `free` in application code.
- Never let a raw pointer or reference own a resource.
- Never call `lock()`/`unlock()`, `fclose` or any other release function by hand outside
  an RAII wrapper.
- Never use C arrays, C strings, C-style casts, plain `enum` or `NULL`.
- Never store a `string_view` or `span` that can outlive its data.
- Never throw from a destructor or move operation.
- Never `using namespace` in a header.
- Never use a singleton, mutable global or `detach()`ed thread.
- Never inherit implementation; inherit only from pure interfaces.
- Never write an unconstrained template or a template with a single user.
- Never add a macro where `constexpr`, a function or a template works.
