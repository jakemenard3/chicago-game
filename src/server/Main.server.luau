-- Escape the City: server. Streams the road around players, spawns wagons, runs fuel, the tornado and the finish.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local Debris = game:GetService("Debris")

local cfg = require(RS.Shared.Config.Game)
local Rules = require(RS.Shared.RoadRules)
local WorldKit = require(script.Parent.WorldKit)
local CarKit = require(script.Parent.CarKit)
local route = Rules.build(cfg)

local remotes = Instance.new("Folder")
remotes.Name = "Remotes"
local honkEv = Instance.new("RemoteEvent")
honkEv.Name, honkEv.Parent = "Honk", remotes
local fxEv = Instance.new("RemoteEvent")
fxEv.Name, fxEv.Parent = "Fx", remotes
remotes.Parent = RS

-- world setup
for _, n in { "Baseplate" } do
	local b = workspace:FindFirstChild(n)
	if b then
		b:Destroy()
	end
end
local startPos, startDir = Rules.pointAt(route, 40, 0)
for _, s in workspace:GetChildren() do
	if s:IsA("SpawnLocation") then
		s.CFrame = CFrame.lookAt(startPos + Rules.right(startDir) * 26 + Vector3.new(0, 0.5, 0), startPos + Rules.right(startDir) * 26 + startDir)
		s.Transparency, s.CanCollide = 1, false
		for _, d in s:GetChildren() do
			if d:IsA("Decal") then
				d:Destroy()
			end
		end
	end
end
Lighting.ClockTime = 15.5
Lighting.Brightness = 2.4
local atm = Lighting:FindFirstChildOfClass("Atmosphere") or Instance.new("Atmosphere")
atm.Density, atm.Offset, atm.Haze, atm.Color, atm.Decay = 0.32, 0.2, 1.6, Color3.fromRGB(212, 232, 245), Color3.fromRGB(150, 170, 190)
atm.Parent = Lighting

local roadFolder = Instance.new("Folder")
roadFolder.Name, roadFolder.Parent = "Road", workspace
local carFolder = Instance.new("Folder")
carFolder.Name, carFolder.Parent = "Wagons", workspace

-- chunk streaming
local chunks = {}
local function refreshChunks()
	local want = {}
	local function around(pos)
		local _, _, i = Rules.project(route, pos)
		for k = i - cfg.BehindChunks, i + cfg.AheadChunks do
			if k >= 1 and k <= cfg.Chunks then
				want[k] = true
			end
		end
	end
	around(startPos)
	for _, pl in Players:GetPlayers() do
		local hrp = pl.Character and pl.Character:FindFirstChild("HumanoidRootPart")
		if hrp then
			around(hrp.Position)
		end
	end
	local built = 0
	for k in want do
		if not chunks[k] and built < 3 then
			chunks[k] = WorldKit.chunk(route, k, Rules, cfg, roadFolder)
			built += 1
			task.wait()
		end
	end
	for k, m in chunks do
		if not want[k] then
			m:Destroy()
			chunks[k] = nil
		end
	end
end
for k = 1, cfg.AheadChunks do
	chunks[k] = WorldKit.chunk(route, k, Rules, cfg, roadFolder)
end
task.spawn(function()
	while true do
		refreshChunks()
		task.wait(0.25)
	end
end)

-- tornado model: a stack of discs that widens with height
local function buildTornado()
	local m = Instance.new("Model")
	m.Name = "Tornado"
	local root = WorldKit.part({ Size = Vector3.new(1, 1, 1), Transparency = 1, CanCollide = false, Name = "Root" }, m)
	for k = 0, 17 do
		local f = k / 17
		local r = 10 + 80 * f ^ 1.6
		WorldKit.part({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(17, r * 2, r * 2), CFrame = CFrame.new(math.sin(k * 0.8) * 6 * (1 - f), 8 + k * 16, math.cos(k * 1.3) * 6 * (1 - f)) * CFrame.Angles(0, 0, math.pi / 2),
			Color = Color3.fromRGB(52 + k * 3, 54 + k * 3, 50 + k * 3), Material = Enum.Material.Sand, Transparency = 0.12, CanCollide = false, CanQuery = false, CanTouch = false }, m)
	end
	local pe = Instance.new("ParticleEmitter")
	pe.Rate, pe.Lifetime, pe.Speed, pe.SpreadAngle = 60, NumberRange.new(1.5, 3), NumberRange.new(30, 70), Vector2.new(180, 180)
	pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 6), NumberSequenceKeypoint.new(1, 14) })
	pe.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.4), NumberSequenceKeypoint.new(1, 1) })
	pe.Color, pe.Acceleration = ColorSequence.new(Color3.fromRGB(120, 105, 80)), Vector3.new(0, 30, 0)
	pe.Parent = root
	m.PrimaryPart = root
	return m
