-- Five big, simple landmarks that make the city readable from far away. Server only, built once.
-- Each is its own Persistent Model so it never streams out: that is the whole point of a landmark.
local L = {}

local DETAIL = { CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false }
local BLOCKED = { road = true, shoulder = true, pier = true, water = true, oob = true }

local function rgb(r, g, b)
	return Color3.fromRGB(r, g, b)
end

-- props + (optional) detail flags -> anchored part
local function mk(ctx, model, props, detail)
	local p = ctx.WorldKit.part(props, model)
	if detail then
		for k, v in DETAIL do
			p[k] = v
		end
	end
	return p
end

-- box beam from a to b
local function beam(ctx, model, a, b, thick, color, detail, material)
	local mid = (a + b) / 2
	local up = (math.abs((b - a).Unit.Y) > 0.99) and Vector3.xAxis or Vector3.yAxis
	return mk(ctx, model, {
		Size = Vector3.new(thick, thick, (b - a).Magnitude),
		CFrame = CFrame.lookAt(mid, b, up),
		Color = color,
		Material = material or Enum.Material.Metal,
	}, detail)
end

-- upright cylinder (Roblox cylinders lie along X)
local function cyl(ctx, model, pos, diameter, height, color, detail, material)
	return mk(ctx, model, {
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(height, diameter, diameter),
		CFrame = CFrame.new(pos) * CFrame.Angles(0, 0, math.pi / 2),
		Color = color,
		Material = material or Enum.Material.Concrete,
	}, detail)
end

-- text on one face; rect = {x, y, w, h} in 0..1 of the face
local function label(part, face, text, canvas, color, rect, bg)
	local sg = Instance.new("SurfaceGui")
	sg.Face, sg.CanvasSize, sg.LightInfluence = face, canvas, 0
	local t = Instance.new("TextLabel")
	rect = rect or { 0, 0, 1, 1 }
	t.Position, t.Size = UDim2.fromScale(rect[1], rect[2]), UDim2.fromScale(rect[3], rect[4])
	t.BackgroundTransparency = bg and 0 or 1
	if bg then
		t.BackgroundColor3 = bg
	end
	t.BorderSizePixel = 0
	t.Text, t.TextScaled, t.Font, t.TextColor3 = text, true, Enum.Font.Bangers, color
	t.Parent = sg
	sg.Parent = part
	return sg
end

local function newModel(name)
	local m = Instance.new("Model")
	m.Name = name
	m.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	return m
end

local function footprintClear(ctx, x, z, hx, hz)
	for i = -2, 2 do
		for j = -2, 2 do
			local _, kind = ctx.Map.surface(ctx.map, Vector3.new(x + hx * i / 2, 0, z + hz * j / 2))
			if BLOCKED[kind] then
				return false
			end
		end
	end
	return true
end

-- nearest spot (fixed search order, so the same every run) whose footprint is off every road
local function settle(ctx, x, z, hx, hz)
	if footprintClear(ctx, x, z, hx, hz) then
		return x, z
	end
	for ring = 1, 40 do
		for k = 0, 15 do
			local a = k * math.pi / 8
			local nx, nz = x + math.cos(a) * ring * 10, z + math.sin(a) * ring * 10
			if footprintClear(ctx, nx, nz, hx, hz) then
				return nx, nz
			end
		end
	end
	warn("[Landmarks] no clear spot near", x, z)
	return x, z
end

