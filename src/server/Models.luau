--!nocheck
-- Procedural decor models built from parts: trees, campfires, hazards, the dock and the summit beacon.

local CollectionService = game:GetService("CollectionService")

local Models = {}

local function part(props)
	local p = Instance.new("Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for k, v in props do
		p[k] = v
	end
	return p
end
Models.Part = part

local function wedge(props)
	local p = Instance.new("WedgePart")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for k, v in props do
		p[k] = v
	end
	return p
end

-- Cylinder part between two points (Roblox cylinders run along the X axis)
local function beam(a, b, thickness, props)
	local mid = (a + b) / 2
	local len = (b - a).Magnitude
	local p = part(props)
	p.Shape = Enum.PartType.Cylinder
	p.Size = Vector3.new(len, thickness, thickness)
	p.CFrame = CFrame.lookAt(mid, b) * CFrame.Angles(0, math.rad(90), 0)
	return p
end
Models.Beam = beam

local function vary(color, rng, amount)
	local h, s, v = color:ToHSV()
	return Color3.fromHSV(h, s, math.clamp(v + rng:NextNumber(-amount, amount), 0, 1))
end

-- A rock made of a few overlapping, randomly tilted blocks: reads as a faceted natural stone.
function Models.Rock(pos, rng, size, color, material)
	local model = Instance.new("Model")
	model.Name = "Rock"
	color = color or Color3.fromRGB(110, 108, 104)
	material = material or Enum.Material.Slate
	for i = 1, rng:NextInteger(2, 4) do
		local s = size * rng:NextNumber(0.55, 1)
		local props = {
			Size = Vector3.new(s * rng:NextNumber(0.8, 1.35), s * rng:NextNumber(0.45, 0.85), s * rng:NextNumber(0.8, 1.35)),
			CFrame = CFrame.new(pos + Vector3.new(rng:NextNumber(-0.35, 0.35) * size, s * 0.15 - size * 0.12, rng:NextNumber(-0.35, 0.35) * size))
				* CFrame.Angles(rng:NextNumber(-0.45, 0.45), rng:NextNumber(0, math.pi * 2), rng:NextNumber(-0.45, 0.45)),
			Material = material,
			Color = vary(color, rng, 0.05),
		}
		local p = if i > 1 and rng:NextNumber() < 0.4 then wedge(props) else part(props)
		p.Parent = model
	end
	return model
end

-- A clump of leaves made of tilted blocks (instead of a ball)
local function clump(model, center, size, color, rng, material)
	for _ = 1, rng:NextInteger(3, 5) do
		local s = size * rng:NextNumber(0.5, 0.85)
		part({
			Size = Vector3.new(s, s * rng:NextNumber(0.5, 0.75), s),
			CFrame = CFrame.new(center + Vector3.new(rng:NextNumber(-0.35, 0.35) * size, rng:NextNumber(-0.15, 0.2) * size, rng:NextNumber(-0.35, 0.35) * size))
				* CFrame.Angles(rng:NextNumber(-0.6, 0.6), rng:NextNumber(0, math.pi * 2), rng:NextNumber(-0.6, 0.6)),
			Material = material or Enum.Material.Grass,
			Color = vary(color, rng, 0.05),
			CanCollide = false,
		}).Parent = model
	end
end

------------------------------------------------------------------ Trees

function Models.Palm(pos, rng)
	local model = Instance.new("Model")
	model.Name = "Palm"
	local height = rng:NextNumber(16, 27)
	local leanAngle = rng:NextNumber(0, math.pi * 2)
	local lean = rng:NextNumber(0.1, 0.45)
	local lx, lz = math.cos(leanAngle) * lean, math.sin(leanAngle) * lean
	local segs = 6
	local prev = pos - Vector3.new(0, 1, 0)
	local trunkColor = vary(Color3.fromRGB(128, 98, 68), rng, 0.05)
	for i = 1, segs do
		local t = i / segs
		local dir = Vector3.new(lx * t * 1.6, 1, lz * t * 1.6).Unit
		local nextP = prev + dir * (height / segs)
		local seg = beam(prev, nextP, 1.7 - t * 0.55, { Material = Enum.Material.Wood, Color = trunkColor })
		seg.Parent = model
		prev = nextP
	end
	local top = prev
	local leafColor = vary(Color3.fromRGB(78, 140, 62), rng, 0.06)
	local fronds = rng:NextInteger(7, 9)
	for i = 1, fronds do
		local ang = (i / fronds) * math.pi * 2 + rng:NextNumber(-0.2, 0.2)
		local droop = math.rad(rng:NextNumber(-38, -18))
		local cf = CFrame.new(top) * CFrame.Angles(0, ang, 0) * CFrame.Angles(droop, 0, 0)
		local leaf = part({
			Size = Vector3.new(2.4, 0.2, 9),
			CFrame = cf * CFrame.new(0, 0, -4.3),
			Material = Enum.Material.Grass,
			Color = leafColor,
			CanCollide = false,
		})
		leaf.Parent = model
		local tip = part({
			Size = Vector3.new(1.6, 0.18, 5),
			CFrame = cf * CFrame.new(0, 0, -8.4) * CFrame.Angles(math.rad(-30), 0, 0) * CFrame.new(0, 0, -2.2),
			Material = Enum.Material.Grass,
			Color = leafColor,
			CanCollide = false,
		})
		tip.Parent = model
	end
	for i = 1, rng:NextInteger(2, 4) do
		local a = rng:NextNumber(0, math.pi * 2)
		local nut = part({
			Shape = Enum.PartType.Ball,
			Size = Vector3.new(1.3, 1.3, 1.3),
			Position = top + Vector3.new(math.cos(a) * 0.9, -0.9, math.sin(a) * 0.9),
			Material = Enum.Material.SmoothPlastic,
			Color = Color3.fromRGB(92, 66, 40),
			CanCollide = false,
		})
		nut.Parent = model
	end
	return model
end

function Models.JungleTree(pos, rng)
	local model = Instance.new("Model")
	model.Name = "JungleTree"
	local height = rng:NextNumber(26, 40)
	local thick = rng:NextNumber(2.6, 4)
	local trunkColor = vary(Color3.fromRGB(92, 72, 56), rng, 0.05)
	local top = pos + Vector3.new(rng:NextNumber(-2, 2), height, rng:NextNumber(-2, 2))
	beam(pos - Vector3.new(0, 2, 0), top, thick, { Material = Enum.Material.Wood, Color = trunkColor }).Parent = model
	-- buttress roots
	for i = 1, 4 do
		local a = (i / 4) * math.pi * 2 + rng:NextNumber(-0.3, 0.3)
		local foot = pos + Vector3.new(math.cos(a) * thick * 1.6, -0.5, math.sin(a) * thick * 1.6)
		beam(foot, pos + Vector3.new(0, height * 0.18, 0), thick * 0.45, { Material = Enum.Material.Wood, Color = trunkColor }).Parent = model
	end
	-- canopy
	local leaf = vary(Color3.fromRGB(52, 98, 48), rng, 0.07)
	for i = 1, rng:NextInteger(3, 5) do
		local off = Vector3.new(rng:NextNumber(-7, 7), rng:NextNumber(-2, 4), rng:NextNumber(-7, 7))
		clump(model, top + off, rng:NextNumber(10, 15), leaf, rng)
	end
	-- a few branches reaching out to the leaf clumps
	for i = 1, 3 do
		local a = rng:NextNumber(0, math.pi * 2)
		local from = top - Vector3.new(0, rng:NextNumber(3, 8), 0)
		beam(from, from + Vector3.new(math.cos(a) * 6, rng:NextNumber(2, 4), math.sin(a) * 6), thick * 0.35, { Material = Enum.Material.Wood, Color = trunkColor, CanCollide = false }).Parent = model
	end
	-- vines
	for i = 1, rng:NextInteger(3, 6) do
		local start = top + Vector3.new(rng:NextNumber(-8, 8), -3, rng:NextNumber(-8, 8))
		local len = rng:NextNumber(8, height * 0.7)
		part({
			Size = Vector3.new(0.25, len, 0.25),
			Position = start - Vector3.new(0, len / 2, 0),
			Material = Enum.Material.Grass,
			Color = Color3.fromRGB(70, 110, 50),
			CanCollide = false,
			CastShadow = false,
		}).Parent = model
	end
	return model
end

local function pyramid(model, base, width, height, color, material)
	for i = 0, 3 do
		local a = i * math.pi / 2
		wedge({
			Size = Vector3.new(width, height, width / 2),
			CFrame = CFrame.new(base) * CFrame.Angles(0, a, 0) * CFrame.new(0, height / 2, -width / 4),
			Material = material,
			Color = color,
			CanCollide = false,
		}).Parent = model
	end
end

function Models.Pine(pos, rng, snowy)
	local model = Instance.new("Model")
	model.Name = "Pine"
	local height = rng:NextNumber(18, 30)
	beam(pos - Vector3.new(0, 2, 0), pos + Vector3.new(0, height * 0.5, 0), 1.4, {
		Material = Enum.Material.Wood,
		Color = Color3.fromRGB(78, 58, 44),
	}).Parent = model
	local green = vary(Color3.fromRGB(46, 78, 58), rng, 0.05)
	local layers = 4
	for i = 1, layers do
		local t = (i - 1) / layers
		local w = (1 - t * 0.75) * height * 0.48
		local base = pos + Vector3.new(0, height * 0.2 + t * height * 0.62, 0)
		local color = green
		if snowy and i == layers then
			color = Color3.fromRGB(226, 234, 240)
		end
		pyramid(model, base, w, height * 0.34, color, if snowy and i == layers then Enum.Material.Snow else Enum.Material.Grass)
	end
	if snowy then
		pyramid(model, pos + Vector3.new(0, height * 0.2 + 0.2, 0), height * 0.5, height * 0.12, Color3.fromRGB(232, 238, 244), Enum.Material.Snow)
	end
	return model
end

function Models.DeadTree(pos, rng)
	local model = Instance.new("Model")
	model.Name = "DeadTree"
	local height = rng:NextNumber(12, 22)
	local color = Color3.fromRGB(38, 32, 30)
	local top = pos + Vector3.new(rng:NextNumber(-1.5, 1.5), height, rng:NextNumber(-1.5, 1.5))
	beam(pos - Vector3.new(0, 1.5, 0), top, rng:NextNumber(1.2, 2), { Material = Enum.Material.Wood, Color = color }).Parent = model
	for i = 1, rng:NextInteger(2, 4) do
		local from = pos:Lerp(top, rng:NextNumber(0.45, 0.9))
		local a = rng:NextNumber(0, math.pi * 2)
		local to = from + Vector3.new(math.cos(a) * rng:NextNumber(3, 6), rng:NextNumber(1, 4), math.sin(a) * rng:NextNumber(3, 6))
		beam(from, to, 0.6, { Material = Enum.Material.Wood, Color = color, CanCollide = false }).Parent = model
	end
	local ember = Instance.new("ParticleEmitter")
	ember.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	ember.Color = ColorSequence.new(Color3.fromRGB(255, 140, 60), Color3.fromRGB(255, 60, 20))
	ember.LightEmission = 1
	ember.Size = NumberSequence.new(0.18)
	ember.Rate = 3
	ember.Lifetime = NumberRange.new(2, 4)
	ember.Speed = NumberRange.new(1, 3)
	ember.SpreadAngle = Vector2.new(40, 40)
	ember.Acceleration = Vector3.new(0, 2, 0)
	ember.Parent = model:FindFirstChildWhichIsA("BasePart")
	return model
end

function Models.Bush(pos, rng)
	local model = Instance.new("Model")
	model.Name = "Bush"
	local color = vary(Color3.fromRGB(60, 108, 52), rng, 0.08)
	local s = rng:NextNumber(3.5, 6)
	clump(model, pos + Vector3.new(0, s * 0.3, 0), s, color, rng)
	return model
end

function Models.Fern(pos, rng)
	local model = Instance.new("Model")
	model.Name = "Fern"
	local color = vary(Color3.fromRGB(74, 120, 56), rng, 0.08)
	for i = 1, rng:NextInteger(5, 8) do
		local a = (i / 8) * math.pi * 2 + rng:NextNumber(-0.3, 0.3)
		local len = rng:NextNumber(2.5, 4.5)
		part({
			Size = Vector3.new(0.9, 0.12, len),
			CFrame = CFrame.new(pos) * CFrame.Angles(0, a, 0) * CFrame.Angles(math.rad(rng:NextNumber(20, 45)), 0, 0) * CFrame.new(0, 0, -len / 2),
			Material = Enum.Material.Grass,
			Color = color,
			CanCollide = false,
			CastShadow = false,
		}).Parent = model
	end
	return model
end

-- A small abandoned camp: crate, tarp and lantern. Loot spawns around it each round.
function Models.LootCache(pos, rng, facing)
	local model = Instance.new("Model")
	model.Name = "LootCache"
	local base = CFrame.new(pos) * CFrame.Angles(0, facing or rng:NextNumber(0, math.pi * 2), 0)
	local crate = part({
		Size = Vector3.new(3, 2.4, 2.4),
		CFrame = base * CFrame.new(0, 1.15, 0) * CFrame.Angles(0, rng:NextNumber(-0.3, 0.3), 0),
		Material = Enum.Material.WoodPlanks,
		Color = Color3.fromRGB(140, 104, 66),
	})
	crate.Parent = model
	for _, x in { -1.1, 1.1 } do
		part({ Size = Vector3.new(0.25, 2.5, 2.5), CFrame = crate.CFrame * CFrame.new(x, 0, 0), Material = Enum.Material.Metal, Color = Color3.fromRGB(70, 66, 62), CanCollide = false }).Parent = model
	end
	-- tarp lean-to
	wedge({
		Size = Vector3.new(5, 3.4, 4),
		CFrame = base * CFrame.new(0, 1.7, 3.2) * CFrame.Angles(0, math.pi, 0),
		Material = Enum.Material.Fabric,
		Color = vary(Color3.fromRGB(150, 70, 50), rng, 0.1),
		CanCollide = false,
	}).Parent = model
	-- small sack
	part({ Shape = Enum.PartType.Ball, Size = Vector3.new(1.6, 1.3, 1.6), CFrame = base * CFrame.new(2.4, 0.6, 0.6), Material = Enum.Material.Fabric, Color = Color3.fromRGB(176, 150, 110) }).Parent = model
	-- lantern on the crate
	local lamp = part({ Size = Vector3.new(0.6, 0.8, 0.6), CFrame = crate.CFrame * CFrame.new(0.6, 1.6, 0), Material = Enum.Material.Neon, Color = Color3.fromRGB(255, 196, 120), CanCollide = false })
	lamp.Parent = model
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 180, 110)
	light.Range = 16
	light.Brightness = 1.6
	light.Shadows = true
	light.Parent = lamp
	CollectionService:AddTag(light, "FlickerLight")
	return model
