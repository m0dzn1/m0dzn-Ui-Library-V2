local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")
local Stats = game:GetService("Stats")

local m0dzn = {}
m0dzn.Version = "2.0.0"
m0dzn.Name = "m0dzn UI Library V2"
m0dzn.Active = nil

local Window = {}
Window.__index = Window
local Tab = {}
Tab.__index = Tab
local Section = {}
Section.__index = Section

local function hex(code)
	return Color3.fromRGB(tonumber(code:sub(1, 2), 16), tonumber(code:sub(3, 4), 16), tonumber(code:sub(5, 6), 16))
end

local THEME = {
	Background = hex("101013"),
	Glass = hex("111114"),
	Card = hex("17171C"),
	Secondary = hex("1D1D23"),
	Border = hex("2A2A32"),
	Text = hex("F2F2F4"),
	TextSecondary = hex("A4A4AC"),
	TextMuted = hex("8E8E98"),
	ActiveTab = hex("DCDCE0"),
	ActiveTabText = hex("101013"),
	SliderTrack = hex("33333B"),
	SliderFill = hex("DCDCE0"),
	ToggleOn = hex("E6E6EA"),
	ToggleOff = hex("36363E"),
}

local TIME = {
	Tab = 0.2,
	Toggle = 0.18,
	Press = 0.1,
	Hover = 0.15,
	WindowIn = 0.32,
	WindowOut = 0.22,
	Dropdown = 0.2,
	NotifIn = 0.25,
	NotifOut = 0.2,
	Loading = 0.3,
	Modal = 0.2,
}

local DESIGN = {
	Width = 720,
	Height = 500,
	Sidebar = 150,
	Gap = 12,
	Margin = 12,
	MobileNav = 52,
	MobileTop = 36,
	HeaderHeight = 46,
	MaxNotifications = 6,
	MaxSpectators = 50,
}

local FONT = Enum.Font.GothamMedium
local FONT_BOLD = Enum.Font.GothamBold

local MOUSE_KEYS = {
	[Enum.KeyCode.MouseButton1] = Enum.UserInputType.MouseButton1,
	[Enum.KeyCode.MouseButton2] = Enum.UserInputType.MouseButton2,
	[Enum.KeyCode.MouseButton3] = Enum.UserInputType.MouseButton3,
}

local MOUSE_NAMES = {
	[Enum.KeyCode.MouseButton1] = "Mouse 1",
	[Enum.KeyCode.MouseButton2] = "Mouse 2",
	[Enum.KeyCode.MouseButton3] = "Mouse 3",
}

local GLYPHS = {
	crosshair = "+",
	eye = "O",
	settings = "*",
	gear = "*",
	layers = "#",
	sliders = "=",
	info = "i",
	bell = "!",
}

local function clamp(value, low, high)
	if value < low then
		return low
	end
	if value > high then
		return high
	end
	return value
end

local function isFinite(value)
	return type(value) == "number" and value == value and value > -math.huge and value < math.huge
end

local function finiteOr(value, fallback)
	if isFinite(value) then
		return value
	end
	return fallback
end

local function safeCall(callback, ...)
	if type(callback) ~= "function" then
		return
	end
	local ok, err = pcall(callback, ...)
	if not ok then
		warn("[m0dzn] Callback error: " .. tostring(err))
	end
end

local function containsPoint(object, x, y)
	local position, size = object.AbsolutePosition, object.AbsoluteSize
	return x >= position.X and x <= position.X + size.X and y >= position.Y and y <= position.Y + size.Y
end

local function decimalsOf(number)
	local text = tostring(number)
	local dot = text:find("%.")
	if not dot then
		return 0
	end
	return #text - dot
end

local function sanitizeOptions(list)
	local result, seen = {}, {}
	if type(list) ~= "table" then
		return result
	end
	for _, value in ipairs(list) do
		local text = tostring(value)
		if text ~= "" and not seen[text] then
			seen[text] = true
			table.insert(result, text)
		end
		if #result >= 200 then
			break
		end
	end
	return result
end

local function normalizeMode(value)
	if value == nil then
		return "Auto"
	end
	if value == "PC" or value == "Mobile" or value == "Auto" then
		return value
	end
	warn("[m0dzn] Unknown Mode '" .. tostring(value) .. "'; using Auto.")
	return "Auto"
end

local function resolveDevice(touch, keyboard)
	if touch and keyboard then
		return nil
	end
	if touch then
		return "Mobile"
	end
	return "PC"
end

local function readViewport(gui)
	local camera = Workspace.CurrentCamera
	if camera then
		local size = camera.ViewportSize
		if size.X > 0 and size.Y > 0 then
			return size
		end
	end
	local fallback = gui.AbsoluteSize
	if fallback.X > 0 and fallback.Y > 0 then
		return fallback
	end
	return Vector2.new(DESIGN.Width, DESIGN.Height)
end

local function readPing()
	local ok, value = pcall(function()
		return Stats.Network.ServerStatsItem["Data Ping"]:GetValue()
	end)
	if ok and isFinite(value) and value >= 0 then
		return value
	end
	return nil
end

local function keyName(key)
	if not key then
		return "None"
	end
	return MOUSE_NAMES[key] or key.Name
end

local function keyMatches(input, key)
	local mouseType = MOUSE_KEYS[key]
	if mouseType then
		return input.UserInputType == mouseType
	end
	return input.UserInputType == Enum.UserInputType.Keyboard and input.KeyCode == key
end

local function validKey(value)
	if typeof(value) == "EnumItem" and value.EnumType == Enum.KeyCode and value ~= Enum.KeyCode.Unknown then
		return value
	end
	return nil
end

local function glyphFor(icon)
	if type(icon) ~= "string" or icon == "" then
		return "*"
	end
	return GLYPHS[string.lower(icon)] or string.sub(icon, 1, 1)
end

local function newCorner(parent, radius)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius)
	corner.Parent = parent
	return corner
end

local function newStroke(parent, transparency)
	local stroke = Instance.new("UIStroke")
	stroke.Color = THEME.Border
	stroke.Thickness = 1
	stroke.Transparency = transparency or 0
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = parent
	return stroke
end

local function newFrame(parent, size, position, color, transparency)
	local frame = Instance.new("Frame")
	frame.BorderSizePixel = 0
	frame.Size = size or UDim2.fromScale(1, 1)
	frame.Position = position or UDim2.new()
	frame.BackgroundColor3 = color or THEME.Card
	frame.BackgroundTransparency = transparency or 0
	frame.Parent = parent
	return frame
end

local function newLabel(parent, text, textSize, color, alignment)
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.BorderSizePixel = 0
	label.Font = FONT
	label.TextSize = textSize or 13
	label.TextColor3 = color or THEME.Text
	label.TextXAlignment = alignment or Enum.TextXAlignment.Left
	label.TextYAlignment = Enum.TextYAlignment.Center
	label.Text = text or ""
	label.TextTruncate = Enum.TextTruncate.AtEnd
	label.Size = UDim2.new(1, 0, 1, 0)
	label.Parent = parent
	return label
end

local function newButton(parent)
	local button = Instance.new("TextButton")
	button.AutoButtonColor = false
	button.BorderSizePixel = 0
	button.Text = ""
	button.BackgroundTransparency = 1
	button.Parent = parent
	return button
end

local function makeActionButton(parent, text, primary)
	local button = newButton(parent)
	button.BackgroundColor3 = primary and THEME.ActiveTab or THEME.Secondary
	button.BackgroundTransparency = 0
	button.Font = FONT
	button.TextSize = 13
	button.TextColor3 = primary and THEME.ActiveTabText or THEME.Text
	button.Text = text
	newCorner(button, 8)
	newStroke(button, primary and 1 or 0.2)
	return button
end

local function createJanitor()
	local items = {}
	local janitor = {}
	function janitor:Add(item)
		table.insert(items, item)
		return item
	end
	function janitor:Clean()
		for index = #items, 1, -1 do
			local item = items[index]
			items[index] = nil
			local kind = typeof(item)
			if kind == "RBXScriptConnection" then
				item:Disconnect()
			elseif kind == "Instance" then
				item:Destroy()
			elseif kind == "thread" then
				pcall(task.cancel, item)
			elseif type(item) == "function" then
				pcall(item)
			end
		end
	end
	return janitor
end

function Window:Connect(signal, callback)
	if self.Destroyed then
		return nil
	end
	local connection = signal:Connect(function(...)
		if self.Destroyed then
			return
		end
		callback(...)
	end)
	return self.Janitor:Add(connection)
end

function Window:Tween(object, duration, goal, style, direction)
	if self.Destroyed or not object then
		return nil
	end
	local map = self.Tweens[object]
	if not map then
		map = {}
		self.Tweens[object] = map
	end
	for property in pairs(goal) do
		local previous = map[property]
		if previous then
			previous:Cancel()
		end
	end
	local tween = TweenService:Create(
		object,
		TweenInfo.new(duration, style or Enum.EasingStyle.Quad, direction or Enum.EasingDirection.Out),
		goal
	)
	for property in pairs(goal) do
		map[property] = tween
	end
	tween:Play()
	return tween
end

function Window:MakeDraggable(handle, target, onMove)
	local state = { Moved = false }
	self:Connect(handle.InputBegan, function(input)
		local kind = input.UserInputType
		if kind ~= Enum.UserInputType.MouseButton1 and kind ~= Enum.UserInputType.Touch then
			return
		end
		if target == self.Root and self.Mode == "Mobile" then
			return
		end
		if self.ActiveDrag or self.ActiveSlider then
			return
		end
		state.Moved = false
		self.ActiveDrag = {
			Target = target,
			Kind = kind,
			StartPosition = input.Position,
			StartCenter = target.AbsolutePosition + target.AbsoluteSize / 2,
			State = state,
			OnMove = onMove,
		}
	end)
	return state
end

function Window:moveDrag(input)
	local drag = self.ActiveDrag
	if not drag then
		return
	end
	local kind = input.UserInputType
	local matches = (kind == Enum.UserInputType.MouseMovement and drag.Kind == Enum.UserInputType.MouseButton1)
		or (kind == Enum.UserInputType.Touch and drag.Kind == Enum.UserInputType.Touch)
	if not matches then
		return
	end
	local target = drag.Target
	if not target.Parent then
		self.ActiveDrag = nil
		return
	end
	local delta = input.Position - drag.StartPosition
	if math.abs(delta.X) + math.abs(delta.Y) > 4 then
		drag.State.Moved = true
	end
	local size = target.AbsoluteSize
	local half = size / 2
	local viewport = self.Viewport
	local x = drag.StartCenter.X + delta.X
	local y = drag.StartCenter.Y + delta.Y
	if viewport.X <= size.X then
		x = viewport.X / 2
	else
		x = clamp(x, half.X, viewport.X - half.X)
	end
	if viewport.Y <= size.Y then
		y = viewport.Y / 2
	else
		y = clamp(y, half.Y, viewport.Y - half.Y)
	end
	local s = target == self.Root and self.Scale or 1
	target.Position = UDim2.fromOffset(x / s, y / s)
	if target == self.Root then
		self.Centered = false
	end
	if drag.OnMove then
		drag.OnMove(x, y)
	end
end

function Window:ClampTarget(target)
	if not target or not target.Parent or not target.Visible then
		return
	end
	local size = target.AbsoluteSize
	if size.X <= 0 or size.Y <= 0 then
		return
	end
	local half = size / 2
	local center = target.AbsolutePosition + half
	local viewport = self.Viewport
	local x = center.X
	local y = center.Y
	if viewport.X <= size.X then
		x = viewport.X / 2
	else
		x = clamp(x, half.X, viewport.X - half.X)
	end
	if viewport.Y <= size.Y then
		y = viewport.Y / 2
	else
		y = clamp(y, half.Y, viewport.Y - half.Y)
	end
	local s = target == self.Root and self.Scale or 1
	target.Position = UDim2.fromOffset(x / s, y / s)
end

