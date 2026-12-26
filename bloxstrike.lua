--[[  KittenScript for Blox Strike  ·  v4
      ESP · FOV · Smoke · Anti-Flash · FPS Boost · BunnyHop · Skins
      Toggle menu: RightShift

      v4 — анти-детект слой (BAC-8512):
        - хуки ставятся лениво, только при включении фичи
        - обёртки через newcclosure, имена под движок
        - без мусора в getgenv, ScreenGui назван незаметно
        - дым/флеш через родные объекты и CancelFlash
        - лог действий: видно, что было включено перед киком
        - режим "без хуков", стелс-профиль, переустановка после респавна
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local VirtualInputManager = game:GetService("VirtualInputManager")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")
local Lighting = game:GetService("Lighting")
local LocalPlayer = Players.LocalPlayer

local GKEY = "GameClient"
local env = (getgenv and getgenv()) or shared
if env[GKEY] and type(env[GKEY].Unload) == "function" then
	pcall(function() env[GKEY]:Unload() end)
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
	Warn       = Color3.fromRGB(255, 176, 92),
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

-- C-замыкание, чтобы наши функции не выглядели Lua-функциями из чужого скрипта
local function closure(fn)
	if type(newcclosure) == "function" then
		local ok, wrapped = pcall(newcclosure, fn)
		if ok and type(wrapped) == "function" then return wrapped end
	end
	return fn
end

local Persist = { autosave = true, queue = function() end }

---------------------------------------------------------------------------
-- Лог действий (чтобы видеть, что было включено перед киком)
---------------------------------------------------------------------------
local Log = { Lines = {}, Label = nil, Max = 9 }

function Log.add(text)
	local stamp = os.date("%H:%M:%S")
	table.insert(Log.Lines, 1, stamp .. "  " .. tostring(text))
	while #Log.Lines > Log.Max do table.remove(Log.Lines) end
	if Log.Label then
		Log.Label.Text = table.concat(Log.Lines, "\n")
	end
end

---------------------------------------------------------------------------
-- Анти-детект слой
---------------------------------------------------------------------------
local AC = {
	SafeMode     = true,
	Spread       = 180,
	Delay        = 2.0,
	NoHooks      = false,
	RespawnDelay = 1.2,
	Lighting     = true,
	Terrain      = false,
	Settings     = false,   -- UserSettings / settings() — самые палевные
	Ready        = false,
	Stalls       = 0,
	LastBeat     = 0,
	FlashMod     = nil,
}

local function waitLoaded()
	local guard = 0
	while guard < 900 do
		if game:IsLoaded() then
			local pg = LocalPlayer:FindFirstChild("PlayerGui")
			if pg and pg:FindFirstChild("MainGui") then return true end
		end
		guard = guard + 1
		task.wait(0.1)
	end
	return false
end

local function elevate(fn)
	local previous
	pcall(function()
		if type(getthreadidentity) == "function" then previous = getthreadidentity()
		elseif type(getidentity) == "function" then previous = getidentity() end
	end)
	pcall(function() setthreadidentity(2) end)
	local ok, result = pcall(fn)
	if previous then pcall(function() setthreadidentity(previous) end) end
	return ok, result
end

bind(RunService.Heartbeat, function()
	local now = os.clock()
	if AC.LastBeat > 0 then
		local delta = now - AC.LastBeat
		if delta > 0.55 then
			AC.Stalls = AC.Stalls + 1
			if AC.Stalls % 6 == 0 then
				AC.Spread = math.max(60, math.floor(AC.Spread * 0.7))
			end
		end
	end
	AC.LastBeat = now
end)

---------------------------------------------------------------------------
-- ScreenGui (имя незаметное)
---------------------------------------------------------------------------
local gui = { Toggled = true }
local screen = create("ScreenGui", {
	Name = "_HUD",
	ResetOnSpawn = false,
	IgnoreGuiInset = true,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	DisplayOrder = 40,
}, LocalPlayer:WaitForChild("PlayerGui"))

---------------------------------------------------------------------------
-- Уведомления
---------------------------------------------------------------------------
local notifyHolder = create("Frame", {
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -20, 0, 20),
	Size = UDim2.fromOffset(258, 10),
	BackgroundTransparency = 1,
	ZIndex = 40,
}, screen)
create("UIListLayout", { Padding = UDim.new(0, 7), SortOrder = Enum.SortOrder.LayoutOrder }, notifyHolder)

local function notify(titleText, body)
	local card = create("Frame", {
		Size = UDim2.new(1, 0, 0, 56),
		BackgroundColor3 = C.White,
		BackgroundTransparency = 1,
		ZIndex = 41,
	}, notifyHolder)
	corner(card, 14)
	stroke(card, C.Stroke, 1, 0.35)
	create("Frame", { Size = UDim2.new(0, 3, 1, -16), Position = UDim2.fromOffset(0, 8), BackgroundColor3 = C.Accent, BorderSizePixel = 0, ZIndex = 42 }, card)
	local t = create("TextLabel", {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(13, 8),
		Size = UDim2.new(1, -22, 0, 16),
		Font = Enum.Font.GothamBold,
		TextSize = 12,
		TextColor3 = C.AccentDeep,
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = titleText,
		ZIndex = 42,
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
		ZIndex = 42,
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
	ZIndex = 30,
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
	ZIndex = 31,
}, mini)
create("Frame", { Size = UDim2.new(0, 4, 1, -12), Position = UDim2.fromOffset(0, 6), BackgroundColor3 = C.Accent, BorderSizePixel = 0, ZIndex = 31 }, mini)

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
	ZIndex = 29,
}, screen)
corner(shadow, 30)

local main = create("Frame", {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(600, 420),
	BackgroundColor3 = C.BgTop,
	BorderSizePixel = 0,
	ClipsDescendants = true,
	ZIndex = 30,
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
	ZIndex = 31,
}, main)

local header = create("Frame", {
	Size = UDim2.new(1, 0, 0, 58),
	BackgroundTransparency = 1,
	ZIndex = 31,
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
	ZIndex = 32,
}, header)

create("TextLabel", {
	Position = UDim2.fromOffset(23, 34),
	Size = UDim2.new(0, 300, 0, 14),
	BackgroundTransparency = 1,
	Font = Enum.Font.Gotham,
	TextSize = 10,
	TextColor3 = C.Dim,
	TextXAlignment = Enum.TextXAlignment.Left,
	Text = "blox strike   ·   v4   ·   RightShift",
	ZIndex = 32,
}, header)

local closeButton = create("TextButton", {
	AnchorPoint = Vector2.new(1, 0.5),
	Position = UDim2.new(1, -18, 0.5, 0),
	Size = UDim2.fromOffset(28, 28),
	BackgroundColor3 = C.White,
	BackgroundTransparency = 0.2,
	AutoButtonColor = false,
	Text = "",
	ZIndex = 32,
}, header)
corner(closeButton, 10)
stroke(closeButton, C.Stroke, 1, 0.5)
create("Frame", { Size = UDim2.fromOffset(10, 1.7), Position = UDim2.fromOffset(9, 13), Rotation = 45, BackgroundColor3 = C.Text, BorderSizePixel = 0, ZIndex = 33 }, closeButton)
create("Frame", { Size = UDim2.fromOffset(10, 1.7), Position = UDim2.fromOffset(9, 13), Rotation = -45, BackgroundColor3 = C.Text, BorderSizePixel = 0, ZIndex = 33 }, closeButton)

create("Frame", {
	Position = UDim2.fromOffset(18, 58),
	Size = UDim2.new(1, -36, 0, 1),
	BackgroundColor3 = C.Stroke,
	BorderSizePixel = 0,
	BackgroundTransparency = 0.45,
	ZIndex = 31,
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
	ZIndex = 31,
}, main)
corner(sidebar, 14)
create("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, sidebar)
create("UIPadding", { PaddingTop = UDim.new(0, 8), PaddingLeft = UDim.new(0, 7), PaddingRight = UDim.new(0, 7) }, sidebar)

local content = create("Frame", {
	Position = UDim2.fromOffset(178, 72),
	Size = UDim2.new(1, -196, 1, -90),
	BackgroundTransparency = 1,
	ClipsDescendants = true,
	ZIndex = 31,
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
		Size = UDim2.new(1, 0, 0, 34),
		BackgroundColor3 = C.Panel,
		BackgroundTransparency = 0.25,
		AutoButtonColor = false,
		Text = "",
		ZIndex = 32,
	}, sidebar)
	btn.LayoutOrder = #sidebar:GetChildren()
	corner(btn, 10)

	local bar = create("Frame", {
		Size = UDim2.new(0, 3, 1, -16),
		Position = UDim2.fromOffset(0, 8),
		BackgroundColor3 = C.Accent,
		BorderSizePixel = 0,
		BackgroundTransparency = 1,
		ZIndex = 33,
	}, btn)
	corner(bar, 2)

	local icon = create("TextLabel", {
		Position = UDim2.fromOffset(12, 0),
		Size = UDim2.fromOffset(14, 34),
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamBold,
		TextSize = 11,
		TextColor3 = C.Dim,
		TextTransparency = 0.35,
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = iconText,
		ZIndex = 33,
	}, btn)

	local label = create("TextLabel", {
		Position = UDim2.fromOffset(31, 0),
		Size = UDim2.new(1, -37, 1, 0),
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamMedium,
		TextSize = 11,
		TextColor3 = C.Dim,
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = name,
		ZIndex = 33,
	}, btn)

	local group = create("CanvasGroup", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		GroupTransparency = 0,
		Visible = false,
		ZIndex = 32,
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
		ZIndex = 32,
	}, group)
	create("UIListLayout", { Padding = UDim.new(0, 7), SortOrder = Enum.SortOrder.LayoutOrder }, scroll)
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
local espPage = addTab("Players", "✧")
local movePage = addTab("Movement", "⇅")
local bypassPage = addTab("Bypass", "⛨")
local skinPage = addTab("Skins", "✦")
local configPage = addTab("Config", "⌘")

