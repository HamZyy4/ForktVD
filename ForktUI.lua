--[[
    ForktUI  v3.3.0
    Roblox Luau UI Library  |  Credit: ForktHubX (@sukitovone)

    Opsi CreateWindow:
        Title (string), Author (string), Tag / Tags (string | table),
        Width (700), Height (440), ToggleKey (RightShift, false = nonaktif),
        Blur (0), Accent (Color3), Theme (table), Folder ("ForktUI"),
        AutoSave (true), ShowProfile (true), OnClose (function)

    Icon tab: "grid", "home", "eye", "image", "sliders", "gear", "shield", "user", "swords", "sun" atau "rbxassetid://..."
]]

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")
local MarketplaceService = game:GetService("MarketplaceService")
local LocalizationService = game:GetService("LocalizationService")
local Stats = game:GetService("Stats")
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

local ForktUI = {Version = "3.3.0", Windows = {}}
ForktUI.__index = ForktUI

----------------------------------------------------------------------
-- Tema & animasi
----------------------------------------------------------------------
local THEME = {
    Background   = Color3.fromRGB(10, 10, 13),
    Sidebar      = Color3.fromRGB(13, 13, 17),
    Card         = Color3.fromRGB(16, 16, 21),
    Control      = Color3.fromRGB(26, 26, 33),
    ControlHover = Color3.fromRGB(36, 36, 45),
    Border       = Color3.fromRGB(52, 52, 62),
    Divider      = Color3.fromRGB(34, 34, 42),
    Text         = Color3.fromRGB(235, 235, 242),
    Dim          = Color3.fromRGB(145, 144, 156),
    Muted        = Color3.fromRGB(98, 97, 108),
    Accent       = Color3.fromRGB(215, 214, 224),
    AccentText   = Color3.fromRGB(20, 20, 24),
    Selected     = Color3.fromRGB(34, 34, 42),
    SwitchOff    = Color3.fromRGB(43, 42, 52),
    Knob         = Color3.fromRGB(122, 120, 134),
    Track        = Color3.fromRGB(44, 44, 54),
    Success      = Color3.fromRGB(82, 204, 138),
    Warning      = Color3.fromRGB(232, 178, 76),
    Danger       = Color3.fromRGB(224, 86, 86),
    Info         = Color3.fromRGB(96, 165, 250),
}