end

-- runs: one per wagon
local runs = {} -- [model] = { owner, tornadoS, tornado, started, t, oob, ended }

local function spawnWagon(player)
	for car, run in runs do
		if run.owner == player and not run.ended then
			if run.tornado then
				run.tornado:Destroy()
			end
			car:Destroy()
			runs[car] = nil
		end
	end
	local slot = 0
	for i, pl in Players:GetPlayers() do
		if pl == player then
			slot = i - 1
		end
	end
	local pos, dir = Rules.pointAt(route, 60 + slot * 26, cfg.RoadHalf / 2)
	local car = CarKit.build(CFrame.lookAt(pos, pos + dir), player)
	car.Parent = carFolder
	runs[car] = { owner = player, tornadoS = -cfg.GapStart * cfg.MaxSpeed, started = false, t = 0, oob = 0 }
	local chassis = car.PrimaryPart
	chassis.Touched:Connect(function(hit)
		local run = runs[car]
		if not run or run.ended then
			return
		end
		if CollectionService:HasTag(hit, "GasHit") and hit.Parent then
			hit.Parent:Destroy()
			car:SetAttribute("Fuel", math.min(100, car:GetAttribute("Fuel") + cfg.CanFuel))
			fxEv:FireAllClients("pop", car, "+GAS")
		elseif CollectionService:HasTag(hit, "Bump") and not hit:GetAttribute("Hit") then
			hit:SetAttribute("Hit", true)
			car:SetAttribute("BumpK", hit:GetAttribute("BumpK"))
			car:SetAttribute("BumpN", (car:GetAttribute("BumpN") or 0) + 1)
			fxEv:FireAllClients("pop", car, hit:GetAttribute("BumpText"))
			hit:ApplyImpulse((chassis.AssemblyLinearVelocity * 0.6 + Vector3.new(0, 55, 0)) * hit.AssemblyMass)
			hit:ApplyAngularImpulse(Vector3.new(1, 0.4, 0.7) * hit.AssemblyMass * 60)
		end
	end)
	return car
end

Players.PlayerAdded:Connect(function(player)
	player.CharacterAdded:Connect(function(char)
		local hum = char:WaitForChild("Humanoid")
		task.wait(1)
		if char.Parent then
			local car = spawnWagon(player)
			task.wait(0.3)
			local seat = car:FindFirstChild("DriveSeat")
			if seat and hum.Health > 0 then
				seat:Sit(hum)
			end
		end
	end)
end)
Players.PlayerRemoving:Connect(function(player)
	for car, run in runs do
		if run.owner == player then
			if run.tornado then
				run.tornado:Destroy()
			end
			car:Destroy()
			runs[car] = nil
		end
	end
end)

local function occupants(car)
	local list = {}
	for _, d in car:GetChildren() do
		if (d:IsA("Seat") or d:IsA("VehicleSeat")) and d.Occupant then
			table.insert(list, d.Occupant)
		end
	end
	return list
end

local function finish(car, run, cause)
	run.ended = true
	car:SetAttribute("State", cause)
	local chassis = car.PrimaryPart
	for _, hum in occupants(car) do
		local pl = Players:GetPlayerFromCharacter(hum.Parent)
		if pl then
			fxEv:FireClient(pl, "end", cause, car:GetAttribute("Miles"))
		end
	end
	if cause == "win" then
		task.delay(7, function()
			for _, hum in occupants(car) do
				hum.Health = 0
			end
			if run.tornado then
				run.tornado:Destroy()
			end
			car:Destroy()
			runs[car] = nil
		end)
		return
	end
	-- blown away: the wagon goes up, the riders go with it
	for _, c in chassis:GetChildren() do
		if c:IsA("LinearVelocity") or c:IsA("AngularVelocity") then
			c:Destroy()
		end
	end
	pcall(function()
		chassis:SetNetworkOwner(nil)
	end)
	chassis:ApplyImpulse(Vector3.new(math.random(-40, 40), 190, math.random(-40, 40)) * chassis.AssemblyMass)
	chassis:ApplyAngularImpulse(Vector3.new(3, 5, 2) * chassis.AssemblyMass * 40)
	task.delay(2.2, function()
		for _, hum in occupants(car) do
			hum.Health = 0
		end
	end)
	task.delay(5, function()
		if run.tornado then
			run.tornado:Destroy()
		end
		car:Destroy()
		runs[car] = nil
	end)
