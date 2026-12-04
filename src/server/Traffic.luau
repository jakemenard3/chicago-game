-- Civilian traffic: anchored models the server slides along lanes built from the road network. Rules only, no AI, no pathfinding.
-- Civilians are never hurt. They complain.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local CollectionService = game:GetService("CollectionService")
local RS = game:GetService("ReplicatedStorage")

local Traffic = {}
local vehicles = {}

local COUNT, NEAR_MIN, NEAR_R, ACTIVE_R = 60, 20, 3000, 1400
local FOLLOW, STOP, BLOCK_T, POP_CD = 60, 25, 4, 8
local HONK_AHEAD, HONK_SHIFT, HONK_HOLD = 150, 12, 4
local HIT_SPEED, HIT_STOP = 30, 5

local TRAILER = { "CORN CO.", "DEFINITELY NOT CORN", "HUSK & SONS FREIGHT", "MIDWEST NICE LOGISTICS", "OPE! MOVING CO.", "100% RANCH DRESSING", "KERNEL PANIC HAULING", "HOW'S MY DRIVING? FINE." }
local BLOCKED = { "SIR. THIS IS A HIGHWAY.", "I HAVE CORN TO DELIVER.", "OPE, JUST GONNA WAIT HERE THEN.", "THE GAS PEDAL IS THE RIGHT ONE.", "MY CASSEROLE IS GETTING COLD.", "ANY DAY NOW, BUDDY.", "IS THE WAGON OKAY? ARE YOU OKAY?", "I HAVE A POTLUCK AT SIX.", "THIS IS NOT A PARKING LOT. I CHECKED.", "TAKE YOUR TIME. NO, REALLY.", "THE CORN IS NOT GOING TO WATCH ITSELF.", "I'M NOT MAD. I'M MIDWEST MAD." }
local HIT = { "OPE!", "THAT WAS MY GOOD BUMPER.", "WE'LL JUST EXCHANGE CASSEROLES.", "I JUST WASHED THIS.", "WATCH THE CORN!", "MY INSURANCE GUY IS NAMED GARY. GARY WILL CALL.", "NO NO, YOU'RE FINE. (YOU'RE NOT FINE.)", "WELL, THAT'S A STORY FOR THE POTLUCK." }

local function mk(props, parent)
	local x = Instance.new("Part")
	x.Anchored = true
	x.TopSurface, x.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	x.Material = Enum.Material.SmoothPlastic
	for k, v in props do
		x[k] = v
	end
	x.Parent = parent
	return x
end
local function deco(props, parent)
	props.CanCollide, props.CanQuery, props.CanTouch, props.CastShadow = false, false, false, false
	return mk(props, parent)
end

local function rightOf(dir)
	return dir:Cross(Vector3.yAxis)
end

-- A lane is a polyline offset to the right of travel. Shared mitred corner points mean neighbouring pieces meet exactly.
local function makeLane(pts, off, loop, rural)
	local n = #pts
	local out = {}
	for i = 1, n do
		local prev = pts[i - 1] or (loop and pts[n - 1]) or nil
		local nxt = pts[i + 1] or (loop and pts[2]) or nil
		local d0 = prev and (pts[i] - prev).Unit or nil
		local d1 = nxt and (nxt - pts[i]).Unit or nil
		local r0, r1 = rightOf(d0 or d1), rightOf(d1 or d0)
		local m = r0 + r1
		m = (m.Magnitude > 0.01) and m.Unit or r1
		out[i] = pts[i] + m * (off / math.max(0.5, m:Dot(r1)))
	end
	if loop then
		out[n] = out[1]
	end
	local cum, len = { 0 }, 0
	for i = 2, n do
		len += (out[i] - out[i - 1]).Magnitude
		cum[i] = len
	end
	return { pts = out, cum = cum, len = len, loop = loop, rural = rural }
end

local function reversed(pts)
	local r = {}
	for i = #pts, 1, -1 do
		table.insert(r, pts[i])
	end
	return r
end

