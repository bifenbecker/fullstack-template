#!/usr/bin/env bash
source scripts/request.sh

prepare_request() {
    local out request
    mkdir -p .tmp/request
    out="$(mktemp -d .tmp/request/ship-XXXXXX)/request.json"
    bash scripts/agent-run.sh "Use .agents/skills/compose-request/SKILL.md with arguments: $target --out $out. Compare against $tip."
    request=$(jq -ce --arg base "$target" 'select(.schema_version == 2 and .base == $base)' "$out") ||
        fail 'Invalid compose-request result'
    validate "$request"
    title=$(jq -r .title <<< "$request")
    description=$(jq -r .description <<< "$request")
    printf '%s\n%s\n' "$title" "$description" | gitleaks stdin --redact --no-banner
}

(($# == 0)) || fail 'Usage: mise run ship'
checkout
git fetch -q origin "refs/heads/$target"
tip=$(git rev-parse FETCH_HEAD)
git diff --quiet "$tip...$head" && fail "No changes over origin/$target"
git merge-tree --write-tree "$head" "$tip" >/dev/null
limit=$(config request.max_diff_lines)
size=$(git diff --numstat "$tip...$head" -- . ':(exclude)apps/backend/uv.lock' \
    ':(exclude)apps/frontend/package-lock.json' ':(exclude)apps/backend/openapi.json' \
    ':(exclude)apps/frontend/src/shared/api/generated' \
    ':(exclude,glob)**/tests/**' ':(exclude,glob)**/__tests__/**' ':(exclude,glob)**/e2e/**' \
    ':(exclude,glob)**/test_*.py' ':(exclude,glob)**/*_test.py' \
    ':(exclude,glob)**/*.test.*' ':(exclude,glob)**/*.spec.*' | awk '{n+=$1+$2} END {print n+0}')
echo "Request size: $size changed lines (recommended maximum: $limit)."
if ((size > limit)); then echo 'Consider splitting this request into smaller changes.'; fi

mise run verify
if [[ $dry == 1 ]]; then echo "Would ship $branch to $target"; exit; fi
request_url=$(forge request view --jq .url) || {
    [[ $? == 4 ]] || fail 'Cannot look up request'
    prepare_request
}
check_checkout
[[ $(git ls-remote --exit-code origin "refs/heads/$target" | cut -f1) == "$tip" ]] || fail 'Base changed; verify again'
git push origin "$head:refs/heads/$branch"
if [[ -n $request_url ]]; then echo "$request_url"; exit; fi
forge request create --draft --assignee @me --delete-branch \
    --source "$branch" --target "$target" --title "$title" --body-file - <<< "$description"
