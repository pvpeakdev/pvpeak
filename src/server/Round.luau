--!nocheck
-- Round loop: Waiting -> Intermission -> Countdown -> Racing -> Results -> repeat.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Zones = require(Shared.Zones)
local Net = require(Shared.Net)
local Stats = require(script.Parent.Stats)
local Items = require(script.Parent.Items)

local Round = {}
local map
local phase = "Waiting"
local finishers = {}
local startSlot = {}

local function now()
	return workspace:GetServerTimeNow()
end

local function setPhase(name, duration)
	phase = name
	ReplicatedStorage:SetAttribute("Phase", name)
	ReplicatedStorage:SetAttribute("PhaseEnd", now() + (duration or 0))
end

local function ordinal(n)
	if n == 1 then
		return "1st"
	elseif n == 2 then
		return "2nd"
	elseif n == 3 then
		return "3rd"
	end
	return tostring(n) .. "th"
end

local function spawnCFrame(player)
	if player:GetAttribute("Racing") and (phase == "Countdown" or phase == "Racing") then
		if (player:GetAttribute("Place") or 0) > 0 then
			return CFrame.new(map.Summit + Vector3.new(math.random(-6, 6), 5, math.random(-6, 6)))
		end
		local cp = player:GetAttribute("Checkpoint") or 0
		if cp == 0 then
			local slot = startSlot[player] or math.random(1, #map.StartPoints)
			return map.StartPoints[((slot - 1) % #map.StartPoints) + 1]
		end
		local camp = map.Campfires[cp + 1]
		if camp then
			local a = math.random() * math.pi * 2
			local pos = camp.Position + Vector3.new(math.cos(a) * 7, 4, math.sin(a) * 7)
			return CFrame.lookAt(pos, Vector3.new(camp.Position.X, pos.Y, camp.Position.Z))
		end
	end
	return map.LobbySpawn * CFrame.new(math.random(-10, 10), 0, math.random(-8, 8))
end

local function onCharacter(player, character)
	local hum = character:WaitForChild("Humanoid", 10)
	local root = character:WaitForChild("HumanoidRootPart", 10)
	if not (hum and root) then
		return
	end
	hum.MaxSlopeAngle = 50
	hum.WalkSpeed = Config.Stamina.WalkSpeed
	Stats.OnSpawn(player)
	local cf = spawnCFrame(player)
	task.defer(function()
		if character.Parent then
			character:PivotTo(cf)
		end
	end)
	hum.Died:Connect(function()
		task.delay(Config.RespawnTime, function()
			if player.Parent and player.Character == character then
				player:LoadCharacter()
			end
		end)
	end)
end

local function onPlayer(player)
	Stats.Setup(player)
	player.CharacterAdded:Connect(function(c)
		onCharacter(player, c)
	end)
	task.spawn(function()
		player:LoadCharacter()
	end)
end

local function finish(player)
	local place = #finishers + 1
	table.insert(finishers, player)
	player:SetAttribute("Place", place)
	local ls = player:FindFirstChild("leaderstats")
	if ls then
		ls.Summits.Value += 1
		if place == 1 then
			ls.Wins.Value += 1
		end
	end
	Net.Get("Notify"):FireAllClients(string.format("%s reached THE PEAK (%s)", player.DisplayName, ordinal(place)), "finish")
end

local function raceLoop()
	local deadline = now() + Config.RaceTime
	while now() < deadline do
		local racers = 0
		for _, player in Players:GetPlayers() do
			if not player:GetAttribute("Racing") then
				continue
			end
			racers += 1
			if (player:GetAttribute("Place") or 0) > 0 then
				continue
			end
			local char = player.Character
			local root = char and char:FindFirstChild("HumanoidRootPart")
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			if not (root and hum and hum.Health > 0) then
				continue
			end
			local pos = root.Position
			local h = pos.Y - Config.Map.BaseY
			if h > (player:GetAttribute("MaxHeight") or 0) then
				player:SetAttribute("MaxHeight", h)
			end
			local cp = player:GetAttribute("Checkpoint") or 0
			for _, camp in map.Campfires do
				if camp.Index > cp and (camp.Position - pos).Magnitude < 22 then
					player:SetAttribute("Checkpoint", camp.Index)
					local zone = Zones.ById[camp.ZoneId]
					Net.Get("Notify"):FireClient(player, "Campfire reached. You'll respawn here (" .. (zone and zone.Name or "") .. ")", "camp")
				end
			end
			if (map.Summit - pos).Magnitude < 20 then
				finish(player)
			end
		end
		if racers == 0 then
			break
		end
		if #finishers >= math.min(Config.MaxFinishers, racers) then
			break
		end
		task.wait(0.2)
	end
end

local function results()
	local list = {}
	for i, p in finishers do
		if p.Parent then
			table.insert(list, { n = p.DisplayName, p = i, h = math.floor(p:GetAttribute("MaxHeight") or 0) })
		end
	end
	local rest = {}
	for _, p in Players:GetPlayers() do
		if p:GetAttribute("Racing") and (p:GetAttribute("Place") or 0) == 0 then
			table.insert(rest, p)
		end
	end
	table.sort(rest, function(a, b)
		return (a:GetAttribute("MaxHeight") or 0) > (b:GetAttribute("MaxHeight") or 0)
	end)
	for _, p in rest do
		table.insert(list, { n = p.DisplayName, p = 0, h = math.floor(p:GetAttribute("MaxHeight") or 0) })
	end
	ReplicatedStorage:SetAttribute("Results", HttpService:JSONEncode(list))
	setPhase("Results", Config.ResultsTime)
	task.wait(Config.ResultsTime)
end

function Round.Init(mapInfo)
	map = mapInfo
	Players.PlayerAdded:Connect(onPlayer)
	for _, p in Players:GetPlayers() do
		onPlayer(p)
	end
	Players.PlayerRemoving:Connect(function(p)
		startSlot[p] = nil
	end)

	task.spawn(function()
		while true do
			setPhase("Waiting")
			while #Players:GetPlayers() < Config.MinPlayers do
				task.wait(1)
			end
			setPhase("Intermission", Config.IntermissionTime)
			task.wait(Config.IntermissionTime)
			local list = Players:GetPlayers()
			if #list < Config.MinPlayers then
				continue
			end

			-- Countdown
			Items.ResetRound()
			finishers = {}
			ReplicatedStorage:SetAttribute("Results", "")
			for i = #list, 2, -1 do
				local j = math.random(1, i)
				list[i], list[j] = list[j], list[i]
			end
			setPhase("Countdown", Config.CountdownTime)
			for i, p in list do
				startSlot[p] = i
				p:SetAttribute("Racing", true)
				p:SetAttribute("Place", 0)
				p:SetAttribute("Checkpoint", 0)
				p:SetAttribute("MaxHeight", 0)
				p:SetAttribute("LastHitBy", "")
				Stats.ResetFull(p)
				task.spawn(function()
					p:LoadCharacter()
				end)
			end
			task.wait(Config.CountdownTime)

			setPhase("Racing", Config.RaceTime)
			Net.Get("Notify"):FireAllClients("CLIMB!", "big")
			raceLoop()
			results()

			-- Back to the dock
			for _, p in Players:GetPlayers() do
				p:SetAttribute("Racing", false)
				p:SetAttribute("Place", 0)
			end
			setPhase("Waiting")
			for _, p in Players:GetPlayers() do
				task.spawn(function()
					p:LoadCharacter()
				end)
			end
			workspace.RoundObjects:ClearAllChildren()
			task.wait(1)
		end
	end)
end

return Round