local FAST   = TweenInfo.new(0.14, Enum.EasingStyle.Quad,  Enum.EasingDirection.Out)
local EASE   = TweenInfo.new(0.22, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
local PAGE   = TweenInfo.new(0.22, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
local DROP   = TweenInfo.new(0.26, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
local WINDOW = TweenInfo.new(0.30, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
local POP    = TweenInfo.new(0.30, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
local SLIDE  = TweenInfo.new(0.08, Enum.EasingStyle.Quad,  Enum.EasingDirection.Out)

local HEADER = 46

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

local function detectExecutor()
    if type(identifyexecutor) == "function" then
        local ok, name, ver = pcall(identifyexecutor)
        if ok and name then
            return ver and (tostring(name) .. " " .. tostring(ver)) or tostring(name)
        end
    end
    if type(getexecutorname) == "function" then
        local ok, name = pcall(getexecutorname)
        if ok and name then return tostring(name) end
    end
    return "Unknown"
end

local function colorToHex(c)
    return string.format("#%02X%02X%02X",
        math.clamp(math.round(c.R * 255), 0, 255),
        math.clamp(math.round(c.G * 255), 0, 255),
        math.clamp(math.round(c.B * 255), 0, 255)
    )
end

local function hexToColor(hex)
    hex = tostring(hex or ""):gsub("#", ""):gsub("%s+", "")
    if #hex ~= 6 then return nil end
    local r = tonumber(hex:sub(1, 2), 16)
    local g = tonumber(hex:sub(3, 4), 16)
    local b = tonumber(hex:sub(5, 6), 16)
    if r and g and b then
        return Color3.fromRGB(r, g, b)
    end
    return nil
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

-- Hapus sisa GUI lama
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
-- File System & Config Serialization
----------------------------------------------------------------------
local fs = {
    hasFS = (type(writefile) == "function" and type(readfile) == "function"),
    isfolder = type(isfolder) == "function" and isfolder or function() return false end,
    makefolder = type(makefolder) == "function" and makefolder or function() end,
    isfile = type(isfile) == "function" and isfile or function() return false end,
    writefile = type(writefile) == "function" and writefile or function() end,
    readfile = type(readfile) == "function" and readfile or function() return "" end,
    delfile = type(delfile) == "function" and delfile or function() end,
    listfiles = type(listfiles) == "function" and listfiles or function() return {} end,
}

local function encodeValue(val)
    local t = typeof(val)
    if t == "Color3" then
        return {__type = "Color3", r = val.R, g = val.G, b = val.B}
    elseif t == "EnumItem" then
        return {__type = "KeyCode", name = val.Name}
    end
    return val
end

local function decodeValue(val)
    if type(val) == "table" then
        if val.__type == "Color3" then
            return Color3.new(val.r or 1, val.g or 1, val.b or 1)
        elseif val.__type == "KeyCode" then
            return val.name or "None"
        end
    end
    return val
end

----------------------------------------------------------------------
-- Ikon vektor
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

    kind = tostring(kind or "")
    if kind:sub(1, 5) == "rbxas" or kind:sub(1, 7) == "http://" or kind:sub(1, 8) == "https://" then
        local image = create("ImageLabel", {
            Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Image = kind, ImageColor3 = color,
        }, holder)
        parts[1] = {image, "ImageColor3"}
    elseif kind == "home" or kind == "house" then
        local rL = create("Frame", {
            AnchorPoint = Vector2.new(1, .5), Position = UDim2.fromOffset(9.5, 4.5),
            Size = UDim2.fromOffset(9, 2), Rotation = -38,
        }, holder); solid(rL); corner(rL, 1)
        local rR = create("Frame", {
            AnchorPoint = Vector2.new(0, .5), Position = UDim2.fromOffset(8.5, 4.5),
            Size = UDim2.fromOffset(9, 2), Rotation = 38,
        }, holder); solid(rR); corner(rR, 1)
        local houseBody = create("Frame", {Position = UDim2.fromOffset(4, 7), Size = UDim2.fromOffset(10, 9)}, holder)
        corner(houseBody, 2); outlined(houseBody, 1.8)
        box(8, 12, 2, 4, 1)
    elseif kind == "grid" or kind == "layout-dashboard" then
        box(1, 1, 7, 7, 2); box(10, 1, 7, 7, 2); box(1, 10, 7, 7, 2); box(10, 10, 7, 7, 2)
    elseif kind == "eye" then
        local eye = create("Frame", {Position = UDim2.fromOffset(2, 5), Size = UDim2.fromOffset(14, 8)}, holder)
        corner(eye, 8); outlined(eye, 2)
        box(6, 6, 6, 6, 3)
    elseif kind == "image" or kind == "sun" then
        local frame = create("Frame", {Position = UDim2.fromOffset(2, 3), Size = UDim2.fromOffset(14, 12)}, holder)
        corner(frame, 3); outlined(frame, 2)
        box(10, 6, 3, 3, 2)
        local hill = box(4, 10, 7, 2, 1)
        hill.Rotation = -35
    elseif kind == "sliders" or kind == "gamepad-2" then
        local ys, xs = {4, 9, 14}, {10, 4, 8}
        for index = 1, 3 do
            box(1, ys[index], 16, 2, 1)
            box(xs[index], ys[index] - 2, 4, 6, 2)
        end
    elseif kind == "gear" or kind == "user-round-cog" then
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
    elseif kind == "user" or kind == "user-round" then
        local head = create("Frame", {Position = UDim2.fromOffset(6, 2), Size = UDim2.fromOffset(6, 6)}, holder)
        corner(head, 3); outlined(head, 1.8)
        local torso = create("Frame", {Position = UDim2.fromOffset(3, 10), Size = UDim2.fromOffset(12, 6)}, holder)
        corner(torso, 4); outlined(torso, 1.8)
    elseif kind == "crosshair" then
        local ring = create("Frame", {Position = UDim2.fromOffset(4, 4), Size = UDim2.fromOffset(10, 10)}, holder)
        corner(ring, 5); outlined(ring, 1.6)
        box(8, 1, 2, 4, 1); box(8, 13, 2, 4, 1)
        box(1, 8, 4, 2, 1); box(13, 8, 4, 2, 1)
    elseif kind == "swords" then
        local b1 = box(2, 8, 14, 2, 1); b1.Rotation = 45
        local b2 = box(2, 8, 14, 2, 1); b2.Rotation = -45
    elseif kind == "shield" or kind == "shield-check" then
        local sh = create("Frame", {Position = UDim2.fromOffset(3, 2), Size = UDim2.fromOffset(12, 13)}, holder)
        corner(sh, 4); outlined(sh, 1.8)
        if kind == "shield-check" then
            local checkA = box(6, 9, 4, 1.6, 1); checkA.Rotation = 42
            local checkB = box(8, 8, 6, 1.6, 1); checkB.Rotation = -48
        else
            box(8, 5, 2, 6, 1)
        end
    elseif kind == "users" or kind == "user-group" then
        local headA = create("Frame", {Position = UDim2.fromOffset(3, 2), Size = UDim2.fromOffset(5, 5)}, holder)
        corner(headA, 3); outlined(headA, 1.5)
        local headB = create("Frame", {Position = UDim2.fromOffset(11, 3), Size = UDim2.fromOffset(4, 4)}, holder)
        corner(headB, 2); outlined(headB, 1.4)
        local bodyA = create("Frame", {Position = UDim2.fromOffset(1, 10), Size = UDim2.fromOffset(10, 6)}, holder)
        corner(bodyA, 3); outlined(bodyA, 1.5)
        local bodyB = create("Frame", {Position = UDim2.fromOffset(10, 11), Size = UDim2.fromOffset(7, 5)}, holder)
        corner(bodyB, 3); outlined(bodyB, 1.4)
    elseif kind == "activity" or kind == "chart" then
        local points = {{1, 10, 3, 2}, {5, 7, 3, 5}, {9, 9, 3, 3}, {13, 2, 3, 10}}
        for _, point in ipairs(points) do box(point[1], point[2], point[3], point[4], 1) end
    elseif kind == "map" then
        local pin = create("Frame", {Position = UDim2.fromOffset(3, 2), Size = UDim2.fromOffset(12, 12)}, holder)
        corner(pin, 6); outlined(pin, 1.8)
        local center = create("Frame", {Position = UDim2.fromOffset(7, 6), Size = UDim2.fromOffset(4, 4)}, holder)
        corner(center, 2); solid(center)
        local stem = box(8, 13, 2, 4, 1)
    elseif kind == "target" then
        local outer = create("Frame", {Position = UDim2.fromOffset(2, 2), Size = UDim2.fromOffset(14, 14)}, holder)
        corner(outer, 7); outlined(outer, 1.5)
        local inner = create("Frame", {Position = UDim2.fromOffset(6, 6), Size = UDim2.fromOffset(6, 6)}, holder)
        corner(inner, 3); outlined(inner, 1.5)
        box(8, 8, 2, 2, 1)
    elseif kind == "clock" then
        local clock = create("Frame", {Position = UDim2.fromOffset(2, 2), Size = UDim2.fromOffset(14, 14)}, holder)
        corner(clock, 7); outlined(clock, 1.6)
        box(8, 5, 2, 5, 1); box(9, 9, 4, 2, 1)
    elseif kind == "file-text" or kind == "file" then
        local page = create("Frame", {Position = UDim2.fromOffset(4, 1), Size = UDim2.fromOffset(10, 16)}, holder)
        corner(page, 2); outlined(page, 1.5)
        box(6, 6, 6, 1, 1); box(6, 9, 6, 1, 1); box(6, 12, 4, 1, 1)
    else
        box(5, 5, 8, 8, 3)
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

local function buildLogo(parent, color, customIcon)
    customIcon = customIcon or "rbxassetid://135798618987538"
    if type(customIcon) == "string" and (customIcon:sub(1, 5) == "rbxas" or customIcon:sub(1, 4) == "http") then
        local img = create("ImageLabel", {
            Size = UDim2.fromOffset(22, 22), BackgroundTransparency = 1,
            Image = customIcon, ScaleType = Enum.ScaleType.Fit,
        }, parent)
        corner(img, 5)
        return img
    end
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

    local folderName = tostring(options.Folder or "ForktUI_Configs")
    local autoSaveEnabled = options.AutoSave ~= false

    local window = {
        Gui = gui, Tabs = {}, ActiveTab = nil,
        Minimized = false, Visible = true, Destroyed = false,
        Theme = T, Folder = folderName, AutoSave = autoSaveEnabled,
        Flags = {}, Registered = {}, Shortcuts = {},
        _onOpen = {}, _onClose = {}, _onDestroy = {},
    }
    table.insert(ForktUI.Windows, window)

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
    -- Config Manager & Auto-Save Logic
    ------------------------------------------------------------------
    local function ensureFolder()
        if not fs.hasFS then return false end
        pcall(function()
            if not fs.isfolder(folderName) then fs.makefolder(folderName) end
        end)
        return true
    end
    ensureFolder()

    local function configPath(name)
        local clean = tostring(name or "default"):gsub("[^%w%._%-]", "_")
        return folderName .. "/" .. clean .. ".json"
    end

    local autoSaveFile = "_autosave"
    local saveQueued = false

    local function collectConfigData()
        local data = {}
        for flag, entry in pairs(window.Registered) do
            local ok, val = pcall(entry.Get)
            if ok and val ~= nil then
                if tostring(flag):sub(1, 5) == "__sc_" then
                    if val == true then
                        data[flag] = true
                    end
                else
                    data[flag] = encodeValue(val)
                end
            end
        end
        return data
    end

    local function applyConfigData(data, silent)
        if type(data) ~= "table" then return end
        for flag, entry in pairs(window.Registered) do
            if tostring(flag):sub(1, 5) == "__sc_" and data[flag] == nil then
                window.Flags[flag] = false
                if entry and entry.Set then
                    pcall(entry.Set, false, silent)
                end
            end
        end
        for flag, raw in pairs(data) do
            local decoded = decodeValue(raw)
            window.Flags[flag] = decoded
            local entry = window.Registered[flag]
            if entry and entry.Set then
                pcall(entry.Set, decoded, silent)
            end
        end
    end

    -- Muat autosave di awal sebelum komponen dibuat agar nilai langsung terisi
    local autoSaveCache = {}
    if autoSaveEnabled and fs.hasFS then
        pcall(function()
            local path = configPath(autoSaveFile)
            if fs.isfile(path) then
                local raw = fs.readfile(path)
                if raw and raw ~= "" then
                    local decoded = HttpService:JSONDecode(raw)
                    if type(decoded) == "table" then
                        autoSaveCache = decoded
                        for flag, val in pairs(decoded) do
                            window.Flags[flag] = decodeValue(val)
                        end
                    end
                end
            end
        end)
    end

    local function scheduleAutoSave()
        if not window.AutoSave or not fs.hasFS or window.Destroyed then return end
        if saveQueued then return end
        saveQueued = true
        task.delay(0.6, function()
            saveQueued = false
            if window.AutoSave and not window.Destroyed then
                window:SaveConfig(autoSaveFile, true)
            end
        end)
    end

    function window:RegisterFlag(flag, getter, setter, defaultVal)
        if not flag or flag == "" then return end
        self.Registered[flag] = {Get = getter, Set = setter}
        local isShortcutFlag = tostring(flag):sub(1, 5) == "__sc_"
        if self.AutoSave and autoSaveCache[flag] ~= nil then
            local saved = decodeValue(autoSaveCache[flag])
            self.Flags[flag] = saved
            if not isShortcutFlag or saved == true then
                task.defer(function()
                    pcall(setter, saved, false)
                end)
            end
        elseif defaultVal ~= nil then
            self.Flags[flag] = defaultVal
        end
    end

    function window:SaveConfig(name, quiet)
        if not fs.hasFS then
            if not quiet then window:Notify({Title = "Config", Content = "Executor tidak mendukung writefile.", Type = "error"}) end
            return false
        end
        ensureFolder()
        local data = collectConfigData()
        local ok, err = pcall(function()
            fs.writefile(configPath(name), HttpService:JSONEncode(data))
        end)
        if not quiet then
            if ok then
                window:Notify({Title = "Config Saved", Content = "Config '" .. tostring(name) .. "' berhasil disimpan.", Type = "success"})
            else
                window:Notify({Title = "Config Error", Content = tostring(err), Type = "error"})
            end
        end
        return ok
    end

    function window:LoadConfig(name, quiet)
        if not fs.hasFS then
            if not quiet then window:Notify({Title = "Config", Content = "Executor tidak mendukung readfile.", Type = "error"}) end
            return false
        end
        local path = configPath(name)
        if not fs.isfile(path) then
            if not quiet then window:Notify({Title = "Config", Content = "Config '" .. tostring(name) .. "' tidak ditemukan.", Type = "warning"}) end
            return false
        end
        local ok, err = pcall(function()
            local raw = fs.readfile(path)
            local decoded = HttpService:JSONDecode(raw)
            applyConfigData(decoded, false)
        end)
        if not quiet then
            if ok then
                window:Notify({Title = "Config Loaded", Content = "Config '" .. tostring(name) .. "' berhasil dimuat.", Type = "success"})
            else
                window:Notify({Title = "Config Error", Content = tostring(err), Type = "error"})
            end
        end
        if ok and window.AutoSave then scheduleAutoSave() end
        return ok
    end

    function window:DeleteConfig(name, quiet)
        if not fs.hasFS then return false end
        local path = configPath(name)
        if not fs.isfile(path) then
            if not quiet then window:Notify({Title = "Config", Content = "Config tidak ditemukan.", Type = "warning"}) end
            return false
        end
        local ok = pcall(function() fs.delfile(path) end)
        if not quiet and ok then
            window:Notify({Title = "Config Deleted", Content = "Config '" .. tostring(name) .. "' dihapus.", Type = "info"})
        end
        return ok
    end

    function window:GetConfigs()
        local list = {}
        if not fs.hasFS then return list end
        ensureFolder()
        pcall(function()
            for _, file in ipairs(fs.listfiles(folderName)) do
                local name = tostring(file):match("([^/\\]+)%.json$")
                if name and name ~= autoSaveFile then
                    list[#list + 1] = name
                end
            end
        end)
        table.sort(list)
        return list
    end

    window.ConfigManager = {
        Save = function(_, name) return window:SaveConfig(name) end,
        Load = function(_, name) return window:LoadConfig(name) end,
        Delete = function(_, name) return window:DeleteConfig(name) end,
        List = function(_) return window:GetConfigs() end,
        CreateConfig = function(_, name)
            local cfgName = tostring(name or "default")
            return {
                Save = function() return window:SaveConfig(cfgName, true) end,
                Load = function() return window:LoadConfig(cfgName, true) end,
                Register = function(_, flag, ref)
                    if ref and type(ref.Get) == "function" and type(ref.Set) == "function" then
                        window:RegisterFlag(flag, ref.Get, ref.Set)
                    end
                end,
            }
        end,
    }

    ------------------------------------------------------------------
    -- Metrik responsif
    ------------------------------------------------------------------
    local W, H, compact, twoCol, sidebarW
    local pos = Vector2.new(0, 0)
    local firstLayout = true

    local function measure()
        local vp = viewport()
        local maxW = math.max(300, options.Width or 740)
        local maxH = math.max(220, options.Height or 470)
        W = math.clamp(math.floor(vp.X * 0.94), 300, maxW)
        H = math.clamp(math.floor(vp.Y * 0.86), 220, maxH)
        compact = W < 560
        sidebarW = compact and 56 or 162
        twoCol = (W - sidebarW) >= 470
    end

    local function clampPos()
        local vp = viewport()
        pos = Vector2.new(
            math.clamp(pos.X, 60 - W, vp.X - 60),
            math.clamp(pos.Y, 0, math.max(0, vp.Y - HEADER - 8))
        )
    end

    ------------------------------------------------------------------
    -- Struktur utama (Tanpa Shadow jelek)
    ------------------------------------------------------------------
    measure()

    local root = create("Frame", {
        BackgroundTransparency = 1, Size = UDim2.fromOffset(W, H),
    }, gui)
    local fx = create("Frame", {
        AnchorPoint = Vector2.new(.5, .5), Position = UDim2.fromScale(.5, .5),
        Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1,
    }, root)
    local fxScale = create("UIScale", {Scale = .92}, fx)

    local shell = create("Frame", {
        Size = UDim2.fromScale(1, 1), BackgroundColor3 = T.Background, BorderSizePixel = 0,
        ClipsDescendants = true, Active = true, ZIndex = 1,
    }, fx)
    corner(shell, 14)

    -- Border overlay di atas semua child supaya corner selalu tajam dan rapi
    local shellBorder = create("Frame", {
        Name = "ShellBorder", Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1, Active = false, ZIndex = 12,
    }, fx)
    corner(shellBorder, 14)
    stroke(shellBorder, T.Border, 1.3, 0.08)

    -- Header (corner atas 14px, bawah rata)
    local header = create("TextButton", {
        Size = UDim2.new(1, 0, 0, HEADER), BackgroundColor3 = T.Sidebar,
        BorderSizePixel = 0, Text = "", AutoButtonColor = false, ZIndex = 3,
    }, shell)
    corner(header, 14)
    create("Frame", {
        AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1),
        Size = UDim2.new(1, 0, 0, 14), BackgroundColor3 = T.Sidebar, BorderSizePixel = 0, ZIndex = 0,
    }, header)
    create("UIGradient", {
        Rotation = 90,
        Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, Color3.fromRGB(28, 28, 35)),
            ColorSequenceKeypoint.new(1, T.Sidebar),
        }),
    }, header)

    local logo = buildLogo(header, T.Text, options.Icon)
    logo.AnchorPoint = Vector2.new(0, .5)
    logo.Position = UDim2.new(0, 14, .5, 0)
    logo.ZIndex = 2

    -- Container Title + Author + Tags di Header
    local headerLeft = create("Frame", {
        Position = UDim2.new(0, 44, 0, 0), Size = UDim2.new(1, -130, 1, 0),
        BackgroundTransparency = 1, ClipsDescendants = true, ZIndex = 2,
    }, header)
    create("UIListLayout", {
        FillDirection = Enum.FillDirection.Horizontal,
        VerticalAlignment = Enum.VerticalAlignment.Center,
        Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder,
    }, headerLeft)

    local titleHolder = create("Frame", {
        Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X,
        BackgroundTransparency = 1, LayoutOrder = 1,
    }, headerLeft)
    local hasAuthor = options.Author ~= nil and tostring(options.Author) ~= ""
    local titleLbl = create("TextLabel", {
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(0, hasAuthor and 6 or 0),
        Size = UDim2.new(0, 0, 0, hasAuthor and 18 or HEADER),
        AutomaticSize = Enum.AutomaticSize.X,
        Font = Enum.Font.GothamBold, Text = options.Title or "ForktUI",
        TextSize = 14, TextColor3 = T.Text,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Center,
    }, titleHolder)

    local authorLbl = create("TextLabel", {
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(0, 24),
        Size = UDim2.new(0, 0, 0, 14),
        AutomaticSize = Enum.AutomaticSize.X,
        Font = Enum.Font.GothamMedium,
        Text = hasAuthor and ("by " .. tostring(options.Author)) or "",
        TextSize = 10, TextColor3 = T.Dim,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Center,
        Visible = hasAuthor,
    }, titleHolder)

    local tagHolder = create("Frame", {
        Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X,
        BackgroundTransparency = 1, LayoutOrder = 2,
    }, headerLeft)
    create("UIListLayout", {
        FillDirection = Enum.FillDirection.Horizontal,
        VerticalAlignment = Enum.VerticalAlignment.Center,
        Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder,
    }, tagHolder)

    local tagCount = 0
    function window:AddTag(tagText, tagColor)
        if type(tagText) == "table" then
            tagColor = tagText.Color
            tagText = tagText.Title or tagText.Text
        end
        if not tagText or tostring(tagText) == "" then return end
        tagCount = tagCount + 1
        local accentCol = typeof(tagColor) == "Color3" and tagColor or T.Accent
        local pill = create("Frame", {
            Size = UDim2.new(0, 0, 0, 20), AutomaticSize = Enum.AutomaticSize.X,
            BackgroundColor3 = T.Control, BorderSizePixel = 0, LayoutOrder = tagCount,
        }, tagHolder)
        corner(pill, 6)
        stroke(pill, accentCol, 1, 0.55)
        pad(pill, 7, 7, 0, 0)
        create("TextLabel", {
            Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X,
            BackgroundTransparency = 1, Font = Enum.Font.GothamBold,
            Text = tostring(tagText), TextSize = 10, TextColor3 = accentCol,
        }, pill)
        return pill
    end
    window.Tag = window.AddTag

    if options.Tag then window:AddTag(options.Tag, options.TagColor) end
    if type(options.Tags) == "table" then
        for _, tg in ipairs(options.Tags) do window:AddTag(tg) end
    end

    create("Frame", {
        AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 1),
        BackgroundColor3 = T.Divider, BorderSizePixel = 0, ZIndex = 2,
    }, header)

    local function headerButton(xOffset)
        local button = create("TextButton", {
            AnchorPoint = Vector2.new(1, .5), Position = UDim2.new(1, xOffset, .5, 0),
            Size = UDim2.fromOffset(28, 28), BackgroundColor3 = T.ControlHover,
            BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 2,
        }, header)
        corner(button, 7)
        connect(button.MouseEnter, function() tween(button, FAST, {BackgroundTransparency = .2}) end)
        connect(button.MouseLeave, function() tween(button, FAST, {BackgroundTransparency = 1}) end)
        return button
    end

    local minButton = headerButton(-42)
    local minDash = create("Frame", {
        AnchorPoint = Vector2.new(.5, .5), Position = UDim2.fromScale(.5, .5), Size = UDim2.fromOffset(11, 2),
        BackgroundColor3 = T.Text, BorderSizePixel = 0,
    }, minButton)
    corner(minDash, 1)

    local closeButton = headerButton(-10)
    for _, rotation in ipairs({45, -45}) do
        local bar = create("Frame", {
            AnchorPoint = Vector2.new(.5, .5), Position = UDim2.fromScale(.5, .5), Size = UDim2.fromOffset(12, 2),
            Rotation = rotation, BackgroundColor3 = T.Text, BorderSizePixel = 0,
        }, closeButton)
        corner(bar, 1)
    end
    connect(closeButton.MouseEnter, function() tween(closeButton, FAST, {BackgroundColor3 = T.Danger, BackgroundTransparency = 0.15}) end)
    connect(closeButton.MouseLeave, function() tween(closeButton, FAST, {BackgroundColor3 = T.ControlHover, BackgroundTransparency = 1}) end)

    ------------------------------------------------------------------
    -- Minimized Floating Pill (Perbagus Minimize)
    ------------------------------------------------------------------
    local miniPill = create("TextButton", {
        Position = UDim2.fromOffset(20, 20), Size = UDim2.fromOffset(172, 38),
        BackgroundColor3 = T.Sidebar, BorderSizePixel = 0, Text = "",
        AutoButtonColor = false, Visible = false, Active = true, ZIndex = 40,
    }, gui)
    corner(miniPill, 19)
    stroke(miniPill, T.Border, 1.2, 0.1)
    local miniScale = create("UIScale", {Scale = 0.9}, miniPill)
    local miniLogo = buildLogo(miniPill, T.Text, options.Icon)
    miniLogo.AnchorPoint = Vector2.new(0, .5)
    miniLogo.Position = UDim2.new(0, 10, .5, 0)
    local miniText = label(miniPill, options.Title or "ForktUI", 12, T.Text, true)
    miniText.Position = UDim2.fromOffset(38, 0)
    miniText.Size = UDim2.new(1, -68, 1, 0)
    local miniRestoreIcon = create("Frame", {
        AnchorPoint = Vector2.new(1, .5), Position = UDim2.new(1, -10, .5, 0),
        Size = UDim2.fromOffset(20, 20), BackgroundColor3 = T.Control, BorderSizePixel = 0,
    }, miniPill)
    corner(miniRestoreIcon, 10)
    local miniBox = create("Frame", {
        AnchorPoint = Vector2.new(.5, .5), Position = UDim2.fromScale(.5, .5),
        Size = UDim2.fromOffset(8, 8), BackgroundTransparency = 1,
    }, miniRestoreIcon)
    corner(miniBox, 2); stroke(miniBox, T.Text, 1.5, 0)

    ------------------------------------------------------------------
    -- Body, Sidebar (dengan User Profile di atas), PageArea
    ------------------------------------------------------------------
    local body = create("Frame", {
        Position = UDim2.fromOffset(0, HEADER), Size = UDim2.fromOffset(W, H - HEADER),
        BackgroundTransparency = 1, ClipsDescendants = true,
    }, shell)

    local sidebarHolder = create("Frame", {
        Size = UDim2.new(0, sidebarW, 1, 0), BackgroundColor3 = T.Sidebar, BorderSizePixel = 0, ZIndex = 1,
    }, body)
    corner(sidebarHolder, 14)
    create("Frame", {
        Size = UDim2.new(1, 0, 0, 14), BackgroundColor3 = T.Sidebar, BorderSizePixel = 0, ZIndex = 0,
    }, sidebarHolder)
    create("Frame", {
        AnchorPoint = Vector2.new(1, 1), Position = UDim2.fromScale(1, 1),
        Size = UDim2.fromOffset(14, 14), BackgroundColor3 = T.Sidebar, BorderSizePixel = 0, ZIndex = 0,
    }, sidebarHolder)

    local showProfile = options.ShowProfile ~= false
    local profileH = showProfile and 54 or 0
    local sideProfile = create("Frame", {
        Size = UDim2.new(1, 0, 0, profileH), BackgroundTransparency = 1, Visible = showProfile, ZIndex = 2,
    }, sidebarHolder)
    if showProfile then
        local profInner = create("Frame", {
            Position = UDim2.fromOffset(8, 8), Size = UDim2.new(1, -16, 0, 40),
            BackgroundColor3 = T.Card, BorderSizePixel = 0, ClipsDescendants = true,
        }, sideProfile)
        corner(profInner, 8); stroke(profInner, T.Border, 1, 0.4)

        local avatar = create("ImageLabel", {
            AnchorPoint = Vector2.new(0, .5), Position = UDim2.new(0, 6, .5, 0),
            Size = UDim2.fromOffset(28, 28), BackgroundColor3 = T.Control, BorderSizePixel = 0,
        }, profInner)
        corner(avatar, 14)
        task.spawn(function()
            local ok, url = pcall(function()
                return Players:GetUserThumbnailAsync(player.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size100x100)
            end)
            if ok and url and avatar.Parent then avatar.Image = url end
        end)

        local dispLbl = label(profInner, player.DisplayName, 11, T.Text, true)
        dispLbl.Position = UDim2.fromOffset(40, 5); dispLbl.Size = UDim2.new(1, -46, 0, 14)
        local userLbl = label(profInner, "@" .. player.Name, 10, T.Dim, false)
        userLbl.Position = UDim2.fromOffset(40, 20); userLbl.Size = UDim2.new(1, -46, 0, 14)

        window._sideProfileInner = profInner
        window._sideProfileAvatar = avatar
        window._sideProfileDisp = dispLbl
        window._sideProfileUser = userLbl
    end

    local sidebar = create("ScrollingFrame", {
        Position = UDim2.fromOffset(0, profileH), Size = UDim2.new(1, 0, 1, -profileH),
        BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 2,
        ScrollBarThickness = 0, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(),
        ScrollingDirection = Enum.ScrollingDirection.Y,
    }, sidebarHolder)
    pad(sidebar, 8, 8, 6, 10)
    create("UIListLayout", {Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder}, sidebar)

    local separator = create("Frame", {
        Position = UDim2.new(0, sidebarW, 0, 0), Size = UDim2.new(0, 1, 1, 0),
        BackgroundColor3 = T.Divider, BorderSizePixel = 0,
    }, body)
    local pageArea = create("Frame", {
        Position = UDim2.new(0, sidebarW + 1, 0, 0), Size = UDim2.new(1, -(sidebarW + 1), 1, 0),
        BackgroundTransparency = 1, ClipsDescendants = true,
    }, body)

    ------------------------------------------------------------------
    -- Redesigned Toast / Notification Container
    ------------------------------------------------------------------
    local toasts = create("Frame", {
        AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 54),
        Size = UDim2.new(0, 300, 1, -70), BackgroundTransparency = 1, ZIndex = 60,
    }, gui)
    create("UIListLayout", {
        Padding = UDim.new(0, 7), SortOrder = Enum.SortOrder.LayoutOrder,
        VerticalAlignment = Enum.VerticalAlignment.Top,
        HorizontalAlignment = Enum.HorizontalAlignment.Right,
    }, toasts)
    connect(gui:GetPropertyChangedSignal("AbsoluteSize"), function()
        local width = gui.AbsoluteSize.X
        toasts.Size = UDim2.new(0, math.clamp(width - 24, 220, 300), 1, -70)
        toasts.Position = UDim2.new(1, -12, 0, 54)
    end)

    ------------------------------------------------------------------
    -- External Shortcuts Overlay (Draggable Floating Panel)
    ------------------------------------------------------------------
    local shortcutFrame = create("Frame", {
        Position = UDim2.fromOffset(18, 80), Size = UDim2.new(0, 168, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundColor3 = T.Sidebar, BorderSizePixel = 0,
        Visible = false, Active = true, ZIndex = 35,
    }, gui)
    corner(shortcutFrame, 10); stroke(shortcutFrame, T.Border, 1, 0.2)
    create("UIListLayout", {SortOrder = Enum.SortOrder.LayoutOrder}, shortcutFrame)

    local scHeader = create("TextButton", {
        Size = UDim2.new(1, 0, 0, 28), BackgroundTransparency = 1,
        Text = "", AutoButtonColor = false, LayoutOrder = 1,
    }, shortcutFrame)
    local scTitle = label(scHeader, "Shortcuts", 11, T.Dim, true)
    scTitle.Position = UDim2.fromOffset(10, 0); scTitle.Size = UDim2.new(1, -20, 1, 0)
    create("Frame", {
        Size = UDim2.new(1, 0, 0, 1), BackgroundColor3 = T.Divider, BorderSizePixel = 0, LayoutOrder = 2,
    }, shortcutFrame)
    local scList = create("Frame", {
        Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1, LayoutOrder = 3,
    }, shortcutFrame)
    pad(scList, 6, 6, 6, 6)
    create("UIListLayout", {Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder}, scList)

    local function updateShortcutVisibility()
        local count = 0
        for _ in pairs(window.Shortcuts) do count = count + 1 end
        shortcutFrame.Visible = count > 0
    end

    ------------------------------------------------------------------
    -- Layout
    ------------------------------------------------------------------
    local function layoutTab(tab)
        local icon = tab.Icon.Instance
        if compact then
            icon.AnchorPoint = Vector2.new(.5, .5); icon.Position = UDim2.new(.5, 0, .5, 0)
            tab.Caption.Visible = false
        else
            icon.AnchorPoint = Vector2.new(0, .5); icon.Position = UDim2.new(0, 12, .5, 0)
            tab.Caption.Visible = true
        end
        if tab.IsCustomLayout then return end
        tab.Right.Visible = twoCol
        tab.Left.Size = twoCol and UDim2.new(.5, -6, 0, 0) or UDim2.new(1, 0, 0, 0)
        tab.Right.Size = UDim2.new(.5, -6, 0, 0)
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
        root.Size = UDim2.fromOffset(W, H)
        body.Size = UDim2.fromOffset(W, H - HEADER)
        sidebarHolder.Size = UDim2.new(0, sidebarW, 1, 0)
        if showProfile and window._sideProfileInner then
            window._sideProfileDisp.Visible = not compact
            window._sideProfileUser.Visible = not compact
            if compact then
                window._sideProfileAvatar.Position = UDim2.new(.5, -14, .5, 0)
            else
                window._sideProfileAvatar.Position = UDim2.new(0, 6, .5, 0)
            end
        end
        separator.Position = UDim2.new(0, sidebarW, 0, 0)
        pageArea.Position = UDim2.new(0, sidebarW + 1, 0, 0)
        pageArea.Size = UDim2.new(1, -(sidebarW + 1), 1, 0)
        toasts.Size = UDim2.new(0, compact and 240 or 290, 1, -70)
        toasts.Position = UDim2.new(1, -12, 0, HEADER + 8)
        for _, tab in ipairs(window.Tabs) do layoutTab(tab) end
    end

    ------------------------------------------------------------------
    -- Drag terpusat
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
        end)
    end)

    -- Drag untuk Minimized Pill
    local miniPos = Vector2.new(20, 20)
    connect(miniPill.InputBegan, function(input)
        if not isPointer(input) then return end
        local startPointer, startMini, moved = input.Position, miniPos, false
        beginDrag(input, function(current)
            local delta = current.Position - startPointer
            if delta.Magnitude > 6 then moved = true end
            if moved then
                local vp = viewport()
                miniPos = Vector2.new(
                    math.clamp(startMini.X + delta.X, 4, vp.X - 176),
                    math.clamp(startMini.Y + delta.Y, 4, vp.Y - 42)
                )
                miniPill.Position = UDim2.fromOffset(miniPos.X, miniPos.Y)
            end
        end, function()
            if not moved then window:SetMinimized(false) end
        end)
    end)

    -- Drag untuk Shortcut Panel
    local scPos = Vector2.new(18, 80)
    connect(scHeader.InputBegan, function(input)
        if not isPointer(input) then return end
        local startPointer, startSc = input.Position, scPos
        beginDrag(input, function(current)
            local delta = current.Position - startPointer
            local vp = viewport()
            scPos = Vector2.new(
                math.clamp(startSc.X + delta.X, 4, vp.X - 172),
                math.clamp(startSc.Y + delta.Y, 4, vp.Y - 40)
            )
            shortcutFrame.Position = UDim2.fromOffset(scPos.X, scPos.Y)
        end)
    end)

    ------------------------------------------------------------------
    -- Blur, visibilitas, minimize, destroy, callbacks
    ------------------------------------------------------------------
    local blur
    local blurSize = options.Blur or 0
    local function updateBlur()
        if blurSize <= 0 then
            if blur then tween(blur, EASE, {Size = 0}) end
            return
        end
        if not blur then blur = create("BlurEffect", {Name = "ForktUIBlur", Size = 0}, Lighting) end
        tween(blur, EASE, {Size = (window.Visible and not window.Minimized) and blurSize or 0})
    end

    function window:SetBlur(size)
        blurSize = size or 0
        updateBlur()
    end

    function window:SetTitle(text)
        titleLbl.Text = text or ""
        miniText.Text = text or ""
    end

    function window:SetAuthor(text)
        local valid = text ~= nil and tostring(text) ~= ""
        authorLbl.Text = valid and ("by " .. tostring(text)) or ""
        authorLbl.Visible = valid
        titleLbl.Position = UDim2.fromOffset(0, valid and 6 or 0)
        titleLbl.Size = UDim2.new(0, 0, 0, valid and 18 or HEADER)
    end

    function window:OnOpen(cb) if type(cb) == "function" then table.insert(self._onOpen, cb) end end
    function window:OnClose(cb) if type(cb) == "function" then table.insert(self._onClose, cb) end end
    function window:OnDestroy(cb) if type(cb) == "function" then table.insert(self._onDestroy, cb) end end

    function window:SetVisible(state)
        state = state == true
        if self.Destroyed or self.Visible == state then return end
        self.Visible = state
        if state then
            if self.Minimized then
                miniPill.Visible = true
                tween(miniScale, POP, {Scale = 1})
            else
                root.Visible = true
                fxScale.Scale = .94
                tween(fxScale, POP, {Scale = 1})
            end
            for _, cb in ipairs(self._onOpen) do fire(cb) end
        else
            tween(fxScale, EASE, {Scale = .94})
            tween(miniScale, EASE, {Scale = .9})
            task.delay(EASE.Time, function()
                if not self.Visible and not self.Destroyed then
                    root.Visible = false
                    miniPill.Visible = false
                end
            end)
            for _, cb in ipairs(self._onClose) do fire(cb) end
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
        if state then
            tween(fxScale, EASE, {Scale = .88})
            task.delay(EASE.Time, function()
                if self.Minimized and not self.Destroyed then
                    root.Visible = false
                    if self.Visible then
                        miniPill.Position = UDim2.fromOffset(miniPos.X, miniPos.Y)
                        miniPill.Visible = true
                        miniScale.Scale = .85
                        tween(miniScale, POP, {Scale = 1})
                    end
                end
            end)
        else
            tween(miniScale, FAST, {Scale = .85})
            task.delay(FAST.Time, function()
                if not self.Minimized and not self.Destroyed then
                    miniPill.Visible = false
                    if self.Visible then
                        root.Visible = true
                        fxScale.Scale = .92
                        tween(fxScale, POP, {Scale = 1})
                    end
                end
            end)
        end
        updateBlur()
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
        for _, cb in ipairs(self._onDestroy) do fire(cb) end
        if instant then
            finish()
        else
            tween(fxScale, EASE, {Scale = .9})
            tween(miniScale, EASE, {Scale = .85})
            if blur then tween(blur, EASE, {Size = 0}) end
            task.delay(EASE.Time, finish)
        end
    end

    connect(minButton.Activated, function() window:SetMinimized(true) end)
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
    -- Redesigned Notify
    ------------------------------------------------------------------
    local toastCount = 0
    local activeToasts = {}
    function window:Notify(config)
        if self.Destroyed then return end
        config = config or {}
        toastCount = toastCount + 1
        local duration = tonumber(config.Duration) or 3.5

        -- Tentukan warna tipe notifikasi
        local kind = tostring(config.Type or config.Icon or "info"):lower()
        local accentColor = T.Info
        local glyphText = "i"
        if kind:find("succ") or kind:find("check") then
            accentColor = T.Success; glyphText = "✓"
        elseif kind:find("warn") or kind:find("alert") then
            accentColor = T.Warning; glyphText = "!"
        elseif kind:find("err") or kind:find("dang") or kind:find("x%-") then
            accentColor = T.Danger; glyphText = "×"
        end

        if #activeToasts >= 5 then
            local oldest = table.remove(activeToasts, 1)
            if oldest and oldest.Parent then oldest:Destroy() end
        end

        local slot = create("Frame", {
            Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1, LayoutOrder = toastCount,
        }, toasts)
        table.insert(activeToasts, slot)

        local card = create("Frame", {
            Position = UDim2.new(1, 320, 0, 0), Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundColor3 = T.Card, BorderSizePixel = 0, ClipsDescendants = true,
        }, slot)
        corner(card, 10)
        stroke(card, T.Border, 1, 0.25)

        -- Accent bar kiri (inset agar rapi dengan corner)
        local accentBar = create("Frame", {
            Position = UDim2.fromOffset(7, 10), Size = UDim2.new(0, 3, 1, -20),
            BackgroundColor3 = accentColor, BorderSizePixel = 0,
        }, card)
        corner(accentBar, 2)

        local inner = create("Frame", {
            Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -12, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1,
        }, card)
        pad(inner, 8, 10, 10, 14)

        -- Badge icon bulat
        local badge = create("Frame", {
            Size = UDim2.fromOffset(22, 22), BackgroundColor3 = accentColor,
            BackgroundTransparency = 0.82, BorderSizePixel = 0,
        }, inner)
        corner(badge, 11)
        stroke(badge, accentColor, 1, 0.4)
        local glyph = label(badge, glyphText, 12, accentColor, true)
        glyph.TextXAlignment = Enum.TextXAlignment.Center

        local textCol = create("Frame", {
            Position = UDim2.fromOffset(30, 0), Size = UDim2.new(1, -54, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1,
        }, inner)
        create("UIListLayout", {Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder}, textCol)

        create("TextLabel", {
            Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1, Font = Enum.Font.GothamBold,
            Text = tostring(config.Title or "ForktUI"), TextSize = 13, TextColor3 = T.Text,
            TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = 1,
        }, textCol)

        if config.Content and tostring(config.Content) ~= "" then
            create("TextLabel", {
                Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
                BackgroundTransparency = 1, Font = Enum.Font.GothamMedium,
                Text = tostring(config.Content), TextSize = 11.5, TextColor3 = T.Dim,
                TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = 2,
            }, textCol)
        end

        local closeToast = create("TextButton", {
            AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 0),
            Size = UDim2.fromOffset(20, 20), BackgroundTransparency = 1,
            Font = Enum.Font.GothamBold, Text = "×", TextSize = 14, TextColor3 = T.Muted,
            AutoButtonColor = false,
        }, inner)

        local barTrack = create("Frame", {
            AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 10, 1, -5),
            Size = UDim2.new(1, -20, 0, 2), BackgroundColor3 = T.Track, BorderSizePixel = 0,
        }, card)
        corner(barTrack, 1)
        local bar = create("Frame", {
            Size = UDim2.fromScale(1, 1), BackgroundColor3 = accentColor, BorderSizePixel = 0,
        }, barTrack)
        corner(bar, 1)

        local dismissed = false
        local function dismiss()
            if dismissed or window.Destroyed then return end
            dismissed = true
            tween(card, EASE, {Position = UDim2.new(1, 320, 0, 0)})
            task.delay(EASE.Time, function()
                for i, item in ipairs(activeToasts) do
                    if item == slot then table.remove(activeToasts, i) break end
                end
                if slot.Parent then slot:Destroy() end
            end)
        end
        connect(closeToast.Activated, dismiss)

        tween(card, POP, {Position = UDim2.new(0, 0, 0, 0)})
        tween(bar, TweenInfo.new(duration, Enum.EasingStyle.Linear), {Size = UDim2.new(0, 0, 1, 0)})
        task.delay(duration, dismiss)
        return {Dismiss = dismiss}
    end

    ------------------------------------------------------------------
    -- Shortcut Helper
    ------------------------------------------------------------------
    local function addExternalShortcut(id, labelText, getter, setter)
        if window.Shortcuts[id] then return window.Shortcuts[id] end
        local btn = create("TextButton", {
            Size = UDim2.new(1, 0, 0, 28), BackgroundColor3 = T.Control, BorderSizePixel = 0,
            Text = "", AutoButtonColor = false,
        }, scList)
        corner(btn, 6); stroke(btn, T.Border, 1, 0.35)
        local dot = create("Frame", {
            AnchorPoint = Vector2.new(0, .5), Position = UDim2.new(0, 8, .5, 0),
            Size = UDim2.fromOffset(8, 8), BorderSizePixel = 0,
            BackgroundColor3 = getter() and T.Success or T.Muted,
        }, btn)
        corner(dot, 4)
        local lbl = label(btn, labelText, 11, T.Text, true)
        lbl.Position = UDim2.fromOffset(22, 0); lbl.Size = UDim2.new(1, -28, 1, 0)

        local function sync()
            local on = getter() == true
            tween(dot, FAST, {BackgroundColor3 = on and T.Success or T.Muted})
            tween(btn, FAST, {BackgroundColor3 = on and T.Selected or T.Control})
        end
        connect(btn.Activated, function()
            setter(not getter())
            sync()
        end)
        local scObj = {Button = btn, Sync = sync, Remove = function()
            window.Shortcuts[id] = nil
            btn:Destroy()
            updateShortcutVisibility()
        end}
        window.Shortcuts[id] = scObj
        updateShortcutVisibility()
        sync()
        return scObj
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
            Size = UDim2.new(1, 0, 0, 36), BackgroundColor3 = T.Selected, BackgroundTransparency = 1,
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
        caption.Position = UDim2.new(0, 38, 0, 0); caption.Size = UDim2.new(1, -44, 1, 0)

        local page = create("CanvasGroup", {
            Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false, GroupTransparency = 1,
        }, pageArea)
        local scroll = create("ScrollingFrame", {
            Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0,
            ScrollBarThickness = 3, ScrollBarImageColor3 = T.Muted, ScrollBarImageTransparency = .2,
            VerticalScrollBarInset = Enum.ScrollBarInset.ScrollBar,
            AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(),
            ScrollingDirection = Enum.ScrollingDirection.Y,
            ElasticBehavior = Enum.ElasticBehavior.WhenScrollable,
        }, page)
        local contentWrap = create("Frame", {
            Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
        }, scroll)
        pad(contentWrap, 12, 14, 12, 14)
        create("UIListLayout", {Padding = UDim.new(0, 12), SortOrder = Enum.SortOrder.LayoutOrder}, contentWrap)

        local columns = create("Frame", {
            Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1, LayoutOrder = 2,
        }, contentWrap)
        create("UIListLayout", {
            FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 12),
            SortOrder = Enum.SortOrder.LayoutOrder, VerticalAlignment = Enum.VerticalAlignment.Top,
        }, columns)
        local function makeColumn(order)
            local column = create("Frame", {
                Size = UDim2.new(.5, -6, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
                BackgroundTransparency = 1, LayoutOrder = order,
            }, columns)
            pad(column, 1, 1, 1, 1)
            create("UIListLayout", {Padding = UDim.new(0, 12), SortOrder = Enum.SortOrder.LayoutOrder}, column)
            return column
        end
        local left, right = makeColumn(1), makeColumn(2)

        local tab = {
            Name = name, Button = button, Rail = rail, Icon = iconApi, Caption = caption,
            Page = page, Scroll = scroll, Content = contentWrap, Columns = columns, Left = left, Right = right,
            SectionList = {}, SectionCount = 0, Window = window, IsCustomLayout = false,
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
            create("UIListLayout", {Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder}, items)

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

            local function lockScroll(locked)
                scroll.ScrollingEnabled = not locked
            end

            local function flagKey(data, kind)
                if data.Flag and data.Flag ~= "" then return data.Flag end
                if window.AutoSave then
                    return tostring(tab.Name) .. "_" .. tostring(config.Title or "Sec") .. "_" .. tostring(data.Name or kind)
                end
                return nil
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
                    Font = Enum.Font.GothamMedium, Text = data.Text or data.Name or "Label", TextSize = data.TextSize or 12,
                    TextColor3 = typeof(data.Color) == "Color3" and data.Color or T.Dim,
                    TextWrapped = true, RichText = data.RichText == true,
                    TextXAlignment = Enum.TextXAlignment.Left,
                    LayoutOrder = elementOrder,
                }, items)
                pad(text, 2, 2, 4, 4)
                return {
                    Instance = text,
                    SetText = function(_, value) text.Text = tostring(value) end,
                    SetColor = function(_, col) if typeof(col) == "Color3" then text.TextColor3 = col end end,
                    SetRichText = function(_, enabled) text.RichText = enabled == true end,
                    Destroy = function() if text and text.Parent then text:Destroy() end end,
                }
            end

            -- Divider --------------------------------------------------
            function sectionObject:AddDivider(data)
                data = type(data) == "table" and data or {}
                elementOrder = elementOrder + 1
                local holder = create("Frame", {
                    Size = UDim2.new(1, 0, 0, data.Height or 12), BackgroundTransparency = 1,
                    LayoutOrder = elementOrder,
                }, items)
                local line = create("Frame", {
                    AnchorPoint = Vector2.new(0, .5), Position = UDim2.new(0, 2, .5, 0),
                    Size = UDim2.new(1, -4, 0, 1), BackgroundColor3 = data.Color or T.Divider,
                    BorderSizePixel = 0,
                }, holder)
                return {Instance = holder, Destroy = function() holder:Destroy() end}
            end

            -- Stat -----------------------------------------------------
            function sectionObject:AddStat(data)
                data = data or {}
                elementOrder = elementOrder + 1
                local row = create("Frame", {
                    Size = UDim2.new(1, 0, 0, 54), BackgroundColor3 = T.Card,
                    BorderSizePixel = 0, LayoutOrder = elementOrder,
                }, items)
                corner(row, 8); stroke(row, T.Border, 1, .45); pad(row, 10, 10, 6, 6)
                local title = label(row, data.Name or "Statistic", 11, T.Dim, false)
                title.Size = UDim2.new(1, 0, 0, 17)
                local value = label(row, tostring(data.Value == nil and "—" or data.Value), 18, data.Color or T.Text, true)
                value.Position = UDim2.fromOffset(0, 18); value.Size = UDim2.new(1, 0, 0, 25)
                return {
                    Instance = row,
                    SetValue = function(_, nextValue) value.Text = tostring(nextValue) end,
                    SetName = function(_, nextName) title.Text = tostring(nextName) end,
                    SetColor = function(_, nextColor) if typeof(nextColor) == "Color3" then value.TextColor3 = nextColor end end,
                    Destroy = function() row:Destroy() end,
                }
            end

            -- Progress -------------------------------------------------
            function sectionObject:AddProgress(data)
                data = data or {}
                elementOrder = elementOrder + 1
                local row = newRow(42)
                row.LayoutOrder = elementOrder
                local title = label(row, data.Name or "Progress", 12, T.Text, false)
                title.Position = UDim2.fromOffset(2, 0); title.Size = UDim2.new(1, -74, 0, 18)
                local valueLabel = label(row, "", 11, T.Dim, false)
                valueLabel.Position = UDim2.new(1, -70, 0, 0); valueLabel.Size = UDim2.fromOffset(68, 18)
                valueLabel.TextXAlignment = Enum.TextXAlignment.Right
                local track = create("Frame", {
                    Position = UDim2.fromOffset(2, 25), Size = UDim2.new(1, -4, 0, 7),
                    BackgroundColor3 = T.Track, BorderSizePixel = 0,
                }, row)
                corner(track, 4)
                local fill = create("Frame", {
                    Size = UDim2.new(0, 0, 1, 0), BackgroundColor3 = data.Color or T.Accent,
                    BorderSizePixel = 0,
                }, track)
                corner(fill, 4)
                local minimum, maximum = tonumber(data.Min) or 0, tonumber(data.Max) or 100
                if maximum <= minimum then maximum = minimum + 1 end
                local current = math.clamp(tonumber(data.Value) or minimum, minimum, maximum)
                local function render(instant)
                    local ratio = math.clamp((current - minimum) / (maximum - minimum), 0, 1)
                    valueLabel.Text = data.ShowPercent == false and tostring(current) or (tostring(math.floor(ratio * 100 + .5)) .. "%")
                    local goal = {Size = UDim2.new(ratio, 0, 1, 0)}
                    if instant then fill.Size = goal.Size else tween(fill, FAST, goal) end
                end
                render(true)
                return {
                    Instance = row,
                    SetValue = function(_, nextValue) current = math.clamp(tonumber(nextValue) or minimum, minimum, maximum); render(false) end,
                    SetColor = function(_, nextColor) if typeof(nextColor) == "Color3" then fill.BackgroundColor3 = nextColor end end,
                    Destroy = function() row:Destroy() end,
                }
            end

            -- Toggle (dengan dukungan External Shortcut) ---------------
            function sectionObject:AddToggle(data)
                data = data or {}
                local row = newRow(36)
                local hit = create("TextButton", {
                    Size = UDim2.new(1, -68, 1, 0), BackgroundTransparency = 1, Text = "", AutoButtonColor = false,
                }, row)
                local caption = label(row, data.Name or "Toggle", 13, T.Text, false)
                caption.Position = UDim2.fromOffset(2, 0); caption.Size = UDim2.new(1, -72, 1, 0)

                -- Tombol Pin Shortcut kecil di sebelah kiri switch
                local scBtn = create("TextButton", {
                    AnchorPoint = Vector2.new(1, .5), Position = UDim2.new(1, -44, .5, 0),
                    Size = UDim2.fromOffset(20, 20), BackgroundColor3 = T.Control,
                    BackgroundTransparency = 0.4, BorderSizePixel = 0,
                    Font = Enum.Font.GothamBold, Text = "⌘", TextSize = 11, TextColor3 = T.Muted,
                    AutoButtonColor = false,
                }, row)
                corner(scBtn, 5)

                local scStroke = stroke(scBtn, T.Border, 1, 0.7)

                local function updateScVisual(pinned)
                    if pinned then
                        scBtn.TextColor3 = T.Accent
                        scBtn.BackgroundColor3 = T.Accent
                        scBtn.BackgroundTransparency = 0.82
                        scStroke.Color = T.Accent
                        scStroke.Transparency = 0.35
                    else
                        scBtn.TextColor3 = T.Muted
                        scBtn.BackgroundColor3 = T.Control
                        scBtn.BackgroundTransparency = 0.4
                        scStroke.Color = T.Border
                        scStroke.Transparency = 0.7
                    end
                end

                local switch = buildSwitch(row, data.Default == true, T)
                local value = data.Default == true
                local scId = tostring(tab.Name) .. "_" .. tostring(data.Name or elementOrder)
                local scHandle = nil

                local function set(newValue, silent)
                    newValue = newValue == true
                    if newValue == value then return end
                    value = newValue
                    switch.Set(value)
                    if scHandle then scHandle.Sync() end
                    if not silent then
                        fire(data.Callback, value)
                        scheduleAutoSave()
                    end
                end

                local function toggleShortcut(force, silent)
                    local want = (force ~= nil) and (force == true) or (scHandle == nil)
                    if want and not scHandle then
                        scHandle = addExternalShortcut(scId, data.Name or "Toggle", function() return value end, function(v) set(v) end)
                        updateScVisual(true)
                        if not silent then scheduleAutoSave() end
                    elseif not want and scHandle then
                        scHandle.Remove()
                        scHandle = nil
                        updateScVisual(false)
                        if not silent then scheduleAutoSave() end
                    end
                end

                connect(hit.Activated, function() set(not value) end)
                connect(switch.Instance.InputBegan, function(inp)
                    if isPointer(inp) then set(not value) end
                end)
                connect(scBtn.Activated, function() toggleShortcut() end)

                if data.Shortcut == true then toggleShortcut(true, true) end

                local flag = flagKey(data, "Toggle")
                if flag then
                    window:RegisterFlag(flag, function() return value end, function(v, silent) set(v, silent) end, value)
                    window:RegisterFlag("__sc_" .. flag, function() return scHandle ~= nil end, function(v) toggleShortcut(v == true, true) end, data.Shortcut == true)
                end

                return {
                    Instance = row,
                    Set = set,
                    Get = function() return value end,
                    SetShortcut = toggleShortcut,
                }
            end

            -- Button ---------------------------------------------------
            function sectionObject:AddButton(data)
                data = data or {}
                local row = newRow(38)
                local button = create("TextButton", {
                    AnchorPoint = Vector2.new(0, .5), Position = UDim2.new(0, 0, .5, 0), Size = UDim2.new(1, 0, 0, 30),
                    BackgroundColor3 = T.Control,
                    BorderSizePixel = 0, Text = data.Name or "Button",
                    Font = Enum.Font.GothamBold, TextSize = 13,
                    TextColor3 = typeof(data.Color) == "Color3" and data.Color or T.Text, AutoButtonColor = false,
                }, row)
                corner(button, 7)
                local buttonStroke = stroke(button, typeof(data.Color) == "Color3" and data.Color or T.Border, 1, .48)
                local press = create("UIScale", {Scale = 1}, button)
                local baseColor = T.Control
                connect(button.MouseEnter, function()
                    tween(button, FAST, {BackgroundColor3 = T.ControlHover})
                    tween(buttonStroke, FAST, {Transparency = .18})
                end)
                connect(button.MouseLeave, function()
                    tween(button, FAST, {BackgroundColor3 = baseColor})
                    tween(buttonStroke, FAST, {Transparency = .48})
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
                local minimum, maximum = tonumber(data.Min) or 0, tonumber(data.Max) or 100
                if maximum < minimum then minimum, maximum = maximum, minimum end
                local increment = math.abs(tonumber(data.Increment) or 1)
                if increment < 0.000001 then increment = 1 end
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
                caption.Position = UDim2.fromOffset(2, 2); caption.Size = UDim2.new(1, -86, 0, 22)
                local valueText = label(row, "", 12, T.Dim, false)
                valueText.Position = UDim2.new(1, -84, 0, 2); valueText.Size = UDim2.fromOffset(82, 22)
                valueText.TextXAlignment = Enum.TextXAlignment.Right

                local track = create("Frame", {
                    Position = UDim2.fromOffset(9, 35), Size = UDim2.new(1, -18, 0, 6),
                    BackgroundColor3 = T.Track, BorderSizePixel = 0,
                }, row)
                corner(track, 3)
                local fill = create("Frame", {BackgroundColor3 = T.Accent, BorderSizePixel = 0, Size = UDim2.new(0, 0, 1, 0)}, track)
                corner(fill, 3)
                local knob = create("Frame", {
                    AnchorPoint = Vector2.new(.5, .5), Size = UDim2.fromOffset(14, 14),
                    BackgroundColor3 = T.Text, BorderSizePixel = 0, ZIndex = 2,
                }, track)
                corner(knob, 7)
                local hit = create("TextButton", {
                    Position = UDim2.fromOffset(0, 22), Size = UDim2.new(1, 0, 0, 28), BackgroundTransparency = 1,
                    Text = "", AutoButtonColor = false, ZIndex = 3,
                }, row)

                local function percent(value)
                    if maximum == minimum then return 0 end
                    return math.clamp((value - minimum) / (maximum - minimum), 0, 1)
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
                    if not silent then
                        fire(data.Callback, current)
                        scheduleAutoSave()
                    end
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

                local flag = flagKey(data, "Slider")
                if flag then
                    window:RegisterFlag(flag, function() return current end, function(v, silent) setValue(v, EASE, silent) end, current)
                end

                return {
                    Instance = row, Get = function() return current end,
                    Set = function(value, silent) setValue(value, EASE, silent) end,
                }
            end

            -- Range slider (Fixed dual-handle left & right logic) -------
            function sectionObject:AddRangeSlider(data)
                data = data or {}
                local minimum, maximum = tonumber(data.Min) or 0, tonumber(data.Max) or 100
                if maximum < minimum then minimum, maximum = maximum, minimum end
                local increment = math.abs(tonumber(data.Increment) or 1)
                if increment < 0.000001 then increment = 1 end
                local decimals = countDecimals(increment)
                local suffix = data.Suffix or ""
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
                caption.Position = UDim2.fromOffset(2, 2); caption.Size = UDim2.new(1, -110, 0, 22)
                local valueText = label(row, "", 12, T.Dim, false)
                valueText.Position = UDim2.new(1, -108, 0, 2); valueText.Size = UDim2.fromOffset(106, 22)
                valueText.TextXAlignment = Enum.TextXAlignment.Right

                local track = create("Frame", {
                    Position = UDim2.fromOffset(9, 35), Size = UDim2.new(1, -18, 0, 6),
                    BackgroundColor3 = T.Track, BorderSizePixel = 0,
                }, row)
                corner(track, 3)
                local fill = create("Frame", {BackgroundColor3 = T.Accent, BorderSizePixel = 0, ZIndex = 1}, track)
                corner(fill, 3)

                local function makeKnob()
                    local knob = create("Frame", {
                        AnchorPoint = Vector2.new(.5, .5), Size = UDim2.fromOffset(14, 14),
                        BackgroundColor3 = T.Text, BorderSizePixel = 0, ZIndex = 2,
                    }, track)
                    corner(knob, 7)
                    stroke(knob, T.Background, 1.5, 0)
                    return knob
                end
                local lowKnob, highKnob = makeKnob(), makeKnob()
                local hit = create("TextButton", {
                    Position = UDim2.fromOffset(0, 22), Size = UDim2.new(1, 0, 0, 28), BackgroundTransparency = 1,
                    Text = "", AutoButtonColor = false, ZIndex = 4,
                }, row)

                local function percent(value)
                    if maximum == minimum then return 0 end
                    return math.clamp((value - minimum) / (maximum - minimum), 0, 1)
                end
                local function render(info)
                    local lp, hp = percent(low), percent(high)
                    valueText.Text = tostring(low) .. suffix .. " - " .. tostring(high) .. suffix
                    tween(lowKnob, info, {Position = UDim2.new(lp, 0, .5, 0)})
                    tween(highKnob, info, {Position = UDim2.new(hp, 0, .5, 0)})
                    tween(fill, info, {Position = UDim2.new(lp, 0, 0, 0), Size = UDim2.new(math.max(0, hp - lp), 0, 1, 0)})
                end
                local function setRange(newLow, newHigh, info, silent)
                    newLow, newHigh = snap(newLow), snap(newHigh)
                    if newLow > newHigh then newLow, newHigh = newHigh, newLow end
                    if newLow == low and newHigh == high then return end
                    low, high = newLow, newHigh
                    render(info or EASE)
                    if not silent then
                        fire(data.Callback, low, high)
                        scheduleAutoSave()
                    end
                end
                local function valueFromInput(input)
                    local p = math.clamp((input.Position.X - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1), 0, 1)
                    return minimum + (maximum - minimum) * p
                end

                connect(hit.InputBegan, function(input)
                    if not isPointer(input) then return end
                    local raw = valueFromInput(input)
                    local distLow = math.abs(raw - low)
                    local distHigh = math.abs(raw - high)
                    local activeKnob
                    if low == high then
                        activeKnob = nil -- tentukan berdasarkan arah drag pertama
                    elseif distLow <= distHigh then
                        activeKnob = "low"
                    else
                        activeKnob = "high"
                    end

                    local function applyMove(source, info)
                        local value = valueFromInput(source)
                        if not activeKnob then
                            if value < low then activeKnob = "low"
                            elseif value > high then activeKnob = "high"
                            else return end
                            local k = activeKnob == "low" and lowKnob or highKnob
                            k.ZIndex = 3
                            tween(k, FAST, {Size = UDim2.fromOffset(18, 18)})
                        end
                        if activeKnob == "low" then
                            setRange(math.clamp(value, minimum, high), high, info)
                        else
                            setRange(low, math.clamp(value, low, maximum), info)
                        end
                    end

                    lockScroll(true)
                    if activeKnob then
                        local k = activeKnob == "low" and lowKnob or highKnob
                        local other = activeKnob == "low" and highKnob or lowKnob
                        k.ZIndex = 3; other.ZIndex = 2
                        tween(k, FAST, {Size = UDim2.fromOffset(18, 18)})
                        applyMove(input, FAST)
                    end
                    beginDrag(input, function(moving) applyMove(moving, SLIDE) end, function()
                        lockScroll(false)
                        tween(lowKnob, FAST, {Size = UDim2.fromOffset(14, 14)})
                        tween(highKnob, FAST, {Size = UDim2.fromOffset(14, 14)})
                    end)
                end)

                valueText.Text = tostring(low) .. suffix .. " - " .. tostring(high) .. suffix
                local lp, hp = percent(low), percent(high)
                lowKnob.Position = UDim2.new(lp, 0, .5, 0)
                highKnob.Position = UDim2.new(hp, 0, .5, 0)
                fill.Position = UDim2.new(lp, 0, 0, 0); fill.Size = UDim2.new(math.max(0, hp - lp), 0, 1, 0)

                local flag = flagKey(data, "Range")
                if flag then
                    window:RegisterFlag(flag, function() return {Low = low, High = high} end, function(v, silent)
                        if type(v) == "table" then setRange(v.Low or v[1] or low, v.High or v[2] or high, EASE, silent) end
                    end, {Low = low, High = high})
                end

                return {
                    Instance = row, Get = function() return low, high end,
                    Set = function(newLow, newHigh, silent)
                        if type(newLow) == "table" then newHigh = newLow.High or newLow[2]; newLow = newLow.Low or newLow[1] end
                        setRange(newLow, newHigh, EASE, silent)
                    end,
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
                    return math.max(28, math.min(#choices, MAX_VISIBLE) * OPTION_H + 8)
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
                    if not silent then
                        fire(data.Callback, value)
                        scheduleAutoSave()
                    end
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

                local flag = flagKey(data, "Dropdown")
                if flag then
                    window:RegisterFlag(flag, function() return selected end, function(v, silent) setValue(v, silent) end, selected)
                end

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

            -- Input / TextBox ------------------------------------------
            function sectionObject:AddInput(data)
                data = data or {}
                local row = newRow(58)
                local caption = label(row, data.Name or "Input", 12, T.Dim, false)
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
                    Text = tostring(data.Default or ""), ClearTextOnFocus = data.ClearTextOnFocus == true,
                    TextXAlignment = Enum.TextXAlignment.Left,
                }, frame)
                connect(input.Focused, function() tween(frameStroke, FAST, {Color = T.Accent}) end)
                connect(input.FocusLost, function(enterPressed)
                    tween(frameStroke, FAST, {Color = T.Border})
                    if data.Numeric then
                        local num = tonumber(input.Text)
                        if not num then input.Text = "" end
                    end
                    if enterPressed or data.CallbackOnBlur ~= false then
                        fire(data.Callback, input.Text)
                        scheduleAutoSave()
                    end
                end)

                local flag = flagKey(data, "Input")
                if flag then
                    window:RegisterFlag(flag, function() return input.Text end, function(v, silent)
                        input.Text = tostring(v or "")
                        if not silent then fire(data.Callback, input.Text) end
                    end, input.Text)
                end

                return {
                    Instance = row,
                    Get = function() return input.Text end,
                    Set = function(value, silent)
                        input.Text = tostring(value or "")
                        if not silent then fire(data.Callback, input.Text) end
                    end,
                }
            end
            sectionObject.AddTextBox = sectionObject.AddInput

            -- Keybind --------------------------------------------------
            function sectionObject:AddKeybind(data)
                data = data or {}
                local currentKey = tostring(data.Default or "None")
                local listening = false

                local row = newRow(36)
                local caption = label(row, data.Name or "Keybind", 13, T.Text, false)
                caption.Position = UDim2.fromOffset(2, 0); caption.Size = UDim2.new(1, -96, 1, 0)

                local pill = create("TextButton", {
                    AnchorPoint = Vector2.new(1, .5), Position = UDim2.new(1, 0, .5, 0),
                    Size = UDim2.fromOffset(84, 26), BackgroundColor3 = T.Control, BorderSizePixel = 0,
                    Font = Enum.Font.GothamBold, Text = currentKey, TextSize = 11, TextColor3 = T.Text,
                    AutoButtonColor = false,
                }, row)
                corner(pill, 6)
                local pillStroke = stroke(pill, T.Border, 1, 0.25)

                local function setKey(val, silent)
                    if typeof(val) == "EnumItem" then val = val.Name end
                    currentKey = tostring(val or "None")
                    pill.Text = currentKey
                    if not silent then
                        fire(data.Callback, currentKey)
                        scheduleAutoSave()
                    end
                end

                connect(pill.Activated, function()
                    listening = true
                    pill.Text = "..."
                    tween(pillStroke, FAST, {Color = T.Accent})
                end)

                connect(UserInputService.InputBegan, function(inp, processed)
                    if listening then
                        if inp.UserInputType == Enum.UserInputType.Keyboard then
                            listening = false
                            tween(pillStroke, FAST, {Color = T.Border})
                            if inp.KeyCode == Enum.KeyCode.Escape or inp.KeyCode == Enum.KeyCode.Backspace then
                                setKey("None")
                            else
                                setKey(inp.KeyCode.Name)
                            end
                        end
                        return
                    end
                    if not processed and currentKey ~= "None" and inp.UserInputType == Enum.UserInputType.Keyboard then
                        if inp.KeyCode.Name == currentKey then
                            fire(data.OnPress, currentKey)
                        end
                    end
                end)

                local flag = flagKey(data, "Keybind")
                if flag then
                    window:RegisterFlag(flag, function() return currentKey end, function(v, silent) setKey(v, silent) end, currentKey)
                end

                return {
                    Instance = row,
                    Get = function() return currentKey end,
                    Set = setKey,
                }
            end

            -- ColorPicker (Expandable HSV Picker) ----------------------
            function sectionObject:AddColorPicker(data)
                data = data or {}
                local current = typeof(data.Default) == "Color3" and data.Default or Color3.fromRGB(255, 255, 255)
                local h, s, v = current:ToHSV()
                local CLOSED_H, OPEN_H = 36, 178
                local isOpen = false

                local holder = newRow(CLOSED_H)
                holder.ClipsDescendants = true

                local topRow = create("TextButton", {
                    Size = UDim2.new(1, 0, 0, CLOSED_H), BackgroundTransparency = 1, Text = "", AutoButtonColor = false,
                }, holder)
                local caption = label(topRow, data.Name or "Color", 13, T.Text, false)
                caption.Position = UDim2.fromOffset(2, 0); caption.Size = UDim2.new(1, -90, 1, 0)

                local hexLbl = label(topRow, colorToHex(current), 11, T.Dim, false)
                hexLbl.Position = UDim2.new(1, -94, 0, 0); hexLbl.Size = UDim2.fromOffset(56, CLOSED_H)
                hexLbl.TextXAlignment = Enum.TextXAlignment.Right

                local swatch = create("Frame", {
                    AnchorPoint = Vector2.new(1, .5), Position = UDim2.new(1, 0, .5, 0),
                    Size = UDim2.fromOffset(30, 18), BackgroundColor3 = current, BorderSizePixel = 0,
                }, topRow)
                corner(swatch, 5); stroke(swatch, T.Border, 1, 0.2)

                -- Picker Body
                local pickerBody = create("Frame", {
                    Position = UDim2.fromOffset(0, CLOSED_H + 2), Size = UDim2.new(1, 0, 0, OPEN_H - CLOSED_H - 4),
                    BackgroundColor3 = T.Control, BorderSizePixel = 0,
                }, holder)
                corner(pickerBody, 8); stroke(pickerBody, T.Border, 1, 0.3)

                -- SV Canvas
                local svBox = create("Frame", {
                    Position = UDim2.fromOffset(8, 8), Size = UDim2.new(1, -40, 0, 96),
                    BackgroundColor3 = Color3.fromHSV(h, 1, 1), BorderSizePixel = 0, ClipsDescendants = true,
                }, pickerBody)
                corner(svBox, 6)
                local satGrad = create("Frame", {Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0}, svBox)
                create("UIGradient", {
                    Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1)}),
                }, satGrad)
                local valGrad = create("Frame", {Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, ZIndex = 2}, svBox)
                create("UIGradient", {
                    Rotation = 90,
                    Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0)}),
                }, valGrad)
                local svCursor = create("Frame", {
                    AnchorPoint = Vector2.new(.5, .5), Position = UDim2.new(s, 0, 1 - v, 0),
                    Size = UDim2.fromOffset(10, 10), BackgroundTransparency = 1, ZIndex = 3,
                }, svBox)
                corner(svCursor, 5); stroke(svCursor, Color3.new(1, 1, 1), 1.5, 0)

                -- Hue Bar
                local hueBar = create("Frame", {
                    AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 8),
                    Size = UDim2.fromOffset(18, 96), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0,
                }, pickerBody)
                corner(hueBar, 5)
                create("UIGradient", {
                    Rotation = 90,
                    Color = ColorSequence.new({
                        ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 0, 0)),
                        ColorSequenceKeypoint.new(0.17, Color3.fromRGB(255, 255, 0)),
                        ColorSequenceKeypoint.new(0.33, Color3.fromRGB(0, 255, 0)),
                        ColorSequenceKeypoint.new(0.5, Color3.fromRGB(0, 255, 255)),
                        ColorSequenceKeypoint.new(0.67, Color3.fromRGB(0, 0, 255)),
                        ColorSequenceKeypoint.new(0.83, Color3.fromRGB(255, 0, 255)),
                        ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 0, 0)),
                    }),
                }, hueBar)
                local hueCursor = create("Frame", {
                    AnchorPoint = Vector2.new(.5, .5), Position = UDim2.new(.5, 0, h, 0),
                    Size = UDim2.new(1, 4, 0, 4), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0,
                }, hueBar)
                corner(hueCursor, 2)

                -- Hex Box
                local hexBox = create("TextBox", {
                    Position = UDim2.fromOffset(8, 110), Size = UDim2.new(1, -16, 0, 22),
                    BackgroundColor3 = T.Sidebar, BorderSizePixel = 0, Font = Enum.Font.GothamMedium,
                    Text = colorToHex(current), TextSize = 11, TextColor3 = T.Text, ClearTextOnFocus = false,
                }, pickerBody)
                corner(hexBox, 5); stroke(hexBox, T.Border, 1, 0.35)

                local function applyHSV(silent)
                    current = Color3.fromHSV(h, s, v)
                    svBox.BackgroundColor3 = Color3.fromHSV(h, 1, 1)
                    svCursor.Position = UDim2.new(s, 0, 1 - v, 0)
                    hueCursor.Position = UDim2.new(.5, 0, h, 0)
                    swatch.BackgroundColor3 = current
                    local hex = colorToHex(current)
                    hexLbl.Text = hex
                    hexBox.Text = hex
                    if not silent then
                        fire(data.Callback, current)
                        scheduleAutoSave()
                    end
                end

                local function updateSV(inp)
                    s = math.clamp((inp.Position.X - svBox.AbsolutePosition.X) / math.max(svBox.AbsoluteSize.X, 1), 0, 1)
                    v = 1 - math.clamp((inp.Position.Y - svBox.AbsolutePosition.Y) / math.max(svBox.AbsoluteSize.Y, 1), 0, 1)
                    applyHSV()
                end
                local function updateHue(inp)
                    h = math.clamp((inp.Position.Y - hueBar.AbsolutePosition.Y) / math.max(hueBar.AbsoluteSize.Y, 1), 0, 1)
                    applyHSV()
                end

                connect(svBox.InputBegan, function(inp)
                    if not isPointer(inp) then return end
                    lockScroll(true)
                    updateSV(inp)
                    beginDrag(inp, updateSV, function() lockScroll(false) end)
                end)
                connect(hueBar.InputBegan, function(inp)
                    if not isPointer(inp) then return end
                    lockScroll(true)
                    updateHue(inp)
                    beginDrag(inp, updateHue, function() lockScroll(false) end)
                end)
                connect(hexBox.FocusLost, function()
                    local parsed = hexToColor(hexBox.Text)
                    if parsed then
                        h, s, v = parsed:ToHSV()
                        applyHSV()
                    else
                        hexBox.Text = colorToHex(current)
                    end
                end)
                connect(topRow.Activated, function()
                    isOpen = not isOpen
                    tween(holder, DROP, {Size = UDim2.new(1, 0, 0, isOpen and OPEN_H or CLOSED_H)})
                end)

                local flag = flagKey(data, "Color")
                if flag then
                    window:RegisterFlag(flag, function() return current end, function(col, silent)
                        if typeof(col) == "Color3" then
                            h, s, v = col:ToHSV()
                            applyHSV(silent)
                        end
                    end, current)
                end

                return {
                    Instance = holder,
                    Get = function() return current end,
                    Set = function(col, silent)
                        if typeof(col) == "Color3" then
                            h, s, v = col:ToHSV()
                            applyHSV(silent)
                        end
                    end,
                }
            end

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
    -- Built-in Dashboard / Home Tab (Horizontal Profile + Grid Cards)
    ------------------------------------------------------------------
    function window:AddHomeTab(config)
        config = config or {}
        local tab = self:AddTab(config.Title or "Home", config.Icon or "home")
        tab.Columns.LayoutOrder = 2

        local container = create("Frame", {
            Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1, LayoutOrder = 1,
        }, tab.Content)
        pad(container, 1, 1, 1, 0)
        create("UIListLayout", {Padding = UDim.new(0, 12), SortOrder = Enum.SortOrder.LayoutOrder}, container)

        local execName = detectExecutor()
        local gameName = "Roblox Experience"
        task.spawn(function()
            local ok, info = pcall(function() return MarketplaceService:GetProductInfo(game.PlaceId) end)
            if ok and info and info.Name then
                gameName = info.Name
                if tab._bannerSub then
                    tab._bannerSub.Text = "Hallo, " .. player.DisplayName .. "  •  " .. execName .. "  •  " .. gameName
                end
                if tab._gameVal then tab._gameVal.Text = gameName end
            end
        end)

        -- 1. Horizontal User Profile Card
        local banner = create("Frame", {
            Size = UDim2.new(1, 0, 0, 74), BackgroundColor3 = T.Card, BorderSizePixel = 0, LayoutOrder = 1,
        }, container)
        corner(banner, 10); stroke(banner, T.Border, 1, 0.25)

        local avatar = create("ImageLabel", {
            AnchorPoint = Vector2.new(0, .5), Position = UDim2.new(0, 14, .5, 0),
            Size = UDim2.fromOffset(48, 48), BackgroundColor3 = T.Control, BorderSizePixel = 0,
        }, banner)
        corner(avatar, 24); stroke(avatar, T.Accent, 1.5, 0.4)
        task.spawn(function()
            local ok, url = pcall(function()
                return Players:GetUserThumbnailAsync(player.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size150x150)
            end)
            if ok and url and avatar.Parent then avatar.Image = url end
        end)

        local bannerTitle = label(banner, "Hallo, " .. player.DisplayName, 16, T.Text, true)
        bannerTitle.Position = UDim2.fromOffset(74, 14); bannerTitle.Size = UDim2.new(1, -86, 0, 22)

        local bannerSub = label(banner, "Hallo, " .. player.DisplayName .. "  •  " .. execName .. "  •  " .. gameName, 12, T.Dim, false)
        bannerSub.Position = UDim2.fromOffset(74, 38); bannerSub.Size = UDim2.new(1, -86, 0, 18)
        tab._bannerSub = bannerSub

        -- 2. Grid Layout Cards (Discord, FPS, Ping, Executor, Game, Region)
        local grid = create("Frame", {
            Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1, LayoutOrder = 2,
        }, container)
        local gridLayout = create("UIGridLayout", {
            CellPadding = UDim2.fromOffset(10, 10),
            CellSize = UDim2.new(0.5, -5, 0, 74),
            SortOrder = Enum.SortOrder.LayoutOrder,
        }, grid)

        local cardOrder = 0
        local function makeCard(titleTxt, initialVal, subTxt, accentCol, onClick)
            cardOrder = cardOrder + 1
            local card = create("TextButton", {
                BackgroundColor3 = T.Card, BorderSizePixel = 0, Text = "",
                AutoButtonColor = false, ClipsDescendants = true, LayoutOrder = cardOrder,
            }, grid)
            corner(card, 10); stroke(card, T.Border, 1, 0.3)
            local topBar = create("Frame", {
                Position = UDim2.fromOffset(10, 0), Size = UDim2.new(1, -20, 0, 2),
                BackgroundColor3 = accentCol or T.Accent,
                BackgroundTransparency = 0.25, BorderSizePixel = 0,
            }, card)
            corner(topBar, 1)

            local tLbl = label(card, titleTxt, 11, T.Dim, true)
            tLbl.Position = UDim2.fromOffset(12, 8); tLbl.Size = UDim2.new(1, -24, 0, 16)
            local vLbl = label(card, initialVal, 15, T.Text, true)
            vLbl.Position = UDim2.fromOffset(12, 26); vLbl.Size = UDim2.new(1, -24, 0, 22)
            local sLbl = label(card, subTxt or "", 10.5, T.Muted, false)
            sLbl.Position = UDim2.fromOffset(12, 49); sLbl.Size = UDim2.new(1, -24, 0, 16)

            if onClick then
                connect(card.MouseEnter, function() tween(card, FAST, {BackgroundColor3 = T.Control}) end)
                connect(card.MouseLeave, function() tween(card, FAST, {BackgroundColor3 = T.Card}) end)
                connect(card.Activated, onClick)
            end
            return vLbl, sLbl
        end

        -- Card 1: Discord Server (Realtime Member Count)
        local inviteLink = tostring(config.DiscordInvite or "https://discord.gg/wCVUTHgsQV")
        local inviteCode = inviteLink:match("discord%.gg/([%w%-]+)") or inviteLink:match("invite/([%w%-]+)") or inviteLink
        local dcVal, dcSub = makeCard("Discord Server", "Loading...", "Tap to copy invite", Color3.fromRGB(88, 101, 242), function()
            if type(setclipboard) == "function" then
                pcall(setclipboard, inviteLink)
                window:Notify({Title = "Discord", Content = "Invite link disalin: " .. inviteLink, Type = "success"})
            end
        end)

        -- Card 2: FPS Realtime
        local fpsVal, fpsSub = makeCard("FPS Realtime", "-- FPS", "Render frame rate", T.Success)
        -- Card 3: Ping Realtime
        local pingVal, pingSub = makeCard("Ping Realtime", "-- ms", "Network latency", T.Info)
        -- Card 4: Executor
        local _, _ = makeCard("Executor", execName, "Active environment", T.Accent)
        -- Card 5: Game
        local gameVal, _ = makeCard("Game", gameName, "PlaceId: " .. tostring(game.PlaceId), T.Warning)
        tab._gameVal = gameVal
        -- Card 6: Server Region
        local regionVal, regionSub = makeCard("Server Region", "Detecting...", "JobId: " .. tostring(game.JobId):sub(1, 8), T.Dim)

        -- Fetch Discord Realtime Members
        task.spawn(function()
            local function fetchDiscord()
                local ok, res = pcall(function()
                    return game:HttpGet("https://discord.com/api/v9/invites/" .. inviteCode .. "?with_counts=true")
                end)
                if ok and res then
                    local okJ, data = pcall(function() return HttpService:JSONDecode(res) end)
                    if okJ and type(data) == "table" then
                        local members = data.approximate_member_count or 0
                        local online = data.approximate_presence_count or 0
                        local guildName = (data.guild and data.guild.name) or "Discord"
                        dcVal.Text = tostring(members) .. " Members"
                        dcSub.Text = guildName .. " • " .. tostring(online) .. " Online"
                        return
                    end
                end
                dcVal.Text = "Invite Ready"
                dcSub.Text = inviteCode
            end
            fetchDiscord()
            while not window.Destroyed do
                task.wait(30)
                if not window.Destroyed then fetchDiscord() end
            end
        end)

        -- Detect Server Region
        task.spawn(function()
            local region = "Unknown"
            pcall(function()
                local country = LocalizationService:GetCountryRegionForPlayerAsync(player)
                if country and country ~= "" then region = country end
            end)
            regionVal.Text = region
            regionSub.Text = "Players: " .. tostring(#Players:GetPlayers()) .. "/" .. tostring(Players.MaxPlayers)
        end)

        -- Realtime FPS & Ping loop
        local frames = 0
        local lastTick = os.clock()
        connect(RunService.RenderStepped, function()
            if window.Destroyed then return end
            frames = frames + 1
            local now = os.clock()
            if now - lastTick >= 0.5 then
                local fps = math.floor(frames / (now - lastTick) + 0.5)
                frames = 0
                lastTick = now
                fpsVal.Text = tostring(fps) .. " FPS"
                fpsSub.Text = fps >= 50 and "Smooth" or (fps >= 30 and "Moderate" or "Low FPS")

                local ping = 0
                pcall(function()
                    ping = math.floor(Stats.Network.ServerStatsItem["Data Ping"]:GetValue() + 0.5)
                end)
                pingVal.Text = tostring(ping) .. " ms"
                pingSub.Text = ping <= 80 and "Excellent" or (ping <= 160 and "Good" or "High Latency")
            end
        end)

        -- Responsive grid columns
        local function updateGrid()
            local w = grid.AbsoluteSize.X
            if w <= 0 then return end
            local cols = w >= 460 and 3 or (w >= 260 and 2 or 1)
            local gap = 10 * (cols - 1)
            gridLayout.CellSize = UDim2.new(1 / cols, -math.ceil(gap / cols) - 1, 0, 74)
        end
        connect(grid:GetPropertyChangedSignal("AbsoluteSize"), updateGrid)
        task.defer(updateGrid)

        return tab
    end

    function window:ExportConfig()
        return HttpService:JSONEncode(collectConfigData())
    end

    function window:ImportConfig(jsonStr, quiet)
        if type(jsonStr) ~= "string" or jsonStr:gsub("%s+", "") == "" then
            if not quiet then window:Notify({Title = "Config", Content = "JSON config kosong.", Type = "warning"}) end
            return false
        end
        local ok, decoded = pcall(function() return HttpService:JSONDecode(jsonStr) end)
        if not ok or type(decoded) ~= "table" then
            if not quiet then window:Notify({Title = "Config Error", Content = "Format JSON tidak valid.", Type = "error"}) end
            return false
        end
        applyConfigData(decoded, false)
        if window.AutoSave then scheduleAutoSave() end
        if not quiet then window:Notify({Title = "Config Imported", Content = "Flag config berhasil diterapkan.", Type = "success"}) end
        return true
    end

    ------------------------------------------------------------------
    -- Built-in Config Manager Section Helper
    ------------------------------------------------------------------
    function window:AddConfigSection(tab, column)
        local sec = tab:AddSection({
            Column = column or "Right",
            Title = "Config Manager",
            Description = "Create, select, load, copy/paste & auto-save",
        })
        local configName = ""
        local selectedConfig = nil
        local pastedJson = ""

        sec:AddInput({
            Name = "Config Name",
            Placeholder = "e.g. Legit, Rage...",
            Callback = function(txt) configName = txt end,
        })

        local dropdown = sec:AddDropdown({
            Name = "Saved Configs",
            Options = window:GetConfigs(),
            Callback = function(val) selectedConfig = val end,
        })

        local function refresh()
            local list = window:GetConfigs()
            dropdown.SetOptions(list, list[1])
            selectedConfig = list[1]
        end

        sec:AddButton({Name = "Create / Save Config", Callback = function()
            local target = (configName ~= "" and configName) or selectedConfig or "default"
            if window:SaveConfig(target) then refresh() end
        end})
        sec:AddButton({Name = "Load Selected Config", Callback = function()
            if selectedConfig then window:LoadConfig(selectedConfig)
            else window:Notify({Title = "Config", Content = "Pilih config terlebih dahulu.", Type = "warning"}) end
        end})
        sec:AddButton({Name = "Delete Selected Config", Callback = function()
            if selectedConfig and window:DeleteConfig(selectedConfig) then refresh() end
        end})
        sec:AddButton({Name = "Refresh Config List", Callback = refresh})

        sec:AddButton({Name = "Copy Flag Config (JSON)", Callback = function()
            local json = window:ExportConfig()
            if type(setclipboard) == "function" then
                pcall(setclipboard, json)
                window:Notify({Title = "Config Copied", Content = "Flag config JSON disalin ke clipboard.", Type = "success"})
            else
                window:Notify({Title = "Config", Content = "Executor tidak mendukung setclipboard.", Type = "warning"})
            end
        end})

        local pasteInput = sec:AddInput({
            Name = "Paste Flag Config (JSON)",
            Placeholder = "Tempel JSON config di sini...",
            Callback = function(txt) pastedJson = txt end,
        })

        sec:AddButton({Name = "Import Pasted Config", Callback = function()
            local raw = pastedJson
            if (raw == "" or raw == nil) and type(getclipboard) == "function" then
                local ok, clip = pcall(getclipboard)
                if ok and type(clip) == "string" then
                    raw = clip
                    pasteInput.Set(raw, true)
                end
            end
            window:ImportConfig(raw)
        end})

        sec:AddToggle({
            Name = "Auto-Save on Change",
            Default = window.AutoSave,
            Callback = function(v)
                window.AutoSave = v
                if v then window:SaveConfig(autoSaveFile, true) end
            end,
        })

        function window:ClearShortcuts()
            for flag, entry in pairs(self.Registered) do
                if tostring(flag):sub(1, 5) == "__sc_" then
                    self.Flags[flag] = false
                    if entry and entry.Set then
                        pcall(entry.Set, false, true)
                    end
                end
            end
            for id, sc in pairs(self.Shortcuts) do
                if sc and sc.Remove then pcall(sc.Remove) end
                self.Shortcuts[id] = nil
            end
            updateShortcutVisibility()
            if self.AutoSave then scheduleAutoSave() end
        end

        sec:AddButton({Name = "Clear All Shortcuts", Callback = function()
            window:ClearShortcuts()
            window:Notify({Title = "Shortcuts", Content = "Semua shortcut berhasil dilepas.", Type = "info"})
        end})
        return sec
    end

    ------------------------------------------------------------------
    -- Mulai
    ------------------------------------------------------------------
    applyLayout()
    tween(fxScale, POP, {Scale = 1})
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
