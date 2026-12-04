--!nonstrict
-- FarmStops: gas station pads around the shoulder gas cans and one tiny farm town per rural stretch.
-- build(ctx) makes the instances; cleared(map, cfg, Map) is pure and tells the corn builder where to leave gaps.

local M = {}

local SHOULDER = 34 -- highway half 28 + shoulder 6: nothing of ours goes inside this
local GAS_T = { 2400, 5200 }
local TOWN_T = 3800

local STATIONS = {
	"GAS 'N' CORN",
	"LAST CHANCE (THERE ARE MORE)",
	"DALE'S",
	"FUEL & FEELINGS",
	"THE HUSKY PUMP",
	"KERNEL'S QUICK STOP",
	"PUMP IT UP, BUTTERCUP",
	"EAR-RESISTIBLE GAS",
}
local TOWNS = { "CORNTON", "NEW CORNTON", "EAST CORNTON", "OTHER CORNTON" }
local PRICES = { "CORN 0.99", "REGULAR 3.14", "FANCY 4.20", "ICE: COLD" }

local function col(r, g, b)
	return Color3.fromRGB(r, g, b)
end

-- pure: pad rectangles { a, dir, t0, t1, side, lat0, lat1, kind, t, index }
function M.cleared(map, cfg, Map)
	local out = {}
	local function ok(h, t, side, lat)
		if not (Map and Map.surface) then
			return true
		end
		local pos = h.a + h.dir * t + Map.right(h.dir) * (side * lat)
		local good, kind = pcall(Map.surface, map, pos)
		if good and (kind == "road" or kind == "shoulder") then
			return false
		end
		return true
	end
	local n = 0
	for hi, h in map.rural do
		for _, t in GAS_T do
			n += 1
			if t + 110 < h.len and ok(h, t, 1, 60) and ok(h, t, 1, 140) then
				table.insert(out, { a = h.a, dir = h.dir, t0 = t - 110, t1 = t + 110, side = 1, lat0 = SHOULDER, lat1 = 150, kind = "gas", t = t, index = n })
			end
		end
		if TOWN_T + 250 < h.len and ok(h, TOWN_T, -1, 60) and ok(h, TOWN_T, -1, 250) and ok(h, TOWN_T - 240, -1, 250) and ok(h, TOWN_T + 240, -1, 250) then
			table.insert(out, { a = h.a, dir = h.dir, t0 = TOWN_T - 250, t1 = TOWN_T + 250, side = -1, lat0 = SHOULDER, lat1 = 260, kind = "town", t = TOWN_T, index = hi })
		end
	end
	return out
end

