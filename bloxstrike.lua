--[[  KittenScript for Blox Strike
      Camera FOV · Wall Transparency · FPS Boost · BunnyHop + Air Control · High Jump · Trigger Bot + Aim Assist · SkinChanger
      Toggle menu: RightShift
]]

local Players = game:GetService("Players") -- авпвапвап
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local VirtualInputManager = game:GetService("VirtualInputManager")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")
local Lighting = game:GetService("Lighting")
local LocalPlayer = Players.LocalPlayer
local env = (getgenv and getgenv()) or shared

if env.KittenScript and type(env.KittenScript.Unload) == "function" then
	pcall(function() env.KittenScript:Unload() end)
end

---------------------------------------------------------------------------
-- Палитра
---------------------------------------------------------------------------
local C = {
	BgTop      = Color3.fromRGB(255, 246, 250),
	BgBottom   = Color3.fromRGB(255, 214, 232),
	Panel      = Color3.fromRGB(255, 236, 244),
	Element    = Color3.fromRGB(255, 250, 252),
	Hover      = Color3.fromRGB(255, 255, 255),
	Stroke     = Color3.fromRGB(255, 182, 209),
	Accent     = Color3.fromRGB(255, 111, 165),
	AccentDeep = Color3.fromRGB(226, 62, 130),
	Text       = Color3.fromRGB(74, 44, 58),
	Dim        = Color3.fromRGB(168, 124, 144),
	Off        = Color3.fromRGB(240, 215, 226),
	White      = Color3.fromRGB(255, 255, 255),
	Lock       = Color3.fromRGB(96, 226, 132),
}

local clamp = math.clamp

local Connections = {}
local function bind(signal, fn)
	local c = signal:Connect(fn)
	table.insert(Connections, c)
	return c
end

local function create(class, props, parent)
	local o = Instance.new(class)
	for k, v in pairs(props or {}) do pcall(function() o[k] = v end) end
	if parent then o.Parent = parent end
	return o
end

local function tween(obj, time, props, style, dir)
	local t = TweenService:Create(
		obj,
		TweenInfo.new(time, style or Enum.EasingStyle.Quint, dir or Enum.EasingDirection.Out),
		props
	)
	t:Play()
	return t
end

local function corner(obj, r)
	create("UICorner", { CornerRadius = UDim.new(0, r or 10) }, obj)
end

local function stroke(obj, color, thickness, trans)
	return create("UIStroke", {
		Color = color or C.Stroke,
		Thickness = thickness or 1,
		Transparency = trans or 0.35,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	}, obj)
end

local Persist = { autosave = true, queue = function() end }

---------------------------------------------------------------------------
-- ScreenGui
---------------------------------------------------------------------------
local gui = { Toggled = true }
local screen = create("ScreenGui", {
	Name = "KittenScript",
	ResetOnSpawn = false,
	IgnoreGuiInset = true,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	DisplayOrder = 9999,
}, LocalPlayer:WaitForChild("PlayerGui"))

---------------------------------------------------------------------------
-- Уведомления
---------------------------------------------------------------------------
local notifyHolder = create("Frame", {
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -20, 0, 20),
	Size = UDim2.fromOffset(258, 10),
	BackgroundTransparency = 1,
}, screen)
create("UIListLayout", { Padding = UDim.new(0, 7), SortOrder = Enum.SortOrder.LayoutOrder }, notifyHolder)

local function notify(titleText, body)
	local card = create("Frame", {
		Size = UDim2.new(1, 0, 0, 56),
		BackgroundColor3 = C.White,
		BackgroundTransparency = 1,
	}, notifyHolder)
	corner(card, 14)
	stroke(card, C.Stroke, 1, 0.35)
	create("Frame", { Size = UDim2.new(0, 3, 1, -16), Position = UDim2.fromOffset(0, 8), BackgroundColor3 = C.Accent, BorderSizePixel = 0 }, card)
	local t = create("TextLabel", {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(13, 8),
		Size = UDim2.new(1, -22, 0, 16),
		Font = Enum.Font.GothamBold,
		TextSize = 12,
		TextColor3 = C.AccentDeep,
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = titleText,
	}, card)
	local b = create("TextLabel", {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(13, 26),
		Size = UDim2.new(1, -22, 0, 22),
		Font = Enum.Font.Gotham,
		TextSize = 11,
		TextColor3 = C.Dim,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextWrapped = true,
		Text = body,
	}, card)
	tween(card, 0.22, { BackgroundTransparency = 0.03 })
	task.delay(4, function()
		pcall(function()
			tween(card, 0.25, { BackgroundTransparency = 1 })
			tween(t, 0.25, { TextTransparency = 1 })
			tween(b, 0.25, { TextTransparency = 1 })
			task.wait(0.3)
			card:Destroy()
		end)
	end)
end

---------------------------------------------------------------------------
-- Мини-кнопка
---------------------------------------------------------------------------
local mini = create("TextButton", {
	Size = UDim2.fromOffset(120, 34),
	Position = UDim2.new(0, 20, 0, 20),
	BackgroundColor3 = C.White,
	AutoButtonColor = false,
	Text = "",
	Visible = false,
}, screen)
corner(mini, 17)
stroke(mini, C.Accent, 1, 0.35)
create("TextLabel", {
	Size = UDim2.fromScale(1, 1),
	BackgroundTransparency = 1,
	Font = Enum.Font.GothamBold,
	TextSize = 13,
	TextColor3 = C.AccentDeep,
	Text = "Kitten",
}, mini)
create("Frame", { Size = UDim2.new(0, 4, 1, -12), Position = UDim2.fromOffset(0, 6), BackgroundColor3 = C.Accent, BorderSizePixel = 0 }, mini)

---------------------------------------------------------------------------
-- Тень + окно
---------------------------------------------------------------------------
local shadow = create("Frame", {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(616, 436),
	BackgroundColor3 = Color3.fromRGB(120, 60, 90),
	BackgroundTransparency = 0.82,
	BorderSizePixel = 0,
}, screen)
corner(shadow, 30)

local main = create("Frame", {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(600, 420),
	BackgroundColor3 = C.BgTop,
	BorderSizePixel = 0,
	ClipsDescendants = true,
}, screen)
corner(main, 22)
stroke(main, C.Stroke, 1, 0.1)
create("UIGradient", {
	Rotation = 90,
	Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, C.BgTop),
		ColorSequenceKeypoint.new(1, C.BgBottom),
	}),
}, main)
local mainScale = create("UIScale", { Scale = 1 }, main)

local function syncShadow()
	shadow.Position = main.Position
	shadow.Size = UDim2.fromOffset(main.AbsoluteSize.X + 16, main.AbsoluteSize.Y + 16)
	shadow.Visible = main.Visible
end
bind(main:GetPropertyChangedSignal("Position"), syncShadow)
bind(main:GetPropertyChangedSignal("AbsoluteSize"), syncShadow)

create("Frame", {
	Size = UDim2.new(1, 0, 0, 3),
	BackgroundColor3 = C.Accent,
	BorderSizePixel = 0,
	BackgroundTransparency = 0.25,
}, main)

local header = create("Frame", {
	Size = UDim2.new(1, 0, 0, 58),
	BackgroundTransparency = 1,
}, main)

create("TextLabel", {
	Position = UDim2.fromOffset(22, 10),
	Size = UDim2.new(0, 260, 0, 24),
	BackgroundTransparency = 1,
	Font = Enum.Font.GothamBlack,
	TextSize = 18,
	TextColor3 = C.AccentDeep,
	TextXAlignment = Enum.TextXAlignment.Left,
	Text = "KittenScript",
}, header)

create("TextLabel", {
	Position = UDim2.fromOffset(23, 34),
	Size = UDim2.new(0, 280, 0, 14),
	BackgroundTransparency = 1,
	Font = Enum.Font.Gotham,
	TextSize = 10,
	TextColor3 = C.Dim,
	TextXAlignment = Enum.TextXAlignment.Left,
	Text = "blox strike   ·   RightShift",
}, header)

local closeButton = create("TextButton", {
	AnchorPoint = Vector2.new(1, 0.5),
	Position = UDim2.new(1, -18, 0.5, 0),
	Size = UDim2.fromOffset(28, 28),
	BackgroundColor3 = C.White,
	BackgroundTransparency = 0.2,
	AutoButtonColor = false,
	Text = "",
}, header)
corner(closeButton, 10)
stroke(closeButton, C.Stroke, 1, 0.5)
create("Frame", { Size = UDim2.fromOffset(10, 1.7), Position = UDim2.fromOffset(9, 13), Rotation = 45, BackgroundColor3 = C.Text, BorderSizePixel = 0 }, closeButton)
create("Frame", { Size = UDim2.fromOffset(10, 1.7), Position = UDim2.fromOffset(9, 13), Rotation = -45, BackgroundColor3 = C.Text, BorderSizePixel = 0 }, closeButton)

create("Frame", {
	Position = UDim2.fromOffset(18, 58),
	Size = UDim2.new(1, -36, 0, 1),
	BackgroundColor3 = C.Stroke,
	BorderSizePixel = 0,
	BackgroundTransparency = 0.45,
}, main)

do
	local dragging, startPos, startInput = false, nil, nil
	bind(header.InputBegan, function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			startPos = main.Position
			startInput = input.Position
		end
	end)
	bind(UserInputService.InputChanged, function(input)
		if not dragging then return end
		if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
			local delta = input.Position - startInput
			main.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
		end
	end)
	bind(UserInputService.InputEnded, function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = false
		end
	end)
end

local sidebar = create("Frame", {
	Position = UDim2.fromOffset(18, 72),
	Size = UDim2.new(0, 146, 1, -90),
	BackgroundColor3 = C.Panel,
	BackgroundTransparency = 0.25,
	BorderSizePixel = 0,
}, main)
corner(sidebar, 14)
create("UIListLayout", { Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder }, sidebar)
create("UIPadding", { PaddingTop = UDim.new(0, 9), PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) }, sidebar)

local content = create("Frame", {
	Position = UDim2.fromOffset(178, 72),
	Size = UDim2.new(1, -196, 1, -90),
	BackgroundTransparency = 1,
	ClipsDescendants = true,
}, main)

local Tabs, CurrentTab = {}, nil

local function switchTab(name)
	if CurrentTab == name then return end
	CurrentTab = name
	for tabName, data in pairs(Tabs) do
		local active = tabName == name
		tween(data.Button, 0.2, { BackgroundColor3 = active and C.White or C.Panel })
		tween(data.Bar, 0.2, { BackgroundTransparency = active and 0 or 1 })
		tween(data.Label, 0.2, { TextColor3 = active and C.AccentDeep or C.Dim })
		tween(data.Icon, 0.2, { TextColor3 = active and C.Accent or C.Dim, TextTransparency = active and 0 or 0.35 })
		if active then
			data.Group.Visible = true
			data.Group.Position = UDim2.fromOffset(14, 0)
			data.Group.GroupTransparency = 0.55
			tween(data.Group, 0.26, { GroupTransparency = 0, Position = UDim2.fromOffset(0, 0) })
		else
			data.Group.GroupTransparency = math.min(data.Group.GroupTransparency, 0.98)
			tween(data.Group, 0.16, { Position = UDim2.fromOffset(14, 0) })
			task.delay(0.17, function()
				if CurrentTab ~= tabName then data.Group.Visible = false end
			end)
		end
	end
end

