--!nocheck
-- Server side of every tool use + the shove. All hits are decided here, never on the client.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Defs = require(Shared.ItemDefs)
local Net = require(Shared.Net)
local Stats = require(script.Parent.Stats)
local Items = require(script.Parent.Items)

local Actions = {}

local function now()
	return workspace:GetServerTimeNow()
end

local function alive(player)
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if hum and root and hum.Health > 0 then
		return char, hum, root
	end
	return nil
end

local function playerFromPart(part)
	local model = part and part:FindFirstAncestorOfClass("Model")
	while model do
		local p = Players:GetPlayerFromCharacter(model)
		if p then
			return p
		end
		model = model:FindFirstAncestorOfClass("Model")
	end
	return nil
end

local function flat(v)
	local f = Vector3.new(v.X, 0, v.Z)
	if f.Magnitude < 1e-3 then
		return Vector3.new(0, 0, -1)
	end
	return f.Unit
end

-- Push a player. keepGrip = they stay on the wall but lose stamina.
function Actions.Hit(victim, attacker, velocity, injury, stun, reason, keepGrip)
	if not alive(victim) then
		return
	end
	Stats.Injure(victim, injury or 0, reason or "was knocked off the mountain", attacker)
	Net.Get("Knockback"):FireClient(victim, velocity, stun or 0.4, keepGrip == true)
end

local function effectsFolder()
	return workspace:FindFirstChild("Effects")
end

local function flash(position, color, size)
	local p = Instance.new("Part")
	p.Shape = Enum.PartType.Ball
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = Enum.Material.Neon
	p.Color = color
	p.Size = Vector3.one * (size or 2)
	p.Position = position
	p.Transparency = 0.2
	p.Parent = effectsFolder()
	TweenService:Create(p, TweenInfo.new(0.35), { Size = Vector3.one * (size or 2) * 2.5, Transparency = 1 }):Play()
	Debris:AddItem(p, 0.4)
end

local function projectile(from, to, color, size, duration)
	local p = Instance.new("Part")
	p.Shape = Enum.PartType.Ball
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Material = Enum.Material.SmoothPlastic
	p.Color = color
	p.Size = Vector3.one * size
	p.Position = from
	p.Parent = effectsFolder()
	TweenService:Create(p, TweenInfo.new(duration, Enum.EasingStyle.Linear), { Position = to }):Play()
	Debris:AddItem(p, duration + 0.05)
end

local function excludeParams(extra)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local list = { workspace.Pickups, workspace.Effects }
	for _, x in extra or {} do
		table.insert(list, x)
	end
	params.FilterDescendantsInstances = list
	params.IgnoreWater = true
	return params
end

local function cutNear(position, radius, attacker)
	local cut = false
	for _, obj in CollectionService:GetTagged("Cuttable") do
		local pv = obj:IsA("Model") and obj:GetPivot().Position or obj.Position
		local top = obj:GetAttribute("Top")
		if (pv - position).Magnitude < radius or (top and (top - position).Magnitude < radius) then
			flash(pv, Color3.fromRGB(255, 220, 150), 2)
			obj:Destroy()
			cut = true
		end
	end
	if cut then
		Net.Get("Notify"):FireClient(attacker, "Cut!", "info")
	end
	return cut
end

local function cutObject(part)
	local node = part
	while node and node ~= workspace do
		if CollectionService:HasTag(node, "Cuttable") then
			node:Destroy()
			return true
		end
		node = node.Parent
	end
	return false
end

local function othersInCone(player, origin, look, range, minDot)
	local hits = {}
	for _, other in Players:GetPlayers() do
		if other ~= player then
			local _, _, oroot = alive(other)
			if oroot then
				local offset = oroot.Position - origin
				local dist = offset.Magnitude
				if dist < range and dist > 0.01 and look:Dot(offset.Unit) > minDot then
					table.insert(hits, { Player = other, Root = oroot, Offset = offset, Dist = dist })
				end
			end
		end
	end
	table.sort(hits, function(a, b)
		return a.Dist < b.Dist
	end)
	return hits
end

