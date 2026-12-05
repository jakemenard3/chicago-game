-- Escape the City: client. Drives the wagon you own, draws the HUD, plays local effects.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local CAS = game:GetService("ContextActionService")
local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")

local cfg = require(RS.Shared.Config.Game)
local Map = require(RS.Shared.MapRules)
local map = Map.build(cfg)
local player = Players.LocalPlayer
local remotes = RS:WaitForChild("Remotes")

local GOLD, RED, INK, PAPER = Color3.fromRGB(244, 196, 48), Color3.fromRGB(224, 50, 43), Color3.fromRGB(20, 22, 15), Color3.fromRGB(246, 241, 223)

-- ---------- HUD ----------
local gui = Instance.new("ScreenGui")
gui.Name, gui.ResetOnSpawn, gui.IgnoreGuiInset = "EtcHud", false, false
gui.Parent = player:WaitForChild("PlayerGui")
local function label(props, parent)
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency, t.Font, t.TextColor3, t.TextScaled = 1, Enum.Font.Bangers, PAPER, true
	for k, v in props do
		t[k] = v
	end
	t.Parent = parent
	return t
end
local function pill(pos, size, anchor)
	local f = Instance.new("Frame")
	f.Position, f.Size, f.AnchorPoint, f.BackgroundColor3, f.BackgroundTransparency = pos, size, anchor, INK, 0.25
	local c = Instance.new("UICorner")
	c.CornerRadius, c.Parent = UDim.new(0, 10), f
	f.Parent = gui
	return f
end
local top = Instance.new("Frame")
top.Size, top.Position, top.AnchorPoint, top.BackgroundTransparency = UDim2.new(0, 420, 0, 86), UDim2.new(0.5, 0, 0, 6), Vector2.new(0.5, 0), 1
top.Parent = gui
local sc = Instance.new("UIScale")
sc.Parent = top
local gasP = pill(UDim2.new(0, 0, 0, 0), UDim2.new(0, 150, 0, 36), Vector2.zero)
gasP.Parent = top
label({ Text = "GAS", Size = UDim2.new(0, 44, 1, -8), Position = UDim2.new(0, 8, 0, 4) }, gasP)
local gasBack = Instance.new("Frame")
gasBack.Size, gasBack.Position, gasBack.BackgroundColor3, gasBack.BorderSizePixel = UDim2.new(0, 84, 0, 12), UDim2.new(0, 58, 0.5, -6), Color3.fromRGB(58, 58, 51), 0
gasBack.Parent = gasP
local gasBar = Instance.new("Frame")
gasBar.Size, gasBar.BackgroundColor3, gasBar.BorderSizePixel = UDim2.fromScale(1, 1), GOLD, 0
gasBar.Parent = gasBack
local miP = pill(UDim2.new(1, 0, 0, 0), UDim2.new(0, 262, 0, 36), Vector2.new(1, 0))
miP.Parent = top
local miL = label({ Text = "DOWNTOWN", Size = UDim2.new(1, -16, 1, -8), Position = UDim2.new(0, 8, 0, 4) }, miP)
local torP = pill(UDim2.new(0.5, 0, 0, 44), UDim2.new(0, 250, 0, 34), Vector2.new(0.5, 0))
torP.Parent = top
local torL = label({ Text = "TORNADO INCOMING", Size = UDim2.new(1, -16, 1, -8), Position = UDim2.new(0, 8, 0, 4) }, torP)
local banner = label({ Text = "", Size = UDim2.new(0.9, 0, 0, 54), Position = UDim2.new(0.5, 0, 0, 104), AnchorPoint = Vector2.new(0.5, 0), TextStrokeTransparency = 0, TextTransparency = 1 }, gui)
banner.TextStrokeColor3 = Color3.new(0, 0, 0)
local oob = label({ Text = "OUT OF BOUNDS - TURN BACK", Size = UDim2.new(1, 0, 0, 70), Position = UDim2.new(0, 0, 0.36, 0), BackgroundTransparency = 0.1, BackgroundColor3 = RED, Visible = false, TextStrokeTransparency = 0 }, gui)
local popL = label({ Text = "", Size = UDim2.new(0.6, 0, 0, 60), Position = UDim2.new(0.5, 0, 0.5, 0), AnchorPoint = Vector2.new(0.5, 0.5), TextStrokeTransparency = 0, TextTransparency = 1, TextColor3 = GOLD }, gui)
local endF = Instance.new("Frame")
endF.Size, endF.BackgroundColor3, endF.BackgroundTransparency, endF.Visible = UDim2.fromScale(1, 1), INK, 0.35, false
endF.Parent = gui
local endH = label({ Text = "BLOWN AWAY", Size = UDim2.new(0.9, 0, 0, 90), Position = UDim2.new(0.5, 0, 0.32, 0), AnchorPoint = Vector2.new(0.5, 0.5), TextColor3 = RED, TextStrokeTransparency = 0 }, endF)
local endP = label({ Text = "", Size = UDim2.new(0.8, 0, 0, 60), Position = UDim2.new(0.5, 0, 0.47, 0), AnchorPoint = Vector2.new(0.5, 0.5), Font = Enum.Font.GothamBold }, endF)
local function fit()
	local w = workspace.CurrentCamera.ViewportSize.X
	sc.Scale = math.clamp(w / 460, 0.6, 1.3)
