--!nocheck
-- First-person camera that still shows your own body, arms and held item. Press V to toggle.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ContextActionService = game:GetService("ContextActionService")

local player = Players.LocalPlayer

local BodyCam = {
	FirstPerson = false,
	Changed = Instance.new("BindableEvent"),
}

local function isHeadPart(part, character)
	if part.Name == "Head" then
		return true
	end
	-- hats, hair and face accessories attached to the head
	local accessory = part:FindFirstAncestorOfClass("Accessory")
	if accessory then
		local weld = part:FindFirstChildWhichIsA("Weld") or part:FindFirstChildWhichIsA("WeldConstraint")
		local head = character:FindFirstChild("Head")
		if weld and head and (weld.Part0 == head or weld.Part1 == head) then
			return true
		end
		local att = part:FindFirstChildOfClass("Attachment")
		if att and (att.Name == "HatAttachment" or att.Name == "HairAttachment" or att.Name == "FaceFrontAttachment" or att.Name == "FaceCenterAttachment") then
			return true
		end
	end
	return false
end

function BodyCam.Set(firstPerson)
	BodyCam.FirstPerson = firstPerson
	if firstPerson then
		player.CameraMode = Enum.CameraMode.LockFirstPerson
	else
		player.CameraMode = Enum.CameraMode.Classic
		player.CameraMinZoomDistance = 0.5
		player.CameraMaxZoomDistance = 35
		local cam = workspace.CurrentCamera
		local char = player.Character
		local head = char and char:FindFirstChild("Head")
		if cam and head then
			-- pull the camera back out so you're not stuck at zoom 0
			cam.CFrame = CFrame.new(head.Position - cam.CFrame.LookVector * 14 + Vector3.new(0, 2, 0), head.Position)
		end
	end
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.CameraOffset = if firstPerson then Vector3.new(0, 0, -0.9) else Vector3.zero
	end
	BodyCam.Changed:Fire(firstPerson)
end

function BodyCam.Init()
	ContextActionService:BindAction("PVPEAK_Camera", function(_, state)
		if state == Enum.UserInputState.Begin then
			BodyCam.Set(not BodyCam.FirstPerson)
		end
		return Enum.ContextActionResult.Pass
	end, true, Enum.KeyCode.V, Enum.KeyCode.ButtonY)
	ContextActionService:SetTitle("PVPEAK_Camera", "Cam")
	ContextActionService:SetPosition("PVPEAK_Camera", UDim2.new(1, -170, 1, -210))

	player.CharacterAdded:Connect(function(char)
		local hum = char:WaitForChild("Humanoid", 5)
		if hum then
			hum.CameraOffset = if BodyCam.FirstPerson then Vector3.new(0, 0, -0.9) else Vector3.zero
		end
	end)

	RunService:BindToRenderStep("PVPEAK_BodyCam", Enum.RenderPriority.Camera.Value + 2, function()
		if not BodyCam.FirstPerson then
			return
		end
		local char = player.Character
		if not char then
			return
		end
		for _, part in char:GetDescendants() do
			if part:IsA("BasePart") and not isHeadPart(part, char) then
				part.LocalTransparencyModifier = 0
			end
		end
	end)
end

return BodyCam