function Window:ApplyLayout(mobile)
	local nav, navLayout = self.Nav, self.NavLayout
	if mobile then
		self.Sidebar.Size = UDim2.new(1, 0, 0, DESIGN.MobileNav)
		self.Sidebar.Position = UDim2.new()
		self.Logo.Visible = false
		self.Divider.Visible = false
		nav.Position = UDim2.fromOffset(8, 8)
		nav.Size = UDim2.new(1, -16, 1, -16)
		nav.ScrollingDirection = Enum.ScrollingDirection.X
		nav.AutomaticCanvasSize = Enum.AutomaticSize.X
		navLayout.FillDirection = Enum.FillDirection.Horizontal
		navLayout.Padding = UDim.new(0, 6)
		self.Content.Position = UDim2.fromOffset(0, DESIGN.MobileNav)
		self.Content.Size = UDim2.new(1, 0, 1, -DESIGN.MobileNav)
		self.TitleLabel.Position = UDim2.fromOffset(14, 6)
		self.TitleLabel.Size = UDim2.new(1, -28, 0, 26)
	else
		self.Sidebar.Size = UDim2.new(0, DESIGN.Sidebar, 1, 0)
		self.Sidebar.Position = UDim2.new()
		self.Logo.Visible = true
		self.Divider.Visible = true
		nav.Position = UDim2.fromOffset(10, 64)
		nav.Size = UDim2.new(1, -20, 1, -72)
		nav.ScrollingDirection = Enum.ScrollingDirection.Y
		nav.AutomaticCanvasSize = Enum.AutomaticSize.Y
		navLayout.FillDirection = Enum.FillDirection.Vertical
		navLayout.Padding = UDim.new(0, 4)
		self.Content.Position = UDim2.fromOffset(DESIGN.Sidebar, 0)
		self.Content.Size = UDim2.new(1, -DESIGN.Sidebar, 1, 0)
		self.TitleLabel.Position = UDim2.fromOffset(18, 12)
		self.TitleLabel.Size = UDim2.new(1, -36, 0, 26)
	end
	for _, header in ipairs(self.Headers) do
		header.Visible = not mobile
	end
	for _, tab in ipairs(self.TabList) do
		tab.Button.Size = mobile and UDim2.fromOffset(112, 32) or UDim2.new(1, 0, 0, 32)
		tab.HolderLayout.FillDirection = mobile and Enum.FillDirection.Vertical or Enum.FillDirection.Horizontal
		local inset = mobile and 8 or 14
		tab.Holder.Position = UDim2.fromOffset(inset, 12)
		tab.Holder.Size = UDim2.new(1, -inset * 2, 0, 0)
		local columnSize = mobile and UDim2.new(1, 0, 0, 0) or UDim2.new(0.5, -DESIGN.Gap / 2, 0, 0)
		tab.Left.Size = columnSize
		tab.Right.Size = columnSize
		tab.Page.ScrollBarThickness = mobile and 0 or 3
	end
end

function Window:Relayout()
	if self.Destroyed or not self.Built then
		return
	end
	local viewport = readViewport(self.Gui)
	self.Viewport = viewport
	local mobile = self.Mode == "Mobile"
	if mobile then
		self.Scale = 1
		self.RootScale.Scale = 1
		self.Root.Size = UDim2.new(0, math.max(viewport.X - 16, 280), 0, math.max(viewport.Y - DESIGN.MobileTop - 12, 320))
		self.Root.Position = UDim2.new(0.5, 0, 0.5, DESIGN.MobileTop / 2)
	else
		local usableX = viewport.X - DESIGN.Margin * 2
		local usableY = viewport.Y - DESIGN.Margin * 2
		local fit = math.min(usableX / self.DesignSize.X, usableY / self.DesignSize.Y)
		local scale = clamp(fit, 0.4, 1) * self.UserScale
		self.Scale = scale
		self.RootScale.Scale = scale
		self.Root.Size = UDim2.fromOffset(self.DesignSize.X, self.DesignSize.Y)
		if self.Centered then
			self.Root.Position = UDim2.fromScale(0.5, 0.5)
		end
	end
	self:ApplyLayout(mobile)
	if not mobile and not self.Centered then
		self:ClampTarget(self.Root)
	end
	if self.BindListPanel then
		self:ClampTarget(self.BindListPanel)
	end
	if self.SpectatorsPanel then
		self:ClampTarget(self.SpectatorsPanel)
	end
	if self.MobileButton then
		self:ClampTarget(self.MobileButton)
	end
end

function Window:BindInput()
	local function bindCamera(camera)
		if self.CameraConnection then
			self.CameraConnection:Disconnect()
			self.CameraConnection = nil
		end
		if camera then
			self.CameraConnection = camera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
				self:Relayout()
			end)
		end
	end
	self.Janitor:Add(function()
		if self.CameraConnection then
			self.CameraConnection:Disconnect()
			self.CameraConnection = nil
		end
	end)
	bindCamera(Workspace.CurrentCamera)
	self:Connect(Workspace:GetPropertyChangedSignal("CurrentCamera"), function()
		bindCamera(Workspace.CurrentCamera)
		self:Relayout()
	end)
	self:Connect(self.Gui:GetPropertyChangedSignal("AbsoluteSize"), function()
		self:Relayout()
	end)
	self:Connect(UserInputService.InputBegan, function(input, processed)
		self:handleInputBegan(input, processed)
	end)
	self:Connect(UserInputService.InputChanged, function(input)
		self:handleInputChanged(input)
	end)
	self:Connect(UserInputService.InputEnded, function(input)
		self:handleInputEnded(input)
	end)
	self:Connect(UserInputService.WindowFocusReleased, function()
		self:releaseAll()
	end)
end

function Window:handleInputBegan(input, processed)
	local kind = input.UserInputType
	if self.ActiveDropdown and (kind == Enum.UserInputType.MouseButton1 or kind == Enum.UserInputType.Touch) then
		self:closeDropdownIfOutside(input)
	end
	if self.BindingKeybind then
		self:captureBinding(input)
		return
	end
	if processed then
		return
	end
	for entry in pairs(self.Keybinds) do
		if entry.Enabled and entry.Key and keyMatches(input, entry.Key) then
			if entry.Mode == "Hold" then
				entry.SetActive(true)
			else
				entry.SetActive(not entry.Active)
			end
		end
	end
end

function Window:handleInputChanged(input)
	local kind = input.UserInputType
	if kind ~= Enum.UserInputType.MouseMovement and kind ~= Enum.UserInputType.Touch then
		return
	end
	if self.ActiveSlider then
		self.ActiveSlider.Move(input)
	end
	if self.ActiveDrag then
		self:moveDrag(input)
	end
end

function Window:handleInputEnded(input)
	local kind = input.UserInputType
	if self.ActiveSlider and (kind == Enum.UserInputType.MouseButton1 or kind == Enum.UserInputType.Touch) then
		local slider = self.ActiveSlider
		self.ActiveSlider = nil
		slider.End()
	end
	if self.ActiveDrag and kind == self.ActiveDrag.Kind then
		self.ActiveDrag = nil
	end
	for entry in pairs(self.Keybinds) do
		if entry.Mode == "Hold" and entry.Active then
			if entry.TouchHeld and (kind == Enum.UserInputType.Touch or kind == Enum.UserInputType.MouseButton1) then
				entry.TouchHeld = false
				entry.SetActive(false)
			elseif entry.Key and not entry.TouchHeld and keyMatches(input, entry.Key) then
				entry.SetActive(false)
			end
		end
	end
end

function Window:releaseAll()
	self.ActiveDrag = nil
	self.ActiveSlider = nil
	for entry in pairs(self.Keybinds) do
		entry.TouchHeld = false
		if entry.Mode == "Hold" and entry.Active then
			entry.SetActive(false)
		end
	end
end

function Window:closeDropdownIfOutside(input)
	local dropdown = self.ActiveDropdown
	if not dropdown then
		return
	end
	local popup = dropdown.GetPopup()
	if not popup then
		self.ActiveDropdown = nil
		return
	end
	local x, y = input.Position.X, input.Position.Y
	if containsPoint(popup, x, y) or containsPoint(dropdown.Box, x, y) then
		return
	end
	dropdown.Close()
end

function Window:StartBinding(entry)
	if self.BindingKeybind and self.BindingKeybind ~= entry then
		self:CancelBinding()
	end
	self.BindingKeybind = entry
	entry.Capturing = true
	entry.Render(true)
	self.BindToken += 1
	local token = self.BindToken
	task.delay(6, function()
		if self.Destroyed or self.BindToken ~= token or self.BindingKeybind ~= entry then
			return
		end
		self:CancelBinding()
	end)
end

function Window:CancelBinding()
	local entry = self.BindingKeybind
	if not entry then
		return
	end
	self.BindingKeybind = nil
	entry.Capturing = false
	entry.Render(true)
end

function Window:captureBinding(input)
	local entry = self.BindingKeybind
	local kind = input.UserInputType
	local newKey = nil
	if kind == Enum.UserInputType.Keyboard then
		if input.KeyCode == Enum.KeyCode.Escape then
			self:CancelBinding()
			return
		end
		if input.KeyCode ~= Enum.KeyCode.Unknown then
			newKey = input.KeyCode
		end
	elseif kind == Enum.UserInputType.MouseButton2 then
		newKey = Enum.KeyCode.MouseButton2
	elseif kind == Enum.UserInputType.MouseButton3 then
		newKey = Enum.KeyCode.MouseButton3
	end
	if not newKey then
		return
	end
	self.BindingKeybind = nil
	entry.Key = newKey
	entry.Capturing = false
	entry.Render(true)
	self:RefreshBindList()
end

function Window:RegisterKeybind(entry)
	self.Keybinds[entry] = true
	table.insert(self.KeybindOrder, entry)
	self:RefreshBindList()
end

function Window:RemoveKeybind(entry)
	self.Keybinds[entry] = nil
	local index = table.find(self.KeybindOrder, entry)
	if index then
		table.remove(self.KeybindOrder, index)
	end
	self:RefreshBindList()
end

local function optionalBool(value, fallback)
	if type(value) == "boolean" then
		return value
	end
	return fallback
end

local function optionalString(value, fallback)
	if type(value) == "string" and value ~= "" then
		return value
	end
	return fallback
end

local function optionalNumber(value, fallback)
	if isFinite(value) then
		return value
	end
	return fallback
end

local function snapValue(value, low, high, step, decimals)
	local raw = clamp(value, low, high)
	local snapped = low + math.floor((raw - low) / step + 0.5) * step
	snapped = clamp(snapped, low, high)
	return tonumber(string.format("%." .. decimals .. "f", snapped))
end

local function formatValue(value, decimals, suffix)
	return string.format("%." .. decimals .. "f", value) .. suffix
end

local function normalizeKeybindMode(value)
	if value == nil then
		return "Hold"
	end
	if value == "Hold" or value == "Toggle" then
		return value
	end
	return nil
end

local function newWrapLabel(parent, text, color, font, textSize, order)
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.BorderSizePixel = 0
	label.Size = UDim2.new(1, 0, 0, 0)
	label.AutomaticSize = Enum.AutomaticSize.Y
	label.TextWrapped = true
	label.TextTruncate = Enum.TextTruncate.None
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.TextYAlignment = Enum.TextYAlignment.Top
	label.Font = font
	label.TextSize = textSize
	label.TextColor3 = color
	label.Text = text
	label.LayoutOrder = order
	label.Parent = parent
	return label
end

local function createColumn(parent, order)
	local column = Instance.new("Frame")
	column.BackgroundTransparency = 1
	column.BorderSizePixel = 0
	column.Size = UDim2.new(0.5, -DESIGN.Gap / 2, 0, 0)
	column.AutomaticSize = Enum.AutomaticSize.Y
	column.LayoutOrder = order
	column.Parent = parent
	local layout = Instance.new("UIListLayout")
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, DESIGN.Gap)
	layout.Parent = column
	return column
end

local function newRecord(section, kind, height)
	local record = {
		Kind = kind,
		Section = section,
		Window = section.Window,
		Janitor = createJanitor(),
		Destroyed = false,
	}
	record.Row = newFrame(section.Body, UDim2.new(1, 0, 0, height), nil, THEME.Card, 1)
	record.Row.Name = kind
	record.Row.LayoutOrder = section.NextOrder
	section.NextOrder += 1
	table.insert(section.Widgets, record)
	return record
end

