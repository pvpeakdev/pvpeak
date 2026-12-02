--!nocheck
-- Custom item bar that replaces Roblox's default backpack:
-- 3D item icons, uses left, keys 1-6 (or tap), and a pack button that shows what every item does.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local StarterGui = game:GetService("StarterGui")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local ItemDefs = require(Shared.ItemDefs)

local player = Players.LocalPlayer
local Hotbar = {}

local SLOTS = Config.MaxInventory
local SLOT_SIZE = 62
local KEYS = { Enum.KeyCode.One, Enum.KeyCode.Two, Enum.KeyCode.Three, Enum.KeyCode.Four, Enum.KeyCode.Five, Enum.KeyCode.Six, Enum.KeyCode.Seven, Enum.KeyCode.Eight, Enum.KeyCode.Nine }

local function new(className, props, children)
	local obj = Instance.new(className)
	for k, v in props do
		if k ~= "Parent" then
			obj[k] = v
		end
	end
	for _, c in children or {} do
		c.Parent = obj
	end
	if props.Parent then
		obj.Parent = props.Parent
	end
	return obj
end

local function kindColor(tool)
	local def = ItemDefs[tool:GetAttribute("ItemId")]
	return def and ItemDefs.KindColors[def.Kind] or Color3.new(1, 1, 1)
end

local function disableDefaultBackpack()
	for _ = 1, 20 do
		local ok = pcall(function()
			StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
		end)
		if ok then
			return
		end
		task.wait(0.25)
	end
end

local function buildIcon(viewport, tool)
	viewport:ClearAllChildren()
	local cam = Instance.new("Camera")
	cam.FieldOfView = 30
	cam.Parent = viewport
	viewport.CurrentCamera = cam
	local model = Instance.new("Model")
	for _, d in tool:GetDescendants() do
		if d:IsA("BasePart") then
			local c = d:Clone()
			c:ClearAllChildren()
			c.Anchored = true
			c.Parent = model
		end
	end
	model.Parent = viewport
	local cf, size = model:GetBoundingBox()
	local center = cf.Position
	local dist = size.Magnitude * 1.7 + 0.5
	cam.CFrame = CFrame.lookAt(center + Vector3.new(1, 0.7, 1).Unit * dist, center)
	return { Model = model, Center = center, Base = model:GetPivot() }
end

