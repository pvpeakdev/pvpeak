--!nocheck
-- Builds a Tool (with a Handle and welded detail parts) for each item id.

local ItemModels = {}

local function part(props)
	local p = Instance.new("Part")
	p.Anchored = false
	p.CanCollide = false
	p.Massless = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for k, v in props do
		p[k] = v
	end
	return p
end

local function attach(tool, handle, p, offset)
	p.CFrame = handle.CFrame * offset
	local w = Instance.new("WeldConstraint")
	w.Part0 = handle
	w.Part1 = p
	w.Parent = p
	p.Parent = tool
	return p
end

local CYL = CFrame.Angles(0, 0, math.rad(90)) -- turn a cylinder upright

local builders = {}

builders.IcePick = function(tool, h)
	h.Size = Vector3.new(0.35, 0.35, 3.4)
	h.Material = Enum.Material.Wood
	h.Color = Color3.fromRGB(110, 78, 52)
	attach(tool, h, part({ Size = Vector3.new(0.3, 2.6, 0.4), Material = Enum.Material.Metal, Color = Color3.fromRGB(170, 176, 186) }), CFrame.new(0, 0.6, -1.6))
	attach(tool, h, part({ Size = Vector3.new(0.4, 0.4, 0.5), Material = Enum.Material.Fabric, Color = Color3.fromRGB(180, 50, 40) }), CFrame.new(0, 0, 1.2))
	tool.Grip = CFrame.new(0, 0, 0.9)
end

builders.Slingshot = function(tool, h)
	h.Size = Vector3.new(0.35, 1.6, 0.35)
	h.Material = Enum.Material.Wood
	h.Color = Color3.fromRGB(120, 86, 56)
	attach(tool, h, part({ Size = Vector3.new(0.25, 1.1, 0.25), Material = Enum.Material.Wood, Color = Color3.fromRGB(120, 86, 56) }), CFrame.new(0.35, 1.1, 0) * CFrame.Angles(0, 0, math.rad(-25)))
	attach(tool, h, part({ Size = Vector3.new(0.25, 1.1, 0.25), Material = Enum.Material.Wood, Color = Color3.fromRGB(120, 86, 56) }), CFrame.new(-0.35, 1.1, 0) * CFrame.Angles(0, 0, math.rad(25)))
	attach(tool, h, part({ Size = Vector3.new(1.4, 0.12, 0.12), Material = Enum.Material.Fabric, Color = Color3.fromRGB(60, 50, 44) }), CFrame.new(0, 1.55, 0))
end

builders.GaleHorn = function(tool, h)
	h.Shape = Enum.PartType.Cylinder
	h.Size = Vector3.new(1.6, 0.7, 0.7)
	h.Material = Enum.Material.Metal
	h.Color = Color3.fromRGB(196, 150, 70)
	attach(tool, h, part({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.5, 1.4, 1.4), Material = Enum.Material.Metal, Color = Color3.fromRGB(214, 170, 86) }), CFrame.new(-1, 0, 0))
end

builders.GreaseJar = function(tool, h)
	h.Shape = Enum.PartType.Cylinder
	h.Size = Vector3.new(1.3, 1, 1)
	h.CFrame = CYL
	h.Material = Enum.Material.Glass
	h.Transparency = 0.25
	h.Color = Color3.fromRGB(150, 170, 60)
	attach(tool, h, part({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.3, 1.05, 1.05), Material = Enum.Material.Wood, Color = Color3.fromRGB(110, 80, 50) }), CFrame.new(0.75, 0, 0))
end

builders.BearTrap = function(tool, h)
	h.Shape = Enum.PartType.Cylinder
	h.Size = Vector3.new(0.3, 2, 2)
	h.Material = Enum.Material.Metal
	h.Color = Color3.fromRGB(70, 66, 64)
	attach(tool, h, part({ Size = Vector3.new(0.4, 0.2, 2.2), Material = Enum.Material.Metal, Color = Color3.fromRGB(120, 116, 110) }), CFrame.new(0.2, 0, 0))
end

builders.Boulder = function(tool, h)
	h.Shape = Enum.PartType.Ball
	h.Size = Vector3.new(1.6, 1.6, 1.6)
	h.Material = Enum.Material.Slate
	h.Color = Color3.fromRGB(96, 94, 98)
end