local function laneAt(lane, s, hint)
	local cum, pts = lane.cum, lane.pts
	local i = math.clamp(hint or 1, 1, #pts - 1)
	if cum[i] > s then
		i = 1
	end
	while i < #pts - 1 and cum[i + 1] < s do
		i += 1
	end
	local a, b = pts[i], pts[i + 1]
	local dir = (b - a).Unit
	return a + dir * (s - cum[i]), dir, i
end

local function buildLanes(map, cfg)
	local lanes, rural = {}, {}
	local function both(pts, half, loop, list)
		table.insert(list, makeLane(pts, half / 2, loop, list == rural))
		table.insert(list, makeLane(reversed(pts), half / 2, loop, list == rural))
	end
	local ring, ringHalf = {}, 0
	for _, s in map.segs do
		if s.kind == "ring" then
			if #ring > 0 and (ring[#ring] - s.a).Magnitude > 1 then -- chain broken: close this run and start another
				both(ring, ringHalf, false, lanes)
				ring = {}
			end
			if #ring == 0 then
				table.insert(ring, s.a)
			end
			table.insert(ring, s.b)
			ringHalf = s.half
		elseif s.kind == "highway" or s.name == cfg.Names.lake then
			both({ s.a, s.b }, s.half, false, lanes)
		end
	end
	if #ring > 1 then
		local loop = (ring[1] - ring[#ring]).Magnitude < 1
		if loop then
			ring[#ring] = ring[1]
		end
		both(ring, ringHalf, loop, lanes)
	end
	for _, h in map.rural or {} do
		both({ h.a, h.a + h.dir * h.len }, cfg.HighwayHalf or 28, false, rural)
	end
	return lanes, rural
end

local COLORS = { Color3.fromRGB(178, 59, 59), Color3.fromRGB(60, 90, 150), Color3.fromRGB(215, 215, 210), Color3.fromRGB(70, 110, 80), Color3.fromRGB(90, 90, 96), Color3.fromRGB(150, 110, 70), Color3.fromRGB(110, 70, 130) }
local GLASS, TYRE = Color3.fromRGB(185, 227, 238), Color3.fromRGB(23, 23, 26)

-- Front of every vehicle is -Z, same as the wagon.
local function buildVehicle(kind, rng, parent, id)
	local m = Instance.new("Model")
	m.Name = kind .. "_" .. id
	local tails = {}
	local color = COLORS[rng:NextInteger(1, #COLORS)]
	local w, l = 7.6, 16
	local body
	local function wheels(x, zs, r)
		for _, z in zs do
			for _, sx in { -x, x } do
				deco({ Name = "Wheel", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1.4, r * 2, r * 2), CFrame = CFrame.new(sx, r, z), Color = TYRE }, m)
			end
		end
	end
	local function lights(y, zf, zb, x)
		for _, sx in { -x, x } do
			deco({ Name = "Head", Size = Vector3.new(1.6, 0.9, 0.3), CFrame = CFrame.new(sx, y, zf), Color = Color3.fromRGB(255, 247, 194), Material = Enum.Material.Neon }, m)
			table.insert(tails, deco({ Name = "Tail", Size = Vector3.new(1.6, 0.9, 0.3), CFrame = CFrame.new(sx, y, zb), Color = Color3.fromRGB(224, 50, 43), Material = Enum.Material.Neon }, m))
		end
	end
	if kind == "semi" then
		w, l = 9, 44
		body = mk({ Name = "Body", Size = Vector3.new(9, 9, 10), CFrame = CFrame.new(0, 6, -17), Color = color }, m)
		deco({ Name = "Glass", Size = Vector3.new(8, 3, 0.3), CFrame = CFrame.new(0, 8, -22.1), Color = GLASS, Material = Enum.Material.Glass }, m)
		local trailer = mk({ Name = "Trailer", Size = Vector3.new(9, 11, 31), CFrame = CFrame.new(0, 8, 6.5), Color = Color3.fromRGB(232, 232, 226), Material = Enum.Material.Metal }, m)
		local text = TRAILER[rng:NextInteger(1, #TRAILER)]
		for _, face in { Enum.NormalId.Left, Enum.NormalId.Right } do
			local g = Instance.new("SurfaceGui")
			g.Face, g.SizingMode, g.PixelsPerStud = face, Enum.SurfaceGuiSizingMode.PixelsPerStud, 20
			local t = Instance.new("TextLabel")
			t.Size, t.BackgroundTransparency, t.Text, t.TextScaled = UDim2.fromScale(0.9, 0.6), 1, text, true
			t.Position, t.Font, t.TextColor3 = UDim2.fromScale(0.05, 0.2), Enum.Font.Bangers, Color3.fromRGB(190, 60, 40)
			t.Parent, g.Parent = g, trailer
		end
		wheels(4, { -18, 14, 18 }, 2)
		lights(3.4, -22.1, 22.1, 3.4)
	elseif kind == "tractor" then
		body = mk({ Name = "Body", Size = Vector3.new(6, 4, 14), CFrame = CFrame.new(0, 5, 0), Color = Color3.fromRGB(58, 125, 50) }, m)
		deco({ Name = "Cab", Size = Vector3.new(5.6, 5, 6), CFrame = CFrame.new(0, 9.5, 3.6), Color = GLASS, Material = Enum.Material.Glass, Transparency = 0.3 }, m)
		deco({ Name = "Roof", Size = Vector3.new(6.4, 0.5, 6.8), CFrame = CFrame.new(0, 12.2, 3.6), Color = Color3.fromRGB(240, 200, 40) }, m)
		deco({ Name = "Stack", Size = Vector3.new(0.7, 5, 0.7), CFrame = CFrame.new(1.8, 9.5, -4), Color = TYRE, Material = Enum.Material.Metal }, m)
		wheels(3.6, { 4 }, 4.2)
		wheels(3.4, { -5 }, 2.2)
		lights(5.6, -7.1, 7.1, 2)
	else
		local c = (kind == "taxi") and Color3.fromRGB(245, 200, 30) or color
		body = mk({ Name = "Body", Size = Vector3.new(7.6, 3.2, 16), CFrame = CFrame.new(0, 2.8, 0), Color = c }, m)
		if kind == "pickup" then
			deco({ Name = "Cabin", Size = Vector3.new(7.2, 3, 6), CFrame = CFrame.new(0, 5.9, -1.5), Color = c }, m)
			deco({ Name = "Glass", Size = Vector3.new(6.6, 2, 6.1), CFrame = CFrame.new(0, 6, -1.5), Color = GLASS, Material = Enum.Material.Glass }, m)
			deco({ Name = "Load", Size = Vector3.new(6, 1.6, 5.4), CFrame = CFrame.new(0, 5.2, 4.8), Color = Color3.fromRGB(226, 190, 70), Material = Enum.Material.Sand }, m) -- corn, obviously
		else
			deco({ Name = "Cabin", Size = Vector3.new(7.2, 2.6, 9), CFrame = CFrame.new(0, 5.7, 1), Color = c }, m)
			deco({ Name = "Glass", Size = Vector3.new(7.3, 1.7, 7.4), CFrame = CFrame.new(0, 5.8, 1), Color = GLASS, Material = Enum.Material.Glass }, m)
			if kind == "taxi" then
				deco({ Name = "Sign", Size = Vector3.new(3, 1, 1.2), CFrame = CFrame.new(0, 7.5, 0), Color = Color3.fromRGB(255, 240, 170), Material = Enum.Material.Neon }, m)
				deco({ Name = "Checks", Size = Vector3.new(7.7, 0.7, 12), CFrame = CFrame.new(0, 3.2, 0), Color = TYRE }, m)
			end
		end
		wheels(3.6, { -5, 5.2 }, 1.6)
		lights(3.4, -8.1, 8.1, 2.9)
	end
	m.PrimaryPart = body
	body.PivotOffset = body.CFrame:Inverse() -- pivot on the ground at the middle, so PivotTo takes a lane point directly
	m:SetAttribute("Kind", kind)
	m.Parent = parent
	return m, body, tails, w, l
end

local function wagonOf(part)
	local m = part:FindFirstAncestorOfClass("Model")
	while m do
		if CollectionService:HasTag(m, "Wagon") then
			return m
		end
		m = m:FindFirstAncestorOfClass("Model")
	end
	return nil
end

function Traffic.count()
	return #vehicles
end

function Traffic.start(ctx)
	local map, cfg, fx = ctx.map, ctx.cfg, ctx.fx
	local rng = Random.new(cfg.Seed + 707)
	local folder = Instance.new("Folder")
	folder.Name, folder.Parent = "Traffic", ctx.parent
	local lanes, rural = buildLanes(map, cfg)
	if #lanes == 0 then
		return
	end
	local total = 0
	for _, ln in lanes do
		total += ln.len
	end

	local function pop(wagon, text)
		if wagon and wagon.Parent then
			fx:FireAllClients("pop", wagon, text)
		end
	end

	local function pickSpot(list, maxR)
		local sum = 0
		for _, ln in list do
			sum += ln.len
		end
		for _ = 1, 40 do
			local r, lane = rng:NextNumber() * sum, list[#list]
			for _, ln in list do
				if r <= ln.len then
					lane = ln
					break
				end
				r -= ln.len
			end
			local s = rng:NextNumber() * lane.len
			local pos = laneAt(lane, s)
			local ok = pos.Magnitude > 260 and (not maxR or pos.Magnitude < maxR) -- keep the spawn plaza clear
			if ok then
				for _, v in vehicles do
					if (v.pos - pos).Magnitude < 70 then
						ok = false
						break
					end
				end
			end
			if ok then
				return lane, s, pos
			end
		end
		return nil
	end

	local nTractor = (#rural > 0) and 8 or 0
	for i = 1, COUNT do
		local lane, s, pos, kind
		if i <= NEAR_MIN then
			lane, s, pos = pickSpot(lanes, NEAR_R)
		elseif i <= NEAR_MIN + nTractor then
			lane, s, pos = pickSpot(rural, nil)
			kind = "tractor"
		else
			lane, s, pos = pickSpot(lanes, nil)
		end
		if lane then
			if not kind then
				local roll = rng:NextNumber()
				if pos.Magnitude < 1600 and roll < 0.45 then
					kind = "taxi"
				elseif roll < 0.62 then
					kind = "sedan"
				elseif roll < 0.84 then
					kind = "pickup"
				else
					kind = "semi"
				end
			end
			local model, body, tails, w, l = buildVehicle(kind, rng, folder, i)
			local base = (kind == "tractor" and 15) or (kind == "semi" and 60) or rng:NextNumber(70, 85)
			local v = { model = model, body = body, tails = tails, kind = kind, lane = lane, s = s, pos = pos, dir = Vector3.zAxis, i = 1,
				base = base, speed = base, lat = 0, half = l / 2, width = w, honkAt = -100, stopUntil = 0, blocked = 0, popAt = -100, blink = false }
			local p0, d0, hi = laneAt(lane, s)
			v.pos, v.dir, v.i = p0, d0, hi
			model:PivotTo(CFrame.lookAt(p0, p0 + d0))
			table.insert(vehicles, v)
			-- rule 5: hit by a player wagon
			body.Touched:Connect(function(hit)
				local now = os.clock()
				if now < v.stopUntil then
					return
				end
				local wagon = wagonOf(hit)
				if not wagon then
					return
				end
				local rel = hit.AssemblyLinearVelocity - v.dir * v.speed
				if rel.Magnitude > HIT_SPEED then
					v.stopUntil, v.speed, v.popAt = now + HIT_STOP, 0, now
					wagon:SetAttribute("BumpK", 0.5)
					wagon:SetAttribute("BumpN", (wagon:GetAttribute("BumpN") or 0) + 1)
					pop(wagon, HIT[rng:NextInteger(1, #HIT)])
				end
			end)
			if i % 6 == 0 then
				task.wait()
			end
		end
	end

	-- rule 4: honk moves civilians over. Tractors do not care.
	local remotes = RS:WaitForChild("Remotes", 10)
	local honk = remotes and remotes:WaitForChild("Honk", 10)
	if honk then
		honk.OnServerEvent:Connect(function(player)
			local wagon
			for _, w in CollectionService:GetTagged("Wagon") do
				if w:GetAttribute("Owner") == player.UserId and w.PrimaryPart then
					wagon = w
					break
				end
			end
			if not wagon then
				return
			end
			local cf = wagon.PrimaryPart.CFrame
			local look = Vector3.new(cf.LookVector.X, 0, cf.LookVector.Z)
			if look.Magnitude < 0.1 then
				return
			end
			look = look.Unit
			local now, told = os.clock(), false
			for _, v in vehicles do
				local rel = v.pos - cf.Position
				local ahead = rel:Dot(look)
				if ahead > 0 and ahead < HONK_AHEAD + v.half and math.abs(rel:Dot(rightOf(look))) < 10 and v.dir:Dot(look) > 0.5 then
					if v.kind == "tractor" then
						if not told then
							told = true
							pop(wagon, "TRACTOR DOES NOT CARE.")
						end
					elseif now > v.honkAt + 1 + HONK_HOLD + 1 then
						v.honkAt = now
					end
				end
			end
		end)
	end

	local wagonPos = {} -- reused each frame: { wagon, pos, vel }
	RunService.Heartbeat:Connect(function(dt)
		dt = math.min(dt, 0.1)
		local now = os.clock()
		local centers = {}
		for _, pl in Players:GetPlayers() do
			local root = pl.Character and pl.Character.PrimaryPart
			if root then
				table.insert(centers, root.Position)
			end
		end
		if #centers == 0 then
			return
		end
		table.clear(wagonPos)
		for _, w in CollectionService:GetTagged("Wagon") do
			local ch = w.PrimaryPart
			if ch and w:IsDescendantOf(workspace) then
				table.insert(wagonPos, { w, ch.Position, ch.AssemblyLinearVelocity })
			end
		end
		local active = {}
		for _, v in vehicles do
			v.active = false
			for _, c in centers do
				local d = v.pos - c
				if d.X * d.X + d.Z * d.Z < ACTIVE_R * ACTIVE_R then
					v.active = true
					table.insert(active, v)
					break
				end
			end
		end
		for _, v in active do
			local target = v.base
			-- rule 2: roundabouts
			for _, r in map.rounds do
				if (v.pos - r.c).Magnitude < r.r + 40 then
					target = math.min(target, 35)
					break
				end
			end
			local right = rightOf(v.dir)
			-- rule 1: following (civilians)
			for _, o in active do
				if o ~= v and o.dir:Dot(v.dir) > 0.5 then
					local rel = o.pos - v.pos
					local gap = rel:Dot(v.dir) - v.half - o.half
					if gap > -o.half and gap < FOLLOW and math.abs(rel:Dot(right)) < 7 then
						target = (gap < STOP) and 0 or math.min(target, o.speed)
					end
				end
			end
			-- rule 1 and 3: player wagons
			local blocker
			for _, w in wagonPos do
				local rel = w[2] - v.pos
				local gap = rel:Dot(v.dir) - v.half - 8
				if gap > -8 and gap < FOLLOW and math.abs(rel:Dot(right)) < 7.5 then
					if gap < STOP then
						target, blocker = 0, w[1]
					else
						target = math.min(target, math.max(0, w[3]:Dot(v.dir)))
					end
				end
			end
			if blocker and v.speed < 2 then
				v.blocked += dt
				if v.blocked > BLOCK_T and now > v.popAt + POP_CD then
					v.popAt = now
					pop(blocker, BLOCKED[rng:NextInteger(1, #BLOCKED)])
				end
			else
				v.blocked = 0
			end
			-- rule 5: stopped after a bump, tail lights blink
			local stopped = now < v.stopUntil
			if stopped then
				target = 0
			end
			local blink = stopped and (now * 4) % 2 < 1
			if blink ~= v.blink then
				v.blink = blink
				for _, t in v.tails do
					t.Color = blink and Color3.fromRGB(255, 170, 40) or Color3.fromRGB(224, 50, 43)
					t.Transparency = (stopped and not blink) and 0.6 or 0
				end
			elseif not stopped and v.tails[1].Transparency ~= 0 then
				for _, t in v.tails do
					t.Transparency = 0
				end
			end
			-- speed and lane position
			local rate = (target < v.speed) and 140 or 35
			v.speed = (target < v.speed) and math.max(target, v.speed - rate * dt) or math.min(target, v.speed + rate * dt)
			-- rule 4: shift to the outside over 1 s, hold, merge back
			local h = now - v.honkAt
			local wantLat = (h < 1 + HONK_HOLD) and HONK_SHIFT or 0
			local step = HONK_SHIFT * dt
			v.lat = (wantLat > v.lat) and math.min(wantLat, v.lat + step) or math.max(wantLat, v.lat - step)
			if v.speed > 0 or v.lat ~= v.lastLat then
				v.s += v.speed * dt
				if v.s >= v.lane.len then
					v.s = v.lane.loop and (v.s - v.lane.len) or 0 -- ring lanes carry on round, the rest start over
					v.i = 1
				end
				local p, d, hi = laneAt(v.lane, v.s, v.i)
				v.i, v.dir, v.lastLat = hi, d, v.lat
				v.pos = p + rightOf(d) * v.lat
				v.model:PivotTo(CFrame.lookAt(v.pos, v.pos + d))
			end
		end
	end)
end

return Traffic
