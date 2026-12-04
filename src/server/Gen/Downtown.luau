-- Downtown skyline: one archetype per city block (towers, slabs, clusters, parks, garages, plazas) + street lamps.
-- Deterministic (cfg.Seed + 101). Everything lives in one Persistent model "Skyline".
local Downtown = {}

local MAX_PARTS = 1400
local EXPY_CLEAR = 40 -- expressway half width 28 + margin
local STREET_CLEAR = 24 -- street half width 12 + sidewalk
local PLAZA_CLEAR = 95 -- per-axis start for the 4 centre blocks (corner is 134 studs from the origin)

local FACADES = {
	Color3.fromRGB(226, 218, 200), -- light stone
	Color3.fromRGB(201, 190, 170), -- sandstone
	Color3.fromRGB(168, 160, 150), -- warm grey
	Color3.fromRGB(150, 92, 70), -- brick red
	Color3.fromRGB(122, 128, 136), -- steel grey
	Color3.fromRGB(84, 100, 116), -- slate blue
	Color3.fromRGB(52, 74, 98), -- glass blue
	Color3.fromRGB(30, 46, 68), -- dark glass blue
}
local WARM = Color3.fromRGB(255, 214, 120)
local COOL = Color3.fromRGB(140, 200, 255)
local SIGNS = {
	"CORN & SONS", "DALE LAW", "MIDWEST NICE BANK", "OPE! INSURANCE", "KERNEL CAPITAL", "HOTDISH HOLDINGS",
	"LAKE EFFECT LLC", "RANCH DRESSING CO", "POTHOLE PARTNERS", "DEEP DISH DATA", "SILO SYSTEMS", "YOU BETCHA TRUST",
}
-- weights per ring (1 = centre ring .. 4 = edge): setback, twin, slab, cluster, park, garage, plaza
local WEIGHTS = {
	{ 4, 3, 2, 0, 0, 0, 0 },
	{ 3, 3, 3, 1, 1, 1, 1 },
	{ 2, 2, 3, 3, 2, 2, 2 },
	{ 1, 1, 2, 4, 3, 2, 2 },
}
local HEIGHTS = { { 340, 520 }, { 200, 380 }, { 100, 240 }, { 60, 140 } }

