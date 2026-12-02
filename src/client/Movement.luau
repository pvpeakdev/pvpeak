--!nocheck
-- Climbing, stamina, sprinting, knockbacks and fall detection for the local player.
--
-- Controls
--   SPACE (near a wall)  grab the wall
--   while climbing:      SPACE = lunge up, A/D+SPACE = leap sideways, S+SPACE = kick off the wall
--   WASD                 climb around (wraps around corners); push up at the top to mantle
--   SHIFT                sprint / climb faster (burns more stamina)
--   C                    let go
--   F                    shove

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ContextActionService = game:GetService("ContextActionService")
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Net = require(Shared.Net)
local S = Config.Stamina

local player = Players.LocalPlayer

local Movement = {
	Stamina = S.Max,
	Climbing = false,
	WallNormal = nil,
	Sprinting = false,
	StunnedUntil = 0,
	Strain = 0, -- 0..1, how badly your grip is failing
	Events = Instance.new("BindableEvent"), -- fires (eventName, ...)
}

local HOLD = 1.25 -- distance from wall surface to the root part while climbing

local character, humanoid, root, controls
local attachment, alignPos, alignOri, climbTrack
local target
local surfaceMaterial
local lastDrain = 0
local lastLunge = 0
local lastRelease = 0
local lastShove = 0
local mantling = false
local jumpEnabled = true
local ignoreImpactUntil = 0
local prevVy = 0

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude
rayParams.IgnoreWater = true

local function refreshFilter()
	local list = {}
	for _, p in Players:GetPlayers() do
		if p.Character then
			table.insert(list, p.Character)
		end
	end
	for _, name in { "Pickups", "Effects" } do
		local f = workspace:FindFirstChild(name)
		if f then
			table.insert(list, f)
		end
	end
	rayParams.FilterDescendantsInstances = list
end

local function serverNow()
	return workspace:GetServerTimeNow()
end

local function emit(name, ...)
	Movement.Events:Fire(name, ...)
end

------------------------------------------------------------------ Stamina helpers

function Movement.GetMax()
	local inj = player:GetAttribute("Injury") or 0
	local hun = player:GetAttribute("Hunger") or 0
	local cold = player:GetAttribute("Cold") or 0
	return math.max(0, S.Max - inj - hun - cold)
end

function Movement.IsBoosted()
	return (player:GetAttribute("BoostUntil") or 0) > serverNow()
end

function Movement.Spend(amount)
	if Movement.IsBoosted() or amount <= 0 then
		return
	end
	Movement.Stamina = math.max(0, Movement.Stamina - amount)
	lastDrain = os.clock()
end

function Movement.IsFrozen()
	return ReplicatedStorage:GetAttribute("Phase") == "Countdown" or os.clock() < Movement.StunnedUntil
end

function Movement.InTagged(tag, position)
	for _, g in CollectionService:GetTagged(tag) do
		local r = g:GetAttribute("Radius") or 10
		if (g.Position - position).Magnitude < r then
			return true
		end
	end
	return false
end

function Movement.InGrease(position)
	return Movement.InTagged("Grease", position)
end

------------------------------------------------------------------ Climbing

local function wallish(res)
	return res and res.Normal.Y < 0.72 and res.Normal.Y > -0.75
end

local function axes(n)
	local look = -Vector3.new(n.X, 0, n.Z)
	if look.Magnitude < 0.05 then
		look = root.CFrame.LookVector
		look = Vector3.new(look.X, 0, look.Z)
	end
	look = look.Unit
	local right = look:Cross(Vector3.yAxis).Unit
	local up = right:Cross(-n).Unit
	return look, right, up
end

local function findWall()
	if not root then
		return nil
	end
	refreshFilter()
	local dirs = {}
	local look = root.CFrame.LookVector
	table.insert(dirs, Vector3.new(look.X, 0, look.Z))
	if humanoid.MoveDirection.Magnitude > 0.1 then
		table.insert(dirs, humanoid.MoveDirection)
	end
	local cam = workspace.CurrentCamera
	if cam then
		local cl = cam.CFrame.LookVector
		table.insert(dirs, Vector3.new(cl.X, 0, cl.Z))
	end
	for _, d in dirs do
		if d.Magnitude > 0.1 then
			d = d.Unit
			for _, h in { 0, 1.6, -1.2 } do
				local res = workspace:Raycast(root.Position + Vector3.new(0, h, 0), d * 3.8, rayParams)
				if wallish(res) then
					return res
				end
			end
		end
	end
	return nil
