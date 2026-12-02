--!nocheck
-- Builds the island and the mountain from a seed, sculpted like a real landscape:
-- a noise-warped mountain with terraced cliffs, bare rock on steep faces and grass, snow or ash on flat ground.
-- Same seed = same mountain. With Config.DailyMap the seed changes every 24h.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Zones = require(Shared.Zones)
local Models = require(script.Parent.Models)

local MapBuilder = {}

local TAU = math.pi * 2
local noise = math.noise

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

local function smoothstep(a, b, x)
	local t = math.clamp((x - a) / (b - a), 0, 1)
	return t * t * (3 - 2 * t)
end

function MapBuilder.Build(seed)
	local rng = Random.new(seed)
	local T = workspace.Terrain
	local M = Config.Map
	T:Clear()

	------------------------------------------------------------ Palette
	local colors = {
		[Enum.Material.Grass] = Color3.fromRGB(98, 126, 62),
		[Enum.Material.LeafyGrass] = Color3.fromRGB(70, 100, 52),
		[Enum.Material.Sand] = Color3.fromRGB(214, 196, 154),
		[Enum.Material.Sandstone] = Color3.fromRGB(176, 140, 104),
		[Enum.Material.Limestone] = Color3.fromRGB(196, 182, 156),
		[Enum.Material.Rock] = Color3.fromRGB(104, 104, 98),
		[Enum.Material.Mud] = Color3.fromRGB(86, 70, 54),
		[Enum.Material.Slate] = Color3.fromRGB(88, 92, 100),
		[Enum.Material.Snow] = Color3.fromRGB(232, 238, 246),
		[Enum.Material.Ice] = Color3.fromRGB(168, 204, 226),
		[Enum.Material.Glacier] = Color3.fromRGB(190, 214, 232),
		[Enum.Material.Basalt] = Color3.fromRGB(52, 48, 50),
		[Enum.Material.Ground] = Color3.fromRGB(96, 90, 86),
		[Enum.Material.CrackedLava] = Color3.fromRGB(226, 100, 40),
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

	------------------------------------------------------------ Shape of the land
	local water = M.WaterLevel
	local BASE, PEAK = M.BaseY, M.PeakY
	local N = M.Tiers
	local STEP = (PEAK - BASE) / N -- height of one cliff band
	local R0 = 400 -- radius of the mountain foot (ridges reach further)
	local ISLAND = 600
	local CELL = 4
	local SEA_FLOOR = -40

	local o = {}
	for i = 1, 10 do
		o[i] = rng:NextNumber(-500, 500)
	end

	-- A few shoulder peaks around the main summit
	local subs = {}
	local subCount = rng:NextInteger(3, 4)
	local subStart = rng:NextNumber(0, TAU)
	for i = 1, subCount do
		local a = subStart + (i / subCount) * TAU + rng:NextNumber(-0.35, 0.35)
		local r = rng:NextNumber(170, 250)
		table.insert(subs, {
			X = math.cos(a) * r,
			Z = math.sin(a) * r,
			H = rng:NextNumber(300, 520),
			R = rng:NextNumber(170, 230),
		})
	end
	local ridgePhase = rng:NextNumber(0, TAU)
	local ridgePhase2 = rng:NextNumber(0, TAU)
	local RIDGES = rng:NextInteger(4, 6)
	local RISE = PEAK - BASE

	local function ridged(x, z, scale, k)
		return 1 - math.abs(noise(x / scale, z / scale, o[k])) * 2
	end

	-- Mountain height at (x, z): a sharp alpine peak with radiating ridges, gullies,
	-- jagged rock and shoulder peaks. Returns height and the height band index (0 = ground).
	local function mountainH(x, z)
		local wx = x + 60 * noise(x / 150, z / 150, o[1])
		local wz = z + 60 * noise(x / 150, z / 150, o[2])
		local d = math.sqrt(wx * wx + wz * wz)
		local theta = math.atan2(wz, wx) + 0.4 * noise(x / 220, z / 220, o[3])
		local ridge = (0.5 + 0.5 * math.cos(RIDGES * theta + ridgePhase)) ^ 2
		local ridge2 = (0.5 + 0.5 * math.cos((RIDGES * 2 + 1) * theta + ridgePhase2)) ^ 3
		local u = d / (R0 * (0.8 + 0.32 * ridge + 0.1 * ridge2))
		local main = if u < 1 then RISE * (1 - u) ^ 1.75 else 0
		for _, sp in subs do
			local dx, dz = wx - sp.X, wz - sp.Z
			local us = math.sqrt(dx * dx + dz * dz) / sp.R
			if us < 1 then
				main = math.max(main, sp.H * (1 - us) ^ 1.6)
			end
		end
		-- keep the approach from the start line open
		if z > 280 then
			main *= 1 - smoothstep(290, 380, z) * (1 - smoothstep(40, 80, math.abs(x)))
		end
		if main <= 0 then
			return BASE, 0
		end
		-- jagged rock: ridged noise, stronger higher up
		local up = math.clamp(main / RISE * 2.2, 0, 1)
		local h = main + (ridged(x, z, 70, 4) * 24 + ridged(x, z, 26, 5) * 9 - 14) * up + 4 * noise(x / 17, z / 17, o[6])
		-- natural benches and ledges here and there (not everywhere, not evenly spaced)
		local spacing = 36 + 12 * noise(x / 300, z / 300, o[7])
		local level = h / spacing
		local kk = math.floor(level)
		local f = level - kk
		local terr = (kk + smoothstep(0.6, 0.95, f)) * spacing
		local mask = smoothstep(-0.12, 0.22, noise(x / 85, z / 85, o[8]))
		h = h + (terr - h) * mask * 0.85
		-- small flat summit for the beacon
		if h > RISE - 10 then
			h = RISE - 10 + (h - (RISE - 10)) * 0.15
		end
		h = math.max(0, h)
		return BASE + h, math.floor(h / STEP)
	end

	local function islandH(r, x, z)
		local bump = 1.8 * noise(x / 45, z / 45, o[7]) + 0.8 * noise(x / 13, z / 13, o[8])
		if r < 440 then
			return BASE + bump
		elseif r < 515 then
			local t = smoothstep(440, 515, r)
			return BASE + bump * (1 - t) - (BASE - (water - 3)) * t
		end
		return (water - 3) - 30 * smoothstep(515, ISLAND, r)
	end

	-- estimated distance from the center to height band i (the real one wanders with the noise)
	local function bandRadius(i)
		local frac = math.clamp(i * STEP / (PEAK - BASE), 0, 1)
		return R0 * (1 - frac ^ (1 / 1.75))
	end

	------------------------------------------------------------ Ponds and spires (planned before sculpting)
	local ponds = {}
	for _ = 1, 60 do
		if #ponds >= 7 then
			break
		end
		local p = dirOf(rng:NextNumber(0, TAU)) * rng:NextNumber(330, 420)
		local r = rng:NextNumber(9, 15)
		local clear = math.abs(p.X) > r + 10 or p.Z < 0
		for k = 0, 7 do
			local q = p + dirOf(k / 8 * TAU) * (r + 6)
			if select(2, mountainH(q.X, q.Z)) > 0 or mountainH(q.X, q.Z) > BASE + 1 then
				clear = false
			end
		end
		for _, other in ponds do
			if (other.Center - p).Magnitude < other.Radius + r + 14 then
				clear = false
			end
		end
		if clear then
			table.insert(ponds, { Center = Vector3.new(p.X, BASE - 1.3, p.Z), Radius = r })
		end
	end

	local spires = {}
	for i = 2, N - 3 do
		if i % 2 == 0 and rng:NextNumber() < 0.75 then
			local a = rng:NextNumber(0, TAU)
			local d = dirOf(a)
			-- walk inward until we stand on ledge i
			local outer, inner
			for r = 600, 0, -2 do
				local _, k = mountainH(d.X * r, d.Z * r)
				if not outer and k >= i then
					outer = r
				end
				if k >= i + 1 then
					inner = r
					break
				end
			end
			if outer and inner and outer - inner > 10 then
				local rr = outer - (outer - inner) * 0.4
				table.insert(spires, {
					Center = Vector3.new(d.X * rr, 0, d.Z * rr),
					Radius = rng:NextNumber(5.5, 7.5),
					Top = BASE + (i + 1) * STEP + rng:NextNumber(4, 10),
					Tier = i,
					Dir = d,
				})
			end
		end
	end

	------------------------------------------------------------ Height map
	local G = math.floor(ISLAND * 2 / CELL)
	local H = table.create((G + 1) * (G + 1), SEA_FLOOR)
	local K = table.create((G + 1) * (G + 1), 0)
	local SPECIAL = {} -- cells that belong to a spire or pond
	local function idx(ix, iz)
		return ix * (G + 1) + iz + 1
	end
	for ix = 0, G do
		local x = -ISLAND + ix * CELL
		for iz = 0, G do
			local z = -ISLAND + iz * CELL
			local r = math.sqrt(x * x + z * z)
			if r <= ISLAND + CELL then
				local h, k = mountainH(x, z)
				h = math.max(h, islandH(r, x, z))
				for _, sp in spires do
					local dx, dz = x - sp.Center.X, z - sp.Center.Z
					local dist = math.sqrt(dx * dx + dz * dz)
					local sr = sp.Radius + 2.2 * noise(x / 6, z / 6, o[9])
					if dist < sr then
						h = math.max(h, sp.Top - (dist / sr) ^ 6 * 5)
						SPECIAL[idx(ix, iz)] = true
					end
				end
				for _, pond in ponds do
					local dx, dz = x - pond.Center.X, z - pond.Center.Z
					local dist = math.sqrt(dx * dx + dz * dz)
					if dist < pond.Radius + 4 then
						local bowl = 1 - (dist / (pond.Radius + 4)) ^ 2
						h = math.min(h, BASE - 3.5 * bowl)
						SPECIAL[idx(ix, iz)] = true
					end
				end
				H[idx(ix, iz)] = h
				K[idx(ix, iz)] = k
			end
		end
		if ix % 30 == 0 then
			RunService.Heartbeat:Wait()
		end
	end

	------------------------------------------------------------ Sea, then sculpt the land column by column
	T:FillBlock(CFrame.new(0, (SEA_FLOOR + water) / 2, 0), Vector3.new(2400, water - SEA_FLOOR, 2400), Enum.Material.Water)
	T:FillBlock(CFrame.new(0, SEA_FLOOR - 3, 0), Vector3.new(2400, 6, 2400), Enum.Material.Sand)

	local function floorMaterial(zone, x, z, h)
		local p = noise(x / 34, z / 34, o[10])
		local id = zone.Id
		if id == "Shore" then
			return if p > 0.22 then Enum.Material.Sand elseif p < -0.3 then Enum.Material.LeafyGrass else Enum.Material.Grass
		elseif id == "Jungle" then
			return if p > 0.25 then Enum.Material.Mud else Enum.Material.LeafyGrass
		elseif id == "Alpine" then
			return if p > 0.28 then Enum.Material.Glacier elseif p < -0.32 then Enum.Material.Slate else Enum.Material.Snow
		elseif id == "Caldera" then
			return if p > 0.3 then Enum.Material.CrackedLava elseif p < -0.2 then Enum.Material.Basalt else Enum.Material.Ground
		end
		return if p > 0.3 then Enum.Material.Rock else Enum.Material.Snow
	end

	local tierFlat = {}
	for i = 1, N do
		tierFlat[i] = {}
	end
	local summitPos = Vector3.new(0, 0, 0)
	local columns = 0
	for ix = 1, G - 1 do
		local x = -ISLAND + ix * CELL
		for iz = 1, G - 1 do
			local z = -ISLAND + iz * CELL
			local r = math.sqrt(x * x + z * z)
			if r > ISLAND then
				continue
			end
			local i0 = idx(ix, iz)
			local h = H[i0]
			local maxDiff = 0
			local minN = h
			for _, n in { idx(ix + 1, iz), idx(ix - 1, iz), idx(ix, iz + 1), idx(ix, iz - 1) } do
				maxDiff = math.max(maxDiff, math.abs(H[n] - h))
				minN = math.min(minN, H[n])
			end
			-- the mountain is a thick shell, not solid to the sea floor: much faster to build
			local bottom = math.max(SEA_FLOOR, math.min(h - 70, minN - 8))
			local zone = Zones.GetZoneForY(h)
			local steep = maxDiff > (if zone.Id == "Alpine" or zone.Id == "Summit" then 4.6 else 3.2)
			local mountain = K[i0] >= 1 or h > BASE + 4
			local top, body
			if h < water + 1.5 or (r > 445 and not mountain) then
				top, body = Enum.Material.Sand, Enum.Material.Sand
			elseif mountain then
				local strata = noise(x / 26, h / 18, z / 26)
				body = if zone.Alt and strata > 0.5 - zone.AltChance then zone.Alt else zone.Wall
				top = if steep then body else floorMaterial(zone, x, z, h)
			else
				-- ground around the foot of the mountain: jungle inside, grass toward the beach
				local p = noise(x / 30, z / 30, o[10])
				top = if r < 425 then (if p > 0.3 then Enum.Material.Mud else Enum.Material.LeafyGrass) else Enum.Material.Grass
				body = Enum.Material.Mud
				if math.abs(x) < 5 and z > 300 and z < 445 then
					top = Enum.Material.Mud -- trail to the cliffs
				end
			end
			if SPECIAL[i0] and h < BASE then
				top = Enum.Material.Mud
			end
			local topDepth = 3
			if top == body then
				T:FillBlock(CFrame.new(x, (bottom + h) / 2, z), Vector3.new(CELL, h - bottom, CELL), body)
			else
				T:FillBlock(CFrame.new(x, (bottom + h - topDepth) / 2, z), Vector3.new(CELL, h - topDepth - bottom, CELL), body)
				T:FillBlock(CFrame.new(x, h - topDepth / 2, z), Vector3.new(CELL, topDepth, CELL), top)
			end

			-- remember flat spots on each cliff band (at least one cell away from any drop)
			local k = K[i0]
			if k >= 1 and k <= N and not steep and not SPECIAL[i0] then
				local calm = true
				for dx = -1, 1 do
					for dz = -1, 1 do
						if math.abs(H[idx(ix + dx, iz + dz)] - h) > 2.2 then
							calm = false
						end
					end
				end
				if calm then
					table.insert(tierFlat[math.min(k, N)], Vector3.new(x, h, z))
				end
			end
			if h > summitPos.Y and not SPECIAL[i0] then
				summitPos = Vector3.new(x, h, z)
			end
			columns += 1
			if columns % 1500 == 0 then
				RunService.Heartbeat:Wait()
			end
		end
	end
	for _, pond in ponds do
		T:FillCylinder(CFrame.new(pond.Center.X, BASE - 2.6, pond.Center.Z), 2.4, pond.Radius, Enum.Material.Water)
	end

	-- Tier records used by everything that places things on the mountain
	local tiers = {}
	for i = 1, N do
		tiers[i] = {
			Index = i,
			Top = BASE + i * STEP,
			PrevTop = BASE + (i - 1) * STEP,
			Zone = Zones.GetZoneForY(BASE + i * STEP - 6),
			Radius = bandRadius(i),
			Center = Vector3.zero,
			Flat = tierFlat[i],
		}
	end

	------------------------------------------------------------ Wait for the new terrain to become solid
	local include = RaycastParams.new()
	include.FilterType = Enum.RaycastFilterType.Include
	include.FilterDescendantsInstances = { T }
	include.IgnoreWater = true

	local probes = { Vector3.new(0, BASE + 60, 455), Vector3.new(0, BASE + 60, 380), summitPos + Vector3.new(0, 50, 0) }
	for i = 1, N, 3 do
		local d = dirOf(i)
		local rr = bandRadius(i)
		table.insert(probes, Vector3.new(d.X * rr, PEAK + 100, d.Z * rr))
	end
	local started = os.clock()
	local ready = false
	while os.clock() - started < 25 do
		ready = true
		for _, p in probes do
			if not workspace:Raycast(p, Vector3.new(0, -(p.Y - SEA_FLOOR), 0), include) then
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
	print(string.format("[PVPEAK] Terrain sculpted (%d columns), ready: %s after %.1fs", columns, tostring(ready), os.clock() - started))

	------------------------------------------------------------ Sampling helpers
	local function findLedge(i, tries, _, _, angle)
		local tier = tiers[i]
		local cells = tier and tier.Flat
		if not cells or #cells == 0 then
			return nil
		end
		for _ = 1, tries do
			local c = cells[rng:NextInteger(1, #cells)]
			local ok = true
			if angle then
				local a = math.atan2(c.Z, c.X)
				local diff = math.abs((a - angle + math.pi) % TAU - math.pi)
				ok = diff < 0.7
			end
			if ok then
				local res = workspace:Raycast(c + Vector3.new(rng:NextNumber(-1.5, 1.5), 25, rng:NextNumber(-1.5, 1.5)), Vector3.new(0, -45, 0), include)
				if res and res.Normal.Y > 0.7 then
					return res.Position, res.Normal
				end
			end
		end
		return nil
	end

	local function islandPoint(rMin, rMax, avoidDock)
		for _ = 1, 12 do
			local a = rng:NextNumber(0, TAU)
			local r = rng:NextNumber(rMin, rMax)
			local p = dirOf(a) * r
			if not (avoidDock and math.abs(p.X) < 26 and p.Z > 380) then
				local res = workspace:Raycast(Vector3.new(p.X, BASE + 60, p.Z), Vector3.new(0, -100, 0), include)
				if res and res.Position.Y > water + 0.5 and res.Position.Y < BASE + 3.5 and res.Normal.Y > 0.75 then
					return res.Position
				end
			end
		end
		return nil
	end

	-- horizontal ray from outside the mountain toward its center at height y: hits the cliff face there
	local function wallFace(tier, angle, y)
		local d = dirOf(angle)
		local origin = d * (tier.Radius * 1.25 + 140)
		return workspace:Raycast(Vector3.new(origin.X, y, origin.Z), -d * (tier.Radius * 1.25 + 160), include)
	end

	------------------------------------------------------------ Caves: loot stashes or hidden passages
	local caves = {}
	for i = 2, N - 1 do
		local tier = tiers[i]
		if rng:NextNumber() < 0.3 then
			for _ = 1, 6 do
				local hit = wallFace(tier, rng:NextNumber(0, TAU), tier.PrevTop + 5)
				if hit and math.abs(hit.Normal.Y) < 0.5 then
					local inward = -Vector3.new(hit.Normal.X, 0, hit.Normal.Z).Unit
					local mouth = hit.Position - inward * 1
					local back = mouth + inward * 12
					for s = 0, 8 do
						local p = mouth:Lerp(back, s / 8) + Vector3.new(rng:NextNumber(-0.8, 0.8), rng:NextNumber(-0.5, 0.8), rng:NextNumber(-0.8, 0.8))
						T:FillBall(p, rng:NextNumber(3.4, 4.6), Enum.Material.Air)
					end
					for _ = 1, 4 do
						T:FillBall(back + Vector3.new(rng:NextNumber(-3, 3), rng:NextNumber(0, 3), rng:NextNumber(-3, 3)), rng:NextNumber(3.5, 5.5), Enum.Material.Air)
					end
					local floorCenter = mouth:Lerp(back, 0.6) - Vector3.new(0, 4.6, 0)
					T:FillBlock(CFrame.lookAt(floorCenter, floorCenter + inward), Vector3.new(10, 2, 22), tier.Zone.Wall)
					local passage = rng:NextNumber() < 0.5
					if passage then
						local from = back + Vector3.new(0, 3, 0)
						local to = mouth + inward * 7 + Vector3.new(0, tier.Top - mouth.Y + 2, 0)
						local steps = math.ceil((to - from).Magnitude / 2.5)
						for s = 0, steps do
							local p = from:Lerp(to, s / steps) + Vector3.new(rng:NextNumber(-0.6, 0.6), 0, rng:NextNumber(-0.6, 0.6))
							T:FillBall(p, rng:NextNumber(3, 3.8), Enum.Material.Air)
						end
					end
					table.insert(caves, { Mouth = mouth, Back = back, Dir = -inward, Passage = passage, Tier = i, Floor = mouth.Y - 3.6 })
					break
				end
			end
		end
	end
	task.wait(0.5)

	------------------------------------------------------------ Campfires
	local campfires = {}
	local southAngle = math.pi / 2 -- +Z, towards the dock
	do
		local startCampPos = Vector3.new(0, BASE, 452)
		local res = workspace:Raycast(startCampPos + Vector3.new(0, 50, 0), Vector3.new(0, -100, 0), include)
		if res then
			startCampPos = res.Position
		end
		Models.Campfire(startCampPos, rng, 0).Parent = camps
		table.insert(campfires, { Index = 0, Position = startCampPos, ZoneId = "Shore" })
	end
	for zi = 2, 4 do
		local zone = Zones.List[zi]
		for i, tier in tiers do
			if tier.Zone.Id == zone.Id and i < N then
				local p = findLedge(i, 40, nil, nil, southAngle) or findLedge(i, 40)
				if not p and tiers[i + 1] then
					p = findLedge(i + 1, 40)
				end
				if p then
					Models.Campfire(p, rng, #campfires).Parent = camps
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

	------------------------------------------------------------ Island decor
	local function nearPond(p, margin)
		for _, pond in ponds do
			if (Vector3.new(p.X, 0, p.Z) - Vector3.new(pond.Center.X, 0, pond.Center.Z)).Magnitude < pond.Radius + margin then
				return true
			end
		end
		return false
	end
	local function onTrail(p)
		return math.abs(p.X) < 9 and p.Z > 300 and p.Z < 445
	end
	for _ = 1, 40 do
		local p = islandPoint(430, 490, true)
		if p and not nearCampfire(p, 14) then
			Models.Palm(p, rng).Parent = decor
		end
	end
	for _ = 1, 26 do
		local p = islandPoint(440, 510, true)
		if p then
			Models.Rock(p, rng, rng:NextNumber(1.5, 4), Color3.fromRGB(150, 140, 126), Enum.Material.Sandstone).Parent = decor
		end
	end
	for _ = 1, 40 do
		local p = islandPoint(300, 425, false)
		if p and not nearPond(p, 4) and not onTrail(p) then
			Models.JungleTree(p, rng).Parent = decor
		end
	end
	for _ = 1, 50 do
		local p = islandPoint(300, 430, false)
		if p and not onTrail(p) and not nearPond(p, 1) then
			Models.Bush(p, rng).Parent = decor
		end
	end
	for _ = 1, 70 do
		local p = islandPoint(300, 430, false)
		if p and not onTrail(p) and not nearPond(p, 0) then
			Models.Fern(p, rng).Parent = decor
		end
	end
	for _ = 1, 18 do
		local p = islandPoint(300, 425, false)
		if p and not nearPond(p, 2) then
			Models.Rock(p, rng, rng:NextNumber(1.5, 3.5), Color3.fromRGB(100, 104, 96), Enum.Material.Rock).Parent = decor
		end
	end
	for _ = 1, 8 do
		local p = islandPoint(300, 420, false)
		if p and not nearPond(p, 2) then
			Models.GlowMushrooms(p, rng).Parent = decor
		end
	end
	for _, pond in ponds do
		for _ = 1, rng:NextInteger(3, 6) do
			Models.LilyPad(pond.Center + dirOf(rng:NextNumber(0, TAU)) * rng:NextNumber(0, pond.Radius - 2), rng).Parent = decor
		end
		for _ = 1, rng:NextInteger(2, 4) do
			Models.Reeds(pond.Center + dirOf(rng:NextNumber(0, TAU)) * (pond.Radius - 0.5) - Vector3.new(0, 0.6, 0), rng).Parent = decor
		end
	end
	local cacheSpots = {}
	for _ = 1, 40 do
		if #cacheSpots >= 7 then
			break
		end
		local p = islandPoint(300, 420, false)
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

	------------------------------------------------------------ Mountain decor & hazards
	local hazardSpots = { Caldera = {} }
	for i, tier in tiers do
		if i == N then
			continue
		end
		local id = tier.Zone.Id
		local function spot()
			local p = findLedge(i, 6)
			if p and not nearCampfire(p, 12) then
				return p
			end
			return nil
		end
		local rockColor = if id == "Caldera" then Color3.fromRGB(56, 52, 54) elseif id == "Alpine" then Color3.fromRGB(110, 114, 122) else Color3.fromRGB(112, 110, 104)
		for _ = 1, 5 do
			local p = spot()
			if p then
				Models.Rock(p, rng, rng:NextNumber(1.5, 4.5), rockColor, tier.Zone.Wall).Parent = decor
			end
		end
		if id == "Shore" then
			for _ = 1, 8 do
				local p = spot()
				if p then
					Models.Palm(p, rng).Parent = decor
				end
			end
			for _ = 1, 6 do
				local p = spot()
				if p then
					Models.Bush(p, rng).Parent = decor
				end
			end
		elseif id == "Jungle" then
			for _ = 1, 9 do
				local p = spot()
				if p then
					Models.JungleTree(p, rng).Parent = decor
				end
			end
			for _ = 1, 12 do
				local p = spot()
				if p then
					Models.Bush(p, rng).Parent = decor
				end
			end
			for _ = 1, 10 do
				local p = spot()
				if p then
					Models.Fern(p, rng).Parent = decor
				end
			end
			for _ = 1, 6 do
				local p = spot()
				if p then
					Models.Thorns(p, rng).Parent = hazards
				end
			end
			for _ = 1, 4 do
				local p = spot()
				if p then
					Models.GlowMushrooms(p, rng).Parent = decor
				end
			end
			for _ = 1, 6 do
				local hit = wallFace(tier, rng:NextNumber(0, TAU), rng:NextNumber(tier.PrevTop + 8, tier.Top - 8))
				if hit and math.abs(hit.Normal.Y) < 0.6 then
					Models.Thorns(hit.Position - hit.Normal * 0.8, rng, hit.Normal).Parent = hazards
				end
			end
		elseif id == "Alpine" then
			for _ = 1, 9 do
				local p = spot()
				if p then
					Models.Pine(p, rng, true).Parent = decor
				end
			end
			for _ = 1, 4 do
				local p = spot()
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
				local p = spot()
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
		if i == N then
			continue
		end
		for _ = 1, 3 do
			local p = findLedge(i, 6)
			if p then
				table.insert(itemSpots, { Position = p, ZoneId = tier.Zone.Id })
			end
		end
	end
	for _ = 1, 5 do
		local a = southAngle + rng:NextNumber(-0.9, 0.9)
		local p = dirOf(a) * rng:NextNumber(380, 430)
		local res = workspace:Raycast(Vector3.new(p.X, BASE + 60, p.Z), Vector3.new(0, -100, 0), include)
		if res and res.Position.Y > water then
			table.insert(itemSpots, { Position = res.Position, ZoneId = "Shore" })
		end
	end
	local campSpots = {}
	for _, c in campfires do
		for _ = 1, 2 do
			local p = c.Position + dirOf(rng:NextNumber(0, TAU)) * 7
			local res = workspace:Raycast(p + Vector3.new(0, 10, 0), Vector3.new(0, -25, 0), include)
			if res then
				table.insert(campSpots, { Position = res.Position, ZoneId = c.ZoneId })
			end
		end
	end

	------------------------------------------------------------ Summit
	do
		local res = workspace:Raycast(summitPos + Vector3.new(0, 60, 0), Vector3.new(0, -120, 0), include)
		if res then
			summitPos = res.Position
		end
		Models.Beacon(summitPos).Parent = mapFolder
	end

	------------------------------------------------------------ Spire bridges, cave dressing, waterfalls and lava falls
	local bridges = 0
	for _, sp in spires do
		local top = workspace:Raycast(Vector3.new(sp.Center.X, sp.Top + 20, sp.Center.Z), Vector3.new(0, -40, 0), include)
		if top then
			-- look inward for the ledge of the band above
			local inward = -sp.Dir
			for dist = 10, 34, 2 do
				local q = top.Position + inward * dist
				local res = workspace:Raycast(Vector3.new(q.X, sp.Top + 15, q.Z), Vector3.new(0, -40, 0), include)
				if res and res.Normal.Y > 0.75 and res.Position.Y < sp.Top + 2 and res.Position.Y > sp.Top - 18 then
					local from = top.Position + inward * (sp.Radius - 1.5)
					local fromRes = workspace:Raycast(from + Vector3.new(0, 10, 0), Vector3.new(0, -20, 0), include)
					if fromRes then
						from = fromRes.Position
					end
					Models.Bridge(from + Vector3.new(0, 0.2, 0), res.Position + Vector3.new(0, 0.2, 0)).Parent = decor
					bridges += 1
					break
				end
			end
		end
	end
	for _, cave in caves do
		local side = cave.Dir:Cross(Vector3.yAxis)
		local outside = cave.Mouth + cave.Dir * 4 + side * 4
		local res = workspace:Raycast(outside + Vector3.new(0, 10, 0), Vector3.new(0, -30, 0), include)
		if res then
			Models.Lantern(res.Position).Parent = decor
		end
		local floor = Vector3.new(cave.Back.X, cave.Floor, cave.Back.Z)
		Models.Crystals(floor - cave.Dir * 3 + side * 3, rng).Parent = decor
		if not cave.Passage then
			table.insert(cacheSpots, { Position = floor + cave.Dir * 2, Count = 2 })
			Models.LootCache(floor - cave.Dir * 1, rng, math.atan2(cave.Dir.X, cave.Dir.Z)).Parent = decor
		end
	end
	for i, tier in tiers do
		local id = tier.Zone.Id
		if (id == "Jungle" or id == "Caldera") and i < N and rng:NextNumber() < 0.6 then
			local a = rng:NextNumber(0, TAU)
			local topHit = wallFace(tier, a, tier.Top - 4)
			local botHit = wallFace(tier, a, tier.PrevTop + 2)
			if topHit and botHit and math.abs(topHit.Normal.Y) < 0.6 and (topHit.Position - botHit.Position).Magnitude < 25 + STEP then
				local lava = id == "Caldera"
				local fall = Models.Fall(Vector3.new(topHit.Position.X, tier.Top, topHit.Position.Z), botHit.Position, topHit.Normal, rng:NextNumber(5, 9), lava)
				fall.Parent = if lava then hazards else decor
			end
		end
	end

	------------------------------------------------------------ Cloud banks hugging the mountain
	local cloudFolder = getFolder(mapFolder, "CloudBanks")
	for _ = 1, 14 do
		local y = rng:NextNumber(BASE + 180, BASE + 520)
		local frac = (y - BASE) / (PEAK - BASE)
		local r = R0 * (1 - frac ^ (1 / 1.75)) + rng:NextNumber(20, 90)
		local d = dirOf(rng:NextNumber(0, TAU))
		local holder = Models.Part({
			Size = Vector3.new(rng:NextNumber(80, 140), 20, rng:NextNumber(50, 90)),
			Transparency = 1,
			CanCollide = false,
			CanQuery = false,
			CanTouch = false,
			CastShadow = false,
		})
		holder.CFrame = CFrame.lookAt(Vector3.new(d.X * r, y, d.Z * r), Vector3.new(0, y, 0))
		local mist = Instance.new("ParticleEmitter")
		mist.Texture = "rbxasset://textures/particles/smoke_main.dds"
		mist.Color = ColorSequence.new(Color3.fromRGB(236, 240, 246))
		mist.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, 0.72), NumberSequenceKeypoint.new(0.7, 0.75), NumberSequenceKeypoint.new(1, 1) })
		mist.Size = NumberSequence.new(rng:NextNumber(35, 50), rng:NextNumber(60, 80))
		mist.Rate = 1.2
		mist.Lifetime = NumberRange.new(25, 35)
		mist.Speed = NumberRange.new(0.5, 1.5)
		mist.SpreadAngle = Vector2.new(180, 30)
		mist.Rotation = NumberRange.new(0, 360)
		mist.RotSpeed = NumberRange.new(-3, 3)
		mist.Shape = Enum.ParticleEmitterShape.Box
		mist.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
		mist.LightInfluence = 1
		mist.Parent = holder
		holder.Parent = cloudFolder
	end

	------------------------------------------------------------ Distant mountain range on the horizon
	local COARSE = 12
	for _ = 1, 7 do
		local a = math.pi * 1.5 + rng:NextNumber(-1.6, 1.6) -- mostly behind the mountain as seen from the dock
		local dist = rng:NextNumber(820, 930)
		local cx, cz = math.cos(a) * dist, math.sin(a) * dist
		local height = rng:NextNumber(260, 540)
		local radius = rng:NextNumber(160, 240)
		for gx = -radius, radius, COARSE do
			for gz = -radius, radius, COARSE do
				local x, z = cx + gx, cz + gz
				local dd = math.sqrt(gx * gx + gz * gz) / radius
				if dd < 1 then
					local h = height * (1 - dd) ^ 1.6 + (ridged(x, z, 60, 9) * 30 - 15) * (1 - dd)
					if h > water + 2 then
						local mat = if h > height * 0.55 then Enum.Material.Snow else Enum.Material.Slate
						T:FillBlock(CFrame.new(x, (SEA_FLOOR + h) / 2, z), Vector3.new(COARSE, h - SEA_FLOOR, COARSE), mat)
					end
				end
			end
			RunService.Heartbeat:Wait()
		end
	end

	------------------------------------------------------------ Start line & lobby
	local startPoints = {}
	for k = 0, 11 do
		local x = (k - 5.5) * 5
		local p = Vector3.new(x, BASE + 40, 432)
		local res = workspace:Raycast(p, Vector3.new(0, -80, 0), include)
		local ground = if res then res.Position else Vector3.new(x, BASE, 432)
		local pos = ground + Vector3.new(0, 3.5, 0)
		table.insert(startPoints, CFrame.lookAt(pos, pos + Vector3.new(0, 0, -1)))
	end
	do
		local y = startPoints[1].Position.Y - 3.5
		for _, x in { -32, 32 } do
			Models.Beam(Vector3.new(x, y - 2, 436), Vector3.new(x, y + 14, 436), 1.4, { Material = Enum.Material.Wood, Color = Color3.fromRGB(90, 68, 50) }).Parent = decor
		end
		local banner = Models.Part({
			Size = Vector3.new(60, 4, 0.3),
			Position = Vector3.new(0, y + 12, 436),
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

	print(string.format("[PVPEAK] Placed %d decorations, %d hazards, %d loot spots, %d loot camps, %d campfires, %d caves, %d spires (%d bridges), %d ponds",
		#decor:GetChildren(), #hazards:GetChildren(), #itemSpots, #cacheSpots, #campfires, #caves, #spires, bridges, #ponds))

	ReplicatedStorage:SetAttribute("BaseY", BASE)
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