local function connectRecord(record, signal, callback)
	local connection = signal:Connect(function(...)
		if record.Destroyed or record.Window.Destroyed then
			return
		end
		callback(...)
	end)
	record.Janitor:Add(connection)
	return connection
end

local function tweenRecord(record, object, duration, goal, style)
	if record.Destroyed or record.Window.Destroyed then
		return nil
	end
	return record.Window:Tween(object, duration, goal, style)
end

local function destroyRecord(record)
	if record.Destroyed then
		return
	end
	record.Destroyed = true
	if record.OnDestroy then
		pcall(record.OnDestroy)
	end
	record.Janitor:Clean()
	if record.Row and record.Row.Parent then
		record.Row:Destroy()
	end
	local list = record.Section.Widgets
	local index = table.find(list, record)
	if index then
		table.remove(list, index)
	end
end

local function finishApi(record, api)
	function api.Destroy()
		destroyRecord(record)
	end
	function api.SetVisible(visible)
		if type(visible) ~= "boolean" then
			warn("[m0dzn] SetVisible expects a boolean.")
			return
		end
		if record.Destroyed then
			return
		end
		record.Row.Visible = visible
		if record.OnVisibility then
			record.OnVisibility(visible)
		end
	end
	return api
end

function Window:styleTab(tab, active)
	self:Tween(tab.Button, TIME.Tab, {
		BackgroundColor3 = active and THEME.ActiveTab or THEME.Card,
		BackgroundTransparency = active and 0 or 1,
	})
	self:Tween(tab.IconLabel, TIME.Tab, {
		TextColor3 = active and THEME.ActiveTabText or THEME.TextMuted,
	})
	self:Tween(tab.NameLabel, TIME.Tab, {
		TextColor3 = active and THEME.ActiveTabText or THEME.TextSecondary,
	})
end

function Window:SelectTab(tab)
	if self.Destroyed or not tab or tab.Window ~= self then
		return
	end
	if self.ActiveTab == tab then
		return
	end
	if self.ActiveDropdown then
		self.ActiveDropdown.Close()
	end
	self:CancelBinding()
	self.ActiveSlider = nil
	self.ActiveDrag = nil
	local previous = self.ActiveTab
	if previous then
		previous.Page.Visible = false
		self:styleTab(previous, false)
	end
	self.ActiveTab = tab
	tab.Page.Visible = true
	tab.Page.Position = UDim2.fromOffset(12, DESIGN.HeaderHeight)
	self:Tween(tab.Page, TIME.Tab, { Position = UDim2.fromOffset(0, DESIGN.HeaderHeight) })
	self:styleTab(tab, true)
	self.TitleLabel.Text = tab.Name
end

function Window:CreateTab(name, icon, group)
	if self.Destroyed then
		return nil
	end
	local tabName = optionalString(name, nil)
	if not tabName then
		warn("[m0dzn] CreateTab requires a non-empty name.")
		return nil
	end
	local groupKey = string.upper(optionalString(group, "General"))
	if not self.GroupHeaders[groupKey] then
		local header = newLabel(self.Nav, groupKey, 10, THEME.TextMuted)
		header.Name = "GroupHeader"
		header.Size = UDim2.new(1, 0, 0, 18)
		header.LayoutOrder = self.NavOrder
		self.NavOrder += 1
		local padding = Instance.new("UIPadding")
		padding.PaddingLeft = UDim.new(0, 4)
		padding.Parent = header
		self.GroupHeaders[groupKey] = header
		table.insert(self.Headers, header)
	end

	local tab = setmetatable({}, Tab)
	tab.Window = self
	tab.Name = tabName
	tab.Group = groupKey
	tab.Sections = {}
	tab.ColumnOrder = { Left = 0, Right = 0 }

	local button = newButton(self.Nav)
	button.Name = tabName .. "Tab"
	button.Size = UDim2.new(1, 0, 0, 32)
	button.LayoutOrder = self.NavOrder
	self.NavOrder += 1
	button.BackgroundColor3 = THEME.Card
	button.BackgroundTransparency = 1
	newCorner(button, 8)
	tab.Button = button
	tab.IconLabel = newLabel(button, glyphFor(icon), 13, THEME.TextMuted, Enum.TextXAlignment.Center)
	tab.IconLabel.Size = UDim2.fromOffset(20, 32)
	tab.IconLabel.Position = UDim2.fromOffset(8, 0)
	tab.NameLabel = newLabel(button, tabName, 13, THEME.TextSecondary)
	tab.NameLabel.Size = UDim2.new(1, -36, 1, 0)
	tab.NameLabel.Position = UDim2.fromOffset(32, 0)

	local page = Instance.new("ScrollingFrame")
	page.Name = tabName .. "Page"
	page.BackgroundTransparency = 1
	page.BorderSizePixel = 0
	page.Size = UDim2.new(1, 0, 1, -DESIGN.HeaderHeight)
	page.Position = UDim2.fromOffset(0, DESIGN.HeaderHeight)
	page.CanvasSize = UDim2.new()
	page.AutomaticCanvasSize = Enum.AutomaticSize.Y
	page.ScrollingDirection = Enum.ScrollingDirection.Y
	page.ScrollBarThickness = 3
	page.ScrollBarImageColor3 = THEME.SliderTrack
	page.ClipsDescendants = true
	page.Visible = false
	page.Parent = self.Content
	tab.Page = page

	local holder = Instance.new("Frame")
	holder.Name = "Holder"
	holder.BackgroundTransparency = 1
	holder.BorderSizePixel = 0
	holder.Size = UDim2.new(1, -28, 0, 0)
	holder.Position = UDim2.fromOffset(14, 12)
	holder.AutomaticSize = Enum.AutomaticSize.Y
	holder.Parent = page
	tab.Holder = holder

	local holderLayout = Instance.new("UIListLayout")
	holderLayout.FillDirection = Enum.FillDirection.Horizontal
	holderLayout.SortOrder = Enum.SortOrder.LayoutOrder
	holderLayout.Padding = UDim.new(0, DESIGN.Gap)
	holderLayout.Parent = holder
	tab.HolderLayout = holderLayout

	tab.Left = createColumn(holder, 1)
	tab.Right = createColumn(holder, 2)

	table.insert(self.TabList, tab)
	self:Connect(button.Activated, function()
		self:SelectTab(tab)
	end)
	self:Connect(button.MouseEnter, function()
		if self.ActiveTab ~= tab then
			self:Tween(button, TIME.Hover, {
				BackgroundColor3 = THEME.Secondary,
				BackgroundTransparency = 0.35,
			})
		end
	end)
	self:Connect(button.MouseLeave, function()
		if self.ActiveTab ~= tab then
			self:Tween(button, TIME.Hover, { BackgroundTransparency = 1 })
		end
	end)

	if not self.ActiveTab then
		self:SelectTab(tab)
	end
	return tab
end

function Window:releaseRecords()
	for _, tab in ipairs(self.TabList or {}) do
		for _, section in ipairs(tab.Sections) do
			for index = #section.Widgets, 1, -1 do
				local record = section.Widgets[index]
				if record then
					destroyRecord(record)
				end
			end
		end
	end
end

function Tab:CreateSection(name, side)
	local window = self.Window
	if window.Destroyed then
		return nil
	end
	if side ~= nil and side ~= "Left" and side ~= "Right" then
		warn("[m0dzn] Section side must be 'Left' or 'Right'; using Left.")
	end
	local columnKey = side == "Right" and "Right" or "Left"
	local column = columnKey == "Right" and self.Right or self.Left

	local section = setmetatable({}, Section)
	section.Window = window
	section.Tab = self
	section.Name = optionalString(name, "Section")
	section.Widgets = {}
	section.NextOrder = 1

	self.ColumnOrder[columnKey] += 1
	local card = newFrame(column, UDim2.new(1, 0, 0, 0), nil, THEME.Card, 0)
	card.Name = section.Name
	card.AutomaticSize = Enum.AutomaticSize.Y
	card.ClipsDescendants = true
	card.LayoutOrder = self.ColumnOrder[columnKey]
	newCorner(card, 10)
	newStroke(card, 0)
	local sheen = Instance.new("UIGradient")
	sheen.Rotation = -25
	sheen.Color = ColorSequence.new(Color3.fromRGB(255, 255, 255))
	sheen.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.97),
		NumberSequenceKeypoint.new(0.5, 0.995),
		NumberSequenceKeypoint.new(1, 0.96),
	})
	sheen.Parent = card
	section.Card = card

	local cardLayout = Instance.new("UIListLayout")
	cardLayout.SortOrder = Enum.SortOrder.LayoutOrder
	cardLayout.Parent = card

	local header = newFrame(card, UDim2.new(1, 0, 0, 36), nil, THEME.Card, 1)
	header.LayoutOrder = 1
	local title = newLabel(header, section.Name, 13, THEME.Text)
	title.Position = UDim2.fromOffset(14, 0)
	title.Size = UDim2.new(1, -28, 1, 0)
	newFrame(header, UDim2.new(1, 0, 0, 1), UDim2.new(0, 0, 1, -1), THEME.Border, 0)

	local body = newFrame(card, UDim2.new(1, 0, 0, 0), nil, THEME.Card, 1)
	body.AutomaticSize = Enum.AutomaticSize.Y
	body.LayoutOrder = 2
	local bodyLayout = Instance.new("UIListLayout")
	bodyLayout.SortOrder = Enum.SortOrder.LayoutOrder
	bodyLayout.Padding = UDim.new(0, 8)
	bodyLayout.Parent = body
	local bodyPadding = Instance.new("UIPadding")
	bodyPadding.PaddingLeft = UDim.new(0, 12)
	bodyPadding.PaddingRight = UDim.new(0, 12)
	bodyPadding.PaddingTop = UDim.new(0, 12)
	bodyPadding.PaddingBottom = UDim.new(0, 12)
	bodyPadding.Parent = body
	section.Body = body

	table.insert(self.Sections, section)
	return section
end

function Tab:Select()
	self.Window:SelectTab(self)
end

function Section:CreateToggle(options)
	options = type(options) == "table" and options or {}
	if self.Window.Destroyed then
		return nil
	end
	local record = newRecord(self, "Toggle", 28)
	local state = {
		Value = optionalBool(options.Default, false),
		Callback = options.Callback,
	}

	local button = newButton(record.Row)
	button.Size = UDim2.fromScale(1, 1)
	local label = newLabel(button, optionalString(options.Name, "Toggle"), 13, THEME.TextSecondary)
	label.Size = UDim2.new(1, -50, 1, 0)
	local track = newFrame(button, UDim2.fromOffset(34, 18), UDim2.new(1, -34, 0.5, -9), THEME.ToggleOff, 0)
	newCorner(track, 9)
	local knob = newFrame(track, UDim2.fromOffset(14, 14), UDim2.fromOffset(2, 2), THEME.TextMuted, 0)
	newCorner(knob, 7)

	local function render(instant)
		local on = state.Value
		local goalTrack = { BackgroundColor3 = on and THEME.ToggleOn or THEME.ToggleOff }
		local goalKnob = {
			Position = on and UDim2.new(1, -16, 0, 2) or UDim2.fromOffset(2, 2),
			BackgroundColor3 = on and THEME.Background or THEME.TextMuted,
		}
		if instant then
			for property, value in pairs(goalTrack) do
				track[property] = value
			end
			for property, value in pairs(goalKnob) do
				knob[property] = value
			end
		else
			tweenRecord(record, track, TIME.Toggle, goalTrack)
			tweenRecord(record, knob, TIME.Toggle, goalKnob)
		end
	end

	local function setValue(nextValue, fromUser)
		if record.Destroyed or state.Value == nextValue then
			return
		end
		state.Value = nextValue
		render(false)
		if fromUser then
			safeCall(state.Callback, nextValue)
		end
	end

	connectRecord(record, button.Activated, function()
		setValue(not state.Value, true)
	end)
	render(true)

	local api = {}
	function api.SetValue(value)
		if type(value) ~= "boolean" then
			warn("[m0dzn] Toggle:SetValue expects a boolean.")
			return
		end
		setValue(value, false)
	end
	function api.GetValue()
		return state.Value
	end
	function api.SetCallback(callback)
		if callback ~= nil and type(callback) ~= "function" then
			warn("[m0dzn] Toggle:SetCallback expects a function or nil.")
			return
		end
		state.Callback = callback
	end
	return finishApi(record, api)
