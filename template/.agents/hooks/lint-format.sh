#!/usr/bin/env bash
source "$(dirname -- "$0")/edited-files.sh"

status=0
jq -e '.hook_event_name == "PostToolUse" and
    (.tool_name != "apply_patch" or (.tool_response | strings | gsub("\r";"") | split("\n") |
      (.[0] == "Exit code: 0" or .[0] == "Success. Updated the following files:") and
      any(.[]; . == "Success. Updated the following files:")))' \
    <<< "$input" >/dev/null || status=$?
case $status in 0) ;; 1|4) exit 0 ;; *) exit "$status" ;; esac
edited_files post
output=$(mise exec -- prek run format lint sql-lint --files "${files[@]}" 2>&1) || context PostToolUse "$output"
