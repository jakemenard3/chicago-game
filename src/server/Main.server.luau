-- Escape the City: server. Builds the map, spawns wagons downtown, runs fuel, gas, tolls, honk and the map-edge tornado.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local Debris = game:GetService("Debris")

local cfg = require(RS.Shared.Config.Game)
local Map = require(RS.Shared.MapRules)
local WorldKit = require(script.Parent.WorldKit)
local CarKit = require(script.Parent.CarKit)
local map = Map.build(cfg)

local remotes = Instance.new("Folder")
remotes.Name = "Remotes"
local honkEv = Instance.new("RemoteEvent")
honkEv.Name, honkEv.Parent = "Honk", remotes
local fxEv = Instance.new("RemoteEvent")
fxEv.Name, fxEv.Parent = "Fx", remotes
remotes.Parent = RS

local base = workspace:FindFirstChild("Baseplate")
if base then
	base:Destroy()
end
local SPAWN = Vector3.new(-170, 0, -60) -- sidewalk corner by Kernel Plaza
for _, s in workspace:GetChildren() do
	if s:IsA("SpawnLocation") then
		s.CFrame = CFrame.lookAt(SPAWN + Vector3.new(0, 0.5, 0), SPAWN + Vector3.new(-1, 0.5, 0))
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
atm.Density, atm.Offset, atm.Haze, atm.Color, atm.Decay = 0.24, 0.2, 1.4, Color3.fromRGB(212, 232, 245), Color3.fromRGB(150, 170, 190)
atm.Parent = Lighting

local world = Instance.new("Folder")
world.Name, world.Parent = "World", workspace
local carFolder = Instance.new("Folder")
carFolder.Name, carFolder.Parent = "Wagons", workspace
-- optional builders written as separate modules; a missing or broken one never stops the game
local function mod(folder, name)
	local f = folder and folder:FindFirstChild(name)
	if not f then
		return nil
	end
	local ok, m = pcall(require, f)
	if not ok then
		warn("[ETC] " .. name .. " failed to load: " .. tostring(m))
		return nil
	end
	return m
end
local Gen = script.Parent:FindFirstChild("Gen")
local G = {}
for _, n in { "Downtown", "Landmarks", "Suburbs", "Corn", "FarmStops", "Lake" } do
	G[n] = mod(Gen, n)
end
local runs = {} -- [wagon] = { owner, oob, ended, honkAt, tollAt }
local blowAway
local ctx = { map = map, cfg = cfg, Map = Map, WorldKit = WorldKit, parent = world, fx = fxEv }
ctx.blowAway = function(car, cause)
	local run = runs[car]
	if run and not run.ended then
		blowAway(car, run, cause)
	end
end
local gasSpots, props = WorldKit.buildWorld(map, world, { skipSkyline = G.Downtown ~= nil, skipCorn = G.Corn ~= nil })
local function call(name, method)
	local m = G[name]
	if m and m[method] then
		local t0 = os.clock()
		local ok, res = pcall(m[method], ctx)
		if not ok then
			warn("[ETC] " .. name .. "." .. method .. " failed: " .. tostring(res))
			return nil
		end
		print(string.format("[ETC] %s.%s ok in %.1fs", name, method, os.clock() - t0))
		return res
	end
	return nil
end
if G.FarmStops and G.FarmStops.cleared then
	local ok, list = pcall(G.FarmStops.cleared, map, cfg, Map)
	ctx.cleared = ok and list or nil
end
call("Corn", "build")
call("Downtown", "build")
call("Landmarks", "build")
call("Suburbs", "build")
call("FarmStops", "build")
call("Lake", "build")
workspace:SetAttribute("WorldReady", true)

-- gas cans come back after a while
local function putGas(cf)
	local can = WorldKit.gas(cf, props)
	can:SetAttribute("Spot", true)
	can.Destroying:Once(function()
		task.delay(cfg.GasRespawn, putGas, cf)
	end)
end
for _, cf in gasSpots do
	putGas(cf)
end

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

local function occupants(car)
	local list = {}
	for _, d in car:GetChildren() do
		if (d:IsA("Seat") or d:IsA("VehicleSeat")) and d.Occupant then
			table.insert(list, d.Occupant)
		end
	end
	return list
end

local HAS_ECONOMY = script.Parent:FindFirstChild("Economy") ~= nil

local function removeWagon(car)
	local run = runs[car]
	if run and run.tornado then
		run.tornado:Destroy()
	end
	runs[car] = nil
	car:Destroy()
end