end

local function playClimbAnim()
	if climbTrack then
		climbTrack:Play(0.15)
		return
	end
	local animate = character and character:FindFirstChild("Animate")
	local holder = animate and animate:FindFirstChild("climb")
	local anim = holder and holder:FindFirstChildOfClass("Animation")
	local animator = humanoid and humanoid:FindFirstChildOfClass("Animator")
	if anim and animator then
		climbTrack = animator:LoadAnimation(anim)
		climbTrack.Priority = Enum.AnimationPriority.Action
		climbTrack.Looped = true
		climbTrack:Play(0.15)
	end
end

local function startClimb(res)
	if Movement.Climbing or mantling or Movement.Stamina < 3 or Movement.IsFrozen() then
		return
	end
	Movement.Climbing = true
	Movement.WallNormal = res.Normal
	surfaceMaterial = res.Material
	target = res.Position + res.Normal * HOLD
	humanoid.AutoRotate = false
	humanoid:ChangeState(Enum.HumanoidStateType.Physics)
	root.AssemblyLinearVelocity = Vector3.zero
	alignPos.Position = target
	alignPos.Enabled = true
	local look = axes(res.Normal)
	alignOri.CFrame = CFrame.lookAt(Vector3.zero, look)
	alignOri.Enabled = true
	playClimbAnim()
	emit("Grab")
end

function Movement.Release(push)
	if not Movement.Climbing then
		return
	end
	Movement.Climbing = false
	Movement.Strain = 0
	lastRelease = os.clock()
	alignPos.Enabled = false
	alignOri.Enabled = false
	alignPos.Responsiveness = 35
	if climbTrack then
		climbTrack:Stop(0.2)
	end
	if humanoid and humanoid.Health > 0 then
		humanoid.AutoRotate = true
		humanoid:ChangeState(Enum.HumanoidStateType.Freefall)
		if push and push ~= 0 and Movement.WallNormal then
			root.AssemblyLinearVelocity = Movement.WallNormal * push
		end
	end
end

local function tryMantle()
	local n = Movement.WallNormal
	local look = axes(n)
	-- nothing above us?
	if workspace:Raycast(root.Position, Vector3.new(0, 5.5, 0), rayParams) then
		return false
	end
	local high = root.Position + Vector3.new(0, 5.5, 0)
	-- the wall must have ended at this height
	if wallish(workspace:Raycast(high, look * 3.2, rayParams)) then
		return false
	end
	local res = workspace:Raycast(high + look * 2.6, Vector3.new(0, -7.5, 0), rayParams)
	if not (res and res.Normal.Y > 0.6) then
		return false
	end
	local dest = res.Position + Vector3.new(0, 3.1, 0)
	Movement.Release(0)
	mantling = true
	emit("Mantle")
	root.Anchored = true
	local tween = TweenService:Create(root, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		CFrame = CFrame.lookAt(dest, dest + look),
	})
	tween:Play()
	tween.Completed:Wait()
	if root and root.Parent then
		root.Anchored = false
		root.AssemblyLinearVelocity = Vector3.zero
	end
	if humanoid and humanoid.Health > 0 then
		humanoid:ChangeState(Enum.HumanoidStateType.Running)
	end
	mantling = false
	ignoreImpactUntil = os.clock() + 0.3
	return true
end

