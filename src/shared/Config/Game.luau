-- Every tunable number for Escape the City lives here. North = -Z, East = +X. Downtown is at the origin.
return {
	Seed = 20261204,
	-- map
	Edge = 11400, -- west / north / south map edge (hazard stripes start here)
	EdgeBand = 600,
	CoreHalf = 800,
	CoreStep = 200,
	SuburbHalf = 4000,
	RingRadius = 2400,
	LakeX = 1400, -- shoreline
	LakeDeepX = 2400, -- past the buoys: waterspout
	LakeDriveX = 1300,
	HighwayHalf = 28,
	StreetHalf = 12,
	Shoulder = 6,
	CornWidth = 300,
	RoundR = 120,
	StudsPerMile = 40,
	Names = { ew = "EISENSHOWER EXPY", ns = "DAN CRYIN' EXPY", diag = "STEVENSDAUGHTER TOLLWAY", ring = "TRY-STATE TOLLWAY", lake = "LAKE SURE DRIVE" },
	-- wagon
	MaxSpeed = 110,
	Accel = 38,
	Brake = 95,
	Reverse = 0.3,
	Turn = 1.45,
	Surface = { road = 1, shoulder = 0.9, pier = 1, lawn = 0.7, stubble = 0.6, corn = 0.32, water = 0.3, oob = 0.5 },
	FumesSpeed = 0.12, -- out of gas: crawl, never stuck
	FuelSeconds = 240,
	CanFuel = 60,
	GasRespawn = 45,
	OobTime = 2,
	Minimap = false, -- placeholder minimap (src/client/Minimap.luau) draws far too large; off until it is fixed and Jake has seen a sketch
	Billboards = {
		"CORN", "NEXT EXIT: NEVER", "WORLD'S 4TH LARGEST BALL OF TWINE", "FIREWORKS! (CLOSED)", "CHEESE CURDS 212 MI",
		"THE TORNADO IS BEHIND YOU", "ANTIQUES & BAIT", "INJURED? CALL DALE", "LAST GAS WAS BACK THERE",
		"YOU ARE HERE (CORN)", "SCENIC VIEW: CORN", "HONK IF YOU SEE A HILL",
	},
}