end

honkEv.OnServerEvent:Connect(function(player)
	for car, run in runs do
		if run.owner == player and not run.ended and (run.honkAt or 0) < os.clock() - 0.5 then
			run.honkAt = os.clock()
			local chassis = car.PrimaryPart
			fxEv:FireAllClients("honk", car)
			for _, cow in CollectionService:GetTagged("Cow") do
				local body = cow.PrimaryPart
				if body and not body:GetAttribute("Hit") and not body:GetAttribute("Flee") then
					local rel = body.Position - chassis.Position
					if rel.Magnitude < 220 and rel:Dot(chassis.CFrame.LookVector) > -10 then
						body:SetAttribute("Flee", true)
						local _, lat, i = Rules.project(route, body.Position)
						local side = Rules.right(route.dirs[i]) * (lat >= 0 and 1 or -1)
						local att = Instance.new("Attachment")
						att.Parent = body
						local lv = Instance.new("LinearVelocity")
						lv.Attachment0, lv.RelativeTo, lv.VectorVelocity, lv.MaxForce = att, Enum.ActuatorRelativeTo.World, side * 26, body.AssemblyMass * 400
						lv.Parent = body
						Debris:AddItem(lv, 1.6)
					end
				end
			end
		end
	end
end)

RunService.Heartbeat:Connect(function(dt)
	for car, run in runs do
		local chassis = car.PrimaryPart
		if not chassis or run.ended then
			continue
		end
		local s, lat = Rules.project(route, chassis.Position)
		local speed = chassis.AssemblyLinearVelocity.Magnitude
		local prog = math.clamp(s / route.total, 0, 1)
		if not run.started and (speed > 8 or car:GetAttribute("AutoDrive")) and s > 62 then
			run.started = true
			run.tornadoS = s - cfg.GapStart * cfg.MaxSpeed
			run.tornado = buildTornado()
			run.tornado.Parent = workspace
			car:SetAttribute("State", "run")
		end
		car:SetAttribute("Miles", math.max(0, cfg.Miles * (1 - prog)))
		if run.started then
			run.t += dt
			local fuel = car:GetAttribute("Fuel")
			if speed > 2 and fuel > 0 then
				car:SetAttribute("Fuel", math.max(0, fuel - dt * (100 / cfg.FuelSeconds) * (0.3 + 0.7 * math.min(1, speed / cfg.MaxSpeed))))
			end
			local frac = cfg.TornadoStart + (cfg.TornadoEnd - cfg.TornadoStart) * prog
			run.tornadoS = math.max(run.tornadoS + dt * cfg.MaxSpeed * frac, s - cfg.GapCap * cfg.MaxSpeed)
			if math.abs(lat) > cfg.OobLat then
				run.oob += dt
			else
				run.oob = math.max(0, run.oob - dt * 2)
			end
			local gap = (s - run.tornadoS) / cfg.MaxSpeed
			if Rules.zone(route, math.floor(s / cfg.Chunk) + 1) == "city" then
				gap = math.max(gap, 0.6)
				run.tornadoS = math.min(run.tornadoS, s - 0.6 * cfg.MaxSpeed)
			end
			car:SetAttribute("Gap", gap)
			car:SetAttribute("Oob", run.oob)
			local near = math.clamp(1 - gap / 1.5, 0, 1)
			local tp = Rules.pointAt(route, run.tornadoS, lat * near)
			if run.oob >= cfg.OobTime then
				tp = chassis.Position
			end
			run.tornado:PivotTo(CFrame.new(tp) * CFrame.Angles(0, run.t * 2.5, 0))
			if run.oob >= cfg.OobTime then
				finish(car, run, "oob")
			elseif gap <= 0 then
				finish(car, run, fuel <= 0 and "fuel" or "tornado")
			elseif s >= route.total - cfg.Chunk * 1.5 then
				finish(car, run, "win")
			end
		end
	end
end)