end

function Models.LilyPad(pos, rng)
	local s = rng:NextNumber(1.6, 2.8)
	local pad = part({
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.12, s, s),
		CFrame = CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(90)),
		Material = Enum.Material.Grass,
		Color = Color3.fromRGB(80, 140, 60),
		CanCollide = false,
		CastShadow = false,
	})
	if rng:NextNumber() < 0.3 then
		local flower = part({ Shape = Enum.PartType.Ball, Size = Vector3.new(0.6, 0.4, 0.6), Position = pos + Vector3.new(0, 0.2, 0), Material = Enum.Material.SmoothPlastic, Color = Color3.fromRGB(250, 200, 230), CanCollide = false })
		flower.Parent = pad
	end
	return pad
end

function Models.Reeds(pos, rng)
	local model = Instance.new("Model")
	model.Name = "Reeds"
	for i = 1, rng:NextInteger(5, 9) do
		local p = pos + Vector3.new(rng:NextNumber(-1.2, 1.2), 0, rng:NextNumber(-1.2, 1.2))
		local h = rng:NextNumber(2, 4)
		part({
			Size = Vector3.new(0.15, h, 0.15),
			CFrame = CFrame.new(p + Vector3.new(0, h / 2 - 0.3, 0)) * CFrame.Angles(rng:NextNumber(-0.15, 0.15), 0, rng:NextNumber(-0.15, 0.15)),
			Material = Enum.Material.Grass,
			Color = Color3.fromRGB(110, 140, 70),
			CanCollide = false,
			CastShadow = false,
		}).Parent = model
	end
	return model
