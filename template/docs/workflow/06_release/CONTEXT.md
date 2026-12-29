# Release one application

## Inputs

Explicit release authorization, application, merged changes and [release procedure](../../git-flow.md#releases-and-changelog).

## Relevant skills & agents

- Lead agent

## Process

1. Skip the release if the project has a `dev` or `develop` branch.
2. Confirm the task has merged into the default branch. Use `mise run help` to select the release preparation task for the authorized application.
3. Check the version and changelog. Wait for human approval and merge of the release request.
4. Monitor automatic publication after merge on GitHub or GitLab.
5. Verify the tag, commit, platform release and published Docker image where applicable.

## Output

`.tmp/workflow/output/06_release/release.md`: request, merged SHA, tag, platform release and image digest.

## Check

The tag identifies the merged revision and the tag pipeline published the matching image.