------------------------------------------------------------------ Handlers

local handlers = {}

handlers.IcePick = function(player, tool, root, payload)
	local look = root.CFrame.LookVector
	local minDot = if payload.Climbing then -0.6 else 0.2
	local hits = othersInCone(player, root.Position, look, 9, minDot)
	for _, h in hits do
		local dir = flat(h.Offset)
		Actions.Hit(h.Player, player, dir * 70 + Vector3.new(0, 32, 0), 8, 0.6, "was picked off the wall")
		flash(h.Root.Position, Color3.fromRGB(255, 240, 220), 1.5)
	end
	cutNear(root.Position + look * 4, 7, player)
	return true
end

handlers.Slingshot = function(player, tool, root, payload, char)
	local head = char:FindFirstChild("Head") or root
	local origin = head.Position
	local target = payload.Target
	if typeof(target) ~= "Vector3" then
		return false
	end
	local dir = target - origin
	if dir.Magnitude < 0.1 then
		return false
	end
	dir = dir.Unit * 170
	local res = workspace:Raycast(origin, dir, excludeParams({ char }))
	local hitPos = if res then res.Position else origin + dir
	projectile(origin, hitPos, Color3.fromRGB(150, 146, 140), 0.45, (hitPos - origin).Magnitude / 260)
	if res then
		local victim = playerFromPart(res.Instance)
		task.delay((hitPos - origin).Magnitude / 260, function()
			if victim then
				Actions.Hit(victim, player, dir.Unit * 52 + Vector3.new(0, 22, 0), 5, 0.5, "was sniped off a ledge")
				flash(hitPos, Color3.fromRGB(255, 255, 255), 1.2)
				Net.Get("Notify"):FireClient(player, "Hit!", "hit")
			elseif cutObject(res.Instance) then
				flash(hitPos, Color3.fromRGB(255, 220, 150), 1.5)
				Net.Get("Notify"):FireClient(player, "Cut!", "info")
			end
		end)
	end
	return true
end

handlers.GaleHorn = function(player, tool, root, payload)
	local look = if payload.Climbing then root.CFrame.LookVector * -1 else root.CFrame.LookVector
	local hits = othersInCone(player, root.Position, look, 36, 0.45)
	for _, h in hits do
		local strength = 95 * (1 - h.Dist / 50)
		Actions.Hit(h.Player, player, h.Offset.Unit * strength + Vector3.new(0, 30, 0), 3, 0.8, "was blown off the mountain")
	end
	-- visual gust
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Material = Enum.Material.ForceField
	p.Color = Color3.fromRGB(200, 230, 255)
	p.Shape = Enum.PartType.Ball
	p.Size = Vector3.one * 4
	p.Position = root.Position + look * 4
	p.Parent = effectsFolder()
	TweenService:Create(p, TweenInfo.new(0.5), { Size = Vector3.one * 26, Position = root.Position + look * 20, Transparency = 1 }):Play()
	Debris:AddItem(p, 0.55)
	return true
end

handlers.GreaseJar = function(player, tool, root, payload, char)
	local head = char:FindFirstChild("Head") or root
	local target = payload.Target
	if typeof(target) ~= "Vector3" then
		return false
	end
	local dir = target - head.Position
	if dir.Magnitude > 90 then
		dir = dir.Unit * 90
	end
	if dir.Magnitude < 0.5 then
		return false
	end
	local res = workspace:Raycast(head.Position, dir.Unit * (dir.Magnitude + 4), excludeParams({ char }))
	if not res then
		Net.Get("Notify"):FireClient(player, "Missed. Aim at a surface", "warn")
		return false
	end
	local t = (res.Position - head.Position).Magnitude / 120
	projectile(head.Position, res.Position, Color3.fromRGB(150, 170, 60), 0.9, t)
	task.delay(t, function()
		local n = res.Normal
		local perp = n:Cross(Vector3.xAxis)
		if perp.Magnitude < 0.1 then
			perp = n:Cross(Vector3.zAxis)
		end
		perp = perp.Unit
		local splat = Instance.new("Part")
		splat.Name = "Grease"
		splat.Shape = Enum.PartType.Cylinder
		splat.Size = Vector3.new(0.25, 20, 20)
		splat.CFrame = CFrame.fromMatrix(res.Position + n * 0.1, n, perp)
		splat.Material = Enum.Material.Glass
		splat.Color = Color3.fromRGB(120, 140, 40)
		splat.Transparency = 0.25
		splat.Reflectance = 0.15
		splat.Anchored = true
		splat.CanCollide = false
		splat.CanQuery = false
		splat.CanTouch = false
		splat:SetAttribute("Radius", 10)
		CollectionService:AddTag(splat, "Grease")
		splat.Parent = workspace.RoundObjects
		Debris:AddItem(splat, 30)
	end)
	return true