end

------------------------------------------------------------------ Hazards

function Models.Thorns(pos, rng, normal)
	normal = normal or Vector3.yAxis
	local model = Instance.new("Model")
	model.Name = "Thorns"
	local core = part({
		Shape = Enum.PartType.Ball,
		Size = Vector3.new(5, 4, 5),
		Position = pos + normal * 1.2,
		Transparency = 1,
		CanCollide = false,
	})
	core.Name = "Core"
	core.Parent = model
	clump(model, core.Position, 4.5, Color3.fromRGB(62, 66, 40), rng)
	for _, p in model:GetChildren() do
		if p ~= core and p:IsA("BasePart") then
			p.CanTouch = false
		end
	end
	for i = 1, 12 do
		local dir = (Vector3.new(rng:NextNumber(-1, 1), rng:NextNumber(-0.3, 1), rng:NextNumber(-1, 1)) + normal * 0.6).Unit
		local from = core.Position + dir * 1.6
		local spike = beam(from, from + dir * rng:NextNumber(1.6, 2.8), 0.28, {
			Material = Enum.Material.SmoothPlastic,
			Color = Color3.fromRGB(150, 60, 70),
			CanCollide = false,
			CanTouch = false,
		})
		spike.Parent = model
	end
	CollectionService:AddTag(core, "Thorns")
	return model
