# Handoff (2026-12-04, first session)

## JAKE'S OPEN LIST
Desktop:
- K3: Play the city batch in Studio (you start in the wagon downtown facing west). Judge: downtown variety, landmarks, suburbs, corn look, farm stops, lakefront and pier, traffic, civilians and their lines, tornadoes in the corn, tolls and the Corn Run job, the jump-out fix.
- K4: When images are needed: Assistant panel > settings gear > MCP Permissions > add ChicagoGame\art as an upload folder.
Chat:
- Q7: Road names now: Eisenshower Expy, Dan Cryin' Expy, Stevensdaughter Tollway, Try-State Tollway, Lake Sure Drive. Funny enough, or push further?
Next free codes: K5, Q8.

## State
Branch `build`. Synced to Studio as 45325b5-test (place saved).
Built this batch by 11 agents + lead merge: Gen/Downtown (7 block archetypes, lamps), Gen/Landmarks (Corn Tower, Ferris wheel, stadium, water tower, grain elevator), Gen/Suburbs (10 neighborhoods of homes), Gen/Corn (banded fields, stalk edge, harvested gaps), Gen/FarmStops (8 gas stations, 4 farm towns), Gen/Lake (pier dressing, beach, sailboats, lighthouse, breakwater), Traffic (60 rule-driven vehicles), Civilians (70 pedestrians with jobs, moods, 79 lines), Storms (3 roaming tornadoes that hunt wagons in corn), Economy (cash, tolls, transfer rule, Corn Run delivery job), Minimap (off). Lead: jump-out fix, empty wagon brakes, road names, optional-module loader.
Seen working in Studio Play: every module loads and starts with no errors; about 13,000 instances; server at 60 fps; wagon drives west; StormDist updates; cash starts at 50; road name shows in the HUD.
NOT checked (nobody has looked at any of it up close): the look of every Gen module (roof wedges, sign text facing, part counts by eye), traffic behaviour and collisions, civilian reactions, tornado pull and kills, tolls, the job flow, the jump-out fix by hand, phone controls, two players.
Known issues: minimap draws far too large (off). Storm pull is a server impulse on a client-owned wagon and will be weak. MapRules props (cows, bales, billboards) can land on farm stop pads. Suburb loop streets drive as lawn. Traffic drives straight through roundabouts. No sound. No specs or CI.

## Next steps
1. Lead look pass through every module in Play (jakes-eye-check), fix what fails, then one batch review before merging to main.
2. Minimap: fix sizing, sketch for Jake, turn on.
3. Sound; cash and job marker in the HUD; ramps and bridges (D-10).

## Skills loaded this session
repo-session-start-handoff, roblox-studio-sync, sketch-first-change; Roblox skill rbx-permissions. Agent briefs followed docs/AGENT_COMMON.md (goal, file owned, RULED OUT, CONSTRAINTS, report format).

## Starter message
Escape the City. Attach jakemenard3/chicago-game (push, branch build) and jakemenard3/claude-tools (read). Read docs/HANDOFF.md (open list first), CLAUDE.md, DECISIONS D-4 to D-11 and L-3 to L-11. Ask me to approve the ChicagoGame folder (with delete), Roblox Studio and computer use. Next: look pass on the city batch, minimap fix + sketch, sound. Shorthand on. Keep replies short.
