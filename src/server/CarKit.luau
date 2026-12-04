-- The station wagon: one sliding chassis driven by a LinearVelocity + AngularVelocity pair. The driver's client sets their targets.
local CollectionService = game:GetService("CollectionService")
local K = {}

local function p(props, parent)
	local x = Instance.new("Part")
	x.TopSurface, x.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	x.Material = Enum.Material.SmoothPlastic
	for k, v in props do
		x[k] = v
	end
	x.Parent = parent
	return x
end
local function weld(a, b)
	local w = Instance.new("WeldConstraint")
	w.Part0, w.Part1, w.Parent = a, b, b
end

function K.build(cf, owner)
	local m = Instance.new("Model")
	m.Name = "Wagon_" .. owner.Name
	local teal, dark = Color3.fromRGB(42, 143, 138), Color3.fromRGB(35, 122, 118)
	local chassis = p({ Name = "Chassis", Size = Vector3.new(7.6, 1.6, 16), CFrame = cf * CFrame.new(0, 0.9, 0), Color = Color3.fromRGB(40, 40, 44),
		CustomPhysicalProperties = PhysicalProperties.new(2.2, 0, 0, 100, 100) }, m)
	local function deco(size, off, color, mat, collide)
		local x = p({ Size = size, CFrame = cf * off, Color = color, Material = mat or Enum.Material.SmoothPlastic, CanCollide = collide or false, Massless = true }, m)
		weld(chassis, x)
		return x
	end
	deco(Vector3.new(7.6, 2.6, 16), CFrame.new(0, 3, 0), teal, nil, true)
	deco(Vector3.new(7.7, 0.9, 16.1), CFrame.new(0, 3.2, 0), Color3.fromRGB(138, 90, 43), Enum.Material.WoodPlanks) -- wood panel
	deco(Vector3.new(7.2, 2.6, 10), CFrame.new(0, 5.6, 1.6), dark)
	deco(Vector3.new(6.6, 1.8, 0.3), CFrame.new(0, 5.7, -3.5), Color3.fromRGB(185, 227, 238), Enum.Material.Glass)
	deco(Vector3.new(6.6, 1.8, 0.3), CFrame.new(0, 5.7, 6.7), Color3.fromRGB(185, 227, 238), Enum.Material.Glass)
	deco(Vector3.new(7.3, 1.6, 8), CFrame.new(0, 5.7, 1.6), Color3.fromRGB(185, 227, 238), Enum.Material.Glass)
	for _, x in { -2.9, 2.9 } do
		deco(Vector3.new(1.6, 0.9, 0.3), CFrame.new(x, 3.6, 8.1), Color3.fromRGB(224, 50, 43), Enum.Material.Neon)
		deco(Vector3.new(1.6, 0.9, 0.3), CFrame.new(x, 3.4, -8.1), Color3.fromRGB(255, 247, 194), Enum.Material.Neon)
	end
	deco(Vector3.new(8, 0.8, 0.8), CFrame.new(0, 2, 8.3), Color3.fromRGB(217, 217, 210), Enum.Material.Metal)
	deco(Vector3.new(8, 0.8, 0.8), CFrame.new(0, 2, -8.3), Color3.fromRGB(217, 217, 210), Enum.Material.Metal)
	deco(Vector3.new(5.6, 0.3, 6), CFrame.new(0, 7.1, 2), Color3.fromRGB(107, 74, 42), Enum.Material.WoodPlanks) -- roof rack
	deco(Vector3.new(2.6, 1.3, 3.4), CFrame.new(-1.2, 7.9, 1.4), Color3.fromRGB(201, 162, 75))
	deco(Vector3.new(2.2, 1, 2.8), CFrame.new(1.5, 7.7, 2.6), Color3.fromRGB(178, 59, 59))
	for _, o in { Vector3.new(-3.6, 1.6, -5), Vector3.new(3.6, 1.6, -5), Vector3.new(-3.6, 1.6, 5.2), Vector3.new(3.6, 1.6, 5.2) } do
		local w = deco(Vector3.new(1.4, 3.2, 3.2), CFrame.new(o), Color3.fromRGB(23, 23, 26))
		w.Shape = Enum.PartType.Cylinder
	end
	local seat = Instance.new("VehicleSeat")
	seat.Name, seat.Size, seat.CFrame, seat.Transparency = "DriveSeat", Vector3.new(2, 0.6, 2), cf * CFrame.new(-1.7, 3.6, -1.2), 1
	seat.HeadsUpDisplay, seat.MaxSpeed, seat.Torque, seat.Massless = false, 0, 0, true
	seat.Parent = m
	weld(chassis, seat)
	for _, o in { Vector3.new(1.7, 3.6, -1.2), Vector3.new(-1.7, 3.6, 3.4), Vector3.new(1.7, 3.6, 3.4) } do
		local s = Instance.new("Seat")
		s.Size, s.CFrame, s.Transparency, s.Massless = Vector3.new(2, 0.6, 2), cf * CFrame.new(o), 1, true
		s.Parent = m
		weld(chassis, s)
	end
	local att = Instance.new("Attachment")
	att.Name, att.Parent = "DriveAtt", chassis
	local mass = 0
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") and not d.Massless then
			mass += d:GetMass()
		end
	end
	local lv = Instance.new("LinearVelocity")
	lv.Name, lv.Attachment0, lv.RelativeTo = "Drive", att, Enum.ActuatorRelativeTo.World
	lv.VelocityConstraintMode = Enum.VelocityConstraintMode.Plane
	lv.PrimaryTangentAxis, lv.SecondaryTangentAxis = Vector3.new(1, 0, 0), Vector3.new(0, 0, 1)
	lv.PlaneVelocity, lv.MaxForce = Vector2.zero, (mass + 60) * 260
	lv.Parent = chassis
	local av = Instance.new("AngularVelocity")
	av.Name, av.Attachment0, av.RelativeTo = "Turn", att, Enum.ActuatorRelativeTo.World
	av.AngularVelocity, av.MaxTorque = Vector3.zero, (mass + 60) * 6000
	av.Parent = chassis
	m.PrimaryPart = chassis
	m:SetAttribute("Owner", owner.UserId)
	m:SetAttribute("Fuel", 100)
	m:SetAttribute("Gap", 5)
	m:SetAttribute("Miles", 300)
	m:SetAttribute("State", "ready")
	CollectionService:AddTag(m, "Wagon")
	return m
end

return K