end

function Models.LavaPool(pos, rng)
	local model = Instance.new("Model")
	model.Name = "LavaPool"
	local r = rng:NextNumber(5, 9)
	local lava = part({
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.8, r * 2, r * 2),
		CFrame = CFrame.new(pos + Vector3.new(0, 0.1, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		Material = Enum.Material.Neon,
		Color = Color3.fromRGB(255, 104, 28),
		CanCollide = false,
	})
	lava.Name = "Lava"
	lava.Parent = model
	local crust = part({
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.6, r * 2 + 3, r * 2 + 3),
		CFrame = CFrame.new(pos - Vector3.new(0, 0.05, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		Material = Enum.Material.Basalt,
		Color = Color3.fromRGB(30, 26, 26),
		CanCollide = false,
		CanTouch = false,
	})
	crust.Parent = model
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 120, 50)
	light.Range = 22
	light.Brightness = 2
	light.Parent = lava
	local smoke = Instance.new("ParticleEmitter")
	smoke.Texture = "rbxasset://textures/particles/smoke_main.dds"
	smoke.Color = ColorSequence.new(Color3.fromRGB(90, 70, 64))
	smoke.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, 0.7), NumberSequenceKeypoint.new(1, 1) })
	smoke.Size = NumberSequence.new(4, 10)
	smoke.Rate = 4
	smoke.Lifetime = NumberRange.new(4, 7)
	smoke.Speed = NumberRange.new(3, 6)
	smoke.Parent = lava
	CollectionService:AddTag(lava, "Lava")
	return model
end

------------------------------------------------------------------ Falls, crystals, mushrooms, bridges

