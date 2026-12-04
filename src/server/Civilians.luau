--!nonstrict
-- Civilians: rule-driven pedestrians downtown (interaction layers 3-4).
-- Jake: "none against civilians, but civilians can be witty, funny, helpful, or get in the way."
-- No Humanoids, no pathfinding, no AI dialogue. Civilians are never hurt and never vanish.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Civilians = {}

local COUNT = 70
local ACTIVE_RANGE = 600
local SIDE = 6 -- sidewalk offset outside the street edge
local LINES = { -800, -600, -400, -200, 0, 200, 400, 600, 800 }
local NB = #LINES - 1 -- blocks per axis

local JOBS = {
	"barista", "lawyer", "courier", "tourist", "vendor",
	"mail", "dogwalker", "musician", "office", "mascot",
}
local MOODS = { "calm", "late", "cheerful", "grumpy" }

---------------------------------------------------------------- lines
local SCARE = {
	"OPE!",
	"OPE, WATCH IT!",
	"WHOA THERE, SPEED RACER!",
	"OPE, JUST GONNA SNEAK PAST YA!",
	"THIS IS A SIDEWALK TOWN, FRIEND!",
	"EASY! I JUST HAD THESE SHOES SHINED!",
	"WELL THAT WOKE ME UP.",
	"YOU'RE NOT ON THE EXPRESSWAY NOW!",
}
local SCARE_JOB = {
	barista = "THAT'S A TRIPLE SHOT OF NOPE!",
	lawyer = "I'M BILLING YOU FOR THAT.",
	courier = "HEY, I'M THE FAST ONE AROUND HERE!",
	tourist = "IS THIS PART OF THE TOUR?",
	vendor = "MIND THE MUSTARD!",
	mail = "NEITHER SNOW NOR RAIN NOR YOU!",
	dogwalker = "BISCUIT, HEEL! NOT YOU, THE WAGON!",
	musician = "YOU'RE THROWING OFF MY TEMPO!",
	office = "I HAVE A MEETING AT TWO, NOT A FUNERAL!",
	mascot = "DON'T HUSK ME, BRO!",
}
local HONK_GRUMPY = {
	"I HEARD YOU THE FIRST TIME.",
	"HONKING DOESN'T MAKE ME WALK FASTER.",
	"YEAH, YEAH, NICE HORN.",
	"SAVE IT FOR THE EXPRESSWAY.",
	"MY GRANDMA HONKS LOUDER.",
	"I'M WALKING HERE. POLITELY.",
	"IS THAT HORN STUCK OR ARE YOU?",
}
local HONK_CHEERFUL = {
	"HI THERE! NICE WAGON!",
	"HONK HONK TO YOU TOO!",
	"TELL YOUR FOLKS I SAID HI!",
	"GO GET 'EM, CHAMP!",
	"LOVE THE HORN! VERY BRASSY!",
}
local HONK_TOURIST = "THIS IS GOING IN THE SLIDESHOW."
local TIPS = {
	"GAS IS AT THE ROUNDABOUTS.",
	"DON'T DRIVE PAST THE BUOYS.",
	"SEE A TORNADO? DRIVE THE OTHER WAY.",
	"THE STRIPED EDGE MEANS TURN AROUND.",
	"KEEP AN EYE ON YOUR FUEL GAUGE.",
	"HONK AND WE'LL MOVE. PROBABLY.",
	"RUNNING ON EMPTY? FIND A ROUNDABOUT.",
	"TORNADOES TOSS WAGONS. KEEP YOUR DISTANCE.",
	"THE LAKE IS FOR LOOKING, NOT DRIVING.",
	"DOWNTOWN IS A GRID. HARD TO GET LOST.",
	"THE TWO EXPRESSWAYS CROSS IN THE MIDDLE OF TOWN.",
	"HAVE YOUR CHANGE READY FOR THE TOLLS.",
	"OUT PAST DOWNTOWN IT'S CORN. ALL CORN.",
	"FILL UP BEFORE YOU HEAD INTO THE CORN.",
	"BUMP INTO US AND YOU SLOW DOWN. WE BOUNCE.",
}
local BUMP = {
	"WELL, I NEVER!",
	"OPE! EXCUSE YOU!",
	"I JUST IRONED THIS!",
	"THAT'S GOING IN MY DIARY.",
	"I'M FINE! I'M FINE. RUDE, BUT FINE.",
	"DID YOU GET YOUR LICENSE AT THE COUNTY FAIR?",
	"TEN OUT OF TEN LANDING, ZERO FOR YOU.",
	"MY CHIROPRACTOR THANKS YOU.",
	"I WAS STANDING THERE ON PURPOSE!",
	"YOU OWE ME A HOT DOG.",
	"SORRY! WAIT, WHY AM I SORRY?",
	"NEXT TIME JUST SAY EXCUSE ME!",
	"WHEEE! I MEAN, HOW DARE YOU!",
}
local BUMP_JOB = {
	lawyer = "SEE YOU IN SMALL CLAIMS.",
	mascot = "YOU JUST CREAMED THE CORN.",
	vendor = "NO RELISH FOR YOU.",
	musician = "THAT WAS MY BIG SOLO!",
}
local JAY = {
	"SORRY, LATE! SO LATE!",
	"OPE, GONNA SCOOT ACROSS REAL QUICK!",
	"CAN'T STOP, MEETING STARTED TEN MINUTES AGO!",
	"PRETEND YOU DIDN'T SEE ME!",
	"THE CROSSWALK WAS ALL THE WAY OVER THERE!",
	"I'LL WAVE THANKS LATER!",
}
local DOG = {
	"COME ON, BISCUIT. NOT HERE.",
	"BISCUIT. BISCUIT, PLEASE.",
	"HE DOES THIS. SORRY. HE DOES THIS.",
	"TAKE YOUR TIME, YOUR MAJESTY.",
}
local ARRIVE = {
	barista = "ONE LATTE FOR... THE WHOLE CITY.",
	tourist = "SO TALL! HOW DO THEY DUST THOSE?",
	mail = "BILLS, BILLS, A POSTCARD FROM PEORIA.",
	office = "ANOTHER DAY, ANOTHER SPREADSHEET.",
	mascot = "EAT YOUR VEGETABLES, CHICAGO!",
	courier = "DELIVERED. NAILED IT.",
}

