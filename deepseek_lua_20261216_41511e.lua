-- ============================================================================
-- KATSKUKO HUB v2.0 (Standalone / Delta Android)
-- Steal a Brainrot | Custom Animated UI | Bypass | Brainrot Alert | ESP | Silent Aim
-- ============================================================================

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Lighting = game:GetService("Lighting")
local SoundService = game:GetService("SoundService")
local HttpService = game:GetService("HttpService")

local LP = Players.LocalPlayer
local PGui = LP:WaitForChild("PlayerGui")

-- Очистка предыдущей версии
if _G.KatsukoV2_Cleanup then pcall(_G.KatsukoV2_Cleanup) end
for _, old in ipairs(PGui:GetChildren()) do
    if old.Name == "KatsukoV2" then pcall(function() old:Destroy() end) end
end

-- ============================================================================
-- НАСТРОЙКИ И СОХРАНЕНИЕ
-- ============================================================================
local CFG_FILE = "KatsukoHub_v20.json"
local Settings = {
    Theme = "Purple Neon",
    UIScale = 1.0,
    Transparency = 0.06,
    Compact = false,
    Blur = true,

    -- Bypass
    AntiKick = true,
    AntiCheat = true,
    AntiStun = false,
    AntiTPBack = true,
    AntiAFK = true,

    -- Brainrot Alert
    AlertEnabled = true,
    AlertRarity = "Secret",
    AlertSoundId = "rbxassetid://9120386436",
    AlertVolume = 4,

    -- More
    Noclip = false,
    FastSteal = false,
    InstantStealRadius = 14,
    AutoSteal = false,

    -- Silent Aim
    SilentAim = false,
    SilentRadius = 250,
    SilentTeamCheck = true,
    SmoothAim = false,
    SmoothFactor = 0.25,

    -- ESP
    BaseTimers = true,
    BrainrotESP = false,

    -- Waypoints
    Waypoints = {}
}

local function SaveCfg()
    pcall(function()
        if type(writefile) == "function" then
            writefile(CFG_FILE, HttpService:JSONEncode(Settings))
        end
    end)
end

local function LoadCfg()
    pcall(function()
        if type(isfile) == "function" and type(readfile) == "function" and isfile(CFG_FILE) then
            local d = HttpService:JSONDecode(readfile(CFG_FILE))
            if type(d) == "table" then
                for k, v in pairs(d) do
                    if Settings[k] ~= nil and type(v) == type(Settings[k]) then
                        Settings[k] = v
                    end
                end
            end
        end
    end)
end
LoadCfg()

-- ============================================================================
-- УТИЛИТЫ
-- ============================================================================
local function GetChar() return LP.Character end
local function GetHRP()
    local c = LP.Character
    return c and c:FindFirstChild("HumanoidRootPart")
end
local function GetHum()
    local c = LP.Character
    return c and c:FindFirstChildOfClass("Humanoid")
end
local function Alive()
    local h = GetHum()
    return h and h.Health > 0
end

local function Tween(obj, props, dur, style)
    if not obj then return end
    local t = TweenService:Create(obj, TweenInfo.new(dur or 0.2, style or Enum.EasingStyle.Quad, Enum.EasingDirection.Out), props)
    t:Play()
    return t
end

local function ResolveWorldPart(inst)
    local curr = inst
    while curr and curr ~= Workspace and curr ~= game do
        if curr:IsA("BasePart") then return curr end
        if curr:IsA("Attachment") and curr.Parent and curr.Parent:IsA("BasePart") then return curr.Parent end
        if curr:IsA("Model") then
            return curr.PrimaryPart or curr:FindFirstChildWhichIsA("BasePart", true)
        end
        if (curr:IsA("BillboardGui") or curr:IsA("SurfaceGui")) and curr.Adornee then
            local a = curr.Adornee
            if a:IsA("BasePart") then return a end
            if a:IsA("Attachment") and a.Parent and a.Parent:IsA("BasePart") then return a.Parent end
            if a:IsA("Model") then return a.PrimaryPart or a:FindFirstChildWhichIsA("BasePart", true) end
        end
        curr = curr.Parent
    end
    return nil
end

local function ResolveModel(part)
    if not part then return nil end
    local m = part:FindFirstAncestorOfClass("Model")
    if m and m ~= Workspace and not Players:GetPlayerFromCharacter(m) then return m end
    return part
end

-- Безопасный телепорт (без смерти и откидывания)
local _SelfTPFlag = false
local function SafeTeleport(targetPos, label)
    local hrp = GetHRP()
    local hum = GetHum()
    if not hrp or not hum then return false end

    local cf = CFrame.new(targetPos + Vector3.new(0, 3, 0), targetPos + Vector3.new(0, 3, -10))
    _SelfTPFlag = true
    hrp.AssemblyLinearVelocity = Vector3.zero
    hrp.AssemblyAngularVelocity = Vector3.zero

    for i = 1, 5 do
        hrp.CFrame = cf
        RunService.Heartbeat:Wait()
    end
    hrp.AssemblyLinearVelocity = Vector3.zero
    _SelfTPFlag = false

    if label then
        -- уведомление UI
        if _G.KatsukoNotify then _G.KatsukoNotify("Телепорт", "Перемещение: " .. label) end
    end
    return true
end

-- ============================================================================
-- СИСТЕМА УВЕДОМЛЕНИЙ (ВНУТРИ UI)
-- ============================================================================
local NotifyHolder
local function Notify(title, text, dur)
    if not NotifyHolder or not NotifyHolder.Parent then return end
    local card = Instance.new("Frame")
    card.Size = UDim2.new(1, 0, 0, 48)
    card.BackgroundColor3 = Color3.fromRGB(18, 19, 28)
    card.BackgroundTransparency = 0.08
    card.BorderSizePixel = 0
    card.Parent = NotifyHolder
    Instance.new("UICorner", card).CornerRadius = UDim.new(0, 10)

    local st = Instance.new("UIStroke")
    st.Color = Color3.fromRGB(155, 85, 255)
    st.Thickness = 1.2
    st.Parent = card

    local bar = Instance.new("Frame")
    bar.Size = UDim2.new(0, 4, 1, -12)
    bar.Position = UDim2.fromOffset(6, 6)
    bar.BackgroundColor3 = st.Color
    bar.BorderSizePixel = 0
    bar.Parent = card
    Instance.new("UICorner", bar).CornerRadius = UDim.new(1, 0)

    local t = Instance.new("TextLabel")
    t.Size = UDim2.new(1, -22, 0, 18)
    t.Position = UDim2.fromOffset(16, 4)
    t.BackgroundTransparency = 1
    t.Text = title
    t.TextColor3 = st.Color
    t.Font = Enum.Font.GothamBold
    t.TextSize = 11
    t.TextXAlignment = Enum.TextXAlignment.Left
    t.Parent = card

    local m = Instance.new("TextLabel")
    m.Size = UDim2.new(1, -22, 0, 20)
    m.Position = UDim2.fromOffset(16, 22)
    m.BackgroundTransparency = 1
    m.Text = text or ""
    m.TextColor3 = Color3.fromRGB(235, 238, 248)
    m.Font = Enum.Font.Gotham
    m.TextSize = 10
    m.TextXAlignment = Enum.TextXAlignment.Left
    m.TextTruncate = Enum.TextTruncate.AtEnd
    m.Parent = card

    Tween(card, { BackgroundTransparency = 1 }, dur or 3)
    task.delay((dur or 3) * 0.8, function()
        Tween(card, { BackgroundTransparency = 1 }, 0.3)
        Tween(t, { TextTransparency = 1 }, 0.3)
        Tween(m, { TextTransparency = 1 }, 0.3)
        task.wait(0.32)
        if card and card.Parent then card:Destroy() end
    end)
end
_G.KatsukoNotify = Notify

