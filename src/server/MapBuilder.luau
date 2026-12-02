--!nocheck
-- Builds the island and the mountain out of smooth terrain from a seed.
-- Same seed = same mountain. With Config.DailyMap the seed changes every 24h.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Zones = require(Shared.Zones)
local Models = require(script.Parent.Models)

local MapBuilder = {}

local TAU = math.pi * 2

local function getFolder(parent, name)
	local f = parent:FindFirstChild(name)
	if not f then
		f = Instance.new("Folder")
		f.Name = name
		f.Parent = parent
	end
	return f
end

local function dirOf(angle)
	return Vector3.new(math.cos(angle), 0, math.sin(angle))
end

function MapBuilder.Build(seed)
	local rng = Random.new(seed)
	local T = workspace.Terrain
	local M = Config.Map
	T:Clear()

	-- Terrain palette
	local colors = {
		[Enum.Material.Grass] = Color3.fromRGB(104, 132, 64),
		[Enum.Material.LeafyGrass] = Color3.fromRGB(66, 98, 50),
		[Enum.Material.Sand] = Color3.fromRGB(222, 204, 160),
		[Enum.Material.Sandstone] = Color3.fromRGB(196, 156, 116),
		[Enum.Material.Limestone] = Color3.fromRGB(214, 196, 166),
		[Enum.Material.Rock] = Color3.fromRGB(96, 100, 94),
		[Enum.Material.Mud] = Color3.fromRGB(78, 64, 50),
		[Enum.Material.Slate] = Color3.fromRGB(92, 98, 108),
		[Enum.Material.Snow] = Color3.fromRGB(236, 242, 250),
		[Enum.Material.Ice] = Color3.fromRGB(168, 206, 228),
		[Enum.Material.Basalt] = Color3.fromRGB(48, 44, 46),
		[Enum.Material.Ground] = Color3.fromRGB(92, 86, 84),
		[Enum.Material.CrackedLava] = Color3.fromRGB(236, 104, 40),
	}
	for mat, color in colors do
		pcall(function()
			T:SetMaterialColor(mat, color)
		end)
	end
	pcall(function()
		T.WaterColor = Color3.fromRGB(28, 112, 122)
		T.WaterReflectance = 0.6
		T.WaterTransparency = 0.4
		T.WaterWaveSize = 0.22
		T.WaterWaveSpeed = 12
	end)
	pcall(function()
		T.Decoration = true
	end)
	local clouds = T:FindFirstChildOfClass("Clouds") or Instance.new("Clouds")
	clouds.Cover = 0.58
	clouds.Density = 0.55
	clouds.Color = Color3.fromRGB(255, 250, 245)
	clouds.Parent = T

	local mapFolder = getFolder(workspace, "Map")
	mapFolder:ClearAllChildren()
	local decor = getFolder(mapFolder, "Decor")
	local hazards = getFolder(mapFolder, "Hazards")
	local camps = getFolder(mapFolder, "Campfires")
	getFolder(workspace, "Pickups")
	getFolder(workspace, "RoundObjects")
	getFolder(workspace, "Effects")

	------------------------------------------------------------ Sea and island
	local water = M.WaterLevel
	T:FillBlock(CFrame.new(0, water - 18, 0), Vector3.new(2400, 36, 2400), Enum.Material.Water)
	T:FillBlock(CFrame.new(0, water - 40, 0), Vector3.new(2400, 8, 2400), Enum.Material.Sand)
	T:FillCylinder(CFrame.new(0, water - 20, 0), 40, 560, Enum.Material.Sand)
	T:FillCylinder(CFrame.new(0, water - 18, 0), 40, 505, Enum.Material.Sand)
	T:FillCylinder(CFrame.new(0, M.BaseY - 20, 0), 40, 470, Enum.Material.Sand)
	T:FillCylinder(CFrame.new(0, M.BaseY - 1.5, 0), 3, 425, Enum.Material.Grass)
	for i = 1, 40 do
		local a = rng:NextNumber(0, TAU)
		local r = rng:NextNumber(430, 485)
		local p = dirOf(a) * r
		T:FillBall(Vector3.new(p.X, M.BaseY - rng:NextNumber(4, 7), p.Z), rng:NextNumber(8, 16), Enum.Material.Sand)
	end
	-- jungle ring around the foot of the mountain (the beach stays outside it)
	T:FillCylinder(CFrame.new(0, M.BaseY - 1.5, 0), 3, 402, Enum.Material.LeafyGrass)
	for _ = 1, 30 do
		local p = dirOf(rng:NextNumber(0, TAU)) * rng:NextNumber(330, 395)
		T:FillBall(Vector3.new(p.X, M.BaseY - 4, p.Z), rng:NextNumber(5, 9), Enum.Material.Mud)
		T:FillBall(Vector3.new(p.X, M.BaseY - 3.5, p.Z), rng:NextNumber(4, 7), Enum.Material.LeafyGrass)
	end
	-- dirt trail from the start line to the cliffs
	T:FillBlock(CFrame.new(0, M.BaseY - 1.5, 372), Vector3.new(8, 3, 110), Enum.Material.Mud)
	-- shallow ponds
	local ponds = {}
	for _ = 1, 30 do
		if #ponds >= 7 then
			break
		end
		local a = rng:NextNumber(0, TAU)
		local p = dirOf(a) * rng:NextNumber(340, 392)
		local r = rng:NextNumber(9, 15)
		local ok = math.abs(p.X) > r + 8 or p.Z < 0
		for _, other in ponds do
			if (other.Center - p).Magnitude < other.Radius + r + 12 then
				ok = false
			end
		end
		if ok then
			T:FillCylinder(CFrame.new(p.X, M.BaseY - 1, p.Z), 5, r + 2, Enum.Material.Air)
			T:FillCylinder(CFrame.new(p.X, M.BaseY - 4.5, p.Z), 2, r + 3, Enum.Material.Mud)
			T:FillCylinder(CFrame.new(p.X, M.BaseY - 2.4, p.Z), 2.2, r, Enum.Material.Water)
			table.insert(ponds, { Center = Vector3.new(p.X, M.BaseY - 1.3, p.Z), Radius = r })
		end
	end

	------------------------------------------------------------ Mountain tiers
	local tiers = {}
	local prev = { Center = Vector3.zero, Radius = 470, Top = M.BaseY }
	for i = 1, M.Tiers do
		local t = i / M.Tiers
		local top = M.BaseY + (M.PeakY - M.BaseY) * t
		if i < M.Tiers then
			top += rng:NextNumber(-7, 7)
		end
		local radius = 34 + 290 * (1 - t) ^ 0.85
		local gap = prev.Radius - radius
		local offMax = if i == 1 then 0 else math.max(0, gap * 0.45)
		local center = prev.Center + dirOf(rng:NextNumber(0, TAU)) * rng:NextNumber(0, offMax)
		local zone = Zones.GetZoneForY(top - 6)
		local bottom = prev.Top - 12
		local h = top - bottom
		T:FillCylinder(CFrame.new(center.X, (top + bottom) / 2, center.Z), h, radius, zone.Wall)
		T:FillCylinder(CFrame.new(center.X, top - 2, center.Z), 4, radius - 1.5, zone.Floor)
		local tier = { Index = i, Center = center, Radius = radius, Top = top, Bottom = bottom, Zone = zone, PrevTop = prev.Top }
		tiers[i] = tier
		prev = tier
	end

	-- Wall detail: lumps (handholds), shelves (rest spots), alcoves and mounds
	for i, tier in tiers do
		local zone = tier.Zone
		local wallH = tier.Top - tier.PrevTop
		local circ = TAU * tier.Radius
		local function wallMat()
			if zone.Alt and rng:NextNumber() < zone.AltChance then
				return zone.Alt
			end
			return zone.Wall
		end
		local lumps = math.clamp(math.floor(circ * wallH / 240), 24, 220)
		for _ = 1, lumps do
			local d = dirOf(rng:NextNumber(0, TAU))
			local y = rng:NextNumber(tier.PrevTop - 2, tier.Top - 3)
			local p = tier.Center + d * (tier.Radius + rng:NextNumber(-2.5, 1.5))
			T:FillBall(Vector3.new(p.X, y, p.Z), rng:NextNumber(3.5, 9), wallMat())
		end
		local shelves = math.max(6, math.floor(circ / 40))
		for _ = 1, shelves do
			local a = rng:NextNumber(0, TAU)
			local d = dirOf(a)
			local y = rng:NextNumber(tier.PrevTop + 10, tier.Top - 9)
			local p = tier.Center + d * (tier.Radius + 1.5)
			local pos = Vector3.new(p.X, y, p.Z)
			T:FillBlock(CFrame.lookAt(pos, pos + d), Vector3.new(rng:NextNumber(5, 9), 2.5, 5), zone.Wall)
		end
		for _ = 1, 2 do
			local d = dirOf(rng:NextNumber(0, TAU))
			local y = rng:NextNumber(tier.PrevTop + 8, tier.Top - 12)
			local p = tier.Center + d * (tier.Radius - 1)
			T:FillBall(Vector3.new(p.X, y, p.Z), 5.5, Enum.Material.Air)
		end
		if i > 1 then
			for _ = 1, 2 do
				local d = dirOf(rng:NextNumber(0, TAU))
				local R = math.max(8, wallH * 0.7)
				local p = tier.Center + d * (tier.Radius + R * 0.15)
				T:FillBall(Vector3.new(p.X, tier.PrevTop - R * 0.3, p.Z), R, zone.Wall)
			end
		end
	end

	------------------------------------------------------------ Overhangs, chimneys and spires
	local chimneys = {}
	local spires = {}
	for i, tier in tiers do
		if i == 1 or i == #tiers then
			continue
		end
		local zone = tier.Zone
		-- overhangs: slabs jutting out under the lip of the ledge
		for _ = 1, 3 do
			local d = dirOf(rng:NextNumber(0, TAU))
			local p = tier.Center + d * (tier.Radius + 2.5)
			local pos = Vector3.new(p.X, tier.Top - 3.5, p.Z)
			T:FillBlock(CFrame.lookAt(pos, pos + d), Vector3.new(rng:NextNumber(10, 16), 4, 8), zone.Wall)
		end
		-- small cave at the foot of the cliff: either a loot stash or a hidden passage up
		if rng:NextNumber() < 0.3 then
			local d = dirOf(rng:NextNumber(0, TAU))
			local y = tier.PrevTop + 4
			local m = tier.Center + d * (tier.Radius + 2)
			local b = tier.Center + d * (tier.Radius - 10)
			local mouth = Vector3.new(m.X, y, m.Z)
			local back = Vector3.new(b.X, y, b.Z)
			for k = 0, 6 do
				T:FillBall(mouth:Lerp(back, k / 6), 4.2, Enum.Material.Air)
			end
			T:FillBall(back + Vector3.new(0, 1.5, 0), 6.5, Enum.Material.Air)
			local floorCenter = mouth:Lerp(back, 0.65) - Vector3.new(0, 5, 0)
			T:FillBlock(CFrame.lookAt(floorCenter, floorCenter + d), Vector3.new(9, 2, 24), zone.Wall)
			local passage = rng:NextNumber() < 0.5
			if passage then
				local top = tier.Center + d * (tier.Radius - 6)
				local to = Vector3.new(top.X, tier.Top + 2, top.Z)
				local from = back + Vector3.new(0, 3, 0)
				local steps = math.ceil((to - from).Magnitude / 2.5)
				for k = 0, steps do
					T:FillBall(from:Lerp(to, k / steps), 3.4, Enum.Material.Air)
				end
			end
			table.insert(chimneys, { Mouth = mouth, Back = back, Dir = d, Passage = passage, Tier = i })
		end
		-- rock spire next to the cliff, linked to the ledge above by a rope bridge
		if i % 2 == 0 and rng:NextNumber() < 0.75 then
			local d = dirOf(rng:NextNumber(0, TAU))
			local c = tier.Center + d * (tier.Radius + 10)
			local base = tier.PrevTop - 6
			local top = tier.Top + rng:NextNumber(4, 10)
			T:FillCylinder(CFrame.new(c.X, (base + top) / 2, c.Z), top - base, 5.5, zone.Wall)
			T:FillCylinder(CFrame.new(c.X, top - 1.5, c.Z), 3, 5, zone.Floor)
			for _ = 1, 10 do
				local dd = dirOf(rng:NextNumber(0, TAU))
				T:FillBall(Vector3.new(c.X + dd.X * 5.5, rng:NextNumber(base + 4, top - 3), c.Z + dd.Z * 5.5), rng:NextNumber(2, 3.5), zone.Wall)
			end
			table.insert(spires, { Center = c, Top = top, Tier = i, Dir = d })
		end
	end

	------------------------------------------------------------ Ledge sampling
	local include = RaycastParams.new()
	include.FilterType = Enum.RaycastFilterType.Include
	include.FilterDescendantsInstances = { T }
	include.IgnoreWater = true

	local function ledgePoint(i, angle, frac)
		local tier = tiers[i]
		local nextT = tiers[i + 1]
		local d = dirOf(angle)
		local outer = tier.Center + d * (tier.Radius - 3)
		local inner = if nextT then nextT.Center + d * (nextT.Radius + 4) else tier.Center
		local p = inner:Lerp(outer, frac)
		local res = workspace:Raycast(Vector3.new(p.X, tier.Top + 40, p.Z), Vector3.new(0, -90, 0), include)
		if res and math.abs(res.Position.Y - tier.Top) < 14 and res.Normal.Y > 0.7 then
			return res.Position, res.Normal
		end
		return nil
	end

	local function findLedge(i, tries, fracMin, fracMax, angle)
		for _ = 1, tries do
			local a = angle or rng:NextNumber(0, TAU)
			if angle then
				a += rng:NextNumber(-0.6, 0.6)
			end
			local p = ledgePoint(i, a, rng:NextNumber(fracMin, fracMax))
			if p then
				return p
			end
		end
		return nil
	end

	local function islandPoint(rMin, rMax, avoidDock)
		for _ = 1, 10 do
			local a = rng:NextNumber(0, TAU)
			local r = rng:NextNumber(rMin, rMax)
			local p = dirOf(a) * r
			if not (avoidDock and math.abs(p.X) < 26 and p.Z > 380) then
				local res = workspace:Raycast(Vector3.new(p.X, M.BaseY + 60, p.Z), Vector3.new(0, -100, 0), include)
				if res and res.Position.Y > water + 0.5 and res.Normal.Y > 0.6 then
					return res.Position
				end
			end
		end
		return nil
	end

	------------------------------------------------------------ Wait for the new terrain to become solid
	-- Freshly filled terrain is not detectable by raycasts right away. Every placement below
	-- (trees, loot, campfires, caves) relies on raycasts, so wait until the terrain answers.
	local probes = { Vector3.new(0, M.BaseY + 60, 455), Vector3.new(0, M.BaseY + 60, 360) }
	for _, tier in tiers do
		table.insert(probes, Vector3.new(tier.Center.X, M.PeakY + 200, tier.Center.Z))
	end
	local started = os.clock()
	local ready = false
	while os.clock() - started < 20 do
		ready = true
		for _, p in probes do
			if not workspace:Raycast(p, Vector3.new(0, -(p.Y + 100), 0), include) then
				ready = false
				break
			end
		end
		if ready then
			break
		end
		RunService.Heartbeat:Wait()
	end
	task.wait(1)
	print(string.format("[PVPEAK] Terrain ready: %s after %.1fs", tostring(ready), os.clock() - started))

	------------------------------------------------------------ Floor patches
	for i, tier in tiers do
		local id = tier.Zone.Id
		local patchMat = if id == "Shore" then Enum.Material.Sand elseif id == "Jungle" then Enum.Material.Mud elseif id == "Alpine" then Enum.Material.Glacier elseif id == "Caldera" then Enum.Material.CrackedLava else Enum.Material.Rock
		for _ = 1, 4 do
			local p = findLedge(i, 3, 0.2, 0.9)
			if p then
				T:FillBall(p - Vector3.new(0, 3, 0), rng:NextNumber(4, 8), patchMat)
			end
		end
	end

	------------------------------------------------------------ Campfires
	local campfires = {}
	local southAngle = math.pi / 2 -- +Z, towards the dock
	local startCampPos = Vector3.new(0, M.BaseY, 452)
	do
		local res = workspace:Raycast(startCampPos + Vector3.new(0, 50, 0), Vector3.new(0, -100, 0), include)
		if res then
			startCampPos = res.Position
		end
		local m = Models.Campfire(startCampPos, rng, 0)
		m.Parent = camps
		table.insert(campfires, { Index = 0, Position = startCampPos, ZoneId = "Shore" })
	end
	for zi = 2, 4 do
		local zone = Zones.List[zi]
		for i, tier in tiers do
			if tier.Zone.Id == zone.Id and i < #tiers then
				local p = findLedge(i, 30, 0.35, 0.7, southAngle) or findLedge(i, 30, 0.3, 0.8)
				if p then
					local m = Models.Campfire(p, rng, #campfires)
					m.Parent = camps
					table.insert(campfires, { Index = #campfires, Position = p, ZoneId = zone.Id })
				end
				break
			end
		end
	end

	local function nearCampfire(p, r)
		for _, c in campfires do
			if (c.Position - p).Magnitude < r then
				return true
			end
		end
		return false
	end

	------------------------------------------------------------ Decor & hazards
	local function nearPond(p, margin)
		for _, pond in ponds do
			if (Vector3.new(p.X, 0, p.Z) - Vector3.new(pond.Center.X, 0, pond.Center.Z)).Magnitude < pond.Radius + margin then
				return true
			end
		end
		return false
	end
	local function onTrail(p)
		return math.abs(p.X) < 9 and p.Z > 315 and p.Z < 430
	end
	-- beach palms
	for _ = 1, 40 do
		local p = islandPoint(428, 484, true)
		if p and not nearCampfire(p, 14) then
			Models.Palm(p, rng).Parent = decor
		end
	end
	-- jungle ring
	for _ = 1, 34 do
		local p = islandPoint(332, 398, false)
		if p and not nearPond(p, 4) and not onTrail(p) then
			Models.JungleTree(p, rng).Parent = decor
		end
	end
	for _ = 1, 45 do
		local p = islandPoint(330, 420, false)
		if p and not onTrail(p) then
			Models.Bush(p, rng).Parent = decor
		end
	end
	for _ = 1, 60 do
		local p = islandPoint(330, 410, false)
		if p and not onTrail(p) then
			Models.Fern(p, rng).Parent = decor
		end
	end
	for _ = 1, 8 do
		local p = islandPoint(330, 390, false)
		if p then
			Models.GlowMushrooms(p, rng).Parent = decor
		end
	end
	for _, pond in ponds do
		for _ = 1, rng:NextInteger(3, 6) do
			local a = rng:NextNumber(0, TAU)
			Models.LilyPad(pond.Center + dirOf(a) * rng:NextNumber(0, pond.Radius - 2), rng).Parent = decor
		end
		for _ = 1, rng:NextInteger(2, 4) do
			local a = rng:NextNumber(0, TAU)
			Models.Reeds(pond.Center + dirOf(a) * (pond.Radius - 0.5) - Vector3.new(0, 0.6, 0), rng).Parent = decor
		end
	end
	-- loot caches hidden in the jungle ring
	local cacheSpots = {}
	for _ = 1, 30 do
		if #cacheSpots >= 7 then
			break
		end
		local p = islandPoint(335, 395, false)
		if p and not nearPond(p, 6) and not onTrail(p) then
			local tooClose = false
			for _, c in cacheSpots do
				if (c.Position - p).Magnitude < 60 then
					tooClose = true
				end
			end
			if not tooClose then
				Models.LootCache(p, rng).Parent = decor
				table.insert(cacheSpots, { Position = p, Count = 3 })
			end
		end
	end

	local hazardSpots = { Caldera = {} }
	for i, tier in tiers do
		if i == #tiers then
			continue
		end
		local id = tier.Zone.Id
		local function spot(fmin, fmax)
			local p = findLedge(i, 4, fmin or 0.15, fmax or 0.9)
			if p and not nearCampfire(p, 12) then
				return p
			end
			return nil
		end
		if id == "Shore" then
			for _ = 1, 9 do
				local p = spot()
				if p then
					Models.Palm(p, rng).Parent = decor
				end
			end
			for _ = 1, 5 do
				local p = spot()
				if p then
					Models.Bush(p, rng).Parent = decor
				end
			end
		elseif id == "Jungle" then
			for _ = 1, 8 do
				local p = spot(0.3, 0.9)
				if p then
					Models.JungleTree(p, rng).Parent = decor
				end
			end
			for _ = 1, 10 do
				local p = spot()
				if p then
					Models.Bush(p, rng).Parent = decor
				end
			end
			for _ = 1, 6 do
				local p = spot(0.05, 0.4)
				if p then
					Models.Thorns(p, rng).Parent = hazards
				end
			end
			for _ = 1, 5 do
				local p = spot(0.1, 0.6)
				if p then
					Models.GlowMushrooms(p, rng).Parent = decor
				end
			end
			-- thorns growing out of the cliff faces
			for _ = 1, 7 do
				local d = dirOf(rng:NextNumber(0, TAU))
				local y = rng:NextNumber(tier.PrevTop + 6, tier.Top - 6)
				local origin = tier.Center + d * (tier.Radius + 30)
				local res = workspace:Raycast(Vector3.new(origin.X, y, origin.Z), -d * 50, include)
				if res then
					Models.Thorns(res.Position - res.Normal * 0.8, rng, res.Normal).Parent = hazards
				end
			end
		elseif id == "Alpine" then
			for _ = 1, 9 do
				local p = spot(0.25, 0.9)
				if p then
					Models.Pine(p, rng, true).Parent = decor
				end
			end
			for _ = 1, 4 do
				local p = spot(0.05, 0.5)
				if p then
					Models.Crystals(p, rng).Parent = decor
				end
			end
		elseif id == "Caldera" then
			for _ = 1, 5 do
				local p = spot()
				if p then
					Models.DeadTree(p, rng).Parent = decor
				end
			end
			for _ = 1, 3 do
				local p = spot(0.3, 0.8)
				if p then
					Models.LavaPool(p, rng).Parent = hazards
				end
			end
			for _ = 1, 4 do
				local p = spot()
				if p then
					table.insert(hazardSpots.Caldera, p)
				end
			end
		end
	end

	------------------------------------------------------------ Item spots
	local itemSpots = {}
	for i, tier in tiers do
		if i == #tiers then
			continue
		end
		for _ = 1, 3 do
			local p = findLedge(i, 4, 0.2, 0.85)
			if p then
				table.insert(itemSpots, { Position = p, ZoneId = tier.Zone.Id })
			end
		end
	end
	for _ = 1, 5 do
		local a = southAngle + rng:NextNumber(-0.9, 0.9)
		local p = dirOf(a) * rng:NextNumber(345, 420)
		local res = workspace:Raycast(Vector3.new(p.X, M.BaseY + 60, p.Z), Vector3.new(0, -100, 0), include)
		if res then
			table.insert(itemSpots, { Position = res.Position, ZoneId = "Shore" })
		end
	end
	local campSpots = {}
	for _, c in campfires do
		for k = 1, 2 do
			local a = rng:NextNumber(0, TAU)
			local p = c.Position + dirOf(a) * 7
			local res = workspace:Raycast(p + Vector3.new(0, 10, 0), Vector3.new(0, -25, 0), include)
			if res then
				table.insert(campSpots, { Position = res.Position, ZoneId = c.ZoneId })
			end
		end
	end

	------------------------------------------------------------ Summit
	local last = tiers[#tiers]
	local summitPos = Vector3.new(last.Center.X, last.Top, last.Center.Z)
	do
		local res = workspace:Raycast(summitPos + Vector3.new(0, 60, 0), Vector3.new(0, -120, 0), include)
		if res then
			summitPos = res.Position
		end
		Models.Beacon(summitPos).Parent = mapFolder
	end

	------------------------------------------------------------ Bridges, chimney lanterns, waterfalls and lava falls
	for _, sp in spires do
		local tier = tiers[sp.Tier]
		local from = Vector3.new(sp.Center.X, sp.Top, sp.Center.Z) - sp.Dir * 4.2
		local topRes = workspace:Raycast(Vector3.new(from.X, sp.Top + 20, from.Z), Vector3.new(0, -40, 0), include)
		if topRes then
			from = topRes.Position
		end
		local ledge = tier.Center + sp.Dir * (tier.Radius - 6)
		local res = workspace:Raycast(Vector3.new(ledge.X, tier.Top + 30, ledge.Z), Vector3.new(0, -60, 0), include)
		local to = if res then res.Position else Vector3.new(ledge.X, tier.Top, ledge.Z)
		Models.Bridge(from + Vector3.new(0, 0.2, 0), to + Vector3.new(0, 0.2, 0)).Parent = decor
	end
	for _, cave in chimneys do
		local outside = cave.Mouth + cave.Dir * 5
		local res = workspace:Raycast(outside + Vector3.new(0, 10, 0), Vector3.new(0, -30, 0), include)
		if res then
			Models.Lantern(res.Position + cave.Dir:Cross(Vector3.yAxis) * 4).Parent = decor
		end
		local inside = workspace:Raycast(cave.Back + Vector3.new(0, 4, 0), Vector3.new(0, -16, 0), include)
		if inside then
			Models.Crystals(inside.Position - cave.Dir * 4 + cave.Dir:Cross(Vector3.yAxis) * 3, rng).Parent = decor
			if not cave.Passage then
				table.insert(cacheSpots, { Position = inside.Position, Count = 2 })
				Models.LootCache(inside.Position - cave.Dir * 1.5, rng, math.atan2(cave.Dir.X, cave.Dir.Z)).Parent = decor
			end
		end
	end
	local function wallFace(tier, angle, y)
		local d = dirOf(angle)
		local origin = tier.Center + d * (tier.Radius + 30)
		return workspace:Raycast(Vector3.new(origin.X, y, origin.Z), -d * 45, include)
	end
	for i, tier in tiers do
		local id = tier.Zone.Id
		if (id == "Jungle" or id == "Caldera") and i < #tiers and rng:NextNumber() < 0.6 then
			local a = rng:NextNumber(0, TAU)
			local topHit = wallFace(tier, a, tier.Top - 3)
			local botHit = wallFace(tier, a, tier.PrevTop + 2)
			if topHit and botHit then
				local lava = id == "Caldera"
				local fall = Models.Fall(Vector3.new(topHit.Position.X, tier.Top, topHit.Position.Z), botHit.Position, topHit.Normal, rng:NextNumber(5, 9), lava)
				fall.Parent = if lava then hazards else decor
			end
		end
	end

	------------------------------------------------------------ Start line & lobby
	local startPoints = {}
	for k = 0, 11 do
		local x = (k - 5.5) * 5
		local p = Vector3.new(x, M.BaseY + 40, 430)
		local res = workspace:Raycast(p, Vector3.new(0, -80, 0), include)
		local ground = if res then res.Position else Vector3.new(x, M.BaseY, 430)
		local pos = ground + Vector3.new(0, 3.5, 0)
		table.insert(startPoints, CFrame.lookAt(pos, pos + Vector3.new(0, 0, -1)))
	end
	-- start banner arch
	do
		local y = startPoints[1].Position.Y - 3.5
		for _, x in { -32, 32 } do
			Models.Beam(Vector3.new(x, y - 2, 434), Vector3.new(x, y + 14, 434), 1.4, { Material = Enum.Material.Wood, Color = Color3.fromRGB(90, 68, 50) }).Parent = decor
		end
		local banner = Models.Part({
			Size = Vector3.new(60, 4, 0.3),
			Position = Vector3.new(0, y + 12, 434),
			Material = Enum.Material.Fabric,
			Color = Color3.fromRGB(176, 48, 44),
			CanCollide = false,
		})
		banner.Parent = decor
		local gui = Instance.new("SurfaceGui")
		gui.Face = Enum.NormalId.Back
		gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		gui.PixelsPerStud = 30
		gui.Parent = banner
		local label = Instance.new("TextLabel")
		label.BackgroundTransparency = 1
		label.Size = UDim2.fromScale(1, 1)
		label.Font = Enum.Font.Merriweather
		label.TextScaled = true
		label.Text = "THE CLIMB STARTS HERE"
		label.TextColor3 = Color3.fromRGB(255, 230, 190)
		label.Parent = gui
		local gui2 = gui:Clone()
		gui2.Face = Enum.NormalId.Front
		gui2.Parent = banner
	end

	local dock, lobbySpawn = Models.Dock(470, 640, water + 3)
	dock.Parent = mapFolder

	print(string.format("[PVPEAK] Placed %d decorations, %d hazards, %d loot spots, %d loot camps, %d campfires, %d caves, %d spires",
		#decor:GetChildren(), #hazards:GetChildren(), #itemSpots, #cacheSpots, #campfires, #chimneys, #spires))

	ReplicatedStorage:SetAttribute("BaseY", M.BaseY)
	ReplicatedStorage:SetAttribute("PeakY", summitPos.Y)

	return {
		Seed = seed,
		Tiers = tiers,
		Campfires = campfires,
		StartPoints = startPoints,
		LobbySpawn = lobbySpawn,
		Summit = summitPos,
		ItemSpots = itemSpots,
		CampSpots = campSpots,
		CacheSpots = cacheSpots,
		HazardSpots = hazardSpots,
		WaterLevel = water,
	}
end

return MapBuilder