-- A sheet of falling water (or lava) running down a cliff face.
function Models.Fall(top, bottom, normal, width, lava)
	local model = Instance.new("Model")
	model.Name = if lava then "LavaFall" else "Waterfall"
	local height = top.Y - bottom.Y
	local out = Vector3.new(normal.X, 0, normal.Z).Unit
	local mid = Vector3.new(top.X, (top.Y + bottom.Y) / 2, top.Z) + out * 0.6
	local sheet = part({
		Size = Vector3.new(width, height, 0.6),
		CFrame = CFrame.lookAt(mid, mid + out),
		Material = if lava then Enum.Material.Neon else Enum.Material.Glass,
		Color = if lava then Color3.fromRGB(255, 110, 30) else Color3.fromRGB(150, 210, 230),
		Transparency = if lava then 0.05 else 0.35,
		Reflectance = if lava then 0 else 0.2,
		CanCollide = false,
		CastShadow = false,
	})
	sheet.Name = if lava then "Lava" else "Sheet"
	sheet.Parent = model
	local tex = Instance.new("Texture")
	tex.Texture = "rbxasset://textures/particles/smoke_main.dds"
	tex.Face = Enum.NormalId.Front
	tex.StudsPerTileU = width
	tex.StudsPerTileV = 14
	tex.Transparency = 0.6
	tex.Color3 = if lava then Color3.fromRGB(255, 200, 120) else Color3.new(1, 1, 1)
	tex.Parent = sheet
	sheet:SetAttribute("Scroll", 1)
	CollectionService:AddTag(tex, "ScrollTexture")

	local splash = part({
		Size = Vector3.new(width, 1, 4),
		CFrame = CFrame.lookAt(bottom + out * 2, bottom + out * 3),
		Transparency = 1,
		CanCollide = false,
		CanTouch = false,
	})
	splash.Parent = model
	local mist = Instance.new("ParticleEmitter")
	mist.Texture = "rbxasset://textures/particles/smoke_main.dds"
	mist.Color = ColorSequence.new(if lava then Color3.fromRGB(110, 70, 60) else Color3.fromRGB(235, 245, 255))
	mist.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, 0.6), NumberSequenceKeypoint.new(1, 1) })
	mist.Size = NumberSequence.new(3, 9)
	mist.Rate = 12
	mist.Lifetime = NumberRange.new(2, 4)
	mist.Speed = NumberRange.new(2, 5)
	mist.SpreadAngle = Vector2.new(60, 60)
	mist.EmissionDirection = Enum.NormalId.Top
	mist.Parent = splash
	if lava then
		local light = Instance.new("PointLight")
		light.Color = Color3.fromRGB(255, 120, 50)
		light.Range = 30
		light.Brightness = 2.5
		light.Parent = sheet
		CollectionService:AddTag(sheet, "Lava")
	end
	return model
end

function Models.Crystals(pos, rng)
	local model = Instance.new("Model")
	model.Name = "Crystals"
	local color = if rng:NextNumber() < 0.5 then Color3.fromRGB(150, 210, 255) else Color3.fromRGB(190, 170, 255)
	for i = 1, rng:NextInteger(3, 6) do
		local h = rng:NextNumber(2, 6)
		local tilt = CFrame.Angles(rng:NextNumber(-0.5, 0.5), rng:NextNumber(0, 6.28), rng:NextNumber(-0.5, 0.5))
		part({
			Size = Vector3.new(h * 0.3, h, h * 0.3),
			CFrame = CFrame.new(pos) * tilt * CFrame.new(0, h / 2 - 0.4, 0),
			Material = Enum.Material.Glass,
			Color = color,
			Transparency = 0.25,
			Reflectance = 0.3,
			CanCollide = false,
		}).Parent = model
	end
	local glow = part({ Size = Vector3.one, Position = pos + Vector3.new(0, 1.5, 0), Transparency = 1, CanCollide = false, CanTouch = false })
	glow.Parent = model
	local light = Instance.new("PointLight")
	light.Color = color
	light.Range = 12
	light.Brightness = 1.2
	light.Parent = glow
	return model
end

function Models.GlowMushrooms(pos, rng)
	local model = Instance.new("Model")
	model.Name = "GlowMushrooms"
	local color = if rng:NextNumber() < 0.5 then Color3.fromRGB(120, 255, 210) else Color3.fromRGB(150, 190, 255)
	for i = 1, rng:NextInteger(3, 7) do
		local p = pos + Vector3.new(rng:NextNumber(-2, 2), 0, rng:NextNumber(-2, 2))
		local h = rng:NextNumber(0.6, 1.8)
		part({ Size = Vector3.new(0.25, h, 0.25), Position = p + Vector3.new(0, h / 2, 0), Material = Enum.Material.SmoothPlastic, Color = Color3.fromRGB(220, 220, 200), CanCollide = false }).Parent = model
		local cap = h * 0.9
		part({
			Shape = Enum.PartType.Ball,
			Size = Vector3.new(cap, cap * 0.45, cap),
			Position = p + Vector3.new(0, h, 0),
			Material = Enum.Material.Neon,
			Color = color,
			CanCollide = false,
		}).Parent = model
	end
	local glow = part({ Size = Vector3.one, Position = pos + Vector3.new(0, 1, 0), Transparency = 1, CanCollide = false, CanTouch = false })
	glow.Parent = model
	local light = Instance.new("PointLight")
	light.Color = color
	light.Range = 10
	light.Brightness = 1
	light.Parent = glow
	return model
end

-- Plank bridge with rope rails between two points
function Models.Bridge(a, b)
	local model = Instance.new("Model")
	model.Name = "RopeBridge"
	local flatDir = Vector3.new(b.X - a.X, 0, b.Z - a.Z)
	local len = (b - a).Magnitude
	local count = math.max(2, math.floor(len / 1.3))
	local side = flatDir.Unit:Cross(Vector3.yAxis)
	for i = 0, count do
		local t = i / count
		local sag = math.sin(t * math.pi) * math.min(2.5, len * 0.08)
		local p = a:Lerp(b, t) - Vector3.new(0, sag, 0)
		part({
			Size = Vector3.new(4.5, 0.35, 1),
			CFrame = CFrame.lookAt(p, p + flatDir) ,
			Material = Enum.Material.WoodPlanks,
			Color = Color3.fromRGB(120, 88, 60),
		}).Parent = model
	end
	for _, s in { -1, 1 } do
		local off = side * 2.3 * s + Vector3.new(0, 2.6, 0)
		beam(a + off, b + off, 0.2, { Material = Enum.Material.Fabric, Color = Color3.fromRGB(176, 140, 90), CanCollide = false }).Parent = model
		for _, e in { a, b } do
			beam(e + side * 2.3 * s - Vector3.new(0, 1, 0), e + off + Vector3.new(0, 0.4, 0), 0.5, { Material = Enum.Material.Wood, Color = Color3.fromRGB(90, 68, 50) }).Parent = model
		end
	end
	return model
