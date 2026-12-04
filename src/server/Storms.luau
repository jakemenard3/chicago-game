--!nonstrict
-- Storms: three roaming tornadoes in corn country (interaction layer 7).
-- Server-authoritative. One Heartbeat connection drives everything.
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")

local Storms = {}

local COUNT = 3
local SPEED, HUNT_SPEED = 45, 80
local WANDER_AMP, WANDER_PERIOD = 60, 9
local HUNT_IN, HUNT_OUT = 900, 1400
local WARN_R, PULL_R, KILL_R, PROP_R = 600, 250, 70, 120
local GROW_T = 4
local EAST_X = 1200
local PAD = 100 -- keeps the wide top of the funnel off the suburb line
local MIN_SCALE = 0.05

local list = {} -- { model, pos (Vector3 base), dir, way, state, t, scale, spin, phase, target }
local cfg, folder, rng

local function flat(v)
	return Vector3.new(v.X, 0, v.Z)
end

local function inSquare(x, z, half)
	return math.abs(x) <= half and math.abs(z) <= half
end

local function inCorn(p)
	return p.X < EAST_X and math.abs(p.X) < cfg.Edge and math.abs(p.Z) < cfg.Edge and not inSquare(p.X, p.Z, cfg.SuburbHalf)
end

-- Never the suburb square, never the lake, never past the edge.
local function clamp(p)
	local lim = cfg.Edge - PAD
	local x = math.clamp(p.X, -lim, EAST_X - PAD)
	local z = math.clamp(p.Z, -lim, lim)
	local h = cfg.SuburbHalf + PAD
	if inSquare(x, z, h) then
		-- push out through the nearest allowed side (west, north or south; east is the lake side)
		local dW, dN, dS = x + h, z + h, h - z
		if dW <= dN and dW <= dS then
			x = -h
		elseif dN <= dS then
			z = -h
		else
			z = h
		end
	end
	return Vector3.new(x, 0, z)
end

local function randomCorn()
	local lim = cfg.Edge - PAD * 3
	for _ = 1, 60 do
		local p = Vector3.new(rng:NextNumber(-lim, EAST_X - PAD * 2), 0, rng:NextNumber(-lim, lim))
		if not inSquare(p.X, p.Z, cfg.SuburbHalf + PAD * 3) then
			return p
		end
	end
	return Vector3.new(-cfg.SuburbHalf - 2000, 0, 0)
end

local function crossesSquare(a, b)
	local h = cfg.SuburbHalf + PAD
	for k = 1, 9 do
		local p = a:Lerp(b, k / 10)
		if inSquare(p.X, p.Z, h) then
			return true
		end
	end
	return false
end

local function pickWaypoint(from)
	local best
	for _ = 1, 40 do
		local ang = rng:NextNumber(0, math.pi * 2)
		local d = rng:NextNumber(1500, 4000)
		local p = from + Vector3.new(math.cos(ang) * d, 0, math.sin(ang) * d)
		if inCorn(p) and clamp(p) == p then
			best = best or p
			if not crossesSquare(from, p) then
				return p
			end
		end
	end
	return best or randomCorn()
end

local function wagons()
	return CollectionService:GetTagged("Wagon")
end

local function chassisOf(w)
	local c = w.PrimaryPart
	if c and w:IsDescendantOf(workspace) then
		return c
	end
	return nil
end

local function touchdownPoint()
	local best, bestD = nil, -1
	for _ = 1, 40 do
		local p = randomCorn()
		local near = math.huge
		for _, w in wagons() do
			local c = chassisOf(w)
			if c then
				near = math.min(near, (flat(c.Position) - p).Magnitude)
			end
		end
		for _, s in list do
			near = math.min(near, (s.pos - p).Magnitude)
		end
		if near >= 1500 then
			return p
		end
		if near > bestD then
			best, bestD = p, near
		end
	end
	return best
end