builders.SlickPeel = function(tool, h)
	h.Size = Vector3.new(0.4, 0.3, 1.2)
	h.Material = Enum.Material.SmoothPlastic
	h.Color = Color3.fromRGB(240, 210, 70)
	attach(tool, h, part({ Size = Vector3.new(0.3, 0.2, 0.9), Material = Enum.Material.SmoothPlastic, Color = Color3.fromRGB(236, 200, 60) }), CFrame.new(0.3, 0, 0.3) * CFrame.Angles(0, math.rad(35), 0))
	attach(tool, h, part({ Size = Vector3.new(0.3, 0.2, 0.9), Material = Enum.Material.SmoothPlastic, Color = Color3.fromRGB(236, 200, 60) }), CFrame.new(-0.3, 0, 0.3) * CFrame.Angles(0, math.rad(-35), 0))
end

builders.Rope = function(tool, h)
	h.Shape = Enum.PartType.Cylinder
	h.Size = Vector3.new(0.9, 1.6, 1.6)
	h.Material = Enum.Material.Fabric
	h.Color = Color3.fromRGB(176, 140, 90)
	attach(tool, h, part({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.95, 0.8, 0.8), Material = Enum.Material.Fabric, Color = Color3.fromRGB(140, 108, 70) }), CFrame.new())
end

builders.Piton = function(tool, h)
	h.Size = Vector3.new(0.25, 0.25, 1.4)
	h.Material = Enum.Material.Metal
	h.Color = Color3.fromRGB(186, 190, 198)
	attach(tool, h, part({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.15, 0.6, 0.6), Material = Enum.Material.Metal, Color = Color3.fromRGB(160, 164, 170) }), CFrame.new(0, 0, 0.75) * CFrame.Angles(0, math.rad(90), 0))
end

builders.GrappleHook = function(tool, h)
	h.Size = Vector3.new(0.4, 0.4, 1.6)
	h.Material = Enum.Material.Metal
	h.Color = Color3.fromRGB(70, 74, 80)
	attach(tool, h, part({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.6, 1, 1), Material = Enum.Material.Fabric, Color = Color3.fromRGB(176, 140, 90) }), CFrame.new(0, -0.5, 0.3))
	for i = 1, 3 do
		local a = math.rad(i * 120)
		attach(tool, h, part({ Size = Vector3.new(0.15, 0.15, 0.9), Material = Enum.Material.Metal, Color = Color3.fromRGB(190, 194, 200) }), CFrame.new(0, 0, -0.9) * CFrame.Angles(0, 0, a) * CFrame.new(0, 0.35, 0) * CFrame.Angles(math.rad(35), 0, 0))
	end
end

builders.Bola = function(tool, h)
	h.Size = Vector3.new(0.3, 0.3, 0.3)
	h.Material = Enum.Material.Fabric
	h.Color = Color3.fromRGB(120, 90, 60)
	for i = 1, 3 do
		local a = math.rad(i * 120)
		local dir = Vector3.new(math.cos(a), 0, math.sin(a))
		attach(tool, h, part({ Shape = Enum.PartType.Ball, Size = Vector3.new(0.55, 0.55, 0.55), Material = Enum.Material.Slate, Color = Color3.fromRGB(80, 78, 84) }), CFrame.new(dir * 1.1))
		attach(tool, h, part({ Size = Vector3.new(0.08, 0.08, 1.1), Material = Enum.Material.Fabric, Color = Color3.fromRGB(150, 120, 80) }), CFrame.lookAt(dir * 0.55, dir * 1.1))
	end
end

builders.SmokeBomb = function(tool, h)
	h.Shape = Enum.PartType.Ball
	h.Size = Vector3.new(0.9, 0.9, 0.9)
	h.Material = Enum.Material.SmoothPlastic
	h.Color = Color3.fromRGB(46, 48, 54)
	attach(tool, h, part({ Size = Vector3.new(0.2, 0.4, 0.2), Material = Enum.Material.Fabric, Color = Color3.fromRGB(200, 180, 140) }), CFrame.new(0, 0.55, 0))
	attach(tool, h, part({ Shape = Enum.PartType.Ball, Size = Vector3.new(0.15, 0.15, 0.15), Material = Enum.Material.Neon, Color = Color3.fromRGB(255, 160, 60) }), CFrame.new(0, 0.8, 0))
end