function Hotbar.Init()
	task.spawn(disableDefaultBackpack)

	local gui = new("ScreenGui", {
		Name = "PVPEAK_Hotbar",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		DisplayOrder = 2,
		Parent = player:WaitForChild("PlayerGui"),
	})

	local bar = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -94),
		Size = UDim2.fromOffset(SLOTS * (SLOT_SIZE + 8) + 64, SLOT_SIZE + 10),
		BackgroundTransparency = 1,
		Parent = gui,
	}, {
		new("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			Padding = UDim.new(0, 8),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	})

	------------------------------------------------------------ Pack button
	local bag = new("TextButton", {
		Name = "Pack",
		LayoutOrder = 0,
		Size = UDim2.fromOffset(52, 52),
		BackgroundColor3 = Color3.fromRGB(16, 17, 22),
		BackgroundTransparency = 0.2,
		AutoButtonColor = false,
		Text = "",
		Parent = bar,
	}, {
		new("UICorner", { CornerRadius = UDim.new(1, 0) }),
		new("UIStroke", { Thickness = 1.5, Color = Color3.fromRGB(255, 226, 160), Transparency = 0.55 }),
	})
	new("TextLabel", {
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0.7, 0),
		Font = Enum.Font.GothamBold,
		TextSize = 22,
		Text = "🎒",
		Parent = bag,
	})
	local bagCount = new("TextLabel", {
		BackgroundTransparency = 1,
		Position = UDim2.fromScale(0, 0.6),
		Size = UDim2.fromScale(1, 0.35),
		Font = Enum.Font.GothamBold,
		TextSize = 11,
		TextColor3 = Color3.fromRGB(255, 226, 160),
		Text = "0/" .. SLOTS,
		Parent = bag,
	})

	------------------------------------------------------------ Slots
	local slots = {}
	for i = 1, SLOTS do
		local frame = new("TextButton", {
			Name = "Slot" .. i,
			LayoutOrder = i,
			Size = UDim2.fromOffset(SLOT_SIZE, SLOT_SIZE),
			BackgroundColor3 = Color3.fromRGB(16, 17, 22),
			BackgroundTransparency = 0.25,
			AutoButtonColor = false,
			Text = "",
			Parent = bar,
		}, {
			new("UICorner", { CornerRadius = UDim.new(0, 14) }),
			new("UIGradient", {
				Rotation = 90,
				Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(160, 160, 175)),
			}),
		})
		local scale = new("UIScale", { Scale = 1, Parent = frame })
		local stroke = new("UIStroke", { Thickness = 1.5, Color = Color3.new(1, 1, 1), Transparency = 0.85, Parent = frame })
		local viewport = new("ViewportFrame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.47),
			Size = UDim2.new(1, -10, 1, -10),
			BackgroundTransparency = 1,
			Ambient = Color3.fromRGB(165, 165, 175),
			LightColor = Color3.fromRGB(255, 248, 236),
			LightDirection = Vector3.new(-1, -2, -1),
			Parent = frame,
		})
		local key = new("TextLabel", {
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset(7, 4),
			Size = UDim2.fromOffset(14, 14),
			Font = Enum.Font.GothamBold,
			TextSize = 12,
			TextColor3 = Color3.new(1, 1, 1),
			TextTransparency = 0.45,
			Text = tostring(i),
			Parent = frame,
		})
		local uses = new("TextLabel", {
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(1, 1),
			Position = UDim2.new(1, -6, 1, -4),
			Size = UDim2.fromOffset(30, 14),
			Font = Enum.Font.GothamBold,
			TextSize = 12,
			TextXAlignment = Enum.TextXAlignment.Right,
			TextStrokeTransparency = 0.6,
			Text = "",
			Parent = frame,
		})
		local accent = new("Frame", {
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.new(0.5, 0, 1, -2),
			Size = UDim2.new(0.5, 0, 0, 3),
			BorderSizePixel = 0,
			BackgroundTransparency = 1,
			Parent = frame,
		}, { new("UICorner", { CornerRadius = UDim.new(1, 0) }) })
		slots[i] = { Frame = frame, Scale = scale, Stroke = stroke, Viewport = viewport, Key = key, Uses = uses, Accent = accent, Tool = nil, Icon = nil, Equipped = false }
	end

	------------------------------------------------------------ Item name + tip
	local nameLabel = new("TextLabel", {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -(94 + SLOT_SIZE + 30)),
		Size = UDim2.fromOffset(500, 22),
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamBold,
		TextSize = 18,
		TextColor3 = Color3.new(1, 1, 1),
		TextStrokeTransparency = 0.7,
		Text = "",
		Parent = gui,
	})
	local tipLabel = new("TextLabel", {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -(94 + SLOT_SIZE + 12)),
		Size = UDim2.fromOffset(560, 16),
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamMedium,
		TextSize = 13,
		TextColor3 = Color3.fromRGB(230, 226, 218),
		TextStrokeTransparency = 0.8,
		Text = "",
		Parent = gui,
	})

	------------------------------------------------------------ Pack panel
	local panel = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -(94 + SLOT_SIZE + 60)),
		Size = UDim2.fromOffset(440, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = Color3.fromRGB(14, 15, 20),
		BackgroundTransparency = 0.12,
		Visible = false,
		Parent = gui,
	}, {
		new("UICorner", { CornerRadius = UDim.new(0, 14) }),
		new("UIStroke", { Thickness = 1, Color = Color3.fromRGB(255, 226, 160), Transparency = 0.7 }),
		new("UIPadding", { PaddingTop = UDim.new(0, 14), PaddingBottom = UDim.new(0, 14), PaddingLeft = UDim.new(0, 16), PaddingRight = UDim.new(0, 16) }),
		new("UIListLayout", { Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder }),
	})
	local function refreshPanel()
		for _, c in panel:GetChildren() do
			if c:IsA("Frame") or c:IsA("TextLabel") then
				c:Destroy()
			end
		end
		new("TextLabel", {
			LayoutOrder = 0,
			Size = UDim2.new(1, 0, 0, 22),
			BackgroundTransparency = 1,
			Font = Enum.Font.Merriweather,
			TextSize = 20,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextColor3 = Color3.fromRGB(255, 226, 160),
			Text = "YOUR PACK",
			Parent = panel,
		})
		local any = false
		for i, s in slots do
			local tool = s.Tool
			if tool then
				any = true
				local def = ItemDefs[tool:GetAttribute("ItemId")] or { Name = tool.Name, Tip = "" }
				local row = new("Frame", {
					LayoutOrder = i,
					Size = UDim2.new(1, 0, 0, 0),
					AutomaticSize = Enum.AutomaticSize.Y,
					BackgroundTransparency = 1,
					Parent = panel,
				}, { new("UIListLayout", { Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder }) })
				local u = tool:GetAttribute("Uses") or 0
				new("TextLabel", {
					LayoutOrder = 1,
					Size = UDim2.new(1, 0, 0, 18),
					BackgroundTransparency = 1,
					Font = Enum.Font.GothamBold,
					TextSize = 15,
					TextXAlignment = Enum.TextXAlignment.Left,
					TextColor3 = kindColor(tool),
					Text = string.format("[%d]  %s%s", i, def.Name, if u > 1 then "  x" .. u else ""),
					Parent = row,
				})
				new("TextLabel", {
					LayoutOrder = 2,
					Size = UDim2.new(1, 0, 0, 0),
					AutomaticSize = Enum.AutomaticSize.Y,
					BackgroundTransparency = 1,
					Font = Enum.Font.GothamMedium,
					TextSize = 13,
					TextWrapped = true,
					TextXAlignment = Enum.TextXAlignment.Left,
					TextColor3 = Color3.fromRGB(215, 212, 205),
					Text = def.Tip or "",
					Parent = row,
				})
			end
		end
		if not any then
			new("TextLabel", {
				LayoutOrder = 1,
				Size = UDim2.new(1, 0, 0, 34),
				BackgroundTransparency = 1,
				Font = Enum.Font.GothamMedium,
				TextSize = 14,
				TextWrapped = true,
				TextXAlignment = Enum.TextXAlignment.Left,
				TextColor3 = Color3.fromRGB(215, 212, 205),
				Text = "Empty. Look for glowing pillars of light: loot camps in the jungle, on ledges and inside caves.",
				Parent = panel,
			})
		end
	end
	bag.Activated:Connect(function()
		panel.Visible = not panel.Visible
		if panel.Visible then
			refreshPanel()
		end
	end)

	------------------------------------------------------------ Tool tracking
	local function humanoid()
		local char = player.Character
		return char and char:FindFirstChildOfClass("Humanoid")
	end

	local function toggle(i)
		local s = slots[i]
		local hum = humanoid()
		if not (s and s.Tool and hum and hum.Health > 0) then
			return
		end
		if s.Tool.Parent == player.Character then
			hum:UnequipTools()
		else
			hum:EquipTool(s.Tool)
		end
	end
	for i, s in slots do
		s.Frame.Activated:Connect(function()
			toggle(i)
		end)
	end
	UserInputService.InputBegan:Connect(function(input, processed)
		if processed then
			return
		end
		for i = 1, SLOTS do
			if input.KeyCode == KEYS[i] then
				toggle(i)
			end
		end
		if input.KeyCode == Enum.KeyCode.Tab then
			panel.Visible = not panel.Visible
			if panel.Visible then
				refreshPanel()
			end
		end
	end)

	local function currentTools()
		local list = {}
		local backpack = player:FindFirstChildOfClass("Backpack")
		for _, container in { backpack, player.Character } do
			if container then
				for _, t in container:GetChildren() do
					if t:IsA("Tool") then
						list[t] = true
					end
				end
			end
		end
		return list
	end

	local lastSignature = ""
	local equippedName = nil
	local function sync()
		local tools = currentTools()
		-- free slots whose tool is gone
		for _, s in slots do
			if s.Tool and not tools[s.Tool] then
				s.Tool = nil
			end
		end
		-- put new tools in the first free slot
		for t in tools do
			local placed = false
			for _, s in slots do
				if s.Tool == t then
					placed = true
					break
				end
			end
			if not placed then
				for _, s in slots do
					if not s.Tool then
						s.Tool = t
						break
					end
				end
			end
		end
		-- draw
		local count = 0
		local equipped = nil
		local signature = {}
		for i, s in slots do
			local t = s.Tool
			if t then
				count += 1
				if not s.Icon or s.Icon.Tool ~= t then
					s.Icon = buildIcon(s.Viewport, t)
					s.Icon.Tool = t
				end
				local color = kindColor(t)
				local u = t:GetAttribute("Uses") or 0
				s.Uses.Text = if u > 1 then "x" .. u else ""
				s.Uses.TextColor3 = color
				s.Accent.BackgroundColor3 = color
				s.Accent.BackgroundTransparency = 0.1
				s.Frame.BackgroundTransparency = 0.2
				s.Key.TextTransparency = 0.35
				local isEquipped = t.Parent == player.Character
				if isEquipped then
					equipped = t
				end
				if isEquipped ~= s.Equipped then
					s.Equipped = isEquipped
					TweenService:Create(s.Scale, TweenInfo.new(0.15, Enum.EasingStyle.Back), { Scale = if isEquipped then 1.12 else 1 }):Play()
				end
				s.Stroke.Color = if isEquipped then color else Color3.new(1, 1, 1)
				s.Stroke.Transparency = if isEquipped then 0 else 0.85
				s.Stroke.Thickness = if isEquipped then 2 else 1.5
				table.insert(signature, t.Name .. tostring(u))
			else
				if s.Icon then
					s.Viewport:ClearAllChildren()
					s.Icon = nil
				end
				s.Uses.Text = ""
				s.Accent.BackgroundTransparency = 1
				s.Frame.BackgroundTransparency = 0.55
				s.Key.TextTransparency = 0.7
				s.Stroke.Transparency = 0.9
				if s.Equipped then
					s.Equipped = false
					s.Scale.Scale = 1
				end
				table.insert(signature, "-")
			end
		end
		bagCount.Text = count .. "/" .. SLOTS
		if equipped then
			local def = ItemDefs[equipped:GetAttribute("ItemId")]
			nameLabel.Text = equipped.Name
			nameLabel.TextColor3 = kindColor(equipped)
			tipLabel.Text = def and def.Tip or ""
		else
			nameLabel.Text = ""
			tipLabel.Text = ""
		end
		local sig = table.concat(signature, "|")
		if sig ~= lastSignature then
			lastSignature = sig
			if panel.Visible then
				refreshPanel()
			end
		end
	end

	local acc = 0
	RunService.RenderStepped:Connect(function(dt)
		-- spin the icon of the item in your hand
		local t = os.clock()
		for _, s in slots do
			if s.Icon and s.Equipped then
				local c = s.Icon.Center
				s.Icon.Model:PivotTo(CFrame.new(c) * CFrame.Angles(0, t * 1.5, 0) * CFrame.new(-c) * s.Icon.Base)
			end
		end
		acc += dt
		if acc >= 0.12 then
			acc = 0
			sync()
		end
	end)
end

return Hotbar
