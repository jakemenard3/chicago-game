-- Escape the City: minimap + full map. PLACEHOLDER first version for Jake's eyes (frames only, no images).
-- Client only. North is up (-Z), east is right (+X). Drawn once from MapRules; one RenderStepped moves it.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")

local M = {}

local INK = Color3.fromRGB(20, 22, 15)
local GOLD = Color3.fromRGB(244, 196, 48)
local PAPER = Color3.fromRGB(246, 241, 223)
local CORN = Color3.fromRGB(186, 168, 96)
local SUBURB = Color3.fromRGB(96, 150, 80)
local DOWNTOWN = Color3.fromRGB(120, 120, 120)
local LAKE = Color3.fromRGB(60, 120, 190)
local HAZARD = Color3.fromRGB(120, 25, 25)
local PURPLE = Color3.fromRGB(150, 90, 200)
local STREET = Color3.fromRGB(205, 205, 205)
local PIER = Color3.fromRGB(140, 95, 55)
local GAS = Color3.fromRGB(224, 50, 43)
local STORM = Color3.fromRGB(150, 150, 155)
local JOB = Color3.fromRGB(70, 220, 90)

local MINI, WINDOW = 150, 1600 -- px, studs
local FULL_BASE = 600 -- px the full map is drawn at before its UIScale

local function frame(props, parent)
	local f = Instance.new("Frame")
	f.BorderSizePixel = 0
	for k, v in props do
		f[k] = v
	end
	f.Parent = parent
	return f
end
local function round(f, radius)
	local c = Instance.new("UICorner")
	c.CornerRadius = radius or UDim.new(1, 0)
	c.Parent = f
	return f
end
local function text(props, parent)
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency, t.Font, t.TextColor3, t.TextSize, t.BorderSizePixel = 1, Enum.Font.Bangers, PAPER, 11, 0
	for k, v in props do
		t[k] = v
	end
	t.Parent = parent
	return t
end
local function dot(color, size, z, parent)
	return round(frame({ Size = UDim2.fromOffset(size, size), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = color, ZIndex = z }, parent))
end