-- ============================================================================
-- ТЕМЫ
-- ============================================================================
local Themes = {
    ["Purple Neon"]  = { Accent = Color3.fromRGB(155, 85, 255),  Bg = Color3.fromRGB(12, 13, 20),  Card = Color3.fromRGB(22, 24, 35),  Text = Color3.fromRGB(255,255,255) },
    ["Cyber Matrix"] = { Accent = Color3.fromRGB(60, 230, 115),  Bg = Color3.fromRGB(10, 16, 13),  Card = Color3.fromRGB(18, 30, 24),  Text = Color3.fromRGB(255,255,255) },
    ["Anime Red"]    = { Accent = Color3.fromRGB(245, 70, 85),   Bg = Color3.fromRGB(18, 12, 15),  Card = Color3.fromRGB(32, 20, 25),  Text = Color3.fromRGB(255,255,255) },
    ["Ice Crystal"]  = { Accent = Color3.fromRGB(95, 220, 255),  Bg = Color3.fromRGB(11, 17, 24),  Card = Color3.fromRGB(20, 30, 42),  Text = Color3.fromRGB(255,255,255) },
    ["Kawaii Pink"]  = { Accent = Color3.fromRGB(255, 115, 190), Bg = Color3.fromRGB(20, 13, 19),  Card = Color3.fromRGB(34, 22, 32),  Text = Color3.fromRGB(255,255,255) },
    ["Frosted Blue"] = { Accent = Color3.fromRGB(90, 150, 255),  Bg = Color3.fromRGB(11, 15, 24),  Card = Color3.fromRGB(20, 27, 42),  Text = Color3.fromRGB(255,255,255) },
    ["Sunset Gold"]  = { Accent = Color3.fromRGB(255, 185, 60),  Bg = Color3.fromRGB(18, 15, 12),  Card = Color3.fromRGB(32, 25, 18),  Text = Color3.fromRGB(255,255,255) },
    ["Toxic Lime"]   = { Accent = Color3.fromRGB(190, 255, 50),  Bg = Color3.fromRGB(13, 17, 10),  Card = Color3.fromRGB(24, 32, 17),  Text = Color3.fromRGB(255,255,255) },
    ["Premium Dark"] = { Accent = Color3.fromRGB(175, 175, 195), Bg = Color3.fromRGB(11, 11, 14),  Card = Color3.fromRGB(22, 22, 28),  Text = Color3.fromRGB(255,255,255) }
}
local ThemeOrder = {"Purple Neon","Cyber Matrix","Anime Red","Ice Crystal","Kawaii Pink","Frosted Blue","Sunset Gold","Toxic Lime","Premium Dark"}
local ThemeReg = { Accents = {}, Backgrounds = {}, Cards = {}, Strokes = {}, Texts = {} }

local function CurTheme() return Themes[Settings.Theme] or Themes["Purple Neon"] end

local function ApplyTheme(name)
    if not Themes[name] then return end
    Settings.Theme = name
    local th = CurTheme()

    for _, o in ipairs(ThemeReg.Backgrounds) do if o.Parent then o.BackgroundColor3 = th.Bg end end
    for _, o in ipairs(ThemeReg.Cards) do if o.Parent then o.BackgroundColor3 = th.Card end end
    for _, o in ipairs(ThemeReg.Strokes) do if o.Parent then o.Color = th.Accent end end
    for _, o in ipairs(ThemeReg.Accents) do
        if o.Parent then
            if o:IsA("Frame") then o.BackgroundColor3 = th.Accent
            elseif o:IsA("TextLabel") or o:IsA("TextButton") then o.TextColor3 = th.Accent
            elseif o:IsA("ScrollingFrame") then o.ScrollBarImageColor3 = th.Accent end
        end
    end
    for _, o in ipairs(ThemeReg.Texts) do if o.Parent then o.TextColor3 = th.Text end end
    for _, cb in ipairs(_G.KThemeCallbacks or {}) do pcall(cb, th) end
    SaveCfg()
end
_G.KThemeCallbacks = {}

-- ============================================================================
-- БАЙПАСЫ И ХУКИ (ANTI-KICK / ANTI-CHEAT / ANTI-TP-BACK)
-- ============================================================================
local _OrigNamecall, _OrigNewIndex
local function InstallHooks()
    local mt = getrawmetatable and getrawmetatable(game)
    if not mt or _OrigNamecall then return end
    setreadonly(mt, false)
    _OrigNamecall = mt.__namecall
    _OrigNewIndex = mt.__newindex

    mt.__namecall = newcclosure(function(self, ...)
        if checkcaller and checkcaller() then
            return _OrigNamecall(self, ...)
        end
        local method = getnamecallmethod()

        -- Блокировка кика
        if Settings.AntiKick and method == "Kick" then
            warn("[Katsuko] Kick перехвачен и заблокирован")
            return wait(9e9)
        end

        -- Блокировка подозрительных удалённых вызовов
        if Settings.AntiCheat and (method == "FireServer" or method == "InvokeServer") then
            local n = tostring(self):lower()
            if n:find("kick") or n:find("ban") or n:find("anticheat") or n:find("exploit") then
                warn("[Katsuko] Заблокирован вызов:", n)
                return
            end
        end

        -- Защита от откидывания античитом при ноуклипе / ТП
        if Settings.AntiTPBack and not _SelfTPFlag then
            if method == "PivotTo" or method == "SetPrimaryPartCFrame" or method == "MoveTo" then
                local c = LP.Character
                if c and (self == c or (self.Parent and self.Parent == c)) then
                    if Settings.Noclip then return end
                end
            end
        end

        -- SILENT AIM: перехват Raycast
        if Settings.SilentAim and (method == "Raycast" or method == "FindPartOnRay" or method == "FindPartOnRayWithIgnoreList") then
            local target = FindSilentTarget()
            if target then
                local args = {...}
                -- У Raycast(origin, direction, params)
                if method == "Raycast" and #args >= 2 then
                    local origin = args[1]
                    if typeof(origin) == "Vector3" then
                        local dir = (target.Position - origin)
                        args[2] = dir
                        return _OrigNamecall(self, unpack(args))
                    end
                end
            end
        end

        -- SILENT AIM: перехват FireServer оружия (передача части/гуманоида)
        if Settings.SilentAim and method == "FireServer" then
            local n = tostring(self):lower()
            if n:find("hit") or n:find("attack") or n:find("damage") or n:find("swing") or n:find("shoot") or n:find("bat") then
                local target = FindSilentTarget()
                if target then
                    local args = {...}
                    for i, v in ipairs(args) do
                        if typeof(v) == "Instance" and (v:IsA("BasePart") or v:IsA("Humanoid")) then
                            args[i] = target
                        end
                    end
                    return _OrigNamecall(self, unpack(args))
                end
            end
        end

        return _OrigNamecall(self, ...)
    end)

    mt.__newindex = newcclosure(function(self, k, v)
        if Settings.AntiTPBack and not _SelfTPFlag and not (checkcaller and checkcaller()) then
            local c = LP.Character
            if c and (self == c or self == c:FindFirstChild("HumanoidRootPart")) then
                if k == "CFrame" or k == "Position" or k == "Velocity" or k == "AssemblyLinearVelocity" then
                    if Settings.Noclip then return end
                end
            end
        end
        return _OrigNewIndex(self, k, v)
    end)

    setreadonly(mt, true)
end
pcall(InstallHooks)

