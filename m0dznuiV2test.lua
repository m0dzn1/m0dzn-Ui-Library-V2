--[[
	m0dzn UI Library  v2.0.0
	Monochrome liquid-glass UI library for Roblox (Luau)

	local m0dzn = loadstring(game:HttpGet("https://raw.githubusercontent.com/YOUR_USERNAME/m0dzn-UI-V2/main/m0dzn_V2.lua"))()
	-- or: local m0dzn = require(path.to.m0dzn_V2)

	Window  : AddCategory, CreateTab, Toggle, SetVisible, IsVisible, SetToggleKey, SetWatermark, Destroy
	Tab     : CreateCard, Select
	Card    : CreateToggle, CreateCheckbox, CreateSlider, CreateDropdown, CreateKeybind,
	          CreateButton, CreateLabel, CreateTextbox, Set, Get
	Library : Notify, SaveConfig, LoadConfig, ListConfigs, DeleteConfig, Destroy

	Every input element accepts an optional `Flag = "name"` (used by the config system) and
	returns an object with :Set(value, silent) / :Get().
]]

local cloneref = cloneref or function(x) return x end

local Players          = cloneref(game:GetService("Players"))
local UserInputService = cloneref(game:GetService("UserInputService"))
local TweenService     = cloneref(game:GetService("TweenService"))
local RunService       = cloneref(game:GetService("RunService"))
local Lighting         = cloneref(game:GetService("Lighting"))
local HttpService      = cloneref(game:GetService("HttpService"))
local Stats            = cloneref(game:GetService("Stats"))
local CoreGui          = cloneref(game:GetService("CoreGui"))

local LocalPlayer = Players.LocalPlayer

local m0dzn = {
	Version = "2.0.0",
	Flags   = {},
	Setters = {},
	Getters = {},
	_binds  = {},
	_windows = {},
}

-- ───────────────────────────── theme ─────────────────────────────
local Theme = {
	Background = Color3.fromRGB(16, 16, 18),
	Sidebar    = Color3.fromRGB(8, 8, 10),
	Card       = Color3.fromRGB(24, 24, 27),
	White      = Color3.fromRGB(255, 255, 255),
	Text       = Color3.fromRGB(244, 244, 246),
	SubText    = Color3.fromRGB(150, 150, 156),
	Dim        = Color3.fromRGB(102, 102, 108),
	Accent     = Color3.fromRGB(255, 255, 255),
	AccentText = Color3.fromRGB(12, 12, 14),
	Off        = Color3.fromRGB(62, 62, 67),
	Dark       = Color3.fromRGB(18, 18, 20),
}

-- ───────────────────────────── helpers ─────────────────────────────
local function Create(class, props, kids)
	local inst = Instance.new(class)
	if inst:IsA("GuiObject") then
		inst.BorderSizePixel = 0
	end
	if inst:IsA("GuiButton") then
		inst.AutoButtonColor = false
	end
	local parent
	for k, v in pairs(props or {}) do
		if k == "Parent" then parent = v else inst[k] = v end
	end
	for _, kid in ipairs(kids or {}) do
		kid.Parent = inst
	end
	inst.Parent = parent
	return inst
end

local function Corner(r)
	return Create("UICorner", { CornerRadius = UDim.new(0, r) })
end

local function Stroke(transparency, thickness, color)
	return Create("UIStroke", {
		Color = color or Theme.White,
		Transparency = transparency or 0.9,
		Thickness = thickness or 1,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	})
end

local function Pad(l, t, r, b)
	return Create("UIPadding", {
		PaddingLeft = UDim.new(0, l or 0), PaddingTop = UDim.new(0, t or 0),
		PaddingRight = UDim.new(0, r or 0), PaddingBottom = UDim.new(0, b or 0),
	})
end

local function Text(props, kids)
	local p = {
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamMedium,
		TextSize = 14,
		TextColor3 = Theme.Text,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Center,
		Text = "",
	}
	for k, v in pairs(props) do p[k] = v end
	return Create("TextLabel", p, kids)
end

local function Tween(obj, time, props, style, dir)
	local tw = TweenService:Create(obj, TweenInfo.new(time or 0.2, style or Enum.EasingStyle.Quint, dir or Enum.EasingDirection.Out), props)
	tw:Play()
	return tw
end

local function Safe(fn, ...)
	if type(fn) == "function" then
		local ok, err = pcall(fn, ...)
		if not ok then warn("[m0dzn] callback error: " .. tostring(err)) end
	end
end

