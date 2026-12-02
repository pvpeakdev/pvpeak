--!nocheck
-- Tiny remote helper. Server creates RemoteEvents, clients wait for them.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Net = {}

local NAMES = {
	"UseTool", -- client -> server (tool, payload)
	"Shove", -- client -> server ()
	"FallDamage", -- client -> server (speed)
	"Knockback", -- server -> client (velocity, stunSeconds, keepGrip)
	"Stun", -- server -> client (seconds)
	"Gust", -- server -> client (direction, strength)
	"Launch", -- server -> client (velocity) e.g. grappling hook pull
	"Notify", -- server -> client (text, kind)
}

local cache = {}

local function folder()
	if RunService:IsServer() then
		local f = ReplicatedStorage:FindFirstChild("Remotes")
		if not f then
			f = Instance.new("Folder")
			f.Name = "Remotes"
			f.Parent = ReplicatedStorage
		end
		return f
	end
	return ReplicatedStorage:WaitForChild("Remotes")
end

function Net.Get(name)
	if cache[name] then
		return cache[name]
	end
	local f = folder()
	local remote
	if RunService:IsServer() then
		remote = f:FindFirstChild(name)
		if not remote then
			remote = Instance.new("RemoteEvent")
			remote.Name = name
			remote.Parent = f
		end
	else
		remote = f:WaitForChild(name)
	end
	cache[name] = remote
	return remote
end

function Net.CreateAll()
	for _, name in NAMES do
		Net.Get(name)
	end
end

return Net