-- ============================================================================
-- SILENT AIM (ПОИСК ЦЕЛИ)
-- ============================================================================
function FindSilentTarget()
    local cam = Workspace.CurrentCamera
    local hrp = GetHRP()
    if not cam or not hrp then return nil end

    local best, bestDist = nil, Settings.SilentRadius
    local myTeam = LP.Team

    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LP and plr.Character then
            local ok = true
            if Settings.SilentTeamCheck and myTeam and plr.Team == myTeam then ok = false end
            if ok then
                local ehum = plr.Character:FindFirstChildOfClass("Humanoid")
                local ehrp = plr.Character:FindFirstChild("HumanoidRootPart")
                local ehead = plr.Character:FindFirstChild("Head")
                if ehum and ehum.Health > 0 and ehrp then
                    local dist = (hrp.Position - ehrp.Position).Magnitude
                    if dist <= bestDist then
                        bestDist = dist
                        best = ehead or ehrp
                    end
                end
            end
        end
    end
    return best
end

-- Плавный аим-ассист (опционально, визуальный)
task.spawn(function()
    while true do
        if Settings.SilentAim and Settings.SmoothAim then
            local target = FindSilentTarget()
            if target then
                local cam = Workspace.CurrentCamera
                local goal = CFrame.new(cam.CFrame.Position, target.Position)
                cam.CFrame = cam.CFrame:Lerp(goal, Settings.SmoothFactor)
            end
        end
        RunService.RenderStepped:Wait()
    end
end)

-- ============================================================================
-- ПОСТРОЕНИЕ UI (КАСТОМНЫЙ ДИЗАЙН + АНИМАЦИИ)
-- ============================================================================
local Gui = Instance.new("ScreenGui")
Gui.Name = "KatsukoV2"
Gui.ResetOnSpawn = false
Gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
Gui.IgnoreGuiInset = true
Gui.Parent = PGui

-- Блюр
local Blur = Instance.new("BlurEffect")
Blur.Size = Settings.Blur and 14 or 0
Blur.Parent = Lighting

-- UIScale
local MainScale = Instance.new("UIScale")
MainScale.Scale = Settings.UIScale
MainScale.Parent = Gui

-- Плавающая кнопка (когда свернуто)
local Pill = Instance.new("TextButton")
Pill.Size = UDim2.fromOffset(120, 36)
Pill.Position = UDim2.new(0, 16, 0.5, -18)
Pill.BackgroundColor3 = CurTheme().Bg
Pill.Text = "◈ KATSKUKO"
Pill.TextColor3 = Color3.new(1, 1, 1)
Pill.Font = Enum.Font.GothamBold
Pill.TextSize = 12
Pill.Visible = false
Pill.Parent = Gui
Instance.new("UICorner", Pill).CornerRadius = UDim.new(1, 0)
local PillStroke = Instance.new("UIStroke", Pill)
PillStroke.Color = CurTheme().Accent
PillStroke.Thickness = 1.5
table.insert(ThemeReg.Backgrounds, Pill)
table.insert(ThemeReg.Strokes, PillStroke)

-- Главное окно
local Main = Instance.new("Frame")
Main.Size = UDim2.fromOffset(560, 390)
Main.Position = UDim2.new(0.5, -280, 0.5, -195)
Main.BackgroundColor3 = CurTheme().Bg
Main.BackgroundTransparency = Settings.Transparency
Main.BorderSizePixel = 0
Main.ClipsDescendants = true
Main.Parent = Gui
Instance.new("UICorner", Main).CornerRadius = UDim.new(0, 16)
local MainStroke = Instance.new("UIStroke", Main)
MainStroke.Color = CurTheme().Accent
MainStroke.Thickness = 1.5
MainStroke.Transparency = 0.35
table.insert(ThemeReg.Backgrounds, Main)
table.insert(ThemeReg.Strokes, MainStroke)

-- Анимация появления
Main.Size = UDim2.fromOffset(520, 360)
Tween(Main, { Size = UDim2.fromOffset(560, 390) }, 0.25, Enum.EasingStyle.Back)

-- Верхняя панель
local TopBar = Instance.new("Frame")
TopBar.Size = UDim2.new(1, 0, 0, 44)
TopBar.BackgroundColor3 = CurTheme().Card
TopBar.BackgroundTransparency = 0.15
TopBar.BorderSizePixel = 0
TopBar.Active = true
TopBar.Parent = Main
table.insert(ThemeReg.Cards, TopBar)

local TopLine = Instance.new("Frame")
TopLine.Size = UDim2.new(1, 0, 0, 2)
TopLine.Position = UDim2.new(0, 0, 1, -2)
TopLine.BackgroundColor3 = CurTheme().Accent
TopLine.BorderSizePixel = 0
TopLine.Parent = TopBar
table.insert(ThemeReg.Accents, TopLine)

local Logo = Instance.new("Frame")
Logo.Size = UDim2.fromOffset(26, 26)
Logo.Position = UDim2.fromOffset(10, 9)
Logo.BackgroundColor3 = CurTheme().Accent
Logo.BorderSizePixel = 0
Logo.Parent = TopBar
Instance.new("UICorner", Logo).CornerRadius = UDim.new(0, 7)
table.insert(ThemeReg.Accents, Logo)

local LogoTxt = Instance.new("TextLabel", Logo)
LogoTxt.Size = UDim2.fromScale(1, 1)
LogoTxt.BackgroundTransparency = 1
LogoTxt.Text = "K"
LogoTxt.TextColor3 = Color3.fromRGB(15, 15, 20)
LogoTxt.Font = Enum.Font.GothamBlack
LogoTxt.TextSize = 15

local Title = Instance.new("TextLabel")
Title.Size = UDim2.new(1, -160, 0, 18)
Title.Position = UDim2.fromOffset(44, 5)
Title.BackgroundTransparency = 1
Title.Text = "KATSKUKO HUB v2.0"
Title.TextColor3 = Color3.new(1, 1, 1)
Title.Font = Enum.Font.GothamBlack
Title.TextSize = 13
Title.TextXAlignment = Enum.TextXAlignment.Left
Title.Parent = TopBar
table.insert(ThemeReg.Texts, Title)

local SubTitle = Instance.new("TextLabel")
SubTitle.Size = UDim2.new(1, -160, 0, 14)
SubTitle.Position = UDim2.fromOffset(44, 22)
SubTitle.BackgroundTransparency = 1
SubTitle.Text = "STEAL A BRAINROT • DELTA"
SubTitle.TextColor3 = CurTheme().Accent
SubTitle.Font = Enum.Font.GothamBold
SubTitle.TextSize = 9
SubTitle.TextXAlignment = Enum.TextXAlignment.Left
SubTitle.Parent = TopBar
table.insert(ThemeReg.Accents, SubTitle)

local function MakeTopBtn(txt, posX, bg, cb)
    local b = Instance.new("TextButton")
    b.Size = UDim2.fromOffset(28, 28)
    b.Position = UDim2.new(1, posX, 0, 8)
    b.BackgroundColor3 = bg
    b.Text = txt
    b.TextColor3 = Color3.new(1, 1, 1)
    b.Font = Enum.Font.GothamBold
    b.TextSize = 16
    b.AutoButtonColor = false
    b.Parent = TopBar
    Instance.new("UICorner", b).CornerRadius = UDim.new(0, 7)
    b.MouseButton1Click:Connect(cb)
    return b
end

MakeTopBtn("—", -66, Color3.fromRGB(36, 39, 52), function()
    Tween(Main, { Size = UDim2.fromOffset(560, 0) }, 0.18)
    task.delay(0.19, function()
        Main.Visible = false
        Main.Size = UDim2.fromOffset(560, 390)
        Pill.Visible = true
    end)
end)

MakeTopBtn("×", -34, Color3.fromRGB(75, 30, 40), function()
    Gui.Visible = false
end)

Pill.MouseButton1Click:Connect(function()
    Pill.Visible = false
    Main.Visible = true
    Main.Size = UDim2.fromOffset(500, 350)
    Tween(Main, { Size = UDim2.fromOffset(560, 390) }, 0.22, Enum.EasingStyle.Back)
end)

