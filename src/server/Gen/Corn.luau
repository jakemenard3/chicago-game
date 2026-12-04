-- Corn beside the rural highways: stepped field bands with dark row gaps, real stalk clusters on the
-- near edge (budgeted detail zones), harvested gaps with hay bales and a funny sign. Server only.
-- Usage: Corn.build(ctx)  (ctx.cleared optional: { { a, dir, t0, t1, side, lat0, lat1 }, ... })
local Corn = {}

local BUDGET = 3000
local PIECE = 2000
local BANDS = { -- lateral offset from the corn edge, width, height, colour
	{ o = 0, w = 60, h = 6.5, c = Color3.fromRGB(66, 122, 40) },
	{ o = 60, w = 110, h = 7.5, c = Color3.fromRGB(56, 108, 36) },
	{ o = 170, w = 130, h = 8.5, c = Color3.fromRGB(47, 94, 33) },
}
local ROW_GAPS = { 30, 60, 90, 120 }
local C_GAP = Color3.fromRGB(24, 46, 18)
local C_STALK = Color3.fromRGB(78, 132, 44)
local C_LEAF = Color3.fromRGB(96, 150, 50)
local C_TASSEL = Color3.fromRGB(214, 196, 120)
local C_HAY = Color3.fromRGB(205, 174, 92)
local C_STUBBLE = Color3.fromRGB(178, 158, 96)
local SIGNS = {
	"CORN MAZE: CLOSED (TOO MUCH CORN)",
	"FRESH CORN 4 SALE. ALSO: OLD CORN",
	"NEXT EXIT: MORE CORN",
	"HAY! WATCH THE ROAD",
	"YOU ARE NOW LEAVING CORN. JUST KIDDING",
	"FREE HAY BALES (YOU HAUL, YOU CAN'T)",
}

-- subtract blocked intervals { {t0, t1}, ... } from [a, b]; returns the open intervals left
local function subtract(a, b, blocks)
	local out = { { a, b } }
	for _, bl in blocks do
		local nxt = {}
		for _, iv in out do
			if bl[2] <= iv[1] or bl[1] >= iv[2] then
				table.insert(nxt, iv)
			else
				if bl[1] - iv[1] > 1 then
					table.insert(nxt, { iv[1], bl[1] })
				end
				if iv[2] - bl[2] > 1 then
					table.insert(nxt, { bl[2], iv[2] })
				end
			end
		end
		out = nxt
	end
	return out
end