builders.FrostFlask = function(tool, h)
	h.Shape = Enum.PartType.Ball
	h.Size = Vector3.new(0.9, 0.9, 0.9)
	h.Material = Enum.Material.Glass
	h.Transparency = 0.2
	h.Color = Color3.fromRGB(150, 210, 255)
	attach(tool, h, part({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.5, 0.3, 0.3), Material = Enum.Material.Glass, Transparency = 0.2, Color = Color3.fromRGB(150, 210, 255) }), CFrame.new(0, 0.55, 0) * CFrame.Angles(0, 0, math.rad(90)))
	attach(tool, h, part({ Shape = Enum.PartType.Ball, Size = Vector3.new(0.5, 0.5, 0.5), Material = Enum.Material.Neon, Color = Color3.fromRGB(200, 240, 255) }), CFrame.new())
end

builders.Berries = function(tool, h)
	h.Size = Vector3.new(0.9, 0.3, 0.9)
	h.Material = Enum.Material.Grass
	h.Color = Color3.fromRGB(70, 120, 50)
	for i = 1, 5 do
		local a = i / 5 * math.pi * 2
		attach(tool, h, part({ Shape = Enum.PartType.Ball, Size = Vector3.new(0.4, 0.4, 0.4), Material = Enum.Material.SmoothPlastic, Color = Color3.fromRGB(190, 30, 60) }), CFrame.new(math.cos(a) * 0.25, 0.25, math.sin(a) * 0.25))
	end
end

builders.TrailBar = function(tool, h)
	h.Size = Vector3.new(0.5, 0.25, 1.3)
	h.Material = Enum.Material.SmoothPlastic
	h.Color = Color3.fromRGB(70, 130, 170)
	attach(tool, h, part({ Size = Vector3.new(0.52, 0.27, 0.4), Material = Enum.Material.SmoothPlastic, Color = Color3.fromRGB(240, 200, 90) }), CFrame.new())
end

builders.EnergyDrink = function(tool, h)
	h.Shape = Enum.PartType.Cylinder
	h.Size = Vector3.new(1.1, 0.6, 0.6)
	h.CFrame = CYL
	h.Material = Enum.Material.Metal
	h.Color = Color3.fromRGB(40, 50, 60)
	attach(tool, h, part({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.3, 0.62, 0.62), Material = Enum.Material.Neon, Color = Color3.fromRGB(80, 240, 220) }), CFrame.new())
end

builders.Bandage = function(tool, h)
	h.Shape = Enum.PartType.Cylinder
	h.Size = Vector3.new(0.6, 0.8, 0.8)
	h.Material = Enum.Material.Fabric
	h.Color = Color3.fromRGB(240, 236, 226)
	attach(tool, h, part({ Size = Vector3.new(0.62, 0.15, 0.4), Material = Enum.Material.SmoothPlastic, Color = Color3.fromRGB(210, 50, 50) }), CFrame.new(0, 0.38, 0))
end

builders.HotCocoa = function(tool, h)
	h.Shape = Enum.PartType.Cylinder
	h.Size = Vector3.new(0.9, 0.8, 0.8)
	h.CFrame = CYL
	h.Material = Enum.Material.SmoothPlastic
	h.Color = Color3.fromRGB(200, 70, 60)
	attach(tool, h, part({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.05, 0.7, 0.7), Material = Enum.Material.SmoothPlastic, Color = Color3.fromRGB(90, 56, 36) }), CFrame.new(0.44, 0, 0))
	local steam = Instance.new("ParticleEmitter")
	steam.Texture = "rbxasset://textures/particles/smoke_main.dds"
	steam.Transparency = NumberSequence.new(0.7, 1)
	steam.Size = NumberSequence.new(0.3, 1)
	steam.Rate = 4
	steam.Lifetime = NumberRange.new(1, 2)
	steam.Speed = NumberRange.new(1, 2)
	steam.Parent = h
end

builders.OddMushroom = function(tool, h)
	h.Size = Vector3.new(0.35, 0.8, 0.35)
	h.Material = Enum.Material.SmoothPlastic
	h.Color = Color3.fromRGB(230, 224, 210)
	attach(tool, h, part({ Shape = Enum.PartType.Ball, Size = Vector3.new(1.1, 0.6, 1.1), Material = Enum.Material.SmoothPlastic, Color = Color3.fromRGB(150, 70, 200) }), CFrame.new(0, 0.45, 0))
end

function ItemModels.BuildTool(id)
	local tool = Instance.new("Tool")
	tool.Name = id
	tool.CanBeDropped = false
	tool.RequiresHandle = true
	local handle = part({ Name = "Handle", Size = Vector3.new(1, 1, 1) })
	handle.CFrame = CFrame.new()
	handle.Parent = tool
	local build = builders[id]
	if build then
		build(tool, handle)
		-- re-seat welded parts in case the builder changed the handle CFrame
	end
	return tool
end

return ItemModels
