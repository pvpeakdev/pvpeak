--!nocheck
-- Pickups on the mountain, giving tools, and eating/drinking consumables.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Defs = require(Shared.ItemDefs)
local Net = require(Shared.Net)
local ItemModels = require(script.Parent.ItemModels)
local Stats = require(script.Parent.Stats)

local Items = {}
local map
local roundCount = 0

-- What can spawn in each zone (weights)
local LOOT = {
	Shore = { Berries = 5, TrailBar = 3, Slingshot = 3, Rope = 3, SlickPeel = 3, Bandage = 2, Piton = 2, Bola = 2 },
	Jungle = { Berries = 4, TrailBar = 3, IcePick = 3, GreaseJar = 3, BearTrap = 3, OddMushroom = 3, Rope = 2, Bandage = 2, Slingshot = 2, Piton = 2, SmokeBomb = 2, Bola = 2, GrappleHook = 1 },
	Alpine = { HotCocoa = 5, Piton = 3, Boulder = 3, GaleHorn = 2, TrailBar = 3, IcePick = 2, Rope = 2, EnergyDrink = 2, Bandage = 2, FrostFlask = 3, GrappleHook = 2 },
	Caldera = { EnergyDrink = 3, Boulder = 3, GaleHorn = 3, Bandage = 3, TrailBar = 2, GreaseJar = 2, BearTrap = 2, Piton = 2, GrappleHook = 2, SmokeBomb = 2, Bola = 2, FrostFlask = 1 },
	Summit = { EnergyDrink = 1 },
}
-- Loot caches (jungle camps and cave stashes) hold the good stuff
local CACHE_LOOT = {
	Slingshot = 3, Bola = 3, IcePick = 2, GrappleHook = 2, Rope = 3, Piton = 3, GreaseJar = 2,
	SlickPeel = 2, BearTrap = 2, SmokeBomb = 2, TrailBar = 3, Bandage = 2, EnergyDrink = 1, GaleHorn = 1,
}
local CAMP_LOOT = {
	Shore = { Berries = 1, TrailBar = 1 },
	Jungle = { Berries = 2, Bandage = 1, TrailBar = 1 },
	Alpine = { HotCocoa = 3, TrailBar = 1 },
	Caldera = { Bandage = 2, EnergyDrink = 1, TrailBar = 1 },
}

local function pick(table_, rng)
	local total = 0
	for _, w in table_ do
		total += w
	end
	local roll = rng:NextNumber(0, total)
	for id, w in table_ do
		roll -= w
		if roll <= 0 then
			return id
		end
	end
	local _, any = next(table_)
	return any
end

local function now()
	return workspace:GetServerTimeNow()
end

function Items.UpdateName(tool)
	local def = Defs[tool:GetAttribute("ItemId")]
	if not def then
		return
	end
	local uses = tool:GetAttribute("Uses")
	if uses and uses > 1 then
		tool.Name = string.format("%s x%d", def.Name, uses)
	else
		tool.Name = def.Name
	end
end

function Items.CreateTool(id)
	local def = Defs[id]
	local tool = ItemModels.BuildTool(id)
	tool:SetAttribute("ItemId", id)
	tool:SetAttribute("Uses", def.Uses or 0) -- 0 = unlimited
	tool:SetAttribute("NextUse", 0)
	tool.ToolTip = def.Tip
	Items.UpdateName(tool)
	return tool
end

function Items.CountTools(player)
	local n = 0
	local backpack = player:FindFirstChildOfClass("Backpack")
	if backpack then
		for _, t in backpack:GetChildren() do
			if t:IsA("Tool") then
				n += 1
			end
		end
	end
	if player.Character then
		for _, t in player.Character:GetChildren() do
			if t:IsA("Tool") then
				n += 1
			end
		end
	end
	return n
end

function Items.Give(player, id)
	local backpack = player:FindFirstChildOfClass("Backpack")
	if not backpack then
		return false
	end
	if Items.CountTools(player) >= Config.MaxInventory then
		Net.Get("Notify"):FireClient(player, "Your pack is full", "warn")
		return false
	end
	Items.CreateTool(id).Parent = backpack
	return true
end

-- Spend one use. Returns false if the tool is gone.
function Items.UseOne(tool)
	local uses = tool:GetAttribute("Uses") or 0
	if uses == 0 then
		return true
	end
	uses -= 1
	if uses <= 0 then
		tool:Destroy()
		return false
	end
	tool:SetAttribute("Uses", uses)
	Items.UpdateName(tool)
	return true
end