end

-- Throw something at the aim point; calls onLand(raycastResult) when it arrives.
local function throwAt(player, char, root, payload, maxRange, color, size, onLand)
	local head = char:FindFirstChild("Head") or root
	local target = payload.Target
	if typeof(target) ~= "Vector3" then
		return false
	end
	local dir = target - head.Position
	if dir.Magnitude < 0.5 then
		return false
	end
	if dir.Magnitude > maxRange then
		dir = dir.Unit * maxRange
	end
	local res = workspace:Raycast(head.Position, dir.Unit * (dir.Magnitude + 4), excludeParams({ char }))
	if not res then
		Net.Get("Notify"):FireClient(player, "Missed. Aim at a surface", "warn")
		return false
	end
	local t = (res.Position - head.Position).Magnitude / 110
	projectile(head.Position, res.Position, color, size, t)
	task.delay(t, onLand, res)
	return true
end

local function frameOnSurface(res)
	local n = res.Normal
	local perp = n:Cross(Vector3.xAxis)
	if perp.Magnitude < 0.1 then
		perp = n:Cross(Vector3.zAxis)
	end
	return CFrame.fromMatrix(res.Position + n * 0.1, n, perp.Unit)
end

handlers.FrostFlask = function(player, tool, root, payload, char)
	return throwAt(player, char, root, payload, 90, Color3.fromRGB(170, 220, 255), 0.9, function(res)
		local patch = Instance.new("Part")
		patch.Name = "Frost"
		patch.Shape = Enum.PartType.Cylinder
		patch.Size = Vector3.new(0.3, 22, 22)
		patch.CFrame = frameOnSurface(res)
		patch.Material = Enum.Material.Ice
		patch.Color = Color3.fromRGB(196, 230, 255)
		patch.Transparency = 0.15
		patch.Anchored = true
		patch.CanCollide = false
		patch.CanQuery = false
		patch.CanTouch = false
		patch:SetAttribute("Radius", 11)
		CollectionService:AddTag(patch, "Frost")
		local mist = Instance.new("ParticleEmitter")
		mist.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		mist.Color = ColorSequence.new(Color3.fromRGB(220, 240, 255))
		mist.Size = NumberSequence.new(0.2)
		mist.Rate = 10
		mist.Lifetime = NumberRange.new(1, 2)
		mist.Speed = NumberRange.new(0.5, 1)
		mist.Parent = patch
		patch.Parent = workspace.RoundObjects
		flash(res.Position, Color3.fromRGB(200, 235, 255), 3)
		Debris:AddItem(patch, 35)
	end)
end