---------------------------------------------------------------------------
-- Элементы UI
---------------------------------------------------------------------------
local function section(parent, text)
	return create("TextLabel", {
		Size = UDim2.new(1, 0, 0, 18),
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamBold,
		TextSize = 10,
		TextColor3 = C.AccentDeep,
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = string.upper(text),
		ZIndex = 33,
	}, parent)
end

local function hint(parent, text)
	return create("TextLabel", {
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		Font = Enum.Font.Gotham,
		TextSize = 10,
		TextColor3 = C.Dim,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextWrapped = true,
		Text = text,
		ZIndex = 33,
	}, parent)
end

local function row(parent, height)
	local r = create("Frame", {
		Size = UDim2.new(1, 0, 0, height or 38),
		BackgroundColor3 = C.Element,
		BackgroundTransparency = 0.15,
		BorderSizePixel = 0,
		ZIndex = 33,
	}, parent)
	corner(r, 12)
	stroke(r, C.Stroke, 1, 0.6)
	return r
end

local function makeToggle(parent, text, default, callback)
	local r = row(parent, 36)
	create("TextLabel", {
		Position = UDim2.fromOffset(14, 0),
		Size = UDim2.new(1, -70, 1, 0),
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamMedium,
		TextSize = 11,
		TextColor3 = C.Text,
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = text,
		ZIndex = 34,
	}, r)
	local pill = create("Frame", {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -13, 0.5, 0),
		Size = UDim2.fromOffset(38, 20),
		BackgroundColor3 = default and C.Accent or C.Off,
		BorderSizePixel = 0,
		ZIndex = 34,
	}, r)
	corner(pill, 10)
	local knob = create("Frame", {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = default and UDim2.new(1, -18, 0.5, 0) or UDim2.new(0, 2, 0.5, 0),
		Size = UDim2.fromOffset(16, 16),
		BackgroundColor3 = C.White,
		BorderSizePixel = 0,
		ZIndex = 35,
	}, pill)
	corner(knob, 8)

	local state = default
	local function paint()
		tween(pill, 0.2, { BackgroundColor3 = state and C.Accent or C.Off })
		tween(knob, 0.2, {
			Position = state and UDim2.new(1, -18, 0.5, 0) or UDim2.new(0, 2, 0.5, 0),
		})
	end

	local clickable = create("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", ZIndex = 36 }, r)
	clickable.MouseButton1Click:Connect(function()
		state = not state
		paint()
		callback(state)
	end)
	return { Set = function(v) state = v paint() callback(v) end, Get = function() return state end }
end

local function makeSlider(parent, text, min, max, default, suffix, callback)
	local r = row(parent, 48)
	create("TextLabel", {
		Position = UDim2.fromOffset(14, 7),
		Size = UDim2.new(1, -72, 0, 15),
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamMedium,
		TextSize = 11,
		TextColor3 = C.Text,
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = text,
		ZIndex = 34,
	}, r)
	local valueLabel = create("TextLabel", {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -13, 7, 0),
		Size = UDim2.fromOffset(62, 15),
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamBold,
		TextSize = 11,
		TextColor3 = C.AccentDeep,
		TextXAlignment = Enum.TextXAlignment.Right,
		Text = tostring(default) .. (suffix or ""),
		ZIndex = 34,
	}, r)

	local track = create("Frame", {
		Position = UDim2.fromOffset(14, 34),
		Size = UDim2.new(1, -28, 0, 5),
		BackgroundColor3 = C.Off,
		BorderSizePixel = 0,
		ZIndex = 34,
	}, r)
	corner(track, 3)
	local fill = create("Frame", {
		Size = UDim2.fromScale((default - min) / (max - min), 1),
		BackgroundColor3 = C.Accent,
		BorderSizePixel = 0,
		ZIndex = 35,
	}, track)
	corner(fill, 3)
	local knob = create("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new((default - min) / (max - min), 0, 0.5, 0),
		Size = UDim2.fromOffset(12, 12),
		BackgroundColor3 = C.White,
		BorderSizePixel = 0,
		ZIndex = 36,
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
	local r = row(parent, 36)
	local label = create("TextLabel", {
		Position = UDim2.fromOffset(14, 0),
		Size = UDim2.new(1, -42, 1, 0),
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamMedium,
		TextSize = 11,
		TextColor3 = C.Text,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Text = title,
		ZIndex = 34,
	}, r)
	local chev = create("Frame", {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -14, 0.5, 0),
		Size = UDim2.fromOffset(10, 6),
		BackgroundTransparency = 1,
		ZIndex = 34,
	}, r)
	create("Frame", { Size = UDim2.fromOffset(6, 1.6), Position = UDim2.fromOffset(0, 2), Rotation = 40, BackgroundColor3 = C.AccentDeep, BorderSizePixel = 0, ZIndex = 35 }, chev)
	create("Frame", { Size = UDim2.fromOffset(6, 1.6), Position = UDim2.fromOffset(5, 2), Rotation = -40, BackgroundColor3 = C.AccentDeep, BorderSizePixel = 0, ZIndex = 35 }, chev)

	local clickable = create("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", ZIndex = 36 }, r)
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

local function makeButton(parent, text, callback, muted)
	local r = row(parent, 32)
	if muted then
		r.BackgroundColor3 = C.Panel
		r.BackgroundTransparency = 0.1
	else
		r.BackgroundColor3 = C.Accent
		r.BackgroundTransparency = 0.08
	end
	local l = create("TextLabel", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamBold,
		TextSize = 11,
		TextColor3 = muted and C.AccentDeep or C.White,
		Text = text,
		ZIndex = 34,
	}, r)
	local clickable = create("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", ZIndex = 35 }, r)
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
	local r = row(parent, 30)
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
		ZIndex = 34,
	}, r)
	box:GetPropertyChangedSignal("Text"):Connect(function()
		onChanged(box.Text)
	end)
	return box
end

local function makeColor(parent, text, default, callback)
	local r = row(parent, 36)
	create("TextLabel", {
		Position = UDim2.fromOffset(14, 0),
		Size = UDim2.new(1, -70, 1, 0),
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamMedium,
		TextSize = 11,
		TextColor3 = C.Text,
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = text,
		ZIndex = 34,
	}, r)
	local swatch = create("Frame", {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -13, 0.5, 0),
		Size = UDim2.fromOffset(40, 20),
		BackgroundColor3 = default,
		BorderSizePixel = 0,
		ZIndex = 34,
	}, r)
	corner(swatch, 6)
	stroke(swatch, C.Stroke, 1, 0.4)

	local clickable = create("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", ZIndex = 36 }, r)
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
		local popupH = 176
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
				local c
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

local function makeSubTabs(host, names)
	local bar = create("Frame", {
		Size = UDim2.new(1, -12, 0, 28),
		BackgroundColor3 = C.Panel,
		BackgroundTransparency = 0.35,
		BorderSizePixel = 0,
		ZIndex = 33,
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
		Position = UDim2.fromOffset(0, 34),
		Size = UDim2.new(1, 0, 1, -34),
		BackgroundTransparency = 1,
		ClipsDescendants = true,
		ZIndex = 33,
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
			ZIndex = 34,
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
			ZIndex = 35,
		}, b)
		local page = create("CanvasGroup", {
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			GroupTransparency = 0,
			Visible = false,
			ZIndex = 34,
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
			ZIndex = 34,
		}, page)
		create("UIListLayout", { Padding = UDim.new(0, 7), SortOrder = Enum.SortOrder.LayoutOrder }, scroll)
		create("UIPadding", { PaddingRight = UDim.new(0, 12), PaddingBottom = UDim.new(0, 16) }, scroll)

		b.MouseButton1Click:Connect(function() show(name) end)
		pages[name] = { Button = b, Label = l, Page = page, Scroll = scroll }
	end

	show(names[1])
	return pages, show
end

---------------------------------------------------------------------------
-- Хелперы персонажа
---------------------------------------------------------------------------
local ROOT_NAMES = { "HumanoidRootPart", "Root", "RootPart", "Hips", "Torso", "UpperTorso", "LowerTorso" }

local function rootOf(character)
	if not character then return nil end
	if character.PrimaryPart then return character.PrimaryPart end
	for _, name in ipairs(ROOT_NAMES) do
		local part = character:FindFirstChild(name)
		if part and part:IsA("BasePart") then return part end
	end
	return nil
end

local function humanoidOf(character)
	return character and character:FindFirstChildOfClass("Humanoid") or nil
end

local function healthOf(character)
	local value = character:GetAttribute("Health")
	if type(value) == "number" then return value end
	local hum = humanoidOf(character)
	return hum and hum.Health or 0
end

local function maxHealthOf(character)
	local value = character:GetAttribute("MaxHealth")
	if type(value) == "number" and value > 0 then return value end
	local hum = humanoidOf(character)
	return hum and hum.MaxHealth or 100
end

