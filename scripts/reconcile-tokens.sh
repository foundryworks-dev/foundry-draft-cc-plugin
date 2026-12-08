#!/usr/bin/env bash
# Stop hook for the Foundry/Draft plugin (#257).
#
# Launches the token-spend reconciler detached so it never adds latency to a
# turn and never blocks the session. The reconciler backfills agent_tokens_used
# on the agent's finished stories that recorded 0 tokens because their
# claim/finish didn't go through the MCP tools (pure-REST agent, or the MCP
# server dropped mid-session). It self-dedupes rapid runs and is fully
# best-effort.
#
# Stays completely silent unless this session has a credential (a workspace
# key, or an agent picked with /foundry:start) — zero noise in sessions whose
# repo isn't connected to a Draft workspace.
set -uo pipefail

if ! command -v node >/dev/null 2>&1; then
  exit 0
fi

# Resolve the credential here, not in the reconciler: once detached, the
# reconciler's parent exits and it is re-parented to init, so it can no longer
# walk up to this session's lease file (#699).
CRED="$(node "${CLAUDE_PLUGIN_ROOT}/scripts/foundry-registry.js" resolve 2>/dev/null)" || exit 0
[ -n "$CRED" ] || exit 0
TAB="$(printf '\t')"
KEY="${CRED%%"$TAB"*}"
URL="${CRED#*"$TAB"}"

# Detach: the reconciler runs in the background and this hook returns
# immediately, so the turn isn't delayed by its API calls.
FOUNDRY_API_KEY="$KEY" FOUNDRY_API_URL="$URL" \
  nohup node "${CLAUDE_PLUGIN_ROOT}/mcp/reconcile-tokens.js" >/dev/null 2>&1 &

exit 0
