---
name: compose-request
description: >-
  Compose the title and description for a merge/pull request from the actual change, following
  the project's git process. Writes them to a file and creates nothing. Use when asked to write
  an MR/PR title or description, and as the text-writing step of the ship pipeline.
argument-hint: "[base branch] [--out <file>]"
allowed-tools: Bash, Read, Grep, Glob, Write
---

Read and follow the [canonical skill](../../../.agents/skills/compose-request/SKILL.md). Resolve its supporting files relative to that directory.
