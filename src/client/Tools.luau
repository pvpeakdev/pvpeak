--!nocheck
-- Sends tool clicks to the server with your aim point and climbing state.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Net = require(Shared.Net)

local player = Players.LocalPlayer
local Tools = {}

local hooked = setmetatable({}, { __mode = "k" })

local function aimPoint()
	local cam = workspace.CurrentCamera
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { player.Character, workspace:FindFirstChild("Effects"), workspace:FindFirstChild("Pickups") }
	local pos = UserInputService:GetMouseLocation()
	if UserInputService.TouchEnabled and not UserInputService.MouseEnabled then
		pos = cam.ViewportSize / 2 -- on touch screens, aim at screen center
	end
	local ray = cam:ViewportPointToRay(pos.X, pos.Y)
	local res = workspace:Raycast(ray.Origin, ray.Direction * 400, params)
	return if res then res.Position else ray.Origin + ray.Direction * 400
end

local function hook(tool, Movement)
	if hooked[tool] then
		return
	end
	hooked[tool] = true
	tool.Activated:Connect(function()
		Net.Get("UseTool"):FireServer(tool, {
			Target = aimPoint(),
			Climbing = Movement.Climbing,
			Normal = Movement.WallNormal,
		})
	end)
end

function Tools.Init(Movement)
	local function onCharacter(char)
		for _, c in char:GetChildren() do
			if c:IsA("Tool") then
				hook(c, Movement)
			end
		end
		char.ChildAdded:Connect(function(c)
			if c:IsA("Tool") then
				hook(c, Movement)
			end
		end)
	end
	if player.Character then
		onCharacter(player.Character)
	end
	player.CharacterAdded:Connect(onCharacter)
end

return Tools
