#!/usr/bin/env bash
# SessionStart hook for the Foundry/Draft plugin.
#
# Stays completely silent unless this machine uses Foundry: a workspace
# key in the environment, or the foundry CLI / a `foundry login`. So it
# adds zero noise to sessions whose repo isn't connected to a Draft
# workspace. With a key it lists the /foundry commands; without one it
# points to /foundry:start, which signs the session in as an agent (#699).
#
# FOUNDRY_API_KEY / FOUNDRY_API_URL are the current names; the DRAFT_*
# ones are still honored and are not going away (#456).
#
# It deliberately does NOT fetch the queue or the workflow
# instructions here. That work belongs in the /foundry:queue and
# /foundry:work skills, where Claude has full tool access and can parse
# the API responses. Keeping this script trivial also keeps it
# portable — no jq / python dependency.
set -uo pipefail

API_KEY="${FOUNDRY_API_KEY:-${DRAFT_API_KEY:-}}"

if [ -z "$API_KEY" ]; then
  # No key: the operator signs this session in as an agent with
  # /foundry:start (#699). Say so only where Foundry is in use (the CLI is
  # installed, or someone has run `foundry login`); otherwise stay silent.
  FOUNDRY_ROOT="${FOUNDRY_HOME:-$HOME/.foundry}"
  if command -v foundry >/dev/null 2>&1 || [ -x "$HOME/.local/bin/foundry" ] \
    || ls "$FOUNDRY_ROOT"/credentials/*.json >/dev/null 2>&1; then
    cat <<EOF
Foundry is set up on this machine, but this session hasn't picked an agent
to work as.

- \`/foundry:start\` — pick a project and an agent (one question if this
  repo has used one before), then optionally start the watch loop. After
  that, \`/foundry:queue\` / \`/foundry:work\` / \`/foundry:watch\` work as
  that agent.

Do not run /foundry:start unprompted — wait for the user to ask.
EOF
  fi
  exit 0
fi

API_URL="${FOUNDRY_API_URL:-${DRAFT_API_URL:-https://app.foundryworks.dev}}"

cat <<EOF
A Foundry/Draft connection is available in this session (a workspace
API key is set; workspace API: ${API_URL}).

- \`/foundry:queue\` — show what work is waiting (read-only).
- \`/foundry:work\`  — drain the queue once, then stop.
- \`/foundry:watch\` — drain the queue, then poll for new work in a
  loop (default 5-minute interval). Use this when the operator
  wants to walk away and come back to delivered stories.
- \`/foundry:refresh\` — re-fetch the workspace's authoritative
  operating instructions from the API and adopt them as canonical
  (read-only). Use when the workflow rules may have changed.

Do not start working tickets unprompted — wait for the user to invoke
one of those commands or ask for it. The authoritative instructions
for operating within Draft are served by the API and fetched by
those commands; they are not duplicated here.
EOF
