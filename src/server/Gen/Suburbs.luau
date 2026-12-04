-- Suburbs: ten loop-street neighbourhoods around downtown. Five home archetypes, yard clutter, funny monument signs.
-- Deterministic (Random.new(cfg.Seed + 303)). Everything is decorative except home bodies.
local S = {}

local PART_BUDGET = 2600
local HOODS = 10
local MARGIN = 60

local NAMES = {
	"PRAIRIE VIEW ESTATES (NO PRAIRIE)",
	"CORNWOOD CROSSING",
	"THE PRESERVE AT PARKING LOT",
	"TASSEL RIDGE (NO RIDGE)",
	"HUSK HOLLOW HOMES",
	"WHISPERING SILO WOODS",
	"DEER RUN (DEER HAVE LEFT)",
	"COBBLE CREEK (CREEK SOLD SEPARATELY)",
	"THE VILLAS AT EXIT 12",
	"KERNEL COMMONS: HOMES FROM THE LOW 3 EARS",
}
local TAGS = {
	"A CORN-ADJACENT COMMUNITY",
	"NEW HOMES - SAME CORN",
	"NO SOLICITING. YES CASSEROLES.",
	"HOME OF THE 4-WAY STOP WAVE",
	"SLOW DOWN, DALE",
}

local function rgb(r, g, b)
	return Color3.fromRGB(r, g, b)
end
local SIDING = {
	rgb(226, 220, 204), rgb(196, 178, 148), rgb(160, 178, 190), rgb(148, 166, 140),
	rgb(214, 196, 120), rgb(178, 138, 120), rgb(120, 134, 150), rgb(236, 236, 232),
}
local ROOFS = { rgb(72, 66, 62), rgb(98, 70, 54), rgb(58, 70, 80), rgb(110, 104, 96) }
local BRICK = { rgb(140, 72, 56), rgb(164, 110, 78), rgb(186, 160, 120) }
local C = {
	asphalt = rgb(52, 52, 56), drive = rgb(168, 166, 160), glass = rgb(160, 208, 236), door = rgb(110, 52, 40),
	white = rgb(240, 240, 236), stone = rgb(170, 166, 156), trunk = rgb(96, 70, 46), leaf = rgb(62, 128, 58),
	leaf2 = rgb(92, 150, 60), pool = rgb(70, 170, 220), poolWall = rgb(214, 222, 228), black = rgb(28, 28, 30),
	pink = rgb(255, 120, 170), fence = rgb(232, 228, 214), plaque = rgb(30, 62, 44), cream = rgb(244, 232, 190),
	pond = rgb(74, 128, 150), wood = rgb(150, 112, 74),
}
local M = Enum.Material