-- 1. Corn Tower: find downtown from any highway
local function cornTower(ctx)
	local x, z = settle(ctx, 300, -300, 60, 60)
	local m = newModel("CornTower")
	local glass, trim = rgb(22, 30, 44), rgb(244, 196, 48)
	local tiers = { { 120, 0, 300 }, { 90, 300, 560 }, { 60, 560, 760 } }
	local top
	for i, t in tiers do
		local p = mk(ctx, m, {
			Name = "Tier" .. i,
			Size = Vector3.new(t[1], t[3] - t[2], t[1]),
			CFrame = CFrame.new(x, (t[2] + t[3]) / 2, z),
			Color = glass,
			Material = Enum.Material.Glass,
			Reflectance = 0.25,
		})
		if i == 1 then
			m.PrimaryPart = p
		end
		top = p
		-- corn-gold ledge at each step: reads as the taper from far away
		mk(ctx, m, { Name = "Ledge", Size = Vector3.new(t[1] + 6, 5, t[1] + 6), CFrame = CFrame.new(x, t[3] - 2.5, z), Color = trim, Material = Enum.Material.Neon }, true)
	end
	for _, face in { Enum.NormalId.Front, Enum.NormalId.Back, Enum.NormalId.Left, Enum.NormalId.Right } do
		label(top, face, "CORN TOWER", Vector2.new(300, 1000), trim, { 0.05, 0.03, 0.9, 0.09 })
	end
	local white = rgb(240, 240, 235)
	mk(ctx, m, { Name = "Antenna", Size = Vector3.new(4, 110, 4), CFrame = CFrame.new(x - 14, 815, z), Color = white, Material = Enum.Material.Metal }, true)
	mk(ctx, m, { Name = "Antenna", Size = Vector3.new(4, 70, 4), CFrame = CFrame.new(x + 14, 795, z), Color = white, Material = Enum.Material.Metal }, true)
	mk(ctx, m, { Name = "Beacon", Shape = Enum.PartType.Ball, Size = Vector3.new(14, 14, 14), CFrame = CFrame.new(x - 14, 874, z), Color = rgb(255, 40, 30), Material = Enum.Material.Neon }, true)
	m.Parent = ctx.parent
	return m
end

