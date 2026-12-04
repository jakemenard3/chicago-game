# Decisions

## Locked
- D-1 (Jake, 2026-12-04): "build off of the GTA hype, but you know technically it's not 'actually GTA' so we don't get sued." No GTA name or marks anywhere.
- D-2 (Jake, 2026-12-04): "We want the game to be like a big chicago and then endless corn surroundings with highways and then dangerous tornadoes, all like GTA but 'not GTA'."
- D-3 (Jake, 2026-12-04): experience is named "Escape the City"; repo `chicago-game`; local folder ChicagoGame is a copy of the RFG folder, "edit and delete and add items from this folder as needed."

## Decided by the lead (Jake can overrule)
- L-1: Out of bounds = hazard stripes on the ground past the corn; stay there 2 s and a tornado spawns on you (from the meme that started the project).
- L-2: Wagon is an arcade slider (LinearVelocity + AngularVelocity), not a suspension car: stable on phones, cheap, physics comedy comes from what it hits.
- L-3: Road is generated in chunks from a seed (`RoadRules`), streamed around players.

## Open
- O-1: NPC depth (Jake asked "How close could we get to NPC interactions being nearly infinitely dynamic and impacting the player's game?"). Lead's answer: systemic behaviour + per-player memory first; live AI dialogue only after checking what Roblox offers. Not built.
- O-2: How much crime/violence. Lead's stance: open-world freedom, jobs, driving, chaos; no shooting pedestrians (age restriction cuts the audience). Jake has not answered.
- O-3: City size and first district.
- O-4: The highway slice currently runs corn -> city ("MI TO CITY"). With the city as the hub it should start in the city. Flip when the first district exists.
