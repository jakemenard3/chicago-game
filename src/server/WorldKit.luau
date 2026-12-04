-- Builds one road chunk (ground, road, corn, out-of-bounds stripes, props) from RoadRules. Server only.
local CollectionService = game:GetService("CollectionService")
local W = {}

local function part(props, parent)
	local p = Instance.new("Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.CastShadow = false
	for k, v in props do
		p[k] = v
	end
	p.Parent = parent
	return p
end
W.part = part

local function weld(a, b)
	local w = Instance.new("WeldConstraint")
	w.Part0, w.Part1, w.Parent = a, b, b
end

local C = {
	field = Color3.fromRGB(116, 146, 54),
	corn = Color3.fromRGB(58, 110, 38),
	tassel = Color3.fromRGB(196, 187, 79),
	road = Color3.fromRGB(70, 70, 74),
	gravel = Color3.fromRGB(176, 160, 120),
	line = Color3.fromRGB(233, 230, 218),
	gold = Color3.fromRGB(244, 196, 48),
	oobA = Color3.fromRGB(150, 32, 26),
	oobB = Color3.fromRGB(30, 14, 14),
	city = Color3.fromRGB(96, 99, 104),
}

function W.cow(cf, parent)
	local m = Instance.new("Model")
	m.Name = "Cow"
	local white, black = Color3.fromRGB(243, 239, 230), Color3.fromRGB(29, 29, 31)
	local pp = PhysicalProperties.new(0.25, 0.6, 0.1)
	local function p(size, off, col, collide)
		return part({ Size = size, CFrame = cf * off, Color = col, Anchored = false, CanCollide = collide, CustomPhysicalProperties = pp, Material = Enum.Material.SmoothPlastic }, m)
	end
	local body = p(Vector3.new(3.4, 3.2, 7), CFrame.new(0, 4, 0), white, true)
	local head = p(Vector3.new(2.2, 2.4, 2.6), CFrame.new(0, 5.2, -4.4), white, true)
	local nose = p(Vector3.new(1.6, 1.2, 0.8), CFrame.new(0, 4.6, -5.9), Color3.fromRGB(233, 163, 168), false)
	local s1 = p(Vector3.new(3.5, 2, 2.4), CFrame.new(0, 4.5, 1.2), black, false)
	local s2 = p(Vector3.new(3.5, 1.4, 1.6), CFrame.new(0, 3.6, -1.8), black, false)
	weld(body, head)
	weld(body, nose)
	weld(body, s1)
	weld(body, s2)
	for _, o in { Vector3.new(-1.1, 1.2, -2.6), Vector3.new(1.1, 1.2, -2.6), Vector3.new(-1.1, 1.2, 2.6), Vector3.new(1.1, 1.2, 2.6) } do
		weld(body, p(Vector3.new(0.9, 2.4, 0.9), CFrame.new(o), white, true))
	end
	m.PrimaryPart = body
	CollectionService:AddTag(m, "Cow")
	CollectionService:AddTag(body, "Bump")
	body:SetAttribute("BumpK", 0.4)
	body:SetAttribute("BumpText", "MOO.")
	m.Parent = parent
	return m
end

function W.bale(cf, parent)
	local b = part({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(6, 7, 7), CFrame = cf * CFrame.new(0, 3.5, 0) * CFrame.Angles(0, 0.3, 0), Color = Color3.fromRGB(199, 154, 46),
		Material = Enum.Material.Grass, Anchored = false, CustomPhysicalProperties = PhysicalProperties.new(0.2, 0.8, 0.1), Name = "Bale" }, parent)
	CollectionService:AddTag(b, "Bump")
	b:SetAttribute("BumpK", 0.55)
	b:SetAttribute("BumpText", "HAY!")
	return b
end

function W.gas(cf, parent)
	local m = Instance.new("Model")
	m.Name = "GasCan"
	local can = part({ Size = Vector3.new(3.2, 4.2, 2), CFrame = cf * CFrame.new(0, 4, 0), Color = Color3.fromRGB(224, 50, 43), CanCollide = false, Material = Enum.Material.SmoothPlastic }, m)
	part({ Size = Vector3.new(1.4, 1, 1.2), CFrame = cf * CFrame.new(-0.6, 6.4, 0), Color = Color3.fromRGB(224, 50, 43), CanCollide = false }, m)
	part({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(70, 5, 5), CFrame = cf * CFrame.new(0, 40, 0) * CFrame.Angles(0, 0, math.pi / 2), Color = C.gold, Material = Enum.Material.Neon,
		Transparency = 0.72, CanCollide = false }, m)
	local bb = Instance.new("BillboardGui")
	bb.Size, bb.StudsOffset, bb.AlwaysOnTop, bb.MaxDistance = UDim2.fromScale(7, 2.6), Vector3.new(0, 5.5, 0), true, 900
	local t = Instance.new("TextLabel")
	t.Size, t.BackgroundTransparency, t.Text, t.TextScaled, t.Font = UDim2.fromScale(1, 1), 1, "GAS", true, Enum.Font.LuckiestGuy
	t.TextColor3, t.TextStrokeTransparency = C.gold, 0
	t.Parent = bb
	bb.Parent = can
	local hit = part({ Size = Vector3.new(11, 8, 8), CFrame = cf * CFrame.new(0, 4, 0), Transparency = 1, CanCollide = false, Name = "Hit" }, m)
	CollectionService:AddTag(hit, "GasHit")
	m.Parent = parent
	return m
end

function W.billboard(cf, text, parent)
	local m = Instance.new("Model")
	m.Name = "Billboard"
	local wood = Color3.fromRGB(90, 70, 48)
	part({ Size = Vector3.new(1.2, 22, 1.2), CFrame = cf * CFrame.new(-11, 11, 0), Color = wood }, m)
	part({ Size = Vector3.new(1.2, 22, 1.2), CFrame = cf * CFrame.new(11, 11, 0), Color = wood }, m)
	local board = part({ Size = Vector3.new(34, 15, 1), CFrame = cf * CFrame.new(0, 26, 0), Color = Color3.fromRGB(246, 241, 223), Material = Enum.Material.SmoothPlastic }, m)
	part({ Size = Vector3.new(35.5, 16.5, 0.6), CFrame = cf * CFrame.new(0, 26, 0.4), Color = Color3.fromRGB(20, 22, 15) }, m)
	local sg = Instance.new("SurfaceGui")
	sg.Face, sg.CanvasSize, sg.LightInfluence = Enum.NormalId.Front, Vector2.new(680, 300), 0.3
	local t = Instance.new("TextLabel")
	t.Size, t.Position, t.BackgroundTransparency = UDim2.fromScale(0.92, 0.86), UDim2.fromScale(0.04, 0.07), 1
	t.Text, t.TextScaled, t.Font, t.TextColor3 = text, true, Enum.Font.Bangers, Color3.fromRGB(20, 22, 15)
	t.Parent = sg
	sg.Parent = board
	m.Parent = parent
	return m
end

function W.barn(cf, parent)
	local m = Instance.new("Model")
	m.Name = "Barn"
	local red, white = Color3.fromRGB(143, 43, 34), Color3.fromRGB(243, 239, 230)
	part({ Size = Vector3.new(40, 26, 54), CFrame = cf * CFrame.new(0, 13, 0), Color = red, Material = Enum.Material.WoodPlanks }, m)
	local r1 = Instance.new("WedgePart")
	r1.Anchored, r1.Size, r1.Color, r1.CFrame = true, Vector3.new(54, 14, 21), Color3.fromRGB(70, 60, 56), cf * CFrame.new(-10, 33, 0) * CFrame.Angles(0, -math.pi / 2, 0)
	r1.Parent = m
	local r2 = r1:Clone()
	r2.CFrame = cf * CFrame.new(10, 33, 0) * CFrame.Angles(0, math.pi / 2, 0)
	r2.Parent = m
	part({ Size = Vector3.new(14, 16, 0.6), CFrame = cf * CFrame.new(0, 8, -27.2), Color = white }, m)
	part({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(44, 14, 14), CFrame = cf * CFrame.new(32, 22, 10) * CFrame.Angles(0, 0, math.pi / 2), Color = Color3.fromRGB(196, 199, 201), Material = Enum.Material.Metal }, m)
	m.Parent = parent
	return m
end

local made = 0
local function tick()
	made += 1
	if made % 120 == 0 then
		task.wait()
	end
end

local function label(parent, face, text, canvas, color)
	local sg = Instance.new("SurfaceGui")
	sg.Face, sg.CanvasSize, sg.LightInfluence = face, canvas, 0.2
	local t = Instance.new("TextLabel")
	t.Size, t.BackgroundTransparency, t.Text, t.TextScaled, t.Font, t.TextColor3 = UDim2.fromScale(1, 1), 1, text, true, Enum.Font.Bangers, color or Color3.new(1, 1, 1)
	t.Parent = sg
	sg.Parent = parent
end

local function floatSign(parent, pos, text, height, width)
	local post = part({ Size = Vector3.new(2, height, 2), CFrame = CFrame.new(pos + Vector3.new(0, height / 2, 0)), Color = Color3.fromRGB(40, 90, 50) }, parent)
	local bb = Instance.new("BillboardGui")
	bb.Size, bb.StudsOffset, bb.MaxDistance = UDim2.fromScale(width or 60, 9), Vector3.new(0, height / 2 + 6, 0), 1400
	local f = Instance.new("TextLabel")
	f.Size, f.BackgroundColor3, f.Text, f.TextScaled, f.Font, f.TextColor3 = UDim2.fromScale(1, 1), Color3.fromRGB(30, 110, 60), text, true, Enum.Font.Bangers, Color3.new(1, 1, 1)
	f.Parent = bb
	bb.Parent = post
	return post
end

function W.road(seg, cfg, parent)
	local n = math.max(1, math.ceil(seg.len / 2000))
	local pl = seg.len / n
	local over = (seg.kind == "ring") and 10 or 0
	for k = 0, n - 1 do
		local mid = seg.a + seg.dir * (pl * (k + 0.5))
		local cf = CFrame.lookAt(mid, mid + seg.dir)
		local len = pl + over
		local function deco(w, y, off, color, mat)
			part({ Size = Vector3.new(w, 0.1, len), CFrame = cf * CFrame.new(off, y, 0), Color = color, Material = mat or Enum.Material.SmoothPlastic, CanCollide = false, CanQuery = false, CanTouch = false }, parent)
			tick()
		end
		if seg.kind == "pier" then
			deco(seg.half * 2, 0.3, 0, Color3.fromRGB(138, 100, 60), Enum.Material.WoodPlanks)
		elseif seg.kind == "street" then
			deco(seg.half * 2, 0.07, 0, Color3.fromRGB(74, 74, 78), Enum.Material.Asphalt)
			deco(0.6, 0.13, 0, C.gold)
		else
			deco((seg.half + cfg.Shoulder) * 2, 0.04, 0, C.gravel, Enum.Material.Slate)
			deco(seg.half * 2, 0.09, 0, C.road, Enum.Material.Asphalt)
			deco(0.8, 0.15, -seg.half + 1.5, C.line)
			deco(0.8, 0.15, seg.half - 1.5, C.line)
			deco(1.2, 0.15, 0, C.gold)
			deco(0.5, 0.15, -seg.half / 2, Color3.fromRGB(190, 190, 186))
			deco(0.5, 0.15, seg.half / 2, Color3.fromRGB(190, 190, 186))
		end
	end
end

function W.round(r, parent)
	part({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.1, r.r * 2, r.r * 2), CFrame = CFrame.new(r.c + Vector3.new(0, 0.2, 0)) * CFrame.Angles(0, 0, math.pi / 2), Color = C.road, Material = Enum.Material.Asphalt,
		CanCollide = false, CanQuery = false, CanTouch = false }, parent)
	local ir = r.r * 0.42
	part({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(1.4, ir * 2, ir * 2), CFrame = CFrame.new(r.c + Vector3.new(0, 0.7, 0)) * CFrame.Angles(0, 0, math.pi / 2), Color = Color3.fromRGB(88, 150, 70), Material = Enum.Material.Grass }, parent)
	part({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.12, ir * 2 + 3, ir * 2 + 3), CFrame = CFrame.new(r.c + Vector3.new(0, 0.28, 0)) * CFrame.Angles(0, 0, math.pi / 2), Color = C.line, CanCollide = false, CanQuery = false, CanTouch = false }, parent)
	if r.plaza then -- The Kernel: one big gold shape that reads down both expressways
		part({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(8, 30, 30), CFrame = CFrame.new(r.c + Vector3.new(0, 5, 0)) * CFrame.Angles(0, 0, math.pi / 2), Color = Color3.fromRGB(210, 210, 204), Material = Enum.Material.Marble }, parent)
		local k = part({ Shape = Enum.PartType.Ball, Size = Vector3.new(64, 64, 64), CFrame = CFrame.new(r.c + Vector3.new(0, 46, 0)), Color = Color3.fromRGB(244, 196, 48), Material = Enum.Material.Metal, Reflectance = 0.35, Name = "TheKernel" }, parent)
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType, mesh.Scale = Enum.MeshType.Sphere, Vector3.new(0.72, 1.25, 0.5)
		mesh.Parent = k
	else
		floatSign(parent, r.c, r.name, 26, 90)
	end