end

function Section:CreateSlider(options)
	options = type(options) == "table" and options or {}
	if self.Window.Destroyed then
		return nil
	end
	local window = self.Window
	local record = newRecord(self, "Slider", 40)

	local low = optionalNumber(options.Min, 0)
	local high = optionalNumber(options.Max, 100)
	local step = optionalNumber(options.Step, 1)
	if step <= 0 then
		warn("[m0dzn] Slider Step must be positive; using 1.")
		step = 1
	end
	if high <= low then
		warn("[m0dzn] Slider Max must be greater than Min; adjusting Max.")
		high = low + step
	end
	local decimals = math.min(decimalsOf(step), 4)
	local state = {
		Min = low,
		Max = high,
		Step = step,
		Decimals = decimals,
		Suffix = optionalString(options.Suffix, ""),
		Callback = options.Callback,
		Value = low,
	}
	state.Value = snapValue(optionalNumber(options.Default, low), low, high, step, decimals)

	local header = newLabel(record.Row, optionalString(options.Name, "Slider"), 13, THEME.TextSecondary)
	header.Size = UDim2.new(1, -70, 0, 16)
	local valueLabel = newLabel(record.Row, "", 13, THEME.Text, Enum.TextXAlignment.Right)
	valueLabel.Position = UDim2.new(1, -70, 0, 0)
	valueLabel.Size = UDim2.new(0, 70, 0, 16)

	local hit = newButton(record.Row)
	hit.Size = UDim2.new(1, 0, 0, 20)
	hit.Position = UDim2.fromOffset(0, 18)
	local track = newFrame(hit, UDim2.new(1, 0, 0, 4), UDim2.new(0, 0, 0.5, -2), THEME.SliderTrack, 0)
	newCorner(track, 2)
	local fill = newFrame(track, UDim2.fromScale(0, 1), nil, THEME.SliderFill, 0)
	newCorner(fill, 2)
	local knob = newFrame(track, UDim2.fromOffset(12, 12), UDim2.fromScale(0, 0.5), THEME.Card, 0)
	knob.AnchorPoint = Vector2.new(0.5, 0.5)
	newCorner(knob, 6)
	local ring = newStroke(knob, 0)
	ring.Color = THEME.SliderFill
	ring.Thickness = 2

	local function ratioOf(value)
		return (value - state.Min) / (state.Max - state.Min)
	end

	local function render(instant)
		local ratio = clamp(ratioOf(state.Value), 0, 1)
		valueLabel.Text = formatValue(state.Value, state.Decimals, state.Suffix)
		if instant then
			fill.Size = UDim2.fromScale(ratio, 1)
			knob.Position = UDim2.fromScale(ratio, 0.5)
		else
			tweenRecord(record, fill, TIME.Toggle, { Size = UDim2.fromScale(ratio, 1) })
			tweenRecord(record, knob, TIME.Toggle, { Position = UDim2.fromScale(ratio, 0.5) })
		end
	end

	local function setValue(raw, fromUser, instant)
		if record.Destroyed then
			return
		end
		local nextValue = snapValue(raw, state.Min, state.Max, state.Step, state.Decimals)
		if nextValue == state.Value then
			return
		end
		state.Value = nextValue
		render(instant)
		if fromUser then
			safeCall(state.Callback, nextValue)
		end
	end

	local function moveTo(input)
		local width = track.AbsoluteSize.X
		if width <= 0 then
			return
		end
		local ratio = clamp((input.Position.X - track.AbsolutePosition.X) / width, 0, 1)
		setValue(state.Min + ratio * (state.Max - state.Min), true, true)
	end

	local controller = {
		Move = moveTo,
		End = function() end,
	}
	record.OnDestroy = function()
		if window.ActiveSlider == controller then
			window.ActiveSlider = nil
		end
	end

	connectRecord(record, hit.InputBegan, function(input)
		local kind = input.UserInputType
		if kind ~= Enum.UserInputType.MouseButton1 and kind ~= Enum.UserInputType.Touch then
			return
		end
		if window.ActiveSlider and window.ActiveSlider ~= controller then
			return
		end
		window.ActiveSlider = controller
		moveTo(input)
	end)

	render(true)

	local function revalidate(previous)
		if record.Destroyed then
			return
		end
		state.Value = snapValue(state.Value, state.Min, state.Max, state.Step, state.Decimals)
		render(true)
		if state.Value ~= previous then
			safeCall(state.Callback, state.Value)
		end
	end

	local api = {}
	function api.SetValue(value)
		if not isFinite(value) then
			warn("[m0dzn] Slider:SetValue expects a finite number.")
			return
		end
		setValue(value, false, false)
	end
	function api.GetValue()
		return state.Value
	end
	function api.SetMin(value)
		if not isFinite(value) then
			warn("[m0dzn] Slider:SetMin expects a finite number.")
			return
		end
		local previous = state.Value
		state.Min = value
		if state.Max <= state.Min then
			state.Max = state.Min + state.Step
		end
		revalidate(previous)
	end
	function api.SetMax(value)
		if not isFinite(value) then
			warn("[m0dzn] Slider:SetMax expects a finite number.")
			return
		end
		local previous = state.Value
		state.Max = value
		if state.Max <= state.Min then
			state.Min = state.Max - state.Step
		end
		revalidate(previous)
	end
	function api.SetCallback(callback)
		if callback ~= nil and type(callback) ~= "function" then
			warn("[m0dzn] Slider:SetCallback expects a function or nil.")
			return
		end
		state.Callback = callback
	end
	return finishApi(record, api)
end

function Section:CreateDropdown(options)
	options = type(options) == "table" and options or {}
	if self.Window.Destroyed then
		return nil
	end
	local window = self.Window
	local record = newRecord(self, "Dropdown", 32)
	local state = {
		Options = sanitizeOptions(options.Options),
		Value = nil,
		Callback = options.Callback,
		Open = false,
	}
	local popup = nil
	local popupWidth = 0
	local dropdown = {}

	local box = newButton(record.Row)
	box.Size = UDim2.fromScale(1, 1)
	box.BackgroundColor3 = THEME.Background
	box.BackgroundTransparency = 0
	newCorner(box, 8)
	newStroke(box, 0.2)
	dropdown.Box = box

	local nameLabel = newLabel(box, optionalString(options.Name, "Dropdown"), 12, THEME.TextMuted)
	nameLabel.Position = UDim2.fromOffset(10, 0)
	nameLabel.Size = UDim2.new(0.5, -10, 1, 0)
	local valueLabel = newLabel(box, "", 13, THEME.Text, Enum.TextXAlignment.Right)
	valueLabel.Size = UDim2.new(1, -36, 1, 0)
	local arrow = newLabel(box, "v", 12, THEME.TextMuted, Enum.TextXAlignment.Center)
	arrow.AnchorPoint = Vector2.new(0.5, 0.5)
	arrow.Position = UDim2.new(1, -14, 0.5, 0)
	arrow.Size = UDim2.fromOffset(16, 16)

	local function render()
		valueLabel.Text = state.Value or "None"
	end

	local function pickValue(preferred)
		if #state.Options == 0 then
			return nil
		end
		if preferred ~= nil and table.find(state.Options, preferred) then
			return preferred
		end
		return state.Options[1]
	end

	state.Value = pickValue(optionalString(options.Default, nil))
	render()

	local function closePopup(instant)
		local current = popup
		popup = nil
		if not state.Open and not current then
			return
		end
		state.Open = false
		if window.ActiveDropdown == dropdown then
			window.ActiveDropdown = nil
		end
		tweenRecord(record, arrow, TIME.Dropdown, { Rotation = 0 })
		if not current then
			return
		end
		if instant or not current.Parent then
			current:Destroy()
			return
		end
		local tween = window:Tween(current, TIME.Dropdown, { Size = UDim2.fromOffset(popupWidth, 0) })
		if tween then
			tween.Completed:Connect(function()
				if current.Parent then
					current:Destroy()
				end
			end)
		else
			current:Destroy()
		end
	end

	local function choose(option)
		if record.Destroyed then
			return
		end
		closePopup(false)
		if option == state.Value then
			return
		end
		state.Value = option
		render()
		safeCall(state.Callback, option)
	end

	local function openPopup()
		if record.Destroyed or window.Destroyed or #state.Options == 0 then
			return
		end
		if window.ActiveDropdown and window.ActiveDropdown ~= dropdown then
			window.ActiveDropdown.Close()
		end
		closePopup(true)

		state.Open = true
		window.ActiveDropdown = dropdown

		local viewport = window.Viewport
		local boxPosition, boxSize = box.AbsolutePosition, box.AbsoluteSize
		local width = math.max(boxSize.X, 120)
		local wanted = #state.Options * 26 + 8
		local spaceBelow = viewport.Y - (boxPosition.Y + boxSize.Y) - 8
		local spaceAbove = boxPosition.Y - 8
		local room = math.max(spaceBelow, spaceAbove)
		local height = math.max(30, math.min(wanted, 180, room))
		local goBelow = spaceBelow >= spaceAbove
		local y = goBelow and (boxPosition.Y + boxSize.Y + 4) or (boxPosition.Y - height - 4)
		local x = clamp(boxPosition.X, 6, math.max(6, viewport.X - width - 6))
		y = clamp(y, 6, math.max(6, viewport.Y - height - 6))
		popupWidth = width

		local frame = newFrame(window.PopupLayer, UDim2.fromOffset(width, 0), UDim2.fromOffset(x, y), THEME.Glass, 0)
		frame.ClipsDescendants = true
		newCorner(frame, 8)
		newStroke(frame, 0)

		local list = Instance.new("ScrollingFrame")
		list.BackgroundTransparency = 1
		list.BorderSizePixel = 0
		list.Size = UDim2.fromScale(1, 1)
		list.CanvasSize = UDim2.new()
		list.AutomaticCanvasSize = Enum.AutomaticSize.Y
		list.ScrollingDirection = Enum.ScrollingDirection.Y
		list.ScrollBarThickness = 3
		list.ScrollBarImageColor3 = THEME.SliderTrack
		list.Parent = frame
		local listLayout = Instance.new("UIListLayout")
		listLayout.SortOrder = Enum.SortOrder.LayoutOrder
		listLayout.Padding = UDim.new(0, 2)
		listLayout.Parent = list
		local listPadding = Instance.new("UIPadding")
		listPadding.PaddingTop = UDim.new(0, 4)
		listPadding.PaddingBottom = UDim.new(0, 4)
		listPadding.PaddingLeft = UDim.new(0, 4)
		listPadding.PaddingRight = UDim.new(0, 4)
		listPadding.Parent = list

		for index, option in ipairs(state.Options) do
			local selected = option == state.Value
			local item = newButton(list)
			item.Size = UDim2.new(1, 0, 0, 26)
			item.LayoutOrder = index
			item.Text = option
			item.Font = FONT
			item.TextSize = 13
			item.TextXAlignment = Enum.TextXAlignment.Left
			item.TextTruncate = Enum.TextTruncate.AtEnd
			item.TextColor3 = selected and THEME.ActiveTabText or THEME.TextSecondary
			item.BackgroundColor3 = THEME.ActiveTab
			item.BackgroundTransparency = selected and 0 or 1
			newCorner(item, 6)
			local itemPadding = Instance.new("UIPadding")
			itemPadding.PaddingLeft = UDim.new(0, 8)
			itemPadding.PaddingRight = UDim.new(0, 8)
			itemPadding.Parent = item
			connectRecord(record, item.Activated, function()
				choose(option)
			end)
		end

		popup = frame
		window:Tween(frame, TIME.Dropdown, { Size = UDim2.fromOffset(width, height) })
		tweenRecord(record, arrow, TIME.Dropdown, { Rotation = 180 })
	end

	connectRecord(record, box.Activated, function()
		if state.Open then
			closePopup(false)
		else
			openPopup()
		end
	end)

	dropdown.GetPopup = function()
		return popup
	end
	dropdown.Close = function()
		closePopup(false)
	end

	record.OnDestroy = function()
		closePopup(true)
		if window.ActiveDropdown == dropdown then
			window.ActiveDropdown = nil
		end
	end
	record.OnVisibility = function(visible)
		if not visible then
			closePopup(true)
		end
	end

	local api = {}
	function api.SetValue(value)
		if type(value) ~= "string" or not table.find(state.Options, value) then
			warn("[m0dzn] Dropdown:SetValue received a value that is not in its options.")
			return
		end
		state.Value = value
		render()
	end
	function api.GetValue()
		return state.Value
	end
	function api.SetOptions(options)
		if type(options) ~= "table" then
			warn("[m0dzn] Dropdown:SetOptions expects a table.")
			return
		end
		local previous = state.Value
		state.Options = sanitizeOptions(options)
		state.Value = pickValue(previous)
		if state.Open then
			closePopup(true)
		end
		render()
		if state.Value ~= previous then
			safeCall(state.Callback, state.Value)
		end
	end
	function api.SetCallback(callback)
		if callback ~= nil and type(callback) ~= "function" then
			warn("[m0dzn] Dropdown:SetCallback expects a function or nil.")
			return
		end
		state.Callback = callback
	end
	return finishApi(record, api)
