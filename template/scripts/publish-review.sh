#!/usr/bin/env bash
set -euo pipefail
id=$1 report=$2 round=$3 limit=$4
head=$(jq -er .head "$report")
base=$(jq -er .base "$report")
author=$(forge user me)
language=$(mise config get --file mise.toml _.review.language)
summary_tag='<!-- request-review-summary -->'
marker="<!-- request-review-diff: $head $base -->"
gitleaks stdin --redact --no-banner <"$report"

say() {
    awk -F ' *[|] *' -v key="\`$1\`" -v lang="$language" '
        $2 == "Key" { for (i=3; i<NF; i++) if ($i==lang) col=i }
        $2 == key { print $(col ? col : 3); exit }
    ' .agents/review-strings.md
}

summary=$(jq -r --arg title "$(say summary.title)" --arg iteration "$(say summary.iteration)" \
    --arg counts "$(say summary.counts)" --arg round "$round" --arg marker "$summary_tag" '
    def location:
        if .path == "" then "" else "`\(.path)\((.end_line // .start_line) as $n | if $n then ":\($n)" else "" end)` " end;
    .head[:7] as $sha |
    (.comments | unique_by(.path, (.end_line // .start_line), .content) | sort_by(.severity)) as $all |
    ($all | map(select(.severity == "critical" or .severity == "high"))) as $blocking |
    ($all | map(select(.severity == "medium"))) as $medium |
    (($all | length) - ($blocking + $medium | length) | tostring) as $low |
    $marker, "<!-- request-review: \($round) \(.head) \(.base) -->", "## \($title)",
    ($iteration | sub("\\{n\\}"; $round) | sub("\\{sha\\}"; $sha)),
    ($counts | sub("\\{b\\}"; $blocking | length | tostring) |
        sub("\\{m\\}"; $medium | length | tostring) | sub("\\{l\\}"; $low)), "",
    (($blocking + $medium)[] | "- **\(.severity)** \(location)\(.content | split("\n")[0])" | gsub("[[:cntrl:]]"; " "))
' "$report")
note=$(forge request comment list "$id" --json | jq -r --arg author "$author" --arg marker "$summary_tag" '
    first(.[] | select(.author == $author and (.body | startswith($marker))) | .id) // empty')
posted=$(forge request thread list "$id" --json | jq -c --arg author "$author" --arg marker "$marker" '
    [.[] | select(.author == $author and (.body | startswith($marker))) | .body]')
renames=$(git diff -M --diff-filter=R --name-status -z "$base" "$head" | jq -Rs '
    split("\u0000") as $names | [range(0; ($names | length)-1; 3) |
    {key: $names[.+2], value: $names[.+1]}] | from_entries')
count=$(jq length <<< "$posted")
blocking=$(jq '[.comments[] | select(.severity == "critical" or .severity == "high")] | length' "$report")
candidates=$(jq -c '
    .comments | map(select((.severity | IN("critical","high","medium")) and
        (.path | test("^[^-\\p{Cc}][^\\p{Cc}]*$")) and
        ((.end_line // .start_line) | type == "number" and . > 0 and . == floor))) |
    sort_by(.severity) | .[]
' "$report")
while IFS= read -r finding; do
    [[ $finding ]] || continue
    key=$(jq -c '[.path, (.end_line // .start_line), .content]' <<< "$finding" | git hash-object --stdin)
    tag="$marker<!-- finding: $key -->"
    if [[ $posted == *"$tag"* ]]; then
        if jq -e '.severity != "medium"' <<< "$finding" >/dev/null; then blocking=$((blocking-1)); fi
        continue
    fi
    ((count < limit)) || continue
    path=$(jq -r .path <<< "$finding")
    line=$(jq -r '.end_line // .start_line' <<< "$finding")
    old=$(jq -r --arg path "$path" '.[$path] // $path' <<< "$renames")
    patch=$(git --literal-pathspecs diff -M --no-ext-diff --no-textconv -U0 "$base" "$head" -- "$old" "$path")
    awk -v line="$line" '/^@@ / {
        n=split(substr($3,2), r, ","); if (r[1]<=line && line<r[1]+(n==1 ? 1 : r[2])) found=1
    } END { exit !found }' <<< "$patch" || continue
    body=$(jq -r '"**\(.severity)**\n\n\(.content)" | gsub("\r\n?"; "\n") |
        split("\n") | map(sub("^(?<indent>\\s*)/"; "\(.indent)∕")) | join("\n")' <<< "$finding")
    forge request comment inline "$id" "$path" "$line" --old-path "$old" --head-sha "$head" \
        --body-file - <<< "$tag"$'\n'"$body" >/dev/null
    if jq -e '.severity != "medium"' <<< "$finding" >/dev/null; then blocking=$((blocking-1)); fi
    posted+=$tag
    ((++count))
done <<< "$candidates"
findings=$(jq '.comments | length' "$report")
state="<!-- review-state: $findings $blocking $(git hash-object "$report") -->"
summary=${summary/$summary_tag/$summary_tag$'\n'$state}
if [[ $note ]]; then
    forge request comment edit "$id" "$note" --body-file - <<< "$summary" >/dev/null
else
    forge request comment add "$id" --body-file - <<< "$summary" >/dev/null
fi
echo "$blocking"
