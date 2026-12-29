#!/usr/bin/env bash
source scripts/request.sh

run() (
    cmd=$(mise config get --file "$dir/mise.toml" "_.release.$1")
    cd "$dir"
    bash -ec "$cmd" "$1" "${2:-}"
)

check_version() {
    [[ $1 =~ ^(0|[1-9][0-9]*)(\.(0|[1-9][0-9]*)){2}$ ]] || fail "Expected X.Y.Z, got: $1"
}

publish() {
    local tag=$app/v$current sha notes
    if ((dry)); then echo "Would publish $tag"; return; fi
    if forge release view "$tag" --jq .url; then
        return
    else
        [[ $? == 4 ]] || fail "Cannot look up $tag"
    fi
    sha=$(git rev-parse HEAD)
    notes=$(run changelog "$tag")
    forge release create "$tag" --target "$sha" --body-file - <<< "$notes"
}

(($# >= 2)) || fail "Usage: mise run release APP [VERSION] | mise run release-publish APP"
action=$1 app=$2
[[ $app == backend || $app == frontend ]] || fail "Unknown app: $app"
dir=apps/$app
if [[ $action == publish ]]; then
    (($# == 2)) || fail "Usage: mise run release-publish APP"
    current=$(run current)
    check_version "$current"
    publish
    exit
fi
[[ $action == prepare && $# -le 3 ]] || fail "Usage: mise run release APP [VERSION]"
[[ $(git rev-parse --is-shallow-repository) == false ]] || fail "Fetch the full history first"
branch=$(config release.branch)
git fetch -q --tags origin "refs/heads/$branch"
head=$(git rev-parse FETCH_HEAD)
tmp=$(mktemp -d)
root=$PWD
trap 'git -C "$root" worktree remove --force "$tmp/work" 2>/dev/null || :; rm -f "$tmp/log"; rmdir "$tmp"' EXIT
git worktree add --quiet --detach "$tmp/work" "$head"
cd "$tmp/work"

current=$(run current)
check_version "$current"
version=${3:-}
if [[ -z $version ]]; then
    next=$(run next_version)
    version=${next#"$app/"}
    version=${version#v}
    if [[ $version == "$current" ]]; then echo "Nothing to release for $app"; exit; fi
fi
check_version "$version"
if [[ $version == "$current" ]] || ! printf '%s\n' "$current" "$version" | sort -VC; then
    fail "Version must be above $current"
fi
tag=$app/v$version
source=release/$tag
title="chore(release): $tag"
if git show-ref --verify --quiet "refs/tags/$tag"; then fail "Tag $tag already exists"; fi
entry=$(run changelog "$tag")
[[ -n $(sed '1d' <<< "$entry") ]] || fail "No changes for $tag"
run bump "$version"
[[ $(run current) == "$version" ]] || fail "Bump did not set $version"
log=$dir/CHANGELOG.md
[[ ! -L $log ]] || fail "Refusing to overwrite a symlink"
printf '%s\n' "$entry" > "$tmp/log"
if [[ -s $log ]]; then { echo; cat "$log"; } >> "$tmp/log"; fi
mv "$tmp/log" "$log"
git diff --quiet HEAD -- . ":(exclude)$dir" || fail "Bump changed files outside $dir"
git add -u -- "$dir"
git add -- "$log"
if ((dry)); then git diff --cached; exit; fi

ref=refs/heads/$source
existing=$(git ls-remote --refs origin "$ref" | cut -f1)
if [[ -n $existing ]]; then
    git fetch -q origin "$ref"
    base=$(git merge-base "$head" "$existing")
    [[ $(git log -1 --format='%P %s' "$existing") == "$base $title" ]] ||
        fail "Refusing to replace unrelated commits on $source"
fi
if [[ -z $existing || $base != "$head" || $(git rev-parse "$existing^{tree}") != "$(git write-tree)" ]]; then
    git commit -qm "$title"
    git push -q --force-with-lease="$ref:$existing" origin "HEAD:$ref"
fi
if id=$(forge request id "$source"); then
    request=(edit "$id")
else
    [[ $? == 4 ]] || fail "Cannot check requests for $source"
    request=(create --source "$source" --delete-branch)
fi
forge request "${request[@]}" --target "$branch" --title "$title" --body-file - <<EOF
## Changed

Release **$app** $current → $version.

$entry
EOF
