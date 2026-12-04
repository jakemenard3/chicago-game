-- Pure map maths: the road network, what surface a point is on, and what the place is called. Same on server and client.
local M = {}
local function v(x, z)
	return Vector3.new(x, 0, z)
end

function M.build(cfg)
	local segs, rounds, tolls, rural = {}, {}, {}, {}
	local E, H, S = cfg.Edge, cfg.HighwayHalf, cfg.StreetHalf
	local function seg(a, b, half, kind, name, toll)
		table.insert(segs, { a = a, b = b, half = half, kind = kind, name = name, toll = toll, len = (b - a).Magnitude, dir = (b - a).Unit })
	end
	-- three highways
	seg(v(-E, 0), v(cfg.LakeDriveX, 0), H, "highway", cfg.Names.ew)
	seg(v(0, -E), v(0, E), H, "highway", cfg.Names.ns)
	seg(v(-cfg.CoreHalf, cfg.CoreHalf), v(-E, E), H, "highway", cfg.Names.diag, true)
	-- ring: a C open to the lake, closed by Lakefront Drive
	local R = cfg.RingRadius
	local a0 = math.acos(cfg.LakeDriveX / R)
	local n = 44
	local function ringPt(a)
		return v(R * math.cos(a), R * math.sin(a))
	end
	for k = 0, n - 1 do
		local a1 = a0 + (2 * math.pi - 2 * a0) * k / n
		local a2 = a0 + (2 * math.pi - 2 * a0) * (k + 1) / n
		seg(ringPt(a1), ringPt(a2), H, "ring", cfg.Names.ring, true)
	end
	local zl = R * math.sin(a0)
	seg(v(cfg.LakeDriveX, -zl), v(cfg.LakeDriveX, zl), 20, "street", cfg.Names.lake)
	-- downtown grid (the two centre lines are the expressways themselves)
	for p = -cfg.CoreHalf, cfg.CoreHalf, cfg.CoreStep do
		if p ~= 0 then
			seg(v(p, -cfg.CoreHalf), v(p, cfg.CoreHalf), S, "street", "DOWNTOWN")
			seg(v(-cfg.CoreHalf, p), v(cfg.CoreHalf, p), S, "street", "DOWNTOWN")
		end
	end
	-- suburban arterials
	seg(v(-1600, -2000), v(-1600, 2000), S, "street", "SUBURBS")
	seg(v(-2000, -1600), v(cfg.LakeDriveX, -1600), S, "street", "SUBURBS")
	seg(v(-2000, 1600), v(cfg.LakeDriveX, 1600), S, "street", "SUBURBS")
	-- pier
	seg(v(cfg.LakeDriveX, 300), v(2000, 300), 16, "pier", "THE PIER")
	-- roundabouts: downtown plaza + four ring interchanges
	local d = R / math.sqrt(2)
	table.insert(rounds, { c = v(0, 0), r = 90, name = "KERNEL PLAZA", plaza = true })
	table.insert(rounds, { c = v(-R, 0), r = cfg.RoundR, name = cfg.Names.ew .. " / " .. cfg.Names.ring })
	table.insert(rounds, { c = v(0, -R), r = cfg.RoundR, name = cfg.Names.ns .. " NORTH / " .. cfg.Names.ring })
	table.insert(rounds, { c = v(0, R), r = cfg.RoundR, name = cfg.Names.ns .. " SOUTH / " .. cfg.Names.ring })
	table.insert(rounds, { c = v(-d, d), r = cfg.RoundR, name = cfg.Names.diag .. " / " .. cfg.Names.ring })
	-- toll gantries: on the ring between interchanges, and on the diagonal
	for _, deg in { 75, 112, 157, 225, 285 } do
		local a = math.rad(deg)
		table.insert(tolls, { pos = ringPt(a), dir = v(-math.sin(a), math.cos(a)), half = H, name = cfg.Names.ring })
	end
	local dd = v(-1, 1).Unit
	table.insert(tolls, { pos = v(-cfg.CoreHalf, cfg.CoreHalf) + dd * 3000, dir = dd, half = H, name = cfg.Names.diag })
	-- rural stretches (outside the suburb square): corn strips, props, gas
	local Sb = cfg.SuburbHalf
	table.insert(rural, { name = cfg.Names.ew, a = v(-Sb, 0), dir = v(-1, 0), len = E - Sb })
	table.insert(rural, { name = cfg.Names.ns .. " NORTH", a = v(0, -Sb), dir = v(0, -1), len = E - Sb })
	table.insert(rural, { name = cfg.Names.ns .. " SOUTH", a = v(0, Sb), dir = v(0, 1), len = E - Sb })
	table.insert(rural, { name = cfg.Names.diag, a = v(-Sb, Sb), dir = dd, len = (E - Sb) * math.sqrt(2) })
	return { segs = segs, rounds = rounds, tolls = tolls, rural = rural, cfg = cfg }
end

function M.right(dir)
	return dir:Cross(Vector3.yAxis)