function S.build(ctx)
	local cfg, map = ctx.cfg, ctx.map
	local rng = Random.new(cfg.Seed + 303)
	local folder = Instance.new("Folder")
	folder.Name = "Suburbs"
	folder.Parent = ctx.parent

	local count = 0
	local function P(parent, size, cf, color, mat, collide, class, shape)
		local p = Instance.new(class or "Part")
		p.Anchored = true
		p.Size = size
		p.CFrame = cf
		p.Color = color
		p.Material = mat or M.SmoothPlastic
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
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
	local function box(parent, cf, sx, sy, sz, x, y, z, color, mat, collide)
		return P(parent, Vector3.new(sx, sy, sz), cf * CFrame.new(x, y, z), color, mat, collide)
	end
	-- upright cylinder (Roblox cylinders lie along X)
	local function cyl(parent, cf, dia, h, x, y, z, color, mat)
		return P(parent, Vector3.new(h, dia, dia), cf * CFrame.new(x, y, z) * CFrame.Angles(0, 0, math.pi / 2), color, mat, false, "Part", Enum.PartType.Cylinder)
	end
	local function ball(parent, cf, dia, x, y, z, color, mat)
		return P(parent, Vector3.new(dia, dia, dia), cf * CFrame.new(x, y, z), color, mat, false, "Part", Enum.PartType.Ball)
	end
	-- gable roof from two wedges (the tall edge of a WedgePart is its +Z side)
	local function roof(parent, cf, w, d, h, baseY, alongX, color, cx)
		cx = cx or 0
		local y = baseY + h / 2
		if alongX then
			P(parent, Vector3.new(w, h, d / 2), cf * CFrame.new(cx, y, -d / 4), color, M.Slate, false, "WedgePart")
			P(parent, Vector3.new(w, h, d / 2), cf * CFrame.new(cx, y, d / 4) * CFrame.Angles(0, math.pi, 0), color, M.Slate, false, "WedgePart")
		else
			P(parent, Vector3.new(d, h, w / 2), cf * CFrame.new(cx - w / 4, y, 0) * CFrame.Angles(0, math.pi / 2, 0), color, M.Slate, false, "WedgePart")
			P(parent, Vector3.new(d, h, w / 2), cf * CFrame.new(cx + w / 4, y, 0) * CFrame.Angles(0, -math.pi / 2, 0), color, M.Slate, false, "WedgePart")
		end
	end
	local function tree(parent, cf, x, z, big)
		local h = big and rng:NextNumber(10, 14) or rng:NextNumber(6, 9)
		local dia = big and rng:NextNumber(13, 18) or rng:NextNumber(8, 11)
		cyl(parent, cf, 1.6, h, x, h / 2, z, C.trunk, M.Wood)
		ball(parent, cf, dia, x, h + dia * 0.32, z, rng:NextNumber() < 0.5 and C.leaf or C.leaf2, M.Grass)
	end

	-- one home. cf: ground point at the home centre, local -Z faces the street. edge = distance from centre to the street edge.
	local function home(parent, cf, kind, edge)
		local s = rng:NextNumber() < 0.5 and 1 or -1 -- garage / driveway side
		local side = SIDING[rng:NextInteger(1, #SIDING)]
		local rc = ROOFS[rng:NextInteger(1, #ROOFS)]
		local w, d, driveX, doorX = 30, 28, 0, 0
		local garage = false
		local function win(x, y, zf, ww, hh)
			box(parent, cf, ww or 4, hh or 4, 0.2, x, y, zf - 0.12, C.glass, M.Glass)
		end
		local function door(x, zf, col)
			box(parent, cf, 3.6, 7, 0.3, x, 3.6, zf - 0.16, col or C.door, M.Wood)
		end

		if kind == 1 then -- ranch: wide and low
			w, d = rng:NextInteger(40, 46), 26
			garage = rng:NextNumber() < 0.6
			if garage then
				cf = cf * CFrame.new(-s * 6, 0, 0)
			end
			box(parent, cf, w, 10, d, 0, 5, 0, side, M.SmoothPlastic, true)
			roof(parent, cf, w + 3, d + 3, 6, 10, true, rc)
			doorX = -s * 3
			door(doorX, -d / 2)
			win(-s * 13, 5.5, -d / 2, 7, 4)
			win(s * 7, 5.5, -d / 2, 5, 4)
			win(s * 15, 5.5, -d / 2, 5, 4)
		elseif kind == 2 then -- two-storey gable
			w, d = 30, 28
			garage = rng:NextNumber() < 0.7
			if garage then
				cf = cf * CFrame.new(-s * 6, 0, 0)
			end
			box(parent, cf, w, 20, d, 0, 10, 0, side, M.SmoothPlastic, true)
			roof(parent, cf, w + 2, d + 3, 9, 20, false, rc)
			doorX = -s * 6
			door(doorX, -d / 2, C.white)
			win(s * 6, 5.5, -d / 2, 6, 4.5)
			win(-8, 15, -d / 2)
			win(0, 15, -d / 2)
			win(8, 15, -d / 2)
		elseif kind == 3 then -- split-level: low wing + tall wing with the garage door under it
			w, d = 42, 28
			box(parent, cf, 22, 10, d, -s * 10, 5, 0, side, M.SmoothPlastic, true)
			box(parent, cf, 20, 17, d - 2, s * 11, 8.5, 0, side, M.SmoothPlastic, true)
			roof(parent, cf, 24, d + 2, 5, 10, true, rc, -s * 10)
			roof(parent, cf, 22, d, 6, 17, true, rc, s * 11)
			doorX = -s * 3
			door(doorX, -d / 2)
			win(-s * 13, 5.5, -d / 2, 7, 4)
			win(s * 8, 13, -(d - 2) / 2)
			win(s * 14, 13, -(d - 2) / 2)
			box(parent, cf, 12, 7, 0.3, s * 11, 3.5, -(d - 2) / 2 - 0.16, C.white, M.SmoothPlastic)
			driveX = s * 11
		elseif kind == 4 then -- bungalow with a front porch
			w, d = 28, 30
			garage = rng:NextNumber() < 0.4
			if garage then
				cf = cf * CFrame.new(-s * 6, 0, 0)
			end
			box(parent, cf, w, 11, d, 0, 5.5, 0, side, M.SmoothPlastic, true)
			roof(parent, cf, w + 4, d + 2, 9, 11, false, rc)
			box(parent, cf, w, 1, 7, 0, 0.5, -d / 2 - 3.5, C.wood, M.WoodPlanks)
			box(parent, cf, w + 2, 0.6, 8, 0, 9.3, -d / 2 - 4, rc, M.Slate)
			box(parent, cf, 0.8, 8, 0.8, -w / 2 + 1, 5, -d / 2 - 6.5, C.white)
			box(parent, cf, 0.8, 8, 0.8, w / 2 - 1, 5, -d / 2 - 6.5, C.white)
			door(0, -d / 2)
			win(-8, 6, -d / 2, 5, 4)
			win(8, 6, -d / 2, 5, 4)
		else -- brick two-flat (the Chicago one)
			w, d = 24, 36
			local br = BRICK[rng:NextInteger(1, #BRICK)]
			box(parent, cf, w, 24, d, 0, 12, 0, br, M.Brick, true)
			box(parent, cf, w + 1, 1, d + 1, 0, 24.5, 0, C.black, M.Slate)
			box(parent, cf, w + 1.5, 1.6, 1.2, 0, 23, -d / 2 - 0.3, C.stone, M.Concrete)
			box(parent, cf, 8, 2, 5, -s * 6, 1, -d / 2 - 2.5, C.stone, M.Concrete)
			doorX = -s * 6
			box(parent, cf, 3.6, 7, 0.3, doorX, 5.5, -d / 2 - 0.16, C.door, M.Wood)
			win(s * 5, 6.5, -d / 2, 7, 5)
			win(s * 5, 17, -d / 2, 7, 5)
			win(-s * 6, 17, -d / 2, 4, 5)
			driveX = s * (w / 2 + 7)
		end

		if garage then
			local gx = s * (w / 2 + 7)
			box(parent, cf, 14, 9, 20, gx, 4.5, -d / 2 + 12, side, M.SmoothPlastic, true)
			box(parent, cf, 11, 7, 0.3, gx, 3.5, -d / 2 + 1.84, C.white, M.SmoothPlastic)
			box(parent, cf, 15, 0.8, 21, gx, 9.4, -d / 2 + 12, rc, M.Slate)
			driveX = gx
		elseif driveX == 0 then
			driveX = s * (w / 2 + 7)
		end
		-- driveway from the street edge to the home, and a front walk
		local len = edge - d / 2 + 2
		box(parent, cf, 12, 0.12, len, driveX, 0.08, -edge + len / 2, C.drive, M.Concrete)
		if math.abs(doorX - driveX) > 9 then
			local wl = math.abs(doorX - driveX) - 6
			box(parent, cf, wl, 0.1, 3, (doorX + driveX) / 2 - (driveX > doorX and 3 or -3), 0.07, -d / 2 - 3, C.drive, M.Concrete)
		end
		if rng:NextNumber() < 0.3 and kind ~= 5 then
			box(parent, cf, 3, 7, 3, -s * (w / 2 - 5), (kind == 2 and 24 or 13), 3, BRICK[1], M.Brick)
		end

		-- yard details at about one home in three (sometimes two things)
		if rng:NextNumber() < 0.36 then
			for _ = 1, (rng:NextNumber() < 0.3 and 2 or 1) do
				local pick = rng:NextInteger(1, 6)
				local back = d / 2 + rng:NextNumber(7, 11)
				if pick == 1 then -- mailbox at the kerb
					local mx = driveX - s * 8
					box(parent, cf, 0.5, 3.6, 0.5, mx, 1.8, -edge + 2, C.wood, M.Wood)
					box(parent, cf, 1.2, 1.2, 2.2, mx, 4, -edge + 2, C.black, M.Metal)
				elseif pick == 2 then
					tree(parent, cf, -s * rng:NextNumber(9, 15), -(d / 2 + rng:NextNumber(7, 10)), false)
				elseif pick == 3 then -- a bit of fence along the back
					box(parent, cf, rng:NextInteger(18, 30), 4, 0.5, rng:NextNumber(-6, 6), 2, back + 3, C.fence, M.WoodPlanks)
				elseif pick == 4 then -- above-ground pool
					local px = rng:NextNumber(-6, 6)
					cyl(parent, cf, 14, 3.4, px, 1.7, back, C.poolWall, M.Metal)
					cyl(parent, cf, 13, 0.3, px, 3.4, back, C.pool, M.Glass)
				elseif pick == 5 then -- kettle grill
					local gx = rng:NextNumber(-8, 8)
					box(parent, cf, 0.4, 2.4, 0.4, gx, 1.2, back - 3, C.black, M.Metal)
					ball(parent, cf, 2.6, gx, 3.2, back - 3, C.black, M.Metal)
				else -- pink lawn flamingo
					local fx, fz = -s * rng:NextNumber(4, 12), -(d / 2 + rng:NextNumber(4, 7))
					box(parent, cf, 0.15, 2, 0.15, fx, 1, fz, C.black, M.Metal)
					box(parent, cf, 0.9, 0.9, 1.7, fx, 2.3, fz, C.pink)
					box(parent, cf, 0.3, 1.6, 0.3, fx, 3.2, fz - 0.9, C.pink)
				end
			end
		end
	end

	local function sign(parent, cf, e, hw, name, tag)
		local at = cf * CFrame.new(e * (hw - 14), 0, 24) * CFrame.Angles(0, math.pi / 2, 0)
		box(parent, at, 24, 2.4, 5, 0, 1.2, 0, C.stone, M.Slate)
		box(parent, at, 3, 9, 3, -11, 4.5, 0, C.stone, M.Slate)
		box(parent, at, 3, 9, 3, 11, 4.5, 0, C.stone, M.Slate)
		local panel = box(parent, at, 19, 6, 1.4, 0, 5.4, 0, C.plaque, M.SmoothPlastic)
		panel.Name = "SignPanel"
		for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
			local sg = Instance.new("SurfaceGui")
			sg.Face = face
			sg.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
			sg.CanvasSize = Vector2.new(760, 240)
			sg.LightInfluence = 0.4
			local t = Instance.new("TextLabel")
			t.BackgroundTransparency = 1
			t.Size = UDim2.fromScale(0.94, 0.66)
			t.Position = UDim2.fromScale(0.03, 0.04)
			t.Font = Enum.Font.Bangers
			t.TextScaled = true
			t.TextColor3 = C.cream
			t.Text = name
			t.Parent = sg
			local u = Instance.new("TextLabel")
			u.BackgroundTransparency = 1
			u.Size = UDim2.fromScale(0.9, 0.22)
			u.Position = UDim2.fromScale(0.05, 0.74)
			u.Font = Enum.Font.GothamBold
			u.TextScaled = true
			u.TextColor3 = C.white
			u.Text = tag
			u.Parent = sg
			sg.Parent = panel
		end
	end

	-- ---------- placement ----------
	local SH = cfg.SuburbHalf or 4000
	local DT = 900 + MARGIN
	local placed = {}

	local function fits(cf, hw, hd)
		local c = cf.Position
		local R = math.sqrt(hw * hw + hd * hd)
		-- stay in the suburb square, west of x = 1200, out of downtown
		for i = 0, 16 do
			local fx = -hw + 2 * hw * i / 16
			local fz = -hd + 2 * hd * i / 16
			for _, lp in { Vector3.new(fx, 0, -hd), Vector3.new(fx, 0, hd), Vector3.new(-hw, 0, fz), Vector3.new(hw, 0, fz) } do
				local p = cf:PointToWorldSpace(lp)
				if math.abs(p.X) > SH or math.abs(p.Z) > SH or p.X > 1200 then
					return false
				end
				if math.abs(p.X) < DT and math.abs(p.Z) < DT then
					return false
				end
			end
		end
		if math.abs(c.X) < DT and math.abs(c.Z) < DT then
			return false
		end
		for _, o in placed do
			if (o.c - c).Magnitude < o.R + R + MARGIN then
				return false
			end
		end
		for _, r in map.rounds do
			local l = cf:PointToObjectSpace(r.c)
			local dx, dz = math.max(math.abs(l.X) - hw, 0), math.max(math.abs(l.Z) - hd, 0)
			if math.sqrt(dx * dx + dz * dz) < r.r + MARGIN then
				return false
			end
		end
		for _, s in map.segs do
			local m = MARGIN + s.half
			local tc = math.clamp((c - s.a):Dot(s.dir), 0, s.len)
			local near = s.a + s.dir * tc
			if (Vector3.new(near.X, 0, near.Z) - Vector3.new(c.X, 0, c.Z)).Magnitude < R + m then
				local t0, t1 = math.max(0, tc - R - m), math.min(s.len, tc + R + m)
				local t = t0
				while true do
					local l = cf:PointToObjectSpace(s.a + s.dir * t)
					if math.abs(l.X) < hw + m and math.abs(l.Z) < hd + m then
						return false
					end
					if t >= t1 then
						break
					end
					t = math.min(t + 20, t1)
				end
			end
		end
		return true
	end

	local tries = 0
	while #placed < HOODS and tries < 6000 do
		tries += 1
		if tries % 400 == 0 then
			task.wait()
		end
		local hw, hd = rng:NextNumber(320, 370), rng:NextNumber(235, 265)
		local span = (tries % 2 == 0) and 2500 or (SH - 250)
		local x, z = rng:NextNumber(-span, math.min(span, 1200)), rng:NextNumber(-span, span)
		local rot = (rng:NextNumber() < 0.5 and 0 or math.pi / 2) + (rng:NextNumber() < 0.5 and rng:NextNumber(-0.3, 0.3) or 0)
		local cf = CFrame.new(x, 0, z) * CFrame.Angles(0, rot, 0)
		if fits(cf, hw, hd) then
			table.insert(placed, { cf = cf, c = cf.Position, hw = hw, hd = hd, R = math.sqrt(hw * hw + hd * hd) })
		end
	end

	-- ---------- build ----------
	for i, hood in placed do
		local cf, hw, hd = hood.cf, hood.hw, hood.hd
		local model = Instance.new("Model")
		model.Name = "Suburb_" .. i
		local name = NAMES[(i - 1) % #NAMES + 1]
		model:SetAttribute("Subdivision", name)
		model.Parent = folder

		local lx, lz = hw - 75, hd - 75
		-- entrance on the short side nearer downtown
		local e = (cf:PointToWorldSpace(Vector3.new(hw, 0, 0)).Magnitude < cf:PointToWorldSpace(Vector3.new(-hw, 0, 0)).Magnitude) and 1 or -1

		-- loop street: 4 straight parts, plus a stub out to the entrance
		local function street(sx, sz, x, z)
			local p = box(model, cf, sx, 0.1, sz, x, 0.07, z, C.asphalt, M.Asphalt)
			p.Name = "Street"
		end
		street(2 * lx + 20, 20, 0, -lz)
		street(2 * lx + 20, 20, 0, lz)
		street(20, 2 * lz - 20, -lx, 0)
		street(20, 2 * lz - 20, lx, 0)
		street(hw - lx - 10, 20, e * (lx + 10 + (hw - lx - 10) / 2), 0)
		sign(model, cf, e, hw, name, TAGS[rng:NextInteger(1, #TAGS)])

		-- lots: {street point x, z, away-from-street x, z}
		local slots = {}
		for _, sg in { -1, 1 } do
			local spanO, spanI = 2 * lx - 70, 2 * lx - 150
			local nO, nI = spanO // 76 + 1, spanI // 76 + 1
			for k = 0, nO - 1 do
				table.insert(slots, { -spanO / 2 + spanO * k / (nO - 1), sg * lz, 0, sg })
			end
			for k = 0, nI - 1 do
				table.insert(slots, { -spanI / 2 + spanI * k / (nI - 1), sg * lz, 0, -sg })
			end
			for _, zz in { -(lz - 75), 0, lz - 75 } do
				if not (sg == e and zz == 0) then
					table.insert(slots, { sg * lx, zz, sg, 0 })
				end
			end
		end
		for k = #slots, 2, -1 do
			local j = rng:NextInteger(1, k)
			slots[k], slots[j] = slots[j], slots[k]
		end
		local want = math.min(rng:NextInteger(14, 20), #slots)
		local lastKind = 0
		for k = 1, want do
			if count > PART_BUDGET - 40 then
				break
			end
			local sl = slots[k]
			local along = rng:NextNumber(-5, 5)
			local dist = 39 + rng:NextNumber(0, 8) -- centre to street centreline; the jitter breaks the build line
			local ax, az = sl[3], sl[4]
			local px = sl[1] + ax * dist + (az ~= 0 and along or 0)
			local pz = sl[2] + az * dist + (ax ~= 0 and along or 0)
			local hcf = cf * CFrame.new(px, 0, pz) * CFrame.Angles(0, math.atan2(ax, az), 0)
			local kind = rng:NextInteger(1, 5)
			if kind == lastKind then
				kind = kind % 5 + 1
			end
			lastKind = kind
			home(model, hcf, kind, dist - 10)
		end

		-- the middle: a retention pond and a few big trees
		if count < PART_BUDGET - 20 then
			local pond = cyl(model, cf, rng:NextNumber(50, 80), 0.16, rng:NextNumber(-40, 40), 0.08, 0, C.pond, M.Glass)
			pond.Name = "RetentionPond"
			for _ = 1, rng:NextInteger(3, 5) do
				local tx = rng:NextNumber(-(lx - 70), lx - 70)
				tree(model, cf, tx, (rng:NextNumber() < 0.5 and -1 or 1) * rng:NextNumber(44, 60), true)
			end
		end
	end

	folder:SetAttribute("Neighborhoods", #placed)
	folder:SetAttribute("Parts", count)
	return folder
end

return S