end

function Models.Lantern(pos)
	local model = Instance.new("Model")
	model.Name = "Lantern"
	beam(pos - Vector3.new(0, 1, 0), pos + Vector3.new(0, 4, 0), 0.35, { Material = Enum.Material.Wood, Color = Color3.fromRGB(70, 52, 40) }).Parent = model
	local lamp = part({ Size = Vector3.new(0.9, 1.2, 0.9), Position = pos + Vector3.new(0, 4.5, 0), Material = Enum.Material.Neon, Color = Color3.fromRGB(255, 200, 120), CanCollide = false })
	lamp.Parent = model
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 180, 110)
	light.Range = 14
	light.Brightness = 1.5
	light.Parent = lamp
	CollectionService:AddTag(light, "FlickerLight")
	return model
end

------------------------------------------------------------------ Campfire

function Models.Campfire(pos, rng, index)
	local model = Instance.new("Model")
	model.Name = "Campfire_" .. tostring(index)

	-- ash bed with glowing embers
	part({
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.3, 4.6, 4.6),
		CFrame = CFrame.new(pos + Vector3.new(0, 0.05, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		Material = Enum.Material.Ground,
		Color = Color3.fromRGB(46, 42, 40),
		CanCollide = false,
	}).Parent = model
	for _ = 1, 10 do
		local a = rng:NextNumber(0, math.pi * 2)
		local r = rng:NextNumber(0, 1.5)
		part({
			Size = Vector3.new(rng:NextNumber(0.25, 0.5), 0.18, rng:NextNumber(0.25, 0.5)),
			CFrame = CFrame.new(pos + Vector3.new(math.cos(a) * r, 0.22, math.sin(a) * r)) * CFrame.Angles(0, rng:NextNumber(0, 3), 0),
			Material = Enum.Material.Neon,
			Color = Color3.fromRGB(255, rng:NextInteger(80, 140), 30),
			CanCollide = false,
			CastShadow = false,
		}).Parent = model
	end

	-- ring of rough stones
	local stones = rng:NextInteger(9, 11)
	for i = 1, stones do
		local a = (i / stones) * math.pi * 2 + rng:NextNumber(-0.12, 0.12)
		Models.Rock(pos + Vector3.new(math.cos(a) * 2.7, 0.2, math.sin(a) * 2.7), rng, rng:NextNumber(0.8, 1.15), Color3.fromRGB(104, 100, 96), Enum.Material.Slate).Parent = model
	end

	-- teepee of split logs, charred where they meet the fire
	local logs = 6
	for i = 1, logs do
		local a = (i / logs) * math.pi * 2 + rng:NextNumber(-0.2, 0.2)
		local foot = pos + Vector3.new(math.cos(a) * 1.5, 0.15, math.sin(a) * 1.5)
		local apex = pos + Vector3.new(math.cos(a) * 0.15, 2.1, math.sin(a) * 0.15)
		beam(foot, foot:Lerp(apex, 0.6), 0.36, { Material = Enum.Material.Wood, Color = vary(Color3.fromRGB(96, 68, 46), rng, 0.04), CanCollide = false }).Parent = model
		beam(foot:Lerp(apex, 0.6), apex, 0.32, { Material = Enum.Material.Wood, Color = Color3.fromRGB(34, 28, 26), CanCollide = false }).Parent = model
	end

	-- flames are particles: layered, flickering and lit
	local core = part({
		Size = Vector3.new(1.4, 0.4, 1.4),
		Position = pos + Vector3.new(0, 0.6, 0),
		Transparency = 1,
		CanCollide = false,
		CanQuery = false,
	})
	core.Name = "FireCore"
	core.Parent = model
	local FIRE = "rbxasset://textures/particles/fire_main.dds"
	local flames = Instance.new("ParticleEmitter")
	flames.Name = "Flames"
	flames.Texture = FIRE
	flames.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 214, 120)),
		ColorSequenceKeypoint.new(0.4, Color3.fromRGB(255, 130, 40)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(180, 40, 20)),
	})
	flames.LightEmission = 1
	flames.LightInfluence = 0
	flames.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.5), NumberSequenceKeypoint.new(0.5, 1.1), NumberSequenceKeypoint.new(1, 0.15) })
	flames.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(0.6, 0.45), NumberSequenceKeypoint.new(1, 1) })
	flames.Lifetime = NumberRange.new(0.6, 1.1)
	flames.Rate = 45
	flames.Speed = NumberRange.new(2.5, 4.5)
	flames.SpreadAngle = Vector2.new(10, 10)
	flames.Acceleration = Vector3.new(0, 3, 0)
	flames.Rotation = NumberRange.new(0, 360)
	flames.RotSpeed = NumberRange.new(-50, 50)
	flames.Shape = Enum.ParticleEmitterShape.Box
	flames.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	flames.Parent = core
	local inner = flames:Clone()
	inner.Name = "Core"
	inner.Color = ColorSequence.new(Color3.fromRGB(255, 244, 200), Color3.fromRGB(255, 170, 70))
	inner.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.9), NumberSequenceKeypoint.new(1, 0.1) })
	inner.Lifetime = NumberRange.new(0.35, 0.6)
	inner.Rate = 30
	inner.Speed = NumberRange.new(1.5, 3)
	inner.Parent = core

	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 160, 80)
	light.Range = 26
	light.Brightness = 2.4
	light.Shadows = true
	light.Parent = core
	CollectionService:AddTag(light, "FlickerLight")
	local sparks = Instance.new("ParticleEmitter")
	sparks.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	sparks.Color = ColorSequence.new(Color3.fromRGB(255, 190, 90), Color3.fromRGB(255, 90, 30))
	sparks.LightEmission = 1
	sparks.Size = NumberSequence.new(0.15, 0.03)
	sparks.Rate = 6
	sparks.Lifetime = NumberRange.new(1.5, 3)
	sparks.Speed = NumberRange.new(4, 8)
	sparks.SpreadAngle = Vector2.new(25, 25)
	sparks.Acceleration = Vector3.new(0.6, 2, 0)
	sparks.Parent = core
	local smoke = Instance.new("ParticleEmitter")
	smoke.Texture = "rbxasset://textures/particles/smoke_main.dds"
	smoke.Color = ColorSequence.new(Color3.fromRGB(110, 106, 102))
	smoke.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.25, 0.8), NumberSequenceKeypoint.new(1, 1) })
	smoke.Size = NumberSequence.new(2, 9)
	smoke.Rate = 3
	smoke.Lifetime = NumberRange.new(5, 8)
	smoke.Speed = NumberRange.new(3, 6)
	smoke.Acceleration = Vector3.new(0.8, 0, 0)
	smoke.Parent = core

	-- somewhere to sit: a stone seat and a cut log with pale end rings
	local seatA = rng:NextNumber(0, math.pi * 2)
	Models.Rock(pos + Vector3.new(math.cos(seatA) * 6, 0.3, math.sin(seatA) * 6), rng, 2.2, Color3.fromRGB(110, 106, 100), Enum.Material.Slate).Parent = model
	local logA = seatA + math.pi + rng:NextNumber(-0.6, 0.6)
	local c = pos + Vector3.new(math.cos(logA) * 6, 0.55, math.sin(logA) * 6)
	local side = Vector3.new(-math.sin(logA), 0, math.cos(logA)) * 2.4
	beam(c - side, c + side, 1.1, { Material = Enum.Material.Wood, Color = Color3.fromRGB(84, 62, 44) }).Parent = model
	for _, e in { c - side, c + side } do
		local ring = beam(e - side.Unit * 0.06, e + side.Unit * 0.06, 1.12, { Material = Enum.Material.Wood, Color = Color3.fromRGB(184, 146, 102), CanCollide = false })
		ring.Parent = model
	end

	CollectionService:AddTag(model, "Campfire")
	return model
