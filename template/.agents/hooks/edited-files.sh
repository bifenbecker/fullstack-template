#!/usr/bin/env bash
set -euo pipefail

input=$(cat)
project=$(CDPATH='' cd -P -- "$(dirname -- "${BASH_SOURCE[0]}")/../.." && pwd -P)

context() {
    printf '%s' "$2" | jq -Rsc --arg event "$1" '{hookSpecificOutput:{hookEventName:$event,additionalContext:.}}'
}

edited_files() {
    local mode=$1 root cwd types excludes pattern op raw dir name file known filename parsed
    cwd=$(jq -er '.cwd | strings | select(length > 0)' <<< "$input")
    cd -P -- "$cwd" || exit 0
    cwd=$PWD
    unset GIT_DIR GIT_WORK_TREE
    root=$(git rev-parse --show-toplevel 2>/dev/null) || exit 0
    [[ $root -ef $project ]] || exit 0
    cd -P -- "$root"
    root=$PWD
    if [[ $mode == post ]]; then types=$(mise config get --file mise.toml _.checks.edited_types | jq -r '.[]'); fi
    excludes=$(mise config get --file mise.toml _.agent.hooks.exclude | jq -r '.[]')
    parsed=$(mktemp)
    if ! jq -j '
        .tool_input | if type == "object" and (.file_path // .path) then
          (.file_path // .path) | if type == "string" then {file: .} else error("invalid file path") end
        else (if type == "string" then . else (.patchText // .command // "") end)
          | split("\n")[] | capture("^\\*\\*\\* (?<op>Add File|Update File|Delete File|Move to): (?<file>[^\\r]+)\\r?$")
        end | (.op // ""), "\u0000", .file, "\u0000"
    ' <<< "$input" >"$parsed"; then
        rm -f -- "$parsed"
        return 1
    fi
    files=()
    while IFS= read -r -d '' op && IFS= read -r -d '' raw; do
        if command -v cygpath >/dev/null; then raw=$(cygpath -u "$raw"); fi
        [[ $raw == /* ]] || raw="$cwd/$raw"
        [[ ! -L $raw ]] || continue
        [[ $mode == pre || $op == 'Delete File' || -f $raw ]] || continue
        name=${raw##*/}; dir=${raw%/*}
        while [[ -n $dir && ! -d $dir ]]; do name="${dir##*/}/$name"; dir=${dir%/*}; done
        dir=$(cd -P -- "${dir:-/}" && pwd -P) || continue
        file="$dir/$name"
        [[ $file == "$root/"* ]] || continue
        file=${file#"$root/"}
        case "/$file/" in */../*|*/.git/*) continue;; esac
        while IFS= read -r pattern; do
            case $pattern in
                */) [[ /$file != */"$pattern"* ]] || continue 2 ;;
                *) [[ $file != $pattern ]] || continue 2 ;;
            esac
        done <<< "$excludes"
        if [[ $mode == post ]]; then
            filename=${file##*/}
            [[ $filename == *.* ]] || continue
            grep -qxF -- "${filename##*.}" <<< "$types" || continue
        fi
        for known in ${files[@]+"${files[@]}"}; do [[ $known != "$file" ]] || continue 2; done
        files+=("$file")
    done <"$parsed"
    rm -f -- "$parsed"
    [[ ${files[0]+yes} ]] || exit 0
}