local function lunge()
	if os.clock() - lastLunge < 0.45 or mantling then
		return
	end
	if not Movement.IsBoosted() and Movement.Stamina < S.LungeCost * 0.5 then
		emit("Tired")
		return
	end
	lastLunge = os.clock()
	local mv = controls and controls:GetMoveVector() or Vector3.zero
	local n = Movement.WallNormal
	local look, right, up = axes(n)

	-- S + SPACE: kick off the wall
	if mv.Z > 0.5 then
		Movement.Spend(S.LungeCost * 0.8)
		Movement.Release(0)
		ignoreImpactUntil = os.clock() + 0.25
		root.AssemblyLinearVelocity = Vector3.new(n.X, 0, n.Z).Unit * 34 + Vector3.new(0, 36, 0)
		emit("WallJump")
		return
	end

	local sideways = math.abs(mv.X) > 0.5
	local sideDir = if sideways then right * math.sign(mv.X) else Vector3.zero
	Movement.Spend(S.LungeCost)
	local step = if sideways then sideDir * 6.5 + up * 1.5 else up * 6.5
	local desired = target + step
	local res = workspace:Raycast(desired + n * 2, -n * 5, rayParams)
	if wallish(res) then
		target = res.Position + res.Normal * HOLD
		Movement.WallNormal = res.Normal
		alignPos.Responsiveness = 120
		alignPos.MaxVelocity = 80
		task.delay(0.3, function()
			if alignPos then
				alignPos.Responsiveness = 35
				alignPos.MaxVelocity = 40
			end
		end)
		emit("Lunge")
	elseif sideways then
		-- nothing to catch: leap off sideways
		Movement.Release(0)
		ignoreImpactUntil = os.clock() + 0.2
		root.AssemblyLinearVelocity = sideDir * 30 + Vector3.new(0, 28, 0) + n * 6
		emit("WallJump")
	else
		-- leap over the top
		task.spawn(function()
			if not tryMantle() then
				Movement.Release(0)
				ignoreImpactUntil = os.clock() + 0.2
				root.AssemblyLinearVelocity = Vector3.new(0, 52, 0) + look * 12
			end
		end)
	end
end

local function climbStep(dt)
	if mantling then
		return
	end
	local n = Movement.WallNormal
	local look, right, up = axes(n)
	local mv = controls and controls:GetMoveVector() or Vector3.zero
	local input = Vector2.new(mv.X, -mv.Z)
	if input.Magnitude > 1 then
		input = input.Unit
	end
	local moving = input.Magnitude > 0.1

	local mult = 1
	if surfaceMaterial == Enum.Material.Ice or surfaceMaterial == Enum.Material.Glacier then
		mult *= S.IceMultiplier
	end
	local greased = Movement.InGrease(root.Position)
	if greased then
		mult *= S.GreaseMultiplier
	end
	if Movement.InTagged("Frost", root.Position) then
		mult *= S.IceMultiplier * 1.4
	end
	local fast = Movement.Sprinting and moving
	Movement.Spend((if moving then S.ClimbMoveDrain else S.ClimbIdleDrain) * mult * (if fast then 1.8 else 1) * dt)
	Movement.Strain = math.clamp(1 - Movement.Stamina / 25, 0, 1)
	if Movement.Stamina <= 0 then
		Movement.Release(5)
		emit("OutOfStamina")
		return
	end

	local speed = S.ClimbSpeed * (0.55 + 0.45 * math.clamp(Movement.Stamina / 40, 0, 1)) * (if fast then 1.6 else 1)
	local delta = (right * input.X + up * input.Y) * speed * dt
	if greased then
		delta -= Vector3.yAxis * 3 * dt
	end
	local desired = target + delta
	local side = if math.abs(input.X) > 0.3 then right * math.sign(input.X) else nil
	-- inside corner: a wall right next to us in the direction we're moving
	local inner = if side then workspace:Raycast(target, side * 1.9, rayParams) else nil
	local res = if wallish(inner) then inner else workspace:Raycast(desired + n * 2, -n * 5, rayParams)
	if not wallish(res) and side then
		-- outside corner: reach around the edge
		res = workspace:Raycast(target + side * 2.2 - n * 2.4, -side * 3.2, rayParams)
	end
	if wallish(res) then
		local blend = if res.Normal:Dot(n) < 0.6 then 0.5 else math.clamp(dt * 10, 0, 1)
		Movement.WallNormal = n:Lerp(res.Normal, blend).Unit
		target = res.Position + res.Normal * HOLD
		surfaceMaterial = res.Material
	elseif input.Y > 0.3 then
		task.spawn(tryMantle)
		return
	end

	if input.Y < -0.3 then
		local down = workspace:Raycast(root.Position, Vector3.new(0, -3.4, 0), rayParams)
		if down and down.Normal.Y > 0.7 then
			Movement.Release(0)
			return
		end
	end

	if (root.Position - target).Magnitude > 7 then
		Movement.Release(0)
		return
	end

	alignPos.Position = target
	alignOri.CFrame = CFrame.lookAt(Vector3.zero, look)
	if climbTrack then
		climbTrack:AdjustSpeed(if moving then 1 else 0)
	end
end

------------------------------------------------------------------ External effects

