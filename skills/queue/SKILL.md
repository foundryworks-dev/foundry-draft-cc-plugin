---
description: Show the Foundry/Draft agent queue — a read-only snapshot of the stories waiting to be worked, without claiming or modifying anything.
---

# Show the Draft queue

Read-only. Does not claim, start, or modify any story.

## Steps

1. Call `mcp__foundry__queue` — the `foundry` MCP tool bundled with this
   plugin. It uses `FOUNDRY_API_KEY` if set, otherwise the agent this
   session picked with `/foundry:start`. If it reports "No Foundry agent
   selected", tell the user to run `/foundry:start`, and stop.
2. Summarize the stories that still need work (i.e. not yet finished
   or accepted): story number, type, state, points, and title — in the
   queue's priority order.
3. Stop there. To actually pick something up, the user runs
   `/foundry:work`.
