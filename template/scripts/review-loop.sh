#!/usr/bin/env bash
source scripts/request.sh

open_threads() { forge request thread list "$id" --unresolved --jq length; }
label() { forge request label "$1" "$id" "${@:2}" >/dev/null; }
needs_author() { label add ai-review-needs-author; fail "$1"; }

current_request() {
    forge request view "$@" --json | jq -ce --arg branch "$branch" --arg target "$target" --arg head "$head" '
        select(.state == "open" and .source_branch == $branch and .target_branch == $target and .sha == $head)
    ' || fail 'Expected an open request for the current branch and commit'
}

checkout
max=$(config review.loop_max_iterations)
limit=$(config review.max_inline_comments)
[[ $max =~ ^[1-9][0-9]*$ && $limit =~ ^[1-9][0-9]*$ ]] || fail 'Invalid review limits'
git fetch -q origin "refs/heads/$target"
base=$(git merge-base FETCH_HEAD "$head")
request=$(current_request)
id=$(jq -er .id <<< "$request")
last=$(jq '[.labels[] | capture("^ai-review-iteration-(?<n>[0-9]+)$") | .n | tonumber] | max // 0' <<< "$request")
author=$(forge user me)
state=$(forge request comment list "$id" --json | jq -r --arg author "$author" '
    first(.[] | select(.author == $author) | .body |
        capture("^<!-- request-review-summary -->\\r?\\n<!-- review-state: (?<count>[0-9]+) (?<blocking>[0-9]+) (?<hash>[a-f0-9]{40}) -->\\r?\\n<!-- request-review: (?<round>[1-9][0-9]*) (?<head>[a-f0-9]{40}) (?<base>[a-f0-9]{40}) -->") |
        [.round,.head,.base,.count,.blocking,.hash] | @tsv) // empty')
read -r marked reviewed previous_base findings blocking digest <<< "$state"
from=$base
report=
resume=false
if ((marked > last)); then last=$marked; fi
round=$((last + 1))
if [[ $previous_base == "$base" && $marked == "$last" ]]; then
    if [[ $reviewed == "$head" ]]; then
        round=$last
        if jq -e '.labels | index("ai-review-approved")' <<< "$request" >/dev/null && [[ $(open_threads) == 0 ]]; then
            echo "Already reviewed $head"
            exit 0
        fi
        if ((findings == 0)); then
            resume=true
        else
            for file in .ocr/review-*/report.json; do
                if [[ -f $file && $(git hash-object "$file") == "$digest" ]]; then
                    report=$file
                    resume=true
                    break
                fi
            done
        fi
    elif ((blocking == 0)) && git merge-base --is-ancestor "$reviewed" "$head" &&
        ! git diff --quiet "$reviewed" "$head"; then
        from=$reviewed
    fi
fi

label remove ai-review-approved waiting-for-human-review ai-review-needs-author ai-review-exhausted
if ((round > max)); then
    label add ai-review-exhausted
    fail "Review limit reached ($max). Review the latest push before marking the request ready."
fi
label add ai-review
if ! $resume; then
    report=$(bash scripts/review.sh "$base" "$from" "$id") ||
        needs_author 'Review did not complete'
    findings=$(jq -er '.comments | length' "$report")
fi
echo "Review $round/$max: ${report:-resuming published summary}"
check_checkout
current_request "$id" >/dev/null
if ! $resume; then
    jq -e --arg head "$head" --arg base "$base" '.head == $head and .base == $base' "$report" >/dev/null ||
        fail 'Review belongs to another diff'
    blocking=$(bash scripts/publish-review.sh "$id" "$report" "$round" "$limit") ||
        needs_author 'Review publication did not complete'
fi
label add "ai-review-iteration-$round"

open=$(open_threads)
if ((open || findings)); then
    bash scripts/agent-run.sh --model "$(config review.model)" --effort "$(config review.effort)" \
        "Use .agents/skills/address-review/SKILL.md for request $id on $branch at $head${report:+, with report $report}.
Check all findings and unresolved threads. Push without force. Never approve or merge." ||
        needs_author 'address-review did not complete'
    previous=$head
    head=$(git rev-parse HEAD)
    git merge-base --is-ancestor "$previous" "$head" || needs_author 'Agent rewrote the reviewed history'
    check_checkout
    [[ $(git ls-remote --exit-code origin "refs/heads/$branch" | cut -f1) == "$head" ]] ||
        needs_author 'Review fixes were not pushed or the branch changed'
    if [[ $head != "$previous" ]]; then
        echo "Pushed ${head:0:7}. The new commit needs a separate review."
        exit 0
    fi
    [[ $blocking == 0 ]] || needs_author 'Blocking findings in the summary need the author'
    [[ $(open_threads) == 0 ]] || needs_author 'Unresolved threads need the author'
fi
check_checkout
current_request "$id" >/dev/null
git fetch -q origin "refs/heads/$target"
[[ $(git merge-base FETCH_HEAD "$head") == "$base" ]] || fail 'Review base changed'
label add ai-review-approved