handlers.SmokeBomb = function(player, tool, root, payload, char)
	return throwAt(player, char, root, payload, 70, Color3.fromRGB(50, 52, 58), 0.8, function(res)
		local core = Instance.new("Part")
		core.Name = "Smoke"
		core.Size = Vector3.new(24, 14, 24)
		core.CFrame = CFrame.new(res.Position + Vector3.new(0, 5, 0))
		core.Transparency = 1
		core.Anchored = true
		core.CanCollide = false
		core.CanQuery = false
		core.CanTouch = false
		local smoke = Instance.new("ParticleEmitter")
		smoke.Texture = "rbxasset://textures/particles/smoke_main.dds"
		smoke.Color = ColorSequence.new(Color3.fromRGB(150, 148, 150), Color3.fromRGB(110, 108, 112))
		smoke.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.15, 0.15), NumberSequenceKeypoint.new(0.8, 0.3), NumberSequenceKeypoint.new(1, 1) })
		smoke.Size = NumberSequence.new(8, 16)
		smoke.Rate = 40
		smoke.Lifetime = NumberRange.new(4, 6)
		smoke.Speed = NumberRange.new(1, 3)
		smoke.SpreadAngle = Vector2.new(180, 180)
		smoke.RotSpeed = NumberRange.new(-20, 20)
		smoke.Shape = Enum.ParticleEmitterShape.Box
		smoke.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
		smoke.Parent = core
		core.Parent = workspace.RoundObjects
		task.delay(12, function()
			smoke.Enabled = false
		end)
		Debris:AddItem(core, 18)
	end)
end

handlers.Bola = function(player, tool, root, payload, char)
	local head = char:FindFirstChild("Head") or root
	local target = payload.Target
	if typeof(target) ~= "Vector3" then
		return false
	end
	local dir = target - head.Position
	if dir.Magnitude < 0.1 then
		return false
	end
	dir = dir.Unit * 110
	local res = workspace:Raycast(head.Position, dir, excludeParams({ char }))
	local hitPos = if res then res.Position else head.Position + dir
	local t = (hitPos - head.Position).Magnitude / 140
	projectile(head.Position, hitPos, Color3.fromRGB(120, 90, 60), 1, t)
	local victim = res and playerFromPart(res.Instance)
	if victim then
		task.delay(t, function()
			Stats.Injure(victim, 4, "got tangled in a bola", player)
			Net.Get("Stun"):FireClient(victim, 1.8)
			Net.Get("Knockback"):FireClient(victim, Vector3.new(0, -12, 0), 0, false)
			flash(hitPos, Color3.fromRGB(230, 200, 150), 1.5)
			Net.Get("Notify"):FireClient(player, "Tangled " .. victim.DisplayName .. "!", "hit")
		end)
	end
	return true
end

handlers.GrappleHook = function(player, tool, root, payload, char)
	local head = char:FindFirstChild("Head") or root
	local target = payload.Target
	if typeof(target) ~= "Vector3" then
		return false
	end
	local dir = target - head.Position
	if dir.Magnitude < 4 then
		return false
	end
	local res = workspace:Raycast(head.Position, dir.Unit * 72, excludeParams({ char }))
	if not res or playerFromPart(res.Instance) then
		Net.Get("Notify"):FireClient(player, "Nothing to hook onto (max 70 studs)", "warn")
		return false
	end
	local dist = (res.Position - root.Position).Magnitude
	-- rope visual
	local rope = Instance.new("Part")
	rope.Anchored = true
	rope.CanCollide = false
	rope.CanQuery = false
	rope.CanTouch = false
	rope.Material = Enum.Material.Fabric
	rope.Color = Color3.fromRGB(184, 146, 92)
	rope.Size = Vector3.new(0.25, 0.25, (res.Position - head.Position).Magnitude)
	rope.CFrame = CFrame.lookAt((res.Position + head.Position) / 2, res.Position)
	rope.Parent = workspace.Effects
	Debris:AddItem(rope, 0.5)
	local pull = (res.Position - root.Position).Unit * math.clamp(dist * 2, 45, 115) + Vector3.new(0, 18, 0)
	Net.Get("Launch"):FireClient(player, pull)
	return true
end

local function groundAhead(char, root, distance)
	local origin = root.Position + flat(root.CFrame.LookVector) * distance + Vector3.new(0, 3, 0)
	return workspace:Raycast(origin, Vector3.new(0, -14, 0), excludeParams({ char }))
end

local function addTouchTrap(trigger, owner, onVictim)
	local fired = false
	trigger.Touched:Connect(function(hit)
		if fired then
			return
		end
		local victim = playerFromPart(hit)
		if victim and victim ~= owner and alive(victim) then
			fired = true
			onVictim(victim)
		end
	end)
end