end

function Section:CreateCheckbox(options)
	options = type(options) == "table" and options or {}
	if self.Window.Destroyed then
		return nil
	end
	local record = newRecord(self, "Checkbox", 26)
	local state = {
		Value = optionalBool(options.Default, false),
		Callback = options.Callback,
	}

	local button = newButton(record.Row)
	button.Size = UDim2.fromScale(1, 1)
	local label = newLabel(button, optionalString(options.Name, "Checkbox"), 13, THEME.TextSecondary)
	label.Size = UDim2.new(1, -28, 1, 0)
	local box = newFrame(button, UDim2.fromOffset(16, 16), UDim2.new(1, -16, 0.5, -8), THEME.Secondary, 0)
	newCorner(box, 4)
	newStroke(box, 0)
	local mark = newFrame(box, UDim2.fromOffset(0, 0), UDim2.fromScale(0.5, 0.5), THEME.ActiveTabText, 0)
	mark.AnchorPoint = Vector2.new(0.5, 0.5)
	newCorner(mark, 2)

	local function render(instant)
		local on = state.Value
		local goalBox = { BackgroundColor3 = on and THEME.ToggleOn or THEME.Secondary }
		local goalMark = { Size = on and UDim2.fromOffset(8, 8) or UDim2.fromOffset(0, 0) }
		if instant then
			for property, value in pairs(goalBox) do
				box[property] = value
			end
			for property, value in pairs(goalMark) do
				mark[property] = value
			end
		else
			tweenRecord(record, box, TIME.Toggle, goalBox)
			tweenRecord(record, mark, TIME.Toggle, goalMark)
		end
	end

	local function setValue(nextValue, fromUser)
		if record.Destroyed or state.Value == nextValue then
			return
		end
		state.Value = nextValue
		render(false)
		if fromUser then
			safeCall(state.Callback, nextValue)
		end
	end

	connectRecord(record, button.Activated, function()
		setValue(not state.Value, true)
	end)
	render(true)

	local api = {}
	function api.SetValue(value)
		if type(value) ~= "boolean" then
			warn("[m0dzn] Checkbox:SetValue expects a boolean.")
			return
		end
		setValue(value, false)
	end
	function api.GetValue()
		return state.Value
	end
	function api.SetCallback(callback)
		if callback ~= nil and type(callback) ~= "function" then
			warn("[m0dzn] Checkbox:SetCallback expects a function or nil.")
			return
		end
		state.Callback = callback
	end
	return finishApi(record, api)
end

function Section:CreateKeybind(options)
	options = type(options) == "table" and options or {}
	if self.Window.Destroyed then
		return nil
	end
	local window = self.Window
	local record = newRecord(self, "Keybind", 30)
	local mode = normalizeKeybindMode(options.Mode)
	if not mode then
		warn("[m0dzn] Keybind Mode must be 'Hold' or 'Toggle'; using Hold.")
		mode = "Hold"
	end
	local entry = {
		Name = optionalString(options.Name, "Keybind"),
		Key = validKey(options.Default),
		Mode = mode,
		Enabled = optionalBool(options.Enabled, true),
		Active = false,
		TouchHeld = false,
		Capturing = false,
		Callback = options.Callback,
		Record = record,
	}

	local label = newLabel(record.Row, entry.Name, 13, THEME.TextSecondary)
	label.Size = UDim2.new(1, -96, 1, 0)
	local badge = newButton(record.Row)
	badge.Size = UDim2.fromOffset(84, 22)
	badge.Position = UDim2.new(1, -84, 0.5, -11)
	badge.BackgroundColor3 = THEME.Background
	badge.BackgroundTransparency = 0
	badge.Font = FONT
	badge.TextSize = 12
	badge.TextColor3 = THEME.Text
	newCorner(badge, 6)
	local badgeStroke = newStroke(badge, 0.3)

	local function render(instant)
		if record.Destroyed then
			return
		end
		local mobile = window.Mode == "Mobile"
		local text
		if mobile then
			text = entry.Mode == "Hold" and "Hold" or "Tap"
		elseif entry.Capturing then
			text = "Press key"
		else
			text = keyName(entry.Key)
		end
		badge.Text = text
		local goal = {
			BackgroundColor3 = entry.Active and THEME.ActiveTab or THEME.Background,
			TextColor3 = entry.Active and THEME.ActiveTabText or THEME.Text,
		}
		local strokeGoal = {
			Color = entry.Capturing and THEME.ActiveTab or THEME.Border,
			Transparency = entry.Capturing and 0 or 0.3,
		}
		local labelGoal = { TextTransparency = entry.Enabled and 0 or 0.5 }
		if instant then
			for property, value in pairs(goal) do
				badge[property] = value
			end
			for property, value in pairs(strokeGoal) do
				badgeStroke[property] = value
			end
			label.TextTransparency = labelGoal.TextTransparency
		else
			tweenRecord(record, badge, TIME.Toggle, goal)
			tweenRecord(record, badgeStroke, TIME.Toggle, strokeGoal)
			tweenRecord(record, label, TIME.Toggle, labelGoal)
		end
	end
	entry.Render = render

	entry.SetActive = function(value)
		if record.Destroyed then
			return
		end
		local nextValue = value == true and entry.Enabled
		if nextValue == entry.Active then
			return
		end
		entry.Active = nextValue
		render(false)
		window:RefreshBindList()
		safeCall(entry.Callback, nextValue)
	end

	connectRecord(record, badge.InputBegan, function(input)
		if window.Mode ~= "Mobile" then
			return
		end
		local kind = input.UserInputType
		if kind ~= Enum.UserInputType.Touch and kind ~= Enum.UserInputType.MouseButton1 then
			return
		end
		if not entry.Enabled or entry.Mode ~= "Hold" then
			return
		end
		entry.TouchHeld = true
		entry.SetActive(true)
	end)

	connectRecord(record, badge.Activated, function()
		if window.Mode == "Mobile" then
			if entry.Mode == "Toggle" and entry.Enabled then
				entry.SetActive(not entry.Active)
			end
			return
		end
		if window.BindingKeybind == entry then
			window:CancelBinding()
			return
		end
		window:StartBinding(entry)
	end)

	record.OnDestroy = function()
		if window.BindingKeybind == entry then
			window:CancelBinding()
		end
		entry.Active = false
		entry.TouchHeld = false
		entry.Enabled = false
		window:RemoveKeybind(entry)
	end
	record.OnVisibility = function(visible)
		if visible then
			return
		end
		if window.BindingKeybind == entry then
			window:CancelBinding()
		end
		entry.TouchHeld = false
		entry.SetActive(false)
	end

	window:RegisterKeybind(entry)
	render(true)

	local api = {}
	function api.SetKey(value)
		local key = validKey(value)
		if not key then
			warn("[m0dzn] Keybind:SetKey expects a valid Enum.KeyCode.")
			return
		end
		if record.Destroyed then
			return
		end
		if window.BindingKeybind == entry then
			window:CancelBinding()
		end
		entry.Key = key
		render(true)
		window:RefreshBindList()
	end
	function api.GetKey()
		return entry.Key
	end
	function api.SetMode(value)
		local nextMode = normalizeKeybindMode(value)
		if not nextMode or value == nil then
			warn("[m0dzn] Keybind:SetMode expects 'Hold' or 'Toggle'.")
			return
		end
		if record.Destroyed or nextMode == entry.Mode then
			return
		end
		entry.TouchHeld = false
		entry.SetActive(false)
		entry.Mode = nextMode
		render(false)
	end
	function api.GetMode()
		return entry.Mode
	end
	function api.SetEnabled(value)
		if type(value) ~= "boolean" then
			warn("[m0dzn] Keybind:SetEnabled expects a boolean.")
			return
		end
		if record.Destroyed then
			return
		end
		entry.Enabled = value
		if not value then
			entry.TouchHeld = false
			entry.SetActive(false)
		end
		render(false)
	end
	function api.SetCallback(callback)
		if callback ~= nil and type(callback) ~= "function" then
			warn("[m0dzn] Keybind:SetCallback expects a function or nil.")
			return
		end
		entry.Callback = callback
	end
	return finishApi(record, api)
end

function Section:CreateButton(options)
	options = type(options) == "table" and options or {}
	if self.Window.Destroyed then
		return nil
	end
	local record = newRecord(self, "Button", 30)
	local state = { Callback = options.Callback }

	local button = makeActionButton(record.Row, optionalString(options.Name, "Button"), false)
	button.Size = UDim2.fromScale(1, 1)
	local scale = Instance.new("UIScale")
	scale.Scale = 1
	scale.Parent = button

	connectRecord(record, button.MouseEnter, function()
		tweenRecord(record, button, TIME.Hover, { BackgroundColor3 = THEME.Border })
	end)
	connectRecord(record, button.MouseLeave, function()
		tweenRecord(record, button, TIME.Hover, { BackgroundColor3 = THEME.Secondary })
	end)
	connectRecord(record, button.Activated, function()
		tweenRecord(record, scale, TIME.Press, { Scale = 0.97 })
		task.delay(TIME.Press, function()
			if not record.Destroyed and not record.Window.Destroyed then
				tweenRecord(record, scale, TIME.Press, { Scale = 1 })
			end
		end)
		safeCall(state.Callback)
	end)

	local api = {}
	function api.SetText(value)
		if record.Destroyed then
			return
		end
		button.Text = tostring(value or "")
	end
	function api.SetCallback(callback)
		if callback ~= nil and type(callback) ~= "function" then
			warn("[m0dzn] Button:SetCallback expects a function or nil.")
			return
		end
		state.Callback = callback
	end
	return finishApi(record, api)
end

function Section:CreateLabel(options)
	if self.Window.Destroyed then
		return nil
	end
	local text = ""
	local muted = false
	if type(options) == "table" then
		text = tostring(options.Text or options.Name or "")
		muted = options.Muted == true
	elseif options ~= nil then
		text = tostring(options)
	end
	local record = newRecord(self, "Label", 18)
	local label = newLabel(record.Row, text, 13, muted and THEME.TextMuted or THEME.TextSecondary)
	label.Size = UDim2.fromScale(1, 1)

	local api = {}
	function api.SetText(value)
		if record.Destroyed then
			return
		end
		label.Text = tostring(value or "")
	end
	return finishApi(record, api)
end

function Section:CreateParagraph(options)
	options = type(options) == "table" and options or {}
	if self.Window.Destroyed then
		return nil
	end
	local record = newRecord(self, "Paragraph", 20)
	record.Row.Size = UDim2.new(1, 0, 0, 0)
	record.Row.AutomaticSize = Enum.AutomaticSize.Y
	local layout = Instance.new("UIListLayout")
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, 4)
	layout.Parent = record.Row

	local title = newWrapLabel(record.Row, tostring(options.Title or ""), THEME.Text, FONT_BOLD, 13, 1)
	local content = newWrapLabel(record.Row, tostring(options.Content or ""), THEME.TextSecondary, FONT, 12, 2)
	title.Visible = title.Text ~= ""

	local api = {}
	function api.SetTitle(value)
		if record.Destroyed then
			return
		end
		title.Text = tostring(value or "")
		title.Visible = title.Text ~= ""
	end
	function api.SetContent(value)
		if record.Destroyed then
			return
		end
		content.Text = tostring(value or "")
	end
	return finishApi(record, api)
