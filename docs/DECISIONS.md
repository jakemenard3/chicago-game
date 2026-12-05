# Decisions

## Locked
- D-1 (Jake, 2026-12-04): "build off of the GTA hype, but you know technically it's not 'actually GTA' so we don't get sued." No GTA name or marks anywhere.
- D-2 (Jake, 2026-12-04): "We want the game to be like a big chicago and then endless corn surroundings with highways and then dangerous tornadoes, all like GTA but 'not GTA'."
- D-3 (Jake, 2026-12-04): experience is named "Escape the City"; repo `chicago-game`; local folder ChicagoGame is a copy of the RFG folder, "edit and delete and add items from this folder as needed."

- D-4 (Jake, 2026-12-04 17:29): violence: "none against civilians, but civilians can be witty, funny, helpful, or get in the way."
- D-5 (Jake, 2026-12-04 17:29): first build: "downtown core with outer suburban neighborhoods, mixed highway interchange in between both and through the city, doesn't need to be perfectly realistic but some sort of realistic system would provide a good first encounter for the player."
- D-6 (Jake, 2026-12-04 17:29): "No Live AI Dialogue, but if we work on the assumption of layered game interactions. Each layer exponentially creates more scenarios and interactions and ways to play the game."
- D-7 (Jake, 2026-12-04 17:29): publish to phone: "not yet."

- D-8 (Jake, 2026-12-04 17:34): map sketch SK-1 approved ("Rest is SKP"): "Lake East and slightly traversable too. Yes 3 highways with interhchanges as well. Some will act as tollways to each other."
- D-9 (Jake, 2026-12-04 17:34): "Interaction layers look good." The seven layers: places, vehicles, people, reactions, jobs, memory, world events.

- D-10 (Jake, 2026-12-04 17:50): "City is much too uniform but I know it is just a first draft... the city does look kind of cool with the different height skyscrapers." "Keep road names funnier." "Yes real ramps and bridges and land changes later."
- D-11 (Jake, 2026-12-04 17:50-17:54): a dozen agents building in parallel while the lead merges; "You can use other fable agents as well."

## Decided by the lead (Jake can overrule)
- L-1: Out of bounds = hazard stripes on the ground past the corn; stay there 2 s and a tornado spawns on you (from the meme that started the project).
- L-2: Wagon is an arcade slider (LinearVelocity + AngularVelocity), not a suspension car: stable on phones, cheap, physics comedy comes from what it hits.
- L-3: The map is a fixed road network in `MapRules` (segments + roundabouts), built once at server start; the seeded chunk road is gone.
- L-4: Interchanges are flat roundabouts for now (the slider wagon has not been tried on ramps). Bridges and ramps are a later step.
- L-5: Tollways: the ring (Cob Loop Tollway) and the diagonal (Husk Tollway) carry toll gantries; Kernel Expy (east-west) and Tassel Expy (north-south) are free. Tolls show "FREE TODAY" until money exists.
- L-6: Lake: drivable shallows and a pier out to the buoy line (1,000 studs); past the buoys a waterspout takes you, same rule as the map edge.
- L-7: The always-behind-you tornado chase is off in the open world. It returns as an event or job (layer 7), not constant pressure. Out of gas = crawl on fumes, never stuck.
- L-8: Road names are Chicago puns: Eisenshower Expy (east-west), Dan Cryin' Expy (north-south), Stevensdaughter Tollway (diagonal), Try-State Tollway (ring), Lake Sure Drive. Jake can rename.
- L-9: Space only lets you out of the wagon when it is nearly stopped; an empty wagon brakes to a stop (server takes it back).
- L-10: Each world piece and system is its own optional module (src/server/Gen/*, Traffic, Civilians, Storms, Economy); Main loads each with pcall so one broken module never stops the game.
- L-11: Minimap module exists but is switched off (`cfg.Minimap = false`): it draws far too large. Needs a fix and a sketch for Jake.

## Open
- O-3: City size and first district.
- O-5: Minimap / HUD for the open world: needs a sketch first.
