# Verify the diff

## Inputs

Original request or ticket, `.tmp/workflow/output/01_classify/scope.md`, approved `.tmp/workflow/output/02_plan/plan.md` if applicable, and final diff.

## Relevant skills & agents

- `open-code-review-delegate`
- Engineer
- nih-auditor
- chrome-devtools
- deslop
- no-comments
- no-prose
- performance
- web-design-guidelines
- web-quality-audit

## Process

1. Compare the diff with the requested behavior and agreed scope. Select relevant mise tasks from `mise run help` for lint, type checks, tests and builds. Exercise relevant property, integration and end-to-end cases. Check tests for weak assertions, duplication, flakiness and missing business cases.
2. For client changes, exercise the affected flow via bombadil (mise task), Playwright MCP and capture screenshots, including before/after when useful. For API changes, record a short request sequence and observed responses. Redact secrets and personal data.
3. Use `open-code-review-delegate` to run the local review task in quick mode on the clean committed branch. Read the Engineer's report on bugs and style.
4. Verify and filter findings. Return defects to [Work](../03_work/CONTEXT.md).

## Output

`.tmp/workflow/output/04_verify/proof.md`: reviewed SHA, commands, results, findings and resolutions, evidence links and any verification gaps.

## Check

Required checks pass for the final diff. No blocking finding remains. Evidence covers the acceptance cases; flag missing evidence explicitly.