function Movement.Knockback(velocity, stun, keepGrip)
	if not root or not humanoid or humanoid.Health <= 0 then
		return
	end
	emit("Hit", velocity)
	if keepGrip and Movement.Climbing then
		Movement.Spend(12)
		return
	end
	Movement.Release(0)
	ignoreImpactUntil = os.clock() + 0.15
	root.AssemblyLinearVelocity = velocity
	if stun and stun > 0 then
		humanoid.PlatformStand = true
		task.delay(stun, function()
			if humanoid and humanoid.Parent then
				humanoid.PlatformStand = false
				humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
			end
		end)
	end
end

function Movement.Launch(velocity)
	if not root or not humanoid or humanoid.Health <= 0 then
		return
	end
	Movement.Release(0)
	ignoreImpactUntil = os.clock() + 0.35
	if humanoid:GetState() ~= Enum.HumanoidStateType.Freefall then
		humanoid:ChangeState(Enum.HumanoidStateType.Freefall)
	end
	root.AssemblyLinearVelocity = velocity
	emit("Launch")
end

function Movement.Stun(seconds)
	Movement.Release(0)
	Movement.StunnedUntil = os.clock() + seconds
	emit("Stunned", seconds)
end

function Movement.Gust(direction, strength)
	emit("Gust")
	if Movement.Climbing then
		Movement.Spend(25)
		if Movement.Stamina <= 0 then
			Movement.Release(4)
			root.AssemblyLinearVelocity += direction * strength
		end
	elseif root then
		root.AssemblyLinearVelocity += direction * strength + Vector3.new(0, 10, 0)
	end
end

------------------------------------------------------------------ Character setup

local function onCharacter(char)
	character = char
	humanoid = char:WaitForChild("Humanoid")
	root = char:WaitForChild("HumanoidRootPart")
	Movement.Climbing = false
	Movement.Stamina = S.Max
	mantling = false
	climbTrack = nil
	humanoid.MaxSlopeAngle = 50

	attachment = Instance.new("Attachment")
	attachment.Name = "ClimbAttachment"
	attachment.Parent = root
	alignPos = Instance.new("AlignPosition")
	alignPos.Mode = Enum.PositionAlignmentMode.OneAttachment
	alignPos.Attachment0 = attachment
	alignPos.MaxForce = 1e6
	alignPos.MaxVelocity = 40
	alignPos.Responsiveness = 35
	alignPos.Enabled = false
	alignPos.Parent = root
	alignOri = Instance.new("AlignOrientation")
	alignOri.Mode = Enum.OrientationAlignmentMode.OneAttachment
	alignOri.Attachment0 = attachment
	alignOri.MaxTorque = 1e6
	alignOri.Responsiveness = 30
	alignOri.Enabled = false
	alignOri.Parent = root

	humanoid.StateChanged:Connect(function(_, new)
		if new == Enum.HumanoidStateType.Jumping and not Movement.Climbing then
			Movement.Spend(S.JumpCost)
		end
	end)
	humanoid.Died:Connect(function()
		Movement.Release(0)
	end)
end

------------------------------------------------------------------ Input

local function onJumpRequest()
	if not humanoid or humanoid.Health <= 0 or Movement.IsFrozen() then
		return
	end
	if Movement.Climbing then
		lunge()
		return
	end
	if mantling or os.clock() - lastRelease < 0.35 then
		return
	end
	local res = findWall()
	if res then
		startClimb(res)
	end
end

