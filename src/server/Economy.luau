-- Escape the City: cash, tolls and the first job (Corn Run). Server only, session only (no saving).
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local CollectionService = game:GetService("CollectionService")

local Economy = {}

local START_CASH = 50
local TOLL_RING, TOLL_DIAG = 4, 6
local TOLL_COOLDOWN = 5
local TRANSFER_WINDOW = 120
local RING_R = 14
local MIN_JOB_DIST = 2500
local PICK_SPEED, DROP_SPEED = 8, 60
local GOLD = Color3.fromRGB(255, 200, 40)
local GREEN = Color3.fromRGB(60, 220, 90)

local function cashValue(player)
	local ls = player:FindFirstChild("leaderstats")
	return ls and ls:FindFirstChild("Cash")
end

function Economy.get(player)
	local c = cashValue(player)
	return c and c.Value or 0
end

function Economy.add(player, n)
	local c = cashValue(player)
	if c and n > 0 then
		c.Value += math.floor(n)
	end
end

-- takes the money only if the player has all of it; cash never goes below 0
function Economy.spend(player, n)
	local c = cashValue(player)
	n = math.floor(n)
	if not c or n < 0 or c.Value < n then
		return false
	end
	c.Value -= n
	return true
end

local function setupPlayer(player)
	if player:FindFirstChild("leaderstats") then
		return
	end
	local ls = Instance.new("Folder")
	ls.Name = "leaderstats"
	local cash = Instance.new("IntValue")
	cash.Name, cash.Value, cash.Parent = "Cash", START_CASH, ls
	ls.Parent = player
	local unpaid = Instance.new("IntValue")
	unpaid.Name, unpaid.Value, unpaid.Parent = "UnpaidTolls", 0, player
end

local function wagonOf(part)
	local m = part:FindFirstAncestorWhichIsA("Model")
	while m do
		if CollectionService:HasTag(m, "Wagon") then
			return m
		end
		m = m:FindFirstAncestorWhichIsA("Model")
	end
	return nil
end

local function ownerOf(wagon)
	local id = wagon:GetAttribute("Owner")
	return id and Players:GetPlayerByUserId(id) or nil
end

local function flat(a, b)
	return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude
end

