--!nocheck
-- All on-screen UI, built in code: stamina bar, altitude race track, round status,
-- zone titles, notifications, results and the knockout screen.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local StarterGui = game:GetService("StarterGui")
local HttpService = game:GetService("HttpService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Zones = require(Shared.Zones)
local Net = require(Shared.Net)

local player = Players.LocalPlayer
local HUD = {}

local FONT = Enum.Font.GothamBold
local FONT_LIGHT = Enum.Font.GothamMedium
local FONT_TITLE = Enum.Font.Merriweather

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

local function corner(r)
	return new("UICorner", { CornerRadius = UDim.new(0, r) })
end

local function stroke(t, color)
	return new("UIStroke", { Thickness = t or 1, Color = color or Color3.new(1, 1, 1), Transparency = 0.82 })
end

local function label(props)
	local base = {
		BackgroundTransparency = 1,
		Font = FONT,
		TextColor3 = Color3.fromRGB(245, 240, 232),
		TextStrokeTransparency = 0.75,
		TextStrokeColor3 = Color3.new(0, 0, 0),
	}
	for k, v in props do
		base[k] = v
	end
	return new("TextLabel", base)
end

local function fmtTime(seconds)
	seconds = math.max(0, math.floor(seconds))
	return string.format("%d:%02d", seconds // 60, seconds % 60)
end

local function ordinal(n)
	if n == 1 then
		return "1st"
	elseif n == 2 then
		return "2nd"
	elseif n == 3 then
		return "3rd"
	end
	return tostring(n) .. "th"
end

function HUD.Init(Movement, Atmosphere, BodyCam)
	pcall(function()
		StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Health, false)
	end)

	local gui = new("ScreenGui", {
		Name = "PVPEAK_HUD",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		Parent = player:WaitForChild("PlayerGui"),
	})

	---------------------------------------------------------------- Vignette (edge gradients)
	local vignette = new("Frame", { Name = "Vignette", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Parent = gui })
	local vigFrames = {}
	for i, rot in { 0, 90, 180, 270 } do
		local horizontal = rot == 0 or rot == 180
		local f = new("Frame", {
			BackgroundColor3 = Color3.new(0, 0, 0),
			BorderSizePixel = 0,
			Size = if horizontal then UDim2.fromScale(1, 0.28) else UDim2.fromScale(0.2, 1),
			Position = if rot == 0 then UDim2.fromScale(0, 0) elseif rot == 180 then UDim2.fromScale(0, 0.72) elseif rot == 90 then UDim2.fromScale(0.8, 0) else UDim2.fromScale(0, 0),
			Parent = vignette,
		})
		local gradRot = if rot == 0 then 90 elseif rot == 180 then 270 elseif rot == 90 then 180 else 0
		new("UIGradient", {
			Rotation = gradRot,
			Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.45), NumberSequenceKeypoint.new(1, 1) }),
			Parent = f,
		})
		vigFrames[i] = f
	end
	local function vignetteColor(color, t)
		for _, f in vigFrames do
			f.BackgroundColor3 = color
			f.BackgroundTransparency = t
		end
	end

	---------------------------------------------------------------- Stamina bar
	local barHolder = new("Frame", {
		Name = "Stamina",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -38),
		Size = UDim2.fromOffset(440, 46),
		BackgroundTransparency = 1,
		Parent = gui,
	})
	local bar = new("Frame", {
		Size = UDim2.new(1, 0, 0, 18),
		BackgroundColor3 = Color3.fromRGB(14, 14, 18),
		BackgroundTransparency = 0.35,
		ClipsDescendants = true,
		Parent = barHolder,
	}, { corner(9) })
	local barStroke = stroke(1.5)
	barStroke.Parent = bar
	local fill = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(132, 224, 120), BorderSizePixel = 0, Parent = bar }, { corner(9) })
	new("UIGradient", {
		Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(200, 200, 200)),
		Rotation = 90,
		Parent = fill,
	})
	local segments = {}
	for _, def in {
		{ "Cold", Color3.fromRGB(110, 170, 245) },
		{ "Hunger", Color3.fromRGB(236, 172, 64) },
		{ "Injury", Color3.fromRGB(214, 70, 62) },
	} do
		segments[def[1]] = new("Frame", {
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.fromScale(1, 0),
			Size = UDim2.fromScale(0, 1),
			BackgroundColor3 = def[2],
			BorderSizePixel = 0,
			Parent = bar,
		})
	end
	local statText = label({
		Position = UDim2.fromOffset(0, 22),
		Size = UDim2.new(1, 0, 0, 16),
		Font = FONT_LIGHT,
		TextSize = 13,
		TextTransparency = 0.25,
		Text = "",
		Parent = barHolder,
	})
	local boostText = label({
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 0, -4),
		Size = UDim2.fromOffset(200, 18),
		TextSize = 14,
		TextColor3 = Color3.fromRGB(255, 220, 110),
		Text = "",
		Parent = barHolder,
	})

	---------------------------------------------------------------- Altitude track
	local track = new("Frame", {
		Name = "Altitude",
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 34, 0.5, 0),
		Size = UDim2.fromOffset(8, 380),
		BackgroundColor3 = Color3.fromRGB(20, 20, 24),
		BackgroundTransparency = 0.4,
		Parent = gui,
	}, { corner(4) })
	label({
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 0, -8),
		Size = UDim2.fromOffset(80, 16),
		TextSize = 12,
		Text = "PEAK",
		TextColor3 = Color3.fromRGB(255, 226, 150),
		Parent = track,
	})
	local function altFraction(y)
		local base = ReplicatedStorage:GetAttribute("BaseY") or Config.Map.BaseY
		local peak = ReplicatedStorage:GetAttribute("PeakY") or Config.Map.PeakY
		return math.clamp((y - base) / math.max(1, peak - base), 0, 1)
	end
	for i, zone in Zones.List do
		local nextZone = Zones.List[i + 1]
		local y0 = altFraction(math.max(zone.MinY, Config.Map.BaseY))
		local y1 = if nextZone then altFraction(nextZone.MinY) else 1
		new("Frame", {
			AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.fromScale(0, 1 - y0),
			Size = UDim2.fromScale(1, y1 - y0),
			BackgroundColor3 = zone.Color,
			BackgroundTransparency = 0.35,
			BorderSizePixel = 0,
			Parent = track,
		})
	end
	local markers = {}
	local function marker(p)
		local me = p == player
		local m = new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Size = if me then UDim2.fromOffset(14, 14) else UDim2.fromOffset(9, 9),
			BackgroundColor3 = if me then Color3.new(1, 1, 1) else Color3.fromRGB(255, 150, 120),
			ZIndex = if me then 3 else 2,
			Parent = track,
		}, { corner(7) })
		label({
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(1, 6, 0.5, 0),
			Size = UDim2.fromOffset(140, 14),
			TextXAlignment = Enum.TextXAlignment.Left,
			TextSize = if me then 13 else 11,
			Font = if me then FONT else FONT_LIGHT,
			TextTransparency = if me then 0 else 0.25,
			Text = if me then "YOU" else p.DisplayName,
			Name = "NameLabel",
			Parent = m,
		})
		markers[p] = m
		return m
	end
	Players.PlayerRemoving:Connect(function(p)
		if markers[p] then
			markers[p]:Destroy()
			markers[p] = nil
		end
	end)

	---------------------------------------------------------------- Top status
	local status = label({
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 14),
		Size = UDim2.fromOffset(420, 26),
		TextSize = 22,
		Text = "",
		Parent = gui,
	})
	local subStatus = label({
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 40),
		Size = UDim2.fromOffset(420, 18),
		TextSize = 13,
		Font = FONT_LIGHT,
		TextTransparency = 0.2,
		Text = "",
		Parent = gui,
	})

	---------------------------------------------------------------- Zone title
	local zoneTitle = label({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.28),
		Size = UDim2.fromOffset(900, 64),
		Font = FONT_TITLE,
		TextSize = 54,
		TextTransparency = 1,
		TextStrokeTransparency = 1,
		Text = "",
		Parent = gui,
	})
	local zoneSub = label({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.28, 46),
		Size = UDim2.fromOffset(700, 24),
		Font = FONT_LIGHT,
		TextSize = 18,
		TextTransparency = 1,
		TextStrokeTransparency = 1,
		Text = "",
		Parent = gui,
	})
	local zoneLine = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.28, 30),
		Size = UDim2.fromOffset(0, 1),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
		Parent = gui,
	})
	local lastZone
	local function showZone(zone)
		if zone == lastZone then
			return
		end
		local first = lastZone == nil
		lastZone = zone
		if first then
			return
		end
		zoneTitle.Text = zone.Name
		zoneSub.Text = zone.Subtitle
		zoneTitle.TextColor3 = zone.Color:Lerp(Color3.new(1, 1, 1), 0.6)
		local inInfo = TweenInfo.new(1.2, Enum.EasingStyle.Sine)
		TweenService:Create(zoneTitle, inInfo, { TextTransparency = 0, TextStrokeTransparency = 0.8 }):Play()
		TweenService:Create(zoneSub, inInfo, { TextTransparency = 0.15, TextStrokeTransparency = 0.85 }):Play()
		zoneLine.Size = UDim2.fromOffset(0, 1)
		zoneLine.BackgroundTransparency = 0.3
		TweenService:Create(zoneLine, TweenInfo.new(1.6, Enum.EasingStyle.Quint), { Size = UDim2.fromOffset(360, 1) }):Play()
		task.delay(4, function()
			if lastZone ~= zone then
				return
			end
			local outInfo = TweenInfo.new(1.6, Enum.EasingStyle.Sine)
			TweenService:Create(zoneTitle, outInfo, { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
			TweenService:Create(zoneSub, outInfo, { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
			TweenService:Create(zoneLine, outInfo, { BackgroundTransparency = 1 }):Play()
		end)
	end
	Atmosphere.Changed.Event:Connect(showZone)

	---------------------------------------------------------------- Notifications
	local feed = new("Frame", {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -20, 0, 70),
		Size = UDim2.fromOffset(360, 300),
		BackgroundTransparency = 1,
		Parent = gui,
	}, {
		new("UIListLayout", { HorizontalAlignment = Enum.HorizontalAlignment.Right, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }),
	})
	local feedOrder = 0
	local KIND_COLORS = {
		info = Color3.fromRGB(235, 235, 235),
		warn = Color3.fromRGB(255, 190, 110),
		hit = Color3.fromRGB(255, 140, 120),
		ko = Color3.fromRGB(255, 110, 100),
		camp = Color3.fromRGB(255, 200, 130),
		finish = Color3.fromRGB(255, 226, 140),
		boost = Color3.fromRGB(120, 240, 220),
	}
	local function pushFeed(text, kind)
		feedOrder += 1
		local item = new("Frame", {
			Size = UDim2.fromOffset(0, 28),
			AutomaticSize = Enum.AutomaticSize.X,
			BackgroundColor3 = Color3.fromRGB(12, 12, 16),
			BackgroundTransparency = 0.4,
			LayoutOrder = -feedOrder,
			Parent = feed,
		}, {
			corner(6),
			new("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10) }),
		})
		label({
			Size = UDim2.fromScale(0, 1),
			AutomaticSize = Enum.AutomaticSize.X,
			TextSize = 14,
			Font = FONT_LIGHT,
			TextColor3 = KIND_COLORS[kind] or KIND_COLORS.info,
			Text = text,
			Parent = item,
		})
		task.delay(5, function()
			TweenService:Create(item, TweenInfo.new(0.6), { BackgroundTransparency = 1 }):Play()
			local l = item:FindFirstChildOfClass("TextLabel")
			if l then
				TweenService:Create(l, TweenInfo.new(0.6), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
			end
			task.wait(0.7)
			item:Destroy()
		end)
		local children = {}
		for _, c in feed:GetChildren() do
			if c:IsA("Frame") then
				table.insert(children, c)
			end
		end
		if #children > 7 then
			table.sort(children, function(a, b)
				return a.LayoutOrder > b.LayoutOrder
			end)
			children[1]:Destroy()
		end
	end

	---------------------------------------------------------------- Big center text (countdown, CLIMB!)
	local bigText = label({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.42),
		Size = UDim2.fromOffset(600, 120),
		Font = FONT_TITLE,
		TextSize = 96,
		TextTransparency = 1,
		TextStrokeTransparency = 1,
		Text = "",
		Parent = gui,
	})
	local function popBig(text, color)
		bigText.Text = text
		bigText.TextColor3 = color or Color3.new(1, 1, 1)
		bigText.TextTransparency = 0
		bigText.TextStrokeTransparency = 0.6
		bigText.Size = UDim2.fromOffset(700, 140)
		TweenService:Create(bigText, TweenInfo.new(0.25, Enum.EasingStyle.Back), { Size = UDim2.fromOffset(600, 120) }):Play()
		task.delay(0.8, function()
			if bigText.Text == text then
				TweenService:Create(bigText, TweenInfo.new(0.5), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
			end
		end)
	end

	---------------------------------------------------------------- Knockout overlay
	local ko = new("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 1,
		Visible = false,
		ZIndex = 10,
		Parent = gui,
	})
	local koTitle = label({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.45),
		Size = UDim2.fromOffset(800, 60),
		Font = FONT_TITLE,
		TextSize = 48,
		Text = "YOU COLLAPSED",
		ZIndex = 11,
		Parent = ko,
	})
	local koSub = label({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.45, 44),
		Size = UDim2.fromOffset(800, 24),
		Font = FONT_LIGHT,
		TextSize = 18,
		TextTransparency = 0.2,
		Text = "",
		ZIndex = 11,
		Parent = ko,
	})
	local function showKO(reason)
		ko.Visible = true
		ko.BackgroundTransparency = 1
		koSub.Text = "You " .. tostring(reason) .. ". Back to your last campfire..."
		TweenService:Create(ko, TweenInfo.new(1.2), { BackgroundTransparency = 0.35 }):Play()
	end
	player.CharacterAdded:Connect(function()
		if ko.Visible then
			TweenService:Create(ko, TweenInfo.new(0.8), { BackgroundTransparency = 1 }):Play()
			task.delay(0.8, function()
				ko.Visible = false
			end)
		end
	end)

	---------------------------------------------------------------- Results panel
	local results = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(420, 360),
		BackgroundColor3 = Color3.fromRGB(12, 12, 16),
		BackgroundTransparency = 0.2,
		Visible = false,
		ZIndex = 5,
		Parent = gui,
	}, { corner(12), stroke(1) })
	label({
		Position = UDim2.fromOffset(0, 16),
		Size = UDim2.new(1, 0, 0, 40),
		Font = FONT_TITLE,
		TextSize = 34,
		Text = "SUMMIT RESULTS",
		TextColor3 = Color3.fromRGB(255, 226, 160),
		ZIndex = 6,
		Parent = results,
	})
	local resultList = new("Frame", {
		Position = UDim2.fromOffset(24, 70),
		Size = UDim2.new(1, -48, 1, -90),
		BackgroundTransparency = 1,
		ZIndex = 6,
		Parent = results,
	}, { new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }) })
	local function showResults()
		for _, c in resultList:GetChildren() do
			if c:IsA("TextLabel") then
				c:Destroy()
			end
		end
		local raw = ReplicatedStorage:GetAttribute("Results")
		local ok, list = pcall(function()
			return HttpService:JSONDecode(raw)
		end)
		if not ok or type(list) ~= "table" then
			list = {}
		end
		for i, entry in list do
			if i > 10 then
				break
			end
			local place = if entry.p > 0 then ordinal(entry.p) else "--"
			label({
				Size = UDim2.new(1, 0, 0, 24),
				TextXAlignment = Enum.TextXAlignment.Left,
				TextSize = 18,
				Font = if entry.p > 0 then FONT else FONT_LIGHT,
				TextColor3 = if entry.p == 1 then Color3.fromRGB(255, 220, 120) else Color3.fromRGB(235, 232, 226),
				Text = string.format("%s   %s   %dm", place, tostring(entry.n), math.floor(tonumber(entry.h) or 0)),
				LayoutOrder = i,
				ZIndex = 6,
				Parent = resultList,
			})
		end
		if #list == 0 then
			label({ Size = UDim2.new(1, 0, 0, 24), TextSize = 16, Text = "Nobody made it this time.", ZIndex = 6, Parent = resultList })
		end
		results.Visible = true
	end

	---------------------------------------------------------------- Crosshair + hit marker
	local cross = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(6, 6),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 0.15,
		Visible = false,
		Parent = gui,
	}, { corner(3), new("UIStroke", { Thickness = 1, Color = Color3.new(0, 0, 0), Transparency = 0.5 }) })
	local hitMarker = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(26, 26),
		BackgroundTransparency = 1,
		Visible = false,
		Parent = gui,
	})
	for _, rot in { 45, -45 } do
		new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(26, 3),
			Rotation = rot,
			BackgroundColor3 = Color3.fromRGB(255, 120, 100),
			BorderSizePixel = 0,
			Parent = hitMarker,
		})
	end
	local function showHitMarker()
		hitMarker.Visible = true
		hitMarker.Size = UDim2.fromOffset(34, 34)
		TweenService:Create(hitMarker, TweenInfo.new(0.15), { Size = UDim2.fromOffset(22, 22) }):Play()
		task.delay(0.3, function()
			hitMarker.Visible = false
		end)
	end

	---------------------------------------------------------------- Controls hint
	local hint = label({
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 20, 1, -14),
		Size = UDim2.fromOffset(520, 16),
		TextXAlignment = Enum.TextXAlignment.Left,
		Font = FONT_LIGHT,
		TextSize = 12,
		TextTransparency = 0.35,
		Text = "SPACE grab / lunge   A,D or S + SPACE leap   WASD climb   C let go   SHIFT sprint   F shove   E pick up   CLICK use   V camera",
		Parent = gui,
	})
	task.delay(60, function()
		TweenService:Create(hint, TweenInfo.new(2), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
	end)

	label({
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -10, 1, -6),
		Size = UDim2.fromOffset(240, 14),
		TextXAlignment = Enum.TextXAlignment.Right,
		Font = FONT_LIGHT,
		TextSize = 11,
		TextTransparency = 0.5,
		Text = "PVPEAK " .. tostring(Config.Version),
		Parent = gui,
	})

	---------------------------------------------------------------- Events
	Net.Get("Notify").OnClientEvent:Connect(function(text, kind)
		if kind == "big" then
			popBig(text, Color3.fromRGB(255, 236, 200))
		elseif kind == "dead" then
			showKO(text)
		else
			pushFeed(text, kind)
			if kind == "hit" then
				showHitMarker()
			end
		end
	end)

	local lastInjury = player:GetAttribute("Injury") or 0
	local hitFlashUntil = 0
	player:GetAttributeChangedSignal("Injury"):Connect(function()
		local v = player:GetAttribute("Injury") or 0
		if v > lastInjury + 2 then
			hitFlashUntil = os.clock() + 0.8
			vignetteColor(Color3.fromRGB(170, 20, 20), 0)
			for _, f in vigFrames do
				TweenService:Create(f, TweenInfo.new(0.8), { BackgroundTransparency = 0.35 }):Play()
			end
		end
		lastInjury = v
	end)

	Movement.Events.Event:Connect(function(name, arg)
		if name == "OutOfStamina" then
			pushFeed("Your grip gives out!", "warn")
		elseif name == "Tired" then
			barStroke.Color = Color3.fromRGB(255, 80, 70)
			barStroke.Transparency = 0.2
			task.delay(0.3, function()
				barStroke.Color = Color3.new(1, 1, 1)
				barStroke.Transparency = 0.82
			end)
		elseif name == "Stunned" then
			pushFeed("SNAP! You're stuck for a moment", "hit")
		end
	end)

	local lastPhase
	local lastCount
	RunService.RenderStepped:Connect(function()
		-- stamina bar
		local inj = player:GetAttribute("Injury") or 0
		local hun = player:GetAttribute("Hunger") or 0
		local cold = player:GetAttribute("Cold") or 0
		local boosted = Movement.IsBoosted()
		fill.Size = UDim2.fromScale(math.clamp(Movement.Stamina / 100, 0, 1), 1)
		local low = Movement.Stamina < 20 and not boosted
		fill.BackgroundColor3 = if boosted then Color3.fromRGB(255, 214, 90) elseif low then Color3.fromRGB(240, 120, 90):Lerp(Color3.fromRGB(132, 224, 120), (math.sin(os.clock() * 10) + 1) / 4) else Color3.fromRGB(132, 224, 120)
		segments.Injury.Size = UDim2.fromScale(inj / 100, 1)
		segments.Hunger.Position = UDim2.fromScale(1 - inj / 100, 0)
		segments.Hunger.Size = UDim2.fromScale(hun / 100, 1)
		segments.Cold.Position = UDim2.fromScale(1 - (inj + hun) / 100, 0)
		segments.Cold.Size = UDim2.fromScale(cold / 100, 1)
		local parts = {}
		if inj >= 1 then
			table.insert(parts, string.format("INJURY %d", math.floor(inj)))
		end
		if hun >= 1 then
			table.insert(parts, string.format("HUNGER %d", math.floor(hun)))
		end
		if cold >= 1 then
			table.insert(parts, string.format("COLD %d", math.floor(cold)))
		end
		statText.Text = table.concat(parts, "   ·   ")
		boostText.Text = if boosted then "STAMINA SURGE" else ""
		barStroke.Color = if boosted then Color3.fromRGB(255, 214, 90) else barStroke.Color

		-- cold frosts the screen edges
		if os.clock() > hitFlashUntil then
			if cold > 30 then
				local t = 0.45 + (1 - math.clamp((cold - 30) / 60, 0, 1)) * 0.5
				vignetteColor(Color3.fromRGB(190, 220, 255), t)
			else
				vignetteColor(Color3.new(0, 0, 0), 0.35)
			end
		end

		-- crosshair in first person (or whenever an item is held)
		local char = player.Character
		local holding = char and char:FindFirstChildOfClass("Tool") ~= nil
		cross.Visible = (BodyCam ~= nil and BodyCam.FirstPerson) or (holding and UserInputService.MouseBehavior == Enum.MouseBehavior.LockCenter) or false

		-- altitude markers
		for _, p in Players:GetPlayers() do
			local char = p.Character
			local root = char and char:FindFirstChild("HumanoidRootPart")
			local m = markers[p] or marker(p)
			if root then
				m.Visible = true
				m.Position = UDim2.fromScale(0.5, 1 - altFraction(root.Position.Y))
				if p == player then
					local h = math.max(0, root.Position.Y - (ReplicatedStorage:GetAttribute("BaseY") or 10))
					m.NameLabel.Text = string.format("YOU  %dm", math.floor(h))
				end
			else
				m.Visible = false
			end
		end

		-- round status
		local phase = ReplicatedStorage:GetAttribute("Phase") or "Loading"
		local remaining = (ReplicatedStorage:GetAttribute("PhaseEnd") or 0) - workspace:GetServerTimeNow()
		if phase == "Waiting" then
			status.Text = "WAITING FOR CLIMBERS"
			subStatus.Text = string.format("Need %d player(s)", Config.MinPlayers)
		elseif phase == "Intermission" then
			status.Text = "NEXT CLIMB IN " .. fmtTime(remaining)
			subStatus.Text = "Mountain #" .. tostring(ReplicatedStorage:GetAttribute("Seed") or "?") .. "  ·  first to the peak wins"
		elseif phase == "Countdown" then
			status.Text = "GET READY"
			subStatus.Text = ""
			local n = math.ceil(remaining)
			if n ~= lastCount and n > 0 and n <= 5 then
				lastCount = n
				popBig(tostring(n))
			end
		elseif phase == "Racing" then
			status.Text = fmtTime(remaining)
			local place = player:GetAttribute("Place") or 0
			if place > 0 then
				subStatus.Text = "You finished " .. ordinal(place) .. "! Make life hard for the others."
			elseif player:GetAttribute("Racing") then
				subStatus.Text = "Reach the beacon at the peak"
			else
				subStatus.Text = "Spectating. You'll join the next climb."
			end
		elseif phase == "Results" then
			status.Text = "CLIMB OVER"
			subStatus.Text = ""
		else
			status.Text = "THE MOUNTAIN IS RISING..."
			subStatus.Text = ""
		end
		if phase ~= lastPhase then
			lastPhase = phase
			lastCount = nil
			if phase == "Results" then
				showResults()
			else
				results.Visible = false
			end
		end
	end)

	HUD.Notify = pushFeed
end

return HUD