local Conns = {}
local function Bind(signal, fn)
	local c = signal:Connect(fn)
	Conns[#Conns + 1] = c
	return c
end

local function ProtectParent(gui)
	if syn and syn.protect_gui then pcall(syn.protect_gui, gui) end
	local ok = false
	if gethui then
		ok = pcall(function() gui.Parent = gethui() end)
	end
	if not ok or not gui.Parent then
		ok = pcall(function() gui.Parent = CoreGui end)
	end
	if not ok or not gui.Parent then
		gui.Parent = LocalPlayer:WaitForChild("PlayerGui")
	end
end

local function RandomName()
	return HttpService:GenerateGUID(false):gsub("-", ""):sub(1, 16)
end

local function Decimals(n)
	local d = tostring(n):match("%.(%d+)")
	return d and #d or 0
end

local function ValidIcon(icon)
	if type(icon) == "number" then return "rbxassetid://" .. icon end
	if type(icon) == "string" and icon:match("%d") then return icon end
	return nil
end

local function KeyName(key)
	if key == nil then return "None" end
	if typeof(key) == "EnumItem" then
		if key.EnumType == Enum.UserInputType then
			return (key.Name:gsub("MouseButton", "Mouse "))
		end
		return key.Name
	end
	return tostring(key)
end

local function MatchesInput(key, input)
	if key == nil then return false end
	if key.EnumType == Enum.KeyCode then return input.KeyCode == key end
	return input.UserInputType == key
end

local function IsClick(input)
	return input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch
end

-- ───────────────────────────── configs ─────────────────────────────
local CONFIG_DIR = "m0dzn_v2"
local CONFIG_SUB = CONFIG_DIR .. "/configs"

local function HasFS()
	return writefile and readfile and isfolder and makefolder and true or false
end

local function EnsureFolders()
	if not isfolder(CONFIG_DIR) then makefolder(CONFIG_DIR) end
	if not isfolder(CONFIG_SUB) then makefolder(CONFIG_SUB) end
end

local function Encode(v)
	if typeof(v) == "EnumItem" then return { __enum = tostring(v) } end
	return v
end

local function Decode(v)
	if type(v) == "table" and v.__enum then
		local parts = string.split(v.__enum, ".")
		local ok, item = pcall(function() return Enum[parts[2]][parts[3]] end)
		return ok and item or nil
	end
	return v
end

local function Register(flag, getter, setter)
	if not flag then return end
	m0dzn.Getters[flag] = getter
	m0dzn.Setters[flag] = setter
end

function m0dzn:SaveConfig(name)
	if not HasFS() then return false, "filesystem unavailable" end
	EnsureFolders()
	local data = {}
	for flag, getter in pairs(self.Getters) do
		local ok, v = pcall(getter)
		if ok and v ~= nil then data[flag] = Encode(v) end
	end
	local ok, err = pcall(function()
		writefile(CONFIG_SUB .. "/" .. name .. ".json", HttpService:JSONEncode(data))
	end)
	return ok, err
end

function m0dzn:LoadConfig(name)
	if not HasFS() then return false, "filesystem unavailable" end
	local path = CONFIG_SUB .. "/" .. name .. ".json"
	if not (isfile and isfile(path)) then return false, "config not found" end
	local ok, data = pcall(function() return HttpService:JSONDecode(readfile(path)) end)
	if not ok then return false, "invalid config" end
	for flag, value in pairs(data) do
		local setter = self.Setters[flag]
		if setter then pcall(setter, Decode(value)) end
	end
	return true
end

function m0dzn:ListConfigs()
	local out = {}
	if not (HasFS() and listfiles) then return out end
	EnsureFolders()
	for _, file in ipairs(listfiles(CONFIG_SUB)) do
		local n = file:match("([^/\\]+)%.json$")
		if n then out[#out + 1] = n end
	end
	table.sort(out)
	return out
end

function m0dzn:DeleteConfig(name)
	if not (HasFS() and delfile) then return false end
	local path = CONFIG_SUB .. "/" .. name .. ".json"
	if isfile and isfile(path) then delfile(path) return true end
	return false
end

-- ───────────────────────────── switch ─────────────────────────────
local function MakeSwitch(parent, default, onChange)
	local state = default and true or false
	local track = Create("Frame", {
		Name = "Switch",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, 0, 0.5, 0),
		Size = UDim2.fromOffset(40, 22),
		BackgroundColor3 = state and Theme.Accent or Theme.Off,
		Parent = parent,
	}, { Corner(11) })
	local knob = Create("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = state and UDim2.new(1, -11, 0.5, 0) or UDim2.new(0, 11, 0.5, 0),
		Size = UDim2.fromOffset(16, 16),
		BackgroundColor3 = state and Theme.AccentText or Theme.SubText,
		Parent = track,
	}, { Corner(8) })
	local btn = Create("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", Parent = track })

	local obj = { Instance = track }
	function obj:Set(v, silent)
		v = v and true or false
		local changed = v ~= state
		state = v
		Tween(track, 0.2, { BackgroundColor3 = state and Theme.Accent or Theme.Off })
		Tween(knob, 0.2, {
			Position = state and UDim2.new(1, -11, 0.5, 0) or UDim2.new(0, 11, 0.5, 0),
			BackgroundColor3 = state and Theme.AccentText or Theme.SubText,
		})
		if changed and not silent and onChange then onChange(state) end
	end
	function obj:Get() return state end
	btn.MouseButton1Click:Connect(function() obj:Set(not state) end)
	return obj
end

-- ───────────────────────────── notifications ─────────────────────────────
local NotifyGui, NotifyHolder
local notifyOrder = 0

function m0dzn:Notify(cfg)
	cfg = cfg or {}
	local duration = cfg.Duration or 4

	if not NotifyGui or not NotifyGui.Parent then
		NotifyGui = Create("ScreenGui", {
			Name = RandomName(), ResetOnSpawn = false, IgnoreGuiInset = true,
			ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 1001,
		})
		ProtectParent(NotifyGui)
		NotifyHolder = Create("Frame", {
			AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -20, 1, -20),
			Size = UDim2.new(0, 300, 1, -40), BackgroundTransparency = 1, Parent = NotifyGui,
		}, {
			Create("UIListLayout", {
				SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 8),
				VerticalAlignment = Enum.VerticalAlignment.Bottom,
				HorizontalAlignment = Enum.HorizontalAlignment.Right,
			}),
		})
	end

	notifyOrder += 1
	local wrapper = Create("Frame", {
		Size = UDim2.fromOffset(300, 0), AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1, LayoutOrder = notifyOrder, Parent = NotifyHolder,
	})
	local toast = Create("CanvasGroup", {
		Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
		Position = UDim2.fromOffset(40, 0),
		BackgroundColor3 = Theme.Dark, BackgroundTransparency = 0.08, GroupTransparency = 1,
		Parent = wrapper,
	}, { Corner(12), Stroke(0.85) })

	local content = Create("Frame", {
		Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1, Parent = toast,
	}, {
		Pad(16, 13, 16, 15),
		Create("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 4) }),
	})
	Text({
		Text = cfg.Title or "m0dzn", Font = Enum.Font.GothamBold, TextSize = 14,
		Size = UDim2.new(1, 0, 0, 18), LayoutOrder = 1, Parent = content,
	})
	if cfg.Content and cfg.Content ~= "" then
		Text({
			Text = cfg.Content, Font = Enum.Font.Gotham, TextSize = 13, TextColor3 = Theme.SubText,
			TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top,
			Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
			LayoutOrder = 2, Parent = content,
		})
	end

	local bar = Create("Frame", {
		AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 2),
		BackgroundColor3 = Theme.Accent, BackgroundTransparency = 0.3, Parent = toast,
	})

	local closed = false
	local function close()
		if closed then return end
		closed = true
		Tween(toast, 0.3, { GroupTransparency = 1, Position = UDim2.fromOffset(40, 0) })
		task.delay(0.32, function() wrapper:Destroy() end)
	end

	Tween(toast, 0.35, { GroupTransparency = 0, Position = UDim2.fromOffset(0, 0) })
	Tween(bar, duration, { Size = UDim2.new(0, 0, 0, 2) }, Enum.EasingStyle.Linear)
	task.delay(duration, close)

	local click = Create("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", ZIndex = 5, Parent = toast })
	click.MouseButton1Click:Connect(close)