local function bindActions()
	ContextActionService:BindAction("PVPEAK_LetGo", function(_, state)
		if state == Enum.UserInputState.Begin and Movement.Climbing then
			Movement.Release(6)
		end
		return Enum.ContextActionResult.Pass
	end, true, Enum.KeyCode.C, Enum.KeyCode.ButtonB)
	ContextActionService:SetTitle("PVPEAK_LetGo", "Let go")
	ContextActionService:SetPosition("PVPEAK_LetGo", UDim2.new(1, -170, 1, -150))

	ContextActionService:BindAction("PVPEAK_Sprint", function(_, state)
		if state == Enum.UserInputState.Begin then
			Movement.Sprinting = true
		elseif state == Enum.UserInputState.End or state == Enum.UserInputState.Cancel then
			Movement.Sprinting = false
		end
		return Enum.ContextActionResult.Pass
	end, true, Enum.KeyCode.LeftShift, Enum.KeyCode.ButtonL3)
	ContextActionService:SetTitle("PVPEAK_Sprint", "Sprint")
	ContextActionService:SetPosition("PVPEAK_Sprint", UDim2.new(1, -240, 1, -90))

	ContextActionService:BindAction("PVPEAK_Shove", function(_, state)
		if state ~= Enum.UserInputState.Begin then
			return Enum.ContextActionResult.Pass
		end
		if os.clock() - lastShove < S.ShoveCooldown or Movement.IsFrozen() then
			return Enum.ContextActionResult.Pass
		end
		if not Movement.IsBoosted() and Movement.Stamina < S.ShoveCost then
			emit("Tired")
			return Enum.ContextActionResult.Pass
		end
		lastShove = os.clock()
		Movement.Spend(S.ShoveCost)
		Net.Get("Shove"):FireServer()
		emit("Shove")
		return Enum.ContextActionResult.Pass
	end, true, Enum.KeyCode.F, Enum.KeyCode.ButtonX)
	ContextActionService:SetTitle("PVPEAK_Shove", "Shove")
	ContextActionService:SetPosition("PVPEAK_Shove", UDim2.new(1, -240, 1, -160))
end

------------------------------------------------------------------ Main loop

local function step(dt)
	if not (humanoid and root and humanoid.Health > 0) then
		return
	end
	local max = Movement.GetMax()
	local frozen = Movement.IsFrozen()

	if Movement.Climbing then
		if frozen then
			Movement.Release(0)
		else
			climbStep(dt)
		end
	end

	local grounded = humanoid.FloorMaterial ~= Enum.Material.Air
	local moving = humanoid.MoveDirection.Magnitude > 0.1

	-- walking speed
	local injury = player:GetAttribute("Injury") or 0
	local speed = S.WalkSpeed * (1 - injury / 260)
	if Movement.Sprinting and moving and grounded and not Movement.Climbing and (Movement.Stamina > 1 or Movement.IsBoosted()) then
		speed = S.SprintSpeed * (1 - injury / 260)
		Movement.Spend(S.SprintDrain * dt)
	end
	if frozen then
		speed = 0
	end
	humanoid.WalkSpeed = speed

	-- jumping needs stamina
	local canJump = not frozen and (Movement.Stamina >= S.JumpCost or Movement.IsBoosted())
	if canJump ~= jumpEnabled then
		jumpEnabled = canJump
		humanoid:SetStateEnabled(Enum.HumanoidStateType.Jumping, canJump)
	end

	-- grease on the ground: you may slip
	if grounded and moving and not Movement.Climbing and Movement.InGrease(root.Position) and math.random() < dt * 1.2 then
		Movement.Knockback(humanoid.MoveDirection * 30 + Vector3.new(0, 10, 0), 0.9)
	end

	-- regen
	if not Movement.Climbing and grounded and os.clock() - lastDrain > S.RegenDelay then
		Movement.Stamina += S.RegenPerSec * dt
	end
	if Movement.IsBoosted() then
		Movement.Stamina = max
	end
	Movement.Stamina = math.clamp(Movement.Stamina, 0, max)

	-- fall impact detection (works even while tumbling)
	local vy = root.AssemblyLinearVelocity.Y
	if not Movement.Climbing and not mantling and os.clock() > ignoreImpactUntil then
		if prevVy < -Config.Stats.FallSafeSpeed and vy > prevVy * 0.35 and root.Position.Y > Config.Map.WaterLevel + 2.5 then
			Net.Get("FallDamage"):FireServer(-prevVy)
			emit("Impact", -prevVy)
		end
	end
	prevVy = if Movement.Climbing then 0 else vy
end

function Movement.Init()
	local playerModule = require(player:WaitForChild("PlayerScripts"):WaitForChild("PlayerModule"))
	controls = playerModule:GetControls()
	if player.Character then
		task.spawn(onCharacter, player.Character)
	end
	player.CharacterAdded:Connect(onCharacter)
	UserInputService.JumpRequest:Connect(onJumpRequest)
	bindActions()
	RunService.Heartbeat:Connect(step)
	Net.Get("Knockback").OnClientEvent:Connect(Movement.Knockback)
	Net.Get("Stun").OnClientEvent:Connect(Movement.Stun)
	Net.Get("Gust").OnClientEvent:Connect(Movement.Gust)
	Net.Get("Launch").OnClientEvent:Connect(Movement.Launch)
end

return Movement