end

local function segDist(s, p)
	local rel = p - s.a
	local t = math.clamp(rel:Dot(s.dir), 0, s.len)
	return (rel - s.dir * t).Magnitude, t
end

function M.inLake(map, p)
	return p.X > map.cfg.LakeX
end

function M.oob(map, p)
	local cfg = map.cfg
	return p.X < -cfg.Edge or math.abs(p.Z) > cfg.Edge or p.X > cfg.LakeDeepX
end

-- speed factor and surface kind at a point
function M.surface(map, pos)
	local cfg = map.cfg
	local p = Vector3.new(pos.X, 0, pos.Z)
	if M.oob(map, p) then
		return cfg.Surface.oob, "oob"
	end
	local best, bs = math.huge, nil
	for _, s in map.segs do
		local d = segDist(s, p) - s.half
		if d < best then
			best, bs = d, s
		end
	end
	for _, r in map.rounds do
		best = math.min(best, (p - r.c).Magnitude - r.r)
	end
	if M.inLake(map, p) then
		if bs and bs.kind == "pier" and segDist(bs, p) <= bs.half then
			return cfg.Surface.pier, "pier"
		end
		return cfg.Surface.water, "water"
	end
	if best <= 0 then
		return cfg.Surface.road, "road"
	elseif best <= cfg.Shoulder then
		return cfg.Surface.shoulder, "shoulder"
	end
	if math.abs(p.X) < cfg.SuburbHalf and math.abs(p.Z) < cfg.SuburbHalf then
		return cfg.Surface.lawn, "lawn"
	end
	for _, h in map.rural do
		local rel = p - h.a
		local t = rel:Dot(h.dir)
		if t >= 0 and t <= h.len then
			local lat = math.abs(rel:Dot(M.right(h.dir)))
			if lat < cfg.HighwayHalf + cfg.Shoulder + cfg.CornWidth then
				return cfg.Surface.corn, "corn"
			end
		end
	end
	return cfg.Surface.stubble, "stubble"
end

-- short place label for the HUD
function M.place(map, pos)
	local cfg = map.cfg
	local p = Vector3.new(pos.X, 0, pos.Z)
	if p.X > cfg.LakeX then
		return (p.X > cfg.LakeDeepX) and "DEEP WATER" or "THE LAKE"
	end
	if math.abs(p.X) <= cfg.CoreHalf + 20 and math.abs(p.Z) <= cfg.CoreHalf + 20 then
		return "DOWNTOWN"
	end
	local best, bs = 60, nil
	for _, s in map.segs do
		if s.kind ~= "street" or s.name == cfg.Names.lake then
			local d = segDist(s, p) - s.half
			if d < best then
				best, bs = d, s
			end
		end
	end
	local miles = math.floor(p.Magnitude / cfg.StudsPerMile + 0.5)
	if bs then
		return string.format("%s  %d MI OUT", bs.name, miles)
	end
	if math.abs(p.X) < cfg.SuburbHalf and math.abs(p.Z) < cfg.SuburbHalf then
		return "SUBURBS"
	end
	return string.format("CORN  %d MI OUT", miles)
end

-- seeded props along the rural stretches: { kind, pos, dir, n }
function M.props(map)
	local cfg = map.cfg
	local out = {}
	local rng = Random.new(cfg.Seed)
	local off = cfg.HighwayHalf + cfg.Shoulder
	for hi, h in map.rural do
		local right = M.right(h.dir)
		local side = 1
		for t = 300, h.len - 200, 900 do
			table.insert(out, { kind = "billboard", pos = h.a + h.dir * t + right * (side * (off + 26)), dir = h.dir, side = side, n = ((t // 900) + hi * 3) % #cfg.Billboards + 1 })
			side = -side
		end
		local t = 500
		while t < h.len - 300 do
			local lat = rng:NextNumber(-cfg.HighwayHalf + 4, cfg.HighwayHalf - 4)
			table.insert(out, { kind = (rng:NextNumber() < 0.6) and "cow" or "bale", pos = h.a + h.dir * t + right * lat, dir = h.dir })
			t += rng:NextNumber(350, 750)
		end
		for bt = 1200, h.len - 400, 2600 do
			local sd = (rng:NextNumber() < 0.5) and -1 or 1
			table.insert(out, { kind = "barn", pos = h.a + h.dir * bt + right * (sd * (off + cfg.CornWidth + rng:NextNumber(90, 220))), dir = h.dir })
		end
		for _, gt in { 2400, 5200 } do
			if gt < h.len then
				table.insert(out, { kind = "gas", pos = h.a + h.dir * gt + right * (cfg.HighwayHalf + 3), dir = h.dir })
			end
		end
	end
	for _, r in map.rounds do
		if not r.plaza then
			local outward = r.c.Unit
			table.insert(out, { kind = "gas", pos = r.c + outward * (r.r - 14), dir = M.right(outward) })
		end
	end
	return out
end

return M
