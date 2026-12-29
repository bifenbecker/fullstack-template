# Task workflow

1. [Classify](01_classify/CONTEXT.md) every fix or feature.
2. [Plan](02_plan/CONTEXT.md) only when selected.
3. [Work](03_work/CONTEXT.md) test first.
4. [Verify](04_verify/CONTEXT.md) the final revision.
5. [Ship](05_ship/CONTEXT.md) when authorized.
6. [Release](06_release/CONTEXT.md) separately, on explicit request.

## Coordination

- The lead handles small tasks directly and selects [agents](../../.agents/agents/) by description when delegation helps. Specify the objective, inputs, write boundaries and checks. Keep parallel edits disjoint.
- Every agent must apply [skills](../../.agents/skills/) whose triggers match the work. Step notes highlight project requirements. Delegate further only when a skill explicitly calls for it.
- Run `mise run help` to discover tasks. Choose the relevant tasks for the affected applications and step, including all required checks.
- Warn about unavailable agents, skills or tools, record the gap and continue with available checks. Never claim a skipped check passed or waive a required gate.

## Handoffs

- Read only the current step, its inputs and relevant references.
- Resolve `.tmp/workflow/output/` from the current worktree root. Keep each step's results in its own subdirectory.
- Record `pass` or `fail: <reason>` on the first line of `.tmp/workflow/output/<step>/check.md`. In read-only plan mode, retain results in the session until Work.
- On a failed gate, fix the cause and repeat affected checks before advancing.
- Scale optional steps to risk; never skip required checks or approvals.
- Preserve important decisions, risks and evidence in the ticket, request or CI before cleanup.