local function buildFunnel()
	local m = Instance.new("Model")
	m.Name = "Tornado"
	local function part(props)
		local p = Instance.new("Part")
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		for k, v in props do
			(p :: any)[k] = v
		end
		p.Parent = m
		return p
	end
	local root = part({ Name = "Root", Size = Vector3.new(1, 1, 1), Transparency = 1, CFrame = CFrame.new(0, 0, 0) })
	for k = 0, 17 do
		local f = k / 17
		local r = 10 + 80 * f ^ 1.6
		part({
			Name = "Ring",
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(300 / 18 + 1, r * 2, r * 2),
			CFrame = CFrame.new(math.sin(k * 0.8) * 7 * (1 - f), (k + 0.5) * 300 / 18, math.cos(k * 1.3) * 7 * (1 - f)) * CFrame.Angles(0, 0, math.pi / 2),
			Color = Color3.fromRGB(50 + k * 3, 52 + k * 3, 48 + k * 3),
			Material = Enum.Material.Sand,
			Transparency = 0.12,
		})
	end
	local pe = Instance.new("ParticleEmitter")
	pe.Name = "Debris"
	pe.Rate, pe.Lifetime, pe.Speed, pe.SpreadAngle = 70, NumberRange.new(1.5, 3), NumberRange.new(30, 80), Vector2.new(180, 180)
	pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 6), NumberSequenceKeypoint.new(1, 16) })
	pe.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.4), NumberSequenceKeypoint.new(1, 1) })
	pe.Color, pe.Acceleration = ColorSequence.new(Color3.fromRGB(120, 105, 80)), Vector3.new(0, 30, 0)
	pe.Parent = root
	m.PrimaryPart = root
	m.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	return m
end

local function spawnStorm(pos, grown)
	local m = buildFunnel()
	local s = {
		model = m,
		pos = clamp(pos),
		shown = clamp(pos),
		dir = Vector3.new(1, 0, 0),
		state = grown and "live" or "growing",
		t = 0,
		scale = grown and 1 or MIN_SCALE,
		spin = rng:NextNumber(0, 6),
		phase = rng:NextNumber(0, WANDER_PERIOD),
		target = nil,
	}
	s.way = pickWaypoint(s.pos)
	if not grown then
		m:ScaleTo(MIN_SCALE)
	end
	m:PivotTo(CFrame.new(s.pos))
	m.Parent = folder
	table.insert(list, s)
	return s
end

local function setScale(s, k)
	k = math.clamp(k, MIN_SCALE, 1)
	if math.abs(k - s.scale) > 0.005 then
		s.scale = k
		s.model:ScaleTo(k)
	end
end

local function findPrey(s)
	local best, bestD = nil, HUNT_IN
	for _, w in wagons() do
		local c = chassisOf(w)
		if c and w:GetAttribute("Owner") and inCorn(c.Position) then
			local d = (flat(c.Position) - s.pos).Magnitude
			if d < bestD then
				best, bestD = w, d
			end
		end
	end
	return best
end

local function stepStorm(s, dt, now)
	-- life cycle
	if s.state == "growing" then
		s.t += dt
		setScale(s, s.t / GROW_T)
		if s.t >= GROW_T then
			setScale(s, 1)
			s.state = "live"
		end
	elseif s.state == "dying" then
		s.t += dt
		setScale(s, 1 - s.t / GROW_T)
		if s.t >= GROW_T then
			s.dead = true
			return
		end
	end

	-- hunting
	local speed, goal = SPEED, s.way
	if s.target then
		local c = chassisOf(s.target)
		if not c or not inCorn(c.Position) or (flat(c.Position) - s.pos).Magnitude > HUNT_OUT then
			s.target = nil
			s.way = pickWaypoint(s.pos)
			goal = s.way
		end
	end
	if not s.target and s.state == "live" then
		s.target = findPrey(s)
	end
	if s.target then
		speed, goal = HUNT_SPEED, flat(s.target.PrimaryPart.Position)
	end

	-- travel
	local to = goal - s.pos
	local dist = to.Magnitude
	if dist > 1 then
		s.dir = to / dist
		s.pos = clamp(s.pos + s.dir * math.min(speed * dt, dist))
	end
	if not s.target and dist < 30 then
		s.way = pickWaypoint(s.pos)
	end

	-- sideways sine wander (faded out while hunting so it can actually catch a wagon)
	local side = Vector3.new(-s.dir.Z, 0, s.dir.X)
	local amp = s.target and WANDER_AMP * 0.25 or WANDER_AMP
	s.shown = clamp(s.pos + side * math.sin((now + s.phase) * math.pi * 2 / WANDER_PERIOD) * amp)
	s.spin = (s.spin + 2.5 * dt) % (math.pi * 2)
	s.model:PivotTo(CFrame.new(s.shown) * CFrame.Angles(0, s.spin, 0))