local function addTab(name, iconText)
	local btn = create("TextButton", {
		Size = UDim2.new(1, 0, 0, 38),
		BackgroundColor3 = C.Panel,
		BackgroundTransparency = 0.25,
		AutoButtonColor = false,
		Text = "",
	}, sidebar)
	btn.LayoutOrder = #sidebar:GetChildren()
	corner(btn, 11)

	local bar = create("Frame", {
		Size = UDim2.new(0, 3, 1, -18),
		Position = UDim2.fromOffset(0, 9),
		BackgroundColor3 = C.Accent,
		BorderSizePixel = 0,
		BackgroundTransparency = 1,
	}, btn)
	corner(bar, 2)

	local icon = create("TextLabel", {
		Position = UDim2.fromOffset(13, 0),
		Size = UDim2.fromOffset(14, 38),
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamBold,
		TextSize = 12,
		TextColor3 = C.Dim,
		TextTransparency = 0.35,
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = iconText,
	}, btn)

	local label = create("TextLabel", {
		Position = UDim2.fromOffset(33, 0),
		Size = UDim2.new(1, -39, 1, 0),
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamMedium,
		TextSize = 12,
		TextColor3 = C.Dim,
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = name,
	}, btn)

	local group = create("CanvasGroup", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		GroupTransparency = 0,
		Visible = false,
	}, content)

	local scroll = create("ScrollingFrame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollBarThickness = 3,
		ScrollBarImageColor3 = C.Accent,
		ScrollingDirection = Enum.ScrollingDirection.Y,
	}, group)
	create("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, scroll)
	create("UIPadding", { PaddingRight = UDim.new(0, 12), PaddingBottom = UDim.new(0, 16) }, scroll)

	btn.MouseButton1Click:Connect(function() switchTab(name) end)
	btn.MouseEnter:Connect(function()
		if CurrentTab ~= name then tween(btn, 0.18, { BackgroundColor3 = C.Hover, BackgroundTransparency = 0 }) end
	end)
	btn.MouseLeave:Connect(function()
		if CurrentTab ~= name then tween(btn, 0.18, { BackgroundColor3 = C.Panel, BackgroundTransparency = 0.25 }) end
	end)

	Tabs[name] = { Button = btn, Bar = bar, Label = label, Icon = icon, Group = group, Scroll = scroll }
	return scroll
end

local visualPage = addTab("Visuals", "◈")
local movePage = addTab("Movement", "⇅")
local combatPage = addTab("Combat", "✧")
local skinPage = addTab("Skins", "✦")

---------------------------------------------------------------------------
-- Элементы UI
---------------------------------------------------------------------------
local function section(parent, text)
	return create("TextLabel", {
		Size = UDim2.new(1, 0, 0, 20),
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamBold,
		TextSize = 10,
		TextColor3 = C.AccentDeep,
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = string.upper(text),
	}, parent)
end

local function makeLabel(parent, text)
	return create("TextLabel", {
		Size = UDim2.new(1, 0, 0, 0),
		BackgroundTransparency = 1,
		Font = Enum.Font.Gotham,
		TextSize = 10,
		TextColor3 = C.Dim,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		AutomaticSize = Enum.AutomaticSize.Y,
		Text = text,
	}, parent)
end

local function row(parent, height)
	local r = create("Frame", {
		Size = UDim2.new(1, 0, 0, height or 38),
		BackgroundColor3 = C.Element,
		BackgroundTransparency = 0.15,
		BorderSizePixel = 0,
	}, parent)
	corner(r, 12)
	stroke(r, C.Stroke, 1, 0.6)
	return r
end

local function makeToggle(parent, text, default, callback)
	local r = row(parent, 38)
	create("TextLabel", {
		Position = UDim2.fromOffset(14, 0),
		Size = UDim2.new(1, -70, 1, 0),
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamMedium,
		TextSize = 12,
		TextColor3 = C.Text,
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = text,
	}, r)
	local pill = create("Frame", {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -13, 0.5, 0),
		Size = UDim2.fromOffset(38, 20),
		BackgroundColor3 = default and C.Accent or C.Off,
		BorderSizePixel = 0,
	}, r)
	corner(pill, 10)
	local knob = create("Frame", {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = default and UDim2.new(1, -18, 0.5, 0) or UDim2.new(0, 2, 0.5, 0),
		Size = UDim2.fromOffset(16, 16),
		BackgroundColor3 = C.White,
		BorderSizePixel = 0,
	}, pill)
	corner(knob, 8)

	local state = default
	local function paint()
		tween(pill, 0.2, { BackgroundColor3 = state and C.Accent or C.Off })
		tween(knob, 0.2, {
			Position = state and UDim2.new(1, -18, 0.5, 0) or UDim2.new(0, 2, 0.5, 0),
		})
	end

	local clickable = create("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "" }, r)
	clickable.MouseButton1Click:Connect(function()
		state = not state
		paint()
		callback(state)
	end)
	return { Set = function(v) state = v paint() callback(v) end, Get = function() return state end }
end

local function makeSlider(parent, text, min, max, default, suffix, callback)
	local r = row(parent, 50)
	create("TextLabel", {
		Position = UDim2.fromOffset(14, 8),
		Size = UDim2.new(1, -72, 0, 16),
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamMedium,
		TextSize = 12,
		TextColor3 = C.Text,
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = text,
	}, r)
	local valueLabel = create("TextLabel", {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -13, 8, 0),
		Size = UDim2.fromOffset(62, 16),
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamBold,
		TextSize = 12,
		TextColor3 = C.AccentDeep,
		TextXAlignment = Enum.TextXAlignment.Right,
		Text = tostring(default) .. (suffix or ""),
	}, r)

	local track = create("Frame", {
		Position = UDim2.fromOffset(14, 36),
		Size = UDim2.new(1, -28, 0, 5),
		BackgroundColor3 = C.Off,
		BorderSizePixel = 0,
	}, r)
	corner(track, 3)
	local fill = create("Frame", {
		Size = UDim2.fromScale((default - min) / (max - min), 1),
		BackgroundColor3 = C.Accent,
		BorderSizePixel = 0,
	}, track)
	corner(fill, 3)
	local knob = create("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new((default - min) / (max - min), 0, 0.5, 0),
		Size = UDim2.fromOffset(12, 12),
		BackgroundColor3 = C.White,
		BorderSizePixel = 0,
	}, track)
	corner(knob, 6)
	stroke(knob, C.Accent, 1.5, 0.1)

	local value = default
	local function set(v)
		if type(v) ~= "number" then v = value end
		v = math.clamp(math.floor(v + 0.5), min, max)
		value = v
		local alpha = (v - min) / (max - min)
		fill.Size = UDim2.fromScale(alpha, 1)
		knob.Position = UDim2.new(alpha, 0, 0.5, 0)
		valueLabel.Text = tostring(v) .. (suffix or "")
		callback(v)
	end

	local dragging = false
	local function update(input)
		local pos = (input.Position.X - track.AbsolutePosition.X) / track.AbsoluteSize.X
		set(min + (max - min) * math.clamp(pos, 0, 1))
	end
	bind(track.InputBegan, function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			update(input)
		end
	end)
	bind(UserInputService.InputChanged, function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			update(input)
		end
	end)
	bind(UserInputService.InputEnded, function() dragging = false end)

	return { Set = function(v) set(v) end, Get = function() return value end }
end