function Downtown.build(ctx)
	local cfg, WorldKit = ctx.cfg, ctx.WorldKit
	local rng = Random.new(cfg.Seed + 101)
	local half, step = cfg.CoreHalf or 800, cfg.CoreStep or 200

	local model = Instance.new("Model")
	model.Name = "Skyline"
	model.ModelStreamingMode = Enum.ModelStreamingMode.Persistent

	local count = 0
	local base = CFrame.new() -- current block frame (ground level, block footprint centre)

	-- p = { Size, CFrame (local to block), Color, Material, Shape, Transparency, Name }, solid = main mass
	local function add(p, solid)
		if count >= MAX_PARTS then
			return nil
		end
		count += 1
		if count % 120 == 0 then
			task.wait()
		end
		p.CFrame = base * (p.CFrame or CFrame.new())
		p.Material = p.Material or Enum.Material.Concrete
		p.CanCollide = solid
		p.CanQuery = solid
		p.CanTouch = false
		p.CastShadow = false
		return WorldKit.part(p, model)
	end
	local function box(w, h, d, x, y0, z, color, material, solid, name)
		return add({ Size = Vector3.new(w, h, d), CFrame = CFrame.new(x, y0 + h / 2, z), Color = color, Material = material, Name = name or "Mass" }, solid)
	end
	local function cyl(dia, h, x, y0, z, color, material, solid, name)
		return add({
			Shape = Enum.PartType.Cylinder, Size = Vector3.new(h, dia, dia),
			CFrame = CFrame.new(x, y0 + h / 2, z) * CFrame.Angles(0, 0, math.pi / 2), Color = color, Material = material, Name = name or "Cyl",
		}, solid)
	end
	local function facade()
		local i = rng:NextInteger(1, #FACADES)
		local mat = if i >= 6 then Enum.Material.Glass elseif i == 5 then Enum.Material.Metal else Enum.Material.Concrete
		return FACADES[i], mat
	end
	-- n neon window bands around a box, at irregular heights between y0 and y1
	local function bands(w, d, x, z, y0, y1, n, glow)
		local span = (y1 - y0) / n
		for k = 1, n do
			local y = y0 + span * (k - 1) + rng:NextNumber(0.2, 0.8) * span
			box(w + 1.2, rng:NextNumber(2, 3.5), d + 1.2, x, y, z, glow, Enum.Material.Neon, false, "Band")
		end
	end
	local function glowPick()
		return if rng:NextNumber() < 0.6 then WARM else COOL
	end

	local builders = {}

	-- 1. setback tower: three stacked boxes + spire
	builders[1] = function(f, h)
		local col, mat = facade()
		local glow = glowPick()
		local s = f / 150
		local h1, h2 = h * rng:NextNumber(0.4, 0.5), h * rng:NextNumber(0.28, 0.34)
		local h3 = h - h1 - h2
		local w1, w2, w3 = 130 * s, 100 * s, 70 * s
		box(w1, h1, w1, 0, 0, 0, col, mat, true)
		box(w2, h2, w2, 0, h1, 0, col, mat, true)
		box(w3, h3, w3, 0, h1 + h2, 0, col, mat, true)
		box(5, h * 0.14, 5, 0, h, 0, FACADES[5], Enum.Material.Metal, false, "Spire")
		bands(w1, w1, 0, 0, 10, h1 - 6, rng:NextInteger(1, 2), glow)
		bands(w2, w2, 0, 0, h1 + 4, h1 + h2 - 6, rng:NextInteger(1, 2), glow)
		bands(w3, w3, 0, 0, h1 + h2 + 4, h - 6, 1, glow)
	end

	-- 2. twin towers on a podium
	builders[2] = function(f, h)
		local col, mat = facade()
		local glow = glowPick()
		local s = f / 150
		local ph = 24
		box(140 * s, ph, 120 * s, 0, 0, 0, FACADES[rng:NextInteger(1, 3)], Enum.Material.Concrete, true, "Podium")
		local w = 46 * s
		local hA, hB = h - ph, (h - ph) * rng:NextNumber(0.6, 0.85)
		if rng:NextNumber() < 0.5 then
			hA, hB = hB, hA
		end
		box(w, hA, w, -38 * s, ph, 0, col, mat, true)
		box(w, hB, w, 38 * s, ph, 0, col, mat, true)
		bands(w, w, -38 * s, 0, ph + 8, ph + hA - 6, rng:NextInteger(2, 3), glow)
		bands(w, w, 38 * s, 0, ph + 8, ph + hB - 6, rng:NextInteger(2, 3), glow)
		box(3, 22, 3, -38 * s, ph + hA, 0, FACADES[5], Enum.Material.Metal, false, "Mast")
	end

	-- 3. office slab with rooftop sign
	builders[3] = function(f, h)
		local col, mat = facade()
		local s = f / 150
		local w, d = 140 * s, 46 * s
		h = h * 0.8
		box(w, h, d, 0, 0, 0, col, mat, true)
		bands(w, d, 0, 0, 10, h - 6, rng:NextInteger(3, 5), glowPick())
		local sign = box(w * 0.8, 16, 2, 0, h + 3, 0, Color3.fromRGB(24, 26, 32), Enum.Material.Metal, false, "Sign")
		box(2, 3, 2, -w * 0.3, h, 0, FACADES[5], Enum.Material.Metal, false, "SignLeg")
		box(2, 3, 2, w * 0.3, h, 0, FACADES[5], Enum.Material.Metal, false, "SignLeg")
		if sign then
			local text = SIGNS[rng:NextInteger(1, #SIGNS)]
			local tint = if rng:NextNumber() < 0.5 then WARM else COOL
			for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
				local gui = Instance.new("SurfaceGui")
				gui.Face = face
				gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
				gui.PixelsPerStud = 8
				gui.LightInfluence = 0
				gui.Brightness = 2
				local label = Instance.new("TextLabel")
				label.Size = UDim2.fromScale(1, 1)
				label.BackgroundTransparency = 1
				label.Font = Enum.Font.Bangers
				label.TextScaled = true
				label.TextColor3 = tint
				label.Text = text
				label.Parent = gui
				gui.Parent = sign
			end
		end
	end

	-- 4. low-rise cluster with an alley
	builders[4] = function(f, _h)
		local s = f / 150
		local n = rng:NextInteger(3, 4)
		local spots = { { -40, -40 }, { 40, -40 }, { -40, 40 }, { 40, 40 } } -- 12-stud alleys between
		for i = 1, n do
			local col = FACADES[rng:NextInteger(1, 5)]
			local mat = if rng:NextNumber() < 0.7 then Enum.Material.Brick else Enum.Material.Concrete
			local hh = rng:NextNumber(30, 90)
			local w, d = rng:NextNumber(52, 68) * s, rng:NextNumber(52, 68) * s
			local x, z = spots[i][1] * s, spots[i][2] * s
			box(w, hh, d, x, 0, z, col, mat, true)
			if hh > 55 then
				bands(w, d, x, z, 12, hh - 6, 1, glowPick())
			else
				box(w * 0.35, 5, d * 0.35, x + w * 0.15, hh, z - d * 0.15, FACADES[5], Enum.Material.Metal, false, "RoofUnit")
			end
		end
	end

	-- 5. park
	builders[5] = function(f, _h)
		box(f, 1, f, 0, 0, 0, Color3.fromRGB(86, 140, 62), Enum.Material.Grass, false, "Lawn")
		box(f, 0.3, 8, 0, 1, 0, Color3.fromRGB(196, 184, 150), Enum.Material.Sand, false, "Path")
		box(8, 0.3, f, 0, 1.05, 0, Color3.fromRGB(196, 184, 150), Enum.Material.Sand, false, "Path")
		for _ = 1, rng:NextInteger(6, 10) do
			local x = rng:NextNumber(12, f / 2 - 10) * (if rng:NextNumber() < 0.5 then -1 else 1)
			local z = rng:NextNumber(12, f / 2 - 10) * (if rng:NextNumber() < 0.5 then -1 else 1)
			local th, cr = rng:NextNumber(9, 15), rng:NextNumber(12, 20)
			cyl(2.4, th, x, 1, z, Color3.fromRGB(98, 70, 46), Enum.Material.Wood, false, "Trunk")
			add({
				Shape = Enum.PartType.Ball, Size = Vector3.new(cr, cr, cr), CFrame = CFrame.new(x, 1 + th + cr * 0.35, z),
				Color = Color3.fromRGB(rng:NextInteger(48, 80), rng:NextInteger(112, 150), 50), Material = Enum.Material.Grass, Name = "Canopy",
			}, false)
		end
	end

	-- 6. parking garage: open decks on corner columns
	builders[6] = function(f, _h)
		local s = f / 150
		local w, d = 136 * s, 110 * s
		local decks = rng:NextInteger(4, 5)
		local gap = 14
		local col = FACADES[rng:NextInteger(2, 3)]
		for k = 0, decks do
			box(w, 2, d, 0, k * gap, 0, col, Enum.Material.Concrete, true, "Deck")
		end
		local top = decks * gap + 2
		for _, c in { { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } } do
			box(6, top, 6, c[1] * (w / 2 - 3), 0, c[2] * (d / 2 - 3), FACADES[5], Enum.Material.Concrete, true, "Column")
		end
		box(w * 0.5, 5, 1.2, 0, top + 2, d / 2, COOL, Enum.Material.Neon, false, "ParkSign")
	end

	-- 7. plaza with ring fountain and benches
	builders[7] = function(f, _h)
		box(f, 0.6, f, 0, 0, 0, Color3.fromRGB(190, 184, 172), Enum.Material.Slate, false, "Paving")
		cyl(44, 2.4, 0, 0.6, 0, Color3.fromRGB(150, 150, 154), Enum.Material.Concrete, true, "Basin")
		cyl(38, 0.4, 0, 2.8, 0, Color3.fromRGB(90, 170, 220), Enum.Material.Glass, false, "Water")
		cyl(8, 9, 0, 0.6, 0, Color3.fromRGB(170, 170, 174), Enum.Material.Concrete, false, "Pedestal")
		cyl(3, 7, 0, 9.6, 0, Color3.fromRGB(170, 220, 255), Enum.Material.Neon, false, "Jet")
		for _, b in { { 0, 36 }, { 0, -36 }, { 36, 0 }, { -36, 0 } } do
			local long = b[1] == 0
			box(if long then 14 else 3, 1.6, if long then 3 else 14, b[1], 0.6, b[2], Color3.fromRGB(110, 78, 50), Enum.Material.Wood, false, "Bench")
		end
	end

	-- usable range along one axis for the block whose low street line is at `lo` (signed coordinates)
	local function axisRange(c, nearOrigin)
		local a, b = c - step / 2, c + step / 2
		local lo, hi = math.min(math.abs(a), math.abs(b)), math.max(math.abs(a), math.abs(b))
		local inner = if lo == 0 then (if nearOrigin then PLAZA_CLEAR else EXPY_CLEAR) else lo + STREET_CLEAR
		local outer = hi - STREET_CLEAR
		local sign = if c < 0 then -1 else 1
		return sign * (inner + outer) / 2, outer - inner
	end

	local n = math.floor(2 * half / step)
	for i = 0, n - 1 do
		for j = 0, n - 1 do
			local cx, cz = -half + step / 2 + step * i, -half + step / 2 + step * j
			local ring = math.clamp(math.floor(math.max(math.abs(cx), math.abs(cz)) / step) + 1, 1, 4)
			local central = math.abs(cx) < step and math.abs(cz) < step
			local px, sx = axisRange(cx, central)
			local pz, sz = axisRange(cz, central)
			local f = math.min(sx, sz, 150)
			local weights = WEIGHTS[ring]
			local total = 0
			for _, w in weights do
				total += w
			end
			local roll, pick = rng:NextNumber() * total, 1
			for k, w in weights do
				roll -= w
				if roll < 0 then
					pick = k
					break
				end
			end
			local hr = HEIGHTS[ring]
			local h = rng:NextNumber(hr[1], hr[2])
			base = CFrame.new(px, 0, pz) * CFrame.Angles(0, rng:NextInteger(0, 1) * math.pi / 2, 0)
			if not (cx == 300 and cz == -300) then -- that block is the Corn Tower's (Gen.Landmarks)
				builders[pick](f, h)
			end
		end
	end

	-- street lamps: one side of each inner non-expressway street, every 100 studs, 4 studs off the street edge
	base = CFrame.new()
	local poleCol = Color3.fromRGB(40, 42, 48)
	local off = 12 + 4
	local function lamp(x, z)
		local ok, _, kind = pcall(ctx.Map.surface, ctx.map, Vector3.new(x, 0, z))
		if ok and (kind == "road" or kind == "shoulder") then
			return
		end
		cyl(0.9, 16, x, 0, z, poleCol, Enum.Material.Metal, false, "LampPole")
		add({ Shape = Enum.PartType.Ball, Size = Vector3.new(2.6, 2.6, 2.6), CFrame = CFrame.new(x, 17, z), Color = WARM, Material = Enum.Material.Neon, Name = "LampGlow" }, false)
	end
	for line = -half + step, half - step, step do
		if line ~= 0 then
			for t = -half + 50, half - 50, 100 do
				if math.abs(t) > EXPY_CLEAR then
					lamp(line + off, t)
					lamp(t, line + off)
				end
			end
		end
	end

	model:SetAttribute("Parts", count)
	model.Parent = ctx.parent
	return model
end

return Downtown
