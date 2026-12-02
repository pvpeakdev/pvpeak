--!nocheck
-- Per-zone lighting, fog, color grading and weather particles. Runs only on your screen,
-- so every player sees the mood of the zone they are in.

local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local SoundService = game:GetService("SoundService")
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Zones = require(Shared.Zones)

local player = Players.LocalPlayer
local Atmosphere = {}
Atmosphere.Changed = Instance.new("BindableEvent") -- fires (zone)

local SPARKLE = "rbxasset://textures/particles/sparkles_main.dds"
local SMOKE = "rbxasset://textures/particles/smoke_main.dds"

local function ensure(className, name)
	local obj = Lighting:FindFirstChild(name)
	if not obj then
		obj = Instance.new(className)
		obj.Name = name
		obj.Parent = Lighting
	end
	return obj
end

local atmos, bloom, grade, rays, dof
local emitterPart
local emitters = {}
local ambience = {}
local current

------------------------------------------------------------------ Particle presets

local function makeEmitter(name, props)
	local e = Instance.new("ParticleEmitter")
	e.Name = name
	e.Enabled = false
	e.Shape = Enum.ParticleEmitterShape.Box
	e.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	e.LockedToPart = false
	for k, v in props do
		e[k] = v
	end
	e.Parent = emitterPart
	emitters[name] = e
	return e
end

local function buildEmitters()
	emitterPart = Instance.new("Part")
	emitterPart.Name = "WeatherVolume"
	emitterPart.Anchored = true
	emitterPart.CanCollide = false
	emitterPart.CanQuery = false
	emitterPart.CanTouch = false
	emitterPart.Transparency = 1
	emitterPart.Size = Vector3.new(110, 50, 110)
	emitterPart.Parent = workspace.CurrentCamera

	makeEmitter("Motes", {
		Texture = SPARKLE,
		Color = ColorSequence.new(Color3.fromRGB(255, 236, 200)),
		LightEmission = 0.6,
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.5, 0.12), NumberSequenceKeypoint.new(1, 0) }),
		Transparency = NumberSequence.new(0.3),
		Rate = 30,
		Lifetime = NumberRange.new(5, 9),
		Speed = NumberRange.new(0.3, 1),
		SpreadAngle = Vector2.new(180, 180),
		Acceleration = Vector3.new(1.2, 0.2, 0),
	})
	makeEmitter("Fireflies", {
		Texture = SPARKLE,
		Color = ColorSequence.new(Color3.fromRGB(210, 255, 120)),
		LightEmission = 1,
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.2, 0.28), NumberSequenceKeypoint.new(0.8, 0.22), NumberSequenceKeypoint.new(1, 0) }),
		Rate = 22,
		Lifetime = NumberRange.new(4, 8),
		Speed = NumberRange.new(0.4, 1.6),
		SpreadAngle = Vector2.new(180, 180),
		RotSpeed = NumberRange.new(-30, 30),
		Drag = 0.5,
	})
	makeEmitter("Spores", {
		Texture = SMOKE,
		Color = ColorSequence.new(Color3.fromRGB(190, 220, 170)),
		Size = NumberSequence.new(6, 14),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.4, 0.88), NumberSequenceKeypoint.new(1, 1) }),
		Rate = 4,
		Lifetime = NumberRange.new(8, 12),
		Speed = NumberRange.new(0.2, 0.6),
		SpreadAngle = Vector2.new(180, 180),
	})
	makeEmitter("Snow", {
		Texture = SPARKLE,
		Color = ColorSequence.new(Color3.fromRGB(255, 255, 255)),
		LightEmission = 0.2,
		Size = NumberSequence.new(0.16, 0.12),
		Rate = 260,
		Lifetime = NumberRange.new(5, 8),
		Speed = NumberRange.new(1, 3),
		SpreadAngle = Vector2.new(25, 25),
		EmissionDirection = Enum.NormalId.Bottom,
		Acceleration = Vector3.new(6, -9, 2),
		Drag = 0.3,
	})
	makeEmitter("Blizzard", {
		Texture = SMOKE,
		Color = ColorSequence.new(Color3.fromRGB(235, 242, 255)),
		Size = NumberSequence.new(8, 18),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.4, 0.85), NumberSequenceKeypoint.new(1, 1) }),
		Rate = 6,
		Lifetime = NumberRange.new(3, 5),
		Speed = NumberRange.new(10, 18),
		EmissionDirection = Enum.NormalId.Right,
		SpreadAngle = Vector2.new(10, 10),
	})
	makeEmitter("Embers", {
		Texture = SPARKLE,
		Color = ColorSequence.new(Color3.fromRGB(255, 170, 70), Color3.fromRGB(255, 60, 20)),
		LightEmission = 1,
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.22), NumberSequenceKeypoint.new(1, 0) }),
		Rate = 45,
		Lifetime = NumberRange.new(3, 6),
		Speed = NumberRange.new(1, 3),
		SpreadAngle = Vector2.new(60, 60),
		EmissionDirection = Enum.NormalId.Top,
		Acceleration = Vector3.new(1.5, 3, 0),
	})
	makeEmitter("Ash", {
		Texture = SPARKLE,
		Color = ColorSequence.new(Color3.fromRGB(120, 112, 108)),
		LightEmission = 0,
		Size = NumberSequence.new(0.18),
		Rate = 90,
		Lifetime = NumberRange.new(6, 10),
		Speed = NumberRange.new(0.5, 1.5),
		EmissionDirection = Enum.NormalId.Bottom,
		Acceleration = Vector3.new(0.8, -2, 0.5),
		RotSpeed = NumberRange.new(-60, 60),
	})
	makeEmitter("Summit", {
		Texture = SPARKLE,
		Color = ColorSequence.new(Color3.fromRGB(255, 250, 240)),
		LightEmission = 0.8,
		Size = NumberSequence.new(0.12),
		Rate = 70,
		Lifetime = NumberRange.new(3, 6),
		Speed = NumberRange.new(2, 5),
		EmissionDirection = Enum.NormalId.Right,
		SpreadAngle = Vector2.new(20, 20),
		Acceleration = Vector3.new(4, -1, 0),
	})
