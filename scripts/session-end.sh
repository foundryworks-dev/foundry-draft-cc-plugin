#!/usr/bin/env bash
# SessionEnd hook for the Foundry/Draft plugin.
#
# Releases the agent THIS session signed in as (/foundry:start, #699), so it
# frees up at once instead of after the server's 15-minute idle timeout. The
# MCP server already releases on exit; this is the backstop. Other sessions on
# the machine keep their agents: the lease file is found by walking up from
# this hook to the Claude Code process, whose pid names it.
#
# Fully best-effort and silent: nothing to do without node or a lease, and the
# server's idle timeout is the backstop if this doesn't run.
set -uo pipefail

if ! command -v node >/dev/null 2>&1; then
  exit 0
fi

node "${CLAUDE_PLUGIN_ROOT}/scripts/foundry-registry.js" release >/dev/null 2>&1 || true
exit 0