end

-- ───────────────────────────── global input ─────────────────────────────
local capture -- function(input) -> consumes the next key press (keybind rebinding)

local inputHooked = false
local function HookInput()
	if inputHooked then return end
	inputHooked = true
	Bind(UserInputService.InputBegan, function(input, gp)
		if capture then
			local fn = capture
			capture = nil
			fn(input)
			return
		end
		if UserInputService:GetFocusedTextBox() then return end

		for _, win in ipairs(m0dzn._windows) do
			if input.KeyCode ~= Enum.KeyCode.Unknown and input.KeyCode == win._toggleKey() then
				win:Toggle()
			end
		end

		if gp then return end
		for _, bind in ipairs(m0dzn._binds) do
			local key = bind.Get()
			if key and MatchesInput(key, input) then
				Safe(bind.Pressed, key)
			end
		end
	end)
end

-- ───────────────────────────── window ─────────────────────────────
function m0dzn:CreateWindow(cfg)
	cfg = cfg or {}
	local Title    = cfg.Title or "m0dzn"
	local Subtitle = cfg.Subtitle or "V2"
	local ToggleKey = cfg.ToggleKey or Enum.KeyCode.RightShift

	local Window = { Tabs = {}, _toggleKey = function() return ToggleKey end }
	self._windows[#self._windows + 1] = Window
	HookInput()

	local Gui = Create("ScreenGui", {
		Name = RandomName(), ResetOnSpawn = false, IgnoreGuiInset = true,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 1000,
	})
	ProtectParent(Gui)

	local Blur
	if cfg.BlurEffect == true then
		Blur = Create("BlurEffect", { Name = "m0dzn_Blur_" .. RandomName(), Size = 0, Parent = Lighting })
	end

	-- layout shell
	local Holder = Create("Frame", {
		Name = "Holder", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(830, 580), BackgroundTransparency = 1, Visible = false, Parent = Gui,
	})

	local function fitSize()
		local cam = workspace.CurrentCamera
		local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
		Holder.Size = UDim2.fromOffset(math.min(830, vp.X - 30), math.min(580, vp.Y - 30))
	end
	fitSize()
	if workspace.CurrentCamera then
		Bind(workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"), fitSize)
	end

	local Main = Create("CanvasGroup", {
		Name = "Main", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 0, GroupTransparency = 1, Parent = Holder,
	}, { Corner(16) })
	local MainScale = Create("UIScale", { Scale = 0.94, Parent = Main })

	-- liquid glass: tinted base + diagonal sheen + gradient rim
	Create("UIGradient", {
		Rotation = 40,
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(44, 44, 48)),
			ColorSequenceKeypoint.new(0.45, Color3.fromRGB(20, 20, 22)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(12, 12, 14)),
		}),
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.04),
			NumberSequenceKeypoint.new(1, 0.1),
		}),
		Parent = Main,
	})
	local rim = Stroke(0.55, 1)
	rim.Parent = Main
	Create("UIGradient", {
		Rotation = 60,
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.2),
			NumberSequenceKeypoint.new(0.5, 0.85),
			NumberSequenceKeypoint.new(1, 0.5),
		}),
		Parent = rim,
	})
	Create("Frame", {
		Name = "Sheen", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Theme.White, Parent = Main,
	}, {
		Create("UIGradient", {
			Rotation = 28,
			Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0.93),
				NumberSequenceKeypoint.new(0.22, 0.985),
				NumberSequenceKeypoint.new(0.5, 1),
				NumberSequenceKeypoint.new(0.78, 0.975),
				NumberSequenceKeypoint.new(1, 0.95),
			}),
		}),
	})

	-- sidebar
	local SIDEBAR_W = 172
	local Sidebar = Create("Frame", {
		Name = "Sidebar", Size = UDim2.new(0, SIDEBAR_W, 1, 0),
		BackgroundColor3 = Theme.Sidebar, BackgroundTransparency = 0.55, Parent = Main,
	}, {
		Create("Frame", {
			AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.new(0, 1, 1, 0),
			BackgroundColor3 = Theme.White, BackgroundTransparency = 0.93,
		}),
	})

	local Brand = Create("Frame", {
		Name = "Brand", Size = UDim2.new(1, 0, 0, 78), BackgroundTransparency = 1, Parent = Sidebar,
	}, {
		Pad(20, 0, 10, 0),
		Create("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Center,
			Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	})
	Text({
		Text = Title, Font = Enum.Font.GothamBlack, TextSize = 26,
		Size = UDim2.fromOffset(0, 30), AutomaticSize = Enum.AutomaticSize.X, LayoutOrder = 1, Parent = Brand,
	})
	if Subtitle ~= "" then
		Text({
			Text = Subtitle, Font = Enum.Font.GothamBold, TextSize = 11, TextColor3 = Theme.SubText,
			TextXAlignment = Enum.TextXAlignment.Center,
			Size = UDim2.fromOffset(0, 18), AutomaticSize = Enum.AutomaticSize.X,
			BackgroundTransparency = 0.9, BackgroundColor3 = Theme.White, LayoutOrder = 2, Parent = Brand,
		}, { Corner(6), Pad(7, 0, 7, 0) })
	end

	local Nav = Create("ScrollingFrame", {
		Name = "Nav", Position = UDim2.fromOffset(0, 78), Size = UDim2.new(1, 0, 1, -78),
		BackgroundTransparency = 1, ScrollBarThickness = 0, CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y, Parent = Sidebar,
	}, {
		Pad(12, 0, 12, 12),
		Create("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 4) }),
	})

	-- content
	local Content = Create("Frame", {
		Name = "Content", Position = UDim2.fromOffset(SIDEBAR_W, 0), Size = UDim2.new(1, -SIDEBAR_W, 1, 0),
		BackgroundTransparency = 1, Parent = Main,
	})
	local HeaderTitle = Text({
		Text = "", Font = Enum.Font.GothamMedium, TextSize = 21,
		Position = UDim2.fromOffset(22, 0), Size = UDim2.new(1, -44, 0, 56), Parent = Content,
	})
	local Pages = Create("Frame", {
		Name = "Pages", Position = UDim2.fromOffset(0, 56), Size = UDim2.new(1, 0, 1, -56),
		BackgroundTransparency = 1, ClipsDescendants = true, Parent = Content,
	})

	-- dragging
	local DragZone = Create("Frame", {
		Name = "DragZone", Size = UDim2.new(1, 0, 0, 56), BackgroundTransparency = 1, Parent = Main,
	})
	local dragging, dragStart, startPos
	DragZone.InputBegan:Connect(function(input)
		if IsClick(input) then
			dragging = true
			dragStart = input.Position
			startPos = Holder.Position
			input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End then dragging = false end
			end)
		end
	end)
	Bind(UserInputService.InputChanged, function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			local d = input.Position - dragStart
			Holder.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
		end
	end)

	-- open / close
	local visible = false
	local token = 0
	function Window:SetVisible(v)
		v = v and true or false
		if v == visible then return end
		visible = v
		token += 1
		local my = token
		if v then
			Holder.Visible = true
			Tween(Main, 0.3, { GroupTransparency = 0 })
			Tween(MainScale, 0.4, { Scale = 1 }, Enum.EasingStyle.Back)
			if Blur then Tween(Blur, 0.35, { Size = 16 }) end
		else
			Tween(Main, 0.22, { GroupTransparency = 1 })
			Tween(MainScale, 0.22, { Scale = 0.95 })
			if Blur then Tween(Blur, 0.25, { Size = 0 }) end
			task.delay(0.25, function()
				if token == my then Holder.Visible = false end
			end)
		end
	end
	function Window:Toggle() self:SetVisible(not visible) end
	function Window:IsVisible() return visible end
	function Window:SetToggleKey(key) ToggleKey = key end

	-- watermark
	local Watermark
	if cfg.Watermark then
		Watermark = Create("Frame", {
			Name = "Watermark", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -24, 0, 20),
			Size = UDim2.fromOffset(0, 40), AutomaticSize = Enum.AutomaticSize.X,
			BackgroundColor3 = Theme.Dark, BackgroundTransparency = 0.2, Parent = Gui,
		}, {
			Corner(12), Stroke(0.88), Pad(16, 0, 16, 0),
			Create("UIListLayout", {
				FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Center,
				Padding = UDim.new(0, 12), SortOrder = Enum.SortOrder.LayoutOrder,
			}),
		})
		local order = 0
		local function segment(txt, font, size, color)
			order += 1
			return Text({
				Text = txt, Font = font or Enum.Font.GothamMedium, TextSize = size or 13,
				TextColor3 = color or Theme.Text, Size = UDim2.fromOffset(0, 40),
				AutomaticSize = Enum.AutomaticSize.X, LayoutOrder = order, Parent = Watermark,
			})
		end
		local function sep()
			order += 1
			Create("Frame", {
				Size = UDim2.fromOffset(1, 16), BackgroundColor3 = Theme.White, BackgroundTransparency = 0.88,
				LayoutOrder = order, Parent = Watermark,
			})
		end
		segment(Title, Enum.Font.GothamBlack, 16); sep()
		local fpsL  = segment("60 FPS"); sep()
		local pingL = segment("0 ms");   sep()
		local ftL   = segment("0.0 ms"); sep()
		local timeL = segment(os.date("%H:%M"))

		local frames, acc = 0, 0
		Bind(RunService.RenderStepped, function(dt)
			frames += 1
			acc += dt
			if acc >= 0.5 then
				local ping = 0
				pcall(function() ping = math.floor(Stats.Network.ServerStatsItem["Data Ping"]:GetValue() + 0.5) end)
				fpsL.Text  = math.floor(frames / acc + 0.5) .. " FPS"
				ftL.Text   = string.format("%.1f ms", acc / frames * 1000)
				pingL.Text = ping .. " ms"
				timeL.Text = os.date("%H:%M")
				frames, acc = 0, 0
			end
		end)
	end
	function Window:SetWatermark(v)
		if Watermark then Watermark.Visible = v and true or false end
	end

	-- categories & tabs
	local navOrder = 0
	local firstCategory = true
	local Active

	function Window:AddCategory(name)
		navOrder += 1
		local holder = Create("Frame", {
			Name = "Category_" .. name, Size = UDim2.new(1, 0, 0, firstCategory and 24 or 38),
			BackgroundTransparency = 1, LayoutOrder = navOrder, Parent = Nav,
		})
		Text({
			Text = name, Font = Enum.Font.GothamMedium, TextSize = 12, TextColor3 = Theme.Dim,
			AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 8, 1, -4), Size = UDim2.new(1, -8, 0, 16),
			Parent = holder,
		})
		firstCategory = false
	end

	local function setTabActive(tab, on)
		if on then
			Tween(tab.Button, 0.25, { BackgroundTransparency = 0 })
			Tween(tab.Label, 0.25, { TextColor3 = Theme.AccentText })
			if tab.Icon then Tween(tab.Icon, 0.25, { ImageColor3 = Theme.AccentText }) end
			tab.Page.Visible = true
			tab.Page.GroupTransparency = 1
			tab.Page.Position = UDim2.fromOffset(0, 12)
			Tween(tab.Page, 0.3, { GroupTransparency = 0, Position = UDim2.fromOffset(0, 0) })
		else
			Tween(tab.Button, 0.25, { BackgroundTransparency = 1 })
			Tween(tab.Label, 0.25, { TextColor3 = Theme.SubText })
			if tab.Icon then Tween(tab.Icon, 0.25, { ImageColor3 = Theme.SubText }) end
			tab.Page.Visible = false
		end
	end

	function Window:CreateTab(tcfg)
		tcfg = tcfg or {}
		navOrder += 1
		local Tab = { Name = tcfg.Name or "Tab" }
		local iconId = ValidIcon(tcfg.Icon)

		local btn = Create("TextButton", {
			Name = "Tab_" .. Tab.Name, Size = UDim2.new(1, 0, 0, 38), BackgroundColor3 = Theme.Accent,
			BackgroundTransparency = 1, Text = "", LayoutOrder = navOrder, Parent = Nav,
		}, { Corner(9) })
		if iconId then
			Tab.Icon = Create("ImageLabel", {
				AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 12, 0.5, 0), Size = UDim2.fromOffset(18, 18),
				BackgroundTransparency = 1, Image = iconId, ImageColor3 = Theme.SubText, Parent = btn,
			})
		end
		Tab.Label = Text({
			Text = Tab.Name, TextColor3 = Theme.SubText, TextSize = 14,
			Position = UDim2.fromOffset(iconId and 40 or 14, 0), Size = UDim2.new(1, -(iconId and 48 or 22), 1, 0), Parent = btn,
		})
		Tab.Button = btn

		Tab.Page = Create("CanvasGroup", {
			Name = "Page_" .. Tab.Name, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1,
			Visible = false, Parent = Pages,
		})
		local scroll = Create("ScrollingFrame", {
			Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ScrollBarThickness = 3,
			ScrollBarImageColor3 = Theme.White, ScrollBarImageTransparency = 0.7,
			CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y,
			ScrollingDirection = Enum.ScrollingDirection.Y, Parent = Tab.Page,
		})
		local grid = Create("Frame", {
			Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Parent = scroll,
		}, { Pad(20, 4, 20, 20) })
		local function column(xs, xo)
			return Create("Frame", {
				Position = UDim2.new(xs, xo, 0, 0), Size = UDim2.new(0.5, -7, 0, 0),
				AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Parent = grid,
			}, { Create("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 14) }) })
		end
		-- the grid's UIPadding shifts children; columns are children of grid so they inherit it
		local Left  = column(0, 0)
		local Right = column(0.5, 7)
		local cardOrder = 0

		btn.MouseEnter:Connect(function()
			if Active ~= Tab then Tween(btn, 0.15, { BackgroundTransparency = 0.9 }) end
		end)
		btn.MouseLeave:Connect(function()
			if Active ~= Tab then Tween(btn, 0.15, { BackgroundTransparency = 1 }) end
		end)

		function Tab:Select()
			if Active == Tab then return end
			if Active then setTabActive(Active, false) end
			Active = Tab
			HeaderTitle.Text = Tab.Name
			setTabActive(Tab, true)
		end
		btn.MouseButton1Click:Connect(function() Tab:Select() end)

		-- ───────────── cards ─────────────
		function Tab:CreateCard(ccfg)
			ccfg = ccfg or {}
			cardOrder += 1
			local Card = { Value = true }
			local column = (ccfg.Column == "Right") and Right or Left

			local frame = Create("Frame", {
				Name = "Card_" .. (ccfg.Name or ""), Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
				BackgroundColor3 = Theme.Card, BackgroundTransparency = 0.3, LayoutOrder = cardOrder, Parent = column,
			}, { Corner(12), Stroke(0.9) })

			local inner = Create("Frame", {
				Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Parent = frame,
			}, { Create("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }) })

			local header = Create("Frame", {
				Size = UDim2.new(1, 0, 0, 48), BackgroundTransparency = 1, LayoutOrder = 1, Parent = inner,
			})
			Text({
				Text = ccfg.Name or "Card", TextSize = 15,
				Position = UDim2.fromOffset(16, 0), Size = UDim2.new(1, -90, 1, 0), Parent = header,
			})
			Create("Frame", {
				AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 1),
				BackgroundColor3 = Theme.White, BackgroundTransparency = 0.93, Parent = header,
			})

			local Body = Create("CanvasGroup", {
				Name = "Body", Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
				BackgroundTransparency = 1, LayoutOrder = 2, Parent = inner,
			}, {
				Pad(16, 14, 16, 16),
				Create("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 12) }),
			})
			-- swallows input over the body while the card toggle is off (frame has no layout, so it's safe here)
			local Blocker = Create("TextButton", {
				Name = "Blocker", Position = UDim2.fromOffset(0, 48), Size = UDim2.new(1, 0, 1, -48),
				BackgroundTransparency = 1, Text = "", Active = true, ZIndex = 50, Visible = false, Parent = frame,
			})

			local function applyCardState(on)
				Card.Value = on
				Blocker.Visible = not on
				Tween(Body, 0.25, { GroupTransparency = on and 0 or 0.55 })
			end

			if ccfg.HasToggle then
				local default = ccfg.Default
				if default == nil then default = true end
				local sw = MakeSwitch(header, default, function(s)
					applyCardState(s)
					Safe(ccfg.Callback, s)
				end)
				sw.Instance.Position = UDim2.new(1, -16, 0.5, 0)
				Card.Switch = sw
				applyCardState(default)
				Body.GroupTransparency = default and 0 or 0.55
				Register(ccfg.Flag, function() return sw:Get() end, function(v) sw:Set(v) end)
				function Card:Set(v, silent) sw:Set(v, silent) end
				function Card:Get() return sw:Get() end
			else
				function Card:Get() return true end
				function Card:Set() end
			end

			local order = 0
			local function nextOrder() order += 1 return order end

			local function row(height)
				return Create("Frame", {
					Size = UDim2.new(1, 0, 0, height), BackgroundTransparency = 1,
					LayoutOrder = nextOrder(), Parent = Body,
				})
			end

			-- toggle
			function Card:CreateToggle(cfg)
				local r = row(28)
				Text({ Text = cfg.Name or "Toggle", Size = UDim2.new(1, -52, 1, 0), Parent = r })
				local obj
				obj = MakeSwitch(r, cfg.Default, function(s)
					if cfg.Flag then m0dzn.Flags[cfg.Flag] = s end
					Safe(cfg.Callback, s)
				end)
				if cfg.Flag then m0dzn.Flags[cfg.Flag] = obj:Get() end
				Register(cfg.Flag, function() return obj:Get() end, function(v) obj:Set(v) end)
				return obj
			end

			-- checkbox
			function Card:CreateCheckbox(cfg)
				local state = cfg.Default and true or false
				local r = row(26)
				local hit = Create("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", Parent = r })
				local box = Create("Frame", {
					AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 0, 0.5, 0), Size = UDim2.fromOffset(18, 18),
					BackgroundColor3 = state and Theme.Accent or Theme.White,
					BackgroundTransparency = state and 0 or 0.9, Parent = r,
				}, { Corner(5) })
				local stroke = Stroke(state and 1 or 0.8, 1)
				stroke.Parent = box
				local check = Text({
					Text = "✓", Font = Enum.Font.GothamBold, TextSize = 13, TextColor3 = Theme.AccentText,
					TextXAlignment = Enum.TextXAlignment.Center, Size = UDim2.fromScale(1, 1),
					TextTransparency = state and 0 or 1, Parent = box,
				})
				local lbl = Text({
					Text = cfg.Name or "Checkbox", TextColor3 = state and Theme.Text or Theme.SubText,
					Position = UDim2.fromOffset(28, 0), Size = UDim2.new(1, -28, 1, 0), Parent = r,
				})
				local obj = {}
				function obj:Set(v, silent)
					v = v and true or false
					local changed = v ~= state
					state = v
					Tween(box, 0.2, { BackgroundColor3 = state and Theme.Accent or Theme.White, BackgroundTransparency = state and 0 or 0.9 })
					Tween(stroke, 0.2, { Transparency = state and 1 or 0.8 })
					Tween(check, 0.2, { TextTransparency = state and 0 or 1 })
					Tween(lbl, 0.2, { TextColor3 = state and Theme.Text or Theme.SubText })
					if changed then
						if cfg.Flag then m0dzn.Flags[cfg.Flag] = state end
						if not silent then Safe(cfg.Callback, state) end
					end
				end
				function obj:Get() return state end
				hit.MouseButton1Click:Connect(function() obj:Set(not state) end)
				if cfg.Flag then m0dzn.Flags[cfg.Flag] = state end
				Register(cfg.Flag, function() return state end, function(v) obj:Set(v) end)
				return obj
			end

			-- slider
			function Card:CreateSlider(cfg)
				local min, max = cfg.Min or 0, cfg.Max or 100
				local inc = cfg.Increment or 1
				local suffix = cfg.Suffix or ""
				local dec = Decimals(inc)
				local value = math.clamp(cfg.Default or min, min, max)

				local r = row(42)
				Text({ Text = cfg.Name or "Slider", Size = UDim2.new(0.6, 0, 0, 18), Parent = r })
				local valLbl = Text({
					TextColor3 = Theme.SubText, TextXAlignment = Enum.TextXAlignment.Right,
					AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.new(0.4, 0, 0, 18), Parent = r,
				})
				local track = Create("Frame", {
					Position = UDim2.fromOffset(0, 30), Size = UDim2.new(1, 0, 0, 4),
					BackgroundColor3 = Theme.White, BackgroundTransparency = 0.88, Parent = r,
				}, { Corner(2) })
				local fill = Create("Frame", {
					Size = UDim2.fromScale(0, 1), BackgroundColor3 = Theme.Accent, Parent = track,
				}, { Corner(2) })
				local knob = Create("Frame", {
					AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0, 0.5), Size = UDim2.fromOffset(13, 13),
					BackgroundColor3 = Theme.Dark, ZIndex = 2, Parent = track,
				}, { Corner(7), Stroke(0, 2, Theme.Accent) })

				local function fmt(v) return string.format("%." .. dec .. "f", v) .. suffix end
				local function render()
					local a = (max == min) and 0 or (value - min) / (max - min)
					fill.Size = UDim2.fromScale(a, 1)
					knob.Position = UDim2.new(a, 0, 0.5, 0)
					valLbl.Text = fmt(value)
				end
				render()

				local obj = {}
				function obj:Set(v, silent)
					v = tonumber(v)
					if not v then return end
					v = min + math.floor((v - min) / inc + 0.5) * inc
					v = tonumber(string.format("%." .. dec .. "f", math.clamp(v, min, max)))
					local changed = v ~= value
					value = v
					render()
					if changed then
						if cfg.Flag then m0dzn.Flags[cfg.Flag] = value end
						if not silent then Safe(cfg.Callback, value) end
					end
				end
				function obj:Get() return value end

				local sliding = false
				local function fromX(x)
					local rel = math.clamp((x - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1), 0, 1)
					obj:Set(min + (max - min) * rel)
				end
				local hit = Create("TextButton", {
					Position = UDim2.fromOffset(-6, 20), Size = UDim2.new(1, 12, 0, 22),
					BackgroundTransparency = 1, Text = "", Parent = r,
				})
				hit.InputBegan:Connect(function(input)
					if IsClick(input) then
						sliding = true
						Tween(knob, 0.12, { Size = UDim2.fromOffset(15, 15) })
						fromX(input.Position.X)
					end
				end)
				Bind(UserInputService.InputChanged, function(input)
					if sliding and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
						fromX(input.Position.X)
					end
				end)
				Bind(UserInputService.InputEnded, function(input)
					if sliding and IsClick(input) then
						sliding = false
						Tween(knob, 0.12, { Size = UDim2.fromOffset(13, 13) })
					end
				end)

				if cfg.Flag then m0dzn.Flags[cfg.Flag] = value end
				Register(cfg.Flag, function() return value end, function(v) obj:Set(v) end)
				return obj
			end

			-- dropdown (single or multi)
			function Card:CreateDropdown(cfg)
				local multi = cfg.Multi == true
				local options = cfg.Options or {}
				local HEADER, ITEM = 34, 28
				local selected
				if multi then
					selected = {}
					if type(cfg.Default) == "table" then
						for _, v in ipairs(cfg.Default) do selected[v] = true end
					end
				else
					selected = cfg.Default or options[1]
				end
				local open = false

				local container = Create("Frame", {
					Size = UDim2.new(1, 0, 0, HEADER), BackgroundTransparency = 1, ClipsDescendants = true,
					LayoutOrder = nextOrder(), Parent = Body,
				})
				local header = Create("TextButton", {
					Size = UDim2.new(1, 0, 0, HEADER), BackgroundColor3 = Theme.White, BackgroundTransparency = 0.93,
					Text = "", Parent = container,
				}, { Corner(8) })
				Text({
					Text = cfg.Name or "Dropdown", TextColor3 = Theme.Dim,
					Position = UDim2.fromOffset(12, 0), Size = UDim2.new(0.4, -12, 1, 0), Parent = header,
				})
				local valueLbl = Text({
					TextXAlignment = Enum.TextXAlignment.Right, TextTruncate = Enum.TextTruncate.AtEnd,
					Position = UDim2.new(0.4, 0, 0, 0), Size = UDim2.new(0.6, -32, 1, 0), Parent = header,
				})
				local chevron = Text({
					Text = "▾", TextSize = 14, TextColor3 = Theme.SubText, TextXAlignment = Enum.TextXAlignment.Center,
					AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 0), Size = UDim2.fromOffset(18, HEADER), Parent = header,
				})
				local list = Create("Frame", {
					Position = UDim2.fromOffset(0, HEADER + 4), Size = UDim2.new(1, 0, 0, #options * ITEM),
					BackgroundTransparency = 1, Parent = container,
				}, { Create("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }) })

				local obj = {}
				local items = {}

				local function listHeight() return #options * ITEM end
				local function openHeight() return HEADER + 6 + listHeight() end

				local function valueText()
					if multi then
						local t = {}
						for _, o in ipairs(options) do if selected[o] then t[#t + 1] = o end end
						return #t > 0 and table.concat(t, ", ") or "None"
					end
					return selected ~= nil and tostring(selected) or "None"
				end

				local function currentValue()
					if multi then
						local t = {}
						for _, o in ipairs(options) do if selected[o] then t[#t + 1] = o end end
						return t
					end
					return selected
				end

				local function paintItems()
					for _, it in ipairs(items) do
						local on = multi and selected[it.Option] or (not multi and selected == it.Option)
						Tween(it.Button, 0.15, { BackgroundTransparency = on and 0.9 or 1 })
						Tween(it.Label, 0.15, { TextColor3 = on and Theme.Text or Theme.SubText })
						Tween(it.Mark, 0.15, { TextTransparency = on and 0 or 1 })
					end
					valueLbl.Text = valueText()
				end

				local function setOpen(v)
					open = v
					Tween(container, 0.28, { Size = UDim2.new(1, 0, 0, open and openHeight() or HEADER) })
					Tween(chevron, 0.28, { Rotation = open and 180 or 0 })
				end

				local function emit()
					if cfg.Flag then m0dzn.Flags[cfg.Flag] = currentValue() end
					Safe(cfg.Callback, currentValue())
				end

				local function build()
					for _, it in ipairs(items) do it.Button:Destroy() end
					items = {}
					list.Size = UDim2.new(1, 0, 0, listHeight())
					for i, opt in ipairs(options) do
						local b = Create("TextButton", {
							Size = UDim2.new(1, 0, 0, ITEM), BackgroundColor3 = Theme.White, BackgroundTransparency = 1,
							Text = "", LayoutOrder = i, Parent = list,
						}, { Corner(7) })
						local lbl = Text({
							Text = tostring(opt), TextColor3 = Theme.SubText,
							Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -36, 1, 0), Parent = b,
						})
						local mark = Text({
							Text = "✓", Font = Enum.Font.GothamBold, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Center,
							TextTransparency = 1, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 0),
							Size = UDim2.fromOffset(18, ITEM), Parent = b,
						})
						items[#items + 1] = { Button = b, Label = lbl, Mark = mark, Option = opt }
						b.MouseButton1Click:Connect(function()
							if multi then
								selected[opt] = not selected[opt] or nil
							else
								selected = opt
								setOpen(false)
							end
							paintItems()
							emit()
						end)
					end
					paintItems()
					if open then container.Size = UDim2.new(1, 0, 0, openHeight()) end
				end
				build()

				header.MouseButton1Click:Connect(function() setOpen(not open) end)

				function obj:Set(v, silent)
					if multi then
						selected = {}
						if type(v) == "table" then for _, o in ipairs(v) do selected[o] = true end end
					else
						selected = v
					end
					paintItems()
					if cfg.Flag then m0dzn.Flags[cfg.Flag] = currentValue() end
					if not silent then Safe(cfg.Callback, currentValue()) end
				end
				function obj:Get() return currentValue() end
				function obj:Refresh(newOptions, keep)
					options = newOptions or {}
					if not keep then
						selected = multi and {} or options[1]
					end
					build()
				end

				if cfg.Flag then m0dzn.Flags[cfg.Flag] = currentValue() end
				Register(cfg.Flag, currentValue, function(v) obj:Set(v) end)
				return obj
			end

			-- keybind
			function Card:CreateKeybind(cfg)
				local key = cfg.Default
				local r = row(28)
				Text({ Text = cfg.Name or "Keybind", Size = UDim2.new(1, -90, 1, 0), Parent = r })
				local btn = Create("TextButton", {
					AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 0, 0.5, 0),
					Size = UDim2.fromOffset(0, 24), AutomaticSize = Enum.AutomaticSize.X,
					BackgroundColor3 = Theme.White, BackgroundTransparency = 0.92,
					Font = Enum.Font.GothamMedium, TextSize = 13, TextColor3 = Theme.Text, Text = KeyName(key), Parent = r,
				}, { Corner(7), Pad(11, 0, 11, 0) })

				local obj = {}
				local function refresh()
					btn.Text = KeyName(key)
					btn.TextColor3 = Theme.Text
				end
				function obj:Set(v, silent)
					if type(v) == "string" then
						if v == "None" then v = nil end
					end
					key = v
					refresh()
					if cfg.Flag then m0dzn.Flags[cfg.Flag] = key and KeyName(key) or "None" end
					if not silent then Safe(cfg.Callback, key) end
				end
				function obj:Get() return key end
				function obj:IsDown()
					if not key then return false end
					if key.EnumType == Enum.KeyCode then return UserInputService:IsKeyDown(key) end
					return UserInputService:IsMouseButtonPressed(key)
				end

				btn.MouseButton1Click:Connect(function()
					btn.Text = "..."
					btn.TextColor3 = Theme.SubText
					Tween(btn, 0.15, { BackgroundTransparency = 0.82 })
					capture = function(input)
						Tween(btn, 0.15, { BackgroundTransparency = 0.92 })
						if input.KeyCode == Enum.KeyCode.Escape then
							refresh()
						elseif input.KeyCode == Enum.KeyCode.Backspace then
							obj:Set(nil)
						elseif input.KeyCode ~= Enum.KeyCode.Unknown then
							obj:Set(input.KeyCode)
						elseif input.UserInputType == Enum.UserInputType.MouseButton2 or input.UserInputType == Enum.UserInputType.MouseButton3 then
							obj:Set(input.UserInputType)
						else
							refresh()
						end
					end
				end)

				if cfg.Pressed then
					m0dzn._binds[#m0dzn._binds + 1] = { Get = function() return key end, Pressed = cfg.Pressed }
				end

				if cfg.Flag then m0dzn.Flags[cfg.Flag] = key and KeyName(key) or "None" end
				Register(cfg.Flag, function() return key or "None" end, function(v) obj:Set(Decode(v)) end)
				return obj
			end

			-- button
			function Card:CreateButton(cfg)
				local b = Create("TextButton", {
					Size = UDim2.new(1, 0, 0, 34), BackgroundColor3 = Theme.White, BackgroundTransparency = 0.92,
					Font = Enum.Font.GothamMedium, TextSize = 14, TextColor3 = Theme.Text, Text = cfg.Name or "Button",
					LayoutOrder = nextOrder(), Parent = Body,
				}, { Corner(8), Stroke(0.92) })
				b.MouseEnter:Connect(function() Tween(b, 0.15, { BackgroundTransparency = 0.86 }) end)
				b.MouseLeave:Connect(function() Tween(b, 0.15, { BackgroundTransparency = 0.92 }) end)
				b.MouseButton1Down:Connect(function() Tween(b, 0.08, { BackgroundTransparency = 0.78 }) end)
				b.MouseButton1Up:Connect(function() Tween(b, 0.15, { BackgroundTransparency = 0.86 }) end)
				b.MouseButton1Click:Connect(function() Safe(cfg.Callback) end)
				local obj = {}
				function obj:SetText(t) b.Text = t end
				return obj
			end

			-- label
			function Card:CreateLabel(cfg)
				local l = Text({
					Text = cfg.Text or cfg.Name or "", TextColor3 = Theme.SubText, TextSize = 13, TextWrapped = true,
					TextYAlignment = Enum.TextYAlignment.Top, Size = UDim2.new(1, 0, 0, 0),
					AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = nextOrder(), Parent = Body,
				})
				local obj = {}
				function obj:SetText(t) l.Text = t end
				return obj
			end

			-- textbox
			function Card:CreateTextbox(cfg)
				local box = Create("TextBox", {
					Size = UDim2.new(1, 0, 0, 34), BackgroundColor3 = Theme.White, BackgroundTransparency = 0.93,
					Font = Enum.Font.GothamMedium, TextSize = 14, TextColor3 = Theme.Text,
					PlaceholderText = cfg.Placeholder or cfg.Name or "", PlaceholderColor3 = Theme.Dim,
					Text = cfg.Default or "", ClearTextOnFocus = false, TextXAlignment = Enum.TextXAlignment.Left,
					LayoutOrder = nextOrder(), Parent = Body,
				}, { Corner(8), Pad(12, 0, 12, 0) })
				local obj = {}
				function obj:Set(v, silent)
					box.Text = tostring(v or "")
					if cfg.Flag then m0dzn.Flags[cfg.Flag] = box.Text end
					if not silent then Safe(cfg.Callback, box.Text, false) end
				end
				function obj:Get() return box.Text end
				box.FocusLost:Connect(function(enter)
					if cfg.Flag then m0dzn.Flags[cfg.Flag] = box.Text end
					Safe(cfg.Callback, box.Text, enter)
				end)
				if cfg.Flag then m0dzn.Flags[cfg.Flag] = box.Text end
				Register(cfg.Flag, function() return box.Text end, function(v) obj:Set(v) end)
				return obj
			end

			return Card
		end

		table.insert(Window.Tabs, Tab)
		if not Active then Tab:Select() end
		return Tab
	end

	function Window:Destroy()
		for i, w in ipairs(m0dzn._windows) do
			if w == Window then table.remove(m0dzn._windows, i) break end
		end
		Gui:Destroy()
		if Blur then Blur:Destroy() end
	end

	Window:SetVisible(true)
	return Window
end

function m0dzn:Destroy()
	for _, c in ipairs(Conns) do pcall(function() c:Disconnect() end) end
	table.clear(Conns)
	for _, w in ipairs(table.clone(self._windows)) do w:Destroy() end
	if NotifyGui then NotifyGui:Destroy() NotifyGui = nil end
	table.clear(self._binds)
	table.clear(self.Flags)
	table.clear(self.Setters)
	table.clear(self.Getters)
end

return m0dzn
