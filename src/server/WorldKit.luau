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

function W.chunk(route, i, Rules, cfg, parent)
	local m = Instance.new("Model")
	m.Name = "Chunk" .. i
	local d = route.dirs[i]
	local mid = route.pts[i] + d * (cfg.Chunk / 2)
	local cf = CFrame.lookAt(mid, mid + d)
	local len = cfg.Chunk + 6
	local zone = Rules.zone(route, i)
	local city = zone == "city"
	local full = (cfg.CornStart + cfg.FieldWidth + 220) * 2
	-- one collidable base: flat, so chunk joints never bump the car
	part({ Name = "Base", Size = Vector3.new(full, 4, len), CFrame = cf * CFrame.new(0, -2, 0), Color = city and C.city or C.field, Material = city and Enum.Material.Concrete or Enum.Material.Grass }, m)
	local function deco(size, off, color, mat)
		return part({ Size = size, CFrame = cf * off, Color = color, Material = mat or Enum.Material.SmoothPlastic, CanCollide = false, CanQuery = false, CanTouch = false }, m)
	end
	deco(Vector3.new((cfg.RoadHalf + cfg.Shoulder) * 2, 0.1, len), CFrame.new(0, 0.05, 0), city and Color3.fromRGB(139, 141, 146) or C.gravel, Enum.Material.Slate)
	deco(Vector3.new(cfg.RoadHalf * 2, 0.1, len), CFrame.new(0, 0.1, 0), (i % 2 == 0) and C.road or Color3.fromRGB(66, 66, 70), Enum.Material.Asphalt)
	deco(Vector3.new(0.8, 0.1, len), CFrame.new(-cfg.RoadHalf + 1, 0.16, 0), C.line)
	deco(Vector3.new(0.8, 0.1, len), CFrame.new(cfg.RoadHalf - 1, 0.16, 0), C.line)
	for k = 0, 2 do
		deco(Vector3.new(0.7, 0.1, 20), CFrame.new(0, 0.16, -cfg.Chunk / 2 + 20 + k * 40), C.gold)
	end
	if not city then
		local x0 = cfg.CornStart + cfg.FieldWidth
		for _, sd in { -1, 1 } do
			if zone == "corn" then
				deco(Vector3.new(cfg.FieldWidth - 6, 7, len), CFrame.new(sd * (cfg.CornStart + 3 + (cfg.FieldWidth - 6) / 2), 3.5, 0), C.corn, Enum.Material.Grass)
				deco(Vector3.new(cfg.FieldWidth - 6, 0.8, len), CFrame.new(sd * (cfg.CornStart + 3 + (cfg.FieldWidth - 6) / 2), 7.4, 0), C.tassel, Enum.Material.Grass)
				for k = 0, 11 do -- a ragged front row so the edge reads as stalks, not a hedge
					local h = 8 + ((i * 7 + k * 13) % 5) * 0.5
					deco(Vector3.new(0.5, h, 0.5), CFrame.new(sd * (cfg.CornStart + ((k * 5) % 3)), h / 2, -cfg.Chunk / 2 + 5 + k * 10), C.corn, Enum.Material.Grass)
					deco(Vector3.new(0.9, 1.4, 0.9), CFrame.new(sd * (cfg.CornStart + ((k * 5) % 3)), h + 0.5, -cfg.Chunk / 2 + 5 + k * 10), C.tassel, Enum.Material.Grass)
				end
			end
			-- out of bounds: red and black hazard stripes on the ground
			deco(Vector3.new(220, 0.1, len), CFrame.new(sd * (x0 + 110), 0.08, 0), C.oobA)
			for k = 0, 2 do
				deco(Vector3.new(260, 0.12, 18), CFrame.new(sd * (x0 + 110), 0.12, -cfg.Chunk / 2 + 20 + k * 40) * CFrame.Angles(0, sd * 0.6, 0), C.oobB)
			end
		end
	else
		local rng = Random.new(cfg.Seed + i)
		for _, sd in { -1, 1 } do
			for k = 0, 2 do
				local h, w = rng:NextNumber(50, 190), rng:NextNumber(30, 38)
				part({ Size = Vector3.new(w, h, 34), CFrame = cf * CFrame.new(sd * (cfg.RoadHalf + 14 + w / 2), h / 2, -cfg.Chunk / 2 + 20 + k * 40),
					Color = ({ Color3.fromRGB(57, 65, 79), Color3.fromRGB(74, 64, 56), Color3.fromRGB(47, 58, 68), Color3.fromRGB(81, 80, 90) })[rng:NextInteger(1, 4)], Material = Enum.Material.Concrete }, m)
				for wy = 1, math.floor(h / 14) do
					deco(Vector3.new(0.3, 5, 26), CFrame.new(sd * (cfg.RoadHalf + 14 - 0.1), wy * 14 - 4, -cfg.Chunk / 2 + 20 + k * 40), (rng:NextNumber() < 0.6) and Color3.fromRGB(255, 215, 122) or Color3.fromRGB(31, 38, 47), Enum.Material.Neon)
				end
			end
		end
		if i == cfg.Chunks - cfg.CityChunks + 1 then
			part({ Size = Vector3.new(2, 30, 2), CFrame = cf * CFrame.new(-cfg.RoadHalf - 4, 15, -40), Color = Color3.fromRGB(40, 90, 50) }, m)
			part({ Size = Vector3.new(2, 30, 2), CFrame = cf * CFrame.new(cfg.RoadHalf + 4, 15, -40), Color = Color3.fromRGB(40, 90, 50) }, m)
			local sign = part({ Size = Vector3.new(cfg.RoadHalf * 2 + 10, 9, 1), CFrame = cf * CFrame.new(0, 27, -40), Color = Color3.fromRGB(30, 110, 60) }, m)
			local sg = Instance.new("SurfaceGui")
			sg.Face, sg.CanvasSize = Enum.NormalId.Back, Vector2.new(760, 180)
			local t = Instance.new("TextLabel")
			t.Size, t.BackgroundTransparency, t.Text, t.TextScaled, t.Font, t.TextColor3 = UDim2.fromScale(1, 1), 1, "CITY LIMITS  -  MAIN PLAYABLE AREA", true, Enum.Font.Bangers, Color3.new(1, 1, 1)
			t.Parent = sg
			sg.Parent = sign
		end
	end
	for _, pl in Rules.placements(route, i) do
		local at = route.pts[i] + d * pl.t + Rules.right(d) * pl.lat
		if pl.kind == "cow" then
			W.cow(CFrame.lookAt(at, at + Rules.right(d)), m)
		elseif pl.kind == "bale" then
			W.bale(CFrame.new(at), m)
		elseif pl.kind == "gas" then
			W.gas(CFrame.lookAt(at, at + d), m)
		elseif pl.kind == "billboard" then
			W.billboard(CFrame.lookAt(at, at - d + Rules.right(d) * (pl.lat > 0 and -0.35 or 0.35)), cfg.Billboards[pl.n], m)
		elseif pl.kind == "barn" then
			W.barn(CFrame.lookAt(at, at + d), m)
		end
	end
	m.Parent = parent
	return m
end

return W