---------------------------------------------------------------- geometry
local function half(line)
	return line == 0 and 28 or 12
end

-- sidewalk rectangle of block (bi, bj), 1-based
local function rect(bi, bj)
	local x0 = LINES[bi] + half(LINES[bi]) + SIDE
	local x1 = LINES[bi + 1] - half(LINES[bi + 1]) - SIDE
	local z0 = LINES[bj] + half(LINES[bj]) + SIDE
	local z1 = LINES[bj + 1] - half(LINES[bj + 1]) - SIDE
	return x0, x1, z0, z1
end

-- corners: 0 (x0,z0)  1 (x1,z0)  2 (x1,z1)  3 (x0,z1)
local function corner(bi, bj, k)
	local x0, x1, z0, z1 = rect(bi, bj)
	if k == 0 then
		return x0, z0
	elseif k == 1 then
		return x1, z0
	elseif k == 2 then
		return x1, z1
	end
	return x0, z1
end

local function nearestLine(v)
	local best, bd = LINES[1], math.huge
	for _, l in LINES do
		local d = math.abs(v - l)
		if d < bd then
			best, bd = l, d
		end
	end
	return best, bd
end

local function inStreet(x, z)
	if math.abs(x) > 812 or math.abs(z) > 812 then
		return false
	end
	local lx, dx = nearestLine(x)
	local lz, dz = nearestLine(z)
	return dx < half(lx) or dz < half(lz)
end

local function nearestSidewalk(x, z)
	local lx, dx = nearestLine(x)
	if dx < half(lx) + SIDE then
		x = lx + (x >= lx and 1 or -1) * (half(lx) + SIDE)
	end
	local lz, dz = nearestLine(z)
	if dz < half(lz) + SIDE then
		z = lz + (z >= lz and 1 or -1) * (half(lz) + SIDE)
	end
	return x, z
end

---------------------------------------------------------------- bodies
local function mk(parent, name, size, color, material)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Size = size
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

