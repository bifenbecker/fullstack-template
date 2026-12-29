#!/usr/bin/env bash
source "$(dirname -- "$0")/edited-files.sh"

tool_name=$(jq -j '.tool_name' <<< "$input")
case $tool_name in
    Bash|PowerShell|shell)
        command=$(jq -j '.tool_input.command // ""' <<< "$input")
        shopt -s nocasematch
        commit="(^|[[:space:];&|()])git(\.exe)?[[:space:]]+(-[cC][[:space:]]+(\"[^\"]*\"|'[^']*'|[^[:space:]]+)[[:space:]]+)*commit([[:space:];&|()]|$)"
        if [[ $command =~ $commit ]]; then
            context PreToolUse "Read docs/git-flow.md."
        fi
        exit 0 ;;
esac

edited_files pre
messages=()
rules=$(mise config get --file mise.toml _.agent.hooks.rules | jq -r '.[]')
shopt -s extglob
for file in "${files[@]}"; do
    while IFS= read -r rule; do
        [[ $file == ${rule%% *} ]] || continue
        messages+=("${rule#* }")
        break
    done <<< "$rules"
done
if [[ ${messages[0]+yes} ]]; then
    context PreToolUse "$(printf '%s\n' "${messages[@]}" | sort -u)"
fi