-- Уведомления (правый нижний угол)
NotifyHolder = Instance.new("Frame")
NotifyHolder.Size = UDim2.fromOffset(260, 180)
NotifyHolder.Position = UDim2.new(1, -272, 1, -190)
NotifyHolder.BackgroundTransparency = 1
NotifyHolder.Parent = Gui
local NLay = Instance.new("UIListLayout", NotifyHolder)
NLay.VerticalAlignment = Enum.VerticalAlignment.Bottom
NLay.Padding = UDim.new(0, 6)

-- Боковая панель вкладок
local Side = Instance.new("Frame")
Side.Size = UDim2.new(0, 120, 1, -44)
Side.Position = UDim2.fromOffset(0, 44)
Side.BackgroundTransparency = 1
Side.Parent = Main

local SideLay = Instance.new("UIListLayout", Side)
SideLay.Padding = UDim.new(0, 5)
SideLay.SortOrder = Enum.SortOrder.LayoutOrder
local SidePad = Instance.new("UIPadding", Side)
SidePad.PaddingTop = UDim.new(0, 8)
SidePad.PaddingLeft = UDim.new(0, 8)
SidePad.PaddingRight = UDim.new(0, 8)

-- Контент-область
local PagesHolder = Instance.new("Frame")
PagesHolder.Size = UDim2.new(1, -130, 1, -52)
PagesHolder.Position = UDim2.fromOffset(124, 48)
PagesHolder.BackgroundTransparency = 1
PagesHolder.Parent = Main

local TabsDef = {
    {"Bypass", "🛡️"},
    {"Brainrot", "🧠"},
    {"Teleport", "📍"},
    {"ESP", "👁️"},
    {"Silent Aim", "🎯"},
    {"Theme", "🎨"},
    {"More", "⚙️"}
}

local TabButtons, Pages = {}, {}
local ActiveTab = "Bypass"

local function ShowTab(name)
    ActiveTab = name
    for n, p in pairs(Pages) do
        p.Visible = (n == name)
        if n == name then
            p.Position = UDim2.fromOffset(12, 0)
            Tween(p, { Position = UDim2.fromOffset(0, 0) }, 0.18)
        end
    end
    local th = CurTheme()
    for n, b in pairs(TabButtons) do
        local sel = (n == name)
        Tween(b, {
            BackgroundColor3 = sel and th.Accent or th.Card,
            TextColor3 = sel and Color3.fromRGB(14,15,20) or Color3.new(1,1,1)
        }, 0.15)
    end
end

for i, def in ipairs(TabsDef) do
    local name, icon = def[1], def[2]
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(1, 0, 0, 34)
    btn.BackgroundColor3 = CurTheme().Card
    btn.BackgroundTransparency = 0.15
    btn.Text = "  " .. icon .. "  " .. name
    btn.TextColor3 = Color3.new(1, 1, 1)
    btn.Font = Enum.Font.GothamBold
    btn.TextSize = 11
    btn.TextXAlignment = Enum.TextXAlignment.Left
    btn.AutoButtonColor = false
    btn.LayoutOrder = i
    btn.Parent = Side
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 8)
    table.insert(ThemeReg.Cards, btn)
    TabButtons[name] = btn

    local page = Instance.new("ScrollingFrame")
    page.Size = UDim2.fromScale(1, 1)
    page.BackgroundTransparency = 1
    page.BorderSizePixel = 0
    page.ScrollBarThickness = 3
    page.ScrollBarImageColor3 = CurTheme().Accent
    page.AutomaticCanvasSize = Enum.AutomaticSize.Y
    page.CanvasSize = UDim2.fromOffset(0, 0)
    page.Visible = (i == 1)
    page.Parent = PagesHolder
    table.insert(ThemeReg.Accents, page)

    local lay = Instance.new("UIListLayout", page)
    lay.Padding = UDim.new(0, 6)
    lay.SortOrder = Enum.SortOrder.LayoutOrder
    local pad = Instance.new("UIPadding", page)
    pad.PaddingLeft = UDim.new(0, 4)
    pad.PaddingRight = UDim.new(0, 6)
    pad.PaddingBottom = UDim.new(0, 10)

    Pages[name] = page
    btn.MouseButton1Click:Connect(function() ShowTab(name) end)
end

-- ============================================================================
-- КОНСТРУКТОРЫ ЭЛЕМЕНТОВ UI
-- ============================================================================
local function Section(parent, text, order)
    local l = Instance.new("TextLabel")
    l.Size = UDim2.new(1, 0, 0, 20)
    l.BackgroundTransparency = 1
    l.Text = text
    l.TextColor3 = CurTheme().Accent
    l.Font = Enum.Font.GothamBold
    l.TextSize = 10
    l.TextXAlignment = Enum.TextXAlignment.Left
    l.LayoutOrder = order or 0
    l.Parent = parent
    table.insert(ThemeReg.Accents, l)
    return l
end

local function Button(parent, text, order, cb)
    local b = Instance.new("TextButton")
    b.Size = UDim2.new(1, 0, 0, 34)
    b.BackgroundColor3 = CurTheme().Card
    b.BackgroundTransparency = 0.12
    b.Text = text
    b.TextColor3 = Color3.new(1, 1, 1)
    b.Font = Enum.Font.GothamBold
    b.TextSize = 11
    b.AutoButtonColor = false
    b.LayoutOrder = order or 0
    b.Parent = parent
    Instance.new("UICorner", b).CornerRadius = UDim.new(0, 8)
    table.insert(ThemeReg.Cards, b)

    local st = Instance.new("UIStroke", b)
    st.Color = CurTheme().Accent
    st.Transparency = 0.65
    st.Thickness = 1
    table.insert(ThemeReg.Strokes, st)

    b.MouseButton1Click:Connect(function()
        Tween(b, { BackgroundColor3 = CurTheme().Accent }, 0.08)
        task.delay(0.12, function() if b.Parent then Tween(b, { BackgroundColor3 = CurTheme().Card }, 0.15) end end)
        if cb then cb(b) end
    end)
    return b
end

local function Toggle(parent, text, default, order, cb)
    local state = default
    local row = Instance.new("TextButton")
    row.Size = UDim2.new(1, 0, 0, 34)
    row.BackgroundColor3 = CurTheme().Card
    row.BackgroundTransparency = 0.12
    row.Text = ""
    row.AutoButtonColor = false
    row.LayoutOrder = order or 0
    row.Parent = parent
    Instance.new("UICorner", row).CornerRadius = UDim.new(0, 8)
    table.insert(ThemeReg.Cards, row)

    local lbl = Instance.new("TextLabel", row)
    lbl.Size = UDim2.new(1, -64, 1, 0)
    lbl.Position = UDim2.fromOffset(10, 0)
    lbl.BackgroundTransparency = 1
    lbl.Text = text
    lbl.TextColor3 = CurTheme().Text
    lbl.Font = Enum.Font.GothamSemibold
    lbl.TextSize = 11
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    table.insert(ThemeReg.Texts, lbl)

    local pill = Instance.new("Frame", row)
    pill.Size = UDim2.fromOffset(42, 20)
    pill.Position = UDim2.new(1, -50, 0.5, -10)
    pill.BackgroundColor3 = state and CurTheme().Accent or Color3.fromRGB(50, 54, 70)
    pill.BorderSizePixel = 0
    Instance.new("UICorner", pill).CornerRadius = UDim.new(1, 0)

    local knob = Instance.new("Frame", pill)
    knob.Size = UDim2.fromOffset(14, 14)
    knob.Position = state and UDim2.new(1, -17, 0.5, -7) or UDim2.fromOffset(3, 3)
    knob.BackgroundColor3 = Color3.new(1, 1, 1)
    knob.BorderSizePixel = 0
    Instance.new("UICorner", knob).CornerRadius = UDim.new(1, 0)

    local function render(instant)
        local c = state and CurTheme().Accent or Color3.fromRGB(50, 54, 70)
        local p = state and UDim2.new(1, -17, 0.5, -7) or UDim2.fromOffset(3, 3)
        if instant then pill.BackgroundColor3 = c; knob.Position = p
        else Tween(pill, { BackgroundColor3 = c }, 0.15); Tween(knob, { Position = p }, 0.15) end
    end

    table.insert(_G.KThemeCallbacks, function() render(true) end)

    row.MouseButton1Click:Connect(function()
        state = not state
        render(false)
        if cb then cb(state) end
        SaveCfg()
    end)
    return row