end
fit()
workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
top.Visible = false

local function flashText(lbl, text, hold)
	lbl.Text = text
	lbl.TextTransparency = 0
	task.delay(hold, function()
		if lbl.Text == text then
			TweenService:Create(lbl, TweenInfo.new(0.5), { TextTransparency = 1 }):Play()
		end
	end)
end

local cc = Instance.new("ColorCorrectionEffect")
cc.Name, cc.Parent = "StormTint", Lighting

-- ---------- which wagon am I in / driving ----------
local function myCar()
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local seat = hum and hum.SeatPart
	if seat and seat.Parent and seat.Parent:GetAttribute("Owner") ~= nil then
		return seat.Parent, seat:IsA("VehicleSeat")
	end
	return nil, false
end

-- ---------- driving ----------
local v, lastBump, lastPlace = 0, 0, ""
local lastDriven = nil
local function setJump(on)
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if hum then
		hum:SetStateEnabled(Enum.HumanoidStateType.Jumping, on)
	end
end
torP.Visible = false
RunService.Heartbeat:Connect(function(dt)
	local car, driving = myCar()
	top.Visible = car ~= nil
	if not car then
		if lastDriven then
			local ch = lastDriven.PrimaryPart
			local d, t = ch and ch:FindFirstChild("Drive"), ch and ch:FindFirstChild("Turn")
			if d and t then
				d.PlaneVelocity, t.AngularVelocity = Vector2.zero, Vector3.zero
			end
			lastDriven, v = nil, 0
			setJump(true)
		end
		oob.Visible = false
		cc.TintColor, cc.Brightness = Color3.new(1, 1, 1), 0
		return
	end
	local chassis = car.PrimaryPart
	if not chassis then
		return
	end
	local fuel, state, oobT = car:GetAttribute("Fuel") or 0, car:GetAttribute("State"), car:GetAttribute("Oob") or 0
	local factor, kind = Map.surface(map, chassis.Position)
	local place = Map.place(map, chassis.Position)
	gasBar.Size = UDim2.fromScale(fuel / 100, 1)
	gasBar.BackgroundColor3 = fuel < 25 and RED or GOLD
	gasP.BackgroundColor3 = (fuel < 25 and os.clock() % 0.6 < 0.3) and RED or INK
	miL.Text = place
	local head = place:match("^(.-)  %d") or place
	if head ~= lastPlace then
		lastPlace = head
		flashText(banner, head, 2.2)
	end
	local out = kind == "oob"
	local storm = car:GetAttribute("StormDist")
	oob.Visible = out
	torP.Visible = out or (storm ~= nil and storm < 900)
	if storm and storm < 900 and not out then
		torL.Text = string.format("TORNADO %d FT AWAY", storm)
		torP.BackgroundColor3 = (storm < 300 and os.clock() % 0.5 < 0.25) and RED or INK
	end
	if out then
		local lake = Map.inLake(map, chassis.Position)
		oob.Text = string.format("%s - %s IN %.1f", lake and "DEEP WATER" or "OUT OF BOUNDS", lake and "WATERSPOUT" or "TORNADO", math.max(0, cfg.OobTime - oobT))
		torL.Text = "TURN BACK"
	end
	local danger = math.clamp(oobT / cfg.OobTime, 0, 1)
	cc.TintColor = Color3.new(1, 1, 1):Lerp(Color3.fromRGB(150, 165, 110), danger)
	cc.Brightness = -0.18 * danger
	if not driving or state ~= "ready" then
		if lastDriven then -- got out: stop the wagon we were driving and allow jumping again
			local ch = lastDriven.PrimaryPart
			local d, t = ch and ch:FindFirstChild("Drive"), ch and ch:FindFirstChild("Turn")
			if d and t then
				d.PlaneVelocity, t.AngularVelocity = Vector2.zero, Vector3.zero
			end
			lastDriven, v = nil, 0
			setJump(true)
		end
		return
	end
	lastDriven = car
	setJump(math.abs(v) < 10) -- Space only lets you out when the wagon is nearly stopped
	local seat = car:FindFirstChild("DriveSeat")
	local drive, turn = chassis:FindFirstChild("Drive"), chassis:FindFirstChild("Turn")
	if not seat or not drive or not turn then
		return
	end
	local throttle, steer = seat.ThrottleFloat, seat.SteerFloat
	if car:GetAttribute("AutoDrive") then -- dev: hands-free straight-line test driving
		throttle, steer = 1, 0
	end
	if fuel <= 0 then
		factor = math.min(factor, cfg.FumesSpeed)
	end
	local maxS = cfg.MaxSpeed * factor
	local target = throttle >= 0 and throttle * maxS or throttle * maxS * cfg.Reverse
	local bn = car:GetAttribute("BumpN") or 0
	if bn ~= lastBump then
		lastBump = bn
		v *= car:GetAttribute("BumpK") or 0.5
	end
	if v < target then
		v = math.min(target, v + cfg.Accel * dt)
	else
		v = math.max(target, v - ((factor < 0.9 or throttle < 0) and cfg.Brake or cfg.Accel * 0.6) * dt)
	end
	local look = chassis.CFrame.LookVector
	local flat = Vector3.new(look.X, 0, look.Z)
	flat = flat.Magnitude > 0.01 and flat.Unit or Vector3.zAxis
	drive.PlaneVelocity = Vector2.new(flat.X * v, flat.Z * v)
	turn.AngularVelocity = Vector3.new(0, -steer * cfg.Turn * math.clamp(v / 45, -1, 1), 0)
end)