function M.build(ctx)
	local map, cfg, Map = ctx.map, ctx.cfg, ctx.Map
	local rng = Random.new(cfg.Seed + 505)
	local folder = Instance.new("Folder")
	folder.Name = "FarmStops"
	folder.Parent = ctx.parent

	local count = 0
	local function mk(parent, cf, size, color, material, collide, shape)
		local p = Instance.new("Part")
		p.Anchored = true
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.Size = size
		p.CFrame = cf
		p.Color = color
		p.Material = material or Enum.Material.SmoothPlastic
		if shape then
			p.Shape = shape
		end
		if not collide then
			p.CanCollide = false
			p.CanQuery = false
			p.CanTouch = false
			p.CastShadow = false
		end
		p.Parent = parent
		count += 1
		if count % 120 == 0 then
			task.wait()
		end
		return p
	end

	local function text(p, faces, str, color, back)
		for _, face in faces do
			local g = Instance.new("SurfaceGui")
			g.Face = face
			g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
			g.PixelsPerStud = 20
			g.LightInfluence = 0.3
			g.Parent = p
			local l = Instance.new("TextLabel")
			l.Size = UDim2.fromScale(1, 1)
			l.BackgroundTransparency = back and 0 or 1
			if back then
				l.BackgroundColor3 = back
			end
			l.BorderSizePixel = 0
			l.Font = Enum.Font.Bangers
			l.TextScaled = true
			l.TextColor3 = color or col(255, 255, 255)
			l.Text = str
			l.Parent = g
		end
	end

	local SIDES = { Enum.NormalId.Left, Enum.NormalId.Right }
	local ENDS = { Enum.NormalId.Front, Enum.NormalId.Back }
	local UP = CFrame.Angles(0, 0, math.pi / 2) -- stands a cylinder upright

	for _, r in M.cleared(map, cfg, Map) do
		local origin = r.a + r.dir * r.t
		local base = CFrame.lookAt(origin, origin + r.dir) -- local +X = right of travel, -Z = along travel
		local s = r.side
		-- lat = studs out from the centre line on this pad's side, y = height of the part centre, dt = studs along travel from the pad centre
		local function at(lat, y, dt)
			return base * CFrame.new(s * lat, y, -dt)
		end
		local model = Instance.new("Model")
		local function box(lat, y, dt, sx, sy, sz, color, material, collide)
			return mk(model, at(lat, y, dt), Vector3.new(sx, sy, sz), color, material, collide)
		end
		local function cyl(lat, y, dt, height, dia, color, material, collide)
			return mk(model, at(lat, y, dt) * UP, Vector3.new(height, dia, dia), color, material, collide, Enum.PartType.Cylinder)
		end
		local function lamp(lat, dt)
			cyl(lat, 9, dt, 18, 0.8, col(70, 70, 75), Enum.Material.Metal)
			local head = box(lat, 18.3, dt, 4, 0.6, 2, col(255, 244, 200), Enum.Material.Neon)
			return head
		end

		if r.kind == "gas" then
			local name = STATIONS[(r.index - 1) % #STATIONS + 1]
			model.Name = "GasStation_" .. r.index
			-- gravel pad, lateral 34..150, 220 long
			local pad = box(92, 0.2, 0, 116, 0.4, 220, col(150, 145, 135), Enum.Material.Pebble)
			model.PrimaryPart = pad
			-- concrete apron under the canopy
			box(70, 0.45, 0, 44, 0.1, 64, col(190, 190, 185), Enum.Material.Concrete)
			-- canopy: 4 columns + flat roof 60 (along) x 40 (lateral), top at y = 18
			for _, c in { { 54, -26 }, { 54, 26 }, { 86, -26 }, { 86, 26 } } do
				box(c[1], 8.5, c[2], 1.6, 17, 1.6, col(235, 235, 235), Enum.Material.Metal)
			end
			box(70, 17.5, 0, 40, 1, 60, col(245, 245, 245))
			-- red fascia (4 strips) with the name on the long sides and ends
			local f1 = box(49.8, 17.5, 0, 0.5, 2.4, 60.6, col(200, 40, 40))
			local f2 = box(90.2, 17.5, 0, 0.5, 2.4, 60.6, col(200, 40, 40))
			local f3 = box(70, 17.5, -30.2, 40, 2.4, 0.5, col(200, 40, 40))
			local f4 = box(70, 17.5, 30.2, 40, 2.4, 0.5, col(200, 40, 40))
			text(f1, SIDES, name)
			text(f2, SIDES, name)
			text(f3, ENDS, "GAS")
			text(f4, ENDS, "GAS")
			-- canopy underside lights
			box(70, 16.9, -14, 6, 0.2, 3, col(255, 250, 220), Enum.Material.Neon)
			box(70, 16.9, 14, 6, 0.2, 3, col(255, 250, 220), Enum.Material.Neon)
			-- two pumps on an island
			box(70, 0.7, 0, 5, 0.6, 40, col(170, 170, 165), Enum.Material.Concrete)
			for i, dt in { -12, 12 } do
				box(70, 3.5, dt, 2.4, 5, 3.6, col(225, 225, 225), Enum.Material.Metal)
				local top = box(70, 6.5, dt, 2.6, 1.2, 3.8, col(200, 40, 40))
				text(top, SIDES, "PUMP " .. i)
				box(70, 4, dt, 2.5, 1.4, 2.4, col(30, 30, 35)) -- screen band
				box(70, 3.2, dt + 2, 0.5, 2.6, 0.5, col(25, 25, 25)) -- hose
				-- bollards so the pumps read as protected
				cyl(70, 1.8, dt - 5, 3, 0.9, col(240, 200, 40))
				cyl(70, 1.8, dt + 5, 3, 0.9, col(240, 200, 40))
			end
			-- shop 40 (along) x 30 (lateral) x 14, back of the pad
			local shop = box(125, 7.4, 0, 30, 14, 40, col(232, 222, 200), Enum.Material.Brick, true)
			shop.Name = "Shop"
			box(125, 14.7, 0, 32, 0.6, 42, col(90, 60, 50)) -- roof cap
			local front = 109.8 -- road-facing wall
			box(front, 4.4, 0, 0.3, 8, 5, col(60, 90, 120), Enum.Material.Glass) -- door
			box(front, 8.7, 0, 0.4, 0.5, 6, col(200, 40, 40)) -- door header
			box(front, 5.5, -11, 0.3, 5, 10, col(140, 190, 215), Enum.Material.Glass)
			box(front, 5.5, 11, 0.3, 5, 10, col(140, 190, 215), Enum.Material.Glass)
			local sign = box(front - 0.1, 11.6, 0, 0.4, 3, 36, col(200, 40, 40))
			text(sign, SIDES, name)
			local open = box(front - 0.1, 6, -11, 0.2, 1.6, 5, col(20, 20, 20))
			text(open, SIDES, "OPEN-ISH", col(90, 255, 120))
			local snack = box(front - 0.1, 6, 11, 0.2, 1.6, 7, col(20, 20, 20))
			text(snack, SIDES, "SNACKS  MAPS  CORN", col(255, 220, 80))
			-- ice freezer by the door
			local ice = box(107.5, 3.4, -19, 3.5, 6, 7, col(240, 245, 250), Enum.Material.Metal)
			text(ice, SIDES, "ICE", col(40, 110, 220))
			box(107.5, 6.6, -19, 3.7, 0.4, 7.2, col(40, 110, 220))
			-- bench, bin, air machine
			box(107.5, 1.6, 19, 2, 0.5, 8, col(120, 80, 50), Enum.Material.Wood)
			box(108.3, 2.6, 19, 0.4, 2, 8, col(120, 80, 50), Enum.Material.Wood)
			cyl(107.5, 2, 26, 3.2, 2.2, col(60, 110, 70))
			local air = box(100, 2.6, 60, 2, 4.4, 2, col(230, 200, 60), Enum.Material.Metal)
			text(air, SIDES, "FREE AIR (IT'S OUTSIDE)", col(30, 30, 30))
			-- parking stripes in front of the shop
			for k = -3, 3 do
				box(101, 0.45, k * 9 + 4.5, 12, 0.1, 0.5, col(250, 250, 250))
			end
			-- price sign pole, 34 tall, near the road but off the shoulder
			cyl(42, 17, -90, 34, 1.6, col(235, 235, 235), Enum.Material.Metal)
			local head = box(42, 30, -90, 14, 8, 1.2, col(200, 40, 40))
			text(head, ENDS, name)
			local price = box(42, 22, -90, 14, 7, 1.2, col(250, 250, 250))
			local a = PRICES[rng:NextInteger(1, #PRICES)]
			text(price, ENDS, "GAS  FREE (GRAB THE CAN)\n" .. a, col(30, 30, 30))
			box(42, 0.9, -90, 5, 1, 5, col(170, 170, 165), Enum.Material.Concrete)
			-- lamps at the pad corners and a couple of oil drums out back
			lamp(44, 95)
			lamp(140, -95)
			lamp(140, 95)
			cyl(142, 2.1, -30, 3.4, 2.4, col(60, 100, 160), Enum.Material.Metal)
			cyl(142, 2.1, -26.5, 3.4, 2.4, col(180, 70, 50), Enum.Material.Metal)
			box(140, 2.4, 40, 8, 4, 12, col(70, 110, 80), Enum.Material.Metal) -- dumpster
		else
			local name = TOWNS[(r.index - 1) % #TOWNS + 1]
			model.Name = "Town_" .. name:gsub("%s", "")
			-- pad, lateral 34..260, 500 long, with a main street loop of asphalt
			local pad = box(147, 0.2, 0, 226, 0.4, 500, col(150, 145, 135), Enum.Material.Pebble)
			model.PrimaryPart = pad
			box(90, 0.45, 0, 24, 0.1, 440, col(70, 70, 72), Enum.Material.Asphalt) -- main street
			box(56, 0.45, -208, 44, 0.1, 24, col(70, 70, 72), Enum.Material.Asphalt) -- entries toward the highway
			box(56, 0.45, 208, 44, 0.1, 24, col(70, 70, 72), Enum.Material.Asphalt)
			for k = -5, 5 do
				box(90, 0.52, k * 40, 0.6, 0.05, 12, col(240, 210, 60)) -- centre dashes
			end
			-- welcome signs at both ends, readable from the highway
			for _, dt in { -235, 235 } do
				box(46, 4, dt - 8, 1, 8, 1, col(110, 80, 50), Enum.Material.Wood)
				box(46, 4, dt + 8, 1, 8, 1, col(110, 80, 50), Enum.Material.Wood)
				local w = box(46, 9, dt, 1, 9, 22, col(40, 110, 60), Enum.Material.Wood)
				text(w, { Enum.NormalId.Left, Enum.NormalId.Right }, "WELCOME TO " .. name .. ", POP. 12")
				local w2 = box(46, 9, dt, 22, 9, 0.6, col(40, 110, 60), Enum.Material.Wood)
				text(w2, ENDS, "WELCOME TO " .. name .. ", POP. 12")
			end
			-- diner: long low box, red roof, "PIE"
			local diner = box(135, 6.4, -150, 34, 12, 80, col(238, 238, 232), Enum.Material.SmoothPlastic, true)
			diner.Name = "Diner"
			box(135, 13, -150, 37, 1.4, 84, col(200, 40, 40))
			box(135, 14.2, -150, 28, 1, 76, col(170, 30, 30))
			box(117.8, 3, -150, 0.4, 1.2, 80.4, col(200, 40, 40)) -- stripe
			for k = -3, 3 do
				if k ~= 0 then
					box(117.8, 7, -150 + k * 10, 0.3, 4, 7, col(140, 190, 215), Enum.Material.Glass)
				end
			end
			box(117.8, 4.4, -150, 0.3, 8, 5, col(60, 90, 120), Enum.Material.Glass) -- door
			local pie = box(135, 19, -150, 3, 8, 22, col(200, 40, 40))
			text(pie, SIDES, "PIE", col(255, 240, 200))
			box(135, 15.4, -158, 1, 2, 1, col(70, 70, 75), Enum.Material.Metal)
			box(135, 15.4, -142, 1, 2, 1, col(70, 70, 75), Enum.Material.Metal)
			local pieEnd = box(135, 19, -150, 22.2, 8, 2.6, col(200, 40, 40))
			text(pieEnd, ENDS, "PIE", col(255, 240, 200))
			local special = box(112, 2.4, -128, 0.6, 4, 5, col(30, 30, 30))
			text(special, SIDES, "TODAY: PIE\nTOMORROW: PIE", col(255, 255, 255))
			for k = 0, 3 do
				box(110, 0.45, -180 + k * 9, 12, 0.1, 0.5, col(250, 250, 250)) -- diner parking
			end
			-- town hall: white hall with a clock tower and spire
			local hall = box(140, 9.4, 30, 44, 18, 56, col(246, 246, 242), Enum.Material.WoodPlanks, true)
			hall.Name = "TownHall"
			box(140, 19.2, 30, 48, 1.6, 60, col(90, 95, 105)) -- roof slab
			box(140, 20.8, 30, 34, 1.6, 54, col(80, 85, 95))
			box(140, 22.2, 30, 18, 1.4, 48, col(70, 75, 85))
			box(113, 1, 30, 10, 1.6, 20, col(190, 190, 185), Enum.Material.Concrete) -- steps
			box(117.8, 5.4, 30, 0.4, 9, 7, col(120, 70, 40), Enum.Material.Wood) -- doors
			for _, dt in { 12, 48 } do
				box(117.8, 9, dt, 0.3, 8, 5, col(140, 190, 215), Enum.Material.Glass)
				box(114, 6.5, dt + (dt < 30 and 8 or -8), 1.6, 12, 1.6, col(246, 246, 242)) -- porch columns
			end
			box(113.5, 13, 30, 10, 1.2, 24, col(246, 246, 242)) -- porch roof
			local th = box(117.6, 15.6, 30, 0.4, 3, 30, col(30, 50, 90))
			text(th, SIDES, "TOWN HALL", col(255, 240, 200))
			-- tower + spire (stacked, tapering)
			box(128, 28, 30, 10, 12, 10, col(246, 246, 242), Enum.Material.WoodPlanks)
			local clock = box(122.9, 30, 30, 0.3, 5, 5, col(250, 245, 225))
			text(clock, SIDES, "12:00\n(ALWAYS)", col(30, 30, 30))
			box(128, 34.6, 30, 12, 1.2, 12, col(80, 85, 95))
			local w = 9
			for k = 0, 4 do
				box(128, 36.7 + k * 3, 30, w, 3, w, col(80, 85, 95))
				w -= 1.9
			end
			cyl(128, 53.5, 30, 6, 0.4, col(200, 200, 205), Enum.Material.Metal)
			mk(model, at(128, 56.8, 30), Vector3.new(1.4, 1.4, 1.4), col(235, 200, 70), Enum.Material.Metal, false, Enum.PartType.Ball)
			-- flag pole out front
			cyl(108, 11, 52, 22, 0.5, col(200, 200, 205), Enum.Material.Metal)
			box(108, 19.5, 55, 0.2, 4, 6, col(240, 200, 40))
			-- three grain bins: cylinder + stepped cone roof
			for i = 1, 3 do
				local dt = 105 + i * 36
				local d = 26 + ((i == 2) and 4 or 0)
				local hgt = 30 + i * 4
				local bin = cyl(215, hgt / 2 + 0.4, dt, hgt, d, col(196, 200, 204), Enum.Material.CorrugatedMetal, true)
				bin.Name = "GrainBin"
				local rd = d + 1
				for k = 0, 3 do
					cyl(215, hgt + 1.2 + k * 2, dt, 2, rd, col(170, 175, 180), Enum.Material.Metal)
					rd -= d / 4.4
				end
				cyl(215, hgt + 9.6, dt, 1.4, 2.4, col(150, 155, 160), Enum.Material.Metal)
				box(215 - d / 2 - 0.3, hgt / 2, dt, 0.5, hgt, 1.6, col(120, 125, 130), Enum.Material.Metal) -- ladder
				box(215 - d / 2 - 0.2, 4, dt + 4, 0.3, 7, 4, col(150, 155, 160), Enum.Material.Metal) -- hatch
			end
			-- auger leg tying the bins together
			box(215, 46, 177, 2, 2, 80, col(150, 155, 160), Enum.Material.Metal)
			box(236, 24, 177, 3, 48, 3, col(150, 155, 160), Enum.Material.Metal)
			-- water tank on legs
			for _, c in { { -7, -7 }, { -7, 7 }, { 7, -7 }, { 7, 7 } } do
				box(215 + c[1], 20, -30 + c[2], 1.4, 40, 1.4, col(160, 165, 170), Enum.Material.Metal)
			end
			box(215, 20, -30, 15, 0.8, 0.8, col(160, 165, 170), Enum.Material.Metal)
			box(215, 20, -30, 0.8, 0.8, 15, col(160, 165, 170), Enum.Material.Metal)
			cyl(215, 20, -30, 40, 1.6, col(160, 165, 170), Enum.Material.Metal) -- riser pipe
			local tank = cyl(215, 48, -30, 16, 26, col(210, 225, 235), Enum.Material.Metal)
			cyl(215, 57, -30, 2, 20, col(190, 205, 215), Enum.Material.Metal)
			cyl(215, 59, -30, 2, 12, col(190, 205, 215), Enum.Material.Metal)
			local band = box(215, 48, -30, 26.4, 7, 14, col(210, 225, 235))
			band.Transparency = 1
			text(band, { Enum.NormalId.Left, Enum.NormalId.Right }, name, col(30, 60, 110))
			local band2 = box(215, 48, -30, 14, 7, 26.4, col(210, 225, 235))
			band2.Transparency = 1
			text(band2, ENDS, name, col(30, 60, 110))
			tank.Name = "WaterTank"
			-- four parked tractors along main street (anchored, collide)
			local tcols = { col(60, 140, 60), col(200, 50, 40), col(50, 100, 180), col(230, 180, 40) }
			for i = 1, 4 do
				local dt = -70 + i * 22 + rng:NextNumber(-3, 3)
				local lat = 108 + rng:NextNumber(-1.5, 1.5)
				local yaw = CFrame.Angles(0, math.rad(rng:NextNumber(-12, 12)), 0)
				local tcf = at(lat, 0, dt) * yaw
				local function tp(x, y, z, sx, sy, sz, color, collide, shape)
					local p = mk(model, tcf * CFrame.new(x, y, z), Vector3.new(sx, sy, sz), color, Enum.Material.Metal, collide, shape)
					return p
				end
				local body = tp(0, 4, -3, 4, 3, 9, tcols[i], true)
				body.Name = "Tractor"
				tp(0, 6.5, 3.5, 5, 6, 5, tcols[i], true) -- cab
				tp(0, 7.4, 3.5, 5.2, 3, 4, col(150, 200, 225), false) -- glass band
				tp(0, 9.8, 3.5, 5.8, 0.5, 5.8, col(40, 40, 40), false) -- cab roof
				tp(-3.3, 3.5, 3.5, 1.8, 7, 7, col(25, 25, 25), true, Enum.PartType.Cylinder)
				tp(3.3, 3.5, 3.5, 1.8, 7, 7, col(25, 25, 25), true, Enum.PartType.Cylinder)
				tp(-2.8, 2, -6, 1.2, 4, 4, col(25, 25, 25), false, Enum.PartType.Cylinder)
				tp(2.8, 2, -6, 1.2, 4, 4, col(25, 25, 25), false, Enum.PartType.Cylinder)
				tp(1.2, 7.5, -5, 0.5, 4, 0.5, col(40, 40, 40), false) -- exhaust
			end
			-- small touches: lamps, benches, mailbox row, hay stack, fence along the back
			for _, dt in { -200, -100, 0, 100, 200 } do
				lamp(76, dt)
			end
			box(106, 1.6, 0, 2, 0.5, 8, col(120, 80, 50), Enum.Material.Wood)
			box(106, 1.6, -110, 2, 0.5, 8, col(120, 80, 50), Enum.Material.Wood)
			for k = 0, 11 do
				box(104, 2, 80 + k * 1.6, 1, 0.9, 1.2, col(60, 90, 150), Enum.Material.Metal) -- 12 mailboxes for pop. 12
			end
			box(104, 0.9, 88.8, 0.6, 1.4, 19, col(110, 80, 50), Enum.Material.Wood)
			local notice = box(104, 4.4, 70, 0.5, 5, 8, col(110, 80, 50), Enum.Material.Wood)
			text(notice, SIDES, "LOST: ONE COW\nFOUND: ONE COW\n(UNRELATED)", col(250, 240, 210))
			for k = 0, 12 do
				box(256, 2, -240 + k * 40, 0.8, 4, 0.8, col(110, 80, 50), Enum.Material.Wood)
			end
			box(256, 3.2, 0, 0.4, 0.5, 480, col(110, 80, 50), Enum.Material.Wood)
			box(256, 1.8, 0, 0.4, 0.5, 480, col(110, 80, 50), Enum.Material.Wood)
		end
		model.Parent = folder
	end
	return folder
end

return M
