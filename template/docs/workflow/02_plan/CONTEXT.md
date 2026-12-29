# Clarify the plan

## Inputs

ticket when available, screenshots or examples also, `.tmp/workflow/output/01_classify/scope.md` and current user-facing behavior.

## Relevant skills & agents

- Plan mode agent
- Explorer agent
- subagents general-purpose
- `grilling`
- `statechart`
- `prototype`

## Process

When a board is configured, use CLI tool (or MCP) to read the ticket, its discussion and linked tickets before asking questions. Account for dependencies, blockers and prior decisions. Resolve conflicting requirements with the author before approval.

1. Enter plan mode. Establish facts from the project. Use `grilling` to ask the author about goals, constraints, scenarios and scope in rounds. Wait for answers before asking dependent questions.
2. When useful, review a statechart or disposable UI prototype with the author. Keep it separate from application code. Respect plan-mode permissions; use an in-session sketch if writes are blocked.
3. Finalize the plan together. Get explicit approval before starting [Work](../03_work/CONTEXT.md). Leave technical choices, implementation and tests to Work.

## Output

`.tmp/workflow/output/02_plan/plan.md`: agreed outcomes, boundaries, scenarios, priorities and the author's approval.

## Check

The author has approved the final scope and expected behavior.
