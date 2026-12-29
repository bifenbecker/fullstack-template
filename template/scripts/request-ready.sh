#!/usr/bin/env bash
source scripts/request.sh

checkout
request=$(forge request view "$@" --json)
id=$(jq -er .id <<< "$request")
[[ $(jq -er .sha <<< "$request") == "$head" ]] || fail 'Ship the current commit first'
host=$(forge detect)
if [[ $dry == 1 ]]; then echo "Would mark $host request $id ready"; exit; fi
case $(jq -r .draft <<< "$request") in
    true) forge request ready "$id" ;;
    false) ;;
    *) fail 'Unknown draft status' ;;
esac
if [[ $host == gitlab ]]; then forge ci run trigger --request "$id"; fi
