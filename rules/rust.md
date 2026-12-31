### Rust

`Cargo.toml` holds the rules that Clippy checks. These are the ones it can't:

- Use `expect` only where a failure would be a bug in this program, and say in its message why it can't happen. For everything else return a `Result`.
- A library returns its own error type, so callers can tell the cases apart. A program may use one general type, and adds what it was doing when the error came.
- Let the types rule out mistakes: an enum instead of several booleans, and a type of its own for a unit or an id instead of a bare number.
- Borrow by default. Clone when the code needs its own copy, not to quiet the compiler.
- Turn numbers from outside into smaller types with `try_from`, not `as`, and decide what happens when they don't fit.
- In async code, move slow or blocking work off the async threads, give every queue a limit, and keep hold of every task you start so that it can be stopped and its error seen.
- On a device, use memory of a fixed size and a time limit on every wait. Keep the logic in a crate that is also tested on a computer.
- To make an exception, write `#[expect(lint, reason = "...")]` on the smallest piece of code. Unsafe code also needs a `// SAFETY:` comment that says why it is sound.