local function isAlly(character)
	local myChar = LocalPlayer.Character
	if not myChar or not character then return false end
	local myTeam = LocalPlayer:GetAttribute("Team")
	if myTeam ~= nil then
		local other = character:GetAttribute("Team")
		if other ~= nil then return other == myTeam end
	end
	local mine = myChar:FindFirstChild("CharacterArmor")
	local mineVest = mine ~= nil and mine:FindFirstChild("VestDetails") ~= nil
	local armor = character:FindFirstChild("CharacterArmor")
	local vest = armor ~= nil and armor:FindFirstChild("VestDetails") ~= nil
	return mineVest == vest
end

local function isScoped()
	local playerGui = LocalPlayer:FindFirstChild("PlayerGui")
	if not playerGui then return false end
	local ok, scope = pcall(function() return playerGui.MainGui.Gameplay.Middle.SniperScope end)
	return ok and scope and scope.Visible == true
end

---------------------------------------------------------------------------
-- FOV
---------------------------------------------------------------------------
local Fov = { Enabled = false, Value = 90, Original = nil }
local fovToggle, fovSlider

do
	section(visualPage, "Камера")
	fovToggle = makeToggle(visualPage, "Включить FOV", false, function(v)
		Fov.Enabled = v
		local camera = workspace.CurrentCamera
		if v then
			if camera and not isScoped() then Fov.Original = camera.FieldOfView end
			Log.add("FOV вкл (" .. tostring(Fov.Value) .. ")")
		elseif camera and Fov.Original then
			camera.FieldOfView = Fov.Original
			Log.add("FOV выкл")
		end
		Persist.queue()
	end)
	fovSlider = makeSlider(visualPage, "Значение FOV", 60, 130, 90, "", function(v)
		Fov.Value = v
		Persist.queue()
	end)
	hint(visualPage, "FOV пишется в камеру каждый кадр. Если кикает именно на нём — оставь выключенным.")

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
-- FPS Boost
---------------------------------------------------------------------------
local Fps = {
	Enabled = false, Store = nil, Toggle = nil, Token = 0, Watcher = nil,
	OptLight = true, OptShadow = true, OptFx = true, OptFar = false,
}

local function fpsStrip(inst, store)
	if inst:IsA("BasePart") then
		if Fps.OptShadow and inst.CastShadow then
			store.casts[inst] = true
			inst.CastShadow = false
		end
	elseif inst:IsA("ParticleEmitter") or inst:IsA("Beam") or inst:IsA("Trail")
		or inst:IsA("Smoke") or inst:IsA("Fire") then
		if Fps.OptFx and inst.Enabled then
			store.emitters[inst] = true
			inst.Enabled = false
		end
	elseif inst:IsA("PointLight") or inst:IsA("SpotLight") or inst:IsA("SurfaceLight") then
		if Fps.OptLight and inst.Enabled then
			store.lights[inst] = true
			inst.Enabled = false
		end
	elseif inst:IsA("Sky") and inst.Parent == Lighting then
		store.sky[inst] = true
		inst.Parent = store.skyFolder
	end
end

function Fps.apply()
	if Fps.Store then return end
	local store = {
		effects = {}, atmosphere = {}, clouds = {}, casts = {}, emitters = {},
		lights = {}, mats = {}, sky = {}, skyFolder = nil,
		shadows = Lighting.GlobalShadows,
		softness = Lighting.ShadowSoftness,
		diffuse = Lighting.EnvironmentDiffuseScale,
		specular = Lighting.EnvironmentSpecularScale,
		fogStart = Lighting.FogStart, fogEnd = Lighting.FogEnd,
		decoration = workspace.Terrain.Decoration,
		waveSize = workspace.Terrain.WaterWaveSize,
		waveSpeed = workspace.Terrain.WaterWaveSpeed,
		wind = workspace.GlobalWind,
		quality = nil, detail = nil, far = nil,
	}

	if AC.Lighting then
		for _, obj in ipairs(Lighting:GetChildren()) do
			if obj:IsA("Atmosphere") then
				store.atmosphere[obj] = { Density = obj.Density, Haze = obj.Haze, Glare = obj.Glare }
				pcall(function() obj.Density = 0 obj.Haze = 0 obj.Glare = 0 end)
			elseif obj:IsA("PostEffect") then
				store.effects[obj] = obj.Enabled
				pcall(function() obj.Enabled = false end)
			elseif obj:IsA("Clouds") then
				store.clouds[obj] = obj.Enabled
				pcall(function() obj.Enabled = false end)
			end
		end
		if Fps.OptShadow then
			pcall(function() Lighting.GlobalShadows = false end)
			pcall(function() Lighting.ShadowSoftness = 0 end)
		end
		pcall(function() Lighting.EnvironmentDiffuseScale = 0 end)
		pcall(function() Lighting.EnvironmentSpecularScale = 0 end)
	end
	if AC.Terrain then
		pcall(function() workspace.Terrain.Decoration = false end)
		pcall(function() workspace.Terrain.WaterWaveSize = 0 end)
		pcall(function() workspace.Terrain.WaterWaveSpeed = 0 end)
		pcall(function() workspace.GlobalWind = Vector3.zero end)
	end
	if AC.Settings then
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
	end
	local camera = workspace.CurrentCamera
	if camera and Fps.OptFar then
		store.far = camera.FarPlane
		pcall(function() camera.FarPlane = 500 end)
	end
	local folder = Instance.new("Folder")
	folder.Name = "SkyCache"
	folder.Parent = Lighting
	store.skyFolder = folder
	Fps.Store = store

	local token = Fps.Token
	task.spawn(function()
		local list = workspace:GetDescendants()
		local index, total = 1, #list
		while index <= total do
			if not Fps.Store or Fps.Token ~= token then return end
			local last = math.min(index + AC.Spread, total)
			for i = index, last do
				local inst = list[i]
				if inst and inst.Parent then pcall(fpsStrip, inst, store) end
			end
			index = last + 1
			task.wait()
		end
	end)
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
			pcall(function() obj.Density = data.Density obj.Haze = data.Haze obj.Glare = data.Glare end)
		end
	end
	for obj, enabled in next, store.clouds do
		if obj and obj.Parent then pcall(function() obj.Enabled = enabled end) end
	end
	for part in next, store.casts do
		if part and part.Parent then pcall(function() part.CastShadow = true end) end
	end
	for emitter in next, store.emitters do
		if emitter and emitter.Parent then pcall(function() emitter.Enabled = true end) end
	end
	for light in next, store.lights do
		if light and light.Parent then pcall(function() light.Enabled = true end) end
	end
	for sky in next, store.sky do
		if sky and sky.Parent == store.skyFolder then pcall(function() sky.Parent = Lighting end) end
	end
	if store.skyFolder then pcall(function() store.skyFolder:Destroy() end) end
	pcall(function() Lighting.GlobalShadows = store.shadows end)
	pcall(function() Lighting.ShadowSoftness = store.softness end)
	pcall(function() Lighting.EnvironmentDiffuseScale = store.diffuse end)
	pcall(function() Lighting.EnvironmentSpecularScale = store.specular end)
	pcall(function() workspace.Terrain.Decoration = store.decoration end)
	pcall(function() workspace.Terrain.WaterWaveSize = store.waveSize end)
	pcall(function() workspace.Terrain.WaterWaveSpeed = store.waveSpeed end)
	pcall(function() workspace.GlobalWind = store.wind end)
	if store.quality then
		pcall(function() UserSettings():GetService("UserGameSettings").SavedQualityLevel = store.quality end)
	end
	if store.detail then
		pcall(function() settings().Rendering.MeshPartDetailLevel = store.detail end)
	end
	local camera = workspace.CurrentCamera
	if camera and store.far then pcall(function() camera.FarPlane = store.far end) end
end

function Fps.set(state)
	state = state and true or false
	Fps.Enabled = state
	if Fps.Toggle and Fps.Toggle:Get() ~= state then Fps.Toggle:Set(state) end
	if state then
		Log.add("FPS Boost вкл")
		Fps.apply()
		if not Fps.Watcher then
			Fps.Watcher = workspace.DescendantAdded:Connect(function(desc)
				if Fps.Enabled and Fps.Store then pcall(fpsStrip, desc, Fps.Store) end
			end)
		end
	else
		Log.add("FPS Boost выкл")
		if Fps.Watcher then
			pcall(function() Fps.Watcher:Disconnect() end)
			Fps.Watcher = nil
		end
		Fps.restore()
	end
	Persist.queue()
end

do
	section(visualPage, "Производительность")
	Fps.Toggle = makeToggle(visualPage, "FPS Boost", false, function(v) Fps.set(v) end)
	makeToggle(visualPage, "· правки Lighting", true, function(v) Fps.OptLight = v end)
	makeToggle(visualPage, "· снимать тени", true, function(v) Fps.OptShadow = v end)
	makeToggle(visualPage, "· глушить эффекты", true, function(v) Fps.OptFx = v end)
	makeToggle(visualPage, "· дальняя плоскость", false, function(v) Fps.OptFar = v end)
	hint(visualPage, "Terrain и настройки движка включаются в Bypass — они самые палевные.")
end

---------------------------------------------------------------------------
-- Дым
---------------------------------------------------------------------------
local Smoke = {
	Enabled = false, Parts = {}, Emitters = {}, Guis = {},
	Watcher = nil, Scan = 0, Toggle = nil, Busy = false,
}

