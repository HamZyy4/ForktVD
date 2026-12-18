--[[
    ForktUI  v3.0.0
    Roblox Luau UI library  |  Credit: ForktHubX (@sukitovone)

    Cara pakai (loader):
        local ForktUI = loadstring(game:HttpGet("https://raw.githubusercontent.com/USER/REPO/main/dist/ForktUI.lua"))()
        local Window  = ForktUI:CreateWindow({ Title = "FORKT HUB" })
        local Tab     = Window:AddTab("Main", "grid")
        local Section = Tab:AddSection({ Title = "Basic", Description = "Contoh komponen" })
        Section:AddToggle({ Name = "Toggle", Default = false, Callback = function(v) print(v) end })

    Opsi CreateWindow:
        Title, Width (700), Height (440), ToggleKey (RightShift, false = nonaktif),
        Blur (0), Accent (Color3), Theme ({Background=..., Card=..., ...}), OnClose (function)

    Icon tab: "grid", "eye", "image", "sliders", "gear" atau "rbxassetid://..."
]]

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Lighting = game:GetService("Lighting")
local CoreGui = game:GetService("CoreGui")

if not game:IsLoaded() then game.Loaded:Wait() end

local player = Players.LocalPlayer
while not player do
    Players:GetPropertyChangedSignal("LocalPlayer"):Wait()
    player = Players.LocalPlayer
end

-- Bersihkan instance lama kalau script dijalankan ulang
local env = (getgenv and getgenv()) or _G
if type(env.ForktUI) == "table" and type(env.ForktUI.Destroy) == "function" then
    pcall(function() env.ForktUI:Destroy() end)
end

local ForktUI = {Version = "3.0.0", Windows = {}}
ForktUI.__index = ForktUI

----------------------------------------------------------------------
-- Tema & animasi
----------------------------------------------------------------------
local THEME = {
    Background   = Color3.fromRGB(7, 7, 9),
    Card         = Color3.fromRGB(14, 14, 17),
    Control      = Color3.fromRGB(26, 25, 31),
    ControlHover = Color3.fromRGB(36, 35, 42),
    Border       = Color3.fromRGB(58, 57, 64),
    Divider      = Color3.fromRGB(38, 37, 43),
    Text         = Color3.fromRGB(228, 227, 234),
    Dim          = Color3.fromRGB(139, 136, 147),
    Muted        = Color3.fromRGB(96, 94, 104),
    Accent       = Color3.fromRGB(215, 214, 222),
    AccentText   = Color3.fromRGB(24, 23, 28),
    Selected     = Color3.fromRGB(34, 34, 38),
    SwitchOff    = Color3.fromRGB(43, 42, 51),
    Knob         = Color3.fromRGB(117, 115, 128),
    Track        = Color3.fromRGB(46, 45, 54),
    Danger       = Color3.fromRGB(214, 84, 84),
}