end

local function nearest(p)
	local best, bestD = nil, math.huge
	for _, s in list do
		if s.scale >= 0.6 then
			local d = (s.shown - p).Magnitude
			if d < bestD then
				best, bestD = s, d
			end
		end
	end
	return best, bestD
end

function Storms.list()
	local out = {}
	for _, s in list do
		table.insert(out, s.shown)
	end
	return out
end

function Storms.start(ctx)
	if folder then
		return
	end
	cfg = ctx.cfg
	rng = Random.new(cfg.Seed + 909)
	folder = Instance.new("Folder")
	folder.Name = "Storms"
	folder.Parent = ctx.parent

	-- initial layout: one west, one north, one south, so every way out of town has weather
	local far = cfg.SuburbHalf + 2500
	local starts = {
		Vector3.new(-far, 0, rng:NextNumber(-3000, 3000)),
		Vector3.new(rng:NextNumber(-5000, 0), 0, -far),
		Vector3.new(rng:NextNumber(-5000, 0), 0, far),
	}
	for i = 1, COUNT do
		spawnStorm(starts[i] or randomCorn(), true)
	end

	local warned = setmetatable({}, { __mode = "k" })
	local blown = setmetatable({}, { __mode = "k" })
	local now, distAt, propAt = 0, 0, 0
	local swapAt = rng:NextNumber(90, 150)

	RunService.Heartbeat:Connect(function(dt)
		dt = math.min(dt, 0.1)
		now += dt

		-- one dies, one touches down
		if now >= swapAt then
			swapAt = now + rng:NextNumber(90, 150)
			local live = {}
			for _, s in list do
				if s.state == "live" and not s.target then
					table.insert(live, s)
				end
			end
			if #live > 0 then
				local s = live[rng:NextInteger(1, #live)]
				s.state, s.t = "dying", 0
				spawnStorm(touchdownPoint(), false)
			end
		end

		for i = #list, 1, -1 do
			local s = list[i]
			stepStorm(s, dt, now)
			if s.dead then
				s.model:Destroy()
				table.remove(list, i)
			end
		end

		-- danger rings
		local doDist = now >= distAt
		if doDist then
			distAt = now + 0.2
		end
		for _, w in wagons() do
			local c = chassisOf(w)
			if c then
				local s, d = nearest(flat(c.Position))
				if doDist then
					w:SetAttribute("StormDist", s and math.floor(d + 0.5) or 99999)
				end
				if s and not blown[w] then
					if d <= WARN_R then
						if not warned[w] then
							warned[w] = true
							ctx.fx:FireAllClients("pop", w, "TORNADO WARNING")
						end
					elseif d > WARN_R + 150 then
						warned[w] = nil
					end
					if d <= KILL_R then
						blown[w] = true
						if s.target == w then
							s.target = nil
							s.way = pickWaypoint(s.pos)
						end
						ctx.blowAway(w, "tornado")
					elseif d <= PULL_R then
						local to = s.shown - flat(c.Position)
						if to.Magnitude > 1 then
							c:ApplyImpulse(to.Unit * c.AssemblyMass * 60 * dt)
						end
					end
				end
			end
		end

		-- loose props: flying cows are the point
		if now >= propAt then
			propAt = now + 0.5
			for _, p in CollectionService:GetTagged("Bump") do
				if p:IsA("BasePart") and not p.Anchored and p:IsDescendantOf(workspace) then
					local s, d = nearest(flat(p.Position))
					if s and d <= PROP_R then
						local out = flat(p.Position) - s.shown
						local tang = out.Magnitude > 0.5 and Vector3.new(-out.Z, 0, out.X).Unit or Vector3.new(1, 0, 0)
						p:ApplyImpulse((Vector3.new(0, 0.8, 0) + tang * 0.6) * p.AssemblyMass * 90)
					end
				end
			end
		end
	end)
end

return Storms