handlers.BearTrap = function(player, tool, root, payload, char)
	if payload.Climbing then
		Net.Get("Notify"):FireClient(player, "Set traps on solid ground", "warn")
		return false
	end
	local res = groundAhead(char, root, 4)
	if not res then
		return false
	end
	local model = Instance.new("Model")
	model.Name = "BearTrap"
	local base = Instance.new("Part")
	base.Shape = Enum.PartType.Cylinder
	base.Size = Vector3.new(0.3, 3.2, 3.2)
	base.CFrame = CFrame.new(res.Position + Vector3.new(0, 0.1, 0)) * CFrame.Angles(0, 0, math.rad(90))
	base.Material = Enum.Material.Metal
	base.Color = Color3.fromRGB(60, 56, 54)
	base.Anchored = true
	base.CanCollide = false
	base.Parent = model
	local jaws = {}
	for _, side in { -1, 1 } do
		local jaw = Instance.new("Part")
		jaw.Size = Vector3.new(3, 0.2, 0.25)
		jaw.CFrame = CFrame.new(res.Position + Vector3.new(0, 0.3, side * 1.3))
		jaw.Material = Enum.Material.Metal
		jaw.Color = Color3.fromRGB(140, 136, 130)
		jaw.Anchored = true
		jaw.CanCollide = false
		jaw.CanTouch = false
		jaw.Parent = model
		table.insert(jaws, { Part = jaw, Side = side })
	end
	local trigger = Instance.new("Part")
	trigger.Size = Vector3.new(3.4, 2, 3.4)
	trigger.CFrame = CFrame.new(res.Position + Vector3.new(0, 1, 0))
	trigger.Transparency = 1
	trigger.Anchored = true
	trigger.CanCollide = false
	trigger.CanQuery = false
	trigger.Parent = model
	model.Parent = workspace.RoundObjects
	addTouchTrap(trigger, player, function(victim)
		for _, j in jaws do
			TweenService:Create(j.Part, TweenInfo.new(0.08), { CFrame = CFrame.new(res.Position + Vector3.new(0, 1, 0)) * CFrame.Angles(j.Side * math.rad(70), 0, 0) }):Play()
		end
		Stats.Injure(victim, 14, "got caught in a bear trap", player)
		Net.Get("Stun"):FireClient(victim, 2.5)
		Net.Get("Notify"):FireClient(player, victim.DisplayName .. " stepped in your trap", "hit")
		Debris:AddItem(model, 2.5)
	end)
	Debris:AddItem(model, 120)
	return true
end

handlers.SlickPeel = function(player, tool, root, payload, char)
	if payload.Climbing then
		return false
	end
	local res = groundAhead(char, root, 3)
	if not res then
		return false
	end
	local peel = Instance.new("Part")
	peel.Name = "SlickPeel"
	peel.Size = Vector3.new(1.4, 0.25, 1.6)
	peel.CFrame = CFrame.new(res.Position + Vector3.new(0, 0.15, 0)) * CFrame.Angles(0, math.random() * math.pi * 2, 0)
	peel.Material = Enum.Material.SmoothPlastic
	peel.Color = Color3.fromRGB(240, 210, 70)
	peel.Anchored = true
	peel.CanCollide = false
	peel.Parent = workspace.RoundObjects
	local trigger = Instance.new("Part")
	trigger.Size = Vector3.new(2.6, 2, 2.6)
	trigger.CFrame = peel.CFrame + Vector3.new(0, 1, 0)
	trigger.Transparency = 1
	trigger.Anchored = true
	trigger.CanCollide = false
	trigger.CanQuery = false
	trigger.Parent = peel
	addTouchTrap(trigger, player, function(victim)
		local _, vhum, vroot = alive(victim)
		local dir = flat(vhum.MoveDirection.Magnitude > 0.1 and vhum.MoveDirection or vroot.CFrame.LookVector)
		Actions.Hit(victim, player, dir * 48 + Vector3.new(0, 18, 0), 4, 1.3, "slipped on a peel")
		peel:Destroy()
	end)
	Debris:AddItem(peel, 120)
	return true
end