local SMOKE_PATTERNS = { "voxelsmoke", "smoke", "дым", "smokegas", "smokegrenade" }
local SMOKE_TEXTURES = { "smoke", "dust", "fog", "cloud" }

local function smokeNameMatch(name)
	local low = string.lower(tostring(name or ""))
	for _, pattern in ipairs(SMOKE_PATTERNS) do
		if string.find(low, pattern, 1, true) then return true end
	end
	return false
end

local function smokeTextureMatch(texture)
	if type(texture) ~= "string" then return false end
	local low = string.lower(texture)
	for _, pattern in ipairs(SMOKE_TEXTURES) do
		if string.find(low, pattern, 1, true) then return true end
	end
	return false
end

local function smokeInScope(inst)
	local node, depth = inst, 0
	while node and node ~= workspace and depth <= 7 do
		if smokeNameMatch(node.Name) then return true end
		node = node.Parent
		depth = depth + 1
	end
	return false
end

function Smoke.strip(inst)
	if inst:IsA("BasePart") then
		if inst.Transparency < 0.99 then
			Smoke.Parts[inst] = inst.Transparency
			inst.Transparency = 1
		end
	elseif inst:IsA("ParticleEmitter") then
		if smokeTextureMatch(inst.Texture) or smokeInScope(inst) then
			if inst.Enabled then Smoke.Emitters[inst] = true inst.Enabled = false end
		end
	elseif inst:IsA("Smoke") or inst:IsA("Fire") or inst:IsA("Beam") or inst:IsA("Trail") then
		if inst.Enabled and smokeInScope(inst) then Smoke.Emitters[inst] = true inst.Enabled = false end
	elseif inst:IsA("BillboardGui") or inst:IsA("SurfaceGui") then
		if inst.Enabled and smokeInScope(inst) then Smoke.Guis[inst] = true inst.Enabled = false end
	end
end

function Smoke.apply()
	Smoke.Scan = Smoke.Scan + 1
	local scan = Smoke.Scan
	task.spawn(function()
		local list = workspace:GetDescendants()
		local index, total = 1, #list
		while index <= total do
			if not Smoke.Enabled or Smoke.Scan ~= scan then return end
			local last = math.min(index + AC.Spread, total)
			for i = index, last do
				local inst = list[i]
				if inst and inst.Parent and smokeInScope(inst) then pcall(Smoke.strip, inst) end
			end
			index = last + 1
			task.wait()
		end
	end)
end

local smokeTick = 0
bind(RunService.Heartbeat, function()
	if not Smoke.Enabled then return end
	smokeTick = smokeTick + 1
	if smokeTick % 2 ~= 0 then return end
	for part in next, Smoke.Parts do
		if part and part.Parent then
			pcall(function() if part.Transparency < 1 then part.Transparency = 1 end end)
		else
			Smoke.Parts[part] = nil
		end
	end
	for emitter in next, Smoke.Emitters do
		if emitter and emitter.Parent then
			pcall(function() if emitter.Enabled then emitter.Enabled = false end end)
		else
			Smoke.Emitters[emitter] = nil
		end
	end
	for g in next, Smoke.Guis do
		if g and g.Parent then
			pcall(function() if g.Enabled then g.Enabled = false end end)
		else
			Smoke.Guis[g] = nil
		end
	end
end)

function Smoke.restore()
	Smoke.Scan = Smoke.Scan + 1
	for part, transparency in next, Smoke.Parts do
		if part and part.Parent then
			pcall(function()
				if part.Transparency > 0.99 then part.Transparency = transparency end
			end)
		end
	end
	for emitter in next, Smoke.Emitters do
		if emitter and emitter.Parent then pcall(function() emitter.Enabled = true end) end
	end
	for g in next, Smoke.Guis do
		if g and g.Parent then pcall(function() g.Enabled = true end) end
	end
	table.clear(Smoke.Parts)
	table.clear(Smoke.Emitters)
	table.clear(Smoke.Guis)
	if Smoke.Watcher then
		pcall(function() Smoke.Watcher:Disconnect() end)
		Smoke.Watcher = nil
	end
end

function Smoke.set(state)
	state = state and true or false
	Smoke.Enabled = state
	if Smoke.Toggle and Smoke.Toggle:Get() ~= state then
		Smoke.Busy = true
		Smoke.Toggle:Set(state)
		Smoke.Busy = false
	end
	if state then
		Log.add("Smoke вкл")
		if not Smoke.Watcher then
			Smoke.Watcher = workspace.DescendantAdded:Connect(function(desc)
				if not Smoke.Enabled then return end
				task.defer(function()
					if Smoke.Enabled and desc.Parent and smokeInScope(desc) then
						pcall(Smoke.strip, desc)
					end
				end)
			end)
		end
		Smoke.apply()
	else
		Log.add("Smoke выкл")
		Smoke.restore()
	end
	Persist.queue()
end

---------------------------------------------------------------------------
-- Анти-флеш (родной CancelFlash + удержание)
---------------------------------------------------------------------------
local Flash = {
	Enabled = false, Frames = {}, Effects = {}, Watcher = nil, LightWatcher = nil,
	Toggle = nil, Busy = false, LastCancel = 0, Native = true,
}

local FLASH_GUIS = { "flashbangeffect", "flashscreenshot", "flashbang", "flash" }
local FLASH_EFFECTS = { "flashbangcolorcorrection", "flashbang", "flash" }

local function flashNameMatch(name, list)
	local low = string.lower(tostring(name or ""))
	for _, pattern in ipairs(list) do
		if string.find(low, pattern, 1, true) then return true end
	end
	return false
end

local function flashActive()
	local pg = LocalPlayer:FindFirstChild("PlayerGui")
	if pg then
		for _, n in ipairs(FLASH_GUIS) do
			local obj = pg:FindFirstChild(n, true)
			if obj and obj:IsA("ScreenGui") and obj.Enabled then return true end
		end
	end
	local cc = Lighting:FindFirstChild("FlashbangColorCorrection")
	if cc and cc:IsA("ColorCorrectionEffect") and cc.Enabled and cc.Brightness > 0.05 then
		return true
	end
	return false
end

local function findFlashModule()
	if AC.FlashMod then return AC.FlashMod end
	local components = ReplicatedStorage:FindFirstChild("Components")
	local common = components and components:FindFirstChild("Common")
	local vfx = common and common:FindFirstChild("VFXLibary")
	local mod = vfx and vfx:FindFirstChild("FlashEffect")
	if mod then
		local ok, lib = pcall(require, mod)
		if ok and type(lib) == "table" and type(lib.CancelFlash) == "function" then
			AC.FlashMod = lib
			return lib
		end
	end
	return nil
end

function Flash.strip(inst)
	if inst:IsA("GuiObject") then
		if inst:IsDescendantOf(screen) then return end
		if flashNameMatch(inst.Name, FLASH_GUIS) then
			Flash.Frames[inst] = true
			pcall(function()
				if inst:IsA("ImageLabel") or inst:IsA("ImageButton") then inst.ImageTransparency = 1 end
				inst.BackgroundTransparency = 1
			end)
		end
	elseif inst:IsA("ColorCorrectionEffect") then
		if flashNameMatch(inst.Name, FLASH_EFFECTS) then
			Flash.Effects[inst] = { Enabled = inst.Enabled, Brightness = inst.Brightness }
			pcall(function() inst.Enabled = false inst.Brightness = 0 end)
		end
	end
end

function Flash.scan()
	local pg = LocalPlayer:FindFirstChild("PlayerGui")
	if pg then
		for _, inst in ipairs(pg:GetDescendants()) do
			if inst:IsA("GuiObject") or inst:IsA("ColorCorrectionEffect") then
				pcall(Flash.strip, inst)
			end
		end
	end
	for _, inst in ipairs(Lighting:GetChildren()) do
		if inst:IsA("ColorCorrectionEffect") and flashNameMatch(inst.Name, FLASH_EFFECTS) then
			pcall(Flash.strip, inst)
		end
	end
end

bind(RunService.RenderStepped, function()
	if not Flash.Enabled then return end
	for obj in next, Flash.Frames do
		if obj and obj.Parent then
			pcall(function()
				if obj:IsA("ImageLabel") or obj:IsA("ImageButton") then
					if obj.ImageTransparency < 0.99 then obj.ImageTransparency = 1 end
				end
				if obj.BackgroundTransparency < 0.99 then obj.BackgroundTransparency = 1 end
			end)
		else
			Flash.Frames[obj] = nil
		end
	end
	for effect in next, Flash.Effects do
		if effect and effect.Parent then
			if effect.Enabled then effect.Enabled = false end
			if effect.Brightness > 0 then effect.Brightness = 0 end
		else
			Flash.Effects[effect] = nil
		end
	end
end)

bind(RunService.Heartbeat, function()
	if not (Flash.Enabled and Flash.Native) then return end
	local now = os.clock()
	if now - Flash.LastCancel < 0.15 then return end
	if not flashActive() then return end
	Flash.LastCancel = now
	local lib = findFlashModule()
	if lib then elevate(lib.CancelFlash) end
end)

function Flash.restore()
	for effect, data in next, Flash.Effects do
		if effect and effect.Parent then
			pcall(function()
				effect.Enabled = data.Enabled
				effect.Brightness = data.Brightness
			end)
		end
	end
	table.clear(Flash.Effects)
	table.clear(Flash.Frames)
	if Flash.Watcher then
		pcall(function() Flash.Watcher:Disconnect() end)
		Flash.Watcher = nil
	end
	if Flash.LightWatcher then
		pcall(function() Flash.LightWatcher:Disconnect() end)
		Flash.LightWatcher = nil
	end