end

local PARTICLE_SETS = {
	Motes = { "Motes" },
	Fireflies = { "Fireflies", "Spores" },
	Snow = { "Snow", "Blizzard" },
	Embers = { "Embers", "Ash" },
	Summit = { "Summit" },
}

------------------------------------------------------------------ Ambient audio

local function buildAmbience()
	for id, soundId in Config.Sounds do
		if soundId ~= "" and Zones.ById[id] then
			local s = Instance.new("Sound")
			s.Name = "Ambience_" .. id
			s.SoundId = soundId
			s.Looped = true
			s.Volume = 0
			s.Parent = SoundService
			s:Play()
			ambience[id] = s
		end
	end
end

------------------------------------------------------------------ Applying a zone

function Atmosphere.Apply(zone, instant)
	if current == zone then
		return
	end
	current = zone
	local info = TweenInfo.new(if instant then 0 else 5, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
	local function tween(obj, props)
		if instant then
			for k, v in props do
				obj[k] = v
			end
		else
			TweenService:Create(obj, info, props):Play()
		end
	end
	tween(Lighting, zone.Light)
	tween(atmos, zone.Atmosphere)
	tween(grade, zone.Grade)
	tween(bloom, { Intensity = zone.Bloom })
	tween(rays, { Intensity = zone.SunRays })

	local wanted = {}
	for _, name in PARTICLE_SETS[zone.Particles] or {} do
		wanted[name] = true
	end
	for name, e in emitters do
		e.Enabled = wanted[name] == true
	end
	for id, s in ambience do
		TweenService:Create(s, TweenInfo.new(4), { Volume = if id == zone.Id then 0.5 else 0 }):Play()
	end
	Atmosphere.Changed:Fire(zone)
end

------------------------------------------------------------------ Init

function Atmosphere.Init()
	Lighting.GlobalShadows = true
	Lighting.EnvironmentDiffuseScale = 1
	Lighting.EnvironmentSpecularScale = 1
	Lighting.Ambient = Color3.fromRGB(40, 38, 44)
	pcall(function()
		Lighting.ShadowSoftness = 0.3
	end)
	Lighting.GeographicLatitude = 30

	atmos = Lighting:FindFirstChildOfClass("Atmosphere") or ensure("Atmosphere", "Atmosphere")
	bloom = ensure("BloomEffect", "PVPEAK_Bloom")
	bloom.Threshold = 1.6
	bloom.Size = 30
	grade = ensure("ColorCorrectionEffect", "PVPEAK_Grade")
	rays = ensure("SunRaysEffect", "PVPEAK_SunRays")
	rays.Spread = 0.6
	dof = ensure("DepthOfFieldEffect", "PVPEAK_DOF")
	dof.FarIntensity = 0.12
	dof.FocusDistance = 40
	dof.InFocusRadius = 60
	dof.NearIntensity = 0

	buildEmitters()
	buildAmbience()
	Atmosphere.Apply(Zones.List[1], true)

	local flickerLights = {}
	local function addFlicker(light)
		flickerLights[light] = light.Brightness
	end
	for _, l in CollectionService:GetTagged("FlickerLight") do
		addFlicker(l)
	end
	CollectionService:GetInstanceAddedSignal("FlickerLight"):Connect(addFlicker)
	CollectionService:GetInstanceRemovedSignal("FlickerLight"):Connect(function(l)
		flickerLights[l] = nil
	end)

	local pickups = {}
	local function addPickup(model)
		local display = model:WaitForChild("Display", 5)
		if display then
			pickups[model] = { Display = display, Base = display:GetPivot(), Phase = math.random() * 10 }
		end
	end
	for _, m in CollectionService:GetTagged("Pickup") do
		task.spawn(addPickup, m)
	end
	CollectionService:GetInstanceAddedSignal("Pickup"):Connect(addPickup)
	CollectionService:GetInstanceRemovedSignal("Pickup"):Connect(function(m)
		pickups[m] = nil
	end)

	local scrolls = {}
	for _, t in CollectionService:GetTagged("ScrollTexture") do
		scrolls[t] = true
	end
	CollectionService:GetInstanceAddedSignal("ScrollTexture"):Connect(function(t)
		scrolls[t] = true
	end)
	CollectionService:GetInstanceRemovedSignal("ScrollTexture"):Connect(function(t)
		scrolls[t] = nil
	end)

	local checkTimer = 0
	RunService.RenderStepped:Connect(function(dt)
		local cam = workspace.CurrentCamera
		if not cam then
			return
		end
		if emitterPart.Parent ~= cam then
			emitterPart.Parent = cam
		end
		emitterPart.CFrame = CFrame.new(cam.CFrame.Position + Vector3.new(0, 10, 0))

		local t = os.clock()
		for light, base in flickerLights do
			light.Brightness = base * (0.85 + 0.15 * math.noise(t * 3, base * 10))
		end
		for tex in scrolls do
			tex.OffsetStudsV = -(t * 18) % 14
		end
		for model, data in pickups do
			if model.Parent then
				data.Display:PivotTo(data.Base * CFrame.new(0, math.sin(t * 2 + data.Phase) * 0.35, 0) * CFrame.Angles(0, t * 1.2 + data.Phase, 0))
			else
				pickups[model] = nil
			end
		end

		checkTimer -= dt
		if checkTimer <= 0 then
			checkTimer = 0.5
			local char = player.Character
			local root = char and char:FindFirstChild("HumanoidRootPart")
			local y = if root then root.Position.Y else cam.CFrame.Position.Y
			Atmosphere.Apply((Zones.GetZoneForY(y)))
		end
	end)
end

function Atmosphere.Current()
	return current
end

return Atmosphere