handlers.Boulder = function(player, tool, root, payload, char)
	if payload.Climbing then
		Net.Get("Notify"):FireClient(player, "You need both hands for that", "warn")
		return false
	end
	local look = flat(root.CFrame.LookVector)
	local ball = Instance.new("Part")
	ball.Name = "Boulder"
	ball.Shape = Enum.PartType.Ball
	ball.Size = Vector3.one * 8
	ball.Material = Enum.Material.Slate
	ball.Color = Color3.fromRGB(88, 86, 92)
	ball.Position = root.Position + look * 7 + Vector3.new(0, 3, 0)
	ball.CustomPhysicalProperties = PhysicalProperties.new(3, 0.5, 0.2)
	ball.Parent = workspace.RoundObjects
	ball:SetNetworkOwner(nil)
	ball.AssemblyLinearVelocity = look * 55 + Vector3.new(0, 8, 0)
	ball.AssemblyAngularVelocity = look:Cross(Vector3.yAxis) * -10
	local dust = Instance.new("ParticleEmitter")
	dust.Texture = "rbxasset://textures/particles/smoke_main.dds"
	dust.Color = ColorSequence.new(Color3.fromRGB(150, 140, 130))
	dust.Transparency = NumberSequence.new(0.6, 1)
	dust.Size = NumberSequence.new(2, 5)
	dust.Rate = 12
	dust.Lifetime = NumberRange.new(1, 2)
	dust.Speed = NumberRange.new(0.5, 1)
	dust.Parent = ball
	local spawnTime = os.clock()
	local hitAlready = {}
	ball.Touched:Connect(function(hit)
		local victim = playerFromPart(hit)
		if not victim or hitAlready[victim] then
			return
		end
		if victim == player and os.clock() - spawnTime < 1.5 then
			return
		end
		if ball.AssemblyLinearVelocity.Magnitude < 12 then
			return
		end
		hitAlready[victim] = true
		local _, _, vroot = alive(victim)
		if not vroot then
			return
		end
		local away = (vroot.Position - ball.Position)
		away = if away.Magnitude > 0.1 then away.Unit else Vector3.yAxis
		Actions.Hit(victim, player, away * 70 + ball.AssemblyLinearVelocity * 0.4 + Vector3.new(0, 30, 0), 18, 1, "was flattened by a boulder")
	end)
	Debris:AddItem(ball, 14)
	return true
end

handlers.Rope = function(player, tool, root, payload, char)
	if payload.Climbing then
		Net.Get("Notify"):FireClient(player, "Stand at a ledge edge to drop a rope", "warn")
		return false
	end
	local look = flat(root.CFrame.LookVector)
	local top = root.Position + look * 3.4 + Vector3.new(0, 1.5, 0)
	local params = excludeParams({ char })
	-- make sure nothing blocks the anchor point
	if workspace:Raycast(root.Position + Vector3.new(0, 1.5, 0), look * 3.4, params) then
		Net.Get("Notify"):FireClient(player, "Face out over the edge", "warn")
		return false
	end
	local down = workspace:Raycast(top, Vector3.new(0, -70, 0), params)
	local bottomY = if down then down.Position.Y else top.Y - 60
	local length = top.Y - bottomY
	if length < 10 then
		Net.Get("Notify"):FireClient(player, "Stand at a ledge edge to drop a rope", "warn")
		return false
	end
	local model = Instance.new("Model")
	model.Name = "Rope"
	local truss = Instance.new("TrussPart")
	truss.Size = Vector3.new(2, length, 2)
	truss.CFrame = CFrame.lookAt(top - Vector3.new(0, length / 2, 0), top - Vector3.new(0, length / 2, 0) + look)
	truss.Transparency = 1
	truss.Anchored = true
	truss.Parent = model
	local cord = Instance.new("Part")
	cord.Shape = Enum.PartType.Cylinder
	cord.Size = Vector3.new(length, 0.45, 0.45)
	cord.CFrame = CFrame.new(top - Vector3.new(0, length / 2, 0)) * CFrame.Angles(0, 0, math.rad(90))
	cord.Material = Enum.Material.Fabric
	cord.Color = Color3.fromRGB(184, 146, 92)
	cord.Anchored = true
	cord.CanCollide = false
	cord.Parent = model
	local anchor = Instance.new("Part")
	anchor.Size = Vector3.new(0.6, 0.6, 1.6)
	anchor.CFrame = CFrame.lookAt(top, top + look)
	anchor.Material = Enum.Material.Metal
	anchor.Color = Color3.fromRGB(180, 184, 190)
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.Parent = model
	model:SetAttribute("Top", top)
	CollectionService:AddTag(model, "Cuttable")
	model.Parent = workspace.RoundObjects
	return true
