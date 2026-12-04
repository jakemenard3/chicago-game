-- Lakefront: pier dressing, beach, sailboats, lighthouse, breakwater, waves, warning floats. Server only.
-- Everything goes in a Model "Lakefront" under ctx.parent. Deterministic (cfg.Seed + 606).
local Lake = {}

local PIER_Z = 300
local PIER_HALF = 16
local PIER_TOP = 0.3

local COL = {
	wood = Color3.fromRGB(150, 108, 66),
	woodDark = Color3.fromRGB(104, 74, 46),
	white = Color3.fromRGB(245, 243, 236),
	red = Color3.fromRGB(205, 44, 40),
	rock = Color3.fromRGB(120, 122, 126),
	rockDark = Color3.fromRGB(92, 94, 99),
	wave = Color3.fromRGB(150, 205, 240),
	metal = Color3.fromRGB(60, 62, 68),
	lamp = Color3.fromRGB(255, 232, 170),
	yellow = Color3.fromRGB(250, 205, 50),
}
local BRIGHT = {
	Color3.fromRGB(235, 60, 60),
	Color3.fromRGB(250, 205, 50),
	Color3.fromRGB(50, 150, 235),
	Color3.fromRGB(60, 190, 110),
	Color3.fromRGB(240, 120, 40),
	Color3.fromRGB(225, 80, 170),
	Color3.fromRGB(150, 90, 220),
	Color3.fromRGB(40, 200, 200),
}

