#!/usr/bin/env bash
# Wake the supervisor when a branch session changes state, and every LONG beats
# while any branch is working. Stays silent while nothing changes and nothing runs.
# A branch is "busy" when its own session works, "waiting" when it is idle but a
# subagent session runs in its checkout or a sibling worktree (<checkout>-*),
# and "idle" otherwise. Only "idle" can mean stalled.
# Usage: heartbeat.sh <supervisor-session-id> <branch-name-prefix> [interval-seconds=120] [long-beats=10]
set -u
sup="$1"; prefix="$2"; interval="${3:-120}"; long="${4:-10}"
cli="$HOME/.pi/agent/npm/node_modules/pi-intercom/cli.mjs"
last=""; beats=0
while sleep "$interval"; do
  beats=$((beats + 1))
  now=$(node "$cli" list --json 2>/dev/null | jq -r --arg p "$prefix" '
    def norm: sub("^/private"; "");
    [.sessions[] | select(.id | startswith("subagent-")) | select(.status != "idle") | (.cwd | norm)] as $kids
    | [.sessions[] | select(.name | startswith($p))
       | (.cwd | norm) as $c
       | ([$kids[] | select(. == $c or startswith($c + "/") or startswith($c + "-"))] | length) as $n
       | "\(.name)=\(if .status != "idle" then "busy" elif $n > 0 then "waiting" else "idle" end)"]
    | sort | join(", ")') \
    || { echo "$(date -u +%H:%M:%SZ) roster read failed"; continue; }
  # Waiting and busy are the same for change detection, so a parent that idles while its children run stays quiet.
  key=${now//=waiting/=busy}
  working=0; [[ "$key" == *"=busy"* ]] && working=1
  if [[ "$key" != "${last//=waiting/=busy}" ]] || { (( working )) && (( beats >= long )); }; then
    node "$cli" send --name supervisor-heartbeat --to "$sup" \
      --text "Heartbeat $(date -u +%H:%MZ). Branches: ${now:-none} (was: ${last:-none}). An idle branch without a final report may have stalled: check its pane and worktree, act, update your record." \
      && { last="$now"; beats=0; } \
      || echo "$(date -u +%H:%M:%SZ) send failed"
  fi
done