-- 2. Ferris wheel at the end of the pier (stands in the water just south of the pier end; not animated)
local function ferrisWheel(ctx)
	local cx, cz, R, axleY = 2000, 360, 110, 125
	local m = newModel("FerrisWheel")
	local c = Vector3.new(cx, axleY, cz)
	local steel, white = rgb(225, 228, 232), rgb(245, 245, 240)
	local hub = cyl(ctx, m, c, 18, 34, rgb(220, 60, 50), false, Enum.Material.Metal)
	hub.Name = "Hub"
	hub.CFrame = CFrame.new(c) -- cylinder axis along X = the axle
	m.PrimaryPart = hub
	-- pontoon + two A-frames (the solid bits)
	mk(ctx, m, { Name = "Pontoon", Size = Vector3.new(44, 3, 88), CFrame = CFrame.new(cx, 0, cz + 2), Color = rgb(120, 96, 68), Material = Enum.Material.WoodPlanks })
	for _, sx in { -13, 13 } do
		for _, sz in { -36, 36 } do
			beam(ctx, m, Vector3.new(cx + sx, axleY, cz), Vector3.new(cx + sx, 0, cz + sz), 6, steel, false)
		end
	end
	-- ring of 24, wheel lies in the Y-Z plane so it faces the city
	local segLen = 2 * R * math.tan(math.pi / 24) + 0.5
	for k = 0, 23 do
		local a = k * math.pi / 12
		local r = Vector3.new(0, math.sin(a), math.cos(a))
		local t = Vector3.new(0, math.cos(a), -math.sin(a))
		local pos = c + r * R
		mk(ctx, m, { Name = "Rim", Size = Vector3.new(4, 4, segLen), CFrame = CFrame.lookAt(pos, pos + t, r), Color = white, Material = Enum.Material.Metal }, true)
	end
	local bright = { rgb(235, 60, 50), rgb(250, 200, 40), rgb(50, 140, 235), rgb(60, 190, 90), rgb(240, 130, 40), rgb(170, 80, 210) }
	for k = 0, 11 do
		local a = (k + 0.5) * math.pi / 6
		local r = Vector3.new(0, math.sin(a), math.cos(a))
		local s = beam(ctx, m, c, c + r * R, 2.5, steel, true)
		s.Name = "Spoke"
		mk(ctx, m, { Name = "Gondola", Size = Vector3.new(12, 11, 11), CFrame = CFrame.new(c + r * R - Vector3.new(0, 8, 0)), Color = bright[k % #bright + 1], Material = Enum.Material.SmoothPlastic }, true)
	end
	m.Parent = ctx.parent
	return m
end

-- 3. Stadium: oval bowl, field, four light towers, sign
local function stadium(ctx)
	local x, z = settle(ctx, -1150, -1150, 210, 170)
	local m = newModel("Stadium")
	local field = mk(ctx, m, { Name = "Field", Size = Vector3.new(300, 1, 220), CFrame = CFrame.new(x, 0.5, z), Color = rgb(52, 140, 60), Material = Enum.Material.Grass })
	m.PrimaryPart = field
	mk(ctx, m, { Name = "Infield", Size = Vector3.new(200, 0.3, 110), CFrame = CFrame.new(x, 1.1, z), Color = rgb(70, 165, 72), Material = Enum.Material.Grass }, true)
	mk(ctx, m, { Name = "MidLine", Size = Vector3.new(2, 0.3, 110), CFrame = CFrame.new(x, 1.2, z), Color = rgb(245, 245, 240) }, true)
	local ax, az, n = 180, 140, 20
	local function pt(k)
		local a = k * 2 * math.pi / n
		return Vector3.new(x + ax * math.cos(a), 0, z + az * math.sin(a))
	end
	local concrete, seats = rgb(196, 192, 182), rgb(200, 50, 44)
	for k = 0, n - 1 do
		local p1, p2 = pt(k), pt(k + 1)
		local mid = (p1 + p2) / 2
		local tangent = (p2 - p1).Unit
		local out = tangent:Cross(Vector3.yAxis)
		if out:Dot(mid - Vector3.new(x, 0, z)) < 0 then
			out = -out
		end
		mk(ctx, m, {
			Name = "Bowl",
			Size = Vector3.new((p2 - p1).Magnitude + 10, 72, 30),
			CFrame = CFrame.lookAt(mid + Vector3.new(0, 38, 0), mid + Vector3.new(0, 38, 0) + out) * CFrame.Angles(-math.rad(22), 0, 0),
			Color = (k % 2 == 0) and concrete or seats,
			Material = Enum.Material.Concrete,
		})
	end
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			local base = Vector3.new(x + sx * 196, 0, z + sz * 156)
			mk(ctx, m, { Name = "LightPole", Size = Vector3.new(7, 170, 7), CFrame = CFrame.new(base + Vector3.new(0, 85, 0)), Color = rgb(90, 94, 100), Material = Enum.Material.Metal })
			local head = base + Vector3.new(0, 176, 0)
			mk(ctx, m, { Name = "Lights", Size = Vector3.new(46, 20, 4), CFrame = CFrame.lookAt(head, Vector3.new(x, 0, z)), Color = rgb(255, 250, 220), Material = Enum.Material.Neon }, true)
		end
	end
	-- sign over the south rim, readable from both sides
	local sign = mk(ctx, m, { Name = "Sign", Size = Vector3.new(230, 34, 3), CFrame = CFrame.new(x, 112, z + 150), Color = rgb(24, 60, 34), Material = Enum.Material.SmoothPlastic }, true)
	label(sign, Enum.NormalId.Front, "HOME OF THE FIGHTING KERNELS", Vector2.new(1380, 204), rgb(250, 205, 50))
	label(sign, Enum.NormalId.Back, "HOME OF THE FIGHTING KERNELS", Vector2.new(1380, 204), rgb(250, 205, 50))
	for _, sx in { -100, 100 } do
		mk(ctx, m, { Name = "SignPost", Size = Vector3.new(5, 30, 5), CFrame = CFrame.new(x + sx, 82, z + 150), Color = rgb(90, 94, 100), Material = Enum.Material.Metal }, true)
	end
	m.Parent = ctx.parent
	return m
end

-- 4. Water tower
local function waterTower(ctx)
	local x, z = settle(ctx, -1250, 1150, 26, 26)
	local m = newModel("WaterTower")
	local steel, tankC = rgb(205, 210, 214), rgb(232, 236, 238)
	local c = Vector3.new(x, 118, z)
	local tank = mk(ctx, m, { Name = "Tank", Shape = Enum.PartType.Ball, Size = Vector3.new(64, 64, 64), CFrame = CFrame.new(c), Color = tankC, Material = Enum.Material.Metal })
	m.PrimaryPart = tank
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			beam(ctx, m, Vector3.new(x + sx * 24, 0, z + sz * 24), Vector3.new(x + sx * 15, 104, z + sz * 15), 4, steel, false)
		end
	end
	cyl(ctx, m, Vector3.new(x, 46, z), 9, 92, steel, false, Enum.Material.Metal).Name = "Riser"
	cyl(ctx, m, c, 65.5, 15, rgb(190, 44, 38), true, Enum.Material.SmoothPlastic).Name = "Band"
	mk(ctx, m, { Name = "Cap", Shape = Enum.PartType.Ball, Size = Vector3.new(6, 6, 6), CFrame = CFrame.new(x, 151, z), Color = rgb(255, 60, 40), Material = Enum.Material.Neon }, true)
	for k = 0, 3 do
		local out = CFrame.Angles(0, k * math.pi / 2, 0).LookVector
		local pos = c + out * 33.2
		local plate = mk(ctx, m, { Name = "BandText", Size = Vector3.new(44, 13, 0.4), CFrame = CFrame.lookAt(pos, pos + out), Transparency = 1 }, true)
		label(plate, Enum.NormalId.Front, "ESCAPE THE CITY (YOU CAN'T)", Vector2.new(880, 260), rgb(255, 255, 255))
	end
	m.Parent = ctx.parent
	return m
end

-- 5. Grain elevator: horizon marker halfway to the west edge, behind the corn north of the east-west highway
local function grainElevator(ctx)
	local x, z = settle(ctx, -5200, -400, 240, 40)
	local m = newModel("GrainElevator")
	local concrete = rgb(214, 208, 192)
	local first
	for i = 0, 5 do
		local s = cyl(ctx, m, Vector3.new(x - 190 + i * 62, 130, z), 60, 260, concrete)
		s.Name = "Silo"
		first = first or s
	end
	m.PrimaryPart = first
	local hx = x - 190 + 5 * 62 + 30 + 42 -- head house sits tight against the last silo
	local head = mk(ctx, m, { Name = "HeadHouse", Size = Vector3.new(84, 320, 70), CFrame = CFrame.new(hx, 160, z), Color = rgb(226, 221, 206), Material = Enum.Material.Concrete })
	local green, gold = rgb(24, 70, 36), rgb(250, 205, 50)
	label(head, Enum.NormalId.Front, "WE'RE ALL EARS CO-OP", Vector2.new(420, 1600), gold, { 0.04, 0.03, 0.92, 0.16 }, green)
	label(head, Enum.NormalId.Back, "WE'RE ALL EARS CO-OP", Vector2.new(420, 1600), gold, { 0.04, 0.03, 0.92, 0.16 }, green)
	mk(ctx, m, { Name = "Roof", Size = Vector3.new(92, 8, 78), CFrame = CFrame.new(hx, 324, z), Color = rgb(120, 60, 44), Material = Enum.Material.Metal }, true)
	-- conveyor bridge along the silo tops into the head house, on stubby stands
	local x0, x1 = x - 190 - 20, hx - 42
	mk(ctx, m, { Name = "ConveyorBridge", Size = Vector3.new(x1 - x0, 14, 18), CFrame = CFrame.new((x0 + x1) / 2, 279, z), Color = rgb(150, 70, 50), Material = Enum.Material.Metal }, true)
	for i = 0, 5 do
		mk(ctx, m, { Name = "Stand", Size = Vector3.new(6, 12, 14), CFrame = CFrame.new(x - 190 + i * 62, 266, z), Color = rgb(90, 94, 100), Material = Enum.Material.Metal }, true)
	end
	beam(ctx, m, Vector3.new(hx + 42, 250, z), Vector3.new(hx + 95, 60, z), 7, rgb(150, 70, 50), true).Name = "Spout"
	mk(ctx, m, { Name = "Beacon", Shape = Enum.PartType.Ball, Size = Vector3.new(10, 10, 10), CFrame = CFrame.new(hx, 334, z), Color = rgb(255, 40, 30), Material = Enum.Material.Neon }, true)
	m.Parent = ctx.parent
	return m
end

function L.build(ctx)
	local out = {}
	for _, fn in { cornTower, ferrisWheel, stadium, waterTower, grainElevator } do
		table.insert(out, fn(ctx))
		task.wait()
	end
	return out
end

return L