function Lake.build(ctx)
	local cfg, WorldKit = ctx.cfg, ctx.WorldKit
	local rng = Random.new(cfg.Seed + 606)
	local shoreX = cfg.LakeX or 1400
	local deepX = cfg.LakeDeepX or 2400
	local driveX = cfg.LakeDriveX or 1300

	local model = Instance.new("Model")
	model.Name = "Lakefront"
	model.Parent = ctx.parent

	local count = 0
	-- solid = true: collides. Otherwise pure decoration.
	local function mk(props, solid, parent)
		props.Material = props.Material or Enum.Material.SmoothPlastic
		local p = WorldKit.part(props, parent or model)
		if not solid then
			p.CanCollide = false
			p.CanQuery = false
			p.CanTouch = false
		end
		count += 1
		if count % 120 == 0 then
			task.wait()
		end
		return p
	end
	-- upright cylinder: pos = centre, h = height, d = diameter
	local function cyl(pos, h, d, color, solid, material, parent)
		return mk({
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(h, d, d),
			CFrame = CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(90)),
			Color = color,
			Material = material,
		}, solid, parent)
	end
	local function label(part, face, text, textColor, bg)
		local g = Instance.new("SurfaceGui")
		g.Face = face
		g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		g.PixelsPerStud = 20
		g.LightInfluence = 0.4
		local t = Instance.new("TextLabel")
		t.Size = UDim2.fromScale(1, 1)
		t.BackgroundTransparency = bg and 0 or 1
		if bg then
			t.BackgroundColor3 = bg
		end
		t.BorderSizePixel = 0
		t.Font = Enum.Font.Bangers
		t.TextScaled = true
		t.TextColor3 = textColor
		t.Text = text
		t.Parent = g
		g.Parent = part
	end
	local function onRoad(pos)
		local ok, kind = pcall(function()
			return ctx.Map.surface(ctx.map, pos)
		end)
		return ok and (kind == "road" or kind == "shoulder")
	end
	local function sub(name)
		local m = Instance.new("Model")
		m.Name = name
		m.Parent = model
		return m
	end

	---------------------------------------------------------------- PIER
	local pier = sub("Pier")
	local railX0, railX1 = driveX + 40, 1870 -- stop short of the Ferris wheel zone
	local railLen = railX1 - railX0
	for _, side in { -1, 1 } do
		local rz = PIER_Z + side * (PIER_HALF + 0.75) -- just outside the deck, so the deck stays clear
		mk({ Size = Vector3.new(railLen, 0.5, 0.5), Position = Vector3.new((railX0 + railX1) / 2, PIER_TOP + 3.4, rz), Color = COL.white }, true, pier)
		mk({ Size = Vector3.new(railLen, 0.3, 0.3), Position = Vector3.new((railX0 + railX1) / 2, PIER_TOP + 1.8, rz), Color = COL.white }, false, pier)
		for x = railX0, railX1, 20 do
			mk({ Size = Vector3.new(0.7, 3.6, 0.7), Position = Vector3.new(x, PIER_TOP + 1.8, rz), Color = COL.woodDark, Material = Enum.Material.Wood }, true, pier)
		end
	end
	-- 10 lamp posts on the rail line, alternating sides
	for i = 0, 9 do
		local side = (i % 2 == 0) and -1 or 1
		local x = 1380 + i * 50
		local z = PIER_Z + side * (PIER_HALF - 0.6)
		cyl(Vector3.new(x, PIER_TOP + 7, z), 14, 0.7, COL.metal, false, Enum.Material.Metal, pier)
		mk({ Size = Vector3.new(0.5, 0.5, 3), Position = Vector3.new(x, PIER_TOP + 13.8, z - side * 1.4), Color = COL.metal, Material = Enum.Material.Metal }, false, pier)
		local globe = mk({ Shape = Enum.PartType.Ball, Size = Vector3.new(2, 2, 2), Position = Vector3.new(x, PIER_TOP + 12.8, z - side * 2.6), Color = COL.lamp, Material = Enum.Material.Neon }, false, pier)
		local l = Instance.new("PointLight")
		l.Range, l.Brightness, l.Color, l.Shadows = 36, 1.2, COL.lamp, false
		l.Parent = globe
	end
	-- 6 benches along the south rail, facing the deck
	for i = 0, 5 do
		local x = 1455 + i * 70
		local z = PIER_Z + PIER_HALF - 4
		mk({ Size = Vector3.new(8, 0.5, 2.6), Position = Vector3.new(x, PIER_TOP + 1.7, z), Color = COL.wood, Material = Enum.Material.Wood }, false, pier)
		mk({ Size = Vector3.new(8, 2.2, 0.5), Position = Vector3.new(x, PIER_TOP + 2.9, z + 1.4), Color = COL.wood, Material = Enum.Material.Wood }, false, pier)
		mk({ Size = Vector3.new(7, 1.5, 0.6), Position = Vector3.new(x, PIER_TOP + 0.75, z), Color = COL.metal, Material = Enum.Material.Metal }, false, pier)
	end
	-- 3 striped food stands along the north rail, counters facing the deck
	local stands = {
		{ x = 1500, text = "CORN DOG", a = Color3.fromRGB(225, 50, 45), b = COL.white },
		{ x = 1640, text = "ELOTE", a = Color3.fromRGB(60, 170, 90), b = COL.yellow },
		{ x = 1780, text = "DEEP DISH (2 HR WAIT)", a = Color3.fromRGB(40, 110, 215), b = COL.white },
	}
	for _, s in stands do
		local z = PIER_Z - PIER_HALF + 4.5
		mk({ Size = Vector3.new(14, 4, 7), Position = Vector3.new(s.x, PIER_TOP + 2, z), Color = COL.white }, false, pier)
		mk({ Size = Vector3.new(14.6, 0.4, 2), Position = Vector3.new(s.x, PIER_TOP + 4.1, z + 4), Color = COL.woodDark, Material = Enum.Material.Wood }, false, pier)
		mk({ Size = Vector3.new(0.6, 6, 0.6), Position = Vector3.new(s.x - 6.7, PIER_TOP + 7, z - 3.2), Color = COL.metal }, false, pier)
		mk({ Size = Vector3.new(0.6, 6, 0.6), Position = Vector3.new(s.x + 6.7, PIER_TOP + 7, z - 3.2), Color = COL.metal }, false, pier)
		-- striped awning, 7 strips, tilted toward the deck
		for k = 0, 6 do
			mk({
				Size = Vector3.new(2.2, 0.3, 10),
				CFrame = CFrame.new(s.x - 6.6 + k * 2.2, PIER_TOP + 9.6, z + 1) * CFrame.Angles(math.rad(12), 0, 0),
				Color = (k % 2 == 0) and s.a or s.b,
				Material = Enum.Material.Fabric,
			}, false, pier)
		end
		local sign = mk({ Size = Vector3.new(15, 3, 0.4), Position = Vector3.new(s.x, PIER_TOP + 12.6, z + 1), Color = s.a }, false, pier)
		label(sign, Enum.NormalId.Back, s.text, COL.white)
		label(sign, Enum.NormalId.Front, s.text, COL.white)
	end
	-- bunting across the entrance
	do
		local bx = driveX + 46
		for _, side in { -1, 1 } do
			mk({ Size = Vector3.new(0.6, 15, 0.6), Position = Vector3.new(bx, PIER_TOP + 7.5, PIER_Z + side * (PIER_HALF + 1.8)), Color = COL.white }, true, pier)
		end
		mk({ Size = Vector3.new(0.15, 0.15, 36), Position = Vector3.new(bx, PIER_TOP + 14.6, PIER_Z), Color = COL.white }, false, pier)
		for k = 0, 11 do
			local z = PIER_Z - 16.5 + k * 3
			mk({
				Size = Vector3.new(0.15, 2.4, 2.2),
				CFrame = CFrame.new(bx, PIER_TOP + 13.3 + math.abs(k - 5.5) * 0.12, z),
				Color = BRIGHT[k % #BRIGHT + 1],
				Material = Enum.Material.Fabric,
			}, false, pier)
		end
	end
	-- arch sign "THE PIER" at x = 1420
	do
		local ax = shoreX + 20
		for _, side in { -1, 1 } do
			mk({ Size = Vector3.new(2.4, 22, 2.4), Position = Vector3.new(ax, PIER_TOP + 11, PIER_Z + side * (PIER_HALF + 2)), Color = COL.woodDark, Material = Enum.Material.Wood }, true, pier)
		end
		local beam = mk({ Size = Vector3.new(1.6, 7, 40), Position = Vector3.new(ax, PIER_TOP + 21, PIER_Z), Color = Color3.fromRGB(28, 60, 110) }, false, pier)
		label(beam, Enum.NormalId.Left, "THE PIER", COL.yellow)
		label(beam, Enum.NormalId.Right, "THE PIER", COL.yellow)
		mk({ Size = Vector3.new(2, 0.8, 42), Position = Vector3.new(ax, PIER_TOP + 25, PIER_Z), Color = COL.yellow }, false, pier)
	end

	---------------------------------------------------------------- BEACH
	local beach = sub("Beach")
	local Z0, Z1 = -1800, 1800
	-- boardwalk, 12 wide along x = 1330 (thin, no collision: nothing for a wagon to catch on)
	for i = 0, 3 do
		local zc = Z0 + 450 + i * 900
		mk({ Size = Vector3.new(12, 0.2, 900), Position = Vector3.new(driveX + 30, 0.1, zc), Color = COL.wood, Material = Enum.Material.WoodPlanks }, false, beach)
	end
	local netZ = { -1200, -400, 700, 1400 }
	local chairZ = { -1500, -900, -300, 600, 1200, 1700 }
	local function beachSpot(xmin, xmax)
		for _ = 1, 30 do
			local x, z = rng:NextNumber(xmin, xmax), rng:NextNumber(Z0, Z1)
			local ok = math.abs(z - PIER_Z) > 34
			for _, nz in netZ do
				if math.abs(z - nz) < 26 and x > 1352 and x < 1380 then
					ok = false
				end
			end
			for _, cz in chairZ do
				if math.abs(z - cz) < 10 and x > 1376 then
					ok = false
				end
			end
			if ok and not onRoad(Vector3.new(x, 0, z)) then
				return x, z
			end
		end
		return nil, nil
	end
	-- 40 umbrellas
	for i = 1, 40 do
		local x, z = beachSpot(1344, 1392)
		if x then
			local tilt = CFrame.Angles(math.rad(rng:NextNumber(-8, 8)), 0, math.rad(rng:NextNumber(-8, 8)))
			local base = CFrame.new(x, 0, z) * tilt
			mk({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(8, 0.35, 0.35), CFrame = base * CFrame.new(0, 4, 0) * CFrame.Angles(0, 0, math.rad(90)), Color = COL.white }, false, beach)
			local top = mk({ Size = Vector3.new(10, 2.6, 10), CFrame = base * CFrame.new(0, 8, 0), Color = BRIGHT[(i - 1) % #BRIGHT + 1], Material = Enum.Material.Fabric }, false, beach)
			local mesh = Instance.new("SpecialMesh")
			mesh.MeshType = Enum.MeshType.Sphere
			mesh.Parent = top
		end
	end
	-- 60 towels
	for i = 1, 60 do
		local x, z = beachSpot(1342, 1394)
		if x then
			mk({
				Size = Vector3.new(3, 0.1, 6),
				CFrame = CFrame.new(x, 0.12, z) * CFrame.Angles(0, math.rad(rng:NextNumber(0, 180)), 0),
				Color = BRIGHT[(i * 3) % #BRIGHT + 1],
				Material = Enum.Material.Fabric,
			}, false, beach)
		end
	end
	-- 6 lifeguard chairs, looking at the water
	for _, z in chairZ do
		local x = 1386
		for _, o in { { -2, -2 }, { 2, -2 }, { -2, 2 }, { 2, 2 } } do
			mk({ Size = Vector3.new(0.6, 10, 0.6), Position = Vector3.new(x + o[1], 5, z + o[2]), Color = COL.white, Material = Enum.Material.Wood }, false, beach)
		end
		mk({ Size = Vector3.new(5, 0.6, 5), Position = Vector3.new(x, 10, z), Color = COL.white, Material = Enum.Material.Wood }, false, beach)
		mk({ Size = Vector3.new(0.6, 4, 5), Position = Vector3.new(x - 2.2, 12.2, z), Color = COL.red }, false, beach)
		mk({ Size = Vector3.new(6, 0.4, 6), Position = Vector3.new(x, 16, z), Color = COL.red }, false, beach)
	end
	-- 4 volleyball nets (net runs east-west)
	for _, z in netZ do
		local x = 1366
		mk({ Size = Vector3.new(0.5, 9, 0.5), Position = Vector3.new(x - 11, 4.5, z), Color = COL.metal }, false, beach)
		mk({ Size = Vector3.new(0.5, 9, 0.5), Position = Vector3.new(x + 11, 4.5, z), Color = COL.metal }, false, beach)
		mk({ Size = Vector3.new(22, 3.2, 0.15), Position = Vector3.new(x, 7.2, z), Color = COL.white, Transparency = 0.45, Material = Enum.Material.Fabric }, false, beach)
		mk({ Size = Vector3.new(22, 0.3, 0.25), Position = Vector3.new(x, 8.9, z), Color = COL.yellow }, false, beach)
	end

	---------------------------------------------------------------- SHALLOWS
	local water = sub("Shallows")
	local lightPos = Vector3.new(2300, 0, -1500)
	local function clearOfFixed(x, z, pad)
		if math.abs(z - PIER_Z) < PIER_HALF + pad and x < 2000 + pad then
			return false -- pier
		end
		if x > 1880 - pad and x < 2130 + pad and z > 230 - pad and z < 490 + pad then
			return false -- Ferris wheel (another builder's)
		end
		if (Vector3.new(x, 0, z) - lightPos).Magnitude < 90 + pad then
			return false -- lighthouse
		end
		return true
	end

	-- 6 swim-area float lines, parallel to the beach
	for i, z in { -1500, -900, -300, 750, 1250, 1700 } do
		local x = shoreX + 85
		local len = 220
		mk({ Size = Vector3.new(0.3, 0.3, len), Position = Vector3.new(x, 0.25, z), Color = COL.white }, false, water)
		for k = 0, 8 do
			mk({ Shape = Enum.PartType.Ball, Size = Vector3.new(2, 2, 2), Position = Vector3.new(x, 0.5, z - len / 2 + k * (len / 8)), Color = ((k + i) % 2 == 0) and COL.red or COL.white }, false, water)
		end
	end

	-- 14 anchored sailboats, 250+ studs apart, hulls collide
	local boats = {}
	local tries = 0
	while #boats < 14 and tries < 4000 do
		tries += 1
		local x, z = rng:NextNumber(shoreX + 170, deepX - 130), rng:NextNumber(-1880, 1880)
		local ok = clearOfFixed(x, z, 70)
		if ok then
			for _, b in boats do
				if (b - Vector3.new(x, 0, z)).Magnitude < 260 then
					ok = false
					break
				end
			end
		end
		if ok then
			table.insert(boats, Vector3.new(x, 0, z))
		end
	end
	for i, pos in boats do
		local boat = sub("Sailboat")
		boat.Parent = water
		local cf = CFrame.new(pos) * CFrame.Angles(0, math.rad(rng:NextNumber(0, 360)), 0)
		local stripe = BRIGHT[(i - 1) % #BRIGHT + 1]
		-- hull runs along local Z, bow at -Z
		mk({ Size = Vector3.new(8, 3, 18), CFrame = cf * CFrame.new(0, 1.5, 2), Color = COL.white }, true, boat)
		local bow = Instance.new("WedgePart")
		bow.Anchored = true
		bow.CastShadow = false
		bow.TopSurface, bow.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		bow.Material = Enum.Material.SmoothPlastic
		bow.Size = Vector3.new(8, 3, 7)
		bow.CFrame = cf * CFrame.new(0, 1.5, -10.5) * CFrame.Angles(0, 0, math.rad(180))
		bow.Color = COL.white
		bow.Parent = boat
		count += 1
		mk({ Size = Vector3.new(8.2, 0.7, 18.1), CFrame = cf * CFrame.new(0, 2.3, 2), Color = stripe }, false, boat)
		mk({ Size = Vector3.new(4.5, 1.6, 6), CFrame = cf * CFrame.new(0, 3.8, 5), Color = COL.white }, false, boat)
		mk({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(26, 0.5, 0.5), CFrame = cf * CFrame.new(0, 16, -1) * CFrame.Angles(0, 0, math.rad(90)), Color = COL.woodDark, Material = Enum.Material.Wood }, false, boat)
		mk({ Size = Vector3.new(0.4, 0.4, 12), CFrame = cf * CFrame.new(0, 5.5, 5.2), Color = COL.woodDark, Material = Enum.Material.Wood }, false, boat)
		local sail = Instance.new("WedgePart")
		sail.Anchored = true
		sail.CastShadow = false
		sail.CanCollide, sail.CanQuery, sail.CanTouch = false, false, false
		sail.TopSurface, sail.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		sail.Material = Enum.Material.Fabric
		sail.Size = Vector3.new(0.25, 21, 11)
		-- tall edge against the mast, sloping down toward the stern
		sail.CFrame = cf * CFrame.new(0, 16.5, 4.8) * CFrame.Angles(0, math.rad(180), 0)
		sail.Color = COL.white
		sail.Parent = boat
		count += 1
		mk({ Size = Vector3.new(0.3, 2.2, 8), CFrame = cf * CFrame.new(0, 9, 3.6), Color = stripe, Material = Enum.Material.Fabric }, false, boat)
	end

	-- lighthouse at (2300, -1500): rock base, 8 striped tapering drums = 170 tall, Neon lamp room
	do
		local lh = sub("Lighthouse")
		lh.Parent = water
		for k = 1, 9 do
			local a = k / 9 * math.pi * 2
			local r = rng:NextNumber(22, 34)
			local s = rng:NextNumber(14, 24)
			mk({
				Size = Vector3.new(s, rng:NextNumber(5, 11), s * rng:NextNumber(0.7, 1.2)),
				CFrame = CFrame.new(lightPos + Vector3.new(math.cos(a) * r, 2, math.sin(a) * r)) * CFrame.Angles(math.rad(rng:NextNumber(-12, 12)), rng:NextNumber(0, 6.28), math.rad(rng:NextNumber(-12, 12))),
				Color = (k % 2 == 0) and COL.rock or COL.rockDark,
				Material = Enum.Material.Slate,
			}, true, lh)
		end
		cyl(lightPos + Vector3.new(0, 3, 0), 6, 50, COL.rock, true, Enum.Material.Concrete, lh)
		local drums, total = 8, 170
		local h = total / drums
		for k = 0, drums - 1 do
			local d = 32 - k * 2
			cyl(lightPos + Vector3.new(0, 6 + h * (k + 0.5), 0), h, d, (k % 2 == 0) and COL.red or COL.white, k < 2, nil, lh)
		end
		local topY = 6 + total
		cyl(lightPos + Vector3.new(0, topY + 1, 0), 2, 26, COL.metal, false, Enum.Material.Metal, lh)
		local lamp = cyl(lightPos + Vector3.new(0, topY + 8, 0), 12, 13, COL.lamp, false, Enum.Material.Neon, lh)
		local l = Instance.new("PointLight")
		l.Range, l.Brightness, l.Color, l.Shadows = 60, 3, COL.lamp, false
		l.Parent = lamp
		for k = 0, 5 do
			local a = k / 6 * math.pi * 2
			mk({ Size = Vector3.new(0.6, 12, 0.6), Position = lightPos + Vector3.new(math.cos(a) * 7, topY + 8, math.sin(a) * 7), Color = COL.metal }, false, lh)
		end
		cyl(lightPos + Vector3.new(0, topY + 15, 0), 2, 18, COL.red, false, nil, lh)
		cyl(lightPos + Vector3.new(0, topY + 18, 0), 4, 10, COL.red, false, nil, lh)
		mk({ Shape = Enum.PartType.Ball, Size = Vector3.new(3, 3, 3), Position = lightPos + Vector3.new(0, topY + 21, 0), Color = COL.metal }, false, lh)
	end

	-- breakwater: irregular grey rocks from (1400, -2100) to (2100, -2100)
	do
		local bw = sub("Breakwater")
		local x = shoreX
		while x <= 2100 do
			local w = rng:NextNumber(14, 24)
			local hgt = rng:NextNumber(7, 14)
			mk({
				Size = Vector3.new(w, hgt, rng:NextNumber(14, 26)),
				CFrame = CFrame.new(x, hgt * 0.3, -2100 + rng:NextNumber(-5, 5)) * CFrame.Angles(math.rad(rng:NextNumber(-14, 14)), rng:NextNumber(0, 6.28), math.rad(rng:NextNumber(-14, 14))),
				Color = (rng:NextInteger(0, 1) == 0) and COL.rock or COL.rockDark,
				Material = Enum.Material.Slate,
			}, true, bw)
			x += w * 0.75
		end
		-- a small green marker light on the lake end
		cyl(Vector3.new(2100, 14, -2100), 12, 1.2, COL.metal, false, Enum.Material.Metal, bw)
		mk({ Shape = Enum.PartType.Ball, Size = Vector3.new(3, 3, 3), Position = Vector3.new(2100, 21, -2100), Color = Color3.fromRGB(70, 255, 130), Material = Enum.Material.Neon }, false, bw)
	end

	-- 30 wave strips at y = 0.06
	do
		local waves = sub("Waves")
		local made, guard = 0, 0
		while made < 30 and guard < 600 do
			guard += 1
			local x, z = rng:NextNumber(shoreX + 30, deepX - 40), rng:NextNumber(-1950, 1950)
			if clearOfFixed(x, z, 30) then
				made += 1
				mk({ Size = Vector3.new(2, 0.05, rng:NextNumber(60, 140)), Position = Vector3.new(x, 0.06, z), Color = COL.wave, Transparency = 0.25 }, false, waves)
			end
		end
	end

	-- warning floats every 600 studs at x = 2330
	do
		local warn = sub("Warnings")
		local msg = "DEEP WATER. WATERSPOUTS. SERIOUSLY."
		for z = -1800, 1800, 600 do
			local x = deepX - 70
			cyl(Vector3.new(x, 0.8, z), 1.6, 9, COL.yellow, true, nil, warn)
			mk({ Size = Vector3.new(0.6, 10, 0.6), Position = Vector3.new(x, 6.6, z), Color = COL.metal }, false, warn)
			local board = mk({ Size = Vector3.new(0.5, 7, 20), Position = Vector3.new(x, 13, z), Color = COL.yellow }, false, warn)
			label(board, Enum.NormalId.Left, msg, Color3.fromRGB(20, 20, 22), COL.yellow)
			label(board, Enum.NormalId.Right, msg, Color3.fromRGB(20, 20, 22), COL.yellow)
			mk({ Size = Vector3.new(0.6, 0.8, 20.6), Position = Vector3.new(x, 16.9, z), Color = COL.red }, false, warn)
		end
	end

	model:SetAttribute("Parts", count)
	return model
end

return Lake