end

function W.toll(t, parent)
	local cf = CFrame.lookAt(t.pos, t.pos + t.dir)
	local steel = Color3.fromRGB(120, 124, 130)
	part({ Size = Vector3.new(3, 30, 3), CFrame = cf * CFrame.new(-t.half - 5, 15, 0), Color = steel, Material = Enum.Material.Metal }, parent)
	part({ Size = Vector3.new(3, 30, 3), CFrame = cf * CFrame.new(t.half + 5, 15, 0), Color = steel, Material = Enum.Material.Metal }, parent)
	part({ Size = Vector3.new(t.half * 2 + 13, 3, 3), CFrame = cf * CFrame.new(0, 30, 0), Color = steel, Material = Enum.Material.Metal }, parent)
	local sign = part({ Size = Vector3.new(34, 9, 1), CFrame = cf * CFrame.new(0, 24.5, 0), Color = Color3.fromRGB(90, 40, 130) }, parent)
	label(sign, Enum.NormalId.Front, "TOLL", Vector2.new(340, 90))
	label(sign, Enum.NormalId.Back, "TOLL", Vector2.new(340, 90))
	local sensor = part({ Size = Vector3.new(t.half * 2, 10, 6), CFrame = cf * CFrame.new(0, 5, 0), Transparency = 1, CanCollide = false, Name = "TollSensor" }, parent)
	CollectionService:AddTag(sensor, "Toll")
