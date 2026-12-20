--[[ KittenScript v5 — Blox Strike
      FOV · Стены · Смоки · Флешки · FPS · BHop · Air Strafe · High Jump · Aimbot · Скины
      Меню: RightShift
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
local env = (getgenv and getgenv()) or shared

if env.KittenScript and type(env.KittenScript.Unload) == "function" then
	pcall(function() env.KittenScript:Unload() end)
end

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
local floor = math.floor
local clock = os.clock

-- модули объявлены заранее: их читает paintBinds, определённая выше
local Walls, Jump, Aim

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
-- Общие хелперы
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

local groundParams = RaycastParams.new()
groundParams.FilterType = Enum.RaycastFilterType.Exclude
groundParams.IgnoreWater = true

local function isGrounded(character, root, humanoid)
	if humanoid then
		local ok, state = pcall(function() return humanoid:GetState() end)
		if ok and (state == Enum.HumanoidStateType.Freefall or state == Enum.HumanoidStateType.Jumping) then
			return false
		end
		if humanoid.FloorMaterial ~= Enum.Material.Air then return true end
	end
	if not root then return true end
	local ignore = { character }
	local camera = workspace.CurrentCamera
	if camera then table.insert(ignore, camera) end
	groundParams.FilterDescendantsInstances = ignore
	return workspace:Raycast(root.Position, Vector3.new(0, -3.2, 0), groundParams) ~= nil
end

local function isAlly(character)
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
-- Окно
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
		v = clamp(floor(v + 0.5), min, max)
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
		set(min + (max - min) * clamp(pos, 0, 1))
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
		local x = clamp(pos.X, 8, math.max(8, main.AbsoluteSize.X - width - 8))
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
-- Бинды
---------------------------------------------------------------------------
local binds = { Walls = nil, Jump = nil, Aim = nil }

local function paintBinds()
	if binds.Walls then
		binds.Walls.Text = Walls.Rebinding and "Нажми клавишу..." or ("Бинд: " .. Walls.Key.Name)
	end
	if binds.Jump then
		binds.Jump.Text = Jump.Rebinding and "Нажми клавишу..." or ("Бинд: " .. Jump.Key.Name)
	end
	if binds.Aim then
		binds.Aim.Text = Aim.Rebinding and "Нажми клавишу..." or ("Клавиша: " .. Aim.Key.Name)
	end
end

---------------------------------------------------------------------------
-- FOV
---------------------------------------------------------------------------
local Fov = { Enabled = false, Value = 90, Original = nil, Toggle = nil, Slider = nil }
local scopeCache, scopeAt = {}, 0

local function isScoped()
	local now = clock()
	if now - scopeAt > 0.5 then
		scopeAt = now
		table.clear(scopeCache)
		local pg = LocalPlayer:FindFirstChild("PlayerGui")
		if pg then
			for _, d in ipairs(pg:GetDescendants()) do
				if d:IsA("GuiObject") and d.Name:lower():find("scope") then
					scopeCache[#scopeCache + 1] = d
				end
			end
		end
	end
	for _, d in ipairs(scopeCache) do
		if d.Parent and d.Visible then return true end
	end
	return LocalPlayer:GetAttribute("Scoped") == true
end

do
	section(visualPage, "Камера")
	Fov.Toggle = makeToggle(visualPage, "Включить FOV", false, function(v)
		Fov.Enabled = v
		local camera = workspace.CurrentCamera
		if camera then
			if v then
				if Fov.Original == nil then Fov.Original = camera.FieldOfView end
				if not isScoped() then camera.FieldOfView = Fov.Value end
			elseif not isScoped() then
				camera.FieldOfView = Fov.Original or camera.FieldOfView
				Fov.Original = nil
			end
		end
		Persist.queue()
	end)
	Fov.Slider = makeSlider(visualPage, "Значение FOV", 60, 130, 90, "", function(v)
		Fov.Value = v
		local camera = workspace.CurrentCamera
		if Fov.Enabled and camera and not isScoped() then
			camera.FieldOfView = v
		end
		Persist.queue()
	end)
end

---------------------------------------------------------------------------
-- Стены
---------------------------------------------------------------------------
local WALL_RADIUS = 230
local WALL_CHUNK = 45

Walls = {
	Enabled = false,
	Amount = 0.55,
	Key = Enum.KeyCode.X,
	Rebinding = false,
	Busy = false,
	Parts = {},
	Queue = {},
	Overlap = OverlapParams.new(),
	Watcher = nil,
	Token = 0,
	Toggle = nil,
	Slider = nil,
}

Walls.Overlap.FilterType = Enum.RaycastFilterType.Exclude
Walls.Overlap.MaxParts = 1000

local function wallIgnore()
	local ignore = {}
	local camera = workspace.CurrentCamera
	if camera then ignore[1] = camera end
	local character = LocalPlayer.Character
	if character then ignore[#ignore + 1] = character end
	local chars = workspace:FindFirstChild("Characters")
	if chars then ignore[#ignore + 1] = chars end
	Walls.Overlap.FilterDescendantsInstances = ignore
end

local function wallTrack(part)
	local orig = part.Transparency
	if orig > 0.97 then return end
	local applied = math.min(1, orig + (1 - orig) * Walls.Amount)
	Walls.Parts[part] = { orig = orig, applied = applied }
	part.Transparency = applied
end

local function wallRestorePart(part)
	local data = Walls.Parts[part]
	if not data then return end
	Walls.Parts[part] = nil
	if part and part.Parent then
		pcall(function()
			if math.abs(part.Transparency - data.applied) < 0.02 then
				part.Transparency = data.orig
			end
		end)
	end
end

local function wallRestore()
	for part in next, Walls.Parts do
		wallRestorePart(part)
	end
	table.clear(Walls.Parts)
	table.clear(Walls.Queue)
	if Walls.Watcher then
		pcall(function() Walls.Watcher:Disconnect() end)
		Walls.Watcher = nil
	end
	Walls.Token = Walls.Token + 1
end

local function wallQueueNearby()
	local root = rootOf(LocalPlayer.Character)
	if not root then return end
	wallIgnore()
	local origin = root.Position
	local ok, parts = pcall(function()
		return workspace:GetPartBoundsInRadius(origin, WALL_RADIUS, Walls.Overlap)
	end)
	if ok and parts then
		for _, part in ipairs(parts) do
			if not Walls.Parts[part] and not part:IsA("Terrain") and part.Size.Magnitude > 1.5 then
				if (part.Position - origin).Magnitude <= WALL_RADIUS then
					Walls.Queue[#Walls.Queue + 1] = part
				end
			end
		end
	end
	local far = WALL_RADIUS * 1.5
	for part in next, Walls.Parts do
		if not part.Parent or (part.Position - origin).Magnitude > far then
			wallRestorePart(part)
		end
	end
end

local function wallSet(state)
	state = state and true or false
	Walls.Enabled = state
	if Walls.Toggle and Walls.Toggle:Get() ~= state then
		Walls.Busy = true
		Walls.Toggle:Set(state)
		Walls.Busy = false
	end
	if state then
		wallQueueNearby()
		Walls.Watcher = workspace.DescendantAdded:Connect(function(desc)
			if Walls.Enabled and desc:IsA("BasePart") then
				Walls.Queue[#Walls.Queue + 1] = desc
			end
		end)
		Walls.Token = Walls.Token + 1
		local token = Walls.Token
		task.spawn(function()
			while Walls.Enabled and Walls.Token == token do
				task.wait(0.45)
				if Walls.Enabled and Walls.Token == token then wallQueueNearby() end
			end
		end)
	else
		wallRestore()
	end
	Persist.queue()
end

do
	section(visualPage, "Стены")
	Walls.Toggle = makeToggle(visualPage, "Прозрачные стены", false, function(v)
		if not Walls.Busy then wallSet(v) end
	end)
	Walls.Slider = makeSlider(visualPage, "Прозрачность стен", 5, 95, 55, "%", function(v)
		Walls.Amount = v / 100
		for part, data in next, Walls.Parts do
			if part and part.Parent then
				data.applied = math.min(1, data.orig + (1 - data.orig) * Walls.Amount)
				pcall(function() part.Transparency = data.applied end)
			end
		end
		Persist.queue()
	end)
	local bindRow = makeButton(visualPage, "Сменить бинд", function()
		Walls.Rebinding = true
		paintBinds()
	end)
	binds.Walls = bindRow:FindFirstChildOfClass("TextLabel")
	paintBinds()
end

---------------------------------------------------------------------------
-- Смоки
---------------------------------------------------------------------------
local SMOKE_WORDS = { "smoke", "smokegrenade", "smokecloud", "dym" }
local Smoke = { Enabled = false, Strength = 0.9, Parts = {}, Emitters = {}, Watcher = nil, Toggle = nil, Slider = nil }

local function smokeName(inst)
	local n = inst.Name:lower()
	for _, w in ipairs(SMOKE_WORDS) do
		if n:find(w, 1, true) then return true end
	end
	return false
end

local function smokeMatch(inst)
	if smokeName(inst) then return true end
	local parent = inst.Parent
	for _ = 1, 3 do
		if not parent or parent == workspace then break end
		if smokeName(parent) then return true end
		parent = parent.Parent
	end
	return false
end

local function smokeFade()
	local minT = 0.35 + 0.6 * Smoke.Strength
	return NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.15, minT),
		NumberSequenceKeypoint.new(0.85, math.min(0.98, minT + 0.08)),
		NumberSequenceKeypoint.new(1, 1),
	})
end

local function smokeHandle(inst)
	if not Smoke.Enabled or not smokeMatch(inst) then return end
	if inst:IsA("ParticleEmitter") then
		if not Smoke.Emitters[inst] then
			Smoke.Emitters[inst] = {
				rate = inst.Rate,
				enabled = inst.Enabled,
				transparency = inst.Transparency,
			}
			inst.Rate = 0
			inst.Enabled = false
			inst.Transparency = smokeFade()
		end
		local parent = inst.Parent
		if parent and parent:IsA("BasePart") and not Smoke.Parts[parent] then
			Smoke.Parts[parent] = parent.Transparency
			parent.Transparency = Smoke.Strength
		end
	elseif inst:IsA("Beam") then
		if not Smoke.Emitters[inst] then
			Smoke.Emitters[inst] = { transparency = inst.Transparency, enabled = inst.Enabled }
			inst.Enabled = false
			inst.Transparency = smokeFade()
		end
	elseif inst:IsA("Smoke") or inst:IsA("Fire") then
		if not Smoke.Emitters[inst] then
			local opacity = nil
			pcall(function() opacity = inst.Opacity end)
			Smoke.Emitters[inst] = { opacity = opacity, enabled = inst.Enabled }
			inst.Enabled = false
			if opacity then pcall(function() inst.Opacity = 0.05 end) end
		end
	elseif inst:IsA("BasePart") then
		if not Smoke.Parts[inst] then
			Smoke.Parts[inst] = inst.Transparency
			inst.Transparency = Smoke.Strength
		end
		for _, child in ipairs(inst:GetChildren()) do
			if child:IsA("ParticleEmitter") or child:IsA("Beam") then smokeHandle(child) end
		end
	elseif inst:IsA("Model") then
		for _, child in ipairs(inst:GetDescendants()) do
			if child:IsA("BasePart") or child:IsA("ParticleEmitter") or child:IsA("Beam") then
				smokeHandle(child)
			end
		end
	end
end

local function smokeSet(state)
	state = state and true or false
	Smoke.Enabled = state
	if Smoke.Toggle and Smoke.Toggle:Get() ~= state then Smoke.Toggle:Set(state) end
	if state then
		for _, inst in ipairs(workspace:GetDescendants()) do
			if smokeName(inst) then smokeHandle(inst) end
		end
		Smoke.Watcher = workspace.DescendantAdded:Connect(function(desc)
			task.defer(function() smokeHandle(desc) end)
		end)
		task.spawn(function()
			while Smoke.Enabled do
				task.wait(0.25)
				if Smoke.Enabled then
					for part in next, Smoke.Parts do
						if part and part.Parent then part.Transparency = Smoke.Strength end
					end
					for emitter in next, Smoke.Emitters do
						if emitter and emitter.Parent then
							if emitter:IsA("ParticleEmitter") then
								emitter.Enabled = false
								emitter.Rate = 0
								emitter.Transparency = smokeFade()
							elseif emitter:IsA("Beam") then
								emitter.Enabled = false
								emitter.Transparency = smokeFade()
							elseif emitter:IsA("Smoke") then
								emitter.Enabled = false
								pcall(function() emitter.Opacity = 0.05 end)
							elseif emitter:IsA("Fire") then
								emitter.Enabled = false
							end
						end
					end
				end
			end
		end)
	else
		for part, orig in next, Smoke.Parts do
			if part and part.Parent then pcall(function() part.Transparency = orig end) end
		end
		for emitter, data in next, Smoke.Emitters do
			if emitter and emitter.Parent then
				pcall(function()
					if emitter:IsA("ParticleEmitter") then
						emitter.Rate = data.rate
						emitter.Enabled = data.enabled
					end
					if data.transparency then emitter.Transparency = data.transparency end
					if data.opacity then emitter.Opacity = data.opacity end
					if data.enabled ~= nil then emitter.Enabled = data.enabled end
				end)
			end
		end
		table.clear(Smoke.Parts)
		table.clear(Smoke.Emitters)
		if Smoke.Watcher then
			pcall(function() Smoke.Watcher:Disconnect() end)
			Smoke.Watcher = nil
		end
	end
	Persist.queue()
end

do
	section(visualPage, "Смоки")
	Smoke.Toggle = makeToggle(visualPage, "Прозрачные смоки", false, function(v)
		smokeSet(v)
	end)
	Smoke.Slider = makeSlider(visualPage, "Прозрачность смока", 30, 99, 90, "%", function(v)
		Smoke.Strength = v / 100
		for part in next, Smoke.Parts do
			if part and part.Parent then pcall(function() part.Transparency = Smoke.Strength end) end
		end
		Persist.queue()
	end)
end

---------------------------------------------------------------------------
-- Флешки
---------------------------------------------------------------------------
local FLASH_WORDS = { "flash", "blind", "white", "svet" }
local Flash = { Enabled = false, Store = {}, Watcher = nil, Toggle = nil }

local function flashMatch(inst)
	local n = inst.Name:lower()
	for _, w in ipairs(FLASH_WORDS) do
		if n:find(w, 1, true) then return true end
	end
	if inst:IsA("Frame") then
		local size = inst.Size
		local color = inst.BackgroundColor3
		local bright = (color.R + color.G + color.B) / 3
		if size.X.Scale >= 0.85 and size.Y.Scale >= 0.85 and bright > 0.85 then
			return true
		end
	end
	return false
end

local function flashTake(inst)
	if not Flash.Enabled or Flash.Store[inst] then return end
	if not inst:IsA("GuiObject") or not flashMatch(inst) then return end
	local data = { bg = nil, img = nil }
	pcall(function()
		if inst:IsA("Frame") or inst:IsA("TextButton") or inst:IsA("ScrollingFrame") then
			data.bg = inst.BackgroundTransparency
			inst.BackgroundTransparency = 1
		end
		if inst:IsA("ImageLabel") or inst:IsA("ImageButton") then
			data.img = inst.ImageTransparency
			inst.ImageTransparency = 1
		end
	end)
	Flash.Store[inst] = data
end

local function flashSet(state)
	state = state and true or false
	Flash.Enabled = state
	if Flash.Toggle and Flash.Toggle:Get() ~= state then Flash.Toggle:Set(state) end
	local playerGui = LocalPlayer:FindFirstChild("PlayerGui")

	if state then
		if playerGui then
			for _, inst in ipairs(playerGui:GetDescendants()) do flashTake(inst) end
			Flash.Watcher = playerGui.DescendantAdded:Connect(function(desc)
				task.defer(function() flashTake(desc) end)
			end)
		end
		task.spawn(function()
			while Flash.Enabled do
				task.wait(0.1)
				if Flash.Enabled then
					for inst, data in next, Flash.Store do
						if inst and inst.Parent then
							if data.bg then pcall(function() inst.BackgroundTransparency = 1 end) end
							if data.img then pcall(function() inst.ImageTransparency = 1 end) end
						end
					end
				end
			end
		end)
	else
		for inst, data in next, Flash.Store do
			if inst and inst.Parent then
				pcall(function()
					if data.bg then inst.BackgroundTransparency = data.bg end
					if data.img then inst.ImageTransparency = data.img end
				end)
			end
		end
		table.clear(Flash.Store)
		if Flash.Watcher then
			pcall(function() Flash.Watcher:Disconnect() end)
			Flash.Watcher = nil
		end
	end
	Persist.queue()
end

do
	section(visualPage, "Флешки")
	Flash.Toggle = makeToggle(visualPage, "Не слепнуть от флешек", false, function(v)
		flashSet(v)
	end)
end

---------------------------------------------------------------------------
-- FPS boost
---------------------------------------------------------------------------
local Fps = { Enabled = false, Store = nil, Toggle = nil }

local function fpsSet(state)
	state = state and true or false
	Fps.Enabled = state
	if Fps.Toggle and Fps.Toggle:Get() ~= state then Fps.Toggle:Set(state) end

	if state then
		if not Fps.Store then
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
	else
		local store = Fps.Store
		if store then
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
	end
	Persist.queue()
end

do
	section(visualPage, "Производительность")
	Fps.Toggle = makeToggle(visualPage, "FPS Boost", false, function(v)
		fpsSet(v)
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
	if GuiService.MenuIsOpen or UserInputService:GetFocusedTextBox() then return false end
	if LocalPlayer:GetAttribute("IsPlayerChatting") == true then return false end
	if Bhop.PauseWithMenu and gui.Toggled then return false end
	if not character or character.IsDestroyed then return false end
	return character.Character == LocalPlayer.Character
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
				local now = context.ScheduledServerTime or clock()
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

local function bhopFallback()
	if not Bhop.Enabled or Bhop.Hooked then return end
	if GuiService.MenuIsOpen or UserInputService:GetFocusedTextBox() then return end
	if Bhop.PauseWithMenu and gui.Toggled then return end
	local humanoid = humanoidOf(LocalPlayer.Character)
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
end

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
-- Разгон в воздухе
---------------------------------------------------------------------------
local Air = { Enabled = false, Power = 1.4, Accel = 45, Constraint = nil, Attachment = nil, Root = nil, Dir = Vector3.zero }

local function airClear()
	if Air.Constraint then pcall(function() Air.Constraint:Destroy() end) end
	if Air.Attachment then pcall(function() Air.Attachment:Destroy() end) end
	Air.Constraint, Air.Attachment, Air.Root = nil, nil, nil
	Air.Dir = Vector3.zero
end

local function airStep(dt)
	if not (Bhop.Enabled and Air.Enabled) then
		if Air.Constraint then airClear() end
		return
	end
	local character = LocalPlayer.Character
	if not character or character.IsDestroyed then
		if Air.Constraint then airClear() end
		return
	end
	local humanoid = humanoidOf(character)
	local root = rootOf(character)
	if not humanoid or not root or humanoid.Health <= 0 then
		if Air.Constraint then airClear() end
		return
	end

	if isGrounded(character, root, humanoid) then
		Air.Dir = Vector3.zero
		if Air.Constraint then Air.Constraint.Enabled = false end
		return
	end

	if Air.Root ~= root or not (Air.Constraint and Air.Constraint.Parent) then
		airClear()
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
		velocity.MaxForce = 1e6
		velocity.PlaneVelocity = Vector2.zero
		velocity.Parent = root
		Air.Attachment, Air.Constraint, Air.Root = attachment, velocity, root
	end
	Air.Constraint.Enabled = true

	local base = humanoid.WalkSpeed
	if base <= 0 then base = 16 end
	local limit = base * Air.Power

	local velocity = root.AssemblyLinearVelocity
	local horizontal = Vector3.new(velocity.X, 0, velocity.Z)

	local wish = humanoid.MoveDirection
	if wish.Magnitude > 0.1 then
		wish = Vector3.new(wish.X, 0, wish.Z).Unit
		Air.Dir = wish
	else
		wish = Air.Dir
	end

	if wish.Magnitude > 0.1 then
		local addable = limit - horizontal:Dot(wish)
		if addable > 0 then
			horizontal = horizontal + wish * math.min(addable, Air.Accel * dt)
		end
	end

	Air.Constraint.PlaneVelocity = Vector2.new(horizontal.X, horizontal.Z)
	root.AssemblyLinearVelocity = Vector3.new(horizontal.X, velocity.Y, horizontal.Z)
end

do
	section(movePage, "Разгон в воздухе")
	makeToggle(movePage, "Air Strafe", false, function(v)
		Air.Enabled = v
		if not v then airClear() end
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
-- Высокий прыжок
---------------------------------------------------------------------------
local JUMP_BASE = 55
local JUMP_HOLD = 0.26

Jump = {
	Enabled = false,
	Power = 1.9,
	Key = Enum.KeyCode.B,
	Rebinding = false,
	Toggle = nil,
	Constraint = nil,
	Attachment = nil,
	Root = nil,
	BoostUntil = 0,
	LastAir = false,
	Hits = 0,
	Character = nil,
}

local function jumpClear()
	if Jump.Constraint then pcall(function() Jump.Constraint:Destroy() end) end
	if Jump.Attachment then pcall(function() Jump.Attachment:Destroy() end) end
	Jump.Constraint, Jump.Attachment, Jump.Root = nil, nil, nil
end

local function jumpAttach(character)
	jumpClear()
	Jump.BoostUntil = 0
	Jump.LastAir = false
	Jump.Character = character
	local humanoid = humanoidOf(character)
	if not humanoid then return end
	bind(humanoid:GetPropertyChangedSignal("Jump"), function()
		if humanoid.Jump then Jump.BoostUntil = clock() + JUMP_HOLD end
	end)
	bind(humanoid.StateChanged, function(_, new)
		if new == Enum.HumanoidStateType.Jumping then Jump.BoostUntil = clock() + JUMP_HOLD end
	end)
end

local function jumpSet(state)
	state = state and true or false
	Jump.Enabled = state
	if Jump.Toggle and Jump.Toggle:Get() ~= state then Jump.Toggle:Set(state) end
	if state then
		Jump.Hits = 0
		jumpAttach(LocalPlayer.Character)
	else
		jumpClear()
		Jump.BoostUntil = 0
	end
	Persist.queue()
end

local function jumpStep()
	local character = LocalPlayer.Character
	if not character then return end
	local humanoid = humanoidOf(character)
	local root = rootOf(character)
	if not root then return end

	local air = not isGrounded(character, root, humanoid)
	local velocity = root.AssemblyLinearVelocity
	if air and not Jump.LastAir and velocity.Y > -10 then
		Jump.BoostUntil = clock() + JUMP_HOLD
	end
	Jump.LastAir = air

	if not Jump.Enabled then
		if Jump.Constraint then jumpClear() end
		return
	end
	if character ~= Jump.Character then jumpAttach(character) end

	if clock() <= Jump.BoostUntil and air then
		if not (Jump.Constraint and Jump.Constraint.Parent) or Jump.Root ~= root then
			jumpClear()
			local attachment = Instance.new("Attachment")
			attachment.Parent = root
			local constraint = Instance.new("LinearVelocity")
			constraint.Attachment0 = attachment
			constraint.VelocityConstraintMode = Enum.VelocityConstraintMode.Vector
			constraint.ForceLimitsEnabled = false
			constraint.MaxForce = 1e6
			constraint.Parent = root
			Jump.Attachment, Jump.Constraint, Jump.Root = attachment, constraint, root
		end
		local target = JUMP_BASE * Jump.Power
		Jump.Constraint.VectorVelocity = Vector3.new(velocity.X, math.max(velocity.Y, target), velocity.Z)
		if Jump.Hits == 0 then
			Jump.Hits = 1
			notify("High Jump", "Импульс применён")
		end
	elseif Jump.Constraint then
		jumpClear()
	end
end

do
	section(movePage, "Высокий прыжок")
	Jump.Toggle = makeToggle(movePage, "Включить высокий прыжок", false, function(v)
		jumpSet(v)
	end)
	makeSlider(movePage, "Сила прыжка", 120, 400, 190, "%", function(v)
		Jump.Power = v / 100
		Persist.queue()
	end)
	local jumpBind = makeButton(movePage, "Сменить бинд", function()
		Jump.Rebinding = true
		paintBinds()
	end)
	binds.Jump = jumpBind:FindFirstChildOfClass("TextLabel")
	paintBinds()
end

if LocalPlayer.Character then
	task.defer(jumpAttach, LocalPlayer.Character)
end
bind(LocalPlayer.CharacterAdded, function(character)
	task.defer(jumpAttach, character)
	airClear()
	jumpClear()
end)

---------------------------------------------------------------------------
-- Aimbot
---------------------------------------------------------------------------
local AIM_BONES = { "Head", "Neck", "UpperTorso", "Torso", "HumanoidRootPart" }
local aimParams = RaycastParams.new()
aimParams.FilterType = Enum.RaycastFilterType.Exclude
aimParams.IgnoreWater = true

Aim = {
	Enabled = false,
	Hold = false,
	Holding = true,
	Key = Enum.KeyCode.E,
	Rebinding = false,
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
	local released = (clock() - Aim.MouseAt) < 0.14
	local current = Aim.Target

	for _, character in ipairs(chars:GetChildren()) do
		if character ~= me and (character ~= current or released) then
			if character:GetAttribute("Dead") ~= true and not (Aim.TeamCheck and isAlly(character)) then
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

	local now = clock()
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
		local root = rootOf(Aim.Target)
		if root then point = point + root.AssemblyLinearVelocity * Aim.Predict end
	end
	Aim.Point = point

	if Aim.Hold and not Aim.Holding then return end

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
		Aim.MouseAt = clock()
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
	makeToggle(combatPage, "Только по удержанию", false, function(v)
		Aim.Hold = v
		Aim.Holding = not v
		Persist.queue()
	end)
	local aimBind = makeButton(combatPage, "Сменить клавишу", function()
		Aim.Rebinding = true
		paintBinds()
	end)
	binds.Aim = aimBind:FindFirstChildOfClass("TextLabel")
	paintBinds()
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

local Shine = { Enabled = true, Phase = 0 }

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

local function shineDecorate(part, appearance)
	pcall(function()
		appearance.Metalness = 1
		appearance.Roughness = 0.06
	end)
	for _, child in ipairs(part:GetChildren()) do
		if child:IsA("Sparkles") then return end
	end
	local sparkles = Instance.new("Sparkles")
	sparkles.Color = Color3.fromRGB(255, 228, 242)
	sparkles.SparkleSize = 0.7
	sparkles.Parent = part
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
					if old:IsA("SurfaceAppearance") or old:IsA("Sparkles") then old:Destroy() end
				end
				local cloned = appearance:Clone()
				cloned.Parent = part
				if Shine.Enabled then shineDecorate(part, cloned) end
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
			if old:IsA("SurfaceAppearance") or old:IsA("Sparkles") then old:Destroy() end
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
			for _, glovePart in ipairs({ leftGlove, rightGlove }) do
				local cloned = appearance:Clone()
				cloned.Parent = glovePart
				if Shine.Enabled then shineDecorate(glovePart, cloned) end
			end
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

		makeToggle(weaponPage, "Блеск на свету", true, function(v)
			Shine.Enabled = v
			task.spawn(ApplySkin)
			task.spawn(ApplyGloves)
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
		version = 14,
		skins = {
			enabled = Skins.Enabled,
			knifeEnabled = Skins.KnifeEnabled,
			knifeModel = Skins.KnifeModel,
			gloveEnabled = Skins.GloveEnabled,
			gloveModel = Skins.GloveModel,
			shine = Shine.Enabled,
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
			airPower = floor(Air.Power * 100 + 0.5),
			airAccel = Air.Accel,
			wallsEnabled = Walls.Enabled,
			wallsAmount = floor(Walls.Amount * 100 + 0.5),
			wallsKey = Walls.Key.Name,
			smokeEnabled = Smoke.Enabled,
			smokeStrength = floor(Smoke.Strength * 100 + 0.5),
			flashEnabled = Flash.Enabled,
			fpsEnabled = Fps.Enabled,
			jumpEnabled = Jump.Enabled,
			jumpPower = floor(Jump.Power * 100 + 0.5),
			jumpKey = Jump.Key.Name,
			aimEnabled = Aim.Enabled,
			aimHold = Aim.Hold,
			aimKey = Aim.Key.Name,
			aimFov = Aim.Fov,
			aimSmooth = Aim.Smooth,
			aimBone = Aim.Bone,
			aimPredict = floor(Aim.Predict * 1000 + 0.5),
			aimVisible = Aim.Visible,
			aimTeamCheck = Aim.TeamCheck,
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

local function keyFrom(name, fallback)
	if type(name) ~= "string" then return fallback end
	local ok, code = pcall(function() return Enum.KeyCode[name] end)
	if ok and code then return code end
	return fallback
end

local function applyConfig(data)
	if type(data) ~= "table" then return end
	local s = data.skins or {}

	for weapon, raw in pairs(s.selections or {}) do
		local list = Skins.Lists[weapon]
		if type(list) == "table" and #list > 0 then
			local sel = raw
			if type(sel) == "table" then sel = sel[1] end
			if type(sel) ~= "string" or not table.find(list, sel) then sel = list[1] end
			Skins.Selections[weapon] = sel
			local handle = skinHandles[weapon] or knifeHandles[weapon]
			if handle then pcall(function() handle:Set(sel) end) end
		end
	end
	for glove, raw in pairs(s.gloves or {}) do
		local list = Skins.GloveSelections[glove]
		if type(list) == "table" and #list > 0 then
			local sel = raw
			if type(sel) == "table" then sel = sel[1] end
			if type(sel) ~= "string" or not table.find(list, sel) then sel = "Default" end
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
	Shine.Enabled = s.shine ~= false

	if skinToggle then skinToggle:Set(s.enabled == true) end
	if knifeToggle then knifeToggle:Set(s.knifeEnabled == true) end
	if gloveToggle then gloveToggle:Set(s.gloveEnabled == true) end

	local st = data.settings or {}

	if type(st.fovValue) == "number" and Fov.Slider then Fov.Slider:Set(st.fovValue) end
	if type(st.bhopMode) == "string" and bhopModeDropdown then bhopModeDropdown:Set(st.bhopMode) end
	if type(st.airPower) == "number" then Air.Power = clamp(st.airPower, 105, 260) / 100 end
	if type(st.airAccel) == "number" then Air.Accel = clamp(st.airAccel, 5, 120) end
	if type(st.wallsAmount) == "number" then
		Walls.Amount = clamp(st.wallsAmount, 5, 95) / 100
		if Walls.Slider then pcall(function() Walls.Slider:Set(floor(Walls.Amount * 100 + 0.5)) end) end
	end
	if type(st.wallsKey) == "string" then Walls.Key = keyFrom(st.wallsKey, Walls.Key) end
	if type(st.smokeStrength) == "number" then
		Smoke.Strength = clamp(st.smokeStrength, 30, 99) / 100
		if Smoke.Slider then pcall(function() Smoke.Slider:Set(floor(Smoke.Strength * 100 + 0.5)) end) end
	end
	if type(st.jumpPower) == "number" then Jump.Power = clamp(st.jumpPower, 120, 400) / 100 end
	if type(st.jumpKey) == "string" then Jump.Key = keyFrom(st.jumpKey, Jump.Key) end

	if type(st.aimFov) == "number" then Aim.Fov = clamp(st.aimFov, 20, 300) end
	if type(st.aimSmooth) == "number" then Aim.Smooth = clamp(st.aimSmooth, 0, 100) end
	if type(st.aimPredict) == "number" then Aim.Predict = clamp(st.aimPredict, 0, 300) / 1000 end
	if type(st.aimBone) == "string" and table.find(AIM_BONES, st.aimBone) then Aim.Bone = st.aimBone end
	if type(st.aimKey) == "string" then Aim.Key = keyFrom(st.aimKey, Aim.Key) end
	Aim.Visible = st.aimVisible ~= false
	Aim.TeamCheck = st.aimTeamCheck ~= false
	Aim.Hold = st.aimHold == true
	Aim.Holding = not Aim.Hold
	paintBinds()

	if Walls.Toggle then Walls.Toggle:Set(st.wallsEnabled == true) end
	if Smoke.Toggle then Smoke.Toggle:Set(st.smokeEnabled == true) end
	if Flash.Toggle then Flash.Toggle:Set(st.flashEnabled == true) end
	if Fps.Toggle then Fps.Toggle:Set(st.fpsEnabled == true) end
	if Jump.Toggle then Jump.Toggle:Set(st.jumpEnabled == true) end
	if bhopToggle then bhopToggle:Set(st.bhopEnabled == true) end
	if Fov.Toggle then Fov.Toggle:Set(st.fovEnabled == true) end
	if Aim.Toggle then Aim.Toggle:Set(st.aimEnabled == true) end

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

task.spawn(function()
	while true do
		task.wait(0.09)
		if Shine.Enabled and (Skins.Enabled or Skins.KnifeEnabled) then
			Shine.Phase = Shine.Phase + 0.4
			local wave = (math.sin(Shine.Phase) + 1) * 0.5
			local model = GetWeaponModel()
			if model then
				for _, d in ipairs(model:GetDescendants()) do
					if d:IsA("SurfaceAppearance") then
						d.Roughness = 0.04 + wave * 0.22
						d.Color = Color3.new(1, 1 - wave * 0.05, 1 - wave * 0.11)
					end
				end
			end
		end
	end
end)

---------------------------------------------------------------------------
-- Пайплайн
---------------------------------------------------------------------------
bind(RunService.Stepped, function(_, dt)
	jumpStep()
	airStep(dt)
end)

bind(RunService.Heartbeat, function()
	bhopFallback()

	if Walls.Enabled and #Walls.Queue > 0 then
		local processed = 0
		while #Walls.Queue > 0 and processed < WALL_CHUNK do
			local part = table.remove(Walls.Queue)
			processed = processed + 1
			if part and part.Parent and not Walls.Parts[part] then
				pcall(wallTrack, part)
			end
		end
	end

	local camera = workspace.CurrentCamera
	if not camera then return end
	if Fov.Enabled then
		if Fov.Original == nil then Fov.Original = camera.FieldOfView end
		if not isScoped() and math.abs(camera.FieldOfView - Fov.Value) > 0.1 then
			camera.FieldOfView = Fov.Value
		end
	elseif Fov.Original and not isScoped() then
		camera.FieldOfView = Fov.Original
		Fov.Original = nil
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
			paintBinds()
			Persist.queue()
			return
		end
		if Jump.Rebinding then
			Jump.Rebinding = false
			if input.KeyCode ~= Enum.KeyCode.Escape then Jump.Key = input.KeyCode end
			paintBinds()
			Persist.queue()
			return
		end
		if Aim.Rebinding then
			Aim.Rebinding = false
			if input.KeyCode ~= Enum.KeyCode.Escape then Aim.Key = input.KeyCode end
			paintBinds()
			Persist.queue()
			return
		end
		if Aim.Hold and input.KeyCode == Aim.Key then
			Aim.Holding = true
		end
	end
	if processed then return end
	if UserInputService:GetFocusedTextBox() then return end
	if input.KeyCode == Enum.KeyCode.RightShift then
		setMenu(not gui.Toggled)
		return
	end
	if input.KeyCode == Walls.Key then
		wallSet(not Walls.Enabled)
		return
	end
	if input.KeyCode == Jump.Key then
		jumpSet(not Jump.Enabled)
	end
end)

bind(UserInputService.InputEnded, function(input)
	if input.UserInputType == Enum.UserInputType.Keyboard and Aim.Hold and input.KeyCode == Aim.Key then
		Aim.Holding = false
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
	Walls.Rebinding, Jump.Rebinding, Aim.Rebinding = false, false, false
	pcall(wallRestore)
	pcall(smokeSet, false)
	pcall(flashSet, false)
	pcall(airClear)
	pcall(jumpClear)
	pcall(fpsSet, false)
	local camera = workspace.CurrentCamera
	if camera and Fov.Original then camera.FieldOfView = Fov.Original end
	for _, c in ipairs(Connections) do pcall(function() c:Disconnect() end) end
	screen:Destroy()
	if env.KittenScript == gui then env.KittenScript = nil end
end
env.KittenScript = gui

switchTab("Visuals")
notify("KittenScript", "Загружено. RightShift — меню.")