end

------------------------------------------------------------------ Summit beacon

function Models.Beacon(pos)
	local model = Instance.new("Model")
	model.Name = "SummitBeacon"
	local stone = Color3.fromRGB(70, 68, 72)
	part({ Size = Vector3.new(10, 2, 10), Position = pos + Vector3.new(0, 0.5, 0), Material = Enum.Material.Slate, Color = stone }).Parent = model
	part({ Size = Vector3.new(4, 14, 4), Position = pos + Vector3.new(0, 8, 0), Material = Enum.Material.Slate, Color = stone }).Parent = model
	local bowl = part({
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(1.5, 8, 8),
		CFrame = CFrame.new(pos + Vector3.new(0, 15.6, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		Material = Enum.Material.Metal,
		Color = Color3.fromRGB(60, 50, 40),
	})
	bowl.Parent = model
	local flame = part({
		Shape = Enum.PartType.Ball,
		Size = Vector3.new(4, 4, 4),
		Position = pos + Vector3.new(0, 17.5, 0),
		Material = Enum.Material.Neon,
		Color = Color3.fromRGB(255, 190, 90),
		CanCollide = false,
		Transparency = 0.2,
	})
	flame.Name = "Flame"
	flame.Parent = model
	local fire = Instance.new("Fire")
	fire.Size = 12
	fire.Heat = 18
	fire.Color = Color3.fromRGB(255, 190, 90)
	fire.SecondaryColor = Color3.fromRGB(255, 90, 30)
	fire.Parent = flame
	local light = Instance.new("PointLight")
	light.Range = 60
	light.Brightness = 3
	light.Color = Color3.fromRGB(255, 196, 120)
	light.Parent = flame
	-- standing stones
	for i = 1, 7 do
		local a = (i / 7) * math.pi * 2
		local h = 5 + (i % 3) * 2
		part({
			Size = Vector3.new(2.4, h, 1.6),
			CFrame = CFrame.new(pos + Vector3.new(math.cos(a) * 14, h / 2 - 0.5, math.sin(a) * 14)) * CFrame.Angles(0, -a, math.rad((i % 2 == 0) and 6 or -5)),
			Material = Enum.Material.Slate,
			Color = Color3.fromRGB(84, 82, 88),
		}).Parent = model
	end
	-- flag
	beam(pos + Vector3.new(4.5, 1, 4.5), pos + Vector3.new(4.5, 22, 4.5), 0.35, { Material = Enum.Material.Wood, Color = Color3.fromRGB(90, 70, 50) }).Parent = model
	part({
		Size = Vector3.new(0.15, 3.6, 6),
		Position = pos + Vector3.new(4.5, 20, 7.6),
		Material = Enum.Material.Fabric,
		Color = Color3.fromRGB(200, 50, 46),
		CanCollide = false,
	}).Parent = model
	return model
end

------------------------------------------------------------------ Lobby dock

function Models.Dock(startZ, endZ, deckY)
	local model = Instance.new("Model")
	model.Name = "Dock"
	local wood = Color3.fromRGB(112, 84, 60)
	local length = endZ - startZ
	part({
		Size = Vector3.new(14, 1, length),
		Position = Vector3.new(0, deckY, (startZ + endZ) / 2),
		Material = Enum.Material.WoodPlanks,
		Color = wood,
	}).Parent = model
	-- plaza at the end
	local plazaZ = endZ + 22
	part({
		Size = Vector3.new(48, 1, 44),
		Position = Vector3.new(0, deckY, plazaZ),
		Material = Enum.Material.WoodPlanks,
		Color = wood,
	}).Parent = model
	for z = startZ + 6, endZ + 42, 12 do
		for _, x in { -7, 7 } do
			local px = x
			if z > endZ then
				px = x * 3.3
			end
			beam(Vector3.new(px, deckY - 30, z), Vector3.new(px, deckY + 1.6, z), 1.2, { Material = Enum.Material.Wood, Color = Color3.fromRGB(80, 62, 46) }).Parent = model
		end
	end
	-- lanterns
	for z = startZ + 12, endZ + 40, 24 do
		for _, x in { -6.6, 6.6 } do
			local px = x
			if z > endZ then
				px = x * 3.4
			end
			beam(Vector3.new(px, deckY, z), Vector3.new(px, deckY + 7, z), 0.4, { Material = Enum.Material.Wood, Color = Color3.fromRGB(60, 46, 36) }).Parent = model
			local lamp = part({
				Size = Vector3.new(1, 1.4, 1),
				Position = Vector3.new(px, deckY + 7.6, z),
				Material = Enum.Material.Neon,
				Color = Color3.fromRGB(255, 196, 120),
				CanCollide = false,
			})
			lamp.Parent = model
			local light = Instance.new("PointLight")
			light.Range = 16
			light.Brightness = 1.6
			light.Color = Color3.fromRGB(255, 180, 110)
			light.Parent = lamp
			CollectionService:AddTag(light, "FlickerLight")
		end
	end
	-- title sign
	local board = part({
		Size = Vector3.new(26, 8, 1),
		Position = Vector3.new(0, deckY + 9, endZ + 43),
		Material = Enum.Material.WoodPlanks,
		Color = Color3.fromRGB(70, 52, 38),
	})
	board.CFrame = CFrame.lookAt(board.Position, board.Position + Vector3.new(0, 0, -1))
	board.Parent = model
	for _, x in { -11, 11 } do
		beam(Vector3.new(x, deckY, endZ + 43), Vector3.new(x, deckY + 13, endZ + 43), 0.8, { Material = Enum.Material.Wood, Color = Color3.fromRGB(60, 46, 36) }).Parent = model
	end
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.LightInfluence = 0.6
	gui.Parent = board
	local title = Instance.new("TextLabel")
	title.BackgroundTransparency = 1
	title.Size = UDim2.fromScale(1, 0.62)
	title.Font = Enum.Font.Merriweather
	title.TextScaled = true
	title.Text = "PVPEAK"
	title.TextColor3 = Color3.fromRGB(255, 226, 170)
	title.Parent = gui
	local sub = Instance.new("TextLabel")
	sub.BackgroundTransparency = 1
	sub.Position = UDim2.fromScale(0.08, 0.62)
	sub.Size = UDim2.fromScale(0.84, 0.28)
	sub.Font = Enum.Font.GothamMedium
	sub.TextScaled = true
	sub.Text = "first to the peak wins. everyone else is in your way."
	sub.TextColor3 = Color3.fromRGB(230, 210, 180)
	sub.Parent = gui

	local spawn = Instance.new("SpawnLocation")
	spawn.Size = Vector3.new(10, 1, 10)
	spawn.Position = Vector3.new(0, deckY + 0.05, plazaZ)
	spawn.Anchored = true
	spawn.Transparency = 1
	spawn.CanCollide = false
	spawn.Neutral = true
	spawn.Duration = 0
	spawn.Parent = model
	for _, d in spawn:GetChildren() do
		if d:IsA("Decal") then
			d:Destroy()
		end
	end
	return model, CFrame.new(0, deckY + 4, plazaZ) * CFrame.Angles(0, 0, 0)
end

return Models