function Economy.start(ctx)
	local map, cfg, fx = ctx.map, ctx.cfg, ctx.fx
	local function pop(wagon, text)
		fx:FireAllClients("pop", wagon, text)
	end

	Players.PlayerAdded:Connect(setupPlayer)
	for _, pl in Players:GetPlayers() do
		setupPlayer(pl)
	end

	-- ---------- tolls ----------
	local cool = setmetatable({}, { __mode = "k" }) -- [wagon] = { [sensor] = clock }
	local lastToll = setmetatable({}, { __mode = "k" }) -- [wagon] = { kind, at }

	local function tollKind(sensor)
		local best, bestD
		for _, t in map.tolls do
			local d = flat(t.pos, sensor.Position)
			if not bestD or d < bestD then
				best, bestD = t, d
			end
		end
		return (best and best.name == cfg.Names.diag) and "diag" or "ring"
	end

	local function hookSensor(sensor)
		if not sensor:IsA("BasePart") then
			return
		end
		local kind = tollKind(sensor)
		local price = kind == "diag" and TOLL_DIAG or TOLL_RING
		sensor.Touched:Connect(function(hit)
			local wagon = wagonOf(hit)
			if not wagon then
				return
			end
			local now = os.clock()
			local c = cool[wagon]
			if not c then
				c = setmetatable({}, { __mode = "k" })
				cool[wagon] = c
			end
			if c[sensor] and now - c[sensor] < TOLL_COOLDOWN then
				return
			end
			c[sensor] = now
			local player = ownerOf(wagon)
			if not player then
				return
			end
			local last = lastToll[wagon]
			if last and last.kind ~= kind and now - last.at <= TRANSFER_WINDOW then
				lastToll[wagon] = nil -- one free transfer per paid toll
				pop(wagon, "TRANSFER: FREE")
				return
			end
			lastToll[wagon] = { kind = kind, at = now }
			if Economy.spend(player, price) then
				pop(wagon, "TOLL -$" .. price)
			else
				local unpaid = player:FindFirstChild("UnpaidTolls")
				if unpaid then
					unpaid.Value += 1
				end
				pop(wagon, "TOLL UNPAID. WE'LL MAIL YOU.")
			end
		end)
	end
	CollectionService:GetInstanceAddedSignal("Toll"):Connect(hookSensor)
	for _, s in CollectionService:GetTagged("Toll") do
		hookSensor(s)
	end

	-- ---------- Corn Run points ----------
	local folder = Instance.new("Folder")
	folder.Name = "JobPoints"

	local function deco(props, parent)
		props.CanCollide, props.CanQuery, props.CanTouch, props.CastShadow = false, false, false, false
		return ctx.WorldKit.part(props, parent)
	end

	local function makePoint(pos, color, text, name)
		local m = Instance.new("Model")
		m.Name = name
		local SEG = 16
		local chord = 2 * RING_R * math.sin(math.pi / SEG) + 0.4
		for i = 1, SEG do
			local a = (i / SEG) * math.pi * 2
			deco({ Size = Vector3.new(chord, 0.3, 1.6), Color = color, Material = Enum.Material.Neon, Name = "Ring",
				CFrame = CFrame.new(pos + Vector3.new(math.cos(a) * RING_R, 0.25, math.sin(a) * RING_R)) * CFrame.Angles(0, -a + math.pi / 2, 0) }, m)
		end
		local beacon = deco({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(80, 5, 5), Color = color, Material = Enum.Material.Neon, Transparency = 0.6, Name = "Beacon",
			CFrame = CFrame.new(pos + Vector3.new(0, 40, 0)) * CFrame.Angles(0, 0, math.pi / 2) }, m)
		local gui = Instance.new("BillboardGui")
		gui.Name, gui.Size, gui.StudsOffsetWorldSpace = "Label", UDim2.fromOffset(240, 44), Vector3.new(0, -14, 0)
		gui.AlwaysOnTop, gui.MaxDistance, gui.LightInfluence = true, 1200, 0
		local label = Instance.new("TextLabel")
		label.Size, label.BackgroundTransparency = UDim2.fromScale(1, 1), 1
		label.Font, label.TextScaled, label.Text = Enum.Font.Bangers, true, text
		label.TextColor3, label.TextStrokeColor3, label.TextStrokeTransparency = color, Color3.new(0, 0, 0), 0
		label.Parent = gui
		gui.Parent = beacon
		m.PrimaryPart = beacon
		m.Parent = folder
	end

	local pickups, drops = {}, {}
	for _, r in map.rounds do
		if not r.plaza then
			local out = Vector3.new(r.c.X, 0, r.c.Z)
			if out.Magnitude > 1 then
				table.insert(pickups, Vector3.new(r.c.X, 0, r.c.Z) + out.Unit * (r.r + 40))
			end
		end
	end
	table.insert(pickups, Vector3.new(-300, 0, -100))
	table.insert(pickups, Vector3.new(300, 0, 100))
	for _, h in map.rural do
		local right = ctx.Map.right(h.dir)
		local p = h.a + h.dir * (h.len - 600) + right * 50
		table.insert(drops, Vector3.new(p.X, 0, p.Z))
	end
	table.insert(drops, Vector3.new(1950, 0, 300))
	table.insert(drops, Vector3.new(100, 0, -300))

	for i, p in pickups do
		makePoint(p, GOLD, "CORN RUN: PICK UP", "Pickup" .. i)
	end
	for i, p in drops do
		makePoint(p, GREEN, "DROP OFF", "Drop" .. i)
	end
	folder.Parent = ctx.parent

	-- ---------- Corn Run flow ----------
	local rng = Random.new(cfg.Seed + 5150)
	local acc = 0
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc < 0.2 then
			return
		end
		acc = 0
		for _, wagon in CollectionService:GetTagged("Wagon") do
			local chassis = wagon.PrimaryPart
			if not chassis or not wagon:IsDescendantOf(workspace) then
				continue
			end
			local player = ownerOf(wagon)
			if not player then
				continue
			end
			local pos = chassis.Position
			local speed = chassis.AssemblyLinearVelocity.Magnitude
			local drop = wagon:GetAttribute("JobDrop")
			if drop then
				if speed < DROP_SPEED and flat(pos, drop) <= RING_R then
					local pay = wagon:GetAttribute("JobPay") or 20
					wagon:SetAttribute("JobDrop", nil)
					wagon:SetAttribute("JobPay", nil)
					Economy.add(player, pay)
					pop(wagon, "DELIVERED +$" .. pay)
				end
			elseif speed < PICK_SPEED then
				for _, p in pickups do
					if flat(pos, p) <= RING_R then
						local far = {}
						for _, d in drops do
							if flat(p, d) >= MIN_JOB_DIST then
								table.insert(far, d)
							end
						end
						if #far > 0 then
							local d = far[rng:NextInteger(1, #far)]
							wagon:SetAttribute("JobDrop", d)
							wagon:SetAttribute("JobPay", math.floor(20 + flat(p, d) / 100 + 0.5))
							pop(wagon, "CORN RUN: DELIVER TO " .. tostring(ctx.Map.place(map, d)))
						end
						break
					end
				end
			end
		end
	end)
end

return Economy
