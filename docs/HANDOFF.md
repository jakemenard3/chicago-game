# Handoff (2026-12-04, first session)

## JAKE'S OPEN LIST
Desktop:
- K2: Game Settings > Security > Enable Studio Access to API Services (needed once saves exist).
- K3: Play the road skeleton in Studio. You start in the wagon downtown facing west. Judge: driving feel and speed, downtown scale, roundabout interchanges, the lake and pier, how long the drive to the edge feels.
- K4: When images are needed: Assistant panel > settings gear > MCP Permissions > add ChicagoGame\art as an upload folder. (Asset read/write, game read and data store read already pass.)
Chat:
- Q5: Road names are placeholders (Kernel Expy, Tassel Expy, Husk Tollway, Cob Loop Tollway, Lakefront Drive, Kernel Plaza). Keep or rename?
- Q6: Flat roundabout interchanges now, real ramps and bridges later: OK as the order?
Next free codes: K5, Q7.

## State
Branch `build`. Synced to Studio as e235da5-test (place saved).
Built: MapRules road network; ground tiles (stubble, suburb lawn, lake); hazard-stripe edge on west/north/south; downtown 8x8 block grid with building masses and The Kernel landmark at Kernel Plaza; ring tollway (C shape closed by Lakefront Drive); three highways; four roundabout interchanges with name signs; six toll gantries; three suburban arterials; beach, pier, buoy line; corn strips, billboards, barns, cows, bales and gas cans (respawning) on the rural stretches; surface speeds (road, shoulder, lawn, stubble, corn, water); place label HUD; map-edge tornado and deep-water waterspout.
Seen working in Studio Play (autodrive + data + two screenshots): map builds in about 4 s, wagon spawns downtown with the player seated, drives west at 110 through downtown and suburbs, roundabout island deflects it, lawn slows it to 77, place label reads SUBURBS, corn strip and billboard visible.
NOT checked: hand steering, phone controls, toll pop, gas pickup and respawn, cows / bales / honk, lake, pier, buoys, map-edge and waterspout kills, skyline from far away, two players, north / south / diagonal highways end to end.
Known rough: corn is a flat dark slab; no homes in the suburbs; no traffic or people; no sound; no minimap; no specs or CI.

## Next steps
1. Look pass on corn; sound; minimap + HUD sketch.
2. Layer 3-4 first slice: civilians and traffic with reactions (downtown first).
3. MapRules spec + CI from claude-tools.

## Skills loaded this session
repo-session-start-handoff, roblox-studio-sync, sketch-first-change; Roblox skill rbx-permissions.

## Starter message
Escape the City. Attach jakemenard3/chicago-game (push, branch build) and jakemenard3/claude-tools (read). Read docs/HANDOFF.md (open list first), CLAUDE.md, DECISIONS D-4 to D-9 and L-3 to L-8. Ask me to approve the ChicagoGame folder (with delete), Roblox Studio and computer use. Next: corn look, sound, minimap sketch, first civilians and traffic. Shorthand on. Keep replies short.