end

local function Slider(parent, text, min, max, default, order, cb)
    local row = Instance.new("Frame")
    row.Size = UDim2.new(1, 0, 0, 42)
    row.BackgroundColor3 = CurTheme().Card
    row.BackgroundTransparency = 0.12
    row.LayoutOrder = order or 0
    row.Parent = parent
    Instance.new("UICorner", row).CornerRadius = UDim.new(0, 8)
    table.insert(ThemeReg.Cards, row)

    local lbl = Instance.new("TextLabel", row)
    lbl.Size = UDim2.new(1, -16, 0, 16)
    lbl.Position = UDim2.fromOffset(10, 3)
    lbl.BackgroundTransparency = 1
    lbl.Text = text .. ": " .. tostring(default)
    lbl.TextColor3 = CurTheme().Text
    lbl.Font = Enum.Font.GothamSemibold
    lbl.TextSize = 10
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    table.insert(ThemeReg.Texts, lbl)

    local bar = Instance.new("Frame", row)
    bar.Size = UDim2.new(1, -20, 0, 6)
    bar.Position = UDim2.new(0, 10, 1, -12)
    bar.BackgroundColor3 = Color3.fromRGB(45, 48, 62)
    bar.BorderSizePixel = 0
    Instance.new("UICorner", bar).CornerRadius = UDim.new(1, 0)

    local fill = Instance.new("Frame", bar)
    local pct = (default - min) / (max - min)
    fill.Size = UDim2.new(pct, 0, 1, 0)
    fill.BackgroundColor3 = CurTheme().Accent
    fill.BorderSizePixel = 0
    Instance.new("UICorner", fill).CornerRadius = UDim.new(1, 0)
    table.insert(ThemeReg.Accents, fill)

    local val = default
    local dragging = false
    bar.InputBegan:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.Touch or inp.UserInputType == Enum.UserInputType.MouseButton1 then
            dragging = true
        end
    end)
    UserInputService.InputEnded:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.Touch or inp.UserInputType == Enum.UserInputType.MouseButton1 then
            dragging = false
        end
    end)
    UserInputService.InputChanged:Connect(function(inp)
        if dragging and (inp.UserInputType == Enum.UserInputType.Touch or inp.UserInputType == Enum.UserInputType.MouseMovement) then
            local absX = inp.Position.X
            local pos = bar.AbsolutePosition.X
            local w = bar.AbsoluteSize.X
            local alpha = math.clamp((absX - pos) / w, 0, 1)
            val = math.floor((min + (max - min) * alpha) * 100 + 0.5) / 100
            fill.Size = UDim2.new(alpha, 0, 1, 0)
            lbl.Text = text .. ": " .. tostring(val)
            if cb then cb(val) end
            SaveCfg()
        end
    end)
end

local function InputBox(parent, placeholder, order, cb)
    local tb = Instance.new("TextBox")
    tb.Size = UDim2.new(1, 0, 0, 34)
    tb.BackgroundColor3 = CurTheme().Card
    tb.BackgroundTransparency = 0.12
    tb.PlaceholderText = placeholder
    tb.Text = ""
    tb.TextColor3 = CurTheme().Text
    tb.PlaceholderColor3 = Color3.fromRGB(140, 145, 165)
    tb.Font = Enum.Font.Gotham
    tb.TextSize = 11
    tb.ClearTextOnFocus = false
    tb.LayoutOrder = order or 0
    tb.Parent = parent
    Instance.new("UICorner", tb).CornerRadius = UDim.new(0, 8)
    table.insert(ThemeReg.Cards, tb)
    table.insert(ThemeReg.Texts, tb)

    local last = ""
    tb.FocusLost:Connect(function()
        last = tb.Text
        if cb then cb(tb.Text) end
    end)
    return tb, function() return tb.Text end
end