function Items.SpawnPickup(id, position)
	local def = Defs[id]
	local color = Defs.KindColors[def.Kind] or Color3.new(1, 1, 1)
	local model = Instance.new("Model")
	model.Name = "Pickup_" .. id

	local ring = Instance.new("Part")
	ring.Name = "Ring"
	ring.Shape = Enum.PartType.Cylinder
	ring.Size = Vector3.new(0.15, 4.5, 4.5)
	ring.CFrame = CFrame.new(position + Vector3.new(0, 0.12, 0)) * CFrame.Angles(0, 0, math.rad(90))
	ring.Material = Enum.Material.Neon
	ring.Color = color
	ring.Transparency = 0.6
	ring.Anchored = true
	ring.CanCollide = false
	ring.CastShadow = false
	ring.Parent = model

	local display = Instance.new("Model")
	display.Name = "Display"
	local tool = ItemModels.BuildTool(id)
	for _, d in tool:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = true
			d.CanCollide = false
			d.CanTouch = false
		end
	end
	for _, child in tool:GetChildren() do
		child.Parent = display
	end
	tool:Destroy()
	display.PrimaryPart = display:FindFirstChild("Handle")
	display:PivotTo(CFrame.new(position + Vector3.new(0, 2, 0)))
	display:SetAttribute("BaseY", position.Y + 2)
	display.Parent = model

	local light = Instance.new("PointLight")
	light.Color = color
	light.Range = 12
	light.Brightness = 1.6
	light.Parent = ring

	-- a soft pillar of light and rising sparkles so loot is easy to spot from a distance
	local pillar = Instance.new("Part")
	pillar.Name = "Glow"
	pillar.Size = Vector3.new(0.5, 10, 0.5)
	pillar.CFrame = CFrame.new(position + Vector3.new(0, 5, 0))
	pillar.Material = Enum.Material.Neon
	pillar.Color = color
	pillar.Transparency = 0.82
	pillar.Anchored = true
	pillar.CanCollide = false
	pillar.CanQuery = false
	pillar.CanTouch = false
	pillar.CastShadow = false
	pillar.Parent = model
	local sparkle = Instance.new("ParticleEmitter")
	sparkle.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	sparkle.Color = ColorSequence.new(color)
	sparkle.LightEmission = 1
	sparkle.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 0) })
	sparkle.Rate = 6
	sparkle.Lifetime = NumberRange.new(1.2, 2)
	sparkle.Speed = NumberRange.new(2, 4)
	sparkle.SpreadAngle = Vector2.new(12, 12)
	sparkle.EmissionDirection = Enum.NormalId.Top
	sparkle.Parent = pillar

	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Take"
	prompt.ObjectText = def.Name
	prompt.HoldDuration = 0.15
	prompt.MaxActivationDistance = 10
	prompt.RequiresLineOfSight = false
	prompt.Parent = ring
	prompt.Triggered:Connect(function(player)
		if model.Parent and Items.Give(player, id) then
			model:Destroy()
		end
	end)

	CollectionService:AddTag(model, "Pickup")
	model.Parent = workspace.Pickups
	return model
end

function Items.ResetRound()
	roundCount += 1
	workspace.Pickups:ClearAllChildren()
	workspace.RoundObjects:ClearAllChildren()
	workspace.Effects:ClearAllChildren()
	local rng = Random.new(map.Seed * 7 + roundCount)
	for _, spot in map.ItemSpots do
		local loot = LOOT[spot.ZoneId] or LOOT.Shore
		Items.SpawnPickup(pick(loot, rng), spot.Position)
	end
	for _, spot in map.CampSpots do
		local loot = CAMP_LOOT[spot.ZoneId] or CAMP_LOOT.Shore
		Items.SpawnPickup(pick(loot, rng), spot.Position)
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { workspace.Terrain }
	for _, cache in map.CacheSpots or {} do
		for k = 1, cache.Count do
			local a = (k / cache.Count) * math.pi * 2 + rng:NextNumber(-0.4, 0.4)
			local p = cache.Position + Vector3.new(math.cos(a) * 4, 0, math.sin(a) * 4)
			local res = workspace:Raycast(p + Vector3.new(0, 4, 0), Vector3.new(0, -10, 0), params)
			Items.SpawnPickup(pick(CACHE_LOOT, rng), if res then res.Position else cache.Position)
		end
	end
end

-- Consumables
function Items.Consume(player, id)
	local notify = Net.Get("Notify")
	if id == "Berries" then
		Stats.Add(player, "Hunger", -25)
		notify:FireClient(player, "Tart, but it helps", "info")
	elseif id == "TrailBar" then
		Stats.Add(player, "Hunger", -45)
		Stats.Add(player, "Injury", -5)
		notify:FireClient(player, "Much better", "info")
	elseif id == "EnergyDrink" then
		player:SetAttribute("BoostUntil", now() + 10)
		notify:FireClient(player, "STAMINA SURGE", "boost")
	elseif id == "Bandage" then
		Stats.Add(player, "Injury", -35)
		notify:FireClient(player, "Patched up", "info")
	elseif id == "HotCocoa" then
		player:SetAttribute("Cold", 0)
		player:SetAttribute("CocoaUntil", now() + 40)
		Stats.Add(player, "Hunger", -10)
		notify:FireClient(player, "Warm all the way down", "info")
	elseif id == "OddMushroom" then
		local roll = math.random()
		if roll < 0.4 then
			Stats.Add(player, "Hunger", -60)
			notify:FireClient(player, "Surprisingly filling!", "info")
		elseif roll < 0.7 then
			notify:FireClient(player, "That was a bad idea...", "warn")
			Stats.Injure(player, 20, "ate the wrong mushroom")
		else
			player:SetAttribute("BoostUntil", now() + 15)
			notify:FireClient(player, "EVERYTHING IS SO CLEAR", "boost")
		end
	end
end

function Items.Init(mapInfo)
	map = mapInfo
end

return Items