end

local BOOT = {
	Modal = Vector2.new(330, 200),
	Loading = Vector2.new(340, 150),
}

local NOTIFY_GLYPH = { Info = "i", Success = "+", Warning = "!", Error = "x" }
local FLOAT_WIDTH = 190

local function makeScreenGui(name, parent, order)
	local gui = Instance.new("ScreenGui")
	gui.Name = name
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.DisplayOrder = order
	gui.Parent = parent
	return gui
end

local function detectViewport()
	local camera = Workspace.CurrentCamera
	if camera then
		local size = camera.ViewportSize
		if size.X > 0 and size.Y > 0 then
			return size
		end
	end
	return Vector2.new(DESIGN.Width, DESIGN.Height)
end

local function resolveSize(value)
	if typeof(value) == "Vector2" and isFinite(value.X) and isFinite(value.Y) and value.X >= 360 and value.Y >= 280 then
		return value
	end
	if value ~= nil then
		warn("[m0dzn] Size must be a Vector2 of at least 360x280; using the default.")
	end
	return Vector2.new(DESIGN.Width, DESIGN.Height)
end

local function sanitizeNames(list)
	local result, seen = {}, {}
	if type(list) ~= "table" then
		return result
	end
	for _, value in ipairs(list) do
		local name = tostring(value)
		if name ~= "" and not seen[name] and #result < DESIGN.MaxSpectators then
			seen[name] = true
			table.insert(result, name)
		end
	end
	return result
end

local function fitScale(viewport, size)
	local fit = math.min((viewport.X - 24) / size.X, (viewport.Y - 24) / size.Y)
	return clamp(fit, 0.55, 1)
end

local function attachFit(boot, uiScale, size, janitor)
	local function apply()
		uiScale.Scale = fitScale(readViewport(boot), size)
	end
	apply()
	janitor:Add(boot:GetPropertyChangedSignal("AbsoluteSize"):Connect(apply))
end

local function makeBootPanel(parent, size)
	local panel = Instance.new("CanvasGroup")
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Position = UDim2.fromScale(0.5, 0.5)
	panel.Size = UDim2.fromOffset(size.X, size.Y)
	panel.BackgroundColor3 = THEME.Glass
	panel.BackgroundTransparency = 0.04
	panel.BorderSizePixel = 0
	panel.GroupTransparency = 1
	panel.Parent = parent
	newCorner(panel, 10)
	newStroke(panel, 0)
	local scale = Instance.new("UIScale")
	scale.Parent = panel
	return panel, scale
end

local function showDeviceModal(boot, janitor)
	local dim = newFrame(boot, UDim2.fromScale(1, 1), nil, Color3.new(0, 0, 0), 0.45)
	local panel, scale = makeBootPanel(boot, BOOT.Modal)
	attachFit(boot, scale, BOOT.Modal, janitor)

	local title = newLabel(panel, "Choose Your Interface", 16, THEME.Text)
	title.Font = FONT_BOLD
	title.Position = UDim2.fromOffset(20, 18)
	title.Size = UDim2.new(1, -40, 0, 22)

	local description = newLabel(panel, "Select your preferred layout.", 12, THEME.TextSecondary)
	description.Position = UDim2.fromOffset(20, 44)
	description.Size = UDim2.new(1, -40, 0, 18)

	local hint = newLabel(panel, "Touch and keyboard were both detected.", 11, THEME.TextMuted)
	hint.Position = UDim2.fromOffset(20, 64)
	hint.Size = UDim2.new(1, -40, 0, 16)

	local pcButton = makeActionButton(panel, "PC Mode", true)
	pcButton.Position = UDim2.fromOffset(20, 96)
	pcButton.Size = UDim2.new(1, -40, 0, 40)

	local mobileButton = makeActionButton(panel, "Mobile Mode", false)
	mobileButton.Position = UDim2.fromOffset(20, 146)
	mobileButton.Size = UDim2.new(1, -40, 0, 40)

	local bindable = Instance.new("BindableEvent")
	janitor:Add(bindable)
	local chosen = false
	local function choose(mode)
		if chosen then
			return
		end
		chosen = true
		bindable:Fire(mode)
	end
	janitor:Add(pcButton.Activated:Connect(function()
		choose("PC")
	end))
	janitor:Add(mobileButton.Activated:Connect(function()
		choose("Mobile")
	end))

	TweenService:Create(panel, TweenInfo.new(TIME.Modal, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		GroupTransparency = 0,
	}):Play()

	local mode = bindable.Event:Wait()
	dim:Destroy()
	panel:Destroy()
	return mode
end

local function showLoading(boot, janitor)
	local dim = newFrame(boot, UDim2.fromScale(1, 1), nil, Color3.new(0, 0, 0), 0.35)
	local panel, scale = makeBootPanel(boot, BOOT.Loading)
	attachFit(boot, scale, BOOT.Loading, janitor)

	local brand = newLabel(panel, "m0dzn", 20, THEME.Text)
	brand.Font = FONT_BOLD
	brand.Position = UDim2.fromOffset(20, 18)
	brand.Size = UDim2.new(1, -100, 0, 28)

	local pill = newFrame(panel, UDim2.fromOffset(36, 18), UDim2.new(1, -56, 0, 20), THEME.Secondary, 0)
	newCorner(pill, 9)
	newStroke(pill, 0.2)
	local pillText = newLabel(pill, "V2", 10, THEME.TextSecondary, Enum.TextXAlignment.Center)
	pillText.Font = FONT_BOLD

	local status = newLabel(panel, "Initializing interface...", 12, THEME.TextSecondary)
	status.Position = UDim2.fromOffset(20, 58)
	status.Size = UDim2.new(1, -120, 0, 18)

	local percent = newLabel(panel, "0%", 12, THEME.Text, Enum.TextXAlignment.Right)
	percent.Position = UDim2.new(1, -100, 0, 58)
	percent.Size = UDim2.fromOffset(80, 18)

	local track = newFrame(panel, UDim2.new(1, -40, 0, 6), UDim2.fromOffset(20, 92), THEME.SliderTrack, 0)
	newCorner(track, 3)
	local fill = newFrame(track, UDim2.fromScale(0, 1), nil, THEME.SliderFill, 0)
	newCorner(fill, 3)

	local progress = Instance.new("NumberValue")
	progress.Value = 0
	janitor:Add(progress)
	janitor:Add(progress.Changed:Connect(function(value)
		percent.Text = string.format("%d%%", math.floor(value + 0.5))
	end))

	TweenService:Create(panel, TweenInfo.new(TIME.Modal, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		GroupTransparency = 0,
	}):Play()

	local api = {}
	function api.Stage(text, target)
		status.Text = text
		TweenService:Create(fill, TweenInfo.new(TIME.Loading, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Size = UDim2.fromScale(target / 100, 1),
		}):Play()
		TweenService:Create(progress, TweenInfo.new(TIME.Loading, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Value = target,
		}):Play()
	end
	function api.Fail(message)
		status.Text = message
	end
	function api.Finish()
		TweenService:Create(panel, TweenInfo.new(TIME.WindowOut, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			GroupTransparency = 1,
		}):Play()
		task.wait(TIME.WindowOut)
		dim:Destroy()
		panel:Destroy()
	end
	return api
end

local function runStages(loading, stages)
	for _, stage in ipairs(stages) do
		loading.Stage(stage[1], stage[2])
		stage[3]()
		task.wait(0.05)
	end
end

local function createFloatingPanel(window, title, icon, x, y, width)
	local panel = Instance.new("Frame")
	panel.Name = title .. "Panel"
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Position = UDim2.fromOffset(x, y)
	panel.Size = UDim2.fromOffset(width, 0)
	panel.AutomaticSize = Enum.AutomaticSize.Y
	panel.BackgroundColor3 = THEME.Glass
	panel.BackgroundTransparency = 0.08
	panel.BorderSizePixel = 0
	panel.Parent = window.FloatLayer
	newCorner(panel, 10)
	newStroke(panel, 0.1)

	local layout = Instance.new("UIListLayout")
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = panel

	local header = newButton(panel)
	header.Name = "Header"
	header.Size = UDim2.new(1, 0, 0, 30)
	header.LayoutOrder = 1
	local glyph = newLabel(header, glyphFor(icon), 12, THEME.TextSecondary, Enum.TextXAlignment.Center)
	glyph.Position = UDim2.fromOffset(10, 0)
	glyph.Size = UDim2.fromOffset(20, 30)
	local titleLabel = newLabel(header, title, 12, THEME.Text)
	titleLabel.Font = FONT_BOLD
	titleLabel.Position = UDim2.fromOffset(34, 0)
	titleLabel.Size = UDim2.new(1, -44, 1, 0)

	local separator = newFrame(panel, UDim2.new(1, 0, 0, 1), nil, THEME.Border, 0.2)
	separator.LayoutOrder = 2

	local body = Instance.new("Frame")
	body.Name = "Body"
	body.BackgroundTransparency = 1
	body.BorderSizePixel = 0
	body.Size = UDim2.new(1, 0, 0, 0)
	body.AutomaticSize = Enum.AutomaticSize.Y
	body.LayoutOrder = 3
	body.Parent = panel
	local bodyLayout = Instance.new("UIListLayout")
	bodyLayout.SortOrder = Enum.SortOrder.LayoutOrder
	bodyLayout.Padding = UDim.new(0, 4)
	bodyLayout.Parent = body
	local bodyPadding = Instance.new("UIPadding")
	bodyPadding.PaddingTop = UDim.new(0, 10)
	bodyPadding.PaddingBottom = UDim.new(0, 10)
	bodyPadding.PaddingLeft = UDim.new(0, 10)
	bodyPadding.PaddingRight = UDim.new(0, 10)
	bodyPadding.Parent = body

	window:MakeDraggable(header, panel)
	return panel, body
end

function Window:prepareState(options, mode, playerGui)
	self.Janitor = createJanitor()
	self.Destroyed = false
	self.PlayerGui = playerGui
	self.Mode = mode
	self.Tweens = setmetatable({}, { __mode = "k" })
	self.Keybinds = {}
	self.KeybindOrder = {}
	self.BindToken = 0
	self.TabList = {}
	self.Headers = {}
	self.GroupHeaders = {}
	self.NavOrder = 1
	self.ActiveTab = nil
	self.ActiveDrag = nil
	self.ActiveSlider = nil
	self.ActiveDropdown = nil
	self.BindingKeybind = nil
	self.CameraConnection = nil
	self.Notifications = {}
	self.NotifyOrder = 0
	self.BindRows = {}
	self.SpectatorRows = {}
	self.SpectatorList = sanitizeNames(options.SpectatorList)
	self.DesignSize = resolveSize(options.Size)
	self.Title = optionalString(options.Title, "m0dzn V2")
	self.Subtitle = optionalString(options.Subtitle, "Liquid Glass Interface")
	self.UserScale = 1
	self.Scale = 1
	self.Centered = true
	self.IsOpen = false
	self.Built = false
	self.Viewport = detectViewport()
end