local function spawnWagon(player)
	for car, run in runs do
		if run.owner == player and not run.ended then
			removeWagon(car)
		end
	end
	local slot = 0
	for i, pl in Players:GetPlayers() do
		if pl == player then
			slot = i - 1
		end
	end
	-- westbound right lane of the Kernel Expy, just west of the plaza
	local pos = Vector3.new(-150 - slot * 26, 0, -14)
	local car = CarKit.build(CFrame.lookAt(pos, pos + Vector3.new(-1, 0, 0)), player)
	car.Parent = carFolder
	runs[car] = { owner = player, oob = 0 }
	local chassis = car.PrimaryPart
	-- nobody driving: the server takes the wagon back so it brakes to a stop instead of rolling on
	local seat = car:FindFirstChild("DriveSeat")
	seat:GetPropertyChangedSignal("Occupant"):Connect(function()
		local run = runs[car]
		if not run or run.ended or not chassis.Parent then
			return
		end
		local occ = seat.Occupant
		local pl = occ and Players:GetPlayerFromCharacter(occ.Parent)
		pcall(function()
			chassis:SetNetworkOwner(pl)
		end)
	end)
	chassis.Touched:Connect(function(hit)
		local run = runs[car]
		if not run or run.ended then
			return
		end
		if CollectionService:HasTag(hit, "GasHit") and hit.Parent then
			hit.Parent:Destroy()
			car:SetAttribute("Fuel", math.min(100, car:GetAttribute("Fuel") + cfg.CanFuel))
			fxEv:FireAllClients("pop", car, "+GAS")
		elseif not HAS_ECONOMY and CollectionService:HasTag(hit, "Toll") and (run.tollAt or 0) < os.clock() - 4 then
			run.tollAt = os.clock()
			fxEv:FireAllClients("pop", car, "TOLL: FREE TODAY")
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

local function onCharacter(player, char)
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
end
local function onPlayer(player)
	player.CharacterAdded:Connect(function(char)
		onCharacter(player, char)
	end)
	if player.Character then
		task.spawn(onCharacter, player, player.Character)
	end
end
Players.PlayerAdded:Connect(onPlayer)
for _, pl in Players:GetPlayers() do -- anyone who joined while the map was building
	onPlayer(pl)
end
Players.PlayerRemoving:Connect(function(player)
	for car, run in runs do
		if run.owner == player then
			removeWagon(car)
		end
	end
end)

function blowAway(car, run, cause)
	run.ended = true
	car:SetAttribute("State", cause)
	local chassis = car.PrimaryPart
	if cause ~= "tornado" then -- a roaming storm brings its own funnel
		run.tornado = buildTornado()
		run.tornado:PivotTo(CFrame.new(chassis.Position.X, 0, chassis.Position.Z))
		run.tornado.Parent = workspace
	end
	for _, hum in occupants(car) do
		local pl = Players:GetPlayerFromCharacter(hum.Parent)
		if pl then
			fxEv:FireClient(pl, "end", cause)
		end
	end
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
	task.delay(5, removeWagon, car)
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
						local side = chassis.CFrame.RightVector * ((rel:Dot(chassis.CFrame.RightVector) >= 0) and 1 or -1)
						local att = Instance.new("Attachment")
						att.Parent = body
						local lv = Instance.new("LinearVelocity")
						lv.Attachment0, lv.RelativeTo, lv.VectorVelocity, lv.MaxForce = att, Enum.ActuatorRelativeTo.World, Vector3.new(side.X, 0, side.Z) * 26, body.AssemblyMass * 400
						lv.Parent = body
						Debris:AddItem(lv, 1.8)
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
		local speed = chassis.AssemblyLinearVelocity.Magnitude
		local fuel = car:GetAttribute("Fuel")
		if speed > 2 and fuel > 0 then
			car:SetAttribute("Fuel", math.max(0, fuel - dt * (100 / cfg.FuelSeconds) * (0.3 + 0.7 * math.min(1, speed / cfg.MaxSpeed))))
		end
		if Map.oob(map, chassis.Position) then
			run.oob += dt
		else
			run.oob = math.max(0, run.oob - dt * 2)
		end
		car:SetAttribute("Oob", run.oob)
		if run.oob >= cfg.OobTime then
			blowAway(car, run, Map.inLake(map, chassis.Position) and "lake" or "oob")
		end
	end
end)

-- systems (each optional)
for _, n in { "Traffic", "Civilians", "Storms", "Economy" } do
	local m = mod(script.Parent, n)
	if m and m.start then
		local ok, err = pcall(m.start, ctx)
		if ok then
			print("[ETC] " .. n .. " started")
		else
			warn("[ETC] " .. n .. ".start failed: " .. tostring(err))
		end
	end
end