end

function Flash.set(state)
	state = state and true or false
	Flash.Enabled = state
	if Flash.Toggle and Flash.Toggle:Get() ~= state then
		Flash.Busy = true
		Flash.Toggle:Set(state)
		Flash.Busy = false
	end
	if state then
		Log.add("Flash вкл")
		if not Flash.Watcher then
			local pg = LocalPlayer:FindFirstChild("PlayerGui")
			if pg then
				Flash.Watcher = pg.DescendantAdded:Connect(function(desc)
					if not Flash.Enabled then return end
					task.defer(function()
						if Flash.Enabled then pcall(Flash.strip, desc) end
					end)
				end)
			end
		end
		if not Flash.LightWatcher then
			Flash.LightWatcher = Lighting.DescendantAdded:Connect(function(desc)
				if not Flash.Enabled then return end
				if desc:IsA("ColorCorrectionEffect") then
					task.defer(function()
						if Flash.Enabled then pcall(Flash.strip, desc) end
					end)
				end
			end)
		end
		Flash.scan()
	else
		Log.add("Flash выкл")
		Flash.restore()
	end
	Persist.queue()
end

do
	section(visualPage, "Эффекты")
	Smoke.Toggle = makeToggle(visualPage, "Убрать дым", false, function(v)
		if not Smoke.Busy then Smoke.set(v) end
	end)
	Flash.Toggle = makeToggle(visualPage, "Анти-флеш", false, function(v)
		if not Flash.Busy then Flash.set(v) end
	end)
	makeToggle(visualPage, "· через CancelFlash игры", true, function(v)
		Flash.Native = v
		Persist.queue()
	end)
	hint(visualPage, "CancelFlash — родной вызов игры, самый безопасный путь. Прозрачность держится как страховка.")
end

---------------------------------------------------------------------------
-- ESP
---------------------------------------------------------------------------
local Esp = {
	Enabled = false, Box = true, Name = true, Health = true, Distance = true,
	Skeleton = false, TeamCheck = true, MaxDist = 700, Thickness = 1,
	Enemy = Color3.fromRGB(255, 92, 132), Ally = Color3.fromRGB(96, 226, 132),
	Cache = {}, Toggle = nil, HasDrawing = false, FramesGui = nil,
}

do
	local ok = pcall(function()
		local probe = Drawing.new("Square")
		probe.Visible = false
		probe:Remove()
	end)
	Esp.HasDrawing = ok
end

if not Esp.HasDrawing then
	Esp.FramesGui = create("ScreenGui", {
		Name = "_HUD2",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		DisplayOrder = 39,
	}, LocalPlayer:WaitForChild("PlayerGui"))
end

local function newDraw(kind)
	local ok, obj = pcall(function() return Drawing.new(kind) end)
	if ok and obj then return obj end
	return nil
end

local function buildDrawingVisual()
	local v = { Lines = {} }
	v.Box = newDraw("Square")
	if v.Box then v.Box.Thickness = 1 v.Box.Filled = false v.Box.Visible = false end
	v.HealthBg = newDraw("Square")
	if v.HealthBg then
		v.HealthBg.Filled = true
		v.HealthBg.Color = Color3.fromRGB(20, 12, 18)
		v.HealthBg.Visible = false
	end
	v.Health = newDraw("Square")
	if v.Health then v.Health.Filled = true v.Health.Visible = false end
	v.Name = newDraw("Text")
	if v.Name then
		v.Name.Size = 13 v.Name.Center = true v.Name.Outline = true
		v.Name.OutlineColor = Color3.fromRGB(20, 10, 16) v.Name.Visible = false
	end
	v.Dist = newDraw("Text")
	if v.Dist then
		v.Dist.Size = 12 v.Dist.Center = true v.Dist.Outline = true
		v.Dist.OutlineColor = Color3.fromRGB(20, 10, 16) v.Dist.Visible = false
	end
	for i = 1, 10 do
		local l = newDraw("Line")
		if l then l.Thickness = 1 l.Visible = false v.Lines[i] = l end
	end
	return v
end

local function buildFrameVisual()
	local v = { Frames = true }
	local box = create("Frame", { BackgroundTransparency = 1, BorderSizePixel = 0, Visible = false, ZIndex = 2 }, Esp.FramesGui)
	stroke(box, Esp.Enemy, 1, 0)
	v.Box = box
	v.Name = create("TextLabel", {
		BackgroundTransparency = 1, Font = Enum.Font.GothamBold, TextSize = 13,
		TextColor3 = Esp.Enemy, TextStrokeTransparency = 0.2, TextStrokeColor3 = Color3.fromRGB(20, 10, 16),
		Size = UDim2.new(0, 160, 0, 14), Visible = false, ZIndex = 3,
	}, Esp.FramesGui)
	v.Dist = create("TextLabel", {
		BackgroundTransparency = 1, Font = Enum.Font.Gotham, TextSize = 12,
		TextColor3 = Color3.fromRGB(255, 240, 246), TextStrokeTransparency = 0.2,
		TextStrokeColor3 = Color3.fromRGB(20, 10, 16),
		Size = UDim2.new(0, 120, 0, 13), Visible = false, ZIndex = 3,
	}, Esp.FramesGui)
	v.Health = create("Frame", { BackgroundColor3 = Esp.Ally, BorderSizePixel = 0, Visible = false, ZIndex = 3 }, Esp.FramesGui)
	return v
end

local function hideVisual(v)
	if not v then return end
	if v.Frames then
		for _, o in ipairs({ v.Box, v.Name, v.Dist, v.Health }) do
			if o then o.Visible = false end
		end
	else
		for _, o in ipairs({ v.Box, v.HealthBg, v.Health, v.Name, v.Dist }) do
			if o then o.Visible = false end
		end
		for _, l in ipairs(v.Lines) do l.Visible = false end
	end
end

local function destroyVisual(v)
	if not v then return end
	if v.Frames then
		for _, o in ipairs({ v.Box, v.Name, v.Dist, v.Health }) do
			if o then pcall(function() o:Destroy() end) end
		end
	else
		for _, o in ipairs({ v.Box, v.HealthBg, v.Health, v.Name, v.Dist }) do
			if o then pcall(function() o:Remove() end) end
		end
		for _, l in ipairs(v.Lines) do pcall(function() l:Remove() end) end
	end
end

local SKELETON_PAIRS = {
	{ "Head", "UpperTorso" }, { "Head", "Torso" },
	{ "UpperTorso", "LeftUpperArm" }, { "UpperTorso", "RightUpperArm" },
	{ "UpperTorso", "LowerTorso" }, { "Torso", "Left Arm" }, { "Torso", "Right Arm" },
	{ "LowerTorso", "LeftUpperLeg" }, { "LowerTorso", "RightUpperLeg" },
	{ "Torso", "Left Leg" }, { "Torso", "Right Leg" },
}

local function espVisualFor(character)
	local v = Esp.Cache[character]
	if v then return v end
	v = Esp.HasDrawing and buildDrawingVisual() or buildFrameVisual()
	Esp.Cache[character] = v
	return v
end