local function Dropdown(parent, text, options, default, order, cb)
    local row = Instance.new("Frame")
    row.Size = UDim2.new(1, 0, 0, 34)
    row.BackgroundColor3 = CurTheme().Card
    row.BackgroundTransparency = 0.12
    row.LayoutOrder = order or 0
    row.Parent = parent
    Instance.new("UICorner", row).CornerRadius = UDim.new(0, 8)
    table.insert(ThemeReg.Cards, row)

    local current = default or options[1]
    local lbl = Instance.new("TextLabel", row)
    lbl.Size = UDim2.new(1, -50, 1, 0)
    lbl.Position = UDim2.fromOffset(10, 0)
    lbl.BackgroundTransparency = 1
    lbl.Text = text .. ": " .. tostring(current)
    lbl.TextColor3 = CurTheme().Text
    lbl.Font = Enum.Font.GothamSemibold
    lbl.TextSize = 11
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    table.insert(ThemeReg.Texts, lbl)

    local btn = Instance.new("TextButton", row)
    btn.Size = UDim2.fromOffset(28, 28)
    btn.Position = UDim2.new(1, -34, 0.5, -14)
    btn.BackgroundTransparency = 1
    btn.Text = "▼"
    btn.TextColor3 = CurTheme().Accent
    btn.TextSize = 10
    btn.Font = Enum.Font.GothamBold

    local list = Instance.new("ScrollingFrame", parent)
    list.Size = UDim2.new(1, 0, 0, 0)
    list.BackgroundColor3 = Color3.fromRGB(16, 17, 26)
    list.Visible = false
    list.AutomaticCanvasSize = Enum.AutomaticSize.Y
    list.CanvasSize = UDim2.fromOffset(0, 0)
    list.ScrollBarThickness = 2
    list.LayoutOrder = (order or 0) + 1
    Instance.new("UICorner", list).CornerRadius = UDim.new(0, 8)

    local lLay = Instance.new("UIListLayout", list)
    lLay.Padding = UDim.new(0, 2)

    for idx, opt in ipairs(options) do
        local ob = Instance.new("TextButton", list)
        ob.Size = UDim2.new(1, -4, 0, 26)
        ob.BackgroundTransparency = 1
        ob.Text = tostring(opt)
        ob.TextColor3 = Color3.new(1, 1, 1)
        ob.Font = Enum.Font.Gotham
        ob.TextSize = 11
        ob.MouseButton1Click:Connect(function()
            current = opt
            lbl.Text = text .. ": " .. tostring(opt)
            list.Visible = false
            list.Size = UDim2.new(1, 0, 0, 0)
            if cb then cb(opt) end
            SaveCfg()
        end)
    end

    btn.MouseButton1Click:Connect(function()
        local vis = not list.Visible
        list.Visible = vis
        if vis then
            list.Size = UDim2.new(1, 0, 0, math.min(#options * 28 + 8, 120))
        else
            list.Size = UDim2.new(1, 0, 0, 0)
        end
    end)
    return row
end

-- ============================================================================
-- 1. ВКЛАДКА: BYPASS
-- ============================================================================
local P_Bypass = Pages["Bypass"]
Section(P_Bypass, "ЗАЩИТА И ОБХОДЫ", 1)

Toggle(P_Bypass, "Анти-Кик (блокировка Kick)", Settings.AntiKick, 2, function(v)
    Settings.AntiKick = v
    InstallHooks()
end)
Toggle(P_Bypass, "Обход античита (Fire/Invoke фильтр)", Settings.AntiCheat, 3, function(v)
    Settings.AntiCheat = v
end)
Toggle(P_Bypass, "Anti-Teleport-Back (не откидывает назад)", Settings.AntiTPBack, 4, function(v)
    Settings.AntiTPBack = v
end)
Toggle(P_Bypass, "Anti-Stun (не падать от дубинок)", Settings.AntiStun, 5, function(v)
    Settings.AntiStun = v
end)
Toggle(P_Bypass, "Anti-AFK (не вылетать за афк)", Settings.AntiAFK, 6, function(v)
    Settings.AntiAFK = v
end)

Button(P_Bypass, "🔄 Переустановить хуки защиты", 7, function()
    InstallHooks()
    Notify("Bypass", "Хуки __namecall и __newindex обновлены")
end)

-- ============================================================================
-- 2. ВКЛАДКА: BRAINROT (УВЕДОМЛЕНИЯ + АНТЕННА)
-- ============================================================================
local P_Brainrot = Pages["Brainrot"]
Section(P_Brainrot, "УВЕДОМЛЕНИЯ О РЕДКОСТЯХ", 1)

local Rarities = {"Secret", "Brainrot God", "Mythic", "Legendary", "Epic", "Diamond", "Rainbow", "Lucky Blocks"}

Dropdown(P_Brainrot, "Отслеживаемая редкость", Rarities, Settings.AlertRarity, 2, function(v)
    Settings.AlertRarity = v
end)

Toggle(P_Brainrot, "Уведомлять + звук + антенна", Settings.AlertEnabled, 3, function(v)
    Settings.AlertEnabled = v
end)

Button(P_Brainrot, "🔊 Проверить звук уведомления", 4, function()
    local s = Instance.new("Sound", SoundService)
    s.SoundId = Settings.AlertSoundId
    s.Volume = Settings.AlertVolume
    s:Play()
    task.delay(3, function() s:Destroy() end)
    Notify("Звук", "Проверка сигнала")
end)

-- Большой экранный баннер и антенна
local AlertBanner = Instance.new("TextLabel")
AlertBanner.Size = UDim2.new(0.85, 0, 0, 76)
AlertBanner.Position = UDim2.new(0.075, 0, 0.32, 0)
AlertBanner.BackgroundColor3 = Color3.fromRGB(15, 15, 22)
AlertBanner.BackgroundTransparency = 0.1
AlertBanner.TextColor3 = Color3.fromRGB(255, 220, 80)
AlertBanner.Font = Enum.Font.GothamBlack
AlertBanner.TextSize = 26
AlertBanner.Visible = false
AlertBanner.ZIndex = 9999
AlertBanner.Text = ""
AlertBanner.Parent = Gui
Instance.new("UICorner", AlertBanner).CornerRadius = UDim.new(0, 14)
local AlertStroke = Instance.new("UIStroke", AlertBanner)
AlertStroke.Color = Color3.fromRGB(255, 220, 80)
AlertStroke.Thickness = 2

local activeAntennas = {}
local alertCooldown = {}
local function CreateAntenna(part, rarity)
    if not part or not part.Parent then return end
    local root = ResolveModel(part) or part
    local att = Instance.new("Attachment", part)
    local beam = Instance.new("Beam", part)
    beam.Attachment0 = att
    beam.Attachment1 = att
    beam.Width0 = 4
    beam.Width1 = 0.5
    beam.Height = 80
    beam.FaceCamera = true
    beam.Color = ColorSequence.new(Color3.fromRGB(255, 220, 60))
    beam.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1) })
    beam.Enabled = true

    local pole = Instance.new("Part", Workspace)
    pole.Name = "KatsukoAntenna"
    pole.Anchored = true
    pole.CanCollide = false
    pole.Material = Enum.Material.Neon
    pole.Color = Color3.fromRGB(255, 220, 60)
    pole.Size = Vector3.new(0.6, 22, 0.6)
    pole.CFrame = CFrame.new(part.Position + Vector3.new(0, 11, 0))
    pole.Parent = Workspace

    local ball = Instance.new("Part", Workspace)
    ball.Name = "KatsukoAntennaBall"
    ball.Shape = Enum.PartType.Ball
    ball.Anchored = true
    ball.CanCollide = false
    ball.Material = Enum.Material.Neon
    ball.Color = Color3.fromRGB(255, 240, 120)
    ball.Size = Vector3.new(3, 3, 3)
    ball.CFrame = CFrame.new(part.Position + Vector3.new(0, 22, 0))
    ball.Parent = Workspace

    local bb = Instance.new("BillboardGui", pole)
    bb.Size = UDim2.new(0, 160, 0, 36)
    bb.StudsOffset = Vector3.new(0, 13, 0)
    bb.AlwaysOnTop = true
    local lbl = Instance.new("TextLabel", bb)
    lbl.Size = UDim2.fromScale(1, 1)
    lbl.BackgroundTransparency = 1
    lbl.Text = "📡 " .. tostring(rarity)
    lbl.TextColor3 = Color3.fromRGB(255, 230, 80)
    lbl.Font = Enum.Font.GothamBlack
    lbl.TextSize = 16
    lbl.TextStrokeTransparency = 0

    local entry = { part = part, pole = pole, ball = ball, beam = beam, att = att, bb = bb, root = root }
    table.insert(activeAntennas, entry)

    task.spawn(function()
        local endT = os.clock() + 15
        while os.clock() < endT and pole.Parent and part.Parent do
            local p = part.Position
            pole.CFrame = CFrame.new(p + Vector3.new(0, 11, 0))
            ball.CFrame = CFrame.new(p + Vector3.new(0, 22, 0)) * CFrame.Angles(0, os.clock() * 4, 0)
            RunService.Heartbeat:Wait()
        end
        for _, ob in ipairs({pole, ball, beam, att, bb}) do pcall(function() if ob then ob:Destroy() end end) end
    end)
end

local knownBrainrots = {}
local function CheckBrainrotObject(desc)
    if not Settings.AlertEnabled then return end
    local nameStr = (desc.Name .. " " .. tostring(desc:GetAttribute("Rarity") or "") .. " " .. tostring(desc:GetAttribute("Tier") or ""))
    if desc:IsA("TextLabel") or desc:IsA("TextButton") then
        nameStr = nameStr .. " " .. tostring(desc.Text)
    end
    local low = nameStr:lower()
    local target = tostring(Settings.AlertRarity):lower()
    if low:find(target, 1, true) then
        local part = ResolveWorldPart(desc)
        if part and not knownBrainrots[part] then
            knownBrainrots[part] = os.clock()
            -- Проверка, что это не наша база (опционально по имени)
            local now = os.clock()
            if (alertCooldown[target] or 0) + 2 < now then
                alertCooldown[target] = now
                AlertBanner.Text = "🚨 " .. Settings.AlertRarity .. " НА ДОРОЖКЕ!"
                AlertBanner.Visible = true
                Tween(AlertBanner, { BackgroundTransparency = 0.05 }, 0.15)
                local s = Instance.new("Sound", SoundService)
                s.SoundId = Settings.AlertSoundId
                s.Volume = Settings.AlertVolume
                s:Play()
                task.delay(8, function()
                    Tween(AlertBanner, { BackgroundTransparency = 1 }, 0.3)
                    task.delay(0.35, function() AlertBanner.Visible = false; if s then s:Destroy() end end)
                end)
                CreateAntenna(part, Settings.AlertRarity)
            end
        end
    end
end

Workspace.DescendantAdded:Connect(function(d)
    pcall(CheckBrainrotObject, d)
end)
task.spawn(function()
    while true do
        if Settings.AlertEnabled then
            for _, d in ipairs(Workspace:GetDescendants()) do
                pcall(CheckBrainrotObject, d)
            end
        end
        task.wait(1.5)
    end
end)

-- ============================================================================
-- 3. ВКЛАДКА: TELEPORT (МЕТКИ)
-- ============================================================================
local P_Teleport = Pages["Teleport"]
Section(P_Teleport, "МЕТКИ ТЕЛЕПОРТА", 1)

