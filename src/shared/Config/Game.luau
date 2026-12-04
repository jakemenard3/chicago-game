-- Every tunable number for Escape the City lives here.
return {
	Seed = 20261204,
	Chunk = 120, -- studs per road chunk
	Chunks = 200, -- 24,000 studs = "300 miles"
	CityChunks = 8,
	StartChunks = 8, -- no obstacles here
	RoadHalf = 14, -- two 14-stud lanes
	Shoulder = 5,
	CornStart = 20,
	FieldWidth = 300,
	WarnLat = 200,
	OobLat = 260,
	OobTime = 2,
	MaxSpeed = 110,
	Accel = 38,
	Brake = 95,
	Reverse = 0.3,
	CornSpeed = 0.32,
	Turn = 1.45,
	FuelSeconds = 85,
	CanFuel = 55,
	GasEvery = 24, -- chunks between gas cans
	Miles = 300,
	TornadoStart = 0.80, -- of MaxSpeed
	TornadoEnd = 0.94,
	GapStart = 5, -- seconds behind
	GapCap = 6,
	AheadChunks = 14,
	BehindChunks = 3,
	Billboards = {
		"CORN", "NEXT EXIT: NEVER", "WORLD'S 4TH LARGEST BALL OF TWINE", "FIREWORKS! (CLOSED)", "CHEESE CURDS 212 MI",
		"THE TORNADO IS BEHIND YOU", "ANTIQUES & BAIT", "INJURED? CALL DALE", "LAST GAS WAS BACK THERE",
		"YOU ARE HERE (CORN)", "SCENIC VIEW: CORN", "HONK IF YOU SEE A HILL",
	},
	Banners = { -- miles left -> text
		{ 298, "300 MILES OF CORN. THE CITY IS THAT WAY." }, { 250, "MILE 50: CORN." }, { 205, "MILE 95: STILL CORN." },
		{ 160, "THE CORN IS WATCHING." }, { 110, "MILE 190: MORE CORN." }, { 55, "YOU CAN ALMOST SEE THE CITY." }, { 13, "CITY LIMITS" },
	},
}
