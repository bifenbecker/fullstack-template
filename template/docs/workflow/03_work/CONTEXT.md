# Implement the change

## Inputs

`.tmp/workflow/output/01_classify/scope.md`, approved `.tmp/workflow/output/02_plan/plan.md` if selected, [style guide](../../styleguide/README.md) and [testing](../../testing.md).

## Relevant skills & agents

- `worktrunk`
- `ponytail`
- `typescript-best-practices`
- `react-best-practices`
- why
- how
- python-pro
- typescript-pro
- frontend-developer
- database-architect
- backend-architect
- sql-pro
- ui-designer
- ui-ux-designer

## Process

When a board is configured, use CLI (or MCP) to read the ticket, its discussion and linked tickets whenever work starts or resumes. Check for changes to scope, dependencies and blockers.

For tasks with a board ticket, the lead must move it to the corresponding status whenever the work changes state. Keep progress notes current. Confirm each update on the board and report any failed transition immediately.

1. Use `worktrunk` to create or resume one task worktree from the configured default branch. Switch to it and bring over this task's scope, approved plan if any, and checks from the previous checkout or session. Preserve their paths under `.tmp/workflow/output/`.
2. Apply `ponytail` to all changes. Trace existing behavior and choose a solution that fits the project. For bugs, identify the root cause.
3. TDD - Write a failing test for the expected behavior and confirm why it fails. For refactoring, establish a passing baseline instead.
4. Implement the smallest complete change. Regenerate the frontend client after API contract changes. Run focused mise tasks and refactor while tests pass.
5. The lead checks delegated results against scope, integrates them and tests shared boundaries.

## Output

Scoped diff and `.tmp/workflow/output/03_work/changes.md` with the cause or new behavior, affected paths and test results before and after.

## Check

The change meets the agreed scope, focused checks pass and unrelated work is preserved. If the task has a board ticket, its status reflects the actual state of work.
