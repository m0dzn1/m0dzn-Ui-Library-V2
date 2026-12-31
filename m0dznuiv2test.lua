--[[
    m0dzn UI V2 - STANDALONE FULL COMPONENT TEST
    File: m0dznuiv2test.lua

    This is a single-file bundle: it contains the complete m0dzn_V2 library
    followed by the component demo. It does NOT fetch a second Lua file.

    GitHub raw URL:
    https://raw.githubusercontent.com/m0dzn1/m0dzn-Ui-Library-V2/refs/heads/main/m0dznuiv2test.lua

    Run in a Luau environment that supports loadstring and game:HttpGet:
    loadstring(game:HttpGet("https://raw.githubusercontent.com/m0dzn1/m0dzn-Ui-Library-V2/refs/heads/main/m0dznuiv2test.lua"))()

    UI-only demonstration. Callbacks print values and display notifications.
]]

--[[
    m0dzn UI Library V2.0.0
    Monochrome liquid-glass UI components for Roblox client interfaces.

    Intended use:
      - Put this file in a ModuleScript and require it from a LocalScript.
      - The module creates UI under the LocalPlayer's PlayerGui by default.

    This library provides interface components and callbacks only. It does not
    implement game automation, aiming, targeting, or other gameplay actions.
]]

local m0dzn = {
    Name = "m0dzn",
    Version = "2.0.0",
    _activeWindow = nil,
}

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local Stats = game:GetService("Stats")

local COLORS = {
    Background = Color3.fromRGB(10, 11, 13),
    Surface = Color3.fromRGB(17, 18, 20),
    Surface2 = Color3.fromRGB(23, 24, 27),
    Surface3 = Color3.fromRGB(32, 33, 36),
    White = Color3.fromRGB(247, 247, 249),
    Text = Color3.fromRGB(232, 233, 236),
    Muted = Color3.fromRGB(153, 155, 161),
    Dim = Color3.fromRGB(103, 106, 113),
    Stroke = Color3.fromRGB(255, 255, 255),
}

local FONT = Enum.Font.Gotham
local FONT_MEDIUM = Enum.Font.GothamMedium
local FONT_BOLD = Enum.Font.GothamSemibold

local function create(className, properties, parent)
    local object = Instance.new(className)
    for property, value in pairs(properties or {}) do
        object[property] = value
    end
    if parent then
        object.Parent = parent
    end
    return object
end

local function addCorner(parent, radius)
    return create("UICorner", {
        CornerRadius = UDim.new(0, radius or 8),
    }, parent)
end

local function addStroke(parent, transparency, thickness)
    return create("UIStroke", {
        Color = COLORS.Stroke,
        Transparency = transparency == nil and 0.88 or transparency,
        Thickness = thickness or 1,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
    }, parent)
end

local function addPadding(parent, left, right, top, bottom)
    return create("UIPadding", {
        PaddingLeft = UDim.new(0, left or 0),
        PaddingRight = UDim.new(0, right or 0),
        PaddingTop = UDim.new(0, top or 0),
        PaddingBottom = UDim.new(0, bottom or 0),
    }, parent)
end

local function tween(object, duration, properties, style, direction)
    if not object or not object.Parent then
        return nil
    end
    local animation = TweenService:Create(
        object,
        TweenInfo.new(duration or 0.18, style or Enum.EasingStyle.Quart, direction or Enum.EasingDirection.Out),
        properties
    )
    animation:Play()
    return animation
end

local function safeCallback(callback, ...)
    if type(callback) == "function" then
        local ok, err = pcall(callback, ...)
        if not ok then
            warn("[m0dzn UI V2] Callback error: " .. tostring(err))
        end
    end
end

local function makeLabel(parent, text, size, position, font, color)
    return create("TextLabel", {
        BackgroundTransparency = 1,
        Size = size,
        Position = position or UDim2.new(),
        Font = font or FONT,
        Text = tostring(text or ""),
        TextColor3 = color or COLORS.Text,
        TextSize = 12,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Center,
        TextTruncate = Enum.TextTruncate.AtEnd,
    }, parent)
end

local function makeButton(parent, text, size, position)
    local button = create("TextButton", {
        AutoButtonColor = false,
        BackgroundColor3 = COLORS.Surface3,
        BackgroundTransparency = 0.16,
        BorderSizePixel = 0,
        Size = size,
        Position = position or UDim2.new(),
        Font = FONT_MEDIUM,
        Text = tostring(text or ""),
        TextColor3 = COLORS.Text,
        TextSize = 11,
    }, parent)
    addCorner(button, 7)
    addStroke(button, 0.94, 1)
    button.MouseEnter:Connect(function()
        tween(button, 0.14, { BackgroundTransparency = 0.02 })
    end)
    button.MouseLeave:Connect(function()
        tween(button, 0.14, { BackgroundTransparency = 0.16 })
    end)
    return button
end

local function normalizeNumber(value, minValue, maxValue)
    local number = tonumber(value) or minValue
    return math.clamp(number, minValue, maxValue)
end

local function formatNumber(value)
    if math.abs(value - math.floor(value)) < 0.0001 then
        return tostring(math.floor(value))
    end
    return string.format("%.1f", value)
end

local function createSwitch(parent, defaultValue, callback, size)
    local width = size and size.X.Offset or 36
    local height = size and size.Y.Offset or 20
    local track = create("Frame", {
        BackgroundColor3 = defaultValue and COLORS.White or COLORS.Surface3,
        BackgroundTransparency = defaultValue and 0 or 0.12,
        BorderSizePixel = 0,
        Size = size or UDim2.fromOffset(36, 20),
    }, parent)
    addCorner(track, 20)
    local knobSize = math.max(12, height - 6)
    local knob = create("Frame", {
        AnchorPoint = Vector2.new(0, 0.5),
        BackgroundColor3 = defaultValue and COLORS.Background or COLORS.White,
        BorderSizePixel = 0,
        Position = defaultValue and UDim2.new(1, -knobSize - 3, 0.5, 0) or UDim2.new(0, 3, 0.5, 0),
        Size = UDim2.fromOffset(knobSize, knobSize),
    }, track)
    addCorner(knob, knobSize)
    local hitbox = create("TextButton", {
        BackgroundTransparency = 1,
        Text = "",
        Size = UDim2.fromScale(1, 1),
        ZIndex = 5,
    }, track)

    local state = defaultValue == true
    local control = {}

    function control:Set(value, silent)
        state = value == true
        tween(track, 0.16, {
            BackgroundColor3 = state and COLORS.White or COLORS.Surface3,
            BackgroundTransparency = state and 0 or 0.12,
        })
        tween(knob, 0.16, {
            Position = state and UDim2.new(1, -knobSize - 3, 0.5, 0) or UDim2.new(0, 3, 0.5, 0),
            BackgroundColor3 = state and COLORS.Background or COLORS.White,
        })
        if not silent then
            safeCallback(callback, state)
        end
    end

    function control:Get()
        return state
    end

    hitbox.MouseButton1Click:Connect(function()
        control:Set(not state, false)
    end)

    control.Frame = track
    return control
