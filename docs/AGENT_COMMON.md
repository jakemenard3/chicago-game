# Builder brief (common part) - Escape the City

You are a builder on Jake's Roblox game "Escape the City" (repo at /home/claude/chicago-game). The lead designed your piece; you execute it. Time box: about 6 minutes. Write your file EARLY (a working version within 3 minutes), then improve it. Stop when the time is up.

## Read first (fast, only these)
- src/shared/Config/Game.luau (all numbers; map: North = -Z, East = +X, downtown at the origin, everything flat at y = 0)
- src/shared/MapRules.luau (road network: map.segs {a,b,half,kind,name,dir,len}, map.rounds {c,r,name,plaza}, map.rural {name,a,dir,len}, map.tolls; surface(), place(), oob(), inLake())
- src/server/WorldKit.luau (helpers: WorldKit.part(props, parent) makes an anchored smooth Part; cow, bale, gas, billboard, barn builders)
- src/server/CarKit.luau and src/server/Main.server.luau only if your task touches wagons.

## Hard rules
- Create ONLY the file(s) named in your task. Do not edit any other file. No git commands. The lead merges.
- Luau for Roblox. Module returns a table. Server gen modules expose `build(ctx)`; systems expose `start(ctx)`. ctx = { map, cfg, Map (MapRules module), WorldKit, parent (a Folder to put instances in), fx (RemoteEvent "Fx": fx:FireAllClients("pop", wagonModel, "TEXT") shows a pop-up to that wagon's riders), blowAway (function(wagonModel, cause) that throws a wagon and kills its riders) }.
- Everything is flat: ground top is y = 0. No ramps, no slopes, no terrain.
- No asset ids at all (no meshes, textures, decals, sounds, animations by id): they cannot be verified here. Parts, wedges, cylinders, balls, SpecialMesh shapes, SurfaceGui / BillboardGui text and built-in materials only. Fonts: Enum.Font.Bangers or GothamBold.
- Performance: stay inside the part budget in your task. Decorative parts: CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false. Call task.wait() every ~120 parts while building. Use Random.new(cfg.Seed + <your own offset>) so the world is the same every run.
- Never place anything on a road: check `ctx.Map.surface(map, pos)` returns a kind other than "road" / "shoulder" (or keep clear of every seg by seg.half + 8 and every roundabout by r + 8).
- Never use the name GTA or anything from that series. No violence against civilians. Humour is welcome: witty, Midwest, corn.
- Words: say "home", never "house", in any text players see.
- Wagons: Models tagged "Wagon" (CollectionService) in workspace.Wagons, PrimaryPart "Chassis", attributes Owner (UserId), Fuel (0-100), State.
- Compile check before you finish: `/home/claude/bin/lune run /home/claude/bin/luacheck.luau <your files>` must print OK. Fix anything it reports.

## Ruled out (do not try)
- The old seeded chunk road and RoadRules: deleted. The map is the fixed MapRules network.
- Ramps, bridges, hills: the wagon is a flat slider; slopes are a later step.
- Streaming or spawning world pieces around players: the world is built once at server start.
- Live AI dialogue for civilians: Jake said no. Rules and canned witty lines only.

## Report (your final message, 6 lines max)
1. File(s) written. 2. Public API exactly as the lead should call it. 3. Rough part / instance count. 4. What you did not finish or did not check. 5. Anything the lead must change elsewhere to hook it up. 6. Compile check result.
