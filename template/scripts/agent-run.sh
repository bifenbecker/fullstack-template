#!/usr/bin/env bash
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
config() { mise -C "$root" config get --file "$root/mise.toml" "_.agent.$1"; }
fail() { echo "agent-run: $*" >&2; exit 2; }

review=0
agent='' model='' effort=''
while (($#)); do
    case $1 in
        --read-only) review=1 ;;
        --agent) agent=${2:?Missing agent}; shift ;;
        --model) model=${2?Missing model}; shift ;;
        --effort) effort=${2?Missing effort}; shift ;;
        -h|--help) echo 'agent-run [--agent opencode|codex|claude] [--model MODEL] [--effort LEVEL] [--read-only] [PROMPT]'; exit ;;
        --) shift; break ;;
        -*) fail "Unknown option: $1" ;;
        *) break ;;
    esac
    shift
done
(($# <= 1)) && [[ $# == 1 || ! -t 0 ]] || fail 'Supply one prompt or pipe it on stdin'
prompt=${1-$(cat)}
[[ $prompt =~ [^[:space:]] ]] || fail 'Empty prompt'
agent=${agent:-$(config default)}
[[ $agent =~ ^(claude|codex|opencode)$ ]] || fail "Unknown agent: $agent"
model=${model:-$(config "$agent.model")}
[[ $effort =~ ^[a-zA-Z0-9_-]*$ && $model != -* ]] || fail 'Invalid model or effort'
args=$(config "$agent.command" | jq -er 'if all(.[]; type=="string" and test("^[^\\p{Cc}]+$")) then .[] else error("Invalid command") end')
mapfile -t cmd <<< "$args"
if ((review)); then
    for arg in "${cmd[@]}"; do
        case $arg in --approve-for-me|--auto|--dangerously-*|--yolo) fail "Unsafe read-only option: $arg" ;; esac
    done
fi

case $agent in
    opencode)
        cmd+=(--format json)
        if [[ $effort ]]; then
            [[ $model == ?*/?* ]] || fail 'OpenCode effort requires --model provider/model'
            model=${model%%#*}#$effort
        fi
        if ((review)); then
            [[ -z ${OPENCODE_CONFIG_CONTENT:-} ]] || fail 'Cannot replace OPENCODE_CONFIG_CONTENT'
            export OPENCODE_CONFIG_CONTENT='{"policies":[
                {"action":"tool.use","resource":"*","effect":"deny"},
                {"action":"tool.use","resource":"read:*","effect":"allow"},
                {"action":"tool.use","resource":"glob:*","effect":"allow"},
                {"action":"tool.use","resource":"grep:*","effect":"allow"},
                {"action":"tool.use","resource":"subagent:general","effect":"allow"}]}'
            "${cmd[0]}" debug config --standalone </dev/null | jq -e '
                (env.OPENCODE_CONFIG_CONTENT | fromjson).policies as $rules |
                any(.[]; .info.policies == $rules) and
                all(.[] | select(.info.policies != $rules) | .info.policies[]?;
                    .action != "tool.use" or .effect != "allow")
            ' >/dev/null || fail 'Cannot verify read-only policy'
        fi ;;
    codex)
        if ((review)); then
            cmd+=(--sandbox read-only --disable apps --disable plugins)
            servers=$("${cmd[0]}" mcp list --json --disable apps --disable plugins </dev/null |
                jq -r '.[] | select(.enabled != false) | .name')
            while read -r name; do
                [[ $name ]] || continue
                [[ $name =~ ^[a-zA-Z0-9_-]+$ ]] || fail 'Invalid MCP name'
                cmd+=(-c "mcp_servers.$name.enabled=false")
            done <<< "$servers"
        fi
        if [[ $effort ]]; then cmd+=(-c "model_reasoning_effort=\"$effort\""); fi ;;
    claude)
        cmd+=(--output-format text --permission-prompts none)
        if ((review)); then cmd+=(--permission-mode plan --tools 'Read,Glob,Grep,Agent' --strict-mcp-config); fi
        if [[ $effort ]]; then cmd+=(--effort "$effort"); fi ;;
esac
if [[ $model ]]; then cmd+=(--model "$model"); fi
if [[ $agent == codex ]]; then cmd+=(-); fi
answer=$("${cmd[@]}" <<< "$prompt")
if [[ $agent == opencode ]]; then
    answer=$(jq -esr '
        if any(.[]; .type == "error") then error("OpenCode failed") else
            .[-1] as $end |
            select($end.type == "step_finish" and $end.part.reason == "stop" and $end.part.messageID) |
            [.[] | select(.type == "text" and .part.messageID == $end.part.messageID) | .part.text] | join("")
        end' <<< "$answer")
fi
[[ $answer =~ [^[:space:]] ]] || fail 'Empty answer'
printf '%s\n' "$answer"
