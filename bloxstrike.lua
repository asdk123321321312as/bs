--[[  KittenScript for Blox Strike
      Camera FOV · Wall Transparency · FPS Boost · BunnyHop + Air Control · High Jump · Aimbot · SkinChanger · Kino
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
local cinemaPage = addTab("Kino", "◉")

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
end

---------------------------------------------------------------------------
-- FPS boost
---------------------------------------------------------------------------
local Fps = { Enabled = false, Store = nil, Toggle = nil, Token = 0 }

local function isKitten(name)
	return name:sub(1, 6) == "Kitten"
end

function Fps.apply()
	if Fps.Store then return end
	local store = {
		effects = {},
		atmosphere = {},
		clouds = {},
		casts = {},
		shadows = Lighting.GlobalShadows,
		softness = Lighting.ShadowSoftness,
		diffuse = Lighting.EnvironmentDiffuseScale,
		specular = Lighting.EnvironmentSpecularScale,
		decoration = workspace.Terrain.Decoration,
		quality = nil,
		detail = nil,
		far = nil,
	}
	for _, obj in ipairs(Lighting:GetChildren()) do
		if obj:IsA("Atmosphere") then
			if not isKitten(obj.Name) then
				store.atmosphere[obj] = { Density = obj.Density, Haze = obj.Haze, Glare = obj.Glare }
				pcall(function()
					obj.Density = 0
					obj.Haze = 0
					obj.Glare = 0
				end)
			end
		elseif obj:IsA("PostEffect") then
			if not isKitten(obj.Name) then
				store.effects[obj] = obj.Enabled
				pcall(function() obj.Enabled = false end)
			end
		elseif obj:IsA("Clouds") then
			store.clouds[obj] = obj.Enabled
			pcall(function() obj.Enabled = false end)
		end
	end
	pcall(function() Lighting.GlobalShadows = false end)
	pcall(function() Lighting.ShadowSoftness = 0 end)
	pcall(function() Lighting.EnvironmentDiffuseScale = 0 end)
	pcall(function() Lighting.EnvironmentSpecularScale = 0 end)
	pcall(function() workspace.Terrain.Decoration = false end)
	pcall(function()
		local ugs = UserSettings():GetService("UserGameSettings")
		store.quality = ugs.SavedQualityLevel
		ugs.SavedQualityLevel = Enum.SavedQualitySetting.QualityLevel1
	end)
	pcall(function()
		local rendering = settings().Rendering
		store.detail = rendering.MeshPartDetailLevel
		rendering.MeshPartDetailLevel = Enum.MeshPartDetailLevel.Level01
	end)
	local camera = workspace.CurrentCamera
	if camera then
		store.far = camera.FarPlane
		pcall(function() camera.FarPlane = 700 end)
	end
	for _, part in ipairs(workspace:GetDescendants()) do
		if part:IsA("BasePart") and part.CastShadow then
			store.casts[part] = true
			part.CastShadow = false
		end
	end
	Fps.Store = store
end

function Fps.restore()
	local store = Fps.Store
	if not store then return end
	Fps.Store = nil
	Fps.Token = Fps.Token + 1
	for obj, enabled in next, store.effects do
		if obj and obj.Parent then pcall(function() obj.Enabled = enabled end) end
	end
	for obj, data in next, store.atmosphere do
		if obj and obj.Parent then
			pcall(function()
				obj.Density = data.Density
				obj.Haze = data.Haze
				obj.Glare = data.Glare
			end)
		end
	end
	for obj, enabled in next, store.clouds do
		if obj and obj.Parent then pcall(function() obj.Enabled = enabled end) end
	end
	for part in next, store.casts do
		if part and part.Parent then pcall(function() part.CastShadow = true end) end
	end
	table.clear(store.casts)
	pcall(function() Lighting.GlobalShadows = store.shadows end)
	pcall(function() Lighting.ShadowSoftness = store.softness end)
	pcall(function() Lighting.EnvironmentDiffuseScale = store.diffuse end)
	pcall(function() Lighting.EnvironmentSpecularScale = store.specular end)
	pcall(function() workspace.Terrain.Decoration = store.decoration end)
	if store.quality then
		pcall(function()
			UserSettings():GetService("UserGameSettings").SavedQualityLevel = store.quality
		end)
	end
	if store.detail then
		pcall(function() settings().Rendering.MeshPartDetailLevel = store.detail end)
	end
	local camera = workspace.CurrentCamera
	if camera and store.far then
		pcall(function() camera.FarPlane = store.far end)
	end
end

function Fps.set(state)
	state = state and true or false
	Fps.Enabled = state
	if Fps.Toggle and Fps.Toggle:Get() ~= state then Fps.Toggle:Set(state) end
	if state then
		Fps.apply()
		Fps.Token = Fps.Token + 1
		local token = Fps.Token
		task.spawn(function()
			while Fps.Enabled and Fps.Token == token do
				task.wait(1)
				if not Fps.Enabled or Fps.Token ~= token then break end
				pcall(function() Lighting.GlobalShadows = false end)
				pcall(function() workspace.Terrain.Decoration = false end)
				local camera = workspace.CurrentCamera
				if camera and camera.FarPlane > 700 then
					pcall(function() camera.FarPlane = 700 end)
				end
				for _, obj in ipairs(Lighting:GetChildren()) do
					if obj:IsA("PostEffect") and obj.Enabled and not isKitten(obj.Name) then
						obj.Enabled = false
					elseif obj:IsA("Atmosphere") and obj.Density ~= 0 and not isKitten(obj.Name) then
						obj.Density = 0
						obj.Haze = 0
						obj.Glare = 0
					end
				end
			end
		end)
	else
		Fps.restore()
	end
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
				if modified.Move and modified.Move.Magnitude > 0.05 then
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
	makeToggle(movePage, "Только на бегу", false, function(v)
		Bhop.MovingOnly = v
		Persist.queue()
	end)
	makeToggle(movePage, "Крауч-джамп", false, function(v)
		Bhop.CrouchJump = v
		Persist.queue()
	end)
	makeToggle(movePage, "Пауза при открытом меню", false, function(v)
		Bhop.PauseWithMenu = v
		Persist.queue()
	end)
end

---------------------------------------------------------------------------
-- Прыжок
---------------------------------------------------------------------------
local Jump = {
	Enabled = false,
	Power = 1.8,
	Key = Enum.KeyCode.B,
	Toggle = nil,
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
end

---------------------------------------------------------------------------
-- Управление в воздухе (LinearVelocity, планарный режим)
---------------------------------------------------------------------------
local Air = { Enabled = false, Power = 1.4, Accel = 45, Speed = 0, Dir = Vector3.zero, Constraint = nil, Attachment = nil, Root = nil }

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
	if not (Bhop.Enabled and Air.Enabled) then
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
	local limit = base * Air.Power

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

	local target = math.min(limit, Air.Speed + Air.Accel * dt)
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

do
	section(movePage, "Разгон в воздухе")
	makeToggle(movePage, "Air Strafe", false, function(v)
		Air.Enabled = v
		if not v then Air.clear() end
		Persist.queue()
	end)
	makeSlider(movePage, "Предел скорости", 105, 260, 140, "%", function(v)
		Air.Power = v / 100
		Persist.queue()
	end)
	makeSlider(movePage, "Сила разгона", 5, 120, 45, "", function(v)
		Air.Accel = v
		Persist.queue()
	end)
end

---------------------------------------------------------------------------
-- Aimbot
---------------------------------------------------------------------------
local AIM_BONES = { "Head", "Neck", "UpperTorso", "Torso", "HumanoidRootPart" }
local aimParams = RaycastParams.new()
aimParams.FilterType = Enum.RaycastFilterType.Exclude
aimParams.IgnoreWater = true

local Aim = {
	Enabled = false,
	Fov = 90,
	Smooth = 16,
	Bone = "Head",
	Predict = 0.08,
	Visible = true,
	TeamCheck = true,
	LastScan = 0,
	MouseAt = 0,
	Target = nil,
	Part = nil,
	Point = nil,
	Circle = nil,
	CircleStroke = nil,
	Dot = nil,
	CircleSize = 0,
	Toggle = nil,
}

local function aimIsAlly(character)
	local myChar = LocalPlayer.Character
	if not myChar or not character then return false end
	local myTeam = LocalPlayer:GetAttribute("Team") or LocalPlayer:GetAttribute("TeamId")
	if myTeam ~= nil then
		local player = Players:GetPlayerFromCharacter(character)
		local otherTeam = player and (player:GetAttribute("Team") or player:GetAttribute("TeamId"))
		if otherTeam ~= nil then return otherTeam == myTeam end
	end
	local mine = myChar:FindFirstChild("CharacterArmor")
	local mineVest = mine ~= nil and mine:FindFirstChild("VestDetails") ~= nil
	local armor = character:FindFirstChild("CharacterArmor")
	local vest = armor ~= nil and armor:FindFirstChild("VestDetails") ~= nil
	return mineVest == vest
end

local function aimPartOf(character)
	for _, name in ipairs(AIM_BONES) do
		if name == Aim.Bone then
			local part = character:FindFirstChild(name)
			if part and part:IsA("BasePart") then return part end
			break
		end
	end
	for _, name in ipairs(AIM_BONES) do
		local part = character:FindFirstChild(name)
		if part and part:IsA("BasePart") then return part end
	end
	return nil
end

local function aimScan(camera)
	local chars = workspace:FindFirstChild("Characters")
	if not chars then return nil end
	local ignore = {}
	if camera then ignore[1] = camera end
	local me = LocalPlayer.Character
	if me then ignore[#ignore + 1] = me end
	aimParams.FilterDescendantsInstances = ignore

	local viewport = camera.ViewportSize
	local center = Vector2.new(viewport.X * 0.5, viewport.Y * 0.5)
	local origin = camera.CFrame.Position
	local best, bestPart, bestDist = nil, nil, Aim.Fov
	local released = (os.clock() - Aim.MouseAt) < 0.14
	local current = Aim.Target

	for _, character in ipairs(chars:GetChildren()) do
		if character ~= me and (character ~= current or released) then
			if character:GetAttribute("Dead") ~= true and not (Aim.TeamCheck and aimIsAlly(character)) then
				local part = aimPartOf(character)
				if part and part.Transparency < 0.95 then
					local screen = camera:WorldToViewportPoint(part.Position)
					if screen.Z > 0 then
						local dist = (Vector2.new(screen.X, screen.Y) - center).Magnitude
						if dist <= bestDist then
							local delta = part.Position - origin
							local result = workspace:Raycast(origin, delta, aimParams)
							if not Aim.Visible or not result or result.Instance:IsDescendantOf(character) then
								best, bestPart, bestDist = character, part, dist
							end
						end
					end
				end
			end
		end
	end
	return best, bestPart
end

RunService:BindToRenderStep("KittenAim", Enum.RenderPriority.Camera.Value + 1, function(dt)
	local showHud = Aim.Enabled and not gui.Toggled
	if Aim.Circle then
		Aim.Circle.Visible = showHud
		Aim.Dot.Visible = showHud
		if showHud and Aim.CircleSize ~= Aim.Fov then
			Aim.CircleSize = Aim.Fov
			Aim.Circle.Size = UDim2.fromOffset(Aim.Fov * 2, Aim.Fov * 2)
		end
	end
	if not Aim.Enabled then return end

	local camera = workspace.CurrentCamera
	if not camera then return end
	if gui.Toggled or GuiService.MenuIsOpen or UserInputService:GetFocusedTextBox() then
		Aim.Target, Aim.Part, Aim.Point = nil, nil, nil
		return
	end

	local now = os.clock()
	if now - Aim.LastScan >= 0.05 then
		Aim.LastScan = now
		local target, part = aimScan(camera)
		Aim.Target, Aim.Part = target, part
	end

	local part = Aim.Part
	if not (part and part.Parent) then
		if Aim.CircleStroke then Aim.CircleStroke.Color = C.Accent end
		if Aim.Dot then Aim.Dot.BackgroundColor3 = C.Accent end
		Aim.Target, Aim.Part, Aim.Point = nil, nil, nil
		return
	end
	if Aim.CircleStroke then Aim.CircleStroke.Color = C.Lock end
	if Aim.Dot then Aim.Dot.BackgroundColor3 = C.Lock end

	local point = part.Position
	if Aim.Predict > 0 and Aim.Target then
		local root = Jump.root(Aim.Target)
		if root then point = point + root.AssemblyLinearVelocity * Aim.Predict end
	end
	Aim.Point = point

	local origin = camera.CFrame.Position
	local delta = point - origin
	if delta.Magnitude < 1 then return end
	local angle = math.deg(math.acos(clamp(camera.CFrame.LookVector:Dot(delta.Unit), -1, 1)))
	if angle < 0.2 then return end

	local desired = CFrame.lookAt(origin, point)
	if Aim.Smooth <= 0 then
		camera.CFrame = desired
	else
		local alpha = clamp((1 - Aim.Smooth / 100) * dt * 60, 0.12, 1)
		camera.CFrame = camera.CFrame:Lerp(desired, alpha)
	end
end)

bind(UserInputService.InputChanged, function(input)
	if Aim.Enabled and input.UserInputType == Enum.UserInputType.MouseMovement then
		Aim.MouseAt = os.clock()
	end
end)

do
	section(combatPage, "Aimbot")

	Aim.Circle = create("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(Aim.Fov * 2, Aim.Fov * 2),
		BackgroundTransparency = 1,
		Visible = false,
		ZIndex = 4,
	}, screen)
	create("UICorner", { CornerRadius = UDim.new(1, 0) }, Aim.Circle)
	Aim.CircleStroke = stroke(Aim.Circle, C.Accent, 1.5, 0.35)
	Aim.Dot = create("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(4, 4),
		BackgroundColor3 = C.Accent,
		BorderSizePixel = 0,
		Visible = false,
		ZIndex = 4,
	}, screen)
	corner(Aim.Dot, 2)

	Aim.Toggle = makeToggle(combatPage, "Включить Aimbot", false, function(v)
		Aim.Enabled = v
		Aim.LastScan = 0
		Aim.Target, Aim.Part, Aim.Point = nil, nil, nil
		if v then notify("Aimbot", "Наводка на голову включена") end
		Persist.queue()
	end)
	makeDropdown(combatPage, "Кость", AIM_BONES, "Head", function(v)
		Aim.Bone = v
		Aim.Target, Aim.Part = nil, nil
		Persist.queue()
	end)
	makeSlider(combatPage, "Радиус захвата", 20, 300, 90, "px", function(v)
		Aim.Fov = v
		Persist.queue()
	end)
	makeSlider(combatPage, "Плавность", 0, 100, 16, "%", function(v)
		Aim.Smooth = v
		Persist.queue()
	end)
	makeSlider(combatPage, "Предсказание", 0, 300, 80, "ms", function(v)
		Aim.Predict = v / 1000
		Persist.queue()
	end)
	makeToggle(combatPage, "Только видимые цели", true, function(v)
		Aim.Visible = v
		Aim.Target, Aim.Part = nil, nil
		Persist.queue()
	end)
	makeToggle(combatPage, "Игнорировать союзников", true, function(v)
		Aim.TeamCheck = v
		Aim.Target, Aim.Part = nil, nil
		Persist.queue()
	end)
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

	if Skins.Root then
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
	end
end

---------------------------------------------------------------------------
-- Kino
---------------------------------------------------------------------------
local SKY_PRESETS = {
	{ name = "Закат", clock = 17.55, tint = Color3.fromRGB(255, 206, 178), sat = 0.28, contrast = 0.12,
	  atmo = Color3.fromRGB(255, 148, 104), density = 0.42, haze = 1.4, textures = true },
	{ name = "Ночь", clock = 0.2, tint = Color3.fromRGB(176, 200, 255), sat = -0.15, contrast = 0.2,
	  atmo = Color3.fromRGB(52, 70, 130), density = 0.5, haze = 2.2, textures = true },
	{ name = "Неон", clock = 2.4, tint = Color3.fromRGB(255, 172, 235), sat = 0.55, contrast = 0.25,
	  atmo = Color3.fromRGB(190, 70, 220), density = 0.35, haze = 0.8, textures = false },
	{ name = "Иней", clock = 6.4, tint = Color3.fromRGB(206, 236, 255), sat = -0.05, contrast = 0.16,
	  atmo = Color3.fromRGB(150, 200, 240), density = 0.3, haze = 2.6, textures = true },
	{ name = "Румянец", clock = 15.2, tint = Color3.fromRGB(255, 232, 244), sat = 0.22, contrast = 0.1,
	  atmo = Color3.fromRGB(255, 186, 214), density = 0.25, haze = 0.6, textures = false },
}

local SKY_TEXTURES = {
	SkyboxBk = "rbxassetid://159454299",
	SkyboxDn = "rbxassetid://159454296",
	SkyboxFt = "rbxassetid://159454293",
	SkyboxLf = "rbxassetid://159454286",
	SkyboxRt = "rbxassetid://159454300",
	SkyboxUp = "rbxassetid://159454288",
}

local Cinema = {
	Enabled = false,
	Glow = false,
	Sky = false,
	Preset = 1,
	Bloom = 0.9,
	Threshold = 0.85,
	DoF = 0,
	Focus = 40,
	Rays = 0.12,
	Saturation = 0.2,
	Contrast = 0.1,
	Smooth = 0.3,
	Bob = 0.3,
	Roll = 0.25,
	Letterbox = false,
	Vignette = false,
	Dust = false,
	Phase = 0,
	BloomFx = nil,
	CC = nil,
	DoFfx = nil,
	RaysFx = nil,
	SkyObj = nil,
	Atmo = nil,
	Hidden = nil,
	Clock = nil,
	DustFx = nil,
	Token = 0,
}

local cinemaControls = {}

local function cinemaFx(class, name)
	local fx = Lighting:FindFirstChild(name)
	if fx and not fx:IsA(class) then
		fx:Destroy()
		fx = nil
	end
	if not fx then
		fx = Instance.new(class)
		fx.Name = name
		fx.Parent = Lighting
	end
	return fx
end

local function cinemaSky()
	if not (Cinema.Enabled and Cinema.Sky) then return end
	if not Cinema.SkyObj then
		Cinema.Hidden = Instance.new("Folder")
		Cinema.Hidden.Name = "KittenHiddenSky"
		Cinema.Hidden.Parent = Lighting
		for _, obj in ipairs(Lighting:GetChildren()) do
			if obj:IsA("Sky") then obj.Parent = Cinema.Hidden end
		end
		local sky = Instance.new("Sky")
		sky.Name = "KittenSky"
		sky.CelestialBodiesShown = true
		sky.StarCount = 3000
		sky.Parent = Lighting
		Cinema.SkyObj = sky
		local atmo = Instance.new("Atmosphere")
		atmo.Name = "KittenAtmo"
		atmo.Decay = Color3.fromRGB(106, 112, 125)
		atmo.Parent = Lighting
		Cinema.Atmo = atmo
		if Cinema.Clock == nil then Cinema.Clock = Lighting.ClockTime end
	end
	local preset = SKY_PRESETS[Cinema.Preset] or SKY_PRESETS[1]
	if preset.textures then
		for prop, id in pairs(SKY_TEXTURES) do
			pcall(function() Cinema.SkyObj[prop] = id end)
		end
	else
		for prop in pairs(SKY_TEXTURES) do
			pcall(function() Cinema.SkyObj[prop] = "" end)
		end
	end
	pcall(function() Lighting.ClockTime = preset.clock end)
	pcall(function()
		Cinema.Atmo.Color = preset.atmo
		Cinema.Atmo.Density = preset.density
		Cinema.Atmo.Haze = preset.haze
		Cinema.Atmo.Glare = 0.3
	end)
end

local function cinemaClearSky()
	if Cinema.SkyObj then pcall(function() Cinema.SkyObj:Destroy() end) end
	if Cinema.Atmo then pcall(function() Cinema.Atmo:Destroy() end) end
	if Cinema.Hidden then
		for _, obj in ipairs(Cinema.Hidden:GetChildren()) do
			obj.Parent = Lighting
		end
		pcall(function() Cinema.Hidden:Destroy() end)
	end
	Cinema.SkyObj, Cinema.Atmo, Cinema.Hidden = nil, nil, nil
	if Cinema.Clock then
		pcall(function() Lighting.ClockTime = Cinema.Clock end)
		Cinema.Clock = nil
	end
end

local function cinemaGlow(active)
	local model = GetWeaponModel()
	if not model then return end
	local glow = model:FindFirstChild("KittenGlow")
	if not active then
		if glow then pcall(function() glow:Destroy() end) end
		local light = model:FindFirstChild("KittenGlowLight", true)
		if light then pcall(function() light:Destroy() end) end
		return
	end
	if glow then return end
	local highlight = Instance.new("Highlight")
	highlight.Name = "KittenGlow"
	highlight.Adornee = model
	highlight.FillColor = Color3.fromRGB(255, 130, 200)
	highlight.OutlineColor = Color3.fromRGB(255, 210, 235)
	highlight.OutlineTransparency = 0.55
	highlight.FillTransparency = 0.55
	highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
	highlight.Parent = model
	local host = model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart")
	if host then
		local light = Instance.new("PointLight")
		light.Name = "KittenGlowLight"
		light.Color = Color3.fromRGB(255, 140, 205)
		light.Range = 12
		light.Brightness = 1.4
		light.Shadows = false
		light.Parent = host
	end
end

local function cinemaDust(active)
	local character = LocalPlayer.Character
	local root = Jump.root(character)
	if not active then
		if Cinema.DustFx then pcall(function() Cinema.DustFx:Destroy() end) end
		Cinema.DustFx = nil
		return
	end
	if not root then return end
	if Cinema.DustFx and Cinema.DustFx.Parent then return end
	local sparkles = Instance.new("Sparkles")
	sparkles.Color = Color3.fromRGB(255, 214, 236)
	sparkles.SparkleSize = 1.1
	sparkles.Parent = root
	Cinema.DustFx = sparkles
end

local function cinemaSync()
	if not Cinema.Enabled then return end
	local bloom = cinemaFx("BloomEffect", "KittenBloom")
	bloom.Intensity = Cinema.Bloom
	bloom.Threshold = Cinema.Threshold
	bloom.Size = 26
	bloom.Enabled = true

	local cc = cinemaFx("ColorCorrectionEffect", "KittenCC")
	cc.Enabled = true
	cc.Saturation = Cinema.Saturation
	cc.Contrast = Cinema.Contrast
	cc.Brightness = 0.02

	local rays = cinemaFx("SunRaysEffect", "KittenRays")
	rays.Intensity = Cinema.Rays
	rays.Spread = 0.9
	rays.Enabled = Cinema.Rays > 0.01

	if Cinema.DoF > 0 then
		local dof = cinemaFx("DepthOfFieldEffect", "KittenDoF")
		dof.FocusDistance = Cinema.Focus
		dof.InFocusRadius = 12
		dof.FarIntensity = Cinema.DoF
		dof.NearIntensity = Cinema.DoF * 0.6
		dof.Enabled = true
	elseif Lighting:FindFirstChild("KittenDoF") then
		Lighting.KittenDoF:Destroy()
	end

	local preset = SKY_PRESETS[Cinema.Preset] or SKY_PRESETS[1]
	if cc then cc.TintColor = preset.tint end
	if Cinema.Enabled and Cinema.Sky then
		cinemaSky()
	else
		cinemaClearSky()
	end
	cinemaGlow(Cinema.Enabled and Cinema.Glow)
	cinemaDust(Cinema.Enabled and Cinema.Dust)
end

local function cinemaClear()
	Cinema.Enabled = false
	Cinema.Token = Cinema.Token + 1
	for _, name in ipairs({ "KittenBloom", "KittenCC", "KittenDoF", "KittenRays" }) do
		local fx = Lighting:FindFirstChild(name)
		if fx then pcall(function() fx:Destroy() end) end
	end
	cinemaClearSky()
	cinemaGlow(false)
	cinemaDust(false)
	Cinema.Letterbox, Cinema.Vignette = false, false
	for _, frame in ipairs(Cinema.Frames or {}) do
		pcall(function() frame:Destroy() end)
	end
	Cinema.Frames = {}
end

local function cinemaSet(state)
	state = state and true or false
	if state == Cinema.Enabled then return end
	if state then
		Cinema.Enabled = true
		cinemaSync()
		Cinema.Token = Cinema.Token + 1
		local token = Cinema.Token
		task.spawn(function()
			while Cinema.Enabled and Cinema.Token == token do
				task.wait(0.2)
				if not Cinema.Enabled or Cinema.Token ~= token then break end
				pcall(cinemaSync)
			end
		end)
	else
		cinemaClear()
	end
	Persist.queue()
end

-- рамка кадра
Cinema.Frames = {}
local function cinemaFrames()
	for _, frame in ipairs(Cinema.Frames) do
		pcall(function() frame:Destroy() end)
	end
	Cinema.Frames = {}
	if not Cinema.Enabled then return end

	if Cinema.Letterbox then
		for _, y in ipairs({ 0, 1 }) do
			local bar = create("Frame", {
				AnchorPoint = Vector2.new(0.5, y),
				Position = UDim2.new(0.5, 0, y, 0),
				Size = UDim2.new(1, 0, 0, 0),
				BackgroundColor3 = Color3.new(0, 0, 0),
				BorderSizePixel = 0,
				ZIndex = 30,
			}, screen)
			tween(bar, 0.3, { Size = UDim2.new(1, 0, 0.09, 0) })
			Cinema.Frames[#Cinema.Frames + 1] = bar
		end
	end

	if Cinema.Vignette then
		local edges = {
			{ UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 0, 90), 90 },
			{ UDim2.new(0, 0, 1, -90), UDim2.new(1, 0, 0, 90), 270 },
			{ UDim2.new(0, 0, 0, 0), UDim2.new(0, 110, 1, 0), 0 },
			{ UDim2.new(1, -110, 0, 0), UDim2.new(0, 110, 1, 0), 180 },
		}
		for _, e in ipairs(edges) do
			local vg = create("Frame", {
				Position = e[1],
				Size = e[2],
				BackgroundColor3 = Color3.new(0, 0, 0),
				BorderSizePixel = 0,
				BackgroundTransparency = 1,
				ZIndex = 29,
			}, screen)
			local grad = create("UIGradient", {
				Rotation = e[3],
				Transparency = NumberSequence.new({
					NumberSequenceKeypoint.new(0, 0.25),
					NumberSequenceKeypoint.new(1, 1),
				}),
			}, vg)
			tween(vg, 0.35, { BackgroundTransparency = 0 })
			Cinema.Frames[#Cinema.Frames + 1] = vg
		end
	end
end

do
	section(cinemaPage, "Быстрый старт")
	makeButton(cinemaPage, "Кино-режим", function()
		Cinema.Glow = true
		Cinema.Sky = true
		Cinema.Preset = 1
		Cinema.Bloom = 1.3
		Cinema.Threshold = 0.7
		Cinema.Saturation = 0.35
		Cinema.Contrast = 0.16
		Cinema.Rays = 0.25
		Cinema.Smooth = 0.4
		Cinema.Bob = 0.4
		Cinema.Roll = 0.3
		Cinema.Letterbox = true
		Cinema.Vignette = true
		Cinema.Dust = true
		for name, ctrl in pairs(cinemaControls) do
			pcall(function() ctrl:Set(true) end)
		end
		cinemaSet(true)
		cinemaFrames()
		notify("Kino", "Кино-режим включён")
	end)

	section(cinemaPage, "Свет")
	cinemaControls.Bloom = makeToggle(cinemaPage, "Свечение", false, function(v)
		Cinema.Enabled = v or Cinema.Enabled
		cinemaSet(v or Cinema.Enabled)
		if not v then
			local fx = Lighting:FindFirstChild("KittenBloom")
			if fx then fx:Destroy() end
		end
	end)
	makeSlider(cinemaPage, "Сила свечения", 10, 300, 90, "%", function(v)
		Cinema.Bloom = v / 100
		cinemaSync()
		Persist.queue()
	end)
	makeSlider(cinemaPage, "Порог свечения", 10, 150, 85, "%", function(v)
		Cinema.Threshold = v / 100
		cinemaSync()
		Persist.queue()
	end)
	makeSlider(cinemaPage, "Глубина резкости", 0, 100, 0, "%", function(v)
		Cinema.DoF = v / 100
		cinemaSync()
		Persist.queue()
	end)
	makeSlider(cinemaPage, "Насыщенность", -50, 100, 20, "%", function(v)
		Cinema.Saturation = v / 100
		cinemaSync()
		Persist.queue()
	end)
	makeSlider(cinemaPage, "Контраст", 0, 100, 10, "%", function(v)
		Cinema.Contrast = v / 100
		cinemaSync()
		Persist.queue()
	end)
	makeSlider(cinemaPage, "Лучи солнца", 0, 100, 12, "%", function(v)
		Cinema.Rays = v / 100
		cinemaSync()
		Persist.queue()
	end)

	section(cinemaPage, "Небо")
	cinemaControls.Sky = makeToggle(cinemaPage, "Кастомное небо", false, function(v)
		Cinema.Sky = v
		cinemaSync()
		Persist.queue()
	end)
	makeDropdown(cinemaPage, "Пресет", { "Закат", "Ночь", "Неон", "Иней", "Румянец" }, "Закат", function(v)
		for index, preset in ipairs(SKY_PRESETS) do
			if preset.name == v then
				Cinema.Preset = index
				break
			end
		end
		cinemaSync()
		Persist.queue()
	end)

	section(cinemaPage, "Оружие")
	cinemaControls.Glow = makeToggle(cinemaPage, "Свечение оружия и ножа", false, function(v)
		Cinema.Glow = v
		cinemaGlow(v)
		Persist.queue()
	end)
	cinemaControls.Dust = makeToggle(cinemaPage, "Пыль вокруг игрока", false, function(v)
		Cinema.Dust = v
		cinemaDust(v)
		Persist.queue()
	end)

	section(cinemaPage, "Камера")
	makeSlider(cinemaPage, "Плавность", 0, 90, 30, "%", function(v)
		Cinema.Smooth = v / 100
		Persist.queue()
	end)
	makeSlider(cinemaPage, "Покачивание", 0, 100, 30, "%", function(v)
		Cinema.Bob = v / 100
		Persist.queue()
	end)
	makeSlider(cinemaPage, "Крен на стрейфе", 0, 100, 25, "%", function(v)
		Cinema.Roll = v / 100
		Persist.queue()
	end)

	section(cinemaPage, "Кадр")
	cinemaControls.Letterbox = makeToggle(cinemaPage, "Письма-полосы", false, function(v)
		Cinema.Letterbox = v
		cinemaFrames()
		Persist.queue()
	end)
	cinemaControls.Vignette = makeToggle(cinemaPage, "Виньетка", false, function(v)
		Cinema.Vignette = v
		cinemaFrames()
		Persist.queue()
	end)
end

local smoothCF = nil

RunService:BindToRenderStep("KittenCam", Enum.RenderPriority.Camera.Value + 2, function(dt)
	if not Cinema.Enabled then
		smoothCF = nil
		return
	end
	if Cinema.Smooth <= 0 and Cinema.Bob <= 0 and Cinema.Roll <= 0 then
		smoothCF = nil
		return
	end
	local camera = workspace.CurrentCamera
	if not camera then return end
	local target = camera.CFrame
	if not smoothCF then
		smoothCF = target
	end
	if Cinema.Smooth > 0 then
		local alpha = clamp((1 - Cinema.Smooth) * dt * 22, 0.03, 1)
		smoothCF = smoothCF:Lerp(target, alpha)
	else
		smoothCF = target
	end
	local cf = smoothCF
	if Cinema.Bob > 0 then
		local t = os.clock()
		cf = cf * CFrame.new(
			math.cos(t * 3.4) * 0.014 * Cinema.Bob,
			math.sin(t * 6.8) * 0.02 * Cinema.Bob,
			0
		)
	end
	if Cinema.Roll > 0 then
		local humanoid = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
		if humanoid and humanoid.MoveDirection.Magnitude > 0.05 then
			local side = camera.CFrame.RightVector:Dot(humanoid.MoveDirection)
			cf = cf * CFrame.Angles(0, 0, -side * math.rad(3.5) * Cinema.Roll)
		end
	end
	camera.CFrame = cf
end)

task.spawn(function()
	while true do
		task.wait(0.1)
		if Cinema.Enabled and Cinema.Glow then
			local model = GetWeaponModel()
			local glow = model and model:FindFirstChild("KittenGlow")
			if glow then
				Cinema.Phase = Cinema.Phase + 0.35
				glow.FillTransparency = 0.4 + (math.sin(Cinema.Phase) + 1) * 0.16
				glow.OutlineTransparency = 0.45 + (math.cos(Cinema.Phase) + 1) * 0.2
			end
		end
	end
end)

bind(LocalPlayer.CharacterAdded, function()
	if Cinema.Enabled and Cinema.Dust then
		task.wait(1)
		cinemaDust(true)
	end
end)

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
		version = 17,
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
			bhopMovingOnly = Bhop.MovingOnly,
			bhopCrouch = Bhop.CrouchJump,
			bhopPause = Bhop.PauseWithMenu,
			airEnabled = Air.Enabled,
			airPower = math.floor(Air.Power * 100 + 0.5),
			airAccel = Air.Accel,
			wallsEnabled = Walls.Enabled,
			wallsAmount = math.floor(Walls.Amount * 100 + 0.5),
			wallsKey = Walls.Key.Name,
			fpsEnabled = Fps.Enabled,
			jumpEnabled = Jump.Enabled,
			jumpPower = math.floor(Jump.Power * 100 + 0.5),
			jumpKey = Jump.Key.Name,
			aimEnabled = Aim.Enabled,
			aimFov = Aim.Fov,
			aimSmooth = Aim.Smooth,
			aimBone = Aim.Bone,
			aimPredict = math.floor(Aim.Predict * 1000 + 0.5),
			aimVisible = Aim.Visible,
			aimTeamCheck = Aim.TeamCheck,
			kinoEnabled = Cinema.Enabled,
			kinoGlow = Cinema.Glow,
			kinoSky = Cinema.Sky,
			kinoPreset = Cinema.Preset,
			kinoBloom = math.floor(Cinema.Bloom * 100 + 0.5),
			kinoThreshold = math.floor(Cinema.Threshold * 100 + 0.5),
			kinoDof = math.floor(Cinema.DoF * 100 + 0.5),
			kinoSat = math.floor(Cinema.Saturation * 100 + 0.5),
			kinoContrast = math.floor(Cinema.Contrast * 100 + 0.5),
			kinoRays = math.floor(Cinema.Rays * 100 + 0.5),
			kinoSmooth = math.floor(Cinema.Smooth * 100 + 0.5),
			kinoBob = math.floor(Cinema.Bob * 100 + 0.5),
			kinoRoll = math.floor(Cinema.Roll * 100 + 0.5),
			kinoLetterbox = Cinema.Letterbox,
			kinoVignette = Cinema.Vignette,
			kinoDust = Cinema.Dust,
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
	if type(st.airPower) == "number" then Air.Power = clamp(st.airPower, 105, 260) / 100 end
	if type(st.airAccel) == "number" then Air.Accel = clamp(st.airAccel, 5, 120) end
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
		if okKey and keyCode then Jump.Key = keyCode end
	end
	if Jump.Toggle then Jump.Toggle:Set(st.jumpEnabled == true) end

	if type(st.aimFov) == "number" then Aim.Fov = clamp(st.aimFov, 20, 300) end
	if type(st.aimSmooth) == "number" then Aim.Smooth = clamp(st.aimSmooth, 0, 100) end
	if type(st.aimPredict) == "number" then Aim.Predict = clamp(st.aimPredict, 0, 300) / 1000 end
	if type(st.aimBone) == "string" and table.find(AIM_BONES, st.aimBone) then Aim.Bone = st.aimBone end
	Aim.Visible = st.aimVisible ~= false
	Aim.TeamCheck = st.aimTeamCheck ~= false
	if Aim.Toggle then Aim.Toggle:Set(st.aimEnabled == true) end

	if type(st.kinoPreset) == "number" then Cinema.Preset = clamp(st.kinoPreset, 1, #SKY_PRESETS) end
	if type(st.kinoBloom) == "number" then Cinema.Bloom = clamp(st.kinoBloom, 10, 300) / 100 end
	if type(st.kinoThreshold) == "number" then Cinema.Threshold = clamp(st.kinoThreshold, 10, 150) / 100 end
	if type(st.kinoDof) == "number" then Cinema.DoF = clamp(st.kinoDof, 0, 100) / 100 end
	if type(st.kinoSat) == "number" then Cinema.Saturation = clamp(st.kinoSat, -50, 100) / 100 end
	if type(st.kinoContrast) == "number" then Cinema.Contrast = clamp(st.kinoContrast, 0, 100) / 100 end
	if type(st.kinoRays) == "number" then Cinema.Rays = clamp(st.kinoRays, 0, 100) / 100 end
	if type(st.kinoSmooth) == "number" then Cinema.Smooth = clamp(st.kinoSmooth, 0, 90) / 100 end
	if type(st.kinoBob) == "number" then Cinema.Bob = clamp(st.kinoBob, 0, 100) / 100 end
	if type(st.kinoRoll) == "number" then Cinema.Roll = clamp(st.kinoRoll, 0, 100) / 100 end
	Cinema.Letterbox = st.kinoLetterbox == true
	Cinema.Vignette = st.kinoVignette == true
	Cinema.Dust = st.kinoDust == true
	Cinema.Glow = st.kinoGlow == true
	Cinema.Sky = st.kinoSky == true
	if st.kinoEnabled == true then
		cinemaSet(true)
		cinemaFrames()
	end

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
	else
		makeButton(configPage, "Reset All Skins", resetConfig)
	end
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
	pcall(function() RunService:UnbindFromRenderStep("KittenAim") end)
	pcall(function() RunService:UnbindFromRenderStep("KittenCam") end)
	Walls.Rebinding = false
	pcall(Walls.restore)
	pcall(Jump.detach)
	pcall(Air.clear)
	pcall(Fps.restore)
	pcall(cinemaClear)
	local camera = workspace.CurrentCamera
	if camera and Fov.Original then camera.FieldOfView = Fov.Original end
	for _, c in ipairs(Connections) do pcall(function() c:Disconnect() end) end
	screen:Destroy()
	if env.KittenScript == gui then env.KittenScript = nil end
end
env.KittenScript = gui

switchTab("Visuals")
notify("KittenScript", "Загружено. RightShift — меню.")
