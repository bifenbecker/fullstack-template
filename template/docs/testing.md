# Testing

## Principles

In priority order:

1. Test observable behavior. Describe the promise the code makes to its callers.
2. Run integration tests against real infrastructure, including PostgreSQL.
3. Exercise project code directly. Replace a third-party dependency only with a working fake that honors its contract. Use fault injection to trigger otherwise inaccessible failures.
4. Match the production database major version and schema in a disposable container.
5. Separate the given, when and then phases with blank lines.
6. Cover one scenario per test. Parameterize it when only the data varies.
7. Start and finish with clean state. Each test must pass alone, in any order and in any combination.
8. Run tests in parallel by default. Avoid shared mutable state.
9. Investigate slow tests and fix the cause before moving them to a separate suite.
10. Name each test after the behavior it verifies.
11. Avoid sleeps. Supply a clock or set timestamps explicitly when the order of events matters.

## Choosing a test level

| Level | Entry point | What to verify |
| --- | --- | --- |
| Unit | A rule, function or component in isolation | Results, boundaries and rejected inputs without infrastructure. |
| Integration | A use case, repository or API with real dependencies | The response and the state left in the database or other storage. |
| End to end | A user scenario through the running application | The complete sequence and the outcome visible to the user. |

Mark pytest tests with `unit`, `integration` or `e2e`. Use a module marker when all tests share a level.
Prefer integration tests when behavior depends on storage. Read back committed changes through a fresh session.
For rejected operations and failed transactions, check that no partial changes remain.

## Fault injection and cleanup

For rollback, retry or concurrency tests, make a dependency fail or wait at a named step.
Use a context manager or a fixture with `finally` to restore providers and settings even if an assertion fails.
Close resources and isolate data per test and worker. Use explicit synchronization for races.

## Test-driven development

Write the test before the implementation. Seeing it fail for the expected reason confirms that it detects the missing behavior.

### The scenario list

For each requirement, list:

- The expected behavior.
- Each reason to reject the operation, such as invalid input, a broken rule or missing permission.
- The first and last accepted values and the nearest rejected values.

Name the entry point for each scenario: a rule on an object, a use case through its handler or a request through a client.
Confirm the scenarios and entry points with the author before writing the tests.
Identify requirements that lack a check and explain any that cannot be tested directly.

### The cycle

Work through one scenario at a time.

```mermaid
stateDiagram-v2
    direction LR

    [*] --> List: list confirmed
    List --> Red: assertion fails
    Red --> Green: all tests pass
    Green --> Refactor
    Refactor --> List: still green
    List --> [*]: list empty
```

1. **Red.** Confirm the assertion fails because the behavior is missing. Fix import errors and typos first. If the test passes immediately, check what it proves.
2. **Green.** Write only enough code to pass the new test and keep earlier tests passing.
3. **Refactor.** Improve the structure while preserving behavior. If a test needs to change, check whether it depends on an implementation detail.
4. **Return to the list.** Add newly discovered cases to the list and select the next scenario.

Derive expected values from a requirement, a literal or an independently worked example.
Start every bug fix with a failing regression test.
Run focused tests during each cycle and the full suite before shipping.