end

function W.buildWorld(map, parent, opts)
	opts = opts or {}
	local cfg = map.cfg
	local E = cfg.Edge
	local ground = Instance.new("Model")
	ground.Name, ground.Parent = "Ground", parent
	-- ground tiles
	local xs = {}
	for x = -E - cfg.EdgeBand, -cfg.SuburbHalf - 1, 2000 do
		table.insert(xs, x)
	end
	for _, x in { -cfg.SuburbHalf, -2000, 0, cfg.LakeX, cfg.LakeX + 2000, cfg.LakeX + 4000 } do
		table.insert(xs, x)
	end
	local stubble = Color3.fromRGB(186, 168, 96)
	for i = 1, #xs - 1 do
		local x0, x1 = xs[i], xs[i + 1]
		for z0 = -E - cfg.EdgeBand, E + cfg.EdgeBand - 1, 2000 do
			local cx, cz = (x0 + x1) / 2, z0 + 1000
			local color, mat = stubble, Enum.Material.Sand
			if cx > cfg.LakeX then
				color, mat = Color3.fromRGB(40, 120, 190), Enum.Material.SmoothPlastic
			elseif math.abs(cx) < cfg.SuburbHalf and math.abs(cz) < cfg.SuburbHalf then
				color, mat = Color3.fromRGB(110, 160, 84), Enum.Material.Grass
			end
			part({ Name = "Base", Size = Vector3.new(x1 - x0, 4, 2000), CFrame = CFrame.new(cx, -2, cz), Color = color, Material = mat, Reflectance = (cx > cfg.LakeX) and 0.25 or 0 }, ground)
			tick()
		end
	end
	local function flat(size, pos, color, mat, rot)
		part({ Size = size, CFrame = CFrame.new(pos) * CFrame.Angles(0, rot or 0, 0), Color = color, Material = mat or Enum.Material.SmoothPlastic, CanCollide = false, CanQuery = false, CanTouch = false }, ground)
		tick()
	end
	-- hazard stripes at the west, north and south edges
	local band = cfg.EdgeBand
	for z0 = -E - band, E + band - 1, 2000 do
		flat(Vector3.new(band, 0.1, 2000), Vector3.new(-E - band / 2, 0.05, z0 + 1000), C.oobA)
		for k = 0, 9 do
			flat(Vector3.new(band * 1.35, 0.12, 70), Vector3.new(-E - band / 2, 0.1, z0 + 100 + k * 200), C.oobB, nil, 0.7)
		end
	end
	for x0 = -E, cfg.LakeX + 3999, 2000 do
		local w = math.min(2000, cfg.LakeX + 4000 - x0)
		for _, sd in { -1, 1 } do
			flat(Vector3.new(w, 0.1, band), Vector3.new(x0 + w / 2, 0.05, sd * (E + band / 2)), C.oobA)
			for k = 0, math.floor(w / 200) - 1 do
				flat(Vector3.new(70, 0.12, band * 1.35), Vector3.new(x0 + 100 + k * 200, 0.1, sd * (E + band / 2)), C.oobB, nil, 0.7)
			end
		end
	end
	-- downtown slab, beach, buoys
	flat(Vector3.new(cfg.CoreHalf * 2 + 60, 0.1, cfg.CoreHalf * 2 + 60), Vector3.new(0, 0.03, 0), Color3.fromRGB(150, 152, 156), Enum.Material.Concrete)
	local zl = math.sqrt(cfg.RingRadius ^ 2 - cfg.LakeDriveX ^ 2)
	for z0 = -zl - 400, zl + 399, 1000 do
		flat(Vector3.new(cfg.LakeX - cfg.LakeDriveX + 40, 0.1, 1000), Vector3.new((cfg.LakeX + cfg.LakeDriveX) / 2 + 20, 0.06, z0 + 500), Color3.fromRGB(226, 208, 160), Enum.Material.Sand)
	end
	for z = -3000, 3000, 300 do
		part({ Shape = Enum.PartType.Ball, Size = Vector3.new(9, 9, 9), CFrame = CFrame.new(cfg.LakeDeepX, 2, z), Color = Color3.fromRGB(224, 50, 43), Material = Enum.Material.SmoothPlastic, CanCollide = false }, ground)
	end
	floatSign(ground, Vector3.new(2000, 0, 300), "END OF PIER", 14, 40)
	-- roads
	local roads = Instance.new("Model")
	roads.Name, roads.Parent = "Roads", parent
	for _, s in map.segs do
		W.road(s, cfg, roads)
	end
	for _, r in map.rounds do
		W.round(r, roads)
	end
	for _, t in map.tolls do
		W.toll(t, roads)
	end
	-- downtown block masses: always loaded so the skyline shows from the highways (skipped when Gen.Downtown builds it)
	local sky = Instance.new("Model")
	sky.Name, sky.ModelStreamingMode = "Skyline", Enum.ModelStreamingMode.Persistent
	local rng = Random.new(cfg.Seed + 7)
	local cols = { Color3.fromRGB(112, 124, 142), Color3.fromRGB(146, 128, 112), Color3.fromRGB(98, 116, 132), Color3.fromRGB(150, 150, 160), Color3.fromRGB(170, 178, 190) }
	local step = cfg.CoreStep
	for bx = -cfg.CoreHalf + step / 2, opts.skipSkyline and -cfg.CoreHalf or cfg.CoreHalf, step do
		for bz = -cfg.CoreHalf + step / 2, cfg.CoreHalf, step do
			local d = math.max(math.abs(bx), math.abs(bz))
			if rng:NextNumber() < 0.12 then
				part({ Size = Vector3.new(140, 0.6, 140), CFrame = CFrame.new(bx, 0.3, bz), Color = Color3.fromRGB(88, 150, 70), Material = Enum.Material.Grass }, sky)
			else
				local h = math.floor((440 - 330 * (d / cfg.CoreHalf)) * rng:NextNumber(0.55, 1.25))
				local w = rng:NextNumber(110, 140)
				part({ Size = Vector3.new(w, h, w), CFrame = CFrame.new(bx, h / 2, bz), Color = cols[rng:NextInteger(1, #cols)], Material = Enum.Material.Concrete }, sky)
				for k = 1, math.clamp(h // 60, 1, 6) do
					part({ Size = Vector3.new(w + 0.6, 5, w + 0.6), CFrame = CFrame.new(bx, k * (h / (h // 60 + 1)), bz), Color = (rng:NextNumber() < 0.7) and Color3.fromRGB(255, 215, 122) or Color3.fromRGB(150, 200, 235),
						Material = Enum.Material.Neon, CanCollide = false, CanQuery = false }, sky)
				end
			end
			tick()
		end
	end
	sky.Parent = parent
	-- corn strips beside the rural highways
	local corn = Instance.new("Model")
	corn.Name, corn.Parent = "Corn", parent
	local off = cfg.HighwayHalf + cfg.Shoulder
	for _, h in (opts.skipCorn and {} or map.rural) do
		local n = math.ceil(h.len / 2000)
		local pl = h.len / n
		for k = 0, n - 1 do
			local mid = h.a + h.dir * (pl * (k + 0.5))
			local cf = CFrame.lookAt(mid, mid + h.dir)
			for _, sd in { -1, 1 } do
				local x = sd * (off + cfg.CornWidth / 2)
				part({ Size = Vector3.new(cfg.CornWidth, 7, pl), CFrame = cf * CFrame.new(x, 3.5, 0), Color = C.corn, Material = Enum.Material.Grass, CanCollide = false, CanQuery = false, CanTouch = false }, corn)
				part({ Size = Vector3.new(cfg.CornWidth, 0.8, pl), CFrame = cf * CFrame.new(x, 7.4, 0), Color = C.tassel, Material = Enum.Material.Grass, CanCollide = false, CanQuery = false, CanTouch = false }, corn)
				tick()
			end
		end
	end
	-- props
	local props = Instance.new("Folder")
	props.Name, props.Parent = "Props", parent
	local gasSpots = {}
	for _, pr in require(game:GetService("ReplicatedStorage").Shared.MapRules).props(map) do
		local right = pr.dir:Cross(Vector3.yAxis)
		if pr.kind == "cow" then
			W.cow(CFrame.lookAt(pr.pos, pr.pos + right), props)
		elseif pr.kind == "bale" then
			W.bale(CFrame.new(pr.pos), props)
		elseif pr.kind == "gas" then
			table.insert(gasSpots, CFrame.lookAt(pr.pos, pr.pos + pr.dir))
		elseif pr.kind == "billboard" then
			W.billboard(CFrame.lookAt(pr.pos, pr.pos - pr.dir + right * (pr.side > 0 and -0.35 or 0.35)), cfg.Billboards[pr.n], props)
		elseif pr.kind == "barn" then
			W.barn(CFrame.lookAt(pr.pos, pr.pos + pr.dir), props)
		end
		tick()
	end
	return gasSpots, props
end

return W
