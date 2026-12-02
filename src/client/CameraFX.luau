--!nocheck
-- Small camera shakes for hits, impacts, gusts and lunges.

local RunService = game:GetService("RunService")

local CameraFX = {}
local trauma = 0

function CameraFX.Shake(amount)
	trauma = math.clamp(trauma + amount, 0, 1)
end

function CameraFX.Init(Movement)
	RunService:BindToRenderStep("PVPEAK_Shake", Enum.RenderPriority.Camera.Value + 1, function(dt)
		local strain = Movement.Strain or 0
		if trauma <= 0 and strain <= 0 then
			return
		end
		local cam = workspace.CurrentCamera
		local s = math.max(trauma * trauma, strain * 0.18)
		local t = os.clock() * 25
		cam.CFrame = cam.CFrame * CFrame.Angles(
			math.rad(math.noise(t, 1) * 2.2 * s),
			math.rad(math.noise(t, 2) * 2.2 * s),
			math.rad(math.noise(t, 3) * 1.5 * s)
		)
		trauma = math.max(0, trauma - dt * 1.6)
	end)

	Movement.Events.Event:Connect(function(name, arg)
		if name == "Hit" then
			CameraFX.Shake(0.55)
		elseif name == "Impact" then
			CameraFX.Shake(math.clamp((arg or 0) / 150, 0.2, 0.9))
		elseif name == "Gust" then
			CameraFX.Shake(0.45)
		elseif name == "Lunge" then
			CameraFX.Shake(0.12)
		elseif name == "Stunned" then
			CameraFX.Shake(0.5)
		elseif name == "Launch" or name == "WallJump" then
			CameraFX.Shake(0.2)
		end
	end)
end

return CameraFX
