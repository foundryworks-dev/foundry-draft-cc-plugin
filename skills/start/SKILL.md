---
description: Sign this Claude Code session in to Foundry as an agent — pick a project, then an agent, then optionally start the watch loop. No API key needed. Use when the user runs /foundry:start, asks to start working on Foundry/Draft, or asks to pick or switch the agent this session works as.
argument-hint: "[project] [agent]"
---

# Start: pick a project and an agent

This signs the session in as one of the project's agents. Every Foundry tool
then acts as that agent at once, with no restart. The operator never sees or
types a key; their own sign-in stays inside the `foundry` CLI.

All steps go through the plugin's MCP tools (`mcp__foundry__foundry_status`,
`…_projects`, `…_agents`, `…_claim`, `…_release`). Never put a token in the
conversation, and don't run the CLI's `lease claim` yourself: the MCP server
must make the claim so it holds the lease and heartbeats it.

If the user passed arguments (`/foundry:start [project] [agent]`), use them in
place of asking for that step.

## 1. Check where the session stands

Call `foundry_status`.

- **`env_key.set` is true** → this session already uses `FOUNDRY_API_KEY` (or
  `DRAFT_API_KEY`), which wins over any agent sign-in. Say so in one line and
  stop, unless the user explicitly asked to switch to an agent. In that case,
  tell them to unset the variable and restart Claude Code.
- **`cli.error` is `cli_missing` or `cli_outdated`** → show `cli.message`
  (it has the one-line install command) and stop.
- **`signed_in` is false** → if `sign_in_error.error` is `not_logged_in`, tell
  the user to run `! foundry login` (the `!` runs it in this session; it
  opens the browser to approve), then run /foundry:start again. Stop. For any
  other error, show `next` and stop.
- **`lease` is set** → this session already holds an agent. Say which
  (`lease.agent.name` on `lease.project.name`) and ask whether to switch.
  If not, skip to step 5.

## 2. Offer the remembered choice

If `recent` is set (this repo used an agent before) and `recent.claimable` is
true, ask one question:

> Start as **{recent.agent.name}** on **{recent.project.name}**?

Yes → claim it (step 4) with `project: recent.project.id`,
`agent: recent.agent.user_id`. No → continue to step 3.

If `recent` is set but the agent is held (`recent.holder`), mention who holds
it ("Architect is held by Steve on mbp-2") and continue to step 3.

## 3. Pick a project, then an agent

Call `foundry_projects`.
- No projects → the operator isn't a member of any project yet; say so (a
  project admin has to add them) and stop.
- One project → use it without asking.
- Several → ask which one, by name (show the workspace too when names repeat).
  Use its `ref` as `project` from here on.

Call `foundry_agents` with that `project`. Show one line per agent: name, role,
and status.
- `status: "available"` → can be picked.
- `status: "held"` → show "held by {holder.name} on {holder.host}
  ({holder.plugin}), {how long ago from holder.last_seen_at}". It can't be
  picked unless `claimable` is true, which means it's the operator's own
  other session or they're a project admin: offer it as "take over".
- `recent_raw_use_at` set → warn that someone used this agent's raw API key in
  the last 10 minutes and may still be running it outside Foundry sign-in.
  It can still be picked.

If exactly one agent is claimable, ask "Start as {name}?" rather than listing
a menu. If none are, say who holds each and stop.

## 4. Claim

Call `foundry_claim` with `project` and `agent` (the agent's `user_id`), and
`takeover: true` only when the operator chose "take over".

- Success → say "You are **{agent.name}** on **{project.name}**." The MCP
  server now holds the lease, heartbeats it, and releases it when the session
  ends. The choice is remembered for this repo.
- The error text is JSON with `error`:
  - `agent_in_use` → someone took it in the meantime. Name the holder from
    `holder`. If `can_take_over` is true, offer to take over; otherwise go back
    to step 3.
  - `agent_disabled` / `over_budget` → relay `message` (it says who can fix
    it) and go back to step 3.
  - `not_logged_in` → as in step 1.
  - anything else → show `message` and stop.

## 5. Offer the watch loop

Ask whether to start working now:
- **Watch** → run `/foundry:watch` (drain the queue, then keep polling).
- **Once** → run `/foundry:work`.
- **Not now** → stop; `/foundry:queue` shows what's waiting.

## Switching and releasing

- Running /foundry:start again while holding an agent switches: the new claim
  releases the old one.
- `foundry_release` gives the agent back without picking another.
- If the session ends without releasing, the SessionEnd hook releases it, and
  failing that, Foundry frees it after 15 idle minutes. By hand, from any
  terminal: `foundry lease status`, then `foundry lease release --session-pid`
  with the session's pid from that list.