local wpName = ""
InputBox(P_Teleport, "Название метки (напр. База)", 2, function(t)
    wpName = t
end)

local wpDrop
wpDrop = Dropdown(P_Teleport, "Выбрать метку", {"Нет меток"}, "Нет меток", 3, function(opt)
    _G.SelectedWP = opt
end)

local function RefreshWPList()
    local list = {}
    for k in pairs(Settings.Waypoints) do table.insert(list, k) end
    if #list == 0 then list = {"Нет меток"} end
    -- обновляем текст в дропдауне
    wpDrop:Destroy()
    wpDrop = Dropdown(P_Teleport, "Выбрать метку", list, _G.SelectedWP or list[1], 3, function(opt)
        _G.SelectedWP = opt
    end)
end

Button(P_Teleport, "📍 Создать метку в текущей позиции", 4, function()
    local hrp = GetHRP()
    if not hrp then return Notify("Ошибка", "Персонаж не загружен") end
    local n = wpName
    if not n or n == "" then n = "Точка_" .. tostring(#Settings.Waypoints + 1) end
    Settings.Waypoints[n] = { x = hrp.Position.X, y = hrp.Position.Y, z = hrp.Position.Z }
    SaveCfg()
    RefreshWPList()
    Notify("Метка", "Создана: " .. n)
end)

Button(P_Teleport, "🚀 Телепорт к выбранной метке", 5, function()
    local n = _G.SelectedWP
    local wp = n and Settings.Waypoints[n]
    if not wp then return Notify("Ошибка", "Сначала выбери метку") end
    SafeTeleport(Vector3.new(wp.x, wp.y, wp.z), n)
end)

Button(P_Teleport, "🧠 Телепорт к ближайшему брейнроту", 6, function()
    local hrp = GetHRP()
    if not hrp then return end
    local best, bd = nil, math.huge
    for _, d in ipairs(Workspace:GetDescendants()) do
        if d:IsA("ProximityPrompt") then
            local txt = (d.Name .. " " .. (d.ActionText or "")):lower()
            if txt:find("steal") or txt:find("украсть") or txt:find("grab") or txt:find("collect") then
                local p = ResolveWorldPart(d)
                if p then
                    local dist = (hrp.Position - p.Position).Magnitude
                    if dist < bd then bd = dist; best = p end
                end
            end
        end
    end
    if best then SafeTeleport(best.Position, "Брейнрот")
    else Notify("Не найдено", "Брейнроты не найдены") end
end)

Button(P_Teleport, "🗑️ Очистить все метки", 7, function()
    Settings.Waypoints = {}
    SaveCfg()
    RefreshWPList()
    Notify("Метки", "Очищены")
end)

-- ============================================================================
-- 4. ВКЛАДКА: ESP (ТАЙМЕРЫ БАЗ + БРЕЙНРОТЫ)
-- ============================================================================
local P_ESP = Pages["ESP"]
Section(P_ESP, "ТАЙМЕРЫ БАЗ ИГРОКОВ", 1)

Toggle(P_ESP, "Показывать таймеры чужих баз", Settings.BaseTimers, 2, function(v)
    Settings.BaseTimers = v
end)
Toggle(P_ESP, "Подсвечивать редких брейнротов (Highlight)", Settings.BrainrotESP, 3, function(v)
    Settings.BrainrotESP = v
end)

local baseESP = {}
local function ClearBaseESP()
    for _, b in ipairs(baseESP) do pcall(function() if b and b.Parent then b:Destroy() end end) end
    table.clear(baseESP)
end

local function UpdateBaseESP()
    if not Settings.BaseTimers then
        if #baseESP > 0 then ClearBaseESP() end
        return
    end
    local root = Workspace:FindFirstChild("Bases") or Workspace
    for _, desc in ipairs(root:GetDescendants()) do
        if desc:IsA("TextLabel") then
            local txt = desc.Text:lower()
            if txt:find("locked") or txt:find("заблокировано") or txt:find("lock") then
                local secs = txt:match("(%d+)")
                local part = ResolveWorldPart(desc)
                if part and not part:FindFirstChild("KatsukoBaseESP") then
                    local bb = Instance.new("BillboardGui", part)
                    bb.Name = "KatsukoBaseESP"
                    bb.Size = UDim2.new(0, 140, 0, 36)
                    bb.StudsOffset = Vector3.new(0, 6, 0)
                    bb.AlwaysOnTop = true
                    local l = Instance.new("TextLabel", bb)
                    l.Size = UDim2.fromScale(1, 1)
                    l.BackgroundTransparency = 1
                    l.Text = "🔒 " .. (secs and (secs .. "s") or "Locked")
                    l.TextColor3 = Color3.fromRGB(255, 95, 95)
                    l.Font = Enum.Font.GothamBold
                    l.TextSize = 13
                    l.TextStrokeTransparency = 0
                    table.insert(baseESP, bb)
                elseif part then
                    local bb = part:FindFirstChild("KatsukoBaseESP")
                    local l = bb and bb:FindFirstChildWhichIsA("TextLabel")
                    if l then l.Text = "🔒 " .. (secs and (secs .. "s") or "Locked") end
                end
            elseif txt:find("unlocked") or txt:find("открыто") or txt:find("разблокировано") then
                local part = ResolveWorldPart(desc)
                if part then
                    local bb = part:FindFirstChild("KatsukoBaseESP")
                    local l = bb and bb:FindFirstChildWhichIsA("TextLabel")
                    if l then l.Text = "🔓 Открыто"; l.TextColor3 = Color3.fromRGB(90, 255, 120) end
                end
            end
        end
    end
end

task.spawn(function()
    while true do
        pcall(UpdateBaseESP)
        task.wait(0.7)
    end
end)

-- ============================================================================
-- 5. ВКЛАДКА: SILENT AIM
-- ============================================================================
local P_Aim = Pages["Silent Aim"]
Section(P_Aim, "ТОЧНЫЙ SILENT AIM", 1)

Toggle(P_Aim, "Включить Silent Aim (Raycast + FireServer)", Settings.SilentAim, 2, function(v)
    Settings.SilentAim = v
end)
Toggle(P_Aim, "Проверять команду (не бить своих)", Settings.SilentTeamCheck, 3, function(v)
    Settings.SilentTeamCheck = v
end)
Toggle(P_Aim, "Плавное ведение камеры (визуально)", Settings.SmoothAim, 4, function(v)
    Settings.SmoothAim = v
end)

Slider(P_Aim, "Радиус наведения (studs)", 50, 600, Settings.SilentRadius, 5, function(v)
    Settings.SilentRadius = v
end)
Slider(P_Aim, "Скорость плавного ведения", 0.05, 0.8, Settings.SmoothFactor, 6, function(v)
    Settings.SmoothFactor = v
end)

-- ============================================================================
-- 6. ВКЛАДКА: THEME
-- ============================================================================
local P_Theme = Pages["Theme"]
Section(P_Theme, "ТЕМЫ ОФОРМЛЕНИЯ", 1)

for i, tName in ipairs(ThemeOrder) do
    local btn = Button(P_Theme, tName, i + 1, function()
        ApplyTheme(tName)
        Notify("Тема", "Выбрана: " .. tName)
    end)
    local dot = Instance.new("Frame", btn)
    dot.Size = UDim2.fromOffset(12, 12)
    dot.Position = UDim2.new(1, -22, 0.5, -6)
    dot.BackgroundColor3 = Themes[tName].Accent
    dot.BorderSizePixel = 0
    Instance.new("UICorner", dot).CornerRadius = UDim.new(1, 0)
end

Section(P_Theme, "КАСТОМИЗАЦИЯ МЕНЮ", 15)

Slider(P_Theme, "Масштаб меню", 0.6, 1.3, Settings.UIScale, 16, function(v)
    Settings.UIScale = v
    MainScale.Scale = v
end)
Slider(P_Theme, "Прозрачность фона", 0, 0.4, Settings.Transparency, 17, function(v)
    Settings.Transparency = v
    Main.BackgroundTransparency = v
end)
Toggle(P_Theme, "Блюр фона (Blur)", Settings.Blur, 18, function(v)
    Settings.Blur = v
    Blur.Size = v and 14 or 0
end)

-- ============================================================================
-- 7. ВКЛАДКА: MORE (NOCLIP / FAST STEAL / ANTI-AFK)
-- ============================================================================
local P_More = Pages["More"]
Section(P_More, "НОУКЛИП И КРАЖА", 1)

Toggle(P_More, "Ноуклип (сквозь стены)", Settings.Noclip, 2, function(v)
    Settings.Noclip = v
    if not v then
        local c = LP.Character
        if c then
            for _, p in ipairs(c:GetDescendants()) do
                if p:IsA("BasePart") and p.Name ~= "HumanoidRootPart" then p.CanCollide = true end
            end
        end
    end
end)

Toggle(P_More, "Быстрая кража (сброс задержки кнопки)", Settings.FastSteal, 3, function(v)
    Settings.FastSteal = v
end)

Toggle(P_More, "Авто-кража при подходе", Settings.AutoSteal, 4, function(v)
    Settings.AutoSteal = v
end)

Slider(P_More, "Радиус авто-кражи", 5, 30, Settings.InstantStealRadius, 5, function(v)
    Settings.InstantStealRadius = v
end)

Button(P_More, "⚡ Мгновенно украсть ближайший сейчас", 6, function()
    local hrp = GetHRP()
    if not hrp then return end
    local bestPrompt, bestPart, bd = nil, nil, Settings.InstantStealRadius
    for _, d in ipairs(Workspace:GetDescendants()) do
        if d:IsA("ProximityPrompt") then
            local txt = (d.Name .. " " .. (d.ActionText or "") .. " " .. (d.ObjectText or "")):lower()
            if txt:find("steal") or txt:find("украсть") or txt:find("grab") or txt:find("взять") then
                local p = ResolveWorldPart(d)
                if p then
                    local dist = (hrp.Position - p.Position).Magnitude
                    if dist <= bd then bd = dist; bestPrompt = d; bestPart = p end
                end
            end
        end
    end
    if bestPrompt then
        pcall(function()
            bestPrompt.HoldDuration = 0
            bestPrompt.RequiresLineOfSight = false
            bestPrompt.MaxActivationDistance = 100
        end)
        if type(fireproximityprompt) == "function" then
            pcall(fireproximityprompt, bestPrompt)
        else
            pcall(function() bestPrompt:InputHoldBegin(); task.wait(0.05); bestPrompt:InputHoldEnd() end)
        end
        Notify("Кража", "Брейнрот украден!")
    else
        Notify("Не найдено", "Нет промптов кражи в радиусе")
    end
end)

-- ============================================================================
-- ФОНОВЫЕ ЦИКЛЫ (NOCLIP / ANTI-STUN / ANTI-AFK / FAST STEAL / AUTO-STEAL)
-- ============================================================================
RunService.Stepped:Connect(function()
    if Settings.Noclip then
        local c = LP.Character
        if c then
            for _, p in ipairs(c:GetDescendants()) do
                if p:IsA("BasePart") then p.CanCollide = false end
            end
        end
    end
end)

RunService:BindToRenderStep("KatsukoAntiStun", Enum.RenderPriority.Last.Value + 1, function()
    if not Settings.AntiStun then return end
    local c = LP.Character
    local hum = c and c:FindFirstChildOfClass("Humanoid")
    if not hum then return end
    if hum.PlatformStand then hum.PlatformStand = false end
    if hum.Sit then hum.Sit = false end
    local st = hum:GetState()
    if st == Enum.HumanoidStateType.Ragdoll or st == Enum.HumanoidStateType.FallingDown or st == Enum.HumanoidStateType.Physics then
        pcall(function() hum:ChangeState(Enum.HumanoidStateType.Running) end)
    end
    if hum.WalkSpeed < 16 then hum.WalkSpeed = 16 end
end)

-- Anti-AFK
task.spawn(function()
    while true do
        if Settings.AntiAFK then
            pcall(function()
                if VirtualUser then VirtualUser:CaptureController(); VirtualUser:ClickButton1(Vector2.new(0,0)) end
            end)
            pcall(function()
                local vu = game:GetService("VirtualUser")
                if vu then vu:CaptureController(); vu:ClickButton1(Vector2.new(0, 0)) end
            end)
        end
        task.wait(45)
    end
end)

-- Fast Steal: сбрасываем HoldDuration у всех промптов
task.spawn(function()
    while true do
        if Settings.FastSteal then
            for _, d in ipairs(Workspace:GetDescendants()) do
                if d:IsA("ProximityPrompt") then
                    pcall(function()
                        if d.HoldDuration ~= 0 then d.HoldDuration = 0 end
                        if d.RequiresLineOfSight then d.RequiresLineOfSight = false end
                        if d.MaxActivationDistance < 80 then d.MaxActivationDistance = 80 end
                    end)
                end
            end
        end
        task.wait(0.6)
    end
end)

-- Auto-Steal
task.spawn(function()
    while true do
        if Settings.AutoSteal and Alive() then
            local hrp = GetHRP()
            if hrp then
                for _, d in ipairs(Workspace:GetDescendants()) do
                    if d:IsA("ProximityPrompt") then
                        local txt = (d.Name .. " " .. (d.ActionText or "") .. " " .. (d.ObjectText or "")):lower()
                        if txt:find("steal") or txt:find("украсть") or txt:find("grab") then
                            local p = ResolveWorldPart(d)
                            if p and (hrp.Position - p.Position).Magnitude <= Settings.InstantStealRadius then
                                pcall(function()
                                    d.HoldDuration = 0
                                    d.RequiresLineOfSight = false
                                    d.MaxActivationDistance = 100
                                end)
                                if type(fireproximityprompt) == "function" then pcall(fireproximityprompt, d) end
                                break
                            end
                        end
                    end
                end
            end
        end
        task.wait(0.3)
    end
end)

-- ============================================================================
-- ПЕРЕТАСКИВАНИЕ ОКНА
-- ============================================================================
local drag, dragIn, dragStart, startPos
TopBar.InputBegan:Connect(function(inp)
    if inp.UserInputType == Enum.UserInputType.Touch or inp.UserInputType == Enum.UserInputType.MouseButton1 then
        drag = true; dragIn = inp; dragStart = inp.Position; startPos = Main.Position
    end
end)
UserInputService.InputChanged:Connect(function(inp)
    if drag and (inp == dragIn or inp.UserInputType == Enum.UserInputType.MouseMovement or inp.UserInputType == Enum.UserInputType.Touch) then
        local delta = inp.Position - dragStart
        local sc = MainScale.Scale > 0 and MainScale.Scale or 1
        Main.Position = UDim2.new(
            startPos.X.Scale, startPos.X.Offset + delta.X / sc,
            startPos.Y.Scale, startPos.Y.Offset + delta.Y / sc
        )
    end
end)
UserInputService.InputEnded:Connect(function()
    drag = false; dragIn = nil
end)

-- ============================================================================
-- СТАРТ
-- ============================================================================
ApplyTheme(Settings.Theme)
ShowTab("Bypass")

task.spawn(function()
    task.wait(0.6)
    Notify("Katsuko Hub v2.0", "Загружено: Bypass, Brainrot Alert, Teleport, ESP, Silent Aim, More")
end)

-- Cleanup
_G.KatsukoV2_Cleanup = function()
    pcall(function() if Gui then Gui:Destroy() end end)
    pcall(function() if Blur then Blur:Destroy() end end)
    pcall(function() RunService:UnbindFromRenderStep("KatsukoAntiStun") end)
end