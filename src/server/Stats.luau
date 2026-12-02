--!nocheck
-- Survival stats stored as Player attributes (they replicate to every client):
-- Injury, Hunger, Cold (0-100 each), BoostUntil, CocoaUntil (server time), Zone.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Zones = require(Shared.Zones)
local Net = require(Shared.Net)

local Stats = {}
local map

local C = Config.Stats

local function now()
	return workspace:GetServerTimeNow()
end

function Stats.Setup(player)
	player:SetAttribute("Injury", 0)
	player:SetAttribute("Hunger", 0)
	player:SetAttribute("Cold", 0)
	player:SetAttribute("BoostUntil", 0)
	player:SetAttribute("CocoaUntil", 0)
	player:SetAttribute("Zone", "Shore")
	player:SetAttribute("Racing", false)
	player:SetAttribute("Place", 0)
	player:SetAttribute("Checkpoint", 0)
	player:SetAttribute("MaxHeight", 0)

	local ls = Instance.new("Folder")
	ls.Name = "leaderstats"
	local wins = Instance.new("IntValue")
	wins.Name = "Wins"
	wins.Parent = ls
	local summits = Instance.new("IntValue")
	summits.Name = "Summits"
	summits.Parent = ls
	ls.Parent = player
end

function Stats.ResetFull(player)
	player:SetAttribute("Injury", 0)
	player:SetAttribute("Hunger", 0)
	player:SetAttribute("Cold", 0)
	player:SetAttribute("BoostUntil", 0)
	player:SetAttribute("CocoaUntil", 0)
end

function Stats.OnSpawn(player)
	player:SetAttribute("Injury", 0)
	player:SetAttribute("Cold", 0)
	player:SetAttribute("BoostUntil", 0)
	player:SetAttribute("Hunger", math.min(player:GetAttribute("Hunger") or 0, C.RespawnHungerCap))
end

function Stats.Add(player, attr, amount)
	local v = (player:GetAttribute(attr) or 0) + amount
	player:SetAttribute(attr, math.clamp(v, 0, 100))
end

local function humanoidOf(player)
	local char = player.Character
	return char and char:FindFirstChildOfClass("Humanoid")
end

function Stats.KO(player, reason)
	local hum = humanoidOf(player)
	if not hum or hum.Health <= 0 then
		return
	end
	local by = player:GetAttribute("LastHitBy")
	local at = player:GetAttribute("LastHitAt") or 0
	local msg
	if by and by ~= "" and os.clock() - at < 8 then
		msg = string.format("%s was sent off the mountain by %s", player.DisplayName, by)
	else
		msg = string.format("%s %s", player.DisplayName, reason or "collapsed")
	end
	Net.Get("Notify"):FireAllClients(msg, "ko")
	Net.Get("Notify"):FireClient(player, reason or "collapsed", "dead")
	hum.Health = 0
end

function Stats.CheckKO(player, reason)
	local inj = player:GetAttribute("Injury") or 0
	local hun = player:GetAttribute("Hunger") or 0
	local cold = player:GetAttribute("Cold") or 0
	if inj + hun + cold >= C.KOThreshold then
		if not reason then
			if cold >= inj and cold >= hun then
				reason = "froze on the mountain"
			elseif hun >= inj then
				reason = "starved halfway up"
			else
				reason = "collapsed from injuries"
			end
		end
		Stats.KO(player, reason)
	end
end

-- Injuries only count during a race (the lobby is a free-for-all playground)
function Stats.Injure(player, amount, reason, attacker)
	if amount <= 0 or not player:GetAttribute("Racing") then
		return
	end
	if attacker and attacker ~= player then
		player:SetAttribute("LastHitBy", attacker.DisplayName)
		player:SetAttribute("LastHitAt", os.clock())
	end
	Stats.Add(player, "Injury", amount)
	Stats.CheckKO(player, reason)
end

function Stats.Init(mapInfo)
	map = mapInfo

	Net.Get("FallDamage").OnServerEvent:Connect(function(player, speed)
		if typeof(speed) ~= "number" or speed ~= speed then
			return
		end
		speed = math.clamp(speed, 0, 400)
		if speed > C.FallSafeSpeed then
			Stats.Injure(player, (speed - C.FallSafeSpeed) * C.FallDamagePerSpeed, "took a fatal fall")
		end
	end)

	task.spawn(function()
		while true do
			local dt = task.wait(0.25)
			local racing = ReplicatedStorage:GetAttribute("Phase") == "Racing"
			for _, player in Players:GetPlayers() do
				local char = player.Character
				local root = char and char:FindFirstChild("HumanoidRootPart")
				local hum = char and char:FindFirstChildOfClass("Humanoid")
				if not (root and hum and hum.Health > 0) then
					continue
				end
				local zone = Zones.GetZoneForY(root.Position.Y)
				if player:GetAttribute("Zone") ~= zone.Id then
					player:SetAttribute("Zone", zone.Id)
				end
				if not (racing and player:GetAttribute("Racing") and (player:GetAttribute("Place") or 0) == 0) then
					continue
				end
				local nearFire = false
				for _, c in map.Campfires do
					if (c.Position - root.Position).Magnitude < C.CampfireRadius then
						nearFire = true
						break
					end
				end
				Stats.Add(player, "Hunger", C.HungerPerSec * dt)
				if nearFire then
					Stats.Add(player, "Cold", -C.CampfireWarmPerSec * dt)
					Stats.Add(player, "Injury", -C.CampfireHealPerSec * dt)
				elseif zone.Cold and (player:GetAttribute("CocoaUntil") or 0) < now() then
					Stats.Add(player, "Cold", C.ColdPerSec * (zone.ColdMult or 1) * dt)
				else
					Stats.Add(player, "Cold", -C.ColdRecoverPerSec * dt)
				end
				Stats.CheckKO(player)
			end
		end
	end)
end

return Stats
