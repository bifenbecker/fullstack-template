#!/usr/bin/env bash
source scripts/request.sh

if [[ ${1:-} == --title-max-length ]]; then
    mise run --quiet commit-lint -- --print-config json | jq -er '.rules["header-max-length"][2]'
    exit
fi
if [[ -n ${CI_MERGE_REQUEST_IID:-} && $# == 0 ]]; then
    request=$(jq -n '{title: env.CI_MERGE_REQUEST_TITLE, description: env.CI_MERGE_REQUEST_DESCRIPTION, source_branch: env.CI_MERGE_REQUEST_SOURCE_BRANCH_NAME}')
else
    request=$(forge request view "$@" --json)
fi
validate "$request"