local FAST   = TweenInfo.new(0.14, Enum.EasingStyle.Quad,  Enum.EasingDirection.Out)
local EASE   = TweenInfo.new(0.24, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
local PAGE   = TweenInfo.new(0.24, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
local DROP   = TweenInfo.new(0.30, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
local WINDOW = TweenInfo.new(0.36, Enum.EasingStyle.Quint, Enum.EasingDirection.InOut)
local POP    = TweenInfo.new(0.34, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
local SLIDE  = TweenInfo.new(0.08, Enum.EasingStyle.Quad,  Enum.EasingDirection.Out)

local HEADER = 42

----------------------------------------------------------------------
-- Helper
----------------------------------------------------------------------
local function create(className, properties, parent)
    local object = Instance.new(className)
    for key, value in pairs(properties or {}) do object[key] = value end
    object.Parent = parent
    return object
end

local function corner(object, pixels)
    return create("UICorner", {CornerRadius = UDim.new(0, pixels)}, object)
end

local function stroke(object, color, thickness, transparency)
    return create("UIStroke", {
        Color = color, Thickness = thickness or 1, Transparency = transparency or 0,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
    }, object)
end

local function pad(object, left, right, top, bottom)
    return create("UIPadding", {
        PaddingLeft = UDim.new(0, left or 0), PaddingRight = UDim.new(0, right or 0),
        PaddingTop = UDim.new(0, top or 0), PaddingBottom = UDim.new(0, bottom or 0),
    }, object)
end

local function label(parent, value, size, color, bold)
    return create("TextLabel", {
        BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1),
        Font = bold and Enum.Font.GothamBold or Enum.Font.GothamMedium,
        Text = value or "", TextSize = size or 13, TextColor3 = color,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Center,
        TextTruncate = Enum.TextTruncate.AtEnd,
    }, parent)
end

-- Tween dengan pembatalan otomatis: tween lama dengan properti yang sama dibatalkan,
-- jadi klik cepat tidak menumpuk dan animasi tidak "berebut".
local running = setmetatable({}, {__mode = "k"})
local function tween(object, info, properties)
    local keys = {}
    for key in pairs(properties) do keys[#keys + 1] = key end
    table.sort(keys)
    local signature = table.concat(keys, ",")
    local bucket = running[object]
    if not bucket then bucket = {}; running[object] = bucket end
    if bucket[signature] then bucket[signature]:Cancel() end
    local animation = TweenService:Create(object, info or EASE, properties)
    bucket[signature] = animation
    animation:Play()
    return animation
end

local function fire(callback, ...)
    if type(callback) ~= "function" then return end
    local args = table.pack(...)
    task.spawn(function()
        local ok, err = pcall(callback, table.unpack(args, 1, args.n))
        if not ok then warn("[ForktUI] callback error: " .. tostring(err)) end
    end)
end

local function isPointer(input)
    return input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch
end

local function countDecimals(n)
    local decimals = tostring(n):match("%.(%d+)")
    return decimals and #decimals or 0
end

local function resolveParent()
    if typeof(gethui) == "function" then
        local ok, ui = pcall(gethui)
        if ok and typeof(ui) == "Instance" then return ui end
    end
    local ok = pcall(function()
        local probe = Instance.new("Folder")
        probe.Parent = CoreGui
        probe:Destroy()
    end)
    if ok then return CoreGui end
    return player:WaitForChild("PlayerGui")
end

-- Hapus sisa GUI lama (mis. dari versi sebelumnya)
for _, holder in ipairs({player:FindFirstChild("PlayerGui"), CoreGui}) do
    pcall(function()
        local old = holder and holder:FindFirstChild("ForktUI")
        if old then old:Destroy() end
    end)
end
pcall(function()
    local blur = Lighting:FindFirstChild("ForktUIBlur")
    if blur then blur:Destroy() end
end)

----------------------------------------------------------------------
-- Ikon vektor (tanpa emoji / font glyph)
----------------------------------------------------------------------
local function buildIcon(parent, kind, color)
    local holder = create("Frame", {Size = UDim2.fromOffset(18, 18), BackgroundTransparency = 1}, parent)
    local parts = {}

    local function solid(instance)
        instance.BackgroundColor3 = color
        instance.BorderSizePixel = 0
        parts[#parts + 1] = {instance, "BackgroundColor3"}
        return instance
    end
    local function outlined(instance, thickness)
        instance.BackgroundTransparency = 1
        local line = stroke(instance, color, thickness, 0)
        parts[#parts + 1] = {line, "Color"}
        return instance
    end
    local function box(x, y, w, h, radius)
        local frame = solid(create("Frame", {Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h)}, holder))
        if radius then corner(frame, radius) end
        return frame
    end

    kind = kind or ""
    if type(kind) == "string" and kind:sub(1, 5) == "rbxas" then
        local image = create("ImageLabel", {
            Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Image = kind, ImageColor3 = color,
        }, holder)
        parts[1] = {image, "ImageColor3"}
    elseif kind == "grid" then
        box(1, 1, 7, 7, 2); box(10, 1, 7, 7, 2); box(1, 10, 7, 7, 2); box(10, 10, 7, 7, 2)
    elseif kind == "eye" then
        local eye = create("Frame", {Position = UDim2.fromOffset(2, 5), Size = UDim2.fromOffset(14, 8)}, holder)
        corner(eye, 8); outlined(eye, 2)
        box(6, 6, 6, 6, 3)
    elseif kind == "image" then
        local frame = create("Frame", {Position = UDim2.fromOffset(2, 3), Size = UDim2.fromOffset(14, 12)}, holder)
        corner(frame, 3); outlined(frame, 2)
        box(10, 6, 3, 3, 2)
        local hill = box(4, 10, 7, 2, 1)
        hill.Rotation = -35
    elseif kind == "sliders" then
        local ys, xs = {4, 9, 14}, {10, 4, 8}
        for index = 1, 3 do
            box(1, ys[index], 16, 2, 1)
            box(xs[index], ys[index] - 2, 4, 6, 2)
        end
    elseif kind == "gear" then
        local ring = create("Frame", {Position = UDim2.fromOffset(4, 4), Size = UDim2.fromOffset(10, 10)}, holder)
        corner(ring, 5); outlined(ring, 2)
        for index = 0, 7 do
            local angle = math.rad(index * 45)
            local tooth = solid(create("Frame", {
                AnchorPoint = Vector2.new(.5, .5),
                Position = UDim2.fromOffset(9 + math.cos(angle) * 7.5, 9 + math.sin(angle) * 7.5),
                Size = UDim2.fromOffset(3, 3), Rotation = index * 45,
            }, holder))
            corner(tooth, 1)
        end
    else
        box(6, 6, 6, 6, 3)
    end

    local api = {Instance = holder}
    function api.SetColor(newColor, animate)
        for _, part in ipairs(parts) do
            if animate then
                tween(part[1], PAGE, {[part[2]] = newColor})
            else
                part[1][part[2]] = newColor
            end
        end
    end
    return api
end

local function buildLogo(parent, color)
    local logo = create("Frame", {Size = UDim2.fromOffset(22, 22), BackgroundTransparency = 1}, parent)
    local function bar(x, y, w, h)
        create("Frame", {
            Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h),
            BackgroundColor3 = color, BorderSizePixel = 0,
        }, logo)
    end
    bar(0, 0, 7, 2); bar(0, 0, 2, 7); bar(15, 0, 7, 2); bar(20, 0, 2, 7)
    bar(0, 20, 7, 2); bar(0, 15, 2, 7); bar(15, 20, 7, 2); bar(20, 15, 2, 7)
    local letter = label(logo, "F", 11, color, true)
    letter.TextXAlignment = Enum.TextXAlignment.Center
    return logo
end

local function buildChevron(parent, color)
    local holder = create("Frame", {
        AnchorPoint = Vector2.new(.5, .5), Size = UDim2.fromOffset(16, 16), BackgroundTransparency = 1,
    }, parent)
    local function arm(anchorX, rotation)
        local frame = create("Frame", {
            AnchorPoint = Vector2.new(anchorX, .5), Position = UDim2.fromOffset(8, 9),
            Size = UDim2.fromOffset(7, 2), Rotation = rotation,
            BackgroundColor3 = color, BorderSizePixel = 0,
        }, holder)
        corner(frame, 1)
        return frame
    end
    local left, right = arm(1, 38), arm(0, -38)
    return {
        Instance = holder,
        SetColor = function(newColor)
            tween(left, FAST, {BackgroundColor3 = newColor})
            tween(right, FAST, {BackgroundColor3 = newColor})
        end,
    }
end

local function buildSwitch(parent, initial, T)
    local track = create("Frame", {
        AnchorPoint = Vector2.new(1, .5), Position = UDim2.new(1, 0, .5, 0), Size = UDim2.fromOffset(38, 20),
        BackgroundColor3 = initial and T.Accent or T.SwitchOff, BorderSizePixel = 0,
    }, parent)
    corner(track, 10)
    local knob = create("Frame", {
        AnchorPoint = Vector2.new(0, .5),
        Position = initial and UDim2.new(0, 21, .5, 0) or UDim2.new(0, 3, .5, 0),
        Size = UDim2.fromOffset(14, 14), BorderSizePixel = 0,
        BackgroundColor3 = initial and T.AccentText or T.Knob,
    }, track)
    corner(knob, 7)
    local state = initial == true
    local api = {Instance = track}
    function api.Set(value)
        state = value == true
        tween(track, EASE, {BackgroundColor3 = state and T.Accent or T.SwitchOff})
        tween(knob, EASE, {
            Position = state and UDim2.new(0, 21, .5, 0) or UDim2.new(0, 3, .5, 0),
            BackgroundColor3 = state and T.AccentText or T.Knob,
        })
    end
    function api.Get() return state end
    return api
end

----------------------------------------------------------------------
-- Window
----------------------------------------------------------------------
function ForktUI:CreateWindow(options)
    if self ~= ForktUI and type(self) == "table" and options == nil then options = self end
    options = options or {}

    local T = {}
    for key, value in pairs(THEME) do T[key] = value end
    for key, value in pairs(options.Theme or {}) do T[key] = value end
    if options.Accent then T.Accent = options.Accent end

    local parent = resolveParent()
    local gui = create("ScreenGui", {
        Name = "ForktUI", IgnoreGuiInset = true, ResetOnSpawn = false,
        ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = options.DisplayOrder or 100,
    })
    if syn and syn.protect_gui then pcall(syn.protect_gui, gui) end
    gui.Parent = parent

    local window = {
        Gui = gui, Tabs = {}, ActiveTab = nil,
        Minimized = false, Visible = true, Destroyed = false,
    }
    table.insert(ForktUI.Windows, window)

    -- Koneksi dikelola terpusat supaya tidak bocor saat Destroy
    local connections = {}
    local function connect(signal, handler)
        local connection = signal:Connect(handler)
        connections[#connections + 1] = connection
        return connection
    end

    local function viewport()
        local size = gui.AbsoluteSize
        if size.X < 2 or size.Y < 2 then
            local camera = workspace.CurrentCamera
            return camera and camera.ViewportSize or Vector2.new(1280, 720)
        end
        return size
    end

    ------------------------------------------------------------------
    -- Metrik responsif
    ------------------------------------------------------------------
    local W, H, compact, twoCol, sidebarW
    local pos = Vector2.new(0, 0)
    local firstLayout = true

    local function measure()
        local vp = viewport()
        local maxW = math.max(280, options.Width or 700)
        local maxH = math.max(190, options.Height or 440)
        W = math.clamp(math.floor(vp.X * 0.94), 280, maxW)
        H = math.clamp(math.floor(vp.Y * 0.86), 190, maxH)
        compact = W < 560
        sidebarW = compact and 54 or 150
        twoCol = (W - sidebarW) >= 480
    end

    local function currentWidth()
        return window.Minimized and math.min(W, 230) or W
    end

    local function clampPos()
        local vp = viewport()
        pos = Vector2.new(
            math.clamp(pos.X, 60 - currentWidth(), vp.X - 60),
            math.clamp(pos.Y, 0, math.max(0, vp.Y - HEADER - 8))
        )
    end

    ------------------------------------------------------------------
    -- Struktur utama
    ------------------------------------------------------------------
    measure()

    local root = create("Frame", {
        BackgroundTransparency = 1, Size = UDim2.fromOffset(W, H),
    }, gui)
    local fx = create("Frame", {
        AnchorPoint = Vector2.new(.5, .5), Position = UDim2.fromScale(.5, .5),
        Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1,
    }, root)
    local fxScale = create("UIScale", {Scale = .9}, fx)

    local shadow = create("Frame", {
        Position = UDim2.new(0, -14, 0, -8), Size = UDim2.new(1, 28, 1, 28),
        BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 1,
        BorderSizePixel = 0, ZIndex = 0,
    }, fx)
    corner(shadow, 24)

    local shell = create("Frame", {
        Size = UDim2.fromScale(1, 1), BackgroundColor3 = T.Background, BorderSizePixel = 0,
        ClipsDescendants = true, Active = true, ZIndex = 1,
    }, fx)
    corner(shell, 14)
    local shellStroke = stroke(shell, Color3.fromRGB(150, 150, 156), 1.5, 0)
    create("UIGradient", {
        Rotation = 90,
        Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, Color3.fromRGB(205, 205, 209)),
            ColorSequenceKeypoint.new(.25, Color3.fromRGB(110, 110, 116)),
            ColorSequenceKeypoint.new(.7, Color3.fromRGB(62, 62, 66)),
            ColorSequenceKeypoint.new(1, Color3.fromRGB(104, 104, 109)),
        }),
        Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, .05),
            NumberSequenceKeypoint.new(.5, .4),
            NumberSequenceKeypoint.new(1, .2),
        }),
    }, shellStroke)

    -- Header
    local header = create("TextButton", {
        Size = UDim2.new(1, 0, 0, HEADER), BackgroundColor3 = Color3.fromRGB(60, 60, 63),
        BorderSizePixel = 0, Text = "", AutoButtonColor = false,
    }, shell)
    corner(header, 14)
    create("UIGradient", {
        Rotation = 90,
        Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, Color3.fromRGB(70, 70, 73)),
            ColorSequenceKeypoint.new(1, Color3.fromRGB(14, 14, 16)),
        }),
    }, header)

    local logo = buildLogo(header, Color3.fromRGB(240, 240, 244))
    logo.AnchorPoint = Vector2.new(0, .5); logo.Position = UDim2.new(0, 14, .5, 0)
    local title = label(header, options.Title or "ForktUI", 14, Color3.fromRGB(248, 248, 250), true)
    title.Position = UDim2.new(0, 46, 0, 0); title.Size = UDim2.new(1, -130, 1, 0)

    create("Frame", {
        AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 1),
        BackgroundColor3 = T.Divider, BorderSizePixel = 0,
    }, header)

    local function headerButton(xOffset)
        local button = create("TextButton", {
            AnchorPoint = Vector2.new(1, .5), Position = UDim2.new(1, xOffset, .5, 0),
            Size = UDim2.fromOffset(30, 28), BackgroundColor3 = T.ControlHover,
            BackgroundTransparency = 1, Text = "", AutoButtonColor = false,
        }, header)
        corner(button, 7)
        connect(button.MouseEnter, function() tween(button, FAST, {BackgroundTransparency = .25}) end)
        connect(button.MouseLeave, function() tween(button, FAST, {BackgroundTransparency = 1}) end)
        return button
    end

    local minButton = headerButton(-44)
    local minDash = create("Frame", {
        AnchorPoint = Vector2.new(.5, .5), Position = UDim2.fromScale(.5, .5), Size = UDim2.fromOffset(11, 2),
        BackgroundColor3 = T.Text, BorderSizePixel = 0,
    }, minButton)
    corner(minDash, 1)
    local minBox = create("Frame", {
        AnchorPoint = Vector2.new(.5, .5), Position = UDim2.fromScale(.5, .5), Size = UDim2.fromOffset(9, 9),
        BackgroundTransparency = 1, Visible = false,
    }, minButton)
    corner(minBox, 2); stroke(minBox, T.Text, 1.6, 0)

    local closeButton = headerButton(-10)
    for _, rotation in ipairs({45, -45}) do
        local bar = create("Frame", {
            AnchorPoint = Vector2.new(.5, .5), Position = UDim2.fromScale(.5, .5), Size = UDim2.fromOffset(13, 2),
            Rotation = rotation, BackgroundColor3 = T.Text, BorderSizePixel = 0,
        }, closeButton)
        corner(bar, 1)
    end
    connect(closeButton.MouseEnter, function() tween(closeButton, FAST, {BackgroundColor3 = T.Danger}) end)
    connect(closeButton.MouseLeave, function() tween(closeButton, FAST, {BackgroundColor3 = T.ControlHover}) end)

    -- Body (ukuran tetap supaya layout tidak ikut berubah saat minimize)
    local body = create("Frame", {
        Position = UDim2.fromOffset(0, HEADER), Size = UDim2.fromOffset(W, H - HEADER),
        BackgroundTransparency = 1, ClipsDescendants = true,
    }, shell)

    local sidebar = create("ScrollingFrame", {
        Size = UDim2.new(0, sidebarW, 1, 0), BackgroundTransparency = 1, BorderSizePixel = 0,
        ScrollBarThickness = 0, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(),
        ScrollingDirection = Enum.ScrollingDirection.Y,
    }, body)
    pad(sidebar, 8, 8, 10, 10)
    create("UIListLayout", {Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder}, sidebar)

    local separator = create("Frame", {
        Position = UDim2.new(0, sidebarW, 0, 0), Size = UDim2.new(0, 1, 1, 0),
        BackgroundColor3 = T.Divider, BorderSizePixel = 0,
    }, body)
    local pageArea = create("Frame", {
        Position = UDim2.new(0, sidebarW + 1, 0, 0), Size = UDim2.new(1, -(sidebarW + 1), 1, 0),
        BackgroundTransparency = 1, ClipsDescendants = true,
    }, body)

    -- Toast
    local toasts = create("Frame", {
        AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -12, 1, -12),
        Size = UDim2.new(0, 250, 1, -24), BackgroundTransparency = 1, ZIndex = 50,
    }, gui)
    create("UIListLayout", {
        Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder,
        VerticalAlignment = Enum.VerticalAlignment.Bottom,
        HorizontalAlignment = Enum.HorizontalAlignment.Right,
    }, toasts)

    ------------------------------------------------------------------
    -- Layout
    ------------------------------------------------------------------
    local function layoutTab(tab)
        local icon = tab.Icon.Instance
        if compact then
            icon.AnchorPoint = Vector2.new(.5, .5); icon.Position = UDim2.new(.5, 0, .5, 0)
            tab.Caption.Visible = false
        else
            icon.AnchorPoint = Vector2.new(0, .5); icon.Position = UDim2.new(0, 13, .5, 0)
            tab.Caption.Visible = true
        end
        tab.Right.Visible = twoCol
        tab.Left.Size = twoCol and UDim2.new(.5, -6, 0, 0) or UDim2.new(1, 0, 0, 0)
        for _, entry in ipairs(tab.SectionList) do
            entry.Frame.Parent = (twoCol and entry.Preferred == "Right") and tab.Right or tab.Left
        end
    end

    local function applyLayout()
        measure()
        if firstLayout then
            local vp = viewport()
            pos = Vector2.new(math.floor((vp.X - W) / 2), math.floor((vp.Y - H) / 2))
            firstLayout = false
        end
        clampPos()
        root.Position = UDim2.fromOffset(pos.X, pos.Y)
        root.Size = window.Minimized and UDim2.fromOffset(math.min(W, 230), HEADER) or UDim2.fromOffset(W, H)
        body.Size = UDim2.fromOffset(W, H - HEADER)
        sidebar.Size = UDim2.new(0, sidebarW, 1, 0)
        separator.Position = UDim2.new(0, sidebarW, 0, 0)
        pageArea.Position = UDim2.new(0, sidebarW + 1, 0, 0)
        pageArea.Size = UDim2.new(1, -(sidebarW + 1), 1, 0)
        toasts.Size = UDim2.new(0, compact and 210 or 250, 1, -24)
        for _, tab in ipairs(window.Tabs) do layoutTab(tab) end
    end

    ------------------------------------------------------------------
    -- Drag terpusat (satu koneksi untuk semua: window & slider)
    ------------------------------------------------------------------
    local activeDrag
    local function beginDrag(input, move, stop)
        if activeDrag and activeDrag.stop then activeDrag.stop() end
        activeDrag = {kind = input.UserInputType, move = move, stop = stop}
    end
    connect(UserInputService.InputChanged, function(input)
        if not activeDrag then return end
        local wanted = activeDrag.kind == Enum.UserInputType.Touch and Enum.UserInputType.Touch or Enum.UserInputType.MouseMovement
        if input.UserInputType == wanted then activeDrag.move(input) end
    end)
    connect(UserInputService.InputEnded, function(input)
        if activeDrag and input.UserInputType == activeDrag.kind then
            local finished = activeDrag
            activeDrag = nil
            if finished.stop then finished.stop() end
        end
    end)

    connect(header.InputBegan, function(input)
        if not isPointer(input) then return end
        local startPointer, startPos, moved = input.Position, pos, false
        beginDrag(input, function(current)
            local delta = current.Position - startPointer
            if delta.Magnitude > 6 then moved = true end
            if moved then
                pos = startPos + Vector2.new(delta.X, delta.Y)
                clampPos()
                root.Position = UDim2.fromOffset(pos.X, pos.Y)
            end
        end, function()
            if not moved and window.Minimized then window:SetMinimized(false) end
        end)
    end)

    ------------------------------------------------------------------
    -- Blur, visibilitas, minimize, destroy
    ------------------------------------------------------------------
    local blur
    local blurSize = options.Blur or 0
    local function updateBlur()
        if blurSize <= 0 then
            if blur then tween(blur, EASE, {Size = 0}) end
            return
        end
        if not blur then blur = create("BlurEffect", {Name = "ForktUIBlur", Size = 0}, Lighting) end
        tween(blur, EASE, {Size = window.Visible and blurSize or 0})
    end

    function window:SetBlur(size)
        blurSize = size or 0
        updateBlur()
    end

    function window:SetTitle(text)
        title.Text = text or ""
    end

    function window:SetVisible(state)
        state = state == true
        if self.Destroyed or self.Visible == state then return end
        self.Visible = state
        if state then
            root.Visible = true
            fxScale.Scale = .94
            tween(fxScale, POP, {Scale = 1})
            tween(shadow, EASE, {BackgroundTransparency = .55})
        else
            tween(fxScale, EASE, {Scale = .94})
            tween(shadow, EASE, {BackgroundTransparency = 1})
            task.delay(EASE.Time, function()
                if not self.Visible and not self.Destroyed then root.Visible = false end
            end)
        end
        updateBlur()
    end

    function window:Toggle()
        self:SetVisible(not self.Visible)
    end

    function window:SetMinimized(state)
        state = state == true
        if self.Destroyed or self.Minimized == state then return end
        self.Minimized = state
        minDash.Visible = not state
        minBox.Visible = state
        if state then
            tween(root, WINDOW, {Size = UDim2.fromOffset(math.min(W, 230), HEADER)})
            task.delay(WINDOW.Time, function()
                if self.Minimized and not self.Destroyed then body.Visible = false end
            end)
        else
            body.Visible = true
            clampPos()
            tween(root, WINDOW, {Size = UDim2.fromOffset(W, H), Position = UDim2.fromOffset(pos.X, pos.Y)})
        end
    end

    function window:Destroy(instant)
        if self.Destroyed then return end
        self.Destroyed = true
        for _, connection in ipairs(connections) do connection:Disconnect() end
        for index, item in ipairs(ForktUI.Windows) do
            if item == self then table.remove(ForktUI.Windows, index) break end
        end
        local function finish()
            if gui then gui:Destroy() end
            if blur then blur:Destroy() end
        end
        if options.OnClose then fire(options.OnClose) end
        if instant then
            finish()
        else
            tween(fxScale, EASE, {Scale = .9})
            tween(shadow, EASE, {BackgroundTransparency = 1})
            if blur then tween(blur, EASE, {Size = 0}) end
            task.delay(EASE.Time, finish)
        end
    end

    connect(minButton.Activated, function() window:SetMinimized(not window.Minimized) end)
    connect(closeButton.Activated, function() window:Destroy() end)

    local toggleKey = options.ToggleKey
    if toggleKey == nil then toggleKey = Enum.KeyCode.RightShift end
    if toggleKey then
        connect(UserInputService.InputBegan, function(input, processed)
            if not processed and input.KeyCode == toggleKey then window:Toggle() end
        end)
    end

    connect(gui:GetPropertyChangedSignal("AbsoluteSize"), applyLayout)

    ------------------------------------------------------------------
    -- Notifikasi
    ------------------------------------------------------------------
    local toastCount = 0
    function window:Notify(config)
        if self.Destroyed then return end
        config = config or {}
        toastCount = toastCount + 1
        local duration = config.Duration or 3.5
        local slot = create("Frame", {
            Size = UDim2.new(1, 0, 0, 58), BackgroundTransparency = 1, LayoutOrder = toastCount,
        }, toasts)
        local card = create("Frame", {
            Position = UDim2.new(1, 290, 0, 0), Size = UDim2.fromScale(1, 1),
            BackgroundColor3 = T.Card, BorderSizePixel = 0, ClipsDescendants = true,
        }, slot)
        corner(card, 10); stroke(card, T.Border, 1, .2)
        local head = label(card, config.Title or "ForktUI", 13, T.Text, true)
        head.Position = UDim2.fromOffset(14, 8); head.Size = UDim2.new(1, -28, 0, 18)
        local text = label(card, config.Content or "", 12, T.Dim, false)
        text.Position = UDim2.fromOffset(14, 28); text.Size = UDim2.new(1, -28, 0, 18)
        local bar = create("Frame", {
            Position = UDim2.new(0, 0, 1, -2), Size = UDim2.new(1, 0, 0, 2),
            BackgroundColor3 = T.Accent, BorderSizePixel = 0,
        }, card)
        tween(card, POP, {Position = UDim2.new(0, 0, 0, 0)})
        tween(bar, TweenInfo.new(duration, Enum.EasingStyle.Linear), {Size = UDim2.new(0, 0, 0, 2)})
        task.delay(duration, function()
            if window.Destroyed then return end
            tween(card, EASE, {Position = UDim2.new(1, 290, 0, 0)})
            task.delay(EASE.Time, function() slot:Destroy() end)
        end)
    end

    ------------------------------------------------------------------
    -- Tab
    ------------------------------------------------------------------
    function window:SelectTab(selected)
        if self.ActiveTab == selected then return end
        local previous = self.ActiveTab
        self.ActiveTab = selected
        for _, item in ipairs(self.Tabs) do
            local active = item == selected
            tween(item.Button, PAGE, {BackgroundTransparency = active and 0 or 1})
            tween(item.Rail, PAGE, {BackgroundTransparency = active and 0 or 1})
            tween(item.Caption, PAGE, {TextColor3 = active and T.Text or T.Dim})
            item.Icon.SetColor(active and T.Text or T.Muted, true)
        end
        if previous then
            tween(previous.Page, FAST, {GroupTransparency = 1, Position = UDim2.fromOffset(0, -6)})
            task.delay(FAST.Time, function()
                if self.ActiveTab ~= previous and not self.Destroyed then previous.Page.Visible = false end
            end)
        end
        selected.Page.Visible = true
        selected.Page.Position = UDim2.fromOffset(0, 10)
        selected.Page.GroupTransparency = 1
        tween(selected.Page, PAGE, {GroupTransparency = 0, Position = UDim2.fromOffset(0, 0)})
    end

    function window:AddTab(name, icon)
        local button = create("TextButton", {
            Size = UDim2.new(1, 0, 0, 38), BackgroundColor3 = T.Selected, BackgroundTransparency = 1,
            BorderSizePixel = 0, Text = "", AutoButtonColor = false, LayoutOrder = #self.Tabs + 1,
        }, sidebar)
        corner(button, 8)
        local rail = create("Frame", {
            AnchorPoint = Vector2.new(0, .5), Position = UDim2.new(0, 0, .5, 0), Size = UDim2.fromOffset(3, 16),
            BackgroundColor3 = T.Accent, BackgroundTransparency = 1, BorderSizePixel = 0,
        }, button)
        corner(rail, 2)
        local iconApi = buildIcon(button, icon, T.Muted)
        local caption = label(button, name, 13, T.Dim, true)
        caption.Position = UDim2.new(0, 40, 0, 0); caption.Size = UDim2.new(1, -46, 1, 0)

        local page = create("CanvasGroup", {
            Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false, GroupTransparency = 1,
        }, pageArea)
        local scroll = create("ScrollingFrame", {
            Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0,
            ScrollBarThickness = 3, ScrollBarImageColor3 = T.Muted, ScrollBarImageTransparency = .2,
            AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(),
            ScrollingDirection = Enum.ScrollingDirection.Y,
            ElasticBehavior = Enum.ElasticBehavior.WhenScrollable,
        }, page)
        pad(scroll, 12, 12, 12, 12)
        local columns = create("Frame", {
            Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1,
        }, scroll)
        create("UIListLayout", {
            FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 12),
            SortOrder = Enum.SortOrder.LayoutOrder, VerticalAlignment = Enum.VerticalAlignment.Top,
        }, columns)
        local function makeColumn(order)
            local column = create("Frame", {
                Size = UDim2.new(.5, -6, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
                BackgroundTransparency = 1, LayoutOrder = order,
            }, columns)
            create("UIListLayout", {Padding = UDim.new(0, 12), SortOrder = Enum.SortOrder.LayoutOrder}, column)
            return column
        end
        local left, right = makeColumn(1), makeColumn(2)

        local tab = {
            Name = name, Button = button, Rail = rail, Icon = iconApi, Caption = caption,
            Page = page, Scroll = scroll, Left = left, Right = right,
            SectionList = {}, SectionCount = 0, Window = window,
        }
        table.insert(self.Tabs, tab)

        connect(button.MouseEnter, function()
            if window.ActiveTab ~= tab then tween(button, FAST, {BackgroundTransparency = .7}) end
        end)
        connect(button.MouseLeave, function()
            if window.ActiveTab ~= tab then tween(button, FAST, {BackgroundTransparency = 1}) end
        end)
        connect(button.Activated, function() window:SelectTab(tab) end)

        ----------------------------------------------------------------
        -- Section
        ----------------------------------------------------------------
        function tab:AddSection(config)
            config = config or {}
            self.SectionCount = self.SectionCount + 1
            local order = self.SectionCount
            local preferred = config.Column
            if preferred ~= "Left" and preferred ~= "Right" then
                preferred = (order % 2 == 1) and "Left" or "Right"
            end

            local section = create("Frame", {
                Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
                BackgroundColor3 = T.Card, BorderSizePixel = 0, ClipsDescendants = true, LayoutOrder = order,
            })
            corner(section, 10); stroke(section, T.Border, 1, .35)
            create("UIListLayout", {SortOrder = Enum.SortOrder.LayoutOrder}, section)
            section.Parent = (twoCol and preferred == "Right") and self.Right or self.Left
            table.insert(self.SectionList, {Frame = section, Preferred = preferred})

            local hasDescription = config.Description ~= nil and config.Description ~= ""
            local headerHeight = hasDescription and 46 or 34
            local sectionHeader = create("TextButton", {
                Size = UDim2.new(1, 0, 0, headerHeight), BackgroundTransparency = 1, Text = "",
                AutoButtonColor = false, LayoutOrder = 1,
            }, section)
            local sectionTitle = label(sectionHeader, config.Title or "Section", 14, T.Text, true)
            sectionTitle.Position = UDim2.fromOffset(14, hasDescription and 6 or 0)
            sectionTitle.Size = UDim2.new(1, -44, 0, hasDescription and 18 or headerHeight)
            if hasDescription then
                local description = label(sectionHeader, config.Description, 11, T.Dim, false)
                description.Position = UDim2.fromOffset(14, 24); description.Size = UDim2.new(1, -44, 0, 14)
            end
            local chevron = buildChevron(sectionHeader, T.Dim)
            chevron.Instance.Position = UDim2.new(1, -20, .5, 0)

            local itemsClip = create("Frame", {
                Size = UDim2.new(1, 0, 0, 0), BackgroundTransparency = 1, ClipsDescendants = true, LayoutOrder = 2,
            }, section)
            create("Frame", {
                Size = UDim2.new(1, 0, 0, 1), BackgroundColor3 = T.Divider, BorderSizePixel = 0,
            }, itemsClip)
            local items = create("Frame", {
                Position = UDim2.fromOffset(0, 1), Size = UDim2.new(1, 0, 0, 0),
                AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1,
            }, itemsClip)
            pad(items, 12, 12, 6, 8)
            create("UIListLayout", {Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder}, items)

            local expanded = config.Enabled ~= false
            local function itemsHeight() return items.AbsoluteSize.Y + 1 end

            local function setExpanded(state, instant, silent)
                expanded = state == true
                local target = expanded and itemsHeight() or 0
                tween(chevron.Instance, DROP, {Rotation = expanded and 180 or 0})
                if instant then
                    itemsClip.Size = UDim2.new(1, 0, 0, target)
                    chevron.Instance.Rotation = expanded and 180 or 0
                else
                    tween(itemsClip, DROP, {Size = UDim2.new(1, 0, 0, target)})
                end
                if not silent then fire(config.Callback, expanded) end
            end

            connect(items:GetPropertyChangedSignal("AbsoluteSize"), function()
                if expanded then itemsClip.Size = UDim2.new(1, 0, 0, itemsHeight()) end
            end)
            connect(sectionHeader.MouseEnter, function() sectionTitle.TextColor3 = T.Accent end)
            connect(sectionHeader.MouseLeave, function() sectionTitle.TextColor3 = T.Text end)
            connect(sectionHeader.Activated, function() setExpanded(not expanded) end)
            chevron.Instance.Rotation = expanded and 180 or 0

            local elementOrder = 0
            local function newRow(height)
                elementOrder = elementOrder + 1
                return create("Frame", {
                    Size = UDim2.new(1, 0, 0, height), BackgroundTransparency = 1, LayoutOrder = elementOrder,
                }, items)
            end

            -- Slider di dalam ScrollingFrame: matikan scroll saat drag agar tidak ikut tergeser (mobile)
            local function lockScroll(locked)
                scroll.ScrollingEnabled = not locked
            end

            local sectionObject = {
                Instance = section, Items = items,
                SetExpanded = function(_, state) setExpanded(state) end,
                IsExpanded = function() return expanded end,
            }

            -- Label ----------------------------------------------------
            function sectionObject:AddLabel(data)
                if type(data) == "string" then data = {Text = data} end
                data = data or {}
                elementOrder = elementOrder + 1
                local text = create("TextLabel", {
                    Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1,
                    Font = Enum.Font.GothamMedium, Text = data.Text or data.Name or "Label", TextSize = 12,
                    TextColor3 = T.Dim, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left,
                    LayoutOrder = elementOrder,
                }, items)
                pad(text, 2, 2, 5, 5)
                return {Instance = text, SetText = function(_, value) text.Text = tostring(value) end}
            end

            -- Toggle ---------------------------------------------------
            function sectionObject:AddToggle(data)
                data = data or {}
                local row = newRow(36)
                local hit = create("TextButton", {
                    Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", AutoButtonColor = false,
                }, row)
                local caption = label(row, data.Name or "Toggle", 13, T.Text, false)
                caption.Position = UDim2.fromOffset(2, 0); caption.Size = UDim2.new(1, -56, 1, 0)
                local switch = buildSwitch(row, data.Default == true, T)
                local value = data.Default == true
                local function set(newValue, silent)
                    newValue = newValue == true
                    if newValue == value then return end
                    value = newValue
                    switch.Set(value)
                    if not silent then fire(data.Callback, value) end
                end
                connect(hit.Activated, function() set(not value) end)
                return {Instance = row, Set = set, Get = function() return value end}
            end

            -- Button ---------------------------------------------------
            function sectionObject:AddButton(data)
                data = data or {}
                local row = newRow(40)
                local button = create("TextButton", {
                    AnchorPoint = Vector2.new(0, .5), Position = UDim2.new(0, 0, .5, 0), Size = UDim2.new(1, 0, 0, 30),
                    BackgroundColor3 = T.Control, BorderSizePixel = 0, Text = data.Name or "Button",
                    Font = Enum.Font.GothamBold, TextSize = 13, TextColor3 = T.Text, AutoButtonColor = false,
                }, row)
                corner(button, 7); stroke(button, T.Border, 1, .3)
                local press = create("UIScale", {Scale = 1}, button)
                connect(button.MouseEnter, function() tween(button, FAST, {BackgroundColor3 = T.ControlHover}) end)
                connect(button.MouseLeave, function()
                    tween(button, FAST, {BackgroundColor3 = T.Control})
                    tween(press, FAST, {Scale = 1})
                end)
                connect(button.MouseButton1Down, function() tween(press, FAST, {Scale = .97}) end)
                connect(button.MouseButton1Up, function() tween(press, FAST, {Scale = 1}) end)
                connect(button.Activated, function() fire(data.Callback) end)
                return {Instance = button, SetText = function(_, value) button.Text = tostring(value) end}
            end

            -- Slider ---------------------------------------------------
            function sectionObject:AddSlider(data)
                data = data or {}
                local minimum, maximum = data.Min or 0, data.Max or 100
                local increment = data.Increment or 1
                local decimals = countDecimals(increment)
                local suffix = data.Suffix or ""
                local function snap(raw)
                    raw = math.clamp(raw, minimum, maximum)
                    raw = minimum + math.floor((raw - minimum) / increment + .5) * increment
                    raw = math.clamp(raw, minimum, maximum)
                    return tonumber(string.format("%." .. decimals .. "f", raw))
                end
                local current = snap(data.Default or minimum)

                local row = newRow(50)
                local caption = label(row, data.Name or "Slider", 13, T.Text, false)
                caption.Position = UDim2.fromOffset(2, 2); caption.Size = UDim2.new(1, -74, 0, 22)
                local valueText = label(row, "", 12, T.Dim, false)
                valueText.Position = UDim2.new(1, -72, 0, 2); valueText.Size = UDim2.fromOffset(70, 22)
                valueText.TextXAlignment = Enum.TextXAlignment.Right
                local track = create("Frame", {
                    Position = UDim2.fromOffset(7, 35), Size = UDim2.new(1, -14, 0, 6),
                    BackgroundColor3 = T.Track, BorderSizePixel = 0,
                }, row)
                corner(track, 3)
                local fill = create("Frame", {BackgroundColor3 = T.Accent, BorderSizePixel = 0, Size = UDim2.new(0, 0, 1, 0)}, track)
                corner(fill, 3)
                local knob = create("Frame", {
                    AnchorPoint = Vector2.new(.5, .5), Size = UDim2.fromOffset(14, 14),
                    BackgroundColor3 = T.Text, BorderSizePixel = 0,
                }, track)
                corner(knob, 7)
                local hit = create("TextButton", {
                    Position = UDim2.fromOffset(0, 22), Size = UDim2.new(1, 0, 0, 28), BackgroundTransparency = 1,
                    Text = "", AutoButtonColor = false, ZIndex = 3,
                }, row)

                local function percent(value)
                    if maximum == minimum then return 0 end
                    return (value - minimum) / (maximum - minimum)
                end
                local function render(info)
                    local p = percent(current)
                    valueText.Text = tostring(current) .. suffix
                    tween(fill, info, {Size = UDim2.new(p, 0, 1, 0)})
                    tween(knob, info, {Position = UDim2.new(p, 0, .5, 0)})
                end
                local function setValue(value, info, silent)
                    value = snap(value)
                    if value == current then return end
                    current = value
                    render(info or EASE)
                    if not silent then fire(data.Callback, current) end
                end
                local function fromInput(input, info)
                    local p = math.clamp((input.Position.X - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1), 0, 1)
                    setValue(minimum + (maximum - minimum) * p, info)
                end

                connect(hit.InputBegan, function(input)
                    if not isPointer(input) then return end
                    lockScroll(true)
                    tween(knob, FAST, {Size = UDim2.fromOffset(18, 18)})
                    fromInput(input, FAST)
                    beginDrag(input, function(moving) fromInput(moving, SLIDE) end, function()
                        lockScroll(false)
                        tween(knob, FAST, {Size = UDim2.fromOffset(14, 14)})
                    end)
                end)

                valueText.Text = tostring(current) .. suffix
                local p0 = percent(current)
                fill.Size = UDim2.new(p0, 0, 1, 0)
                knob.Position = UDim2.new(p0, 0, .5, 0)
                return {
                    Instance = row, Get = function() return current end,
                    Set = function(value, silent) setValue(value, EASE, silent) end,
                }
            end

            -- Range slider ---------------------------------------------
            function sectionObject:AddRangeSlider(data)
                data = data or {}
                local minimum, maximum = data.Min or 0, data.Max or 100
                local increment = data.Increment or 1
                local decimals = countDecimals(increment)
                local function snap(raw)
                    raw = math.clamp(raw, minimum, maximum)
                    raw = minimum + math.floor((raw - minimum) / increment + .5) * increment
                    raw = math.clamp(raw, minimum, maximum)
                    return tonumber(string.format("%." .. decimals .. "f", raw))
                end
                local low = snap(data.Low or minimum)
                local high = math.max(snap(data.High or maximum), low)

                local row = newRow(50)
                local caption = label(row, data.Name or "Range", 13, T.Text, false)
                caption.Position = UDim2.fromOffset(2, 2); caption.Size = UDim2.new(1, -96, 0, 22)
                local valueText = label(row, "", 12, T.Dim, false)
                valueText.Position = UDim2.new(1, -94, 0, 2); valueText.Size = UDim2.fromOffset(92, 22)
                valueText.TextXAlignment = Enum.TextXAlignment.Right
                local track = create("Frame", {
                    Position = UDim2.fromOffset(7, 35), Size = UDim2.new(1, -14, 0, 6),
                    BackgroundColor3 = T.Track, BorderSizePixel = 0,
                }, row)
                corner(track, 3)
                local fill = create("Frame", {BackgroundColor3 = T.Accent, BorderSizePixel = 0}, track)
                corner(fill, 3)
                local function makeKnob()
                    local knob = create("Frame", {
                        AnchorPoint = Vector2.new(.5, .5), Size = UDim2.fromOffset(14, 14),
                        BackgroundColor3 = T.Text, BorderSizePixel = 0,
                    }, track)
                    corner(knob, 7)
                    return knob
                end
                local lowKnob, highKnob = makeKnob(), makeKnob()
                local hit = create("TextButton", {
                    Position = UDim2.fromOffset(0, 22), Size = UDim2.new(1, 0, 0, 28), BackgroundTransparency = 1,
                    Text = "", AutoButtonColor = false, ZIndex = 3,
                }, row)

                local function percent(value)
                    if maximum == minimum then return 0 end
                    return (value - minimum) / (maximum - minimum)
                end
                local function render(info)
                    local lp, hp = percent(low), percent(high)
                    valueText.Text = tostring(low) .. " - " .. tostring(high)
                    tween(lowKnob, info, {Position = UDim2.new(lp, 0, .5, 0)})
                    tween(highKnob, info, {Position = UDim2.new(hp, 0, .5, 0)})
                    tween(fill, info, {Position = UDim2.new(lp, 0, 0, 0), Size = UDim2.new(hp - lp, 0, 1, 0)})
                end
                local function setRange(newLow, newHigh, info, silent)
                    newLow, newHigh = snap(newLow), snap(newHigh)
                    if newLow > newHigh then newLow, newHigh = newHigh, newLow end
                    if newLow == low and newHigh == high then return end
                    low, high = newLow, newHigh
                    render(info or EASE)
                    if not silent then fire(data.Callback, low, high) end
                end
                local function valueFromInput(input)
                    local p = math.clamp((input.Position.X - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1), 0, 1)
                    return minimum + (maximum - minimum) * p
                end

                connect(hit.InputBegan, function(input)
                    if not isPointer(input) then return end
                    local raw = valueFromInput(input)
                    local activeKnob = math.abs(raw - low) <= math.abs(raw - high) and "low" or "high"
                    if low == high then activeKnob = raw < low and "low" or "high" end
                    local knob = activeKnob == "low" and lowKnob or highKnob
                    local function move(source, info)
                        local value = valueFromInput(source)
                        if activeKnob == "low" then setRange(math.min(value, high), high, info)
                        else setRange(low, math.max(value, low), info) end
                    end
                    lockScroll(true)
                    tween(knob, FAST, {Size = UDim2.fromOffset(18, 18)})
                    move(input, FAST)
                    beginDrag(input, function(moving) move(moving, SLIDE) end, function()
                        lockScroll(false)
                        tween(knob, FAST, {Size = UDim2.fromOffset(14, 14)})
                    end)
                end)

                valueText.Text = tostring(low) .. " - " .. tostring(high)
                local lp, hp = percent(low), percent(high)
                lowKnob.Position = UDim2.new(lp, 0, .5, 0)
                highKnob.Position = UDim2.new(hp, 0, .5, 0)
                fill.Position = UDim2.new(lp, 0, 0, 0); fill.Size = UDim2.new(hp - lp, 0, 1, 0)
                return {
                    Instance = row, Get = function() return low, high end,
                    Set = function(newLow, newHigh, silent) setRange(newLow, newHigh, EASE, silent) end,
                }
            end

            -- Dropdown -------------------------------------------------
            function sectionObject:AddDropdown(data)
                data = data or {}
                local choices = data.Options or {}
                local OPTION_H, MAX_VISIBLE, CLOSED_H = 28, 5, 58
                local selected = data.Default
                if selected == nil then selected = choices[1] end

                local holder = newRow(CLOSED_H)
                holder.ClipsDescendants = true
                local caption = label(holder, data.Name or "Dropdown", 12, T.Dim, false)
                caption.Position = UDim2.fromOffset(2, 0); caption.Size = UDim2.new(1, -4, 0, 18)
                local box = create("TextButton", {
                    Position = UDim2.fromOffset(0, 22), Size = UDim2.new(1, 0, 0, 32),
                    BackgroundColor3 = T.Control, BorderSizePixel = 0, Text = "", AutoButtonColor = false,
                }, holder)
                corner(box, 7)
                local boxStroke = stroke(box, T.Border, 1, .2)
                local chosen = label(box, selected ~= nil and tostring(selected) or "None", 13, T.Text, false)
                chosen.Position = UDim2.fromOffset(10, 0); chosen.Size = UDim2.new(1, -36, 1, 0)
                local arrow = buildChevron(box, T.Dim)
                arrow.Instance.Position = UDim2.new(1, -18, .5, 0)

                local list = create("ScrollingFrame", {
                    Position = UDim2.fromOffset(0, 60), Size = UDim2.new(1, 0, 0, 0),
                    BackgroundColor3 = T.Control, BorderSizePixel = 0, ScrollBarThickness = 3,
                    ScrollBarImageColor3 = T.Muted, AutomaticCanvasSize = Enum.AutomaticSize.Y,
                    CanvasSize = UDim2.new(), ScrollingDirection = Enum.ScrollingDirection.Y,
                }, holder)
                corner(list, 7); stroke(list, T.Border, 1, .3); pad(list, 4, 4, 4, 4)
                create("UIListLayout", {SortOrder = Enum.SortOrder.LayoutOrder}, list)

                local entries = {}
                local isOpen = false
                local function listHeight()
                    return math.min(#choices, MAX_VISIBLE) * OPTION_H + 8
                end
                local function paint()
                    for _, entry in ipairs(entries) do
                        local active = entry.Value == selected
                        tween(entry.Button, FAST, {BackgroundTransparency = active and .35 or 1})
                        tween(entry.Text, FAST, {TextColor3 = active and T.Text or T.Dim})
                    end
                end
                local function setOpen(state)
                    isOpen = state
                    list.Size = UDim2.new(1, 0, 0, listHeight())
                    tween(arrow.Instance, DROP, {Rotation = isOpen and 180 or 0})
                    tween(boxStroke, FAST, {Color = isOpen and T.Accent or T.Border})
                    tween(holder, DROP, {Size = UDim2.new(1, 0, 0, isOpen and (60 + listHeight() + 4) or CLOSED_H)})
                end
                local function setValue(value, silent)
                    selected = value
                    chosen.Text = value ~= nil and tostring(value) or "None"
                    paint()
                    if not silent then fire(data.Callback, value) end
                end
                local function build()
                    for _, entry in ipairs(entries) do entry.Button:Destroy() end
                    entries = {}
                    for index, value in ipairs(choices) do
                        local button = create("TextButton", {
                            Size = UDim2.new(1, 0, 0, OPTION_H), BackgroundColor3 = T.Selected,
                            BackgroundTransparency = 1, Text = "", AutoButtonColor = false, LayoutOrder = index,
                        }, list)
                        corner(button, 5)
                        local text = label(button, tostring(value), 13, T.Dim, false)
                        text.Position = UDim2.fromOffset(10, 0); text.Size = UDim2.new(1, -20, 1, 0)
                        local entry = {Button = button, Text = text, Value = value}
                        entries[#entries + 1] = entry
                        connect(button.MouseEnter, function()
                            if entry.Value ~= selected then tween(button, FAST, {BackgroundTransparency = .7}) end
                        end)
                        connect(button.MouseLeave, function()
                            if entry.Value ~= selected then tween(button, FAST, {BackgroundTransparency = 1}) end
                        end)
                        connect(button.Activated, function()
                            setValue(value)
                            setOpen(false)
                        end)
                    end
                    paint()
                    if isOpen then setOpen(true) end
                end
                build()

                connect(box.Activated, function() setOpen(not isOpen) end)
                connect(box.MouseEnter, function() tween(box, FAST, {BackgroundColor3 = T.ControlHover}) end)
                connect(box.MouseLeave, function() tween(box, FAST, {BackgroundColor3 = T.Control}) end)

                return {
                    Instance = holder,
                    Get = function() return selected end,
                    Set = function(value, silent) setValue(value, silent) end,
                    SetOpen = setOpen,
                    SetOptions = function(newOptions, newDefault)
                        choices = newOptions or {}
                        build()
                        if newDefault ~= nil then setValue(newDefault, true) end
                    end,
                }
            end

            -- TextBox --------------------------------------------------
            function sectionObject:AddTextBox(data)
                data = data or {}
                local row = newRow(58)
                local caption = label(row, data.Name or "TextBox", 12, T.Dim, false)
                caption.Position = UDim2.fromOffset(2, 0); caption.Size = UDim2.new(1, -4, 0, 18)
                local frame = create("Frame", {
                    Position = UDim2.fromOffset(0, 22), Size = UDim2.new(1, 0, 0, 32),
                    BackgroundColor3 = T.Control, BorderSizePixel = 0,
                }, row)
                corner(frame, 7)
                local frameStroke = stroke(frame, T.Border, 1, .2)
                local input = create("TextBox", {
                    Position = UDim2.fromOffset(10, 0), Size = UDim2.new(1, -20, 1, 0), BackgroundTransparency = 1,
                    Font = Enum.Font.GothamMedium, TextSize = 13, TextColor3 = T.Text,
                    PlaceholderText = data.Placeholder or "", PlaceholderColor3 = T.Muted,
                    Text = data.Default or "", ClearTextOnFocus = false, TextXAlignment = Enum.TextXAlignment.Left,
                }, frame)
                connect(input.Focused, function() tween(frameStroke, FAST, {Color = T.Accent}) end)
                connect(input.FocusLost, function(enterPressed)
                    tween(frameStroke, FAST, {Color = T.Border})
                    if enterPressed or data.CallbackOnBlur then fire(data.Callback, input.Text) end
                end)
                return {
                    Instance = row, Get = function() return input.Text end,
                    Set = function(value) input.Text = tostring(value or "") end,
                }
            end

            -- Terapkan state awal
            if not expanded then
                itemsClip.Size = UDim2.new(1, 0, 0, 0)
            end
            return sectionObject
        end

        layoutTab(tab)
        if not self.ActiveTab then self:SelectTab(tab) end
        return tab
    end

    ------------------------------------------------------------------
    -- Mulai
    ------------------------------------------------------------------
    applyLayout()
    tween(fxScale, POP, {Scale = 1})
    tween(shadow, POP, {BackgroundTransparency = .55})
    updateBlur()

    return window
end

function ForktUI:Notify(config)
    local window = self.Windows[1]
    if window then window:Notify(config) end
end

function ForktUI:Destroy()
    for index = #self.Windows, 1, -1 do
        local window = self.Windows[index]
        if window then window:Destroy(true) end
    end
    self.Windows = {}
end

env.ForktUI = ForktUI
return ForktUI