function M.start(map, cfg, _Map)
	local player = Players.LocalPlayer
	local minX, maxX = -(cfg.Edge + cfg.EdgeBand), cfg.LakeX + 1200
	local minZ, maxZ = -(cfg.Edge + cfg.EdgeBand), cfg.Edge + cfg.EdgeBand
	local W, H = maxX - minX, maxZ - minZ

	-- draws the whole world once into a Frame at `s` pixels per stud
	local function drawWorld(parent, s, minThick, labels)
		local function px(p)
			return (p.X - minX) * s, (p.Z - minZ) * s
		end
		local world = frame({ Name = "World", Size = UDim2.fromOffset(W * s, H * s), BackgroundColor3 = CORN }, parent)
		local function rect(x0, z0, x1, z1, color, z)
			return frame({ Position = UDim2.fromOffset((x0 - minX) * s, (z0 - minZ) * s), Size = UDim2.fromOffset((x1 - x0) * s, (z1 - z0) * s), BackgroundColor3 = color, ZIndex = z }, world)
		end
		rect(minX, minZ, -cfg.Edge, maxZ, HAZARD, 1) -- west
		rect(minX, minZ, maxX, -cfg.Edge, HAZARD, 1) -- north
		rect(minX, cfg.Edge, maxX, maxZ, HAZARD, 1) -- south
		rect(-cfg.SuburbHalf, -cfg.SuburbHalf, cfg.SuburbHalf, cfg.SuburbHalf, SUBURB, 2)
		rect(-cfg.CoreHalf, -cfg.CoreHalf, cfg.CoreHalf, cfg.CoreHalf, DOWNTOWN, 3)
		rect(cfg.LakeX, minZ, maxX, maxZ, LAKE, 4)
		local named = {}
		for _, sg in map.segs do
			local color, z = STREET, 5
			if sg.toll or sg.kind == "ring" then
				color, z = PURPLE, 7
			elseif sg.kind == "highway" then
				color, z = Color3.new(1, 1, 1), 8
			elseif sg.kind == "pier" then
				color, z = PIER, 6
			end
			local mx, mz = px((sg.a + sg.b) / 2)
			local thick = math.max(z >= 7 and minThick or 2, sg.half * 2 * s)
			frame({
				Position = UDim2.fromOffset(mx, mz),
				AnchorPoint = Vector2.new(0.5, 0.5),
				Size = UDim2.fromOffset(sg.len * s + thick * 0.5, thick),
				Rotation = math.deg(math.atan2(sg.dir.Z, sg.dir.X)),
				BackgroundColor3 = color,
				ZIndex = z,
			}, world)
			if labels and not named[sg.name] and (sg.kind == "highway" or sg.kind == "ring") then
				named[sg.name] = true
				local p = (sg.a + sg.b) / 2
				if sg.kind == "highway" then -- label out in the corn, not on top of downtown
					local p1, p2 = sg.a:Lerp(sg.b, 0.25), sg.a:Lerp(sg.b, 0.75)
					p = (p1.Magnitude > p2.Magnitude) and p1 or p2
				end
				local lx, lz = px(p)
				table.insert(labels, text({
					Text = sg.name,
					Position = UDim2.fromOffset(lx, lz - 4),
					AnchorPoint = Vector2.new(0.5, 1),
					Size = UDim2.fromOffset(0, 0),
					AutomaticSize = Enum.AutomaticSize.XY,
					TextStrokeTransparency = 0,
					TextStrokeColor3 = INK,
					TextColor3 = sg.kind == "ring" and Color3.fromRGB(215, 180, 245) or PAPER,
					ZIndex = 14,
				}, world))
			end
		end
		for _, r in map.rounds do
			local cx, cz = px(r.c)
			local d = dot(r.plaza and GOLD or Color3.new(1, 1, 1), math.max(6, r.r * 2 * s), 9, world)
			d.Position = UDim2.fromOffset(cx, cz)
			if not r.plaza and r.c.Magnitude > 1 then
				local gx, gz = px(r.c + r.c.Unit * (r.r - 14))
				dot(GAS, 5, 11, world).Position = UDim2.fromOffset(gx, gz)
			end
		end
		for _, t in map.tolls do
			local tx, tz = px(t.pos)
			text({
				Text = "T",
				Position = UDim2.fromOffset(tx, tz),
				AnchorPoint = Vector2.new(0.5, 0.5),
				Size = UDim2.fromOffset(12, 12),
				BackgroundTransparency = 0,
				BackgroundColor3 = PURPLE,
				ZIndex = 10,
			}, world)
		end
		return world
	end

	local gui = Instance.new("ScreenGui")
	gui.Name, gui.ResetOnSpawn, gui.IgnoreGuiInset, gui.DisplayOrder = "EtcMap", false, false, 2
	gui.Parent = player:WaitForChild("PlayerGui")

	-- ---------- minimap ----------
	local sMini = MINI / WINDOW
	-- CanvasGroup, not Frame: a plain ClipsDescendants frame does not clip rotated children (the roads)
	local mini = Instance.new("CanvasGroup")
	mini.Name, mini.Size, mini.AnchorPoint = "Mini", UDim2.fromOffset(MINI, MINI), Vector2.new(0, 1)
	mini.Position = UDim2.new(0, 12, 1, -150)
	mini.BackgroundColor3, mini.BackgroundTransparency, mini.BorderSizePixel, mini.ClipsDescendants = INK, 0.25, 0, true
	round(mini, UDim.new(0, 12))
	mini.Parent = gui
	local miniScale = Instance.new("UIScale")
	miniScale.Parent = mini
	local miniWorld = drawWorld(mini, sMini, 3, nil)
	local miniStorms = frame({ Name = "Storms", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 12 }, miniWorld)
	local jobDot = dot(JOB, 10, 20, mini)
	jobDot.Visible = false
	local stroke = Instance.new("UIStroke")
	stroke.Color, stroke.Thickness, stroke.Parent = INK, 2, jobDot
	-- player arrow: a chevron built from two bars, rotated as one
	local arrow = frame({ Name = "You", Size = UDim2.fromOffset(16, 16), Position = UDim2.fromOffset(MINI / 2, MINI / 2), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, ZIndex = 21 }, mini)
	for _, side in { -1, 1 } do
		local bar = frame({ Size = UDim2.fromOffset(5, 16), Position = UDim2.fromOffset(8 + side * 3.5, 8), AnchorPoint = Vector2.new(0.5, 0.5), Rotation = side * 24, BackgroundColor3 = GOLD, ZIndex = 21 }, arrow)
		local st = Instance.new("UIStroke")
		st.Color, st.Thickness, st.Parent = INK, 1, bar
	end
	text({ Text = "N", Position = UDim2.new(0.5, 0, 0, 2), AnchorPoint = Vector2.new(0.5, 0), Size = UDim2.fromOffset(14, 12), TextStrokeTransparency = 0, ZIndex = 22 }, mini)
	local tap = Instance.new("TextButton")
	tap.Name, tap.Text, tap.BackgroundTransparency, tap.Size, tap.ZIndex = "Tap", "", 1, UDim2.fromScale(1, 1), 30
	tap.Parent = mini

	-- ---------- full map ----------
	local sFull = FULL_BASE / H
	local full = Instance.new("TextButton")
	full.Name, full.Text, full.AutoButtonColor, full.Visible = "Full", "", false, false
	full.Size, full.Position, full.AnchorPoint = UDim2.fromOffset(FULL_BASE, FULL_BASE), UDim2.fromScale(0.5, 0.5), Vector2.new(0.5, 0.5)
	full.BackgroundColor3, full.BackgroundTransparency, full.BorderSizePixel, full.ZIndex = INK, 0.1, 0, 40
	round(full, UDim.new(0, 12))
	full.Parent = gui
	local fullScale = Instance.new("UIScale")
	fullScale.Parent = full
	local labels = {}
	local fullWorld = drawWorld(full, sFull, 3, labels)
	fullWorld.Position, fullWorld.AnchorPoint, fullWorld.ZIndex = UDim2.fromScale(0.5, 0.5), Vector2.new(0.5, 0.5), 41
	local fullStorms = frame({ Name = "Storms", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 12 }, fullWorld)
	local fullJob = dot(JOB, 10, 15, fullWorld)
	fullJob.Visible = false
	local you = dot(GOLD, 10, 16, fullWorld)
	local ys = Instance.new("UIStroke")
	ys.Color, ys.Thickness, ys.Parent = INK, 2, you
	local youL = text({ Text = "YOU", Position = UDim2.new(0.5, 0, 1, 2), AnchorPoint = Vector2.new(0.5, 0), Size = UDim2.fromOffset(0, 0), AutomaticSize = Enum.AutomaticSize.XY, TextColor3 = GOLD, TextStrokeTransparency = 0, TextStrokeColor3 = INK, ZIndex = 16 }, you)
	table.insert(labels, youL)
	local hint = text({ Text = "TAP TO CLOSE", Position = UDim2.new(0.5, 0, 1, -4), AnchorPoint = Vector2.new(0.5, 1), Size = UDim2.fromOffset(0, 0), AutomaticSize = Enum.AutomaticSize.XY, TextStrokeTransparency = 0, ZIndex = 45 }, full)
	table.insert(labels, hint)
	local title = text({ Text = "MAP", Position = UDim2.new(0, 10, 0, 6), Size = UDim2.fromOffset(0, 0), AutomaticSize = Enum.AutomaticSize.XY, TextColor3 = GOLD, TextStrokeTransparency = 0, ZIndex = 45 }, full)
	table.insert(labels, title)

	local function fit()
		local cam = workspace.CurrentCamera
		if not cam then
			return
		end
		local vp = cam.ViewportSize
		miniScale.Scale = math.clamp(vp.X / 460, 0.6, 1.3)
		local sc = math.max(0.1, 0.9 * math.min(vp.X, vp.Y) / FULL_BASE)
		fullScale.Scale = sc
		local ts = math.max(11, math.ceil(13 / sc)) -- keeps on-screen text at 11 px or more
		for _, l in labels do
			l.TextSize = ts
		end
	end
	fit()
	if workspace.CurrentCamera then
		workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
	end

	local function toggle()
		full.Visible = not full.Visible
	end
	tap.Activated:Connect(toggle)
	full.Activated:Connect(toggle)
	UIS.InputBegan:Connect(function(input, processed)
		if not processed and input.KeyCode == Enum.KeyCode.M then
			toggle()
		end
	end)

	-- ---------- live state ----------
	local pos, look = Vector3.zero, Vector3.new(0, 0, -1)
	local stormT = 1
	local function syncDots(holder, list, s)
		local kids = holder:GetChildren()
		for i, p in list do
			local d = kids[i] or dot(STORM, 9, 12, holder)
			d.Position = UDim2.fromOffset((p.X - minX) * s, (p.Z - minZ) * s)
		end
		for i = #list + 1, #kids do
			kids[i]:Destroy()
		end
	end

	RunService.RenderStepped:Connect(function(dt)
		local char = player.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local seat = hum and hum.SeatPart
		local car = seat and seat:FindFirstAncestorOfClass("Model")
		local part = (car and car.PrimaryPart) or (char and char:FindFirstChild("HumanoidRootPart"))
		if part and part:IsA("BasePart") then
			pos = part.Position
			local lv = part.CFrame.LookVector
			if lv.X * lv.X + lv.Z * lv.Z > 0.01 then
				look = lv
			end
		end
		local ppx, ppz = (pos.X - minX) * sMini, (pos.Z - minZ) * sMini
		miniWorld.Position = UDim2.fromOffset(MINI / 2 - ppx, MINI / 2 - ppz)
		arrow.Rotation = math.deg(math.atan2(look.X, -look.Z))

		local job = car and car:GetAttribute("JobDrop")
		if typeof(job) == "Vector3" then
			local lim = MINI / 2 - 7
			local rx = math.clamp((job.X - pos.X) * sMini, -lim, lim)
			local rz = math.clamp((job.Z - pos.Z) * sMini, -lim, lim)
			jobDot.Position = UDim2.fromOffset(MINI / 2 + rx, MINI / 2 + rz)
			jobDot.Visible = true
		else
			jobDot.Visible = false
			job = nil
		end

		if full.Visible then
			you.Position = UDim2.fromOffset((pos.X - minX) * sFull, (pos.Z - minZ) * sFull)
			fullJob.Visible = job ~= nil
			if job then
				fullJob.Position = UDim2.fromOffset((job.X - minX) * sFull, (job.Z - minZ) * sFull)
			end
		end

		stormT += dt
		if stormT >= 0.25 then
			stormT = 0
			local list = {}
			local worldF = workspace:FindFirstChild("World")
			local storms = worldF and worldF:FindFirstChild("Storms")
			if storms then
				for _, m in storms:GetChildren() do
					if m:IsA("Model") and m.PrimaryPart then
						table.insert(list, m.PrimaryPart.Position)
					end
				end
			end
			syncDots(miniStorms, list, sMini)
			if full.Visible then
				syncDots(fullStorms, list, sFull)
			end
		end
	end)

	return { gui = gui, toggle = toggle }
end

return M
