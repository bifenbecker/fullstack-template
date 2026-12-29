#!/usr/bin/env bash
set -euo pipefail
export FORGE_REMOTE=origin

fail() { echo "$*" >&2; exit 1; }
config() { mise config get --file mise.toml "_.$1"; }
dry=${DRY_RUN:-0}
[[ $dry == 0 || $dry == 1 ]] || fail 'DRY_RUN must be 0 or 1'

checkout() {
    branch=$(git branch --show-current)
    target=$(config git.default_branch)
    pattern=$(config git.branch_pattern)
    [[ $branch != "$target" && $branch =~ $pattern ]] || fail "Check out a task branch targeting $target"
    head=$(git rev-parse HEAD)
    ((dry)) || origin=$(git remote get-url origin)
    check_checkout
}

check_checkout() {
    local status
    status=$(git status --porcelain --untracked-files=all)
    [[ -z $status ]] || fail 'Commit or stash local changes first'
    [[ $(git branch --show-current) == "$branch" && $(git rev-parse HEAD) == "$head" ]] || fail 'Checkout changed'
    [[ $dry == 1 || ( $(git remote get-url origin) == "$origin" &&
        $(git remote get-url --push --all origin) == "$origin" ) ]] || fail 'Origin changed'
}

validate() {
    local subject body template source
    subject=$(jq -er '.title | strings' <<< "$1" | sed -E 's/^(draft:|\[draft\]|\(draft\))[[:blank:]]*//I')
    [[ $subject != *[[:cntrl:]]* && $subject == *": "?* ]] || fail 'Expected a Conventional Commit title'
    body=$(jq -er '.description | strings | select(test("\\S"))' <<< "$1") || fail 'Missing request description'
    [[ $body != *'<!--'* ]] || fail 'Remove unfilled template comments'
    source=$(jq -r '.source_branch // empty' <<< "$1")
    template=$(forge request template)
    if [[ ${source:-${branch:-}} == release/* ]]; then
        if [[ $template == .github/* ]]; then
            template=.github/PULL_REQUEST_TEMPLATE/release.md
        else
            template=.gitlab/merge_request_templates/Release.md
        fi
    fi
    [[ -f $template ]] || fail "Missing request template: $template"
    awk '
        { sub(/[[:space:]]+$/, "") }
        FILENAME != "-" {
            if (/^## /) section = $0
            if (/^[[:space:]]*(<!--[[:space:]]*)?Required[. ]/) required[section] = 1
            next
        }
        /^## / { heading = $0; next }
        /[^[:space:]]/ { filled[heading] = 1 }
        END {
            for (key in required)
                if (!(key in filled)) { print "Missing or empty: " key; missing = 1 }
            exit missing
        }
    ' "$template" - <<< "$body" || fail 'Description does not meet the request template'
    mise run commit-lint <<< "$subject"
}
