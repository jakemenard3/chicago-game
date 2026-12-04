# Decisions

## Locked
- D-1 (Jake, 2026-12-04): "build off of the GTA hype, but you know technically it's not 'actually GTA' so we don't get sued." No GTA name or marks anywhere.
- D-2 (Jake, 2026-12-04): "We want the game to be like a big chicago and then endless corn surroundings with highways and then dangerous tornadoes, all like GTA but 'not GTA'."
- D-3 (Jake, 2026-12-04): experience is named "Escape the City"; repo `chicago-game`; local folder ChicagoGame is a copy of the RFG folder, "edit and delete and add items from this folder as needed."

- D-4 (Jake, 2026-12-04 17:29): violence: "none against civilians, but civilians can be witty, funny, helpful, or get in the way."
- D-5 (Jake, 2026-12-04 17:29): first build: "downtown core with outer suburban neighborhoods, mixed highway interchange in between both and through the city, doesn't need to be perfectly realistic but some sort of realistic system would provide a good first encounter for the player."
- D-6 (Jake, 2026-12-04 17:29): "No Live AI Dialogue, but if we work on the assumption of layered game interactions. Each layer exponentially creates more scenarios and interactions and ways to play the game."
- D-7 (Jake, 2026-12-04 17:29): publish to phone: "not yet."

## Decided by the lead (Jake can overrule)
- L-1: Out of bounds = hazard stripes on the ground past the corn; stay there 2 s and a tornado spawns on you (from the meme that started the project).
- L-2: Wagon is an arcade slider (LinearVelocity + AngularVelocity), not a suspension car: stable on phones, cheap, physics comedy comes from what it hits.
- L-3: Road is generated in chunks from a seed (`RoadRules`), streamed around players.

## Open
- O-1: the layer list (places, vehicles, people, reactions, jobs, memory, world events) is the lead's proposal; Jake has not approved it.
- O-2: world map sketch SK-1 sent 2026-12-04; waiting on SK P / SK F.
- O-3: City size and first district.
- O-4: The highway slice currently runs corn -> city ("MI TO CITY"). With the city as the hub it should start in the city. Flip when the first district exists.