local function espRender()
	local camera = workspace.CurrentCamera
	if not camera then return end
	local chars = workspace:FindFirstChild("Characters")
	if not chars then return end

	local origin = camera.CFrame.Position
	local alive = {}

	for _, character in ipairs(chars:GetChildren()) do
		local player = Players:GetPlayerFromCharacter(character)
		local isPlayerChar = player ~= nil and player ~= LocalPlayer
		if not isPlayerChar and character:GetAttribute("CharacterType") == "PlayerCustomCharacter" then
			local owner = character:GetAttribute("Owner") or character:GetAttribute("Player")
			isPlayerChar = type(owner) == "number" or owner ~= nil
		end

		if isPlayerChar
			and character:GetAttribute("Dead") ~= true
			and character:GetAttribute("IsSpectating") ~= true then
			local head = character:FindFirstChild("Head")
			local root = rootOf(character)
			local hp = healthOf(character)
			if head and head:IsA("BasePart") and root and hp > 0 then
				local dist = (root.Position - origin).Magnitude
				if dist <= Esp.MaxDist and not (Esp.TeamCheck and isAlly(character)) then
					local headScreen, headOn = camera:WorldToViewportPoint(head.Position)
					local footScreen, footOn = camera:WorldToViewportPoint(root.Position - Vector3.new(0, 2.4, 0))
					if headOn and footOn then
						local height = math.abs(footScreen.Y - headScreen.Y)
						if height > 6 then
							alive[character] = true
							local color = (Esp.TeamCheck and isAlly(character)) and Esp.Ally or Esp.Enemy
							local width = clamp(height * 0.45, 8, 220)
							local x = headScreen.X - width * 0.5
							local y = headScreen.Y
							local label = player and (player.DisplayName ~= "" and player.DisplayName or player.Name) or "bot"
							local v = espVisualFor(character)

							if v.Frames then
								if Esp.Box then
									v.Box.Visible = true
									v.Box.Position = UDim2.fromOffset(x, y)
									v.Box.Size = UDim2.fromOffset(width, height)
									local st = v.Box:FindFirstChildOfClass("UIStroke")
									if st then st.Color = color end
								else
									v.Box.Visible = false
								end
								v.Name.Visible = Esp.Name
								if Esp.Name then
									v.Name.Text = label
									v.Name.TextColor3 = color
									v.Name.Position = UDim2.fromOffset(x + width * 0.5 - 80, y - 15)
								end
								v.Dist.Visible = Esp.Distance
								if Esp.Distance then
									v.Dist.Text = string.format("%d m", math.floor(dist))
									v.Dist.Position = UDim2.fromOffset(x + width * 0.5 - 60, y + height + 2)
								end
								v.Health.Visible = Esp.Health
								if Esp.Health then
									v.Health.Position = UDim2.fromOffset(x - 5, y)
									v.Health.Size = UDim2.fromOffset(3, height * clamp(hp / maxHealthOf(character), 0, 1))
									v.Health.BackgroundColor3 = color
								end
							else
								if Esp.Box and v.Box then
									v.Box.Visible = true
									v.Box.Position = Vector2.new(x, y)
									v.Box.Size = Vector2.new(width, height)
									v.Box.Color = color
									v.Box.Thickness = Esp.Thickness
								elseif v.Box then
									v.Box.Visible = false
								end
								if Esp.Name and v.Name then
									v.Name.Visible = true
									v.Name.Text = label
									v.Name.Color = color
									v.Name.Position = Vector2.new(headScreen.X, y - 15)
								elseif v.Name then
									v.Name.Visible = false
								end
								if Esp.Distance and v.Dist then
									v.Dist.Visible = true
									v.Dist.Text = string.format("%d m", math.floor(dist))
									v.Dist.Color = Color3.fromRGB(255, 236, 244)
									v.Dist.Position = Vector2.new(headScreen.X, y + height + 2)
								elseif v.Dist then
									v.Dist.Visible = false
								end
								if Esp.Health and v.Health and v.HealthBg then
									local ratio = clamp(hp / maxHealthOf(character), 0, 1)
									local barH = height * ratio
									v.HealthBg.Visible = true
									v.HealthBg.Position = Vector2.new(x - 6, y)
									v.HealthBg.Size = Vector2.new(4, height)
									v.Health.Visible = true
									v.Health.Position = Vector2.new(x - 6, y + height - barH)
									v.Health.Size = Vector2.new(4, barH)
									v.Health.Color = color
								else
									if v.Health then v.Health.Visible = false end
									if v.HealthBg then v.HealthBg.Visible = false end
								end
								if Esp.Skeleton and v.Lines then
									local index = 1
									for _, pair in ipairs(SKELETON_PAIRS) do
										local a = character:FindFirstChild(pair[1])
										local b = character:FindFirstChild(pair[2])
										local line = v.Lines[index]
										if line then
											if a and b and a:IsA("BasePart") and b:IsA("BasePart") then
												local sa, oka = camera:WorldToViewportPoint(a.Position)
												local sb, okb = camera:WorldToViewportPoint(b.Position)
												if oka and okb then
													line.Visible = true
													line.From = Vector2.new(sa.X, sa.Y)
													line.To = Vector2.new(sb.X, sb.Y)
													line.Color = color
													line.Thickness = Esp.Thickness
												else
													line.Visible = false
												end
											else
												line.Visible = false
											end
											index = index + 1
										end
									end
									for i = index, #v.Lines do v.Lines[i].Visible = false end
								elseif v.Lines then
									for _, l in ipairs(v.Lines) do l.Visible = false end
								end
							end
						end
					end
				end
			end
		end
	end

	for character, v in pairs(Esp.Cache) do
		if not alive[character] then
			hideVisual(v)
			if not character.Parent then
				destroyVisual(v)
				Esp.Cache[character] = nil
			end
		end
	end
end

bind(RunService.RenderStepped, function()
	if not (Esp.Enabled and AC.Ready) then return end
	pcall(espRender)
end)

function Esp.set(state)
	state = state and true or false
	Esp.Enabled = state
	if Esp.Toggle and Esp.Toggle:Get() ~= state then Esp.Toggle:Set(state) end
	if state then
		Log.add("ESP вкл")
	else
		Log.add("ESP выкл")
		for character, v in pairs(Esp.Cache) do
			destroyVisual(v)
			Esp.Cache[character] = nil
		end
		table.clear(Esp.Cache)
	end
	Persist.queue()
end

do
	section(espPage, "ESP по игрокам")
	Esp.Toggle = makeToggle(espPage, "Включить ESP", false, function(v) Esp.set(v) end)
	makeToggle(espPage, "Рамка", true, function(v) Esp.Box = v Persist.queue() end)
	makeToggle(espPage, "Ник", true, function(v) Esp.Name = v Persist.queue() end)
	makeToggle(espPage, "Здоровье", true, function(v) Esp.Health = v Persist.queue() end)
	makeToggle(espPage, "Дистанция", true, function(v) Esp.Distance = v Persist.queue() end)
	makeToggle(espPage, "Скелет", false, function(v) Esp.Skeleton = v Persist.queue() end)
	makeToggle(espPage, "Только враги", true, function(v) Esp.TeamCheck = v Persist.queue() end)
	makeSlider(espPage, "Макс. дистанция", 50, 2000, 700, "m", function(v) Esp.MaxDist = v Persist.queue() end)
	makeSlider(espPage, "Толщина линий", 1, 4, 1, "px", function(v) Esp.Thickness = v Persist.queue() end)
	makeColor(espPage, "Цвет врагов", Color3.fromRGB(255, 92, 132), function(c) Esp.Enemy = c Persist.queue() end)
	makeColor(espPage, "Цвет союзников", Color3.fromRGB(96, 226, 132), function(c) Esp.Ally = c Persist.queue() end)
	section(espPage, "Обслуживание")
	makeButton(espPage, "Сбросить отрисовку", function()
		for character, v in pairs(Esp.Cache) do
			destroyVisual(v)
			Esp.Cache[character] = nil
		end
		table.clear(Esp.Cache)
		Log.add("ESP: отрисовка сброшена")
	end, true)
	hint(espPage, "ESP ничего не пишет в игру — только читает позиции и рисует поверх. Самый безопасный раздел.")
end

---------------------------------------------------------------------------
-- BunnyHop (хук ставится только при включении)
---------------------------------------------------------------------------
local Bhop = { Enabled = false, Mode = "Auto", Delay = 0, Hooked = false, Installing = false }
local BhopState = { Module = nil, Buttons = nil, Original = nil, Wrapper = nil, LastDown = false, GroundSince = nil }
local bhopToggle, bhopModeDropdown

local function bhopAllowed(character)
	if not Bhop.Enabled then return false end
	if GuiService.MenuIsOpen then return false end
	if UserInputService:GetFocusedTextBox() then return false end
	if LocalPlayer:GetAttribute("IsPlayerChatting") == true then return false end
	if not character or character.IsDestroyed then return false end
	if character.Character ~= LocalPlayer.Character then return false end
	return true
end

local function installBhop()
	if BhopState.Wrapper then return true end
	if AC.NoHooks then return false end
	local ok = pcall(function()
		local classes = ReplicatedStorage:FindFirstChild("Classes")
		local movement = ReplicatedStorage:FindFirstChild("MovementV2")
		assert(classes and movement, "modules missing")
		local module = require(classes:FindFirstChild("Character"))
		local buttons = require(movement:FindFirstChild("Buttons"))
		assert(type(module.SampleInput) == "function", "SampleInput missing")
		BhopState.Module, BhopState.Buttons = module, buttons
		BhopState.Original = module.SampleInput
		BhopState.Wrapper = closure(function(character, context, ...)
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
				if not wants then
					BhopState.LastDown = BhopState.Buttons.has(input.Buttons, BhopState.Buttons.Jump)
					return input
				end
				local jump = state.OnGround == true and not BhopState.LastDown
					and BhopState.GroundSince ~= nil
					and (now - BhopState.GroundSince) >= (Bhop.Delay / 1000)
				local modified = table.clone(input)
				modified.Buttons = BhopState.Buttons.with(input.Buttons, BhopState.Buttons.Jump, jump)
				BhopState.LastDown = jump
				if modified.Move and modified.Move.Magnitude > 0.05 then
					modified.Move = modified.Move * 1.6
				end
				return modified
			end)
			if success then return result end
			return input
		end)
		module.SampleInput = BhopState.Wrapper
	end)
	return ok
end

local function removeBhopHook()
	if BhopState.Module and BhopState.Module.SampleInput == BhopState.Wrapper then
		pcall(function() BhopState.Module.SampleInput = BhopState.Original end)
	end
	BhopState.Wrapper, BhopState.Original, BhopState.Module, BhopState.Buttons = nil, nil, nil, nil
	Bhop.Hooked = false
end

bind(RunService.Heartbeat, function()
	if not Bhop.Enabled or Bhop.Hooked then return end
	if GuiService.MenuIsOpen or UserInputService:GetFocusedTextBox() then return end
	local character = LocalPlayer.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 then return end
	if humanoid.FloorMaterial == Enum.Material.Air then return end
	humanoid.Jump = true
	if VirtualInputManager then
		pcall(function()
			VirtualInputManager:SendKeyEvent(true, Enum.KeyCode.Space, false, game)
			VirtualInputManager:SendKeyEvent(false, Enum.KeyCode.Space, false, game)
		end)
	end
end)

