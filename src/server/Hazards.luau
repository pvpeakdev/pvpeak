--!nocheck
-- Environmental hazards: thorns, lava, wind gusts on the Frostline and eruptions in the Caldera.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Net = require(Shared.Net)
local Stats = require(script.Parent.Stats)
local Actions = require(script.Parent.Actions)

local Hazards = {}
local map

local function playerFromHit(hit)
	local model = hit and hit:FindFirstAncestorOfClass("Model")
	return model and Players:GetPlayerFromCharacter(model)
end

local function racing()
	return ReplicatedStorage:GetAttribute("Phase") == "Racing"
end

local function bindTouch(tag, cooldown, onHit)
	local last = {}
	local function bind(part)
		part.Touched:Connect(function(hit)
			local player = playerFromHit(hit)
			if not player then
				return
			end
			local key = player.UserId
			if last[key] and os.clock() - last[key] < cooldown then
				return
			end
			last[key] = os.clock()
			onHit(player, part)
		end)
	end
	for _, p in CollectionService:GetTagged(tag) do
		bind(p)
	end
	CollectionService:GetInstanceAddedSignal(tag):Connect(bind)
end

local function rootOf(player)
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if hum and hum.Health > 0 then
		return char:FindFirstChild("HumanoidRootPart")
	end
	return nil
end

local function eruption(spot)
	local warn = Instance.new("Part")
	warn.Shape = Enum.PartType.Cylinder
	warn.Size = Vector3.new(0.2, 2, 2)
	warn.CFrame = CFrame.new(spot + Vector3.new(0, 0.3, 0)) * CFrame.Angles(0, 0, math.rad(90))
	warn.Material = Enum.Material.Neon
	warn.Color = Color3.fromRGB(255, 70, 30)
	warn.Transparency = 0.5
	warn.Anchored = true
	warn.CanCollide = false
	warn.CanQuery = false
	warn.CanTouch = false
	warn.Parent = workspace.Effects
	TweenService:Create(warn, TweenInfo.new(1.6), { Size = Vector3.new(0.2, 22, 22), Transparency = 0.2 }):Play()

	local bomb = Instance.new("Part")
	bomb.Shape = Enum.PartType.Ball
	bomb.Size = Vector3.one * 5
	bomb.Material = Enum.Material.Neon
	bomb.Color = Color3.fromRGB(255, 120, 40)
	bomb.Anchored = true
	bomb.CanCollide = false
	bomb.CanQuery = false
	bomb.CanTouch = false
	bomb.Position = spot + Vector3.new(math.random(-30, 30), 140, math.random(-30, 30))
	bomb.Parent = workspace.Effects
	local fire = Instance.new("Fire")
	fire.Size = 8
	fire.Heat = 0
	fire.Parent = bomb
	TweenService:Create(bomb, TweenInfo.new(1.6, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Position = spot + Vector3.new(0, 2, 0) }):Play()
	task.wait(1.6)
	warn:Destroy()
	bomb:Destroy()
	local boom = Instance.new("Explosion")
	boom.Position = spot + Vector3.new(0, 2, 0)
	boom.BlastPressure = 0
	boom.BlastRadius = 11
	boom.DestroyJointRadiusPercent = 0
	boom.Parent = workspace.Effects
	for _, player in Players:GetPlayers() do
		local root = rootOf(player)
		if root then
			local offset = root.Position - spot
			if offset.Magnitude < 12 then
				local dir = Vector3.new(offset.X, 0, offset.Z)
				dir = if dir.Magnitude > 0.1 then dir.Unit else Vector3.xAxis
				Actions.Hit(player, nil, dir * 60 + Vector3.new(0, 60, 0), 15, 0.8, "was caught in an eruption")
			end
		end
	end
end

function Hazards.Init(mapInfo)
	map = mapInfo

	bindTouch("Thorns", 1, function(player, part)
		local root = rootOf(player)
		if not root then
			return
		end
		local away = root.Position - part.Position
		away = if away.Magnitude > 0.1 then away.Unit else Vector3.yAxis
		Stats.Injure(player, 7, "got tangled in thorns")
		Net.Get("Knockback"):FireClient(player, away * 24 + Vector3.new(0, 8, 0), 0.2, true)
	end)

	bindTouch("Lava", 0.8, function(player)
		Stats.Injure(player, 25, "fell into lava")
		Net.Get("Knockback"):FireClient(player, Vector3.new(math.random(-15, 15), 75, math.random(-15, 15)), 0.6, false)
		Net.Get("Notify"):FireClient(player, "HOT HOT HOT", "warn")
	end)

	-- Frostline gusts
	task.spawn(function()
		while true do
			task.wait(math.random(28, 42))
			if not racing() then
				continue
			end
			local targets = {}
			for _, player in Players:GetPlayers() do
				local z = player:GetAttribute("Zone")
				if (z == "Alpine" or z == "Summit") and player:GetAttribute("Racing") then
					table.insert(targets, player)
					Net.Get("Notify"):FireClient(player, "The wind is picking up... hold on!", "warn")
				end
			end
			if #targets > 0 then
				task.wait(2.5)
				local a = math.random() * math.pi * 2
				local dir = Vector3.new(math.cos(a), 0, math.sin(a))
				for _, player in targets do
					Net.Get("Gust"):FireClient(player, dir, 38)
				end
			end
		end
	end)

	-- Caldera eruptions
	task.spawn(function()
		while true do
			task.wait(math.random(5, 9))
			if not racing() or #map.HazardSpots.Caldera == 0 then
				continue
			end
			local anyone = false
			for _, player in Players:GetPlayers() do
				local z = player:GetAttribute("Zone")
				if z == "Caldera" or z == "Summit" then
					anyone = true
					break
				end
			end
			if anyone then
				local spot = map.HazardSpots.Caldera[math.random(1, #map.HazardSpots.Caldera)]
				task.spawn(eruption, spot)
			end
		end
	end)
end

return Hazards