end

handlers.Piton = function(player, tool, root, payload)
	local n = payload.Normal
	if not payload.Climbing or typeof(n) ~= "Vector3" or n.Magnitude < 0.5 then
		Net.Get("Notify"):FireClient(player, "Use pitons while climbing", "warn")
		return false
	end
	n = n.Unit
	local out = flat(n)
	local wall = root.Position - out * 1.3
	local center = wall + out * 1.6 - Vector3.new(0, 3.1, 0)
	local ledge = Instance.new("Part")
	ledge.Name = "PitonLedge"
	ledge.Size = Vector3.new(4, 0.5, 3.2)
	ledge.CFrame = CFrame.lookAt(center, center - out)
	ledge.Material = Enum.Material.WoodPlanks
	ledge.Color = Color3.fromRGB(130, 96, 62)
	ledge.Anchored = true
	ledge.Parent = workspace.RoundObjects
	local spike = Instance.new("Part")
	spike.Size = Vector3.new(0.3, 0.3, 1.6)
	spike.CFrame = CFrame.lookAt(wall - Vector3.new(0, 2.6, 0), wall - Vector3.new(0, 2.6, 0) - out)
	spike.Material = Enum.Material.Metal
	spike.Color = Color3.fromRGB(190, 194, 200)
	spike.Anchored = true
	spike.CanCollide = false
	spike.Parent = ledge
	CollectionService:AddTag(ledge, "Cuttable")
	return true
end

------------------------------------------------------------------ Dispatch

function Actions.Init()
	Net.Get("UseTool").OnServerEvent:Connect(function(player, tool, payload)
		if typeof(tool) ~= "Instance" or not tool:IsA("Tool") then
			return
		end
		local char, hum, root = alive(player)
		if not char or tool.Parent ~= char then
			return
		end
		local id = tool:GetAttribute("ItemId")
		local def = id and Defs[id]
		if not def then
			return
		end
		if (tool:GetAttribute("NextUse") or 0) > now() then
			return
		end
		tool:SetAttribute("NextUse", now() + (def.Cooldown or 0.5))
		if typeof(payload) ~= "table" then
			payload = {}
		end
		payload.Climbing = payload.Climbing == true
		if def.Kind == "food" then
			Items.Consume(player, id)
			Items.UseOne(tool)
			return
		end
		local handler = handlers[id]
		if handler then
			local ok, used = pcall(handler, player, tool, root, payload, char, hum)
			if not ok then
				warn("[PVPEAK] tool error", id, used)
			elseif used then
				Items.UseOne(tool)
			end
		end
	end)

	local lastShove = {}
	Net.Get("Shove").OnServerEvent:Connect(function(player)
		local t = os.clock()
		if lastShove[player] and t - lastShove[player] < Config.Stamina.ShoveCooldown - 0.2 then
			return
		end
		lastShove[player] = t
		local _, _, root = alive(player)
		if not root then
			return
		end
		local hits = othersInCone(player, root.Position, root.CFrame.LookVector, 7.5, 0.15)
		local h = hits[1]
		if h then
			Actions.Hit(h.Player, player, flat(h.Offset) * 58 + Vector3.new(0, 24, 0), 0, 0.5, "was shoved off a ledge")
			Net.Get("Notify"):FireClient(player, "Shoved " .. h.Player.DisplayName, "hit")
		end
	end)
	Players.PlayerRemoving:Connect(function(p)
		lastShove[p] = nil
	end)
end

return Actions
