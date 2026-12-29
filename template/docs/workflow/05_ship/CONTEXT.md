# Ship the verified change

## Inputs

Shipping authorization, `.tmp/workflow/output/04_verify/proof.md`, final diff and [Git flow](../../git-flow.md).

## Relevant skills & agents

- `diff-classificator`

## Process

1. Confirm the verified SHA. Use `mise run help` to select the tasks to ship the draft, attach evidence and check the request.
2. Attach the [agent session](#agent-session) once per request, before review.
3. Mark the request ready when authorized. Run the full [review loop](../../review.md#review-loop) and resolve CI failures and blocking findings. After any change, repeat [Verify](../04_verify/CONTEXT.md) and review the updated revision.
4. Give `diff-classificator` a fresh read-only context with the complete base-to-head diff, project rules, CI results and evidence.
5. Merge under [Git flow](../../git-flow.md#ready-to-merge). Only the lead may enable auto-merge for an eligible current SHA. Missing, stale or negative verdicts require human approval.

## Agent session

Use the harness's built-in session export with redaction enabled where available. Keep the file out of Git. Check the export for secrets, personal data and unrelated content before sharing it with the request's audience.

Attach the file to a separate PR or MR comment using the platform's native upload. If export or upload is unavailable, or the file cannot be shared safely, warn the author and continue without the attachment.

```markdown
**Agent session**

- Harness: <harness>
- Model: <model>
- Commit: `<verified SHA>`
- [<export filename>](<attachment URL>)
```

## Output

`.tmp/workflow/output/05_ship/request.md`: URL, base and head SHAs, checks, verdict and current merge status.

## Check

Confirm the platform status. Distinguish queued, awaiting approval and merged. Preserve evidence in the request before worktree cleanup.