local SKIN = {
	Color3.fromRGB(255, 219, 172), Color3.fromRGB(241, 194, 125), Color3.fromRGB(224, 172, 105),
	Color3.fromRGB(198, 134, 66), Color3.fromRGB(141, 85, 36), Color3.fromRGB(92, 58, 33),
}
local JOB_SHIRT = {
	barista = Color3.fromRGB(40, 110, 70),
	lawyer = Color3.fromRGB(35, 35, 45),
	courier = Color3.fromRGB(255, 120, 30),
	mail = Color3.fromRGB(70, 110, 190),
	vendor = Color3.fromRGB(235, 235, 235),
	office = Color3.fromRGB(200, 210, 225),
	mascot = Color3.fromRGB(250, 210, 60),
}

local function buildBody(folder, c, rng)
	local model = Instance.new("Model")
	model.Name = "Civ_" .. c.id .. "_" .. c.job
	local skin = SKIN[rng:NextInteger(1, #SKIN)]
	local shirt = JOB_SHIRT[c.job] or Color3.fromHSV(rng:NextNumber(), 0.55, 0.85)
	local pants = Color3.fromHSV(rng:NextNumber(), 0.3, rng:NextNumber(0.25, 0.55))
	local arms = shirt
	if c.job == "mascot" then
		skin = Color3.fromRGB(250, 210, 60)
		pants = Color3.fromRGB(70, 150, 60)
		arms = Color3.fromRGB(70, 150, 60)
	end
	c.torso = mk(model, "Torso", Vector3.new(2, 2, 1), shirt)
	c.head = mk(model, "Head", Vector3.new(1.2, 1.2, 1.2), skin)
	c.armL = mk(model, "ArmL", Vector3.new(0.8, 2, 0.8), arms)
	c.armR = mk(model, "ArmR", Vector3.new(0.8, 2, 0.8), arms)
	c.legL = mk(model, "LegL", Vector3.new(1, 2, 1), pants)
	c.legR = mk(model, "LegR", Vector3.new(1, 2, 1), pants)
	model.PrimaryPart = c.torso

	-- one rigid extra per job (hat, bag, husk...)
	local ex, off
	if c.job == "mascot" then
		ex = mk(model, "Husk", Vector3.new(1.6, 1.2, 0.4), Color3.fromRGB(70, 150, 60))
		off = CFrame.new(0, 5.6, 0)
	elseif c.job == "courier" then
		ex = mk(model, "Helmet", Vector3.new(1.4, 0.5, 1.4), Color3.fromRGB(230, 40, 40))
		off = CFrame.new(0, 5.4, 0)
	elseif c.job == "mail" then
		ex = mk(model, "Bag", Vector3.new(0.6, 1.4, 1.4), Color3.fromRGB(120, 80, 45))
		off = CFrame.new(1.5, 2.6, 0)
	elseif c.job == "lawyer" then
		ex = mk(model, "Briefcase", Vector3.new(0.4, 1, 1.4), Color3.fromRGB(80, 50, 30))
		off = CFrame.new(1.5, 1.6, 0)
	elseif c.job == "barista" then
		ex = mk(model, "Apron", Vector3.new(1.6, 1.6, 0.2), Color3.fromRGB(90, 60, 40))
		off = CFrame.new(0, 2.8, -0.6)
	elseif c.job == "tourist" then
		ex = mk(model, "Camera", Vector3.new(0.8, 0.6, 0.5), Color3.fromRGB(30, 30, 30))
		off = CFrame.new(0, 3.2, -0.8)
	elseif c.job == "musician" then
		ex = mk(model, "Guitar", Vector3.new(2.4, 0.9, 0.3), Color3.fromRGB(170, 100, 40), Enum.Material.Wood)
		off = CFrame.new(0.2, 2.8, -0.7) * CFrame.Angles(0, 0, math.rad(25))
	elseif c.job == "vendor" then
		ex = mk(model, "PaperHat", Vector3.new(1.3, 0.5, 1.3), Color3.fromRGB(255, 255, 255))
		off = CFrame.new(0, 5.4, 0)
	end
	c.extra, c.extraOff = ex, off

	if c.job == "dogwalker" then
		c.dog = mk(model, "Dog", Vector3.new(1, 1, 2), Color3.fromHSV(0.08, 0.5, rng:NextNumber(0.4, 0.9)))
		c.dogHead = mk(model, "DogHead", Vector3.new(0.8, 0.8, 0.8), c.dog.Color)
	end

	local gui = Instance.new("BillboardGui")
	gui.Name = "Say"
	gui.Size = UDim2.fromOffset(340, 56)
	gui.StudsOffset = Vector3.new(0, 2.6, 0)
	gui.AlwaysOnTop = true
	gui.MaxDistance = 160
	gui.Enabled = false
	gui.Adornee = c.head
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	label.BackgroundTransparency = 0.1
	label.TextColor3 = Color3.fromRGB(25, 25, 30)
	label.Font = Enum.Font.Bangers
	label.TextScaled = true
	label.TextWrapped = true
	label.Text = ""
	label.Parent = gui
	local uc = Instance.new("UICorner")
	uc.CornerRadius = UDim.new(0, 12)
	uc.Parent = label
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 8)
	pad.PaddingRight = UDim.new(0, 8)
	pad.Parent = label
	gui.Parent = c.head
	c.gui, c.label = gui, label

	model.Parent = folder
	c.model = model
end

local function buildCart(folder, x, z)
	local m = Instance.new("Model")
	m.Name = "HotDogCart"
	local base = CFrame.new(x, 0, z)
	local body = mk(m, "Body", Vector3.new(4, 2.2, 2.2), Color3.fromRGB(200, 40, 40))
	body.CFrame = base * CFrame.new(0, 2.1, 0)
	local top = mk(m, "Top", Vector3.new(4.2, 0.2, 2.4), Color3.fromRGB(210, 210, 215), Enum.Material.Metal)
	top.CFrame = base * CFrame.new(0, 3.3, 0)
	local pole = mk(m, "Pole", Vector3.new(0.2, 4, 0.2), Color3.fromRGB(230, 230, 230))
	pole.CFrame = base * CFrame.new(0, 5.4, 0)
	local umb = mk(m, "Umbrella", Vector3.new(0.4, 5, 5), Color3.fromRGB(255, 210, 40))
	umb.Shape = Enum.PartType.Cylinder
	umb.CFrame = base * CFrame.new(0, 7.4, 0) * CFrame.Angles(0, 0, math.rad(90))
	for _, sx in { -1.4, 1.4 } do
		local w = mk(m, "Wheel", Vector3.new(0.3, 1.2, 1.2), Color3.fromRGB(30, 30, 30))
		w.Shape = Enum.PartType.Cylinder
		w.CFrame = base * CFrame.new(sx, 0.6, 1.2) * CFrame.Angles(0, math.rad(90), 0)
	end
	local sg = Instance.new("SurfaceGui")
	sg.Face = Enum.NormalId.Front
	sg.Parent = body
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Font = Enum.Font.Bangers
	t.TextScaled = true
	t.TextColor3 = Color3.fromRGB(255, 240, 150)
	t.Text = "HOT DOGS  NO KETCHUP"
	t.Parent = sg
	m.Parent = folder
end

---------------------------------------------------------------- system
local civs = {}
local started = false

function Civilians.count()
	return #civs
end

function Civilians.start(ctx)
	if started then
		return
	end
	started = true

	local cfg = ctx.cfg or {}
	local rng = Random.new((cfg.Seed or 0) + 808)
	local folder = Instance.new("Folder")
	folder.Name = "Civilians"
	folder.Parent = ctx.parent or workspace

	local now = 0

	local function pick(t)
		return t[rng:NextInteger(1, #t)]
	end

	local function say(c, text, force)
		if not text then
			return
		end
		if not force and now < c.quietUntil then
			return
		end
		c.label.Text = text
		c.gui.Enabled = true
		c.sayUntil = now + 3
		c.quietUntil = now + 4
	end

	local function setGoalCorner(c)
		c.gx, c.gz = corner(c.bi, c.bj, c.k)
	end

	-- choose the next walking goal after reaching corner c.k of block (c.bi, c.bj)
	local function nextGoal(c)
		if c.stand then
			c.mode, c.pauseT = "pause", 4
			return
		end
		if c.bi == c.di and c.bj == c.dj and not c.arrived then
			c.arrived = true
			c.mode, c.pauseT = "pause", 15
			c.di, c.dj, c.oi, c.oj = c.oi, c.oj, c.di, c.dj
			if rng:NextNumber() < 0.5 then
				say(c, ARRIVE[c.job])
			end
			return
		end
		c.arrived = false
		if rng:NextNumber() < 0.3 then
			local k = c.k
			local xi = c.bi + ((k == 1 or k == 2) and 1 or -1)
			local zj = c.bj + ((k == 2 or k == 3) and 1 or -1)
			local xOk = xi >= 1 and xi <= NB
			local zOk = zj >= 1 and zj <= NB
			local wantX = xOk and math.abs(xi - c.di) < math.abs(c.bi - c.di)
			local wantZ = zOk and math.abs(zj - c.dj) < math.abs(c.bj - c.dj)
			local useX
			if wantX and wantZ then
				useX = rng:NextNumber() < 0.5
			elseif wantX then
				useX = true
			elseif wantZ then
				useX = false
			elseif xOk and zOk then
				useX = rng:NextNumber() < 0.5
			elseif xOk then
				useX = true
			elseif zOk then
				useX = false
			end
			if useX == true then
				c.bi = xi
				c.k = ({ [0] = 1, [1] = 0, [2] = 3, [3] = 2 })[k]
				setGoalCorner(c)
				return
			elseif useX == false then
				c.bj = zj
				c.k = ({ [0] = 3, [3] = 0, [1] = 2, [2] = 1 })[k]
				setGoalCorner(c)
				return
			end
		end
		c.k = (c.k + c.dir) % 4
		setGoalCorner(c)
	end

	local function startFly(c, tx, tz, dur, height, spin, line)
		c.mode = "fly"
		c.fx0, c.fz0, c.fx1, c.fz1 = c.x, c.z, tx, tz
		c.flyT, c.flyDur, c.flyH, c.flySpin, c.flyLine = 0, dur, height, spin, line
	end

	local function startDetour(c, tx, tz, speed, line, hold)
		c.mode = "detour"
		c.dx, c.dz, c.dSpeed, c.dLine, c.dHold = tx, tz, speed, line, hold or 0.5
	end

	-- build
	local vendorN = 0
	for i = 1, COUNT do
		local c = {
			id = i,
			job = JOBS[((i - 1) % #JOBS) + 1],
			mood = MOODS[rng:NextInteger(1, #MOODS)],
			speed = rng:NextNumber(7, 10),
			phase = rng:NextNumber(0, 6),
			dir = rng:NextNumber() < 0.5 and 1 or 3, -- +1 or -1 mod 4
			yaw = 0, y = 0, spin = 0,
			mode = "walk",
			quietUntil = 0, sayUntil = 0, scareCd = 0, bumpCd = 0, waveUntil = 0,
			lookT = 10, lookUntil = 0, dogReady = true, pauseT = 0,
		}
		if c.job == "courier" then
			c.speed = 18
		end
		c.stand = (c.job == "vendor" or c.job == "musician")
		c.bi, c.bj = rng:NextInteger(1, NB), rng:NextInteger(1, NB)
		c.oi, c.oj = c.bi, c.bj
		repeat
			c.di, c.dj = rng:NextInteger(1, NB), rng:NextInteger(1, NB)
		until c.di ~= c.oi or c.dj ~= c.oj
		c.arrived = true -- start at home, do not wait first
		c.k = rng:NextInteger(0, 3)
		local ax, az = corner(c.bi, c.bj, c.k)
		local nk = (c.k + c.dir) % 4
		local bx, bz = corner(c.bi, c.bj, nk)
		local s = rng:NextNumber(0.1, 0.9)
		c.x, c.z = ax + (bx - ax) * s, az + (bz - az) * s
		c.k = nk
		c.gx, c.gz = bx, bz
		if c.stand then
			c.gx, c.gz = c.x, c.z
			c.postX, c.postZ = c.x, c.z
			c.yaw = rng:NextNumber(0, math.pi * 2)
		end
		buildBody(folder, c, rng)
		if c.job == "vendor" then
			vendorN += 1
			-- cart sits toward the block interior so it never touches a street
			local x0, x1, z0, z1 = rect(c.bi, c.bj)
			local cx = math.clamp(c.x, x0 + 4, x1 - 4)
			local cz = math.clamp(c.z, z0 + 4, z1 - 4)
			if math.abs(cx - c.x) < 0.01 and math.abs(cz - c.z) < 0.01 then
				cz = cz + 4
			end
			buildCart(folder, cx, cz)
			c.yaw = math.atan2(c.x - cx, c.z - cz) + math.pi -- face away from the cart
		end
		civs[i] = c
		if i % 15 == 0 then
			task.wait()
		end
	end

	-- honk
	task.spawn(function()
		local remotes = ReplicatedStorage:WaitForChild("Remotes", 30)
		local honk = remotes and remotes:WaitForChild("Honk", 30)
		if not honk or not honk:IsA("RemoteEvent") then
			return
		end
		honk.OnServerEvent:Connect(function(player)
			local char = player.Character
			local root = char and char:FindFirstChild("HumanoidRootPart")
			if not root then
				return
			end
			local p = root.Position
			for _, c in civs do
				local dx, dz = c.x - p.X, c.z - p.Z
				if dx * dx + dz * dz < 120 * 120 and c.mode ~= "fly" then
					if inStreet(c.x, c.z) then
						local sx, sz = nearestSidewalk(c.x, c.z)
						startDetour(c, sx, sz, math.max(c.speed * 1.8, 14), nil, 0.6)
					end
					if c.job == "tourist" then
						say(c, HONK_TOURIST)
					elseif c.mood == "cheerful" then
						c.waveUntil = now + 2.5
						if rng:NextNumber() < 0.5 then
							say(c, pick(HONK_CHEERFUL))
						end
					elseif c.mood == "grumpy" then
						say(c, pick(HONK_GRUMPY))
					end
				end
			end
		end)
	end)

	-- per-frame scratch
	local playerPos = {}
	local wagons = {} -- { car, x, z, vx, vz, speed }
	local wagonInfo = setmetatable({}, { __mode = "k" }) -- car -> { stopT, tipAt }
	local moveParts, moveCF = {}, {}
	local nextJay = rng:NextNumber(20, 40)
	local wagonFolder = nil

	local function gatherWagons(dt)
		table.clear(wagons)
		if not wagonFolder or not wagonFolder.Parent then
			wagonFolder = workspace:FindFirstChild("Wagons")
		end
		if not wagonFolder then
			return
		end
		for _, car in wagonFolder:GetChildren() do
			local pp = car:IsA("Model") and car.PrimaryPart
			local owner = pp and car:GetAttribute("Owner")
			if pp and owner and owner ~= 0 then
				local v = pp.AssemblyLinearVelocity
				local pos = pp.Position
				local sp = math.sqrt(v.X * v.X + v.Z * v.Z)
				local info = wagonInfo[car]
				if not info then
					info = { stopT = 0, tipAt = -100 }
					wagonInfo[car] = info
				end
				if sp < 3 then
					info.stopT += dt
				else
					info.stopT = 0
				end
				table.insert(wagons, { car = car, x = pos.X, z = pos.Z, vx = v.X, vz = v.Z, speed = sp, info = info })
			end
		end
	end

	local function moveToward(c, tx, tz, speed, dt)
		local dx, dz = tx - c.x, tz - c.z
		local d = math.sqrt(dx * dx + dz * dz)
		if d < 0.05 then
			return true
		end
		local step = speed * dt
		c.yaw = math.atan2(-dx, -dz)
		if step >= d then
			c.x, c.z = tx, tz
			return true
		end
		c.x += dx / d * step
		c.z += dz / d * step
		return false
	end

	local function pose(c, walking)
		local t = now * (c.speed * 0.9) + c.phase
		local sw = walking and math.sin(t) * 0.6 or 0
		local bob = walking and math.abs(math.sin(t)) * 0.18 or 0
		local root = CFrame.new(c.x, c.y + bob, c.z) * CFrame.Angles(0, c.yaw + c.spin, 0)
		local n = #moveParts
		moveParts[n + 1], moveCF[n + 1] = c.torso, root * CFrame.new(0, 3, 0)
		local tilt = (now < c.lookUntil) and 0.7 or 0
		moveParts[n + 2], moveCF[n + 2] = c.head, root * CFrame.new(0, 4.6, 0) * CFrame.Angles(tilt, 0, 0)
		local armR = sw
		if now < c.waveUntil then
			armR = math.pi - 0.4 + math.sin(now * 12) * 0.4
		elseif c.mode == "fly" then
			armR = math.pi * 0.8
		end
		local armL = c.mode == "fly" and math.pi * 0.8 or -sw
		moveParts[n + 3], moveCF[n + 3] = c.armL, root * CFrame.new(-1.4, 4, 0) * CFrame.Angles(armL, 0, 0) * CFrame.new(0, -1, 0)
		moveParts[n + 4], moveCF[n + 4] = c.armR, root * CFrame.new(1.4, 4, 0) * CFrame.Angles(armR, 0, 0) * CFrame.new(0, -1, 0)
		moveParts[n + 5], moveCF[n + 5] = c.legL, root * CFrame.new(-0.5, 2, 0) * CFrame.Angles(sw, 0, 0) * CFrame.new(0, -1, 0)
		moveParts[n + 6], moveCF[n + 6] = c.legR, root * CFrame.new(0.5, 2, 0) * CFrame.Angles(-sw, 0, 0) * CFrame.new(0, -1, 0)
		n += 6
		if c.extra then
			n += 1
			moveParts[n], moveCF[n] = c.extra, root * c.extraOff
		end
		if c.dog then
			-- the dog trails 3.5 studs behind and a little to the side, on the ground
			local dcf = CFrame.new(c.x, 0, c.z) * CFrame.Angles(0, c.yaw, 0) * CFrame.new(1.6, 0.9 + bob * 0.5, 3.5)
			moveParts[n + 1], moveCF[n + 1] = c.dog, dcf
			moveParts[n + 2], moveCF[n + 2] = c.dogHead, dcf * CFrame.new(0, 0.6, -1.2)
		end
	end

	local function react(c)
		for _, w in wagons do
			local dx, dz = c.x - w.x, c.z - w.z
			local d2 = dx * dx + dz * dz
			if d2 < 25 * 25 and c.mode ~= "fly" then
				local d = math.sqrt(d2)
				-- 5. bumped: bounce 12 studs sideways, spin once, land, complain. Never hurt.
				if d < 5 and w.speed > 2 and now > c.bumpCd then
					c.bumpCd = now + 2
					c.scareCd = now + 3
					local sp = math.max(w.speed, 0.01)
					local fx, fz = w.vx / sp, w.vz / sp
					local px, pz = -fz, fx -- perpendicular to travel
					if px * dx + pz * dz < 0 then
						px, pz = -px, -pz
					end
					startFly(c, c.x + px * 12, c.z + pz * 12, 0.75, 5, true, BUMP_JOB[c.job] and rng:NextNumber() < 0.5 and BUMP_JOB[c.job] or pick(BUMP))
					w.car:SetAttribute("BumpK", 0.7)
					w.car:SetAttribute("BumpN", (w.car:GetAttribute("BumpN") or 0) + 1)
					return
				end
				-- 1. fast wagon close by: jump back 6 studs, then a line
				if w.speed > 30 and now > c.scareCd then
					c.scareCd = now + 5
					local nx, nz = 0, 1
					if d > 0.1 then
						nx, nz = dx / d, dz / d
					end
					local line = (rng:NextNumber() < 0.45 and SCARE_JOB[c.job]) or pick(SCARE)
					startFly(c, c.x + nx * 6, c.z + nz * 6, 0.3, 1.5, false, line)
					return
				end
			end
		end
	end

	local function tipCheck()
		for _, w in wagons do
			local info = w.info
			if info.stopT >= 3 and now - info.tipAt > 30 then
				local best, bd = nil, 20 * 20
				for _, c in civs do
					if c.mode == "walk" or c.mode == "pause" then
						if c.mood ~= "late" and c.mood ~= "grumpy" then
							local dx, dz = c.x - w.x, c.z - w.z
							local d2 = dx * dx + dz * dz
							if d2 < bd then
								best, bd = c, d2
							end
						end
					end
				end
				if best then
					info.tipAt = now
					local tip = pick(TIPS)
					if best.stand then
						say(best, tip, true)
					else
						local d = math.sqrt(bd)
						local k = math.max(0, d - 7) / math.max(d, 0.01)
						startDetour(best, best.x + (w.x - best.x) * k, best.z + (w.z - best.z) * k, best.speed, tip, 3)
					end
				end
			end
		end
	end

	local function jaywalk()
		-- a late civilian near a player cuts across an expressway, in front of a wagon if one is on it
		local best, bd, bw = nil, 220 * 220, nil
		for _, c in civs do
			if c.mood == "late" and not c.stand and c.mode == "walk" then
				for _, w in wagons do
					local dx, dz = c.x - w.x, c.z - w.z
					local d2 = dx * dx + dz * dz
					if d2 < bd then
						best, bd, bw = c, d2, w
					end
				end
			end
		end
		if not best then
			return false
		end
		local c, w = best, bw
		local tx, tz
		if math.abs(w.x) < 28 and w.speed > 5 then
			-- wagon on the north-south expressway: cross x = 0 ahead of it
			tz = w.z + (w.vz >= 0 and 1 or -1) * 45
			tx = (c.x >= 0 and -1 or 1) * (28 + SIDE)
		elseif math.abs(w.z) < 28 and w.speed > 5 then
			tx = w.x + (w.vx >= 0 and 1 or -1) * 45
			tz = (c.z >= 0 and -1 or 1) * (28 + SIDE)
		elseif math.abs(c.x) < math.abs(c.z) then
			tx, tz = (c.x >= 0 and -1 or 1) * (28 + SIDE), c.z
		else
			tx, tz = c.x, (c.z >= 0 and -1 or 1) * (28 + SIDE)
		end
		say(c, pick(JAY), true)
		startDetour(c, tx, tz, 14, nil, 1)
		return true
	end

	local function update(c, dt)
		if c.gui.Enabled and now > c.sayUntil then
			c.gui.Enabled = false
		end
		-- only simulate near a player
		local near = false
		for _, p in playerPos do
			local dx, dz = c.x - p.X, c.z - p.Z
			if dx * dx + dz * dz < ACTIVE_RANGE * ACTIVE_RANGE then
				near = true
				break
			end
		end
		if not near then
			return
		end

		react(c)

		local walking = false
		local mode = c.mode
		if mode == "fly" then
			c.flyT += dt
			local s = math.min(c.flyT / c.flyDur, 1)
			c.x = c.fx0 + (c.fx1 - c.fx0) * s
			c.z = c.fz0 + (c.fz1 - c.fz0) * s
			c.y = 4 * c.flyH * s * (1 - s)
			c.spin = c.flySpin and s * math.pi * 2 or 0
			if s >= 1 then
				c.y, c.spin = 0, 0
				say(c, c.flyLine, true)
				c.mode, c.pauseT = "pause", 1.2
			end
		elseif mode == "pause" then
			c.pauseT -= dt
			if c.pauseT <= 0 then
				c.mode = "walk"
			end
		elseif mode == "detour" then
			walking = true
			if moveToward(c, c.dx, c.dz, c.dSpeed, dt) then
				say(c, c.dLine, true)
				c.mode, c.pauseT = "pause", c.dHold
			end
		else -- walk
			if c.job == "tourist" then
				c.lookT -= dt
				if c.lookT <= 0 then
					c.lookT = 10
					c.lookUntil = now + 2
					c.mode, c.pauseT = "pause", 2
				end
			end
			if c.dog then
				local st = inStreet(c.x, c.z)
				if st and c.dogReady then
					c.dogReady = false
					c.mode, c.pauseT = "pause", 2
					if rng:NextNumber() < 0.6 then
						say(c, pick(DOG))
					end
				elseif not st then
					c.dogReady = true
				end
			end
			if c.mode == "walk" then
				local spd = c.speed * (c.mood == "late" and 1.15 or 1)
				if moveToward(c, c.gx, c.gz, spd, dt) then
					nextGoal(c)
				else
					walking = true
				end
			end
		end
		pose(c, walking)
	end

	-- place everyone once so they are visible before any player is near
	for _, c in civs do
		pose(c, false)
	end
	workspace:BulkMoveTo(moveParts, moveCF, Enum.BulkMoveMode.FireCFrameChanged)

	local tipT = 0
	RunService.Heartbeat:Connect(function(dt)
		dt = math.min(dt, 0.1)
		now += dt
		table.clear(playerPos)
		for _, pl in Players:GetPlayers() do
			local char = pl.Character
			local root = char and char:FindFirstChild("HumanoidRootPart")
			if root then
				table.insert(playerPos, root.Position)
			end
		end
		if #playerPos == 0 then
			return
		end
		gatherWagons(dt)
		table.clear(moveParts)
		table.clear(moveCF)
		for _, c in civs do
			update(c, dt)
		end
		if #moveParts > 0 then
			workspace:BulkMoveTo(moveParts, moveCF, Enum.BulkMoveMode.FireCFrameChanged)
		end
		tipT += dt
		if tipT > 0.5 then
			tipT = 0
			tipCheck()
		end
		nextJay -= dt
		if nextJay <= 0 then
			nextJay = jaywalk() and rng:NextNumber(20, 40) or 3
		end
	end)
end

return Civilians