end

local function getPlayerGui()
    local player = Players.LocalPlayer
    assert(player, "m0dzn UI V2 must be created from a client LocalScript.")
    return player:WaitForChild("PlayerGui")
end

--// Window ------------------------------------------------------------------

function m0dzn:CreateWindow(configuration)
    local config = configuration or {}
    local playerGui = config.Parent or getPlayerGui()

    if self._activeWindow and self._activeWindow.Destroy then
        self._activeWindow:Destroy()
    end

    local window = {
        _tabs = {},
        _selectedTab = nil,
        _visible = true,
        _connections = {},
        _config = config,
    }

    local screenGui = create("ScreenGui", {
        Name = "m0dzn_UI_V2",
        ResetOnSpawn = false,
        IgnoreGuiInset = true,
        ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
        DisplayOrder = 80,
    }, playerGui)
    window.Gui = screenGui

    local main = create("Frame", {
        Name = "Main",
        AnchorPoint = Vector2.new(0.5, 0.5),
        BackgroundColor3 = COLORS.Background,
        BackgroundTransparency = 0.12,
        BorderSizePixel = 0,
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(730, 500),
        ClipsDescendants = true,
    }, screenGui)
    window.Main = main
    addCorner(main, 13)
    addStroke(main, 0.72, 1)
    create("UIGradient", {
        Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, Color3.fromRGB(31, 32, 35)),
            ColorSequenceKeypoint.new(0.48, Color3.fromRGB(13, 14, 16)),
            ColorSequenceKeypoint.new(1, Color3.fromRGB(24, 25, 28)),
        }),
        Rotation = 115,
    }, main)

    -- A subtle glass sheen, kept decorative and non-interactive.
    local sheen = create("Frame", {
        Name = "GlassSheen",
        BackgroundColor3 = COLORS.White,
        BackgroundTransparency = 0.965,
        BorderSizePixel = 0,
        Position = UDim2.new(0, 128, 0, 0),
        Size = UDim2.new(1, -128, 1, 0),
        ZIndex = 0,
    }, main)
    create("UIGradient", {
        Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 0.95),
            NumberSequenceKeypoint.new(0.35, 0.2),
            NumberSequenceKeypoint.new(0.7, 0.88),
            NumberSequenceKeypoint.new(1, 1),
        }),
        Rotation = 28,
    }, sheen)

    local sidebar = create("Frame", {
        Name = "Sidebar",
        BackgroundColor3 = Color3.fromRGB(8, 9, 11),
        BackgroundTransparency = 0.22,
        BorderSizePixel = 0,
        Size = UDim2.new(0, 132, 1, 0),
        ZIndex = 2,
    }, main)
    addStroke(sidebar, 0.96, 1)

    local emblem = makeLabel(sidebar, "m", UDim2.fromOffset(28, 30), UDim2.fromOffset(18, 13), FONT_BOLD, COLORS.White)
    emblem.TextSize = 28
    emblem.Font = Enum.Font.GothamBlack
    emblem.TextXAlignment = Enum.TextXAlignment.Center
    local brand = makeLabel(sidebar, config.Title or "m0dzn", UDim2.new(1, -58, 0, 21), UDim2.fromOffset(51, 15), FONT_BOLD, COLORS.White)
    brand.TextSize = 14
    local subtitle = makeLabel(sidebar, config.Subtitle or "V2", UDim2.new(1, -58, 0, 15), UDim2.fromOffset(52, 34), FONT, COLORS.Muted)
    subtitle.TextSize = 9

    local navScroll = create("ScrollingFrame", {
        Name = "Navigation",
        Active = true,
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Position = UDim2.fromOffset(9, 67),
        Size = UDim2.new(1, -18, 1, -80),
        CanvasSize = UDim2.new(),
        ScrollBarThickness = 2,
        ScrollBarImageColor3 = COLORS.Dim,
    }, sidebar)
    local navLayout = create("UIListLayout", {
        Padding = UDim.new(0, 5),
        SortOrder = Enum.SortOrder.LayoutOrder,
    }, navScroll)
    navLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
        navScroll.CanvasSize = UDim2.new(0, 0, 0, navLayout.AbsoluteContentSize.Y + 8)
    end)

    local content = create("Frame", {
        Name = "Content",
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(132, 0),
        Size = UDim2.new(1, -132, 1, 0),
        ZIndex = 1,
    }, main)
    local pageTitle = makeLabel(content, "Welcome", UDim2.new(1, -34, 0, 25), UDim2.fromOffset(18, 10), FONT_MEDIUM, COLORS.White)
    pageTitle.TextSize = 16
    local pageSubtitle = makeLabel(content, "m0dzn interface", UDim2.new(1, -34, 0, 15), UDim2.fromOffset(18, 34), FONT, COLORS.Muted)
    pageSubtitle.TextSize = 9

    local pageHost = create("Frame", {
        Name = "Pages",
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(12, 57),
        Size = UDim2.new(1, -24, 1, -69),
    }, content)

    -- Toasts
    local toastHolder = create("Frame", {
        Name = "Notifications",
        AnchorPoint = Vector2.new(1, 1),
        BackgroundTransparency = 1,
        Position = UDim2.new(1, -18, 1, -18),
        Size = UDim2.fromOffset(290, 260),
        ZIndex = 100,
    }, screenGui)
    create("UIListLayout", {
        Padding = UDim.new(0, 8),
        SortOrder = Enum.SortOrder.LayoutOrder,
        VerticalAlignment = Enum.VerticalAlignment.Bottom,
        HorizontalAlignment = Enum.HorizontalAlignment.Right,
    }, toastHolder)

    function window:Notify(options)
        local opts = options or {}
        local duration = math.clamp(tonumber(opts.Duration) or 3, 1, 12)
        local toast = create("Frame", {
            BackgroundColor3 = COLORS.Surface,
            BackgroundTransparency = 0.08,
            BorderSizePixel = 0,
            Size = UDim2.fromOffset(270, 68),
            ZIndex = 101,
        }, toastHolder)
        addCorner(toast, 9)
        addStroke(toast, 0.82, 1)
        local accent = create("Frame", {
            BackgroundColor3 = COLORS.White,
            BackgroundTransparency = 0.12,
            BorderSizePixel = 0,
            Position = UDim2.fromOffset(0, 11),
            Size = UDim2.fromOffset(2, 46),
            ZIndex = 102,
        }, toast)
        addCorner(accent, 2)
        local title = makeLabel(toast, opts.Title or "Notification", UDim2.new(1, -28, 0, 20), UDim2.fromOffset(14, 9), FONT_BOLD, COLORS.White)
        title.TextSize = 12
        title.ZIndex = 102
        local message = makeLabel(toast, opts.Content or "", UDim2.new(1, -28, 0, 27), UDim2.fromOffset(14, 31), FONT, COLORS.Muted)
        message.TextSize = 10
        message.TextWrapped = true
        message.ZIndex = 102
        toast.Position = UDim2.fromOffset(285, 0)
        toast.BackgroundTransparency = 1
        tween(toast, 0.22, { Position = UDim2.new(0, 0, 0, 0), BackgroundTransparency = 0.08 })
        task.delay(duration, function()
            if toast and toast.Parent then
                tween(toast, 0.18, { Position = UDim2.fromOffset(285, 0), BackgroundTransparency = 1 })
                task.delay(0.2, function()
                    if toast then
                        toast:Destroy()
                    end
                end)
            end
        end)
    end

    -- Top-right status pill
    if config.Watermark ~= false then
        local watermark = create("Frame", {
            Name = "Watermark",
            AnchorPoint = Vector2.new(1, 0),
            BackgroundColor3 = COLORS.Background,
            BackgroundTransparency = 0.2,
            BorderSizePixel = 0,
            Position = UDim2.new(1, -16, 0, 14),
            Size = UDim2.fromOffset(270, 31),
            ZIndex = 50,
        }, screenGui)
        addCorner(watermark, 9)
        addStroke(watermark, 0.82, 1)
        local mark = makeLabel(watermark, "m", UDim2.fromOffset(22, 25), UDim2.fromOffset(8, 3), Enum.Font.GothamBlack, COLORS.White)
        mark.TextSize = 21
        mark.TextXAlignment = Enum.TextXAlignment.Center
        mark.ZIndex = 51
        local separator = create("Frame", { BackgroundColor3 = COLORS.White, BackgroundTransparency = 0.88, BorderSizePixel = 0, Position = UDim2.fromOffset(37, 7), Size = UDim2.fromOffset(1, 17), ZIndex = 51 }, watermark)
        local fpsLabel = makeLabel(watermark, "-- FPS", UDim2.fromOffset(56, 25), UDim2.fromOffset(46, 3), FONT_MEDIUM, COLORS.Text)
        fpsLabel.TextSize = 10
        fpsLabel.ZIndex = 51
        local sep2 = create("Frame", { BackgroundColor3 = COLORS.White, BackgroundTransparency = 0.9, BorderSizePixel = 0, Position = UDim2.fromOffset(105, 7), Size = UDim2.fromOffset(1, 17), ZIndex = 51 }, watermark)
        local pingLabel = makeLabel(watermark, "-- ms", UDim2.fromOffset(52, 25), UDim2.fromOffset(114, 3), FONT_MEDIUM, COLORS.Text)
        pingLabel.TextSize = 10
        pingLabel.ZIndex = 51
        local sep3 = create("Frame", { BackgroundColor3 = COLORS.White, BackgroundTransparency = 0.9, BorderSizePixel = 0, Position = UDim2.fromOffset(171, 7), Size = UDim2.fromOffset(1, 17), ZIndex = 51 }, watermark)
        local clockLabel = makeLabel(watermark, "--:--", UDim2.fromOffset(54, 25), UDim2.fromOffset(181, 3), FONT_MEDIUM, COLORS.Text)
        clockLabel.TextSize = 10
        clockLabel.ZIndex = 51

        local frameCount, elapsed = 0, 0
        table.insert(window._connections, RunService.RenderStepped:Connect(function(delta)
            frameCount += 1
            elapsed += delta
            if elapsed >= 1 then
                fpsLabel.Text = string.format("%d FPS", math.floor(frameCount / elapsed + 0.5))
                frameCount, elapsed = 0, 0
            end
        end))
        local statusElapsed = 0
        table.insert(window._connections, RunService.Heartbeat:Connect(function(delta)
            if not watermark.Parent then
                return
            end
            statusElapsed += delta
            if statusElapsed < 1 then
                return
            end
            statusElapsed = 0
            clockLabel.Text = os.date("%H:%M")
            local pingText = "-- ms"
            local ok, value = pcall(function()
                local network = Stats:FindFirstChild("Network")
                local serverStats = network and network:FindFirstChild("ServerStatsItem")
                local dataPing = serverStats and serverStats:FindFirstChild("Data Ping")
                if dataPing then
                    return dataPing:GetValueString()
                end
                return nil
            end)
            if ok and value then
                local numeric = tostring(value):match("[%d%.]+")
                if numeric then
                    pingText = tostring(math.floor(tonumber(numeric) + 0.5)) .. " ms"
                end
            end
            pingLabel.Text = pingText
        end))
    end

    -- Optional local lighting blur. The effect is removed when this window is destroyed.
    local blurEffect
    if config.BlurEffect == true then
        blurEffect = create("BlurEffect", {
            Name = "m0dznV2_Blur",
            Size = 0,
            Enabled = true,
        }, Lighting)
        window._blur = blurEffect
        tween(blurEffect, 0.25, { Size = 10 })
    end

    function window:SetVisible(isVisible)
        local visible = isVisible == true
        if self._visible == visible then
            return
        end
        self._visible = visible
        if visible then
            main.Visible = true
            main.BackgroundTransparency = 1
            main.Size = UDim2.fromOffset(710, 485)
            tween(main, 0.22, { Size = UDim2.fromOffset(730, 500), BackgroundTransparency = 0.12 })
        else
            local animation = tween(main, 0.16, { Size = UDim2.fromOffset(710, 485), BackgroundTransparency = 1 })
            if animation then
                animation.Completed:Once(function()
                    if not self._visible and main.Parent then
                        main.Visible = false
                    end
                end)
            else
                main.Visible = false
            end
        end
        if blurEffect and blurEffect.Parent then
            tween(blurEffect, 0.2, { Size = visible and 10 or 0 })
        end
    end

    function window:Toggle()
        self:SetVisible(not self._visible)
    end

    function window:Destroy()
        for _, connection in ipairs(self._connections) do
            pcall(function() connection:Disconnect() end)
        end
        self._connections = {}
        if self._blur and self._blur.Parent then
            self._blur:Destroy()
        end
        if screenGui and screenGui.Parent then
            screenGui:Destroy()
        end
        if m0dzn._activeWindow == self then
            m0dzn._activeWindow = nil
        end
    end

    local toggleKey = config.ToggleKey or Enum.KeyCode.RightShift
    table.insert(window._connections, UserInputService.InputBegan:Connect(function(input, gameProcessed)
        if gameProcessed then
            return
        end
        if input.KeyCode == toggleKey then
            window:Toggle()
        end
    end))

    function window:AddCategory(name)
        local label = makeLabel(navScroll, string.upper(tostring(name or "CATEGORY")), UDim2.new(1, -6, 0, 21), nil, FONT_BOLD, COLORS.Dim)
        label.TextSize = 9
        label.LayoutOrder = #self._tabs * 10 + 1
        label.TextXAlignment = Enum.TextXAlignment.Left
        addPadding(label, 7, 0, 0, 0)
        return label
    end

    local function selectTab(tab)
        if window._selectedTab == tab then
            return
        end
        if window._selectedTab then
            window._selectedTab.Page.Visible = false
            tween(window._selectedTab.NavButton, 0.15, { BackgroundTransparency = 1, TextColor3 = COLORS.Muted })
            if window._selectedTab.IconLabel then
                local iconProperty = window._selectedTab.IconIsImage and "ImageColor3" or "TextColor3"
                tween(window._selectedTab.IconLabel, 0.15, { [iconProperty] = COLORS.Muted })
            end
        end
        window._selectedTab = tab
        tab.Page.Visible = true
        pageTitle.Text = tab.Name
        pageSubtitle.Text = tab.Description or "m0dzn interface"
        tween(tab.NavButton, 0.15, { BackgroundTransparency = 0, TextColor3 = COLORS.White })
        if tab.IconLabel then
            local iconProperty = tab.IconIsImage and "ImageColor3" or "TextColor3"
            tween(tab.IconLabel, 0.15, { [iconProperty] = COLORS.White })
        end
    end

    function window:CreateTab(tabConfig)
        local opts = tabConfig or {}
        local tab = {
            Name = opts.Name or "Tab",
            Description = opts.Description or "m0dzn interface",
            _cards = {},
        }

        local navButton = create("TextButton", {
            AutoButtonColor = false,
            BackgroundColor3 = COLORS.White,
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            Size = UDim2.new(1, 0, 0, 31),
            Text = "",
            LayoutOrder = #window._tabs * 10 + 2,
        }, navScroll)
        addCorner(navButton, 7)
        tab.NavButton = navButton

        local iconValue = opts.Icon
        local iconLabel
        if type(iconValue) == "string" and iconValue:match("^rbxassetid://") then
            tab.IconIsImage = true
            iconLabel = create("ImageLabel", {
                BackgroundTransparency = 1,
                Image = iconValue,
                ImageColor3 = COLORS.Muted,
                Position = UDim2.fromOffset(9, 7),
                Size = UDim2.fromOffset(17, 17),
            }, navButton)
        else
            iconLabel = makeLabel(navButton, type(iconValue) == "string" and iconValue or "•", UDim2.fromOffset(18, 25), UDim2.fromOffset(9, 3), FONT_BOLD, COLORS.Muted)
            iconLabel.TextSize = 15
            iconLabel.TextXAlignment = Enum.TextXAlignment.Center
        end
        tab.IconLabel = iconLabel
        local navText = makeLabel(navButton, tab.Name, UDim2.new(1, -39, 1, 0), UDim2.fromOffset(34, 0), FONT_MEDIUM, COLORS.Muted)
        navText.TextSize = 11
        navButton.MouseButton1Click:Connect(function()
            selectTab(tab)
        end)
        navButton.MouseEnter:Connect(function()
            if window._selectedTab ~= tab then
                tween(navButton, 0.12, { BackgroundTransparency = 0.78 })
            end
        end)
        navButton.MouseLeave:Connect(function()
            if window._selectedTab ~= tab then
                tween(navButton, 0.12, { BackgroundTransparency = 1 })
            end
        end)

        local page = create("ScrollingFrame", {
            Name = tab.Name .. "Page",
            Active = true,
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            Size = UDim2.fromScale(1, 1),
            CanvasSize = UDim2.new(),
            ScrollBarThickness = 2,
            ScrollBarImageColor3 = COLORS.Dim,
            Visible = false,
        }, pageHost)
        tab.Page = page

        local leftColumn = create("Frame", {
            Name = "LeftColumn",
            BackgroundTransparency = 1,
            Position = UDim2.new(0, 0, 0, 0),
            Size = UDim2.new(0.5, -6, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
        }, page)
        local rightColumn = create("Frame", {
            Name = "RightColumn",
            BackgroundTransparency = 1,
            Position = UDim2.new(0.5, 6, 0, 0),
            Size = UDim2.new(0.5, -6, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
        }, page)
        local leftLayout = create("UIListLayout", { Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder }, leftColumn)
        local rightLayout = create("UIListLayout", { Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder }, rightColumn)
        local function updateCanvas()
            local height = math.max(leftLayout.AbsoluteContentSize.Y, rightLayout.AbsoluteContentSize.Y)
            page.CanvasSize = UDim2.new(0, 0, 0, height + 10)
        end
        leftLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(updateCanvas)
        rightLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(updateCanvas)
        tab.LeftColumn = leftColumn
        tab.RightColumn = rightColumn
        tab._updateCanvas = updateCanvas

        function tab:CreateCard(cardConfig)
            local cardOpts = cardConfig or {}
            local card = {
                Name = cardOpts.Name or "Card",
                _rowCount = 0,
            }
            local column = string.lower(tostring(cardOpts.Column or "Left")) == "right" and rightColumn or leftColumn
            local frame = create("Frame", {
                Name = tostring(card.Name):gsub("%s+", "") .. "Card",
                BackgroundColor3 = COLORS.Surface,
                BackgroundTransparency = 0.16,
                BorderSizePixel = 0,
                Size = UDim2.new(1, 0, 0, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                ClipsDescendants = false,
                LayoutOrder = #tab._cards + 1,
            }, column)
            card.Frame = frame
            addCorner(frame, 9)
            addStroke(frame, 0.91, 1)
            create("UIGradient", {
                Color = ColorSequence.new(COLORS.Surface2, COLORS.Surface),
                Rotation = 90,
            }, frame)

            local header = create("Frame", {
                BackgroundTransparency = 1,
                Size = UDim2.new(1, 0, 0, 38),
            }, frame)
            local cardTitle = makeLabel(header, card.Name, UDim2.new(1, -58, 1, 0), UDim2.fromOffset(12, 0), FONT_MEDIUM, COLORS.White)
            cardTitle.TextSize = 12
            create("Frame", {
                Name = "HeaderDivider",
                BackgroundColor3 = COLORS.White,
                BackgroundTransparency = 0.93,
                BorderSizePixel = 0,
                Position = UDim2.fromOffset(0, 37),
                Size = UDim2.new(1, 0, 0, 1),
            }, frame)
            local body = create("Frame", {
                Name = "Body",
                BackgroundTransparency = 1,
                Position = UDim2.fromOffset(0, 38),
                Size = UDim2.new(1, 0, 0, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
            }, frame)
            addPadding(body, 12, 12, 2, 11)
            local bodyLayout = create("UIListLayout", {
                Padding = UDim.new(0, 7),
                SortOrder = Enum.SortOrder.LayoutOrder,
            }, body)

            if cardOpts.HasToggle then
                local switchHost = create("Frame", {
                    BackgroundTransparency = 1,
                    AnchorPoint = Vector2.new(1, 0.5),
                    Position = UDim2.new(1, -12, 0.5, 0),
                    Size = UDim2.fromOffset(36, 20),
                }, header)
                card.Toggle = createSwitch(switchHost, cardOpts.Default == true, cardOpts.Callback)
            end

            function card:_newRow(name, height)
                self._rowCount += 1
                local row = create("Frame", {
                    Name = name or "Control",
                    BackgroundTransparency = 1,
                    Size = UDim2.new(1, 0, 0, height or 32),
                    LayoutOrder = self._rowCount,
                }, body)
                return row
            end

            function card:CreateCheckbox(options)
                local opts = options or {}
                local row = self:_newRow("Checkbox", 30)
                local label = makeLabel(row, opts.Name or "Checkbox", UDim2.new(1, -35, 1, 0), UDim2.new(), FONT, COLORS.Text)
                label.TextSize = 11
                local box = create("Frame", {
                    AnchorPoint = Vector2.new(1, 0.5),
                    BackgroundColor3 = opts.Default == true and COLORS.White or COLORS.Surface3,
                    BackgroundTransparency = opts.Default == true and 0 or 0.05,
                    BorderSizePixel = 0,
                    Position = UDim2.new(1, 0, 0.5, 0),
                    Size = UDim2.fromOffset(15, 15),
                }, row)
                addCorner(box, 4)
                addStroke(box, 0.86, 1)
                local check = makeLabel(box, "✓", UDim2.fromScale(1, 1), UDim2.new(), FONT_BOLD, COLORS.Background)
                check.TextSize = 11
                check.TextXAlignment = Enum.TextXAlignment.Center
                check.Visible = opts.Default == true
                local hit = create("TextButton", { BackgroundTransparency = 1, Text = "", Size = UDim2.fromScale(1, 1) }, row)
                local state = opts.Default == true
                local control = {}
                function control:Set(value, silent)
                    state = value == true
                    check.Visible = state
                    tween(box, 0.14, { BackgroundColor3 = state and COLORS.White or COLORS.Surface3 })
                    if not silent then safeCallback(opts.Callback, state) end
                end
                function control:Get() return state end
                hit.MouseButton1Click:Connect(function() control:Set(not state, false) end)
                control.Frame = row
                return control
            end

            function card:CreateButton(options)
                local opts = options or {}
                local row = self:_newRow("Button", 34)
                local label = makeLabel(row, opts.Name or "Button", UDim2.new(1, -112, 1, 0), UDim2.new(), FONT, COLORS.Text)
                label.TextSize = 11
                local button = makeButton(row, opts.ButtonText or "Execute", UDim2.fromOffset(100, 27), UDim2.new(1, -100, 0.5, -13.5))
                button.MouseButton1Click:Connect(function() safeCallback(opts.Callback) end)
                return button
            end

            function card:CreateKeybind(options)
                local opts = options or {}
                local row = self:_newRow("Keybind", 34)
                local label = makeLabel(row, opts.Name or "Keybind", UDim2.new(1, -105, 1, 0), UDim2.new(), FONT, COLORS.Text)
                label.TextSize = 11
                local currentKey = opts.Default or Enum.KeyCode.Unknown
                local button = makeButton(row, currentKey == Enum.KeyCode.Unknown and "None" or currentKey.Name, UDim2.fromOffset(96, 27), UDim2.new(1, -96, 0.5, -13.5))
                local listening = false
                local control = {}
                local function setKey(key, silent)
                    currentKey = key
                    button.Text = key == Enum.KeyCode.Unknown and "None" or key.Name
                    if not silent then safeCallback(opts.Callback, key) end
                end
                button.MouseButton1Click:Connect(function()
                    listening = true
                    button.Text = "Press key..."
                    tween(button, 0.12, { BackgroundColor3 = COLORS.Surface2 })
                end)
                local connection = UserInputService.InputBegan:Connect(function(input, gameProcessed)
                    if input.UserInputType ~= Enum.UserInputType.Keyboard then return end
                    if listening then
                        if gameProcessed then return end
                        listening = false
                        if input.KeyCode == Enum.KeyCode.Escape then
                            setKey(Enum.KeyCode.Unknown, true)
                        else
                            setKey(input.KeyCode, true)
                        end
                        tween(button, 0.12, { BackgroundColor3 = COLORS.Surface3 })
                    elseif not gameProcessed and currentKey ~= Enum.KeyCode.Unknown and input.KeyCode == currentKey then
                        safeCallback(opts.Callback, currentKey)
                    end
                end)
                table.insert(window._connections, connection)
                function control:SetKey(key, silent)
                    if typeof(key) == "EnumItem" and key.EnumType == Enum.KeyCode then
                        setKey(key, silent)
                    end
                end
                function control:GetKey() return currentKey end
                control.Frame = row
                control.Button = button
                return control
            end

            function card:CreateSlider(options)
                local opts = options or {}
                local minimum = tonumber(opts.Min) or 0
                local maximum = tonumber(opts.Max) or 100
                if maximum <= minimum then maximum = minimum + 1 end
                local value = normalizeNumber(opts.Default or minimum, minimum, maximum)
                local row = self:_newRow("Slider", 47)
                local label = makeLabel(row, opts.Name or "Slider", UDim2.new(0.7, 0, 0, 19), UDim2.new(), FONT, COLORS.Text)
                label.TextSize = 11
                local valueLabel = makeLabel(row, formatNumber(value) .. (opts.Suffix or ""), UDim2.new(0.3, 0, 0, 19), UDim2.new(0.7, 0, 0, 0), FONT_MEDIUM, COLORS.White)
                valueLabel.TextSize = 10
                valueLabel.TextXAlignment = Enum.TextXAlignment.Right
                local track = create("Frame", {
                    BackgroundColor3 = COLORS.Surface3,
                    BorderSizePixel = 0,
                    Position = UDim2.fromOffset(0, 29),
                    Size = UDim2.new(1, 0, 0, 4),
                }, row)
                addCorner(track, 5)
                local ratio = (value - minimum) / (maximum - minimum)
                local fill = create("Frame", {
                    BackgroundColor3 = COLORS.White,
                    BorderSizePixel = 0,
                    Size = UDim2.new(ratio, 0, 1, 0),
                }, track)
                addCorner(fill, 5)
                local knob = create("Frame", {
                    AnchorPoint = Vector2.new(0.5, 0.5),
                    BackgroundColor3 = COLORS.White,
                    BorderSizePixel = 0,
                    Position = UDim2.new(ratio, 0, 0.5, 0),
                    Size = UDim2.fromOffset(12, 12),
                }, track)
                addCorner(knob, 12)
                addStroke(knob, 0.78, 1)
                local inputArea = create("TextButton", { BackgroundTransparency = 1, Text = "", Size = UDim2.new(1, 12, 0, 18), Position = UDim2.new(0, -6, 0.5, -9), ZIndex = 4 }, track)
                local dragging = false
                local control = {}
                local function renderValue(nextValue, silent)
                    value = normalizeNumber(nextValue, minimum, maximum)
                    local currentRatio = (value - minimum) / (maximum - minimum)
                    fill.Size = UDim2.new(currentRatio, 0, 1, 0)
                    knob.Position = UDim2.new(currentRatio, 0, 0.5, 0)
                    valueLabel.Text = formatNumber(value) .. (opts.Suffix or "")
                    if not silent then safeCallback(opts.Callback, value) end
                end
                local function updateFromX(x, silent)
                    local width = math.max(track.AbsoluteSize.X, 1)
                    local alpha = math.clamp((x - track.AbsolutePosition.X) / width, 0, 1)
                    local nextValue = minimum + (maximum - minimum) * alpha
                    renderValue(math.floor(nextValue + 0.5), silent)
                end
                inputArea.InputBegan:Connect(function(input)
                    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                        dragging = true
                        updateFromX(input.Position.X, false)
                    end
                end)
                local changedConnection = UserInputService.InputChanged:Connect(function(input)
                    if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
                        updateFromX(input.Position.X, false)
                    end
                end)
                local endedConnection = UserInputService.InputEnded:Connect(function(input)
                    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                        dragging = false
                    end
                end)
                table.insert(window._connections, changedConnection)
                table.insert(window._connections, endedConnection)
                function control:SetValue(nextValue, silent)
                    renderValue(nextValue, silent)
                end
                function control:GetValue() return value end
                control.Frame = row
                return control
            end

            function card:CreateDropdown(options)
                local opts = options or {}
                local items = opts.Options or {}
                local selected = opts.Default
                if selected == nil then selected = items[1] end
                local row = self:_newRow("Dropdown", 35)
                row.AutomaticSize = Enum.AutomaticSize.Y
                local top = create("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 30) }, row)
                local label = makeLabel(top, opts.Name or "Dropdown", UDim2.new(0.53, 0, 1, 0), UDim2.new(), FONT, COLORS.Text)
                label.TextSize = 11
                local button = makeButton(top, tostring(selected or "Select"), UDim2.new(0.47, 0, 0, 27), UDim2.new(0.53, 0, 0.5, -13.5))
                button.TextSize = 10
                local arrow = makeLabel(button, "⌄", UDim2.fromOffset(15, 25), UDim2.new(1, -19, 0.5, -12.5), FONT_BOLD, COLORS.Muted)
                arrow.TextSize = 13
                arrow.TextXAlignment = Enum.TextXAlignment.Center
                local optionsFrame = create("Frame", {
                    BackgroundColor3 = COLORS.Surface2,
                    BackgroundTransparency = 0.04,
                    BorderSizePixel = 0,
                    Position = UDim2.fromOffset(0, 32),
                    Size = UDim2.new(1, 0, 0, 0),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    Visible = false,
                }, row)
                addCorner(optionsFrame, 7)
                addStroke(optionsFrame, 0.9, 1)
                addPadding(optionsFrame, 5, 5, 5, 5)
                local optionLayout = create("UIListLayout", { Padding = UDim.new(0, 3), SortOrder = Enum.SortOrder.LayoutOrder }, optionsFrame)
                local open = false
                local control = {}
                local function choose(item)
                    selected = item
                    button.Text = tostring(item)
                    open = false
                    optionsFrame.Visible = false
                    arrow.Text = "⌄"
                    safeCallback(opts.Callback, item)
                end
                for index, item in ipairs(items) do
                    local option = makeButton(optionsFrame, tostring(item), UDim2.new(1, 0, 0, 26), UDim2.new())
                    option.LayoutOrder = index
                    option.BackgroundTransparency = 0.4
                    option.MouseButton1Click:Connect(function() choose(item) end)
                end
                button.MouseButton1Click:Connect(function()
                    open = not open
                    optionsFrame.Visible = open
                    arrow.Text = open and "⌃" or "⌄"
                end)
                function control:SetValue(item, silent)
                    local found = false
                    for _, option in ipairs(items) do
                        if option == item then found = true break end
                    end
                    if found then
                        selected = item
                        button.Text = tostring(item)
                        if not silent then safeCallback(opts.Callback, item) end
                    end
                end
                function control:GetValue() return selected end
                control.Frame = row
                return control
            end

            table.insert(tab._cards, card)
            tab._updateCanvas()
            return card
        end

        table.insert(window._tabs, tab)
        if not window._selectedTab then
            selectTab(tab)
        end
        return tab
    end

    m0dzn._activeWindow = window
    return window
end

function m0dzn:Notify(options)
    if self._activeWindow and self._activeWindow.Notify then
        self._activeWindow:Notify(options)
    else
        warn("[m0dzn UI V2] Create a window before calling m0dzn:Notify().")
    end
end

function m0dzn:Destroy()
    if self._activeWindow and self._activeWindow.Destroy then
        self._activeWindow:Destroy()
    end
end

--// FULL COMPONENT DEMO ---------------------------------------------------
print(string.format("[m0dzn V2 TEST] Loaded %s v%s", tostring(m0dzn.Name), tostring(m0dzn.Version)))

--// Helpers ---------------------------------------------------------------
local function log(message, ...)
    print("[m0dzn V2 TEST] " .. string.format(tostring(message), ...))
end

local function notify(title, content, duration)
    m0dzn:Notify({
        Title = title,
        Content = content,
        Duration = duration or 3,
    })
end

--// Create window ---------------------------------------------------------
local Window = m0dzn:CreateWindow({
    Title = "m0dzn",
    Subtitle = "V2 COMPONENT TEST",
    ToggleKey = Enum.KeyCode.RightShift,
    Watermark = true,
    BlurEffect = true,
})

-- Store controls so the API test button can read and update them.
local Controls = {}

--// MAIN CATEGORY ---------------------------------------------------------
Window:AddCategory("Main")

local GeneralTab = Window:CreateTab({
    Name = "General",
    Icon = "◆",
    Description = "Main component showcase",
})

local PlayerCard = GeneralTab:CreateCard({
    Name = "Master Toggle & Sliders",
    Column = "Left",
    HasToggle = true,
    Default = true,
    Callback = function(state)
        log("Card toggle changed: %s", tostring(state))
        notify("Card toggle", state and "Enabled" or "Disabled", 2)
    end,
})
Controls.MasterToggle = PlayerCard.Toggle

Controls.FieldOfView = PlayerCard:CreateSlider({
    Name = "Demo slider",
    Min = 0,
    Max = 100,
    Default = 65,
    Suffix = "%",
    Callback = function(value)
        log("Demo slider: %s", tostring(value))
    end,
})

Controls.Volume = PlayerCard:CreateSlider({
    Name = "Secondary slider",
    Min = 0,
    Max = 10,
    Default = 4,
    Suffix = " / 10",
    Callback = function(value)
        log("Secondary slider: %s", tostring(value))
    end,
})

local DisplayCard = GeneralTab:CreateCard({
    Name = "Display Options",
    Column = "Right",
    HasToggle = false,
})

Controls.ShowEffects = DisplayCard:CreateCheckbox({
    Name = "Enable visual effects",
    Default = true,
    Callback = function(state)
        log("Visual effects checkbox: %s", tostring(state))
    end,
})

Controls.ShowParticles = DisplayCard:CreateCheckbox({
    Name = "Show particles",
    Default = false,
    Callback = function(state)
        log("Particles checkbox: %s", tostring(state))
    end,
})

Controls.Quality = DisplayCard:CreateDropdown({
    Name = "Interface preset",
    Options = { "Performance", "Balanced", "Frosted Glass", "High Detail" },
    Default = "Balanced",
    Callback = function(option)
        log("Dropdown selected: %s", tostring(option))
    end,
})

--// COMPONENTS CATEGORY ---------------------------------------------------
Window:AddCategory("Components")

local ControlsTab = Window:CreateTab({
    Name = "Controls",
    Icon = "▦",
    Description = "Test every interactive control",
})

local InputCard = ControlsTab:CreateCard({
    Name = "Input Components",
    Column = "Left",
    HasToggle = false,
})

Controls.DemoKeybind = InputCard:CreateKeybind({
    Name = "Test keybind",
    Default = Enum.KeyCode.G,
    Callback = function(key)
        log("Keybind pressed: %s", key.Name)
        notify("Keybind detected", "You pressed " .. key.Name, 2)
    end,
})

Controls.InputCheckbox = InputCard:CreateCheckbox({
    Name = "Test checkbox",
    Default = false,
    Callback = function(state)
        log("Test checkbox: %s", tostring(state))
    end,
})

InputCard:CreateButton({
    Name = "Notification test",
    ButtonText = "Notify",
    Callback = function()
        notify("Notification test", "The notification component is working.", 4)
        log("Notification button clicked")
    end,
})

local DropdownCard = ControlsTab:CreateCard({
    Name = "Dropdown & Button",
    Column = "Right",
    HasToggle = true,
    Default = false,
    Callback = function(state)
        log("Dropdown card toggle: %s", tostring(state))
    end,
})

Controls.Mode = DropdownCard:CreateDropdown({
    Name = "Demo mode",
    Options = { "Default", "Compact", "Expanded", "Minimal" },
    Default = "Default",
    Callback = function(option)
        log("Demo mode selected: %s", tostring(option))
    end,
})

DropdownCard:CreateButton({
    Name = "Click interaction",
    ButtonText = "Test click",
    Callback = function()
        log("Button component clicked successfully")
        notify("Button test", "Button callback fired successfully.", 3)
    end,
})

--// SYSTEM CATEGORY -------------------------------------------------------
Window:AddCategory("System")

local SettingsTab = Window:CreateTab({
    Name = "Settings",
    Icon = "⚙",
    Description = "Window and library API tests",
})

local WindowCard = SettingsTab:CreateCard({
    Name = "Window Controls",
    Column = "Left",
    HasToggle = false,
})

WindowCard:CreateButton({
    Name = "Show notification",
    ButtonText = "Show",
    Callback = function()
        Window:Notify({
            Title = "m0dzn UI V2",
            Content = "Window:Notify() is working.",
            Duration = 3,
        })
    end,
})

WindowCard:CreateButton({
    Name = "Hide window",
    ButtonText = "Hide",
    Callback = function()
        Window:SetVisible(false)
        log("Window hidden. Press RightShift to show it again.")
    end,
})

WindowCard:CreateButton({
    Name = "Toggle window",
    ButtonText = "Toggle",
    Callback = function()
        Window:Toggle()
    end,
})

local ApiCard = SettingsTab:CreateCard({
    Name = "Control API Self-Test",
    Column = "Right",
    HasToggle = false,
})

ApiCard:CreateButton({
    Name = "Read all control values",
    ButtonText = "Read",
    Callback = function()
        log("--- CONTROL GETTERS ---")
        log("Master toggle: %s", tostring(Controls.MasterToggle:Get()))
        log("Field of view slider: %s", tostring(Controls.FieldOfView:GetValue()))
        log("Secondary slider: %s", tostring(Controls.Volume:GetValue()))
        log("Show effects checkbox: %s", tostring(Controls.ShowEffects:Get()))
        log("Show particles checkbox: %s", tostring(Controls.ShowParticles:Get()))
        log("Quality dropdown: %s", tostring(Controls.Quality:GetValue()))
        log("Keybind: %s", Controls.DemoKeybind:GetKey().Name)
        log("Mode dropdown: %s", tostring(Controls.Mode:GetValue()))
        notify("API test", "Control values printed to the Output window.", 3)
    end,
})

ApiCard:CreateButton({
    Name = "Set sample values",
    ButtonText = "Set values",
    Callback = function()
        -- The second argument suppresses callbacks while setting values.
        Controls.MasterToggle:Set(true, true)
        Controls.FieldOfView:SetValue(80, true)
        Controls.Volume:SetValue(7, true)
        Controls.ShowEffects:Set(true, true)
        Controls.ShowParticles:Set(true, true)
        Controls.Quality:SetValue("Frosted Glass", true)
        Controls.DemoKeybind:SetKey(Enum.KeyCode.H, true)
        Controls.Mode:SetValue("Expanded", true)

        log("Set/Get API test completed")
        notify("API test", "Sample values set. Press Read to inspect them.", 3)
    end,
})

ApiCard:CreateButton({
    Name = "Reset sample values",
    ButtonText = "Reset",
    Callback = function()
        Controls.MasterToggle:Set(true, true)
        Controls.FieldOfView:SetValue(65, true)
        Controls.Volume:SetValue(4, true)
        Controls.ShowEffects:Set(true, true)
        Controls.ShowParticles:Set(false, true)
        Controls.Quality:SetValue("Balanced", true)
        Controls.DemoKeybind:SetKey(Enum.KeyCode.G, true)
        Controls.Mode:SetValue("Default", true)
        log("Controls reset to their startup values")
        notify("Reset complete", "Demo controls have been reset.", 2)
    end,
})

ApiCard:CreateButton({
    Name = "Destroy this test window",
    ButtonText = "Unload",
    Callback = function()
        log("Destroying the test window")
        Window:Destroy()
    end,
})

--// OPTIONAL EXTRA TAB ----------------------------------------------------
local AboutTab = Window:CreateTab({
    Name = "About",
    Icon = "ⓘ",
    Description = "Library information",
})

local AboutCard = AboutTab:CreateCard({
    Name = "Library Information",
    Column = "Left",
    HasToggle = false,
})

AboutCard:CreateButton({
    Name = "Print library version",
    ButtonText = "Print",
    Callback = function()
        log("Library name: %s", tostring(m0dzn.Name))
        log("Library version: %s", tostring(m0dzn.Version))
        log("Window object: %s", tostring(Window))
        notify("Library info", tostring(m0dzn.Name) .. " v" .. tostring(m0dzn.Version), 3)
    end,
})

AboutCard:CreateCheckbox({
    Name = "I have tested the components",
    Default = false,
    Callback = function(checked)
        if checked then
            notify("Thanks for testing", "Check the Output window for callback logs.", 3)
        end
    end,
})

--// Finished --------------------------------------------------------------
notify("m0dzn UI V2", "Full component test loaded. Press RightShift to toggle.", 5)
log("All demo tabs and controls created.")
log("Press G to test the default keybind. Change it by clicking its key button.")
log("Use the Settings tab to test notifications, visibility, and Set/Get methods.")

-- Keep a handle for convenient inspection from the LocalScript environment.
_G.m0dznV2TestWindow = Window
_G.m0dznV2TestControls = Controls
