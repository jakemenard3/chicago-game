# Escape the City (repo chicago-game)

Jake's Roblox open-world game: a big Chicago-style city in the middle, endless corn and highways around it, dangerous tornadoes, hazard-striped map edge. "Like GTA but not GTA."

## Standing rules
- Never use the name GTA, Rockstar marks, fonts, characters or missions anywhere (title, thumbnail, description, code comments shown to players). Real city and highway names are fine.
- Working branch: `build`. One code push per batch. Docs-only commits carry `[skip ci]`.
- Layout: numbers in `src/shared/Config/*`, pure maths in `*Rules` modules (specs in `tests/`), server-authoritative state, client only drives the wagon it owns and draws HUD/effects.
- Rojo folder on Jake's PC: `C:\Users\jakem\OneDrive\Documents\ChicagoGame\RollGold` (folder name is a leftover from the Roll for Gold copy; `default.project.json` there still says RollForGold, harmless). Sync with `apply_sync.py _syncs/sync_<sha>.tgz` (see skill roblox-studio-sync). Studio experience: "Escape the City", placeId 94392997095948.
- Art upload folder: `ChicagoGame\art`.
- Decisions go in `docs/DECISIONS.md` with Jake's words; status in `docs/HANDOFF.md`; things waiting on his eyes in `docs/JAKE_REVIEW.md`.
- Follow `jakemenard3/claude-tools` PLAYBOOK.md for everything not written here.
- Dev aid: set attribute `AutoDrive = true` on a wagon (server) and it drives itself down the right lane.