local openPopups = {}
local function makeDropdown(parent, text, options, default, callback)
	local title = tostring(text or "")
	local r = row(parent, 38)
	local label = create("TextLabel", {
		Position = UDim2.fromOffset(14, 0),
		Size = UDim2.new(1, -42, 1, 0),
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamMedium,
		TextSize = 12,
		TextColor3 = C.Text,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Text = title,
	}, r)
	local chev = create("Frame", {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -14, 0.5, 0),
		Size = UDim2.fromOffset(10, 6),
		BackgroundTransparency = 1,
	}, r)
	create("Frame", { Size = UDim2.fromOffset(6, 1.6), Position = UDim2.fromOffset(0, 2), Rotation = 40, BackgroundColor3 = C.AccentDeep, BorderSizePixel = 0 }, chev)
	create("Frame", { Size = UDim2.fromOffset(6, 1.6), Position = UDim2.fromOffset(5, 2), Rotation = -40, BackgroundColor3 = C.AccentDeep, BorderSizePixel = 0 }, chev)

	local clickable = create("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "" }, r)
	local value = default
	local popup, open = nil, false
	local ROW_H, MAX_H = 29, 212

	local function close()
		if not open then return end
		open = false
		for i, p in ipairs(openPopups) do
			if p == popup then table.remove(openPopups, i) break end
		end
		local p = popup
		popup = nil
		pcall(function() p:Destroy() end)
	end

	clickable.MouseButton1Click:Connect(function()
		if open then close() return end
		for _, p in ipairs(table.clone(openPopups)) do pcall(function() p:Destroy() end) end
		table.clear(openPopups)
		open = true
		local pos = r.AbsolutePosition - main.AbsolutePosition
		local width = math.max(160, r.AbsoluteSize.X)
		local x = math.clamp(pos.X, 8, math.max(8, main.AbsoluteSize.X - width - 8))
		local listH = math.min(#options * ROW_H + 12, MAX_H)
		local y = pos.Y + r.AbsoluteSize.Y + 5
		if y + listH > main.AbsoluteSize.Y - 8 then
			y = math.max(8, pos.Y - listH - 5)
		end
		popup = create("Frame", {
			Position = UDim2.fromOffset(x, y),
			Size = UDim2.fromOffset(width, listH),
			BackgroundColor3 = C.White,
			ZIndex = 60,
		}, main)
		corner(popup, 12)
		stroke(popup, C.Stroke, 1, 0.15)
		table.insert(openPopups, popup)

		local list = create("ScrollingFrame", {
			Position = UDim2.fromOffset(6, 6),
			Size = UDim2.new(1, -12, 1, -12),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			CanvasSize = UDim2.new(),
			AutomaticCanvasSize = Enum.AutomaticSize.Y,
			ScrollBarThickness = 3,
			ScrollBarImageColor3 = C.Accent,
			ZIndex = 61,
		}, popup)
		create("UIListLayout", { Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder }, list)

		for _, option in ipairs(options) do
			local optText = tostring(option)
			local b = create("TextButton", {
				Size = UDim2.new(1, 0, 0, 27),
				BackgroundColor3 = option == value and C.Panel or C.Element,
				AutoButtonColor = false,
				Font = Enum.Font.Gotham,
				TextSize = 11,
				TextColor3 = option == value and C.AccentDeep or C.Text,
				TextXAlignment = Enum.TextXAlignment.Left,
				Text = "   " .. optText,
				ZIndex = 61,
			}, list)
			corner(b, 7)
			b.MouseEnter:Connect(function() tween(b, 0.12, { BackgroundColor3 = C.Hover }) end)
			b.MouseLeave:Connect(function()
				tween(b, 0.12, { BackgroundColor3 = option == value and C.Panel or C.Element })
			end)
			b.MouseButton1Click:Connect(function()
				value = option
				label.Text = optText
				callback(option)
				close()
			end)
		end
	end)

	return {
		Set = function(v)
			if type(v) == "table" then v = v[1] end
			if type(v) == "string" and v ~= "" then
				value = v
				label.Text = v
			else
				value = nil
				label.Text = title
			end
		end,
		Reset = function()
			value = nil
			label.Text = title
		end,
		Get = function() return value end,
		Title = function() return title end,
		Close = close,
		Row = r,
	}
end

local function makeButton(parent, text, callback)
	local r = row(parent, 34)
	r.BackgroundColor3 = C.Accent
	r.BackgroundTransparency = 0.08
	local l = create("TextLabel", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamBold,
		TextSize = 12,
		TextColor3 = C.White,
		Text = text,
	}, r)
	local clickable = create("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "" }, r)
	clickable.MouseEnter:Connect(function() tween(r, 0.15, { BackgroundTransparency = 0 }) end)
	clickable.MouseLeave:Connect(function() tween(r, 0.15, { BackgroundTransparency = 0.08 }) end)
	clickable.MouseButton1Click:Connect(function()
		tween(l, 0.1, { TextTransparency = 0.4 })
		task.delay(0.1, function() tween(l, 0.15, { TextTransparency = 0 }) end)
		callback()
	end)
	return r
end

local function makeSearch(parent, placeholder, onChanged)
	local r = row(parent, 32)
	local box = create("TextBox", {
		Position = UDim2.fromOffset(12, 0),
		Size = UDim2.new(1, -24, 1, 0),
		BackgroundTransparency = 1,
		Font = Enum.Font.Gotham,
		TextSize = 11,
		TextColor3 = C.Text,
		PlaceholderColor3 = C.Dim,
		PlaceholderText = placeholder,
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = "",
		ClearTextOnFocus = false,
	}, r)
	box:GetPropertyChangedSignal("Text"):Connect(function()
		onChanged(box.Text)
	end)
	return box
end

local function makeColor(parent, text, default, callback)
	local r = row(parent, 38)
	create("TextLabel", {
		Position = UDim2.fromOffset(14, 0),
		Size = UDim2.new(1, -70, 1, 0),
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamMedium,
		TextSize = 12,
		TextColor3 = C.Text,
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = text,
	}, r)
	local swatch = create("Frame", {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -13, 0.5, 0),
		Size = UDim2.fromOffset(40, 20),
		BackgroundColor3 = default,
		BorderSizePixel = 0,
	}, r)
	corner(swatch, 6)
	stroke(swatch, C.Stroke, 1, 0.4)

	local clickable = create("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "" }, r)
	local value = default
	local popup, open = nil, false
	local rSlider, gSlider, bSlider

	local function close()
		if not open then return end
		open = false
		for i, p in ipairs(openPopups) do
			if p == popup then table.remove(openPopups, i) break end
		end
		local p = popup
		popup = nil
		rSlider, gSlider, bSlider = nil, nil, nil
		pcall(function() p:Destroy() end)
	end

	local function commit(col)
		value = col
		swatch.BackgroundColor3 = col
		callback(col)
	end

	clickable.MouseButton1Click:Connect(function()
		if open then close() return end
		for _, p in ipairs(table.clone(openPopups)) do pcall(function() p:Destroy() end) end
		table.clear(openPopups)
		open = true
		local pos = r.AbsolutePosition - main.AbsolutePosition
		local width = 210
		local x = math.clamp(pos.X, 8, math.max(8, main.AbsoluteSize.X - width - 8))
		local popupH = 178
		local y = pos.Y + r.AbsoluteSize.Y + 5
		if y + popupH > main.AbsoluteSize.Y - 8 then
			y = math.max(8, pos.Y - popupH - 5)
		end
		popup = create("Frame", {
			Position = UDim2.fromOffset(x, y),
			Size = UDim2.fromOffset(width, popupH),
			BackgroundColor3 = C.White,
			ZIndex = 60,
		}, main)
		corner(popup, 12)
		stroke(popup, C.Stroke, 1, 0.15)
		table.insert(openPopups, popup)
		create("UIPadding", { PaddingTop = UDim.new(0, 6), PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) }, popup)
		create("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, popup)

		local function chan(letter, index)
			local current = ({ value.R, value.G, value.B })[index] * 255
			return makeSlider(popup, letter, 0, 255, math.floor(current + 0.5), "", function(v)
				local c = Color3.new(value.R, value.G, value.B)
				if index == 1 then c = Color3.fromRGB(v, math.floor(value.G * 255), math.floor(value.B * 255))
				elseif index == 2 then c = Color3.fromRGB(math.floor(value.R * 255), v, math.floor(value.B * 255))
				else c = Color3.fromRGB(math.floor(value.R * 255), math.floor(value.G * 255), v) end
				commit(c)
			end)
		end
		rSlider = chan("R", 1)
		gSlider = chan("G", 2)
		bSlider = chan("B", 3)
	end)

	return {
		Get = function() return value end,
		Set = function(col)
			if typeof(col) ~= "Color3" then return end
			value = col
			swatch.BackgroundColor3 = col
			if rSlider then pcall(function() rSlider:Set(col.R * 255) end) end
			if gSlider then pcall(function() gSlider:Set(col.G * 255) end) end
			if bSlider then pcall(function() bSlider:Set(col.B * 255) end) end
			callback(col)
		end,
	}
end

---------------------------------------------------------------------------
-- Под-вкладки
---------------------------------------------------------------------------
local function makeSubTabs(host, names)
	local bar = create("Frame", {
		Size = UDim2.new(1, -12, 0, 30),
		BackgroundColor3 = C.Panel,
		BackgroundTransparency = 0.35,
		BorderSizePixel = 0,
	}, host)
	corner(bar, 10)
	create("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		Padding = UDim.new(0, 4),
		SortOrder = Enum.SortOrder.LayoutOrder,
		VerticalAlignment = Enum.VerticalAlignment.Center,
	}, bar)
	create("UIPadding", { PaddingLeft = UDim.new(0, 4), PaddingRight = UDim.new(0, 4) }, bar)

	local hostArea = create("Frame", {
		Position = UDim2.fromOffset(0, 36),
		Size = UDim2.new(1, 0, 1, -36),
		BackgroundTransparency = 1,
		ClipsDescendants = true,
	}, host)

	local pages, current = {}, nil

	local function show(name)
		if current == name then return end
		current = name
		for n, d in pairs(pages) do
			local active = n == name
			tween(d.Button, 0.18, { BackgroundColor3 = active and C.White or C.Panel })
			tween(d.Label, 0.18, { TextColor3 = active and C.AccentDeep or C.Dim })
			if active then
				d.Page.Visible = true
				d.Page.GroupTransparency = 0.5
				tween(d.Page, 0.2, { GroupTransparency = 0 })
			else
				d.Page.Visible = false
			end
		end
	end

	for i, name in ipairs(names) do
		local b = create("TextButton", {
			Size = UDim2.new(1 / #names, -6, 1, -8),
			BackgroundColor3 = C.Panel,
			AutoButtonColor = false,
			Text = "",
		}, bar)
		b.LayoutOrder = i
		corner(b, 7)
		local l = create("TextLabel", {
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			Font = Enum.Font.GothamMedium,
			TextSize = 11,
			TextColor3 = C.Dim,
			Text = name,
		}, b)
		local page = create("CanvasGroup", {
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			GroupTransparency = 0,
			Visible = false,
		}, hostArea)
		local scroll = create("ScrollingFrame", {
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			CanvasSize = UDim2.new(),
			AutomaticCanvasSize = Enum.AutomaticSize.Y,
			ScrollBarThickness = 3,
			ScrollBarImageColor3 = C.Accent,
			ScrollingDirection = Enum.ScrollingDirection.Y,
		}, page)
		create("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, scroll)
		create("UIPadding", { PaddingRight = UDim.new(0, 12), PaddingBottom = UDim.new(0, 16) }, scroll)

		b.MouseButton1Click:Connect(function() show(name) end)
		pages[name] = { Button = b, Label = l, Page = page, Scroll = scroll }
	end

	show(names[1])
	return pages, show
end

---------------------------------------------------------------------------
-- FOV
---------------------------------------------------------------------------
local Fov = { Enabled = false, Value = 90, Original = nil }
local fovToggle, fovSlider
local scopeRef = nil

local function isScoped()
	local playerGui = LocalPlayer:FindFirstChild("PlayerGui")
	if not playerGui then return false end
	if scopeRef and scopeRef.Parent then
		return scopeRef.Visible == true
	end
	local ok, scope = pcall(function() return playerGui.MainGui.Gameplay.Middle.SniperScope end)
	if ok and scope then
		scopeRef = scope
		return scope.Visible == true
	end
	return false
end

do
	section(visualPage, "Камера")
	fovToggle = makeToggle(visualPage, "Включить FOV", false, function(v)
		Fov.Enabled = v
		local camera = workspace.CurrentCamera
		if v then
			if camera and not isScoped() then Fov.Original = camera.FieldOfView end
		elseif camera and Fov.Original then
			camera.FieldOfView = Fov.Original
		end
		Persist.queue()
	end)
	fovSlider = makeSlider(visualPage, "Значение FOV", 60, 130, 90, "", function(v)
		Fov.Value = v
		Persist.queue()
	end)
	makeLabel(visualPage, "При взгляде в оптику FOV отдаётся игре — зум AWP и снайперок работает как обычно.")

	bind(RunService.RenderStepped, function()
		local camera = workspace.CurrentCamera
		if not (Fov.Enabled and camera) then return end
		if isScoped() then return end
		if Fov.Original == nil then Fov.Original = camera.FieldOfView end
		if math.abs(camera.FieldOfView - Fov.Value) > 0.05 then
			camera.FieldOfView = Fov.Value
		end
	end)
end

---------------------------------------------------------------------------
-- Стены
---------------------------------------------------------------------------
local Walls = {
	Enabled = false,
	Amount = 0.55,
	Key = Enum.KeyCode.X,
	Rebinding = false,
	Busy = false,
	Parts = {},
	Watcher = nil,
	Token = 0,
	Toggle = nil,
	BindLabel = nil,
	Slider = nil,
}

function Walls.target(t)
	return math.min(1, t + (1 - t) * Walls.Amount)
end

function Walls.eligible(part)
	if not part:IsA("BasePart") then return false end
	if part:IsA("Terrain") then return false end
	if Walls.Parts[part] then return false end
	local character = LocalPlayer.Character
	if character and part:IsDescendantOf(character) then return false end
	local camera = workspace.CurrentCamera
	if camera and part:IsDescendantOf(camera) then return false end
	local chars = workspace:FindFirstChild("Characters")
	if chars and part:IsDescendantOf(chars) then return false end
	if part.Transparency >= 0.995 then return false end
	return true
end

function Walls.track(part)
	local orig = part.Transparency
	local applied = Walls.target(orig)
	Walls.Parts[part] = { orig = orig, applied = applied }
	part.Transparency = applied
end

function Walls.apply()
	local count = 0
	for _, part in ipairs(workspace:GetDescendants()) do
		if Walls.eligible(part) then
			pcall(Walls.track, part)
			count = count + 1
		end
	end
	return count
end

function Walls.restore()
	for part, data in next, Walls.Parts do
		if part and part.Parent then
			pcall(function()
				if math.abs(part.Transparency - data.applied) < 0.01 then
					part.Transparency = data.orig
				end
			end)
		end
	end
	table.clear(Walls.Parts)
	if Walls.Watcher then
		pcall(function() Walls.Watcher:Disconnect() end)
		Walls.Watcher = nil
	end
	Walls.Token = Walls.Token + 1
end

function Walls.refresh()
	if not Walls.Enabled then return end
	for part, data in next, Walls.Parts do
		if part and part.Parent then
			data.applied = Walls.target(data.orig)
			pcall(function() part.Transparency = data.applied end)
		end
	end
	Walls.apply()
end

function Walls.startWatcher()
	if Walls.Watcher then return end
	Walls.Watcher = workspace.DescendantAdded:Connect(function(desc)
		if not Walls.Enabled then return end
		task.defer(function()
			if Walls.Enabled and desc.Parent and Walls.eligible(desc) then
				pcall(Walls.track, desc)
			end
		end)
	end)
	Walls.Token = Walls.Token + 1
	local token = Walls.Token
	task.spawn(function()
		while Walls.Enabled and Walls.Token == token do
			task.wait(1.5)
			if Walls.Enabled and Walls.Token == token then Walls.apply() end
		end
	end)
end

function Walls.paint()
	if Walls.BindLabel then
		Walls.BindLabel.Text = Walls.Rebinding and "Нажми клавишу..." or ("Бинд: " .. Walls.Key.Name)
	end
end

function Walls.set(state)
	state = state and true or false
	Walls.Enabled = state
	if Walls.Toggle and Walls.Toggle:Get() ~= state then
		Walls.Busy = true
		Walls.Toggle:Set(state)
		Walls.Busy = false
	end
	if state then
		Walls.apply()
		Walls.startWatcher()
	else
		Walls.restore()
	end
	Persist.queue()
end

do
	section(visualPage, "Стены")
	Walls.Toggle = makeToggle(visualPage, "Прозрачные стены", false, function(v)
		if not Walls.Busy then Walls.set(v) end
	end)
	Walls.Slider = makeSlider(visualPage, "Прозрачность стен", 5, 95, 55, "%", function(v)
		Walls.Amount = v / 100
		if Walls.Enabled then Walls.refresh() end
		Persist.queue()
	end)
	local bindRow = makeButton(visualPage, "Сменить бинд", function()
		Walls.Rebinding = true
		Walls.paint()
	end)
	Walls.BindLabel = bindRow:FindFirstChildOfClass("TextLabel")
	Walls.paint()
	makeLabel(visualPage, "Клавиша переключает прозрачность стен на лету. 95% — почти полный волхак, 30% — мягкий эффект.")
end

---------------------------------------------------------------------------
-- FPS boost
---------------------------------------------------------------------------
local Fps = { Enabled = false, Store = nil, Toggle = nil }

function Fps.apply()
	if Fps.Store then return end
	local store = {
		effects = {},
		atmosphere = {},
		shadows = Lighting.GlobalShadows,
		softness = Lighting.ShadowSoftness,
		decoration = workspace.Terrain.Decoration,
		quality = nil,
	}
	for _, obj in ipairs(Lighting:GetChildren()) do
		if obj:IsA("Atmosphere") then
			store.atmosphere[obj] = { Density = obj.Density, Haze = obj.Haze }
			pcall(function()
				obj.Density = 0
				obj.Haze = 0
			end)
		elseif obj:IsA("PostEffect") then
			store.effects[obj] = obj.Enabled
			pcall(function() obj.Enabled = false end)
		end
	end
	pcall(function() Lighting.GlobalShadows = false end)
	pcall(function() Lighting.ShadowSoftness = 0 end)
	pcall(function() workspace.Terrain.Decoration = false end)
	pcall(function()
		local ugs = UserSettings():GetService("UserGameSettings")
		store.quality = ugs.SavedQualityLevel
		ugs.SavedQualityLevel = Enum.SavedQualitySetting.QualityLevel1
	end)
	Fps.Store = store
end

function Fps.restore()
	local store = Fps.Store
	if not store then return end
	Fps.Store = nil
	for obj, enabled in next, store.effects do
		if obj and obj.Parent then pcall(function() obj.Enabled = enabled end) end
	end
	for obj, data in next, store.atmosphere do
		if obj and obj.Parent then
			pcall(function()
				obj.Density = data.Density
				obj.Haze = data.Haze
			end)
		end
	end
	pcall(function() Lighting.GlobalShadows = store.shadows end)
	pcall(function() Lighting.ShadowSoftness = store.softness end)
	pcall(function() workspace.Terrain.Decoration = store.decoration end)
	if store.quality then
		pcall(function()
			UserSettings():GetService("UserGameSettings").SavedQualityLevel = store.quality
		end)
	end
end

function Fps.set(state)
	state = state and true or false
	Fps.Enabled = state
	if Fps.Toggle and Fps.Toggle:Get() ~= state then Fps.Toggle:Set(state) end
	if state then Fps.apply() else Fps.restore() end
	Persist.queue()
end

do
	section(visualPage, "Производительность")
	Fps.Toggle = makeToggle(visualPage, "FPS Boost", false, function(v)
		if (v and Fps.Enabled) or (not v and not Fps.Enabled) then
			Fps.set(v)
		else
			Fps.Enabled = v
			if v then Fps.apply() else Fps.restore() end
			Persist.queue()
		end
	end)
	makeLabel(visualPage, "Гасит постобработку, тени и качество рендера.")
end

---------------------------------------------------------------------------
-- BunnyHop
---------------------------------------------------------------------------
local Bhop = {
	Enabled = false,
	Mode = "Auto",
	Delay = 0,
	MovingOnly = false,
	CrouchJump = false,
	PauseWithMenu = false,
	Hooked = false,
	Air = false,
	AirPower = 1.25,
	AirToggle = nil,
	AirSlider = nil,
}
local BhopState = { Module = nil, Buttons = nil, Original = nil, Wrapper = nil, LastDown = false, GroundSince = nil }
local bhopToggle, bhopModeDropdown

local function crouchJump()
	if not VirtualInputManager then return end
	pcall(function()
		VirtualInputManager:SendKeyEvent(true, Enum.KeyCode.LeftControl, false, game)
		task.delay(0.25, function()
			pcall(function() VirtualInputManager:SendKeyEvent(false, Enum.KeyCode.LeftControl, false, game) end)
		end)
	end)
end

local function bhopAllowed(character)
	if not Bhop.Enabled then return false end
	if GuiService.MenuIsOpen then return false end
	if UserInputService:GetFocusedTextBox() then return false end
	if LocalPlayer:GetAttribute("IsPlayerChatting") == true then return false end
	if Bhop.PauseWithMenu and gui.Toggled then return false end
	if not character or character.IsDestroyed then return false end
	if character.Character ~= LocalPlayer.Character then return false end
	return true
end

local function installBhop()
	if BhopState.Wrapper then return true end
	local ok = pcall(function()
		local classes = ReplicatedStorage:FindFirstChild("Classes")
		local movement = ReplicatedStorage:FindFirstChild("MovementV2")
		assert(classes and movement, "modules missing")
		local module = require(classes:FindFirstChild("Character"))
		local buttons = require(movement:FindFirstChild("Buttons"))
		assert(type(module.SampleInput) == "function", "SampleInput missing")
		BhopState.Module, BhopState.Buttons = module, buttons
		BhopState.Original = module.SampleInput
		BhopState.Wrapper = function(character, context, ...)
			local input = BhopState.Original(character, context, ...)
			if not input or type(input) ~= "table" then return input end
			local success, result = pcall(function()
				if not bhopAllowed(character) then
					BhopState.GroundSince = nil
					BhopState.LastDown = false
					return input
				end
				local state = context and context.State
				if not state then return input end
				local now = context.ScheduledServerTime or os.clock()
				if state.OnGround then
					BhopState.GroundSince = BhopState.GroundSince or now
				else
					BhopState.GroundSince = nil
				end
				local wants = Bhop.Mode == "Auto" or character.JumpInputDown == true
					or BhopState.Buttons.has(input.Buttons, BhopState.Buttons.Jump)
				if not wants or (Bhop.MovingOnly and input.Move.Magnitude < 0.05) then
					BhopState.LastDown = BhopState.Buttons.has(input.Buttons, BhopState.Buttons.Jump)
					return input
				end
				local jump = state.OnGround == true and not BhopState.LastDown
					and BhopState.GroundSince ~= nil
					and (now - BhopState.GroundSince) >= (Bhop.Delay / 1000)
				local modified = table.clone(input)
				modified.Buttons = BhopState.Buttons.with(input.Buttons, BhopState.Buttons.Jump, jump)
				BhopState.LastDown = jump
				if jump and Bhop.CrouchJump then crouchJump() end
				if Bhop.Air and not state.OnGround and modified.Move and modified.Move.Magnitude > 0.05 then
					modified.Move = modified.Move * 1.6
				end
				return modified
			end)
			if success then return result end
			return input
		end
		module.SampleInput = BhopState.Wrapper
	end)
	return ok
end

task.spawn(function()
	for _ = 1, 180 do
		if installBhop() then
			Bhop.Hooked = true
			return
		end
		task.wait(0.5)
	end
end)

bind(RunService.Heartbeat, function()
	if not Bhop.Enabled or Bhop.Hooked then return end
	if GuiService.MenuIsOpen or UserInputService:GetFocusedTextBox() then return end
	if Bhop.PauseWithMenu and gui.Toggled then return end
	local character = LocalPlayer.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 then return end
	if humanoid.FloorMaterial == Enum.Material.Air then return end
	if Bhop.MovingOnly and humanoid.MoveDirection.Magnitude < 0.05 then return end
	humanoid.Jump = true
	if VirtualInputManager then
		pcall(function()
			VirtualInputManager:SendKeyEvent(true, Enum.KeyCode.Space, false, game)
			VirtualInputManager:SendKeyEvent(false, Enum.KeyCode.Space, false, game)
			VirtualInputManager:SendMouseWheelEvent(0, 0, 1, false)
		end)
	end
	if Bhop.CrouchJump then crouchJump() end
end)

do
	section(movePage, "Auto BunnyHop")
	bhopToggle = makeToggle(movePage, "Включить Auto BunnyHop", false, function(v)
		Bhop.Enabled = v
		if v and not Bhop.Hooked then notify("BHop", "Резервный режим — хук ещё не готов") end
		Persist.queue()
	end)
	bhopModeDropdown = makeDropdown(movePage, "Режим", { "Auto", "Hold" }, "Auto", function(v)
		Bhop.Mode = v
		Persist.queue()
	end)
	Bhop.AirToggle = makeToggle(movePage, "Управление в воздухе", false, function(v)
		Bhop.Air = v
		Persist.queue()
	end)
	Bhop.AirSlider = makeSlider(movePage, "Предел скорости в воздухе", 105, 250, 130, "%", function(v)
		Bhop.AirPower = v / 100
		Persist.queue()
	end)
	section(movePage, "Инфо")
	makeLabel(movePage, "Auto — прыгает сам при касании земли, Hold — только по кнопке прыжка.\nУправление в воздухе держит горизонталь через силу и разгоняет в сторону нажатия — с включённым бхопом даёт набор скорости на стрейфах.")
end

---------------------------------------------------------------------------
-- Прыжок
---------------------------------------------------------------------------
local Jump = {
	Enabled = false,
	Power = 1.8,
	Key = Enum.KeyCode.B,
	Rebinding = false,
	Toggle = nil,
	BindLabel = nil,
	Slider = nil,
	Conns = {},
	BoostUntil = 0,
	LastAir = false,
	BasePower = 50,
	BaseHeight = 7.2,
	Hits = 0,
	Character = nil,
}

local JUMP_ROOT_NAMES = { "HumanoidRootPart", "Root", "RootPart", "Hips", "Torso", "UpperTorso", "LowerTorso" }
local JUMP_BOOST_TIME = 0.3

function Jump.paint()
	if Jump.BindLabel then
		Jump.BindLabel.Text = Jump.Rebinding and "Нажми клавишу..." or ("Бинд: " .. Jump.Key.Name)
	end
end

function Jump.root(character)
	if not character then return nil end
	if character.PrimaryPart then return character.PrimaryPart end
	for _, name in ipairs(JUMP_ROOT_NAMES) do
		local part = character:FindFirstChild(name)
		if part and part:IsA("BasePart") then return part end
	end
	return nil
end

function Jump.humanoid(character)
	return character and character:FindFirstChildOfClass("Humanoid") or nil
end

function Jump.grounded(character, root, humanoid)
	if humanoid then
		local ok, state = pcall(function() return humanoid:GetState() end)
		if ok then
			if state == Enum.HumanoidStateType.Freefall or state == Enum.HumanoidStateType.Jumping then
				return false
			end
		end
		if humanoid.FloorMaterial ~= Enum.Material.Air then return true end
	end
	if not root then return true end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.IgnoreWater = true
	local ignore = { character }
	if workspace.CurrentCamera then table.insert(ignore, workspace.CurrentCamera) end
	params.FilterDescendantsInstances = ignore
	return workspace:Raycast(root.Position, Vector3.new(0, -8, 0), params) ~= nil
end

function Jump.capture(character)
	local humanoid = Jump.humanoid(character)
	if not humanoid then return end
	if humanoid.JumpPower and humanoid.JumpPower > 0 then Jump.BasePower = humanoid.JumpPower end
	if humanoid.JumpHeight and humanoid.JumpHeight > 0 then Jump.BaseHeight = humanoid.JumpHeight end
end

function Jump.detach()
	for _, c in ipairs(Jump.Conns) do pcall(function() c:Disconnect() end) end
	table.clear(Jump.Conns)
	Jump.BoostUntil = 0
	Jump.LastAir = false
end

function Jump.attach(character)
	Jump.detach()
	Jump.Character = character
	Jump.capture(character)
	local humanoid = Jump.humanoid(character)
	if not humanoid then return end
	table.insert(Jump.Conns, humanoid:GetPropertyChangedSignal("Jump"):Connect(function()
		if humanoid.Jump then Jump.BoostUntil = os.clock() + JUMP_BOOST_TIME end
	end))
	table.insert(Jump.Conns, humanoid.StateChanged:Connect(function(_, new)
		if new == Enum.HumanoidStateType.Jumping then
			Jump.BoostUntil = os.clock() + JUMP_BOOST_TIME
		end
	end))
end

function Jump.set(state)
	state = state and true or false
	Jump.Enabled = state
	if Jump.Toggle and Jump.Toggle:Get() ~= state then Jump.Toggle:Set(state) end
	if state then
		Jump.Hits = 0
		Jump.attach(LocalPlayer.Character)
	else
		Jump.BoostUntil = 0
	end
	Persist.queue()
end

bind(RunService.Stepped, function()
	local character = LocalPlayer.Character
	if not character then return end
	local humanoid = Jump.humanoid(character)
	local root = Jump.root(character)
	if not root then return end

	if not Jump.Enabled then
		Jump.LastAir = not Jump.grounded(character, root, humanoid)
		return
	end

	if character ~= Jump.Character then Jump.attach(character) end

	if humanoid then
		pcall(function()
			if humanoid.UseJumpPower then
				humanoid.JumpPower = Jump.BasePower * Jump.Power
			else
				humanoid.JumpHeight = Jump.BaseHeight * Jump.Power
			end
		end)
	end

	local air = not Jump.grounded(character, root, humanoid)
	local velocity = root.AssemblyLinearVelocity
	if air and not Jump.LastAir and velocity.Y > -8 then
		Jump.BoostUntil = os.clock() + JUMP_BOOST_TIME
	end
	Jump.LastAir = air

	if air and os.clock() <= Jump.BoostUntil then
		local target = Jump.BasePower * Jump.Power
		if velocity.Y < target then
			root.AssemblyLinearVelocity = Vector3.new(velocity.X, target, velocity.Z)
			if Jump.Hits == 0 then
				Jump.Hits = 1
				notify("High Jump", "Импульс применён")
			end
		end
	end
end)

if LocalPlayer.Character then
	task.defer(Jump.attach, LocalPlayer.Character)
end
bind(LocalPlayer.CharacterAdded, function(character)
	task.defer(Jump.attach, character)
end)

do
	section(movePage, "Высокий прыжок")
	Jump.Toggle = makeToggle(movePage, "Включить высокий прыжок", false, function(v)
		Jump.set(v)
	end)
	Jump.Slider = makeSlider(movePage, "Сила прыжка", 120, 400, 180, "%", function(v)
		Jump.Power = v / 100
		Persist.queue()
	end)
	local jumpBind = makeButton(movePage, "Сменить бинд", function()
		Jump.Rebinding = true
		Jump.paint()
	end)
	Jump.BindLabel = jumpBind:FindFirstChildOfClass("TextLabel")
	Jump.paint()
	makeLabel(movePage, "Импульс дожимается 0.3 с и перебивает скорость движка.")
end

---------------------------------------------------------------------------
-- Управление в воздухе (LinearVelocity, планарный режим)
---------------------------------------------------------------------------
local Air = { Speed = 0, Dir = Vector3.zero, Constraint = nil, Attachment = nil, Root = nil }

function Air.clear()
	if Air.Constraint then pcall(function() Air.Constraint:Destroy() end) end
	if Air.Attachment then pcall(function() Air.Attachment:Destroy() end) end
	Air.Constraint, Air.Attachment, Air.Root = nil, nil, nil
	Air.Speed = 0
end

function Air.build(root)
	Air.clear()
	local attachment = Instance.new("Attachment")
	attachment.Name = "KittenAirAttach"
	attachment.Parent = root
	local velocity = Instance.new("LinearVelocity")
	velocity.Name = "KittenAirVelocity"
	velocity.Attachment0 = attachment
	velocity.VelocityConstraintMode = Enum.VelocityConstraintMode.Plane
	velocity.PrimaryTangentAxis = Vector3.new(1, 0, 0)
	velocity.SecondaryTangentAxis = Vector3.new(0, 0, 1)
	velocity.ForceLimitsEnabled = false
	velocity.MaxForce = 1e7
	velocity.PlaneVelocity = Vector2.zero
	velocity.Parent = root
	Air.Attachment, Air.Constraint, Air.Root = attachment, velocity, root
	return true
end

bind(RunService.Heartbeat, function(_, dt)
	if not (Bhop.Enabled and Bhop.Air) then
		if Air.Constraint then Air.clear() end
		return
	end

	local character = LocalPlayer.Character
	local root = character and Jump.root(character)
	local humanoid = character and Jump.humanoid(character)
	if not root then
		if Air.Constraint then Air.clear() end
		return
	end

	local grounded = Jump.grounded(character, root, humanoid)
	if grounded then
		Air.Speed = 0
		if Air.Constraint then Air.Constraint.Enabled = false end
		return
	end

	if Air.Root ~= root or not (Air.Constraint and Air.Constraint.Parent) then
		if not Air.build(root) then return end
	end
	Air.Constraint.Enabled = true

	local base = humanoid and humanoid.WalkSpeed or 16
	if base <= 0 then base = 16 end
	local limit = base * Bhop.AirPower

	local velocity = root.AssemblyLinearVelocity
	local horizontal = Vector3.new(velocity.X, 0, velocity.Z)
	local currentSpeed = horizontal.Magnitude
	if Air.Speed <= 0 then Air.Speed = currentSpeed end

	local direction = humanoid and humanoid.MoveDirection or Vector3.zero
	if direction.Magnitude > 0.05 then
		direction = direction.Unit
		Air.Dir = direction
	else
		direction = Air.Dir
	end

	local target = math.min(limit, Air.Speed + 65 * dt)
	if currentSpeed > target then target = currentSpeed end
	Air.Speed = math.min(target, math.max(Air.Speed, currentSpeed))
	if Air.Speed > limit then Air.Speed = math.max(limit, currentSpeed) end

	local dir = direction
	if dir.Magnitude < 0.05 then
		if currentSpeed > 0.05 then dir = horizontal.Unit else return end
	elseif currentSpeed > 0.5 then
		dir = (horizontal.Unit:Lerp(direction, 0.45)).Unit
	end

	local plane = Vector2.new(dir.X * Air.Speed, dir.Z * Air.Speed)
	Air.Constraint.PlaneVelocity = plane
	root.AssemblyLinearVelocity = Vector3.new(plane.X, velocity.Y, plane.Y)
end)

---------------------------------------------------------------------------
-- Trigger Bot
---------------------------------------------------------------------------
local Trigger = {
	Enabled = false,
	Radius = 130,
	Delay = 55,
	Mode = "Semi",
	Burst = 3,
	Smooth = false,
	SmoothPower = 45,
	TeamCheck = true,
	Predict = 0.12,
	HoldBind = false,
	HoldKey = Enum.KeyCode.E,
	Holding = true,
	Rebinding = false,
	Next = 0,
	LastScan = 0,
	BurstLeft = 0,
	Current = nil,
	Shot = nil,
	Target = nil,
	AimPoint = nil,
	Circle = nil,
	CircleStroke = nil,
	Dot = nil,
	CircleSize = 0,
	Toggle = nil,
	ModeDropdown = nil,
	SliderRadius = nil,
	SliderDelay = nil,
	SliderBurst = nil,
	SliderSmooth = nil,
	SliderPredict = nil,
	SmoothToggle = nil,
	TeamToggle = nil,
	HoldToggle = nil,
	HoldLabel = nil,
}

local TRIGGER_TORSO = { "UpperTorso", "Torso", "LowerTorso", "Chest", "Hips" }
local triggerPartCache = setmetatable({}, { __mode = "k" })
local TRIGGER_SCAN_GAP = 0.03

function Trigger.params()
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.IgnoreWater = true
	local ignore = {}
	if workspace.CurrentCamera then table.insert(ignore, workspace.CurrentCamera) end
	if LocalPlayer.Character then table.insert(ignore, LocalPlayer.Character) end
	params.FilterDescendantsInstances = ignore
	return params
end

function Trigger.hasVest(character)
	local armor = character and character:FindFirstChild("CharacterArmor")
	return armor ~= nil and armor:FindFirstChild("VestDetails") ~= nil
end

function Trigger.isAlly(character)
	local myChar = LocalPlayer.Character
	if not myChar or not character then return false end
	local myTeam = LocalPlayer:GetAttribute("Team") or LocalPlayer:GetAttribute("TeamId")
	if myTeam ~= nil then
		local player = Players:GetPlayerFromCharacter(character)
		local otherTeam = player and (player:GetAttribute("Team") or player:GetAttribute("TeamId"))
		if otherTeam ~= nil then return otherTeam == myTeam end
	end
	return Trigger.hasVest(myChar) == Trigger.hasVest(character)
end

function Trigger.characterOf(instance, chars)
	local current = instance
	while current and current.Parent ~= chars do
		current = current.Parent
	end
	return current
end

function Trigger.accept(character)
	if not character or character == LocalPlayer.Character then return false end
	if character:GetAttribute("Dead") == true then return false end
	if Trigger.TeamCheck and Trigger.isAlly(character) then return false end
	return true
end

function Trigger.aimParts(character)
	local cached = triggerPartCache[character]
	if cached and os.clock() - cached.t < 0.3 then return cached.list end
	local list = {}
	local head = character:FindFirstChild("Head")
	if head and head:IsA("BasePart") and head.Transparency < 0.95 then list[#list + 1] = head end
	for _, name in ipairs(TRIGGER_TORSO) do
		local part = character:FindFirstChild(name)
		if part and part:IsA("BasePart") and part.Transparency < 0.95 then list[#list + 1] = part end
	end
	if #list == 0 then
		local root = Jump.root(character)
		if root then list[1] = root end
	end
	triggerPartCache[character] = { list = list, t = os.clock() }
	return list
end

function Trigger.cast(origin, direction, chars)
	local result = workspace:Raycast(origin, direction, Trigger.params())
	if not result then return nil end
	local character = Trigger.characterOf(result.Instance, chars)
	if not Trigger.accept(character) then return nil end
	return result, character
end

function Trigger.acquire(camera)
	local chars = workspace:FindFirstChild("Characters")
	if not chars then return nil end

	local direct, directChar = Trigger.cast(camera.CFrame.Position, camera.CFrame.LookVector * 500, chars)
	if direct then return direct, directChar end

	local viewport = camera.ViewportSize
	local center = Vector2.new(viewport.X * 0.5, viewport.Y * 0.5)
	local best, bestChar, bestDist = nil, nil, math.huge
	local rings = { Trigger.Radius * 0.45, Trigger.Radius * 0.8, Trigger.Radius }
	for _, radius in ipairs(rings) do
		local steps = 6
		for i = 1, steps do
			local angle = (i / steps) * math.pi * 2
			local point = center + Vector2.new(math.cos(angle), math.sin(angle)) * radius
			local ray = camera:ViewportPointToRay(point.X, point.Y)
			local result, character = Trigger.cast(ray.Origin, ray.Direction * 500, chars)
			if result then
				local screen = Vector2.new(point.X, point.Y)
				local dist = (screen - center).Magnitude
				if dist < bestDist then
					best, bestChar, bestDist = result, character, dist
				end
			end
		end
		if best then break end
	end
	return best, bestChar
end

function Trigger.surfacePoint(part, camera)
	if not part or not part.Parent then return nil end
	local localPoint = part.CFrame:PointToObjectSpace(camera.CFrame.Position)
	local half = part.Size * 0.5
	localPoint = Vector3.new(
		clamp(localPoint.X, -half.X, half.X),
		clamp(localPoint.Y, -half.Y, half.Y),
		clamp(localPoint.Z, -half.Z, half.Z)
	)
	return part.CFrame:PointToWorldSpace(localPoint)
end

function Trigger.fire()
	if not VirtualInputManager then return end
	pcall(function()
		VirtualInputManager:SendMouseButtonEvent(0, 0, 0, true, game, 0)
		VirtualInputManager:SendMouseButtonEvent(0, 0, 0, false, game, 0)
	end)
end

function Trigger.reset()
	Trigger.Target = nil
	Trigger.AimPoint = nil
	Trigger.Current = nil
	Trigger.Shot = nil
	Trigger.BurstLeft = 0
end

function Trigger.paintHold()
	if Trigger.HoldLabel then
		Trigger.HoldLabel.Text = Trigger.Rebinding and "Нажми клавишу..." or ("Клавиша: " .. Trigger.HoldKey.Name)
	end
end

function Trigger.step()
	local camera = workspace.CurrentCamera

	if Trigger.Circle then
		local show = Trigger.Enabled and not gui.Toggled
		Trigger.Circle.Visible = show
		if Trigger.Dot then Trigger.Dot.Visible = show end
		if show and Trigger.CircleSize ~= Trigger.Radius then
			Trigger.CircleSize = Trigger.Radius
			Trigger.Circle.Size = UDim2.fromOffset(Trigger.Radius * 2, Trigger.Radius * 2)
		end
	end

	if not Trigger.Enabled then
		Trigger.reset()
		return
	end
	if gui.Toggled or GuiService.MenuIsOpen then
		Trigger.Target = nil
		return
	end
	if UserInputService:GetFocusedTextBox() then return end
	if not camera then return end

	local now = os.clock()
	local active = (not Trigger.HoldBind) or Trigger.Holding

	-- быстрый путь: центр прицела каждый кадр
	local direct, directChar = Trigger.cast(camera.CFrame.Position, camera.CFrame.LookVector * 500, workspace:FindFirstChild("Characters") or workspace)
	if direct then
		local point = direct.Position
		if Trigger.Predict > 0 and directChar then
			local root = Jump.root(directChar)
			if root then
				point = point + root.AssemblyLinearVelocity * Trigger.Predict
			end
		end
		Trigger.Target = direct.Instance
		Trigger.AimPoint = point
		if Trigger.Current ~= directChar then
			Trigger.Current = directChar
			Trigger.Shot = nil
			Trigger.BurstLeft = Trigger.Burst
			Trigger.Next = now
		end
		if Trigger.CircleStroke then Trigger.CircleStroke.Color = C.Lock end
		if Trigger.Dot then Trigger.Dot.BackgroundColor3 = C.Lock end
		if not active then return end
		if Trigger.Mode == "Semi" and Trigger.Shot == directChar then return end
		if Trigger.Mode == "Burst" and Trigger.Shot == directChar and Trigger.BurstLeft <= 0 then return end
		if now < Trigger.Next then return end
		Trigger.fire()
		Trigger.Shot = directChar
		if Trigger.Mode == "Burst" then Trigger.BurstLeft = math.max(0, Trigger.BurstLeft - 1) end
		Trigger.Next = now + Trigger.Delay / 1000
		return
	end

	if Trigger.CircleStroke then Trigger.CircleStroke.Color = C.Accent end
	if Trigger.Dot then Trigger.Dot.BackgroundColor3 = C.Accent end

	if now - Trigger.LastScan < TRIGGER_SCAN_GAP then return end
	Trigger.LastScan = now

	local result, character = Trigger.acquire(camera)
	if not result then
		Trigger.reset()
		return
	end
	local point = result.Position
	if Trigger.Predict > 0 and character then
		local root = Jump.root(character)
		if root then point = point + root.AssemblyLinearVelocity * Trigger.Predict end
	end
	Trigger.Target = result.Instance
	Trigger.AimPoint = point
	if Trigger.Current ~= character then
		Trigger.Current = character
		Trigger.Shot = nil
		Trigger.BurstLeft = Trigger.Burst
		Trigger.Next = now
	end
	if not active then return end
	if Trigger.Mode == "Semi" and Trigger.Shot == character then return end
	if Trigger.Mode == "Burst" and Trigger.Shot == character and Trigger.BurstLeft <= 0 then return end
	if now < Trigger.Next then return end
	Trigger.fire()
	Trigger.Shot = character
	if Trigger.Mode == "Burst" then Trigger.BurstLeft = math.max(0, Trigger.BurstLeft - 1) end
	Trigger.Next = now + Trigger.Delay / 1000
end

bind(RunService.RenderStepped, Trigger.step)

RunService:BindToRenderStep("KittenTriggerAim", Enum.RenderPriority.Camera.Value + 1, function(dt)
	if not (Trigger.Enabled and Trigger.Smooth) then return end
	local camera = workspace.CurrentCamera
	if not camera then return end
	local point = Trigger.AimPoint
	if not point then
		local target = Trigger.Target
		if target and target.Parent then point = target.Position else return end
	end
	local origin = camera.CFrame.Position
	local delta = point - origin
	if delta.Magnitude < 1 then return end
	local angle = math.deg(math.acos(clamp(camera.CFrame.LookVector:Dot(delta.Unit), -1, 1)))
	if angle < 0.25 then return end
	local desired = CFrame.lookAt(origin, point)
	local alpha = clamp((Trigger.SmoothPower / 100) * dt * 25, 0.06, 1)
	camera.CFrame = camera.CFrame:Lerp(desired, alpha)
end)

do
	section(combatPage, "Trigger Bot")

	Trigger.Circle = create("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(Trigger.Radius * 2, Trigger.Radius * 2),
		BackgroundTransparency = 1,
		Visible = false,
		ZIndex = 4,
	}, screen)
	create("UICorner", { CornerRadius = UDim.new(1, 0) }, Trigger.Circle)
	Trigger.CircleStroke = stroke(Trigger.Circle, C.Accent, 1.5, 0.3)
	Trigger.Dot = create("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(4, 4),
		BackgroundColor3 = C.Accent,
		BorderSizePixel = 0,
		Visible = false,
		ZIndex = 4,
	}, screen)
	corner(Trigger.Dot, 2)

	Trigger.Toggle = makeToggle(combatPage, "Включить Trigger Bot", false, function(v)
		Trigger.Enabled = v
		Trigger.Next = 0
		Trigger.LastScan = 0
		Trigger.reset()
		if v then notify("Trigger", "Trigger Bot включён") end
		Persist.queue()
	end)
	Trigger.ModeDropdown = makeDropdown(combatPage, "Режим", { "Semi", "Burst", "Auto" }, "Semi", function(v)
		Trigger.Mode = v
		Trigger.reset()
		Persist.queue()
	end)
	Trigger.SliderRadius = makeSlider(combatPage, "Радиус поиска", 20, 400, 130, "px", function(v)
		Trigger.Radius = v
		Persist.queue()
	end)
	Trigger.SliderDelay = makeSlider(combatPage, "Пауза между выстрелами", 10, 400, 55, "ms", function(v)
		Trigger.Delay = v
		Persist.queue()
	end)
	Trigger.SliderBurst = makeSlider(combatPage, "Длина очереди", 1, 10, 3, " шт", function(v)
		Trigger.Burst = v
		Persist.queue()
	end)
	Trigger.TeamToggle = makeToggle(combatPage, "Игнорировать союзников", true, function(v)
		Trigger.TeamCheck = v
		Trigger.reset()
		Persist.queue()
	end)

	section(combatPage, "Доводка")
	Trigger.SmoothToggle = makeToggle(combatPage, "Доводка прицела", false, function(v)
		Trigger.Smooth = v
		Persist.queue()
	end)
	Trigger.SliderSmooth = makeSlider(combatPage, "Сила доводки", 5, 100, 45, "%", function(v)
		Trigger.SmoothPower = v
		Persist.queue()
	end)
	Trigger.SliderPredict = makeSlider(combatPage, "Предсказание", 0, 300, 120, "ms", function(v)
		Trigger.Predict = v / 1000
		Persist.queue()
	end)

	section(combatPage, "Активация")
	Trigger.HoldToggle = makeToggle(combatPage, "Только по удержанию", false, function(v)
		Trigger.HoldBind = v
		Trigger.Holding = not v
		Persist.queue()
	end)
	local holdRow = makeButton(combatPage, "Сменить клавишу", function()
		Trigger.Rebinding = true
		Trigger.paintHold()
	end)
	Trigger.HoldLabel = holdRow:FindFirstChildOfClass("TextLabel")
	Trigger.paintHold()

	section(combatPage, "Инфо")
	makeLabel(combatPage, "Каждый кадр проверяется точка под прицелом — попадание по телу стреляет мгновенно. Если прицел рядом, поиск идёт веером лучей по кольцам радиуса, приоритет у головы.\nSemi — один выстрел на цель, Burst — короткая очередь, Auto — непрерывно по паузе. Предсказание сдвигает точку доводки по скорости цели. Круг и точка зеленеют при захвате.")
end

---------------------------------------------------------------------------
-- Skins
---------------------------------------------------------------------------
local Skins = {
	Root = nil,
	Lists = {},
	Selections = {},
	GloveSelections = {},
	GloveFolders = {},
	Enabled = false,
	KnifeEnabled = false,
	KnifeModel = "Skeleton Knife",
	GloveEnabled = false,
	GloveModel = nil,
	Gloves = {},
	Supported = true,
	Hooked = false,
	Modules = {},
	Originals = {},
}

do
	local ex = "Unknown"
	pcall(function()
		if type(identifyexecutor) == "function" then ex = select(1, identifyexecutor()) or "Unknown" end
	end)
	for _, name in ipairs({ "RonixExploit", "Xeno", "Solara" }) do
		if string.find(ex, name, 1, true) then Skins.Supported = false end
	end
end

pcall(function()
	Skins.Root = ReplicatedStorage:FindFirstChild("Assets") and ReplicatedStorage.Assets:FindFirstChild("Skins")
end)

if Skins.Root then
	pcall(function()
		for _, weaponFolder in ipairs(Skins.Root:GetChildren()) do
			local list = {}
			for _, skinFolder in ipairs(weaponFolder:GetChildren()) do
				if skinFolder.Name ~= "" then list[#list + 1] = skinFolder.Name end
			end
			table.sort(list)
			if #list == 0 then list = { "Default" } end
			Skins.Lists[weaponFolder.Name] = list
			Skins.Selections[weaponFolder.Name] = list[1]
		end
		for _, folder in ipairs(Skins.Root:GetChildren()) do
			local n = folder.Name
			local isGlove = (n:match("Glove") or n:match("Gloves") or n == "Hand Wraps")
			local isSideGlove = (n:match("T Glove") or n:match("CT Glove"))
			if isGlove and not isSideGlove then
				Skins.GloveFolders[#Skins.GloveFolders + 1] = folder
			end
		end
	end)
end

local BASE_KNIVES = { "CT Knife", "T Knife", "Knife" }
local KNIFE_MODELS = { "Karambit", "Butterfly Knife", "Flip Knife", "Gut Knife", "M9 Bayonet", "Skeleton Knife", "Stiletto Knife" }
local EXTRA_GLOVES = { "Driver Gloves", "Sports Gloves", "Operator Gloves", "Hand Wraps" }

local function isBaseKnife(w)
	if not w then return false end
	for _, k in ipairs(BASE_KNIVES) do
		if w == k then return true end
	end
	return false
end

local function SafeRequire(module)
	if not module then return nil end
	local ok, result = pcall(function() return require(module) end)
	if ok and type(result) == "table" then return result end
	return nil
end

local function UpdateInventoryNames()
	local invGui = LocalPlayer:FindFirstChild("PlayerGui") and LocalPlayer.PlayerGui:FindFirstChild("MainGui")
	if not invGui then return end
	local gameplay = invGui:FindFirstChild("Gameplay")
	if not gameplay then return end
	local bottom = gameplay:FindFirstChild("Bottom")
	if not bottom then return end
	local inv = bottom:FindFirstChild("Inventory")
	if not inv then return end
	local meleeSlot = inv:FindFirstChild("Melee")
	if not (meleeSlot and Skins.KnifeEnabled) then return end
	local weapon = meleeSlot:FindFirstChild("Weapon")
	if not weapon then return end
	local weaponName = weapon:FindFirstChild("WeaponName")
	if not (weaponName and weaponName:IsA("TextLabel")) then return end
	local model = Skins.KnifeModel
	local sel = Skins.Selections[model]
	local star = utf8.char(9733)
	if type(sel) == "string" and sel ~= "Default" then
		weaponName.Text = star .. " " .. model .. " | " .. sel
	else
		weaponName.Text = star .. " " .. model
	end
end

local function GetWeaponModel()
	local camera = workspace.CurrentCamera
	if not camera then return nil end
	for _, child in ipairs(camera:GetChildren()) do
		if child:IsA("Model") and child.Name ~= "Arms" and child.Name ~= "Arms1" and child.Name ~= "Arms2" and child.Name ~= "Viewmodel" then
			return child
		end
	end
	return nil
end

local function ApplySkin()
	if not Skins.Root then return end
	local weaponModel = GetWeaponModel()
	if not weaponModel then return end
	local own = weaponModel.Name
	local target = own
	local allowed = false
	if isBaseKnife(own) then
		if Skins.KnifeEnabled then
			target = Skins.KnifeModel
			allowed = true
		end
	elseif Skins.Enabled then
		allowed = true
	end
	if not allowed then return end
	local selection = Skins.Selections[target]
	if type(selection) ~= "string" or selection == "Default" then return end
	local weaponFolder = Skins.Root:FindFirstChild(target)
	if not weaponFolder then return end
	local skinFolder = weaponFolder:FindFirstChild(selection)
	if not skinFolder then return end
	local cameraFolder = skinFolder:FindFirstChild("Camera")
	if not cameraFolder then return end
	local factoryNew = cameraFolder:FindFirstChild("Factory New")
	if not factoryNew then return end
	for _, appearance in ipairs(factoryNew:GetChildren()) do
		if appearance:IsA("SurfaceAppearance") then
			local part = weaponModel:FindFirstChild(appearance.Name, true)
			if part and (part:IsA("BasePart") or part:IsA("MeshPart")) then
				for _, old in ipairs(part:GetChildren()) do
					if old:IsA("SurfaceAppearance") then old:Destroy() end
				end
				appearance:Clone().Parent = part
			end
		end
	end
	UpdateInventoryNames()
end

local function ApplyGloves()
	if not Skins.GloveEnabled or not Skins.Root then return end
	local camera = workspace.CurrentCamera
	if not camera then return end
	local armsModel
	for _, child in ipairs(camera:GetChildren()) do
		if child:IsA("Model") and (child.Name:match("Arms") or child:FindFirstChild("Right Arm")) then
			armsModel = child
			break
		end
	end
	if not armsModel then return end
	local leftArm = armsModel:FindFirstChild("Left Arm")
	local rightArm = armsModel:FindFirstChild("Right Arm")
	if not (leftArm and rightArm) then return end
	local leftGlove = leftArm:FindFirstChild("Glove")
	local rightGlove = rightArm:FindFirstChild("Glove")
	if not (leftGlove and rightGlove) then return end
	for _, glovePart in ipairs({ leftGlove, rightGlove }) do
		for _, old in ipairs(glovePart:GetChildren()) do
			if old:IsA("SurfaceAppearance") then old:Destroy() end
		end
	end
	local model = Skins.GloveModel
	if not model then return end
	local selection = Skins.Gloves[model]
	if type(selection) ~= "string" or selection == "Default" then return end
	local gloveFolder = Skins.Root:FindFirstChild(model)
	if not gloveFolder then return end
	local variant = gloveFolder:FindFirstChild(selection)
	if not variant then return end
	local cameraFolder = variant:FindFirstChild("Camera")
	if not cameraFolder then return end
	local factoryNew = cameraFolder:FindFirstChild("Factory New")
	if not factoryNew then return end
	for _, appearance in ipairs(factoryNew:GetChildren()) do
		if appearance:IsA("SurfaceAppearance") then
			appearance:Clone().Parent = leftGlove
			appearance:Clone().Parent = rightGlove
		end
	end
end

local function InitSkinHooks()
	if not Skins.Supported or Skins.Hooked then return end
	pcall(function()
		local db = ReplicatedStorage:FindFirstChild("Database")
		local components = db and db:FindFirstChild("Components")
		local libraries = components and components:FindFirstChild("Libraries")
		local skinModule = libraries and libraries:FindFirstChild("Skins")
		local classes = ReplicatedStorage:FindFirstChild("Classes")
		local weaponComponent = classes and classes:FindFirstChild("WeaponComponent")
		local classFolder = weaponComponent and weaponComponent:FindFirstChild("Classes")
		local viewmodelModule = classFolder and classFolder:FindFirstChild("Viewmodel")
		if not skinModule or not viewmodelModule then return end
		local skinLib = SafeRequire(skinModule)
		local viewmodelLib = SafeRequire(viewmodelModule)
		if not skinLib or not viewmodelLib then return end
		Skins.Modules.Skins = skinLib
		Skins.Modules.Viewmodel = viewmodelLib

		local originalGetCameraModel = skinLib.GetCameraModel
		Skins.Originals.GetCameraModel = originalGetCameraModel
		skinLib.GetCameraModel = function(w, sk, ...)
			if Skins.KnifeEnabled and w and isBaseKnife(w) then
				local ok, result = pcall(originalGetCameraModel, Skins.KnifeModel, Skins.Selections[Skins.KnifeModel] or "Vanilla", ...)
				if ok and result then return result end
			end
			local ok, result = pcall(originalGetCameraModel, w, sk, ...)
			if ok then return result end
			return nil
		end

		local originalGetCharacterModel = skinLib.GetCharacterModel
		Skins.Originals.GetCharacterModel = originalGetCharacterModel
		skinLib.GetCharacterModel = function(w, sk, ...)
			if Skins.KnifeEnabled and w and isBaseKnife(w) then
				local ok, result = pcall(originalGetCharacterModel, Skins.KnifeModel, Skins.Selections[Skins.KnifeModel] or "Vanilla", ...)
				if ok and result then return result end
			end
			local ok, result = pcall(originalGetCharacterModel, w, sk, ...)
			if ok then return result end
			return nil
		end

		local originalViewmodelNew = viewmodelLib.new
		Skins.Originals.ViewmodelNew = originalViewmodelNew
		viewmodelLib.new = function(viewmodelClass, w, sk, ...)
			if Skins.KnifeEnabled and w and isBaseKnife(w) then
				local ok, result = pcall(originalViewmodelNew, viewmodelClass, Skins.KnifeModel, Skins.Selections[Skins.KnifeModel] or "Vanilla", ...)
				if ok and result then return result end
			end
			local ok, result = pcall(originalViewmodelNew, viewmodelClass, w, sk, ...)
			if ok then return result end
			return nil
		end

		if skinLib.GetGloves then
			local originalGetGloves = skinLib.GetGloves
			Skins.Originals.GetGloves = originalGetGloves
			skinLib.GetGloves = function(g, sk)
				if Skins.GloveEnabled and Skins.GloveModel then
					local model = Skins.GloveModel
					local ok, result = pcall(originalGetGloves, model, Skins.Gloves[model] or "Default")
					if ok and result then return result end
				end
				local ok, result = pcall(originalGetGloves, g, sk)
				if ok then return result end
				return nil
			end
		end

		Skins.Hooked = true
	end)
end

---------------------------------------------------------------------------
-- Skins UI
---------------------------------------------------------------------------
local skinHandles, knifeHandles, gloveHandles, skinRows = {}, {}, {}, {}
local skinToggle, knifeToggle, gloveToggle, knifeModelDropdown, gloveModelDropdown

skinPage.Visible = false
local skinSubPages = makeSubTabs(Tabs.Skins.Group, { "Оружие", "Ножи", "Перчатки", "Конфиг" })
local weaponPage = skinSubPages["Оружие"].Scroll
local knifePage = skinSubPages["Ножи"].Scroll
local glovePage = skinSubPages["Перчатки"].Scroll
local configPage = skinSubPages["Конфиг"].Scroll

do
	section(weaponPage, "Скины оружия")

	if not Skins.Root then
		makeLabel(weaponPage, "ReplicatedStorage.Assets.Skins не найден — скинченджер не активен.")
	else
		skinToggle = makeToggle(weaponPage, "Включить скины оружия", false, function(v)
			Skins.Enabled = v
			if v then
				task.spawn(ApplySkin)
				notify("Skins", "Скины оружия включены")
			end
			Persist.queue()
		end)

		makeSearch(weaponPage, "Поиск оружия...", function(query)
			query = query:lower()
			for weapon, r in pairs(skinRows) do
				r.Visible = (query == "" or weapon:lower():find(query, 1, true) ~= nil)
			end
		end)

		local weaponNames = {}
		for weapon in pairs(Skins.Lists) do
			if not table.find(KNIFE_MODELS, weapon) and not table.find(EXTRA_GLOVES, weapon) then
				weaponNames[#weaponNames + 1] = weapon
			end
		end
		table.sort(weaponNames)

		for _, weapon in ipairs(weaponNames) do
			local list = Skins.Lists[weapon]
			if type(list) == "table" and #list > 0 then
				local current = Skins.Selections[weapon]
				if type(current) ~= "string" or not table.find(list, current) then current = list[1] end
				Skins.Selections[weapon] = current
				local handle = makeDropdown(weaponPage, weapon, list, current, function(v)
					Skins.Selections[weapon] = v
					Persist.queue()
				end)
				skinHandles[weapon] = handle
				skinRows[weapon] = handle.Row
			end
		end
	end

	section(knifePage, "Ножи")

	if Skins.Supported then
		knifeToggle = makeToggle(knifePage, "Включить смену ножей", false, function(v)
			Skins.KnifeEnabled = v
			UpdateInventoryNames()
			if v then notify("Skins", "Смена ножей включена") end
			Persist.queue()
		end)
		knifeModelDropdown = makeDropdown(knifePage, "Модель ножа", KNIFE_MODELS, Skins.KnifeModel, function(v)
			Skins.KnifeModel = v
			UpdateInventoryNames()
			Persist.queue()
		end)
		for _, knife in ipairs(KNIFE_MODELS) do
			local list = Skins.Lists[knife]
			if type(list) == "table" and #list > 0 then
				local current = Skins.Selections[knife]
				if type(current) ~= "string" or not table.find(list, current) then current = list[1] end
				Skins.Selections[knife] = current
				knifeHandles[knife] = makeDropdown(knifePage, "Скин: " .. knife, list, current, function(v)
					Skins.Selections[knife] = v
					Persist.queue()
				end)
			end
		end
	else
		makeLabel(knifePage, "Смена ножей недоступна на этом экзекьюторе.")
	end

	section(glovePage, "Перчатки")

	if #Skins.GloveFolders > 0 then
		local gloveModels = {}
		for _, folder in ipairs(Skins.GloveFolders) do
			local list = { "Default" }
			for _, skin in ipairs(folder:GetChildren()) do
				if skin.Name ~= "" then list[#list + 1] = skin.Name end
			end
			Skins.GloveSelections[folder.Name] = list
			Skins.Gloves[folder.Name] = "Default"
			gloveModels[#gloveModels + 1] = folder.Name
		end
		table.sort(gloveModels)
		Skins.GloveModel = gloveModels[1]

		gloveToggle = makeToggle(glovePage, "Включить смену перчаток", false, function(v)
			Skins.GloveEnabled = v
			if v then
				task.spawn(ApplyGloves)
				notify("Skins", "Смена перчаток включена")
			end
			Persist.queue()
		end)
		gloveModelDropdown = makeDropdown(glovePage, "Модель перчаток", gloveModels, gloveModels[1], function(v)
			Skins.GloveModel = v
			Persist.queue()
		end)
		for _, glove in ipairs(gloveModels) do
			local list = Skins.GloveSelections[glove]
			gloveHandles[glove] = makeDropdown(glovePage, "Скин: " .. glove, list, list[1], function(v)
				Skins.Gloves[glove] = v
				Persist.queue()
			end)
		end
	else
		makeLabel(glovePage, "Папки перчаток не найдены.")
	end
end

---------------------------------------------------------------------------
-- Конфиг
---------------------------------------------------------------------------
local CONFIG_DIR = "KittenScript/BloxStrike"
local CONFIG_FILE = CONFIG_DIR .. "/config.json"
local hasFs = type(writefile) == "function" and type(readfile) == "function" and type(isfile) == "function"
local saveToken = 0

local function ensureDir()
	if type(isfolder) == "function" and type(makefolder) == "function" then
		if not isfolder(CONFIG_DIR) then pcall(makefolder, CONFIG_DIR) end
	end
end

local function collectConfig()
	local selections = {}
	for weapon, sel in pairs(Skins.Selections) do
		if type(sel) == "string" and sel ~= "" then selections[weapon] = sel end
	end
	local gloves = {}
	for glove, sel in pairs(Skins.Gloves) do
		if type(sel) == "string" and sel ~= "" then gloves[glove] = sel end
	end
	return {
		version = 10,
		skins = {
			enabled = Skins.Enabled,
			knifeEnabled = Skins.KnifeEnabled,
			knifeModel = Skins.KnifeModel,
			gloveEnabled = Skins.GloveEnabled,
			gloveModel = Skins.GloveModel,
			selections = selections,
			gloves = gloves,
		},
		settings = {
			fovEnabled = Fov.Enabled,
			fovValue = Fov.Value,
			bhopEnabled = Bhop.Enabled,
			bhopMode = Bhop.Mode,
			bhopAir = Bhop.Air,
			bhopAirPower = math.floor(Bhop.AirPower * 100 + 0.5),
			wallsEnabled = Walls.Enabled,
			wallsAmount = math.floor(Walls.Amount * 100 + 0.5),
			wallsKey = Walls.Key.Name,
			fpsEnabled = Fps.Enabled,
			jumpEnabled = Jump.Enabled,
			jumpPower = math.floor(Jump.Power * 100 + 0.5),
			jumpKey = Jump.Key.Name,
			triggerEnabled = Trigger.Enabled,
			triggerRadius = Trigger.Radius,
			triggerDelay = Trigger.Delay,
			triggerMode = Trigger.Mode,
			triggerBurst = Trigger.Burst,
			triggerSmooth = Trigger.Smooth,
			triggerSmoothPower = Trigger.SmoothPower,
			triggerPredict = math.floor(Trigger.Predict * 1000 + 0.5),
			triggerTeamCheck = Trigger.TeamCheck,
			triggerHoldBind = Trigger.HoldBind,
			triggerHoldKey = Trigger.HoldKey.Name,
		},
	}
end

local function saveConfig(silent)
	if not hasFs then
		if not silent then notify("Config", "Экзекьютор без writefile") end
		return false
	end
	local ok, encoded = pcall(function() return HttpService:JSONEncode(collectConfig()) end)
	if not ok or not encoded then return false end
	ensureDir()
	local wrote = pcall(writefile, CONFIG_FILE, encoded)
	if wrote and not silent then notify("Config", "Конфиг сохранён") end
	return wrote
end

local function coerceSkin(value, list)
	if type(value) == "table" then value = value[1] end
	if type(value) ~= "string" or value == "" then return nil end
	if list and not table.find(list, value) then return nil end
	return value
end

local function applyConfig(data)
	if type(data) ~= "table" then return end
	local s = data.skins or {}

	for weapon, raw in pairs(s.selections or {}) do
		local list = Skins.Lists[weapon]
		if type(list) == "table" and #list > 0 then
			local sel = coerceSkin(raw, list) or list[1]
			Skins.Selections[weapon] = sel
			local handle = skinHandles[weapon] or knifeHandles[weapon]
			if handle then pcall(function() handle:Set(sel) end) end
		end
	end
	for glove, raw in pairs(s.gloves or {}) do
		local list = Skins.GloveSelections[glove]
		if type(list) == "table" and #list > 0 then
			local sel = coerceSkin(raw, list) or "Default"
			Skins.Gloves[glove] = sel
			local handle = gloveHandles[glove]
			if handle then pcall(function() handle:Set(sel) end) end
		end
	end

	if type(s.knifeModel) == "string" and table.find(KNIFE_MODELS, s.knifeModel) then
		Skins.KnifeModel = s.knifeModel
		if knifeModelDropdown then pcall(function() knifeModelDropdown:Set(s.knifeModel) end) end
	end
	if type(s.gloveModel) == "string" and Skins.Gloves[s.gloveModel] and gloveModelDropdown then
		Skins.GloveModel = s.gloveModel
		pcall(function() gloveModelDropdown:Set(s.gloveModel) end)
	end

	if skinToggle then skinToggle:Set(s.enabled == true) end
	if knifeToggle then knifeToggle:Set(s.knifeEnabled == true) end
	if gloveToggle then gloveToggle:Set(s.gloveEnabled == true) end

	local st = data.settings or {}
	if type(st.fovValue) == "number" and fovSlider then fovSlider:Set(st.fovValue) end
	if fovToggle then fovToggle:Set(st.fovEnabled == true) end
	if type(st.bhopMode) == "string" and bhopModeDropdown then bhopModeDropdown:Set(st.bhopMode) end
	if type(st.bhopAirPower) == "number" and Bhop.AirSlider then Bhop.AirSlider:Set(clamp(st.bhopAirPower, 105, 250)) end
	if Bhop.AirToggle then Bhop.AirToggle:Set(st.bhopAir == true) end
	if bhopToggle then bhopToggle:Set(st.bhopEnabled == true) end

	if type(st.wallsAmount) == "number" then
		Walls.Amount = clamp(st.wallsAmount, 5, 95) / 100
		if Walls.Slider then pcall(function() Walls.Slider:Set(math.floor(Walls.Amount * 100 + 0.5)) end) end
	end
	if type(st.wallsKey) == "string" then
		local okKey, keyCode = pcall(function() return Enum.KeyCode[st.wallsKey] end)
		if okKey and keyCode then
			Walls.Key = keyCode
			Walls.paint()
		end
	end
	if Walls.Toggle then Walls.Toggle:Set(st.wallsEnabled == true) end

	if Fps.Toggle then Fps.Toggle:Set(st.fpsEnabled == true) end

	if type(st.jumpPower) == "number" then
		Jump.Power = clamp(st.jumpPower, 120, 400) / 100
		if Jump.Slider then pcall(function() Jump.Slider:Set(math.floor(Jump.Power * 100 + 0.5)) end) end
	end
	if type(st.jumpKey) == "string" then
		local okKey, keyCode = pcall(function() return Enum.KeyCode[st.jumpKey] end)
		if okKey and keyCode then
			Jump.Key = keyCode
			Jump.paint()
		end
	end
	if Jump.Toggle then Jump.Toggle:Set(st.jumpEnabled == true) end

	if type(st.triggerRadius) == "number" and Trigger.SliderRadius then
		Trigger.SliderRadius:Set(clamp(st.triggerRadius, 20, 400))
	end
	if type(st.triggerDelay) == "number" and Trigger.SliderDelay then
		Trigger.SliderDelay:Set(clamp(st.triggerDelay, 10, 400))
	end
	if type(st.triggerBurst) == "number" and Trigger.SliderBurst then
		Trigger.SliderBurst:Set(clamp(st.triggerBurst, 1, 10))
	end
	if type(st.triggerMode) == "string" and Trigger.ModeDropdown then
		Trigger.ModeDropdown:Set(st.triggerMode)
		Trigger.Mode = st.triggerMode
	end
	if type(st.triggerSmoothPower) == "number" and Trigger.SliderSmooth then
		Trigger.SliderSmooth:Set(clamp(st.triggerSmoothPower, 5, 100))
	end
	if type(st.triggerPredict) == "number" and Trigger.SliderPredict then
		Trigger.SliderPredict:Set(clamp(st.triggerPredict, 0, 300))
	end
	if Trigger.TeamToggle then Trigger.TeamToggle:Set(st.triggerTeamCheck ~= false) end
	if type(st.triggerHoldKey) == "string" then
		local okKey, keyCode = pcall(function() return Enum.KeyCode[st.triggerHoldKey] end)
		if okKey and keyCode then
			Trigger.HoldKey = keyCode
			Trigger.paintHold()
		end
	end
	if Trigger.HoldToggle then Trigger.HoldToggle:Set(st.triggerHoldBind == true) end
	if Trigger.SmoothToggle then Trigger.SmoothToggle:Set(st.triggerSmooth == true) end
	if Trigger.Toggle then Trigger.Toggle:Set(st.triggerEnabled == true) end

	UpdateInventoryNames()
	task.spawn(ApplySkin)
	task.spawn(ApplyGloves)
end

Persist.queue = function()
	if not (hasFs and Persist.autosave) then return end
	saveToken = saveToken + 1
	local token = saveToken
	task.delay(0.6, function()
		if token == saveToken then pcall(saveConfig, true) end
	end)
end

local function loadConfig(silent)
	if not hasFs then
		if not silent then notify("Config", "Экзекьютор без readfile") end
		return false
	end
	if not isfile(CONFIG_FILE) then
		if not silent then notify("Config", "Файл конфига не найден") end
		return false
	end
	local ok, raw = pcall(readfile, CONFIG_FILE)
	if not ok or not raw or raw == "" then return false end
	local decodedOk, data = pcall(function() return HttpService:JSONDecode(raw) end)
	if not decodedOk or type(data) ~= "table" then
		if not silent then notify("Config", "Конфиг повреждён") end
		return false
	end
	applyConfig(data)
	if not silent then notify("Config", "Конфиг загружен") end
	return true
end

local function resetConfig()
	for weapon, list in pairs(Skins.Lists) do
		local first = list[1]
		Skins.Selections[weapon] = first
		local handle = skinHandles[weapon] or knifeHandles[weapon]
		if handle then
			if first then
				pcall(function() handle:Set(first) end)
			else
				pcall(function() handle:Reset() end)
			end
		end
	end
	for glove in pairs(Skins.GloveSelections) do
		Skins.Gloves[glove] = "Default"
		local handle = gloveHandles[glove]
		if handle then pcall(function() handle:Set("Default") end) end
	end
	if skinToggle then skinToggle:Set(false) end
	if knifeToggle then knifeToggle:Set(false) end
	if gloveToggle then gloveToggle:Set(false) end
	pcall(ApplySkin)
	pcall(ApplyGloves)
	Persist.queue()
	notify("Config", "Настройки сброшены")
end

do
	section(configPage, "Сохранение")

	if hasFs then
		makeButton(configPage, "Save Config", function() saveConfig(false) end)
		makeButton(configPage, "Load Config", function() loadConfig(false) end)
		makeButton(configPage, "Reset All Skins", resetConfig)
		makeToggle(configPage, "Автосохранение", true, function(v)
			Persist.autosave = v
			if v then Persist.queue() end
		end)
		makeLabel(configPage, "Файл: " .. CONFIG_FILE)
	else
		makeLabel(configPage, "Экзекьютор без файловых функций — сохранение недоступно.")
		makeButton(configPage, "Reset All Skins", resetConfig)
	end

	section(configPage, "Инфо")
	makeLabel(configPage, "Скины накатываются на вьюмодель каждые 0.5 с. Нож подменяется на уровне модуля Viewmodel.")
end

task.spawn(function()
	if Skins.Supported then InitSkinHooks() end
	while true do
		pcall(function()
			if Skins.Enabled or Skins.KnifeEnabled then ApplySkin() end
			if Skins.GloveEnabled then ApplyGloves() end
		end)
		task.wait(0.5)
	end
end)

---------------------------------------------------------------------------
-- Курсор
---------------------------------------------------------------------------
local function forceCursor()
	if not gui.Toggled then return end
	if UserInputService.MouseBehavior ~= Enum.MouseBehavior.Default then
		UserInputService.MouseBehavior = Enum.MouseBehavior.Default
	end
	if not UserInputService.MouseIconEnabled then
		UserInputService.MouseIconEnabled = true
	end
end

bind(RunService.RenderStepped, forceCursor)
bind(UserInputService:GetPropertyChangedSignal("MouseBehavior"), forceCursor)

---------------------------------------------------------------------------
-- Меню
---------------------------------------------------------------------------
local function setMenu(state)
	gui.Toggled = state
	if state then
		mini.Visible = false
		main.Visible = true
		mainScale.Scale = 0.95
		tween(mainScale, 0.28, { Scale = 1 })
		syncShadow()
		forceCursor()
	else
		for _, popup in ipairs(table.clone(openPopups)) do pcall(function() popup:Destroy() end) end
		table.clear(openPopups)
		tween(mainScale, 0.18, { Scale = 0.95 })
		task.wait(0.16)
		main.Visible = false
		mini.Visible = true
		syncShadow()
	end
end

mini.MouseButton1Click:Connect(function() setMenu(true) end)
closeButton.MouseButton1Click:Connect(function() setMenu(false) end)

bind(UserInputService.InputBegan, function(input, processed)
	if input.UserInputType == Enum.UserInputType.Keyboard then
		if Walls.Rebinding then
			Walls.Rebinding = false
			if input.KeyCode ~= Enum.KeyCode.Escape then Walls.Key = input.KeyCode end
			Walls.paint()
			Persist.queue()
			return
		end
		if Jump.Rebinding then
			Jump.Rebinding = false
			if input.KeyCode ~= Enum.KeyCode.Escape then Jump.Key = input.KeyCode end
			Jump.paint()
			Persist.queue()
			return
		end
		if Trigger.Rebinding then
			Trigger.Rebinding = false
			if input.KeyCode ~= Enum.KeyCode.Escape then Trigger.HoldKey = input.KeyCode end
			Trigger.paintHold()
			Persist.queue()
			return
		end
		if Trigger.HoldBind and input.KeyCode == Trigger.HoldKey then
			Trigger.Holding = true
		end
	end
	if processed then return end
	if UserInputService:GetFocusedTextBox() then return end
	if input.KeyCode == Enum.KeyCode.RightShift then
		setMenu(not gui.Toggled)
		return
	end
	if input.KeyCode == Walls.Key then
		Walls.set(not Walls.Enabled)
		return
	end
	if input.KeyCode == Jump.Key then
		Jump.set(not Jump.Enabled)
	end
end)

bind(UserInputService.InputEnded, function(input)
	if input.UserInputType == Enum.UserInputType.Keyboard and Trigger.HoldBind and input.KeyCode == Trigger.HoldKey then
		Trigger.Holding = false
	end
end)

task.defer(function()
	task.wait(0.4)
	pcall(loadConfig, true)
end)

---------------------------------------------------------------------------
-- Unload
---------------------------------------------------------------------------
function gui:Unload()
	pcall(saveConfig, true)
	if BhopState.Module and BhopState.Module.SampleInput == BhopState.Wrapper then
		BhopState.Module.SampleInput = BhopState.Original
	end
	local skinLib, viewmodelLib = Skins.Modules.Skins, Skins.Modules.Viewmodel
	if skinLib then
		if Skins.Originals.GetCameraModel then skinLib.GetCameraModel = Skins.Originals.GetCameraModel end
		if Skins.Originals.GetCharacterModel then skinLib.GetCharacterModel = Skins.Originals.GetCharacterModel end
		if Skins.Originals.GetGloves then skinLib.GetGloves = Skins.Originals.GetGloves end
	end
	if viewmodelLib and Skins.Originals.ViewmodelNew then
		viewmodelLib.new = Skins.Originals.ViewmodelNew
	end
	pcall(function() RunService:UnbindFromRenderStep("KittenTriggerAim") end)
	Walls.Rebinding = false
	Jump.Rebinding = false
	Trigger.Rebinding = false
	pcall(Walls.restore)
	pcall(Jump.detach)
	pcall(Air.clear)
	pcall(Fps.restore)
	local camera = workspace.CurrentCamera
	if camera and Fov.Original then camera.FieldOfView = Fov.Original end
	for _, c in ipairs(Connections) do pcall(function() c:Disconnect() end) end
	screen:Destroy()
	if env.KittenScript == gui then env.KittenScript = nil end
end
env.KittenScript = gui

switchTab("Visuals")
notify("KittenScript", "Загружено. RightShift — меню.")