function Window:buildShell()
	local gui = Instance.new("ScreenGui")
	gui.Name = "m0dzn_UI"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.DisplayOrder = 100
	gui.Parent = self.PlayerGui
	self.Gui = gui
	self.Janitor:Add(gui)

	local root = Instance.new("CanvasGroup")
	root.Name = "Root"
	root.AnchorPoint = Vector2.new(0.5, 0.5)
	root.Position = UDim2.fromScale(0.5, 0.5)
	root.Size = UDim2.fromOffset(self.DesignSize.X, self.DesignSize.Y)
	root.BackgroundColor3 = THEME.Glass
	root.BackgroundTransparency = 0.03
	root.BorderSizePixel = 0
	root.GroupTransparency = 1
	root.Visible = false
	root.ClipsDescendants = true
	root.Parent = gui
	newCorner(root, 10)
	newStroke(root, 0)
	self.Root = root

	local rootScale = Instance.new("UIScale")
	rootScale.Scale = 1
	rootScale.Parent = root
	self.RootScale = rootScale

	local silkOverlay = newFrame(root, UDim2.fromScale(1, 1), nil, Color3.fromRGB(220, 220, 228), 0)
	silkOverlay.Name = "Silk"
	newCorner(silkOverlay, 10)
	local silk = Instance.new("UIGradient")
	silk.Rotation = -28
	silk.Color = ColorSequence.new(Color3.fromRGB(255, 255, 255))
	silk.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.96),
		NumberSequenceKeypoint.new(0.5, 0.9),
		NumberSequenceKeypoint.new(1, 0.97),
	})
	silk.Offset = Vector2.new(-0.4, 0)
	silk.Parent = silkOverlay
	local silkTween = TweenService:Create(
		silk,
		TweenInfo.new(9, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
		{ Offset = Vector2.new(0.4, 0) }
	)
	silkTween:Play()
	self.Janitor:Add(function()
		silkTween:Cancel()
	end)

	local sidebar = newFrame(root, UDim2.new(0, DESIGN.Sidebar, 1, 0), nil, THEME.Glass, 0.3)
	sidebar.Name = "Sidebar"
	sidebar.ClipsDescendants = true
	self.Sidebar = sidebar

	local logo = newFrame(sidebar, UDim2.new(1, 0, 0, 52), nil, THEME.Glass, 1)
	logo.Name = "Logo"
	self.Logo = logo
	local mark = newLabel(logo, "m0dzn", 18, THEME.Text)
	mark.Font = FONT_BOLD
	mark.Position = UDim2.fromOffset(18, 12)
	mark.Size = UDim2.new(1, -80, 0, 24)
	local badge = newFrame(logo, UDim2.fromOffset(30, 16), UDim2.new(1, -52, 0, 16), THEME.Secondary, 0)
	newCorner(badge, 8)
	newStroke(badge, 0.2)
	local badgeText = newLabel(badge, "V2", 10, THEME.TextSecondary, Enum.TextXAlignment.Center)
	badgeText.Font = FONT_BOLD
	local subtitle = newLabel(logo, self.Subtitle, 10, THEME.TextMuted)
	subtitle.Position = UDim2.fromOffset(18, 34)
	subtitle.Size = UDim2.new(1, -30, 0, 14)

	local divider = newFrame(root, UDim2.new(0, 1, 1, 0), UDim2.fromOffset(DESIGN.Sidebar - 1, 0), THEME.Border, 0.2)
	divider.Name = "Divider"
	self.Divider = divider

	local nav = Instance.new("ScrollingFrame")
	nav.Name = "Nav"
	nav.BackgroundTransparency = 1
	nav.BorderSizePixel = 0
	nav.Position = UDim2.fromOffset(10, 64)
	nav.Size = UDim2.new(1, -20, 1, -72)
	nav.CanvasSize = UDim2.new()
	nav.AutomaticCanvasSize = Enum.AutomaticSize.Y
	nav.ScrollingDirection = Enum.ScrollingDirection.Y
	nav.ScrollBarThickness = 0
	nav.ClipsDescendants = true
	nav.Parent = sidebar
	self.Nav = nav
	local navLayout = Instance.new("UIListLayout")
	navLayout.SortOrder = Enum.SortOrder.LayoutOrder
	navLayout.Padding = UDim.new(0, 4)
	navLayout.Parent = nav
	self.NavLayout = navLayout

	local content = Instance.new("Frame")
	content.Name = "Content"
	content.BackgroundTransparency = 1
	content.BorderSizePixel = 0
	content.Position = UDim2.fromOffset(DESIGN.Sidebar, 0)
	content.Size = UDim2.new(1, -DESIGN.Sidebar, 1, 0)
	content.ClipsDescendants = true
	content.Parent = root
	self.Content = content

	local title = newLabel(content, self.Title, 16, THEME.Text)
	title.Font = FONT_BOLD
	title.Position = UDim2.fromOffset(18, 12)
	title.Size = UDim2.new(1, -36, 0, 26)
	self.TitleLabel = title

	local floatLayer = newFrame(gui, UDim2.fromScale(1, 1), nil, THEME.Glass, 1)
	floatLayer.Name = "FloatLayer"
	self.FloatLayer = floatLayer

	local popupLayer = newFrame(gui, UDim2.fromScale(1, 1), nil, THEME.Glass, 1)
	popupLayer.Name = "PopupLayer"
	self.PopupLayer = popupLayer

	local notifyLayer = newFrame(gui, UDim2.new(0, 280, 1, -24), UDim2.new(1, -12, 1, -12), THEME.Glass, 1)
	notifyLayer.Name = "NotifyLayer"
	notifyLayer.AnchorPoint = Vector2.new(1, 1)
	local notifyLayout = Instance.new("UIListLayout")
	notifyLayout.SortOrder = Enum.SortOrder.LayoutOrder
	notifyLayout.VerticalAlignment = Enum.VerticalAlignment.Bottom
	notifyLayout.HorizontalAlignment = Enum.HorizontalAlignment.Right
	notifyLayout.Padding = UDim.new(0, 8)
	notifyLayout.Parent = notifyLayer
	self.NotifyLayer = notifyLayer
end

function Window:buildWatermark()
	local pill = newFrame(self.FloatLayer, UDim2.fromOffset(0, 28), UDim2.new(1, -12, 0, 12), THEME.Glass, 0.15)
	pill.Name = "Watermark"
	pill.AnchorPoint = Vector2.new(1, 0)
	pill.AutomaticSize = Enum.AutomaticSize.X
	newCorner(pill, 14)
	newStroke(pill, 0.2)
	local pillLayout = Instance.new("UIListLayout")
	pillLayout.FillDirection = Enum.FillDirection.Horizontal
	pillLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	pillLayout.Parent = pill
	local pillPadding = Instance.new("UIPadding")
	pillPadding.PaddingLeft = UDim.new(0, 12)
	pillPadding.PaddingRight = UDim.new(0, 12)
	pillPadding.Parent = pill

	local text = newLabel(pill, "", 12, THEME.TextSecondary, Enum.TextXAlignment.Center)
	text.AutomaticSize = Enum.AutomaticSize.X
	text.Size = UDim2.new(0, 0, 1, 0)
	text.TextTruncate = Enum.TextTruncate.None
	self.Watermark = pill
	self.WatermarkLabel = text

	local frames, elapsed, fps = 0, 0, nil
	local function refresh()
		if self.Destroyed then
			return
		end
		local ping = readPing()
		local fpsText = fps and tostring(fps) or "—"
		local pingText = ping and string.format("%d ms", math.floor(ping + 0.5)) or "—"
		self.WatermarkLabel.Text = string.format("m0dzn   |   %s FPS   |   %s   |   %s", fpsText, pingText, os.date("%H:%M"))
	end
	self:Connect(RunService.RenderStepped, function(dt)
		frames += 1
		elapsed += dt
		if elapsed >= 0.5 then
			fps = math.floor(frames / elapsed + 0.5)
			frames = 0
			elapsed = 0
			refresh()
		end
	end)
	refresh()
end

function Window:buildBindList()
	local panel, body = createFloatingPanel(self, "Bind List", "layers", 110, 250, FLOAT_WIDTH)
	self.BindListPanel = panel
	self.BindListBody = body
	self:RefreshBindList()
end

function Window:buildSpectators(list)
	local panel, body = createFloatingPanel(self, "Spectators", "eye", 110, 400, FLOAT_WIDTH)
	self.SpectatorsPanel = panel
	self.SpectatorsBody = body
	self:renderSpectators()
end

function Window:buildMobileButton()
	local button = Instance.new("TextButton")
	button.Name = "MobileButton"
	button.AutoButtonColor = false
	button.Text = "m"
	button.Font = FONT_BOLD
	button.TextSize = 18
	button.TextColor3 = THEME.Text
	button.BackgroundColor3 = THEME.Glass
	button.BackgroundTransparency = 0.08
	button.BorderSizePixel = 0
	button.AnchorPoint = Vector2.new(0.5, 0.5)
	button.Position = UDim2.fromOffset(40, 140)
	button.Size = UDim2.fromOffset(46, 46)
	button.Parent = self.FloatLayer
	newCorner(button, 23)
	newStroke(button, 0.1)
	local scale = Instance.new("UIScale")
	scale.Parent = button
	self.MobileButton = button

	local state = self:MakeDraggable(button, button)
	self:Connect(button.MouseButton1Down, function()
		self:Tween(scale, TIME.Press, { Scale = 0.92 })
	end)
	self:Connect(button.MouseButton1Up, function()
		self:Tween(scale, TIME.Press, { Scale = 1 })
	end)
	self:Connect(button.Activated, function()
		if state.Moved then
			return
		end
		self:Toggle()
	end)
end

function Window:buildFloating(options)
	if options.Watermark ~= false then
		self:buildWatermark()
	end
	if options.BindList ~= false then
		self:buildBindList()
	end
	if options.Spectators ~= false then
		self:buildSpectators()
	end
	if options.MobileButton ~= false then
		self:buildMobileButton()
	end
end

function Window:RefreshBindList()
	if self.Destroyed or not self.BindListBody then
		return
	end
	for _, row in ipairs(self.BindRows) do
		row:Destroy()
	end
	table.clear(self.BindRows)

	if #self.KeybindOrder == 0 then
		local empty = newLabel(self.BindListBody, "No binds registered", 12, THEME.TextMuted)
		empty.Size = UDim2.new(1, 0, 0, 20)
		table.insert(self.BindRows, empty)
		return
	end

	for index, entry in ipairs(self.KeybindOrder) do
		local row = newFrame(self.BindListBody, UDim2.new(1, 0, 0, 20), nil, THEME.Card, 1)
		row.LayoutOrder = index
		local dot = newFrame(row, UDim2.fromOffset(6, 6), UDim2.new(0, 0, 0.5, -3), entry.Active and THEME.ActiveTab or THEME.SliderTrack, 0)
		newCorner(dot, 3)
		local name = newLabel(row, entry.Name, 12, entry.Enabled and THEME.TextSecondary or THEME.TextMuted)
		name.Position = UDim2.fromOffset(14, 0)
		name.Size = UDim2.new(1, -74, 1, 0)
		local mode = newLabel(row, entry.Mode, 11, THEME.TextMuted, Enum.TextXAlignment.Right)
		mode.Position = UDim2.new(1, -56, 0, 0)
		mode.Size = UDim2.fromOffset(56, 20)
		table.insert(self.BindRows, row)
	end
end

function Window:renderSpectators()
	if self.Destroyed or not self.SpectatorsBody then
		return
	end
	for _, row in ipairs(self.SpectatorRows) do
		row:Destroy()
	end
	table.clear(self.SpectatorRows)

	if #self.SpectatorList == 0 then
		local empty = newLabel(self.SpectatorsBody, "No spectators", 12, THEME.TextMuted)
		empty.Size = UDim2.new(1, 0, 0, 20)
		table.insert(self.SpectatorRows, empty)
		return
	end

	for index, name in ipairs(self.SpectatorList) do
		local row = newFrame(self.SpectatorsBody, UDim2.new(1, 0, 0, 20), nil, THEME.Card, 1)
		row.LayoutOrder = index
		local dot = newFrame(row, UDim2.fromOffset(16, 16), UDim2.fromOffset(0, 2), THEME.Secondary, 0)
		newCorner(dot, 8)
		local initial = newLabel(dot, string.upper(string.sub(name, 1, 1)), 10, THEME.TextSecondary, Enum.TextXAlignment.Center)
		initial.Font = FONT_BOLD
		local nameLabel = newLabel(row, name, 12, THEME.TextSecondary)
		nameLabel.Position = UDim2.fromOffset(24, 0)
		nameLabel.Size = UDim2.new(1, -24, 1, 0)
		table.insert(self.SpectatorRows, row)
	end
end

function Window:SetSpectators(list)
	if self.Destroyed then
		return
	end
	if type(list) ~= "table" then
		warn("[m0dzn] SetSpectators expects a table of names.")
		return
	end
	self.SpectatorList = sanitizeNames(list)
	self:renderSpectators()
end

function Window:AddSpectator(name)
	if self.Destroyed then
		return
	end
	if type(name) ~= "string" or name == "" then
		warn("[m0dzn] AddSpectator expects a non-empty string.")
		return
	end
	if table.find(self.SpectatorList, name) or #self.SpectatorList >= DESIGN.MaxSpectators then
		return
	end
	table.insert(self.SpectatorList, name)
	self:renderSpectators()
end

function Window:RemoveSpectator(name)
	if self.Destroyed then
		return
	end
	local index = table.find(self.SpectatorList, name)
	if not index then
		return
	end
	table.remove(self.SpectatorList, index)
	self:renderSpectators()
end

local function setPanelVisible(object, value, label)
	if type(value) ~= "boolean" then
		warn("[m0dzn] " .. label .. " expects a boolean.")
		return
	end
	if object then
		object.Visible = value
	end
end

function Window:SetBindListVisible(value)
	if self.Destroyed then
		return
	end
	setPanelVisible(self.BindListPanel, value, "SetBindListVisible")
end

function Window:SetSpectatorsVisible(value)
	if self.Destroyed then
		return
	end
	setPanelVisible(self.SpectatorsPanel, value, "SetSpectatorsVisible")
end

function Window:SetWatermarkVisible(value)
	if self.Destroyed then
		return
	end
	setPanelVisible(self.Watermark, value, "SetWatermarkVisible")
end

function Window:SetMobileButtonVisible(value)
	if self.Destroyed then
		return
	end
	setPanelVisible(self.MobileButton, value, "SetMobileButtonVisible")
end

function Window:Notify(options)
	if self.Destroyed then
		return nil
	end
	if type(options) == "string" then
		options = { Description = options }
	end
	if type(options) ~= "table" then
		warn("[m0dzn] Notify expects a table or a string.")
		return nil
	end

	local title = optionalString(options.Title, "m0dzn")
	local description = options.Description ~= nil and tostring(options.Description) or ""
	local duration = clamp(optionalNumber(options.Duration, 3), 0.5, 30)
	local kind = NOTIFY_GLYPH[options.Type] and options.Type or "Info"

	while #self.Notifications >= DESIGN.MaxNotifications do
		self:dismissNotification(self.Notifications[1], false)
	end

	self.NotifyOrder += 1
	local card = Instance.new("CanvasGroup")
	card.Name = "Notification"
	card.Size = UDim2.new(1, 0, 0, 0)
	card.AutomaticSize = Enum.AutomaticSize.Y
	card.BackgroundColor3 = THEME.Glass
	card.BackgroundTransparency = 0.04
	card.BorderSizePixel = 0
	card.GroupTransparency = 1
	card.LayoutOrder = self.NotifyOrder
	card.Parent = self.NotifyLayer
	newCorner(card, 10)
	newStroke(card, 0.1)

	local cardScale = Instance.new("UIScale")
	cardScale.Scale = 0.96
	cardScale.Parent = card

	local cardPadding = Instance.new("UIPadding")
	cardPadding.PaddingTop = UDim.new(0, 10)
	cardPadding.PaddingBottom = UDim.new(0, 10)
	cardPadding.PaddingLeft = UDim.new(0, 12)
	cardPadding.PaddingRight = UDim.new(0, 12)
	cardPadding.Parent = card

	local cardLayout = Instance.new("UIListLayout")
	cardLayout.FillDirection = Enum.FillDirection.Horizontal
	cardLayout.VerticalAlignment = Enum.VerticalAlignment.Top
	cardLayout.SortOrder = Enum.SortOrder.LayoutOrder
	cardLayout.Padding = UDim.new(0, 10)
	cardLayout.Parent = card

	local icon = newFrame(card, UDim2.fromOffset(22, 22), nil, THEME.ActiveTab, 0)
	icon.LayoutOrder = 1
	newCorner(icon, 11)
	local iconText = newLabel(icon, NOTIFY_GLYPH[kind], 12, THEME.ActiveTabText, Enum.TextXAlignment.Center)
	iconText.Font = FONT_BOLD

	local textHolder = Instance.new("Frame")
	textHolder.Name = "Text"
	textHolder.BackgroundTransparency = 1
	textHolder.BorderSizePixel = 0
	textHolder.Size = UDim2.new(1, -32, 0, 0)
	textHolder.AutomaticSize = Enum.AutomaticSize.Y
	textHolder.LayoutOrder = 2
	textHolder.Parent = card
	local textLayout = Instance.new("UIListLayout")
	textLayout.SortOrder = Enum.SortOrder.LayoutOrder
	textLayout.Padding = UDim.new(0, 2)
	textLayout.Parent = textHolder

	newWrapLabel(textHolder, title, THEME.Text, FONT_BOLD, 13, 1)
	if description ~= "" then
		newWrapLabel(textHolder, description, THEME.TextSecondary, FONT, 12, 2)
	end

	local record = { Frame = card, Scale = cardScale, Closed = false }
	table.insert(self.Notifications, record)
	self:Tween(card, TIME.NotifIn, { GroupTransparency = 0 })
	self:Tween(cardScale, TIME.NotifIn, { Scale = 1 })

	task.delay(duration, function()
		if not record.Closed then
			self:dismissNotification(record, false)
		end
	end)

	return {
		Dismiss = function()
			self:dismissNotification(record, false)
		end,
	}
end

function Window:dismissNotification(record, instant)
	if record.Closed then
		return
	end
	record.Closed = true
	local index = table.find(self.Notifications, record)
	if index then
		table.remove(self.Notifications, index)
	end
	if instant or self.Destroyed or not record.Frame.Parent then
		record.Frame:Destroy()
		return
	end
	self:Tween(record.Scale, TIME.NotifOut, { Scale = 0.96 })
	local fade = self:Tween(record.Frame, TIME.NotifOut, { GroupTransparency = 1 })
	if fade then
		fade.Completed:Once(function()
			record.Frame:Destroy()
		end)
	else
		record.Frame:Destroy()
	end
end

function Window:reveal()
	if self.Destroyed then
		return
	end
	self.IsOpen = true
	self.Root.Visible = true
	self.Root.GroupTransparency = 1
	self.RootScale.Scale = self.Scale * 0.96
	self:Tween(self.Root, TIME.WindowIn, { GroupTransparency = 0 })
	self:Tween(self.RootScale, TIME.WindowIn, { Scale = self.Scale })
end

function Window:SetVisible(value)
	if self.Destroyed then
		return
	end
	if type(value) ~= "boolean" then
		warn("[m0dzn] SetVisible expects a boolean.")
		return
	end
	if value == self.IsOpen then
		return
	end
	self.IsOpen = value
	if value then
		self.Root.Visible = true
		self.Root.GroupTransparency = 1
		self.RootScale.Scale = self.Scale * 0.96
		self:Tween(self.Root, TIME.WindowIn, { GroupTransparency = 0 })
		self:Tween(self.RootScale, TIME.WindowIn, { Scale = self.Scale })
	else
		self.ActiveDrag = nil
		self.ActiveSlider = nil
		self:CancelBinding()
		self:releaseAll()
		if self.ActiveDropdown then
			self.ActiveDropdown.Close()
		end
		local fade = self:Tween(self.Root, TIME.WindowOut, { GroupTransparency = 1 })
		self:Tween(self.RootScale, TIME.WindowOut, { Scale = self.Scale * 0.96 })
		if fade then
			fade.Completed:Once(function()
				if not self.IsOpen and not self.Destroyed then
					self.Root.Visible = false
				end
			end)
		else
			self.Root.Visible = false
		end
	end
end

function Window:Toggle()
	if self.Destroyed then
		return
	end
	self:SetVisible(not self.IsOpen)
end

function Window:SetTab(tab)
	if self.Destroyed then
		return
	end
	if type(tab) ~= "table" or tab.Window ~= self then
		warn("[m0dzn] SetTab expects a tab created by this window.")
		return
	end
	self:SelectTab(tab)
end

function Window:SetMode(value)
	if self.Destroyed then
		return
	end
	local nextMode = normalizeMode(value)
	if nextMode == "Auto" then
		nextMode = resolveDevice(UserInputService.TouchEnabled, UserInputService.KeyboardEnabled) or "PC"
	end
	if nextMode == self.Mode then
		return
	end
	self.Mode = nextMode
	self:CancelBinding()
	self.ActiveDrag = nil
	self.ActiveSlider = nil
	if self.ActiveDropdown then
		self.ActiveDropdown.Close()
	end
	for _, entry in ipairs(self.KeybindOrder) do
		entry.TouchHeld = false
		if entry.Active then
			entry.SetActive(false)
		end
		entry.Render(true)
	end
	self:Relayout()
end

function Window:SetScale(value)
	if self.Destroyed then
		return
	end
	if not isFinite(value) then
		warn("[m0dzn] SetScale expects a finite number.")
		return
	end
	self.UserScale = clamp(value, 0.5, 1.5)
	self:Relayout()
end

function Window:Destroy()
	if self.Destroyed then
		return
	end
	self.Destroyed = true
	if m0dzn.Active == self then
		m0dzn.Active = nil
	end
	self.ActiveDrag = nil
	self.ActiveSlider = nil
	self.BindingKeybind = nil
	if self.ActiveDropdown then
		local dropdown = self.ActiveDropdown
		self.ActiveDropdown = nil
		pcall(dropdown.Close)
	end
	self:releaseRecords()
	for _, record in ipairs(table.clone(self.Notifications or {})) do
		self:dismissNotification(record, true)
	end
	if self.Tweens then
		for _, map in pairs(self.Tweens) do
			for _, tween in pairs(map) do
				tween:Cancel()
			end
		end
		table.clear(self.Tweens)
	end
	if self.Janitor then
		self.Janitor:Clean()
	end
	if self.Gui then
		self.Gui:Destroy()
	end
	self.TabList = {}
	self.Keybinds = {}
	self.KeybindOrder = {}
	self.BindRows = {}
	self.SpectatorRows = {}
end

function m0dzn:CreateWindow(options)
	options = type(options) == "table" and options or {}

	local player = Players.LocalPlayer
	if not player then
		error("[m0dzn] CreateWindow must run on the client: Players.LocalPlayer is nil.", 2)
	end
	local playerGui = player:FindFirstChildOfClass("PlayerGui") or player:WaitForChild("PlayerGui", 10)
	if not playerGui then
		error("[m0dzn] PlayerGui was not available after 10 seconds.", 2)
	end

	local mode = normalizeMode(options.Mode)
	if mode == "Auto" then
		mode = resolveDevice(UserInputService.TouchEnabled, UserInputService.KeyboardEnabled)
	end

	local bootJanitor = createJanitor()
	local boot = makeScreenGui("m0dzn_Boot", playerGui, 1000)
	bootJanitor:Add(boot)

	if not mode then
		mode = showDeviceModal(boot, bootJanitor)
	end

	local loading = showLoading(boot, bootJanitor)
	local window = setmetatable({}, Window)

	local stages = {
		{ "Initializing interface...", 10, function()
			window:prepareState(options, mode, playerGui)
		end },
		{ "Detecting viewport...", 24, function()
			window.Viewport = detectViewport()
		end },
		{ "Preparing glass surfaces...", 46, function()
			window:buildShell()
		end },
		{ "Building components...", 70, function()
			window:buildFloating(options)
		end },
		{ "Configuring interactions...", 88, function()
			window:BindInput()
		end },
		{ "Ready.", 100, function()
			window.Built = true
			window:Relayout()
		end },
	}

	local ok, err = xpcall(runStages, debug.traceback, loading, stages)
	if not ok then
		loading.Fail("Initialization failed. See the output for details.")
		warn("[m0dzn] Initialization failed: " .. tostring(err))
		window:Destroy()
		task.wait(1.5)
		bootJanitor:Clean()
		return nil
	end

	loading.Finish()
	window:reveal()
	bootJanitor:Clean()
	m0dzn.Active = window
	return window
end

function m0dzn:Notify(options)
	local window = m0dzn.Active
	if not window or window.Destroyed then
		warn("[m0dzn] Notify needs an active window. Call CreateWindow first.")
		return nil
	end
	return window:Notify(options)
end

return m0dzn