-- ---------- honk ----------
CAS:BindAction("Honk", function(_, state)
	if state == Enum.UserInputState.Begin and myCar() then
		remotes.Honk:FireServer()
	end
	return Enum.ContextActionResult.Pass
end, true, Enum.KeyCode.H, Enum.KeyCode.ButtonX)
CAS:SetTitle("Honk", "HONK")
CAS:SetPosition("Honk", UDim2.new(1, -150, 1, -170))

-- ---------- effects from the server ----------
remotes.Fx.OnClientEvent:Connect(function(kind, a, b)
	if kind == "pop" then
		local car = myCar()
		if car and car == a then
			popL.TextColor3 = (b == "MOO.") and PAPER or GOLD
			flashText(popL, b, 0.7)
		end
	elseif kind == "honk" then
		local chassis = a and a.PrimaryPart
		if chassis then
			local ring = Instance.new("Part")
			ring.Shape, ring.Anchored, ring.CanCollide, ring.CanQuery = Enum.PartType.Cylinder, true, false, false
			ring.Material, ring.Color, ring.Transparency = Enum.Material.Neon, GOLD, 0.5
			ring.Size, ring.CFrame = Vector3.new(0.4, 8, 8), CFrame.new(chassis.Position + chassis.CFrame.LookVector * 10) * CFrame.Angles(0, 0, math.pi / 2)
			ring.Parent = workspace
			TweenService:Create(ring, TweenInfo.new(0.5), { Size = Vector3.new(0.4, 150, 150), Transparency = 1 }):Play()
			task.delay(0.55, function()
				ring:Destroy()
			end)
		end
	elseif kind == "end" then
		endF.Visible = true
		endH.Text, endH.TextColor3 = "BLOWN AWAY", RED
		endP.Text = (a == "lake") and "You drove past the buoys. The lake spawned a waterspout."
			or (a == "tornado") and "A tornado found you in the corn."
			or "You left the map. The game spawned a tornado."
		task.delay(5, function()
			endF.Visible = false
		end)
	end
end)

-- minimap (optional module)
local mmod = script.Parent:FindFirstChild("Minimap")
if mmod and cfg.Minimap then
	local ok, err = pcall(function()
		require(mmod).start(map, cfg, Map)
	end)
	if not ok then
		warn("[ETC] Minimap failed: " .. tostring(err))
	end
end
