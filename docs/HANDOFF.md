# Handoff (2026-12-04, first session)

## JAKE'S OPEN LIST
Desktop:
- K1: Studio MCP permissions for "Escape the City": asset read + write, game read, data store read, ChicagoGame\art as an upload folder.
- K2: Game Settings > Security > Enable Studio Access to API Services.
- K3: Play the highway slice (Play in Studio; you start in the wagon). Judge: driving feel, speed, the corn look, the tornado.
Chat:
- Q1: How much crime/violence do you want? (lead recommends none against pedestrians)
- Q2: First city district to build: downtown core, a neighbourhood, or the highway interchange at the city edge?
- Q3: Say "publish after each batch" if you want phone builds.
Next free codes: K4, Q4.

## State
Branch `build`. First slice synced to Studio as `a4b9fe2-test`.
Built: seeded chunked highway with gentle curves, corn fields, hazard-stripe out-of-bounds, station wagon (driver + 3 passengers), fuel + gas cans, cows and hay bales (physics), honk scatters cows, billboards, barns, per-wagon tornado chase, city-limits end zone, HUD (gas, miles, tornado seconds, banners, out-of-bounds warning, end card).
Seen working in Studio Play (autodrive + data + one screenshot): wagon spawns with the player seated, drives at 110 studs/s, follows the road, chunks stream, gas can pickup raises fuel, tornado spawns and closes when stopped, catch flings the wagon, player dies and respawns in a new wagon.
NOT checked: steering by hand, phone controls, cow / bale hits, honk, out-of-bounds kill, the win at the city, two players, sound (there is none yet).
Known rough: corn edge reads as a hedge with fence posts; no traffic; no sound; no specs for RoadRules; no CI.
Also in repo: `proto/nothing_but_corn.html`, the phone browser prototype of the same loop.

## Next steps
1. Jake's answers to Q1-Q3, then a slice plan for the city (district 1 + traffic + ~20 systemic NPCs).
2. Fix the corn look; add sound, traffic (tractors, oncoming), RoadRules spec + CI from claude-tools.
3. Check what Roblox offers for generated NPC dialogue (rbx-docs-search) before promising it.

## Skills loaded this session
repo-session-start-handoff, roblox-studio-sync.

## Starter message
Escape the City. Attach jakemenard3/chicago-game (push, branch build) and jakemenard3/claude-tools (read). Read docs/HANDOFF.md (open list first), CLAUDE.md, DECISIONS O-1 to O-4. Ask me to approve the ChicagoGame folder (with delete), Roblox Studio and computer use. Next: my Q1-Q3 answers, city slice plan, corn look, sound, traffic. Shorthand on. Keep replies short.
