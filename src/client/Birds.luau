--!nocheck
-- Flocks of birds circling the mountain. Built and animated only on your screen, so they cost the server nothing.
-- Gulls glide over the beach, dark birds circle the middle of the mountain, swifts dart near the peak.

local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Birds = {}

local FLOCKS = {
	{ Kind = "Gull", Count = 5, MinY = 26, MaxY = 70, Ring = { 440, 640 }, Speed = 0.035 },
	{ Kind = "Gull", Count = 4, MinY = 30, MaxY = 80, Ring = { 460, 700 }, Speed = -0.03 },
	{ Kind = "Gull", Count = 3, MinY = 40, MaxY = 90, Ring = { 420, 560 }, Speed = 0.04 },
	{ Kind = "Dark", Count = 6, MinY = 180, MaxY = 320, Speed = 0.03 },
	{ Kind = "Dark", Count = 5, MinY = 340, MaxY = 520, Speed = -0.035 },
	{ Kind = "Dark", Count = 4, MinY = 540, MaxY = 700, Speed = 0.04 },
	{ Kind = "Swift", Count = 7, MinY = 720, MaxY = 900, Speed = 0.08 },
}

local LOOKS = {
	Gull = { Body = Color3.fromRGB(240, 240, 236), Wing = Color3.fromRGB(205, 210, 214), Tip = Color3.fromRGB(60, 60, 64), Scale = 1 },
	Dark = { Body = Color3.fromRGB(40, 38, 42), Wing = Color3.fromRGB(30, 28, 32), Tip = Color3.fromRGB(20, 20, 22), Scale = 1.3 },
	Swift = { Body = Color3.fromRGB(70, 66, 80), Wing = Color3.fromRGB(56, 52, 66), Tip = Color3.fromRGB(30, 28, 36), Scale = 0.75 },
}

-- rough radius of the mountain at a given height, so birds never fly through it
local function mountainRadius(y)
	local base = ReplicatedStorage:GetAttribute("BaseY") or 10
	local peak = ReplicatedStorage:GetAttribute("PeakY") or 880
	local t = math.clamp((y - base) / math.max(1, peak - base), 0, 1)
	return 34 + 290 * (1 - t) ^ 0.85
end

local function makePart(size, color, shape)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = Enum.Material.SmoothPlastic
	p.Size = size
	p.Color = color
	if shape then
		p.Shape = shape
	end
	return p
end

function Birds.Init()
	local folder = Instance.new("Folder")
	folder.Name = "Birds"
	folder.Parent = workspace.CurrentCamera

	local rng = Random.new()
	local birds = {}
	for _, f in FLOCKS do
		local look = LOOKS[f.Kind]
		local y = rng:NextNumber(f.MinY, f.MaxY)
		local ring = f.Ring or { mountainRadius(y) + 130, mountainRadius(y) + 230 }
		local flock = {
			Y = y,
			Radius = rng:NextNumber(ring[1], ring[2]),
			Speed = f.Speed * rng:NextNumber(0.8, 1.2),
			Phase = rng:NextNumber(0, math.pi * 2),
			Kind = f.Kind,
		}
		for i = 1, f.Count do
			local s = look.Scale
			local body = makePart(Vector3.new(0.7, 0.55, 1.8) * s, look.Body, Enum.PartType.Ball)
			local left = makePart(Vector3.new(2.3, 0.08, 0.8) * s, look.Wing)
			local right = makePart(Vector3.new(2.3, 0.08, 0.8) * s, look.Wing)
			local leftTip = makePart(Vector3.new(0.9, 0.08, 0.6) * s, look.Tip)
			local rightTip = makePart(Vector3.new(0.9, 0.08, 0.6) * s, look.Tip)
			for _, p in { body, left, right, leftTip, rightTip } do
				p.Parent = folder
			end
			table.insert(birds, {
				Flock = flock,
				Parts = { body, left, right, leftTip, rightTip },
				Offset = Vector3.new(rng:NextNumber(-14, 14), rng:NextNumber(-5, 5), rng:NextNumber(-14, 14)),
				AngleOffset = rng:NextNumber(-0.06, 0.06),
				FlapSpeed = (if f.Kind == "Swift" then 16 else if f.Kind == "Gull" then 7 else 6) * rng:NextNumber(0.85, 1.15),
				FlapPhase = rng:NextNumber(0, math.pi * 2),
				Scale = look.Scale,
			})
		end
	end

	local parts, cframes = {}, {}
	RunService.RenderStepped:Connect(function()
		local t = os.clock()
		table.clear(parts)
		table.clear(cframes)
		for _, b in birds do
			local f = b.Flock
			local angle = f.Phase + f.Speed * t + b.AngleOffset
			local dir = math.sign(f.Speed)
			local pos = Vector3.new(math.cos(angle) * f.Radius, f.Y + math.sin(t * 0.4 + f.Phase) * 8, math.sin(angle) * f.Radius) + b.Offset
			local heading = Vector3.new(-math.sin(angle), 0, math.cos(angle)) * dir
			local cf = CFrame.lookAt(pos, pos + heading) * CFrame.Angles(0, 0, -dir * 0.22)
			-- birds glide for a while, then flap
			local glide = math.sin(t * 0.5 + b.FlapPhase) > 0.35
			local flap = if glide then 0.12 + math.sin(t * 2 + b.FlapPhase) * 0.05 else math.sin(t * b.FlapSpeed + b.FlapPhase) * 0.65
			local s = b.Scale
			local half = 0.3 * s
			local lw = cf * CFrame.new(-half, 0, 0) * CFrame.Angles(0, 0, flap) * CFrame.new(-1.15 * s, 0, 0)
			local rw = cf * CFrame.new(half, 0, 0) * CFrame.Angles(0, 0, -flap) * CFrame.new(1.15 * s, 0, 0)
			local p = b.Parts
			table.insert(parts, p[1])
			table.insert(cframes, cf)
			table.insert(parts, p[2])
			table.insert(cframes, lw)
			table.insert(parts, p[3])
			table.insert(cframes, rw)
			table.insert(parts, p[4])
			table.insert(cframes, lw * CFrame.new(-1.15 * s, 0, 0) * CFrame.Angles(0, 0, flap * 0.6) * CFrame.new(-0.45 * s, 0, 0.1 * s))
			table.insert(parts, p[5])
			table.insert(cframes, rw * CFrame.new(1.15 * s, 0, 0) * CFrame.Angles(0, 0, -flap * 0.6) * CFrame.new(0.45 * s, 0, 0.1 * s))
		end
		workspace:BulkMoveTo(parts, cframes, Enum.BulkMoveMode.FireCFrameChanged)
	end)
end

return Birds