function Corn.build(ctx)
	local map, cfg, WorldKit = ctx.map, ctx.cfg, ctx.WorldKit
	local rng = Random.new(cfg.Seed + 404)
	local model = Instance.new("Model")
	model.Name = "Corn"
	model.Parent = ctx.parent
	local off = cfg.HighwayHalf + cfg.Shoulder
	local width = cfg.CornWidth or 300

	local count = 0
	local function deco(props, parent)
		props.CanCollide, props.CanQuery, props.CanTouch, props.CastShadow = false, false, false, false
		props.Material = props.Material or Enum.Material.Grass
		count += 1
		if count % 120 == 0 then
			task.wait()
		end
		return WorldKit.part(props, parent or model)
	end

	-- blocked rectangles per stretch: gas-station clearings (ctx.cleared) + our own harvested gaps
	-- each: { t0, t1, side, lat0, lat1 }  (lat measured from the road centre line)
	local blocked = {}
	for hi, h in map.rural do
		blocked[hi] = {}
		for _, c in ctx.cleared or {} do
			if (c.a - h.a).Magnitude < 2 and c.dir:Dot(h.dir) > 0.99 then
				table.insert(blocked[hi], { t0 = math.min(c.t0, c.t1), t1 = math.max(c.t0, c.t1), side = c.side,
					lat0 = math.min(c.lat0, c.lat1), lat1 = math.max(c.lat0, c.lat1) })
			end
		end
	end
	local function blocksFor(hi, sd, lat0, lat1)
		local out = {}
		for _, b in blocked[hi] do
			if (b.side == nil or b.side == 0 or (b.side > 0) == (sd > 0)) and b.lat0 < lat1 and b.lat1 > lat0 then
				table.insert(out, { b.t0, b.t1 })
			end
		end
		return out
	end

	-- 1) harvested gaps: every 2,500 studs, one side, 400 long, 4 bales + sign
	local signN = rng:NextInteger(1, #SIGNS)
	for hi, h in map.rural do
		local right = h.dir:Cross(Vector3.yAxis)
		local base = CFrame.lookAt(h.a, h.a + h.dir)
		local k = 1
		while k * 2500 + 400 < h.len do
			local t0 = k * 2500
			local sd = (rng:NextNumber() < 0.5) and -1 or 1
			if #blocksFor(hi, sd, off, off + width) > 0 and #subtract(t0, t0 + 400, blocksFor(hi, sd, off, off + width)) ~= 1 then
				sd = -sd
			end
			local free = subtract(t0, t0 + 400, blocksFor(hi, sd, off, off + width))
			if #free == 1 and free[1][2] - free[1][1] > 399 then
				table.insert(blocked[hi], { t0 = t0, t1 = t0 + 400, side = sd, lat0 = off, lat1 = off + width + 1, gap = true })
				local g = Instance.new("Model")
				g.Name = "HarvestGap"
				g.Parent = model
				-- stubble floor so the gap reads as a cut field, not a hole
				deco({ Size = Vector3.new(width, 0.3, 400), CFrame = base * CFrame.new(sd * (off + width / 2), 0.15, -(t0 + 200)), Color = C_STUBBLE }, g)
				for b = 1, 4 do
					local lat = off + rng:NextNumber(80, 220)
					local t = t0 + 50 + (b - 1) * 100 + rng:NextNumber(-25, 25)
					deco({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(7, 9, 9), Color = C_HAY,
						CFrame = base * CFrame.new(sd * lat, 4.5, -t) * CFrame.Angles(0, rng:NextNumber(0, math.pi), 0) }, g)
				end
				-- sign near the road, readable from both directions
				local sc = base * CFrame.new(sd * (off + 14), 0, -(t0 + 200))
				deco({ Size = Vector3.new(0.8, 9, 0.8), CFrame = sc * CFrame.new(0, 4.5, 0), Color = Color3.fromRGB(92, 64, 40), Material = Enum.Material.Wood }, g)
				local board = deco({ Size = Vector3.new(22, 8, 0.6), CFrame = sc * CFrame.new(0, 11, 0), Color = Color3.fromRGB(244, 236, 205), Material = Enum.Material.Wood }, g)
				for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
					local sg = Instance.new("SurfaceGui")
					sg.Face, sg.CanvasSize, sg.LightInfluence = face, Vector2.new(440, 160), 1
					local tl = Instance.new("TextLabel")
					tl.Size, tl.BackgroundTransparency = UDim2.fromScale(1, 1), 1
					tl.Font, tl.TextScaled, tl.TextWrapped = Enum.Font.Bangers, true, true
					tl.TextColor3, tl.Text = Color3.fromRGB(150, 40, 28), SIGNS[signN]
					tl.Parent = sg
					sg.Parent = board
				end
				signN = signN % #SIGNS + 1
				local _ = right
			end
			k += 1
		end
	end

	-- 2) field body: 3 stepped bands + dark row-gap strips, split around blocked rectangles
	for hi, h in map.rural do
		local base = CFrame.lookAt(h.a, h.a + h.dir)
		local n = math.max(1, math.ceil(h.len / PIECE))
		local pl = h.len / n
		for k = 0, n - 1 do
			local p0, p1 = pl * k, pl * (k + 1)
			for _, sd in { -1, 1 } do
				for _, band in BANDS do
					local l0 = off + band.o
					for _, iv in subtract(p0, p1, blocksFor(hi, sd, l0, l0 + band.w)) do
						local len = iv[2] - iv[1]
						deco({ Size = Vector3.new(band.w, band.h, len), Color = band.c,
							CFrame = base * CFrame.new(sd * (l0 + band.w / 2), band.h / 2, -(iv[1] + len / 2)) })
					end
				end
				for _, g in ROW_GAPS do
					local lat = off + g
					local top = (g < 60) and BANDS[1].h or BANDS[2].h
					for _, iv in subtract(p0, p1, blocksFor(hi, sd, lat - 0.3, lat + 0.3)) do
						local len = iv[2] - iv[1]
						-- 0.5 tall, sunk into the slab; top a hair proud so it draws as a dark furrow line
						deco({ Size = Vector3.new(0.6, 0.5, len), Color = C_GAP,
							CFrame = base * CFrame.new(sd * lat, top - 0.25 + 0.04, -(iv[1] + len / 2)) })
					end
				end
			end
		end
	end

	-- 3) near-edge stalk clusters (4 parts each) in detail zones, scaled to fit what is left of the budget
	local left = BUDGET - count - 8
	local zoneLen = 0
	for _, h in map.rural do
		zoneLen += math.min(1800, h.len)
		local t = 1800 + 1500
		while t + 300 <= h.len do
			zoneLen += 300
			t += 1500
		end
	end
	local need = 4 * 2 * zoneLen / 9
	local f = math.min(1, left / math.max(need, 1))
	local spacing = math.clamp(9 / f, 9, 14)
	local zscale = math.min(1, f * spacing / 9)
	local stalks = Instance.new("Model")
	stalks.Name = "Stalks"
	stalks.Parent = model
	local made = 0
	local maxClusters = math.floor(left / 4)
	local function cluster(base, hi, sd, t, row)
		if made >= maxClusters then
			return
		end
		local lat = off + 0.8 + row * 3 + rng:NextNumber(-0.7, 0.7)
		local ht = rng:NextNumber(8, 11)
		local yaw = rng:NextNumber(0, math.pi * 2)
		for _, b in blocked[hi] do
			if (b.side == nil or b.side == 0 or (b.side > 0) == (sd > 0)) and t > b.t0 - 1 and t < b.t1 + 1 and lat > b.lat0 - 1 and lat < b.lat1 + 1 then
				return
			end
		end
		made += 1
		local cf = base * CFrame.new(sd * lat, 0, -t) * CFrame.Angles(0, yaw, 0)
		deco({ Size = Vector3.new(0.8, ht, 0.8), CFrame = cf * CFrame.new(0, ht / 2, 0), Color = C_STALK }, stalks)
		for i = 0, 1 do
			local lf = cf * CFrame.Angles(0, i * math.pi, 0) * CFrame.new(0, ht * (0.55 + 0.18 * i), 0) * CFrame.Angles(math.rad(35), 0, 0) * CFrame.new(0, 0, -1.9)
			deco({ Size = Vector3.new(0.9, 0.15, 3.8), CFrame = lf, Color = C_LEAF }, stalks)
		end
		deco({ Size = Vector3.new(0.5, 1.6, 0.5), CFrame = cf * CFrame.new(0, ht + 0.8, 0), Color = C_TASSEL, Material = Enum.Material.SmoothPlastic }, stalks)
	end
	for hi, h in map.rural do
		local base = CFrame.lookAt(h.a, h.a + h.dir)
		local zones = { { 0, math.min(1800, h.len) * zscale } }
		local t = 1800 + 1500
		while t + 300 <= h.len do
			table.insert(zones, { t, t + 300 * zscale })
			t += 1500
		end
		for _, z in zones do
			local s, i = z[1] + 2, 0
			while s < z[2] do
				for _, sd in { -1, 1 } do
					-- zigzag between the two rows (lateral 34-40) so both rows read at half the parts
					cluster(base, hi, sd, s + rng:NextNumber(-1.5, 1.5), (i + (sd > 0 and 1 or 0)) % 2)
				end
				s += spacing
				i += 1
			end
		end
	end

	model:SetAttribute("Parts", count)
	model:SetAttribute("StalkSpacing", spacing)
	model:SetAttribute("ZoneScale", zscale)
	return model
end

return Corn