do
	section(movePage, "Auto BunnyHop")
	bhopToggle = makeToggle(movePage, "Включить Auto BunnyHop", false, function(v)
		Bhop.Enabled = v
		Log.add("BHop " .. (v and "вкл" or "выкл"))
		if v then
			task.spawn(function()
				for _ = 1, 40 do
					if installBhop() then
						Bhop.Hooked = true
						return
					end
					task.wait(0.25)
				end
			end)
		end
		Persist.queue()
	end)
	bhopModeDropdown = makeDropdown(movePage, "Режим", { "Auto", "Hold" }, "Auto", function(v)
		Bhop.Mode = v
		Persist.queue()
	end)
	hint(movePage, "Хук не ставится при загрузке — только когда включишь тумблер. В режиме «без хуков» работает через Heartbeat.")
end

---------------------------------------------------------------------------
-- Skins
---------------------------------------------------------------------------
local Skins = {
	Root = nil, Lists = {}, Selections = {}, GloveSelections = {}, GloveFolders = {},
	Enabled = false, KnifeEnabled = false, KnifeModel = "Skeleton Knife",
	GloveEnabled = false, GloveModel = nil, Gloves = {},
	Supported = true, Hooked = false, Modules = {}, Originals = {},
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
	if not Skins.Supported or Skins.Hooked or AC.NoHooks then return false end
	local ok = pcall(function()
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
		skinLib.GetCameraModel = closure(function(w, sk, ...)
			if Skins.KnifeEnabled and w and isBaseKnife(w) then
				local done, result = pcall(originalGetCameraModel, Skins.KnifeModel, Skins.Selections[Skins.KnifeModel] or "Vanilla", ...)
				if done and result then return result end
			end
			local done, result = pcall(originalGetCameraModel, w, sk, ...)
			if done then return result end
			return nil
		end)

		local originalGetCharacterModel = skinLib.GetCharacterModel
		Skins.Originals.GetCharacterModel = originalGetCharacterModel
		skinLib.GetCharacterModel = closure(function(w, sk, ...)
			if Skins.KnifeEnabled and w and isBaseKnife(w) then
				local done, result = pcall(originalGetCharacterModel, Skins.KnifeModel, Skins.Selections[Skins.KnifeModel] or "Vanilla", ...)
				if done and result then return result end
			end
			local done, result = pcall(originalGetCharacterModel, w, sk, ...)
			if done then return result end
			return nil
		end)

		local originalViewmodelNew = viewmodelLib.new
		Skins.Originals.ViewmodelNew = originalViewmodelNew
		viewmodelLib.new = closure(function(viewmodelClass, w, sk, ...)
			if Skins.KnifeEnabled and w and isBaseKnife(w) then
				local done, result = pcall(originalViewmodelNew, viewmodelClass, Skins.KnifeModel, Skins.Selections[Skins.KnifeModel] or "Vanilla", ...)
				if done and result then return result end
			end
			local done, result = pcall(originalViewmodelNew, viewmodelClass, w, sk, ...)
			if done then return result end
			return nil
		end)

		if skinLib.GetGloves then
			local originalGetGloves = skinLib.GetGloves
			Skins.Originals.GetGloves = originalGetGloves
			skinLib.GetGloves = closure(function(g, sk)
				if Skins.GloveEnabled and Skins.GloveModel then
					local model = Skins.GloveModel
					local done, result = pcall(originalGetGloves, model, Skins.Gloves[model] or "Default")
					if done and result then return result end
				end
				local done, result = pcall(originalGetGloves, g, sk)
				if done then return result end
				return nil
			end)
		end

		Skins.Hooked = true
	end)
	return ok and Skins.Hooked
end

local function removeSkinHooks()
	local skinLib, viewmodelLib = Skins.Modules.Skins, Skins.Modules.Viewmodel
	if skinLib then
		if Skins.Originals.GetCameraModel then skinLib.GetCameraModel = Skins.Originals.GetCameraModel end
		if Skins.Originals.GetCharacterModel then skinLib.GetCharacterModel = Skins.Originals.GetCharacterModel end
		if Skins.Originals.GetGloves then skinLib.GetGloves = Skins.Originals.GetGloves end
	end
	if viewmodelLib and Skins.Originals.ViewmodelNew then
		viewmodelLib.new = Skins.Originals.ViewmodelNew
	end
	table.clear(Skins.Modules)
	table.clear(Skins.Originals)
	Skins.Hooked = false
end

local function ensureSkinHooks()
	if Skins.Hooked or AC.NoHooks then return Skins.Hooked end
	task.spawn(function()
		for _ = 1, 40 do
			if InitSkinHooks() then return end
			task.wait(0.25)
		end
	end)
	return false
end

local skinHandles, knifeHandles, gloveHandles, skinRows = {}, {}, {}, {}
local skinToggle, knifeToggle, gloveToggle, knifeModelDropdown, gloveModelDropdown

local skinSubPages = makeSubTabs(Tabs.Skins.Group, { "Оружие", "Ножи", "Перчатки" })
local weaponPage = skinSubPages["Оружие"].Scroll
local knifePage = skinSubPages["Ножи"].Scroll
local glovePage = skinSubPages["Перчатки"].Scroll

do
	section(weaponPage, "Скины оружия")

	if Skins.Root then
		skinToggle = makeToggle(weaponPage, "Включить скины оружия", false, function(v)
			Skins.Enabled = v
			Log.add("Skins " .. (v and "вкл" or "выкл"))
			if v then
				ensureSkinHooks()
				task.spawn(ApplySkin)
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
			Log.add("KnifeChanger " .. (v and "вкл" or "выкл"))
			if v then ensureSkinHooks() end
			UpdateInventoryNames()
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
			Log.add("Gloves " .. (v and "вкл" or "выкл"))
			if v then
				ensureSkinHooks()
				task.spawn(ApplyGloves)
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
-- Bypass
---------------------------------------------------------------------------
do
	section(bypassPage, "Профили")
	makeButton(bypassPage, "Стелс-профиль (только ESP)", function()
		pcall(function() Bhop.Enabled = false if bhopToggle then bhopToggle:Set(false) end end)
		pcall(function() if skinToggle then skinToggle:Set(false) end end)
		pcall(function() if knifeToggle then knifeToggle:Set(false) end end)
		pcall(function() if gloveToggle then gloveToggle:Set(false) end end)
		pcall(removeBhopHook)
		pcall(removeSkinHooks)
		pcall(function() Fps.set(false) end)
		pcall(function() Fov.Enabled = false if fovToggle then fovToggle:Set(false) end end)
		if Esp.Toggle and not Esp.Enabled then Esp.set(true) end
		Log.add("Стелс-профиль")
		notify("Bypass", "Только ESP, хуков нет")
	end)
	makeButton(bypassPage, "Снять все хуки", function()
		pcall(removeBhopHook)
		pcall(removeSkinHooks)
		Log.add("Хуки сняты")
		notify("Bypass", "Хуки модулей сняты")
	end, true)
	makeButton(bypassPage, "Полный сброс функций", function()
		pcall(function() Smoke.set(false) end)
		pcall(function() Flash.set(false) end)
		pcall(function() Fps.set(false) end)
		pcall(function() Esp.set(false) end)
		pcall(function() Bhop.Enabled = false if bhopToggle then bhopToggle:Set(false) end end)
		pcall(function() Fov.Enabled = false if fovToggle then fovToggle:Set(false) end end)
		pcall(removeBhopHook)
		pcall(removeSkinHooks)
		local camera = workspace.CurrentCamera
		if camera and Fov.Original then camera.FieldOfView = Fov.Original end
		Log.add("Полный сброс")
		notify("Bypass", "Все функции выключены")
	end, true)

	section(bypassPage, "Детект окружения")
	makeToggle(bypassPage, "Без хуков модулей", false, function(v)
		AC.NoHooks = v
		Log.add("NoHooks " .. tostring(v))
		if v then
			pcall(removeBhopHook)
			pcall(removeSkinHooks)
		end
		Persist.queue()
	end)
	makeToggle(bypassPage, "Правки Terrain", false, function(v)
		AC.Terrain = v
		Persist.queue()
	end)
	makeToggle(bypassPage, "Правки настроек движка", false, function(v)
		AC.Settings = v
		Log.add("EngineSettings " .. tostring(v))
		Persist.queue()
	end)
	makeToggle(bypassPage, "Порционный старт", true, function(v)
		AC.SafeMode = v
		Persist.queue()
	end)
	makeSlider(bypassPage, "Пауза инициализации", 0, 8, 2, "с", function(v)
		AC.Delay = v
		Persist.queue()
	end)
	makeSlider(bypassPage, "Задержка после респавна", 0, 6, 1.2, "с", function(v)
		AC.RespawnDelay = v
		Persist.queue()
	end)
	makeSlider(bypassPage, "Размер порции", 40, 400, 180, "", function(v)
		AC.Spread = v
		Persist.queue()
	end)

	section(bypassPage, "Диагностика")
	makeButton(bypassPage, "Проверить окружение", function()
		local findings = {}
		local genv = getgenv and getgenv()
		if type(genv) == "table" then
			local count = 0
			for _ in pairs(genv) do count = count + 1 end
			findings[#findings + 1] = "глобалы: " .. count
		end
		local pg = LocalPlayer:FindFirstChild("PlayerGui")
		if pg then
			local unknown = 0
			for _, child in ipairs(pg:GetChildren()) do
				if child:IsA("ScreenGui") and child.Name ~= "MainGui" and child.Name ~= "_HUD" and child.Name ~= "_HUD2" then
					unknown = unknown + 1
				end
			end
			findings[#findings + 1] = "чужие GUI: " .. unknown
		end
		findings[#findings + 1] = "хук движения: " .. (Bhop.Hooked and "да" or "нет")
		findings[#findings + 1] = "хук скинов: " .. (Skins.Hooked and "да" or "нет")
		Log.add("Проверка: " .. table.concat(findings, ", "))
	end, true)
	hint(bypassPage, "Если кикает — включай по одной фиче и смотри лог. Первыми подозреваемые: скины и BHop, они ставят хуки в модули.")

	section(bypassPage, "Журнал")
	local logFrame = create("Frame", {
		Size = UDim2.new(1, 0, 0, 118),
		BackgroundColor3 = C.Element,
		BackgroundTransparency = 0.15,
		BorderSizePixel = 0,
		ZIndex = 33,
	}, bypassPage)
	corner(logFrame, 12)
	stroke(logFrame, C.Stroke, 1, 0.6)
	Log.Label = create("TextLabel", {
		Position = UDim2.fromOffset(10, 8),
		Size = UDim2.new(1, -20, 1, -16),
		BackgroundTransparency = 1,
		Font = Enum.Font.Code,
		TextSize = 10,
		TextColor3 = C.Text,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		TextWrapped = true,
		Text = "журнал пуст",
		ZIndex = 34,
	}, logFrame)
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

local function colorToArray(c)
	return { math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5) }
end

local function arrayToColor(t, fallback)
	if type(t) ~= "table" or #t < 3 then return fallback end
	return Color3.fromRGB(t[1], t[2], t[3])
end

local function collectConfig()
	local selections, gloves = {}, {}
	for weapon, sel in pairs(Skins.Selections) do
		if type(sel) == "string" and sel ~= "" then selections[weapon] = sel end
	end
	for glove, sel in pairs(Skins.Gloves) do
		if type(sel) == "string" and sel ~= "" then gloves[glove] = sel end
	end
	return {
		version = 22,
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
			fpsEnabled = Fps.Enabled,
			fpsLight = Fps.OptLight,
			fpsShadow = Fps.OptShadow,
			fpsFx = Fps.OptFx,
			fpsFar = Fps.OptFar,
			smokeEnabled = Smoke.Enabled,
			flashEnabled = Flash.Enabled,
			flashNative = Flash.Native,
			espEnabled = Esp.Enabled,
			espBox = Esp.Box,
			espName = Esp.Name,
			espHealth = Esp.Health,
			espDistance = Esp.Distance,
			espSkeleton = Esp.Skeleton,
			espTeamCheck = Esp.TeamCheck,
			espMaxDist = Esp.MaxDist,
			espThickness = Esp.Thickness,
			espEnemy = colorToArray(Esp.Enemy),
			espAlly = colorToArray(Esp.Ally),
			noHooks = AC.NoHooks,
			terrain = AC.Terrain,
			engineSettings = AC.Settings,
			safeMode = AC.SafeMode,
			initDelay = AC.Delay,
			respawnDelay = AC.RespawnDelay,
			spread = AC.Spread,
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

	local st = data.settings or {}
	if type(st.safeMode) == "boolean" then AC.SafeMode = st.safeMode end
	if type(st.noHooks) == "boolean" then AC.NoHooks = st.noHooks end
	if type(st.terrain) == "boolean" then AC.Terrain = st.terrain end
	if type(st.engineSettings) == "boolean" then AC.Settings = st.engineSettings end
	if type(st.initDelay) == "number" then AC.Delay = clamp(st.initDelay, 0, 8) end
	if type(st.respawnDelay) == "number" then AC.RespawnDelay = clamp(st.respawnDelay, 0, 6) end
	if type(st.spread) == "number" then AC.Spread = clamp(st.spread, 40, 400) end

	if type(st.fovValue) == "number" and fovSlider then fovSlider:Set(st.fovValue) end
	if fovToggle then fovToggle:Set(st.fovEnabled == true) end
	if type(st.bhopMode) == "string" and bhopModeDropdown then bhopModeDropdown:Set(st.bhopMode) end

	Fps.OptLight = st.fpsLight ~= false
	Fps.OptShadow = st.fpsShadow ~= false
	Fps.OptFx = st.fpsFx ~= false
	Fps.OptFar = st.fpsFar == true
	Flash.Native = st.flashNative ~= false

	if Fps.Toggle then Fps.Toggle:Set(st.fpsEnabled == true) end
	if Smoke.Toggle then Smoke.Toggle:Set(st.smokeEnabled == true) end
	if Flash.Toggle then Flash.Toggle:Set(st.flashEnabled == true) end

	if type(st.espMaxDist) == "number" then Esp.MaxDist = clamp(st.espMaxDist, 50, 2000) end
	if type(st.espThickness) == "number" then Esp.Thickness = clamp(st.espThickness, 1, 4) end
	Esp.Box = st.espBox ~= false
	Esp.Name = st.espName ~= false
	Esp.Health = st.espHealth ~= false
	Esp.Distance = st.espDistance ~= false
	Esp.Skeleton = st.espSkeleton == true
	Esp.TeamCheck = st.espTeamCheck ~= false
	Esp.Enemy = arrayToColor(st.espEnemy, Esp.Enemy)
	Esp.Ally = arrayToColor(st.espAlly, Esp.Ally)
	if Esp.Toggle then Esp.Toggle:Set(st.espEnabled == true) end

	if skinToggle then skinToggle:Set(s.enabled == true) end
	if knifeToggle then knifeToggle:Set(s.knifeEnabled == true) end
	if gloveToggle then gloveToggle:Set(s.gloveEnabled == true) end
	if bhopToggle then bhopToggle:Set(st.bhopEnabled == true) end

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
	Log.add("Конфиг загружен")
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
	section(configPage, "Служебное")
	makeButton(configPage, "Переустановить хуки", function()
		task.spawn(function()
			pcall(removeBhopHook)
			pcall(removeSkinHooks)
			task.wait(0.4)
			if Bhop.Enabled then
				for _ = 1, 40 do
					if installBhop() then Bhop.Hooked = true break end
					task.wait(0.25)
				end
			end
			if Skins.Enabled or Skins.KnifeEnabled or Skins.GloveEnabled then
				for _ = 1, 40 do
					if InitSkinHooks() then break end
					task.wait(0.25)
				end
			end
			Log.add("Хуки переустановлены")
			notify("Bypass", "Готово")
		end)
	end)
end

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
	if processed then return end
	if UserInputService:GetFocusedTextBox() then return end
	if input.KeyCode == Enum.KeyCode.RightShift then
		setMenu(not gui.Toggled)
	end
end)

---------------------------------------------------------------------------
-- Респавн: хуки и скины переустанавливаются с задержкой
---------------------------------------------------------------------------
bind(LocalPlayer.CharacterAdded, function()
	task.delay(AC.RespawnDelay, function()
		if Bhop.Enabled and not Bhop.Hooked and not AC.NoHooks then
			for _ = 1, 30 do
				if installBhop() then Bhop.Hooked = true break end
				task.wait(0.25)
			end
		end
		if Skins.Enabled or Skins.KnifeEnabled then task.spawn(ApplySkin) end
		if Skins.GloveEnabled then task.spawn(ApplyGloves) end
		if Smoke.Enabled then task.spawn(Smoke.apply) end
		AC.FlashMod = nil
	end)
end)

---------------------------------------------------------------------------
-- Отложенная инициализация
---------------------------------------------------------------------------
task.spawn(function()
	local loaded = waitLoaded()
	if AC.SafeMode then task.wait(AC.Delay) end
	AC.Ready = true
	if hasFs then
		pcall(loadConfig, true)
		task.wait()
	end
	if not AC.NoHooks and (Bhop.Enabled or Skins.Enabled or Skins.KnifeEnabled or Skins.GloveEnabled) then
		if Bhop.Enabled then
			for _ = 1, 40 do
				if installBhop() then Bhop.Hooked = true break end
				task.wait(0.25)
			end
		end
		if Skins.Enabled or Skins.KnifeEnabled or Skins.GloveEnabled then
			for _ = 1, 40 do
				if InitSkinHooks() then break end
				task.wait(0.25)
			end
		end
	end
	Log.add(loaded and "Инициализация завершена" or "Долгая загрузка, старт без ожидания")
	notify("KittenScript", "Готово. RightShift — меню. Bypass — если кикает.")
end)

task.spawn(function()
	while true do
		pcall(function()
			if Skins.Enabled or Skins.KnifeEnabled then ApplySkin() end
			if Skins.GloveEnabled then ApplyGloves() end
		end)
		task.wait(0.6)
	end
end)

---------------------------------------------------------------------------
-- Unload
---------------------------------------------------------------------------
function gui:Unload()
	pcall(saveConfig, true)
	pcall(removeBhopHook)
	pcall(removeSkinHooks)
	pcall(Smoke.restore)
	pcall(Flash.restore)
	pcall(Fps.restore)
	for character, v in pairs(Esp.Cache) do destroyVisual(v) end
	table.clear(Esp.Cache)
	if Esp.FramesGui then pcall(function() Esp.FramesGui:Destroy() end) end
	local camera = workspace.CurrentCamera
	if camera and Fov.Original then camera.FieldOfView = Fov.Original end
	for _, c in ipairs(Connections) do pcall(function() c:Disconnect() end) end
	screen:Destroy()
	if env[GKEY] == gui then env[GKEY] = nil end
end

env[GKEY] = gui

switchTab("Bypass")
Log.add("Скрипт загружен")
notify("KittenScript", "Загружено. Открой Bypass, если кикает.")
