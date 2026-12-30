-- ============================================================
--  ROSTCLUB — FULL (Delta, телефон)
--  XRay + Aimbot + AutoFire + ESP + Fullbright + FOV + Potato + Меню
-- ============================================================
local Players       = game:GetService("Players")
local RunService    = game:GetService("RunService")
local UIS           = game:GetService("UserInputService")
local Lighting      = game:GetService("Lighting")
local HttpService   = game:GetService("HttpService")
local VIM           = game:GetService("VirtualInputManager")
local LocalPlayer   = Players.LocalPlayer
local Drawing       = Drawing or (getgenv and getgenv().Drawing)

-- ============================================================
--  НАСТРОЙКИ
-- ============================================================
local AimConfig = {
    Enabled    = false,
    AimPart    = "Head",
    Smooth     = 0.35,
    FOV        = 120,
    TeamCheck  = true,
}

local AutoFireDelay      = 0.1
local AutoFireThread     = nil

local XRayEnabled        = false
local ESPEnabled         = false
local FullbrightEnabled  = false
local FOVCircleEnabled   = true
local PotatoEnabled      = false

local CONFIG_FILE        = "rostclub_ui.json"

-- ============================================================
--  ФАЙЛОВАЯ СИСТЕМА
-- ============================================================
local function hasFS()
    return typeof(writefile) == "function" and typeof(readfile) == "function"
end

-- ============================================================
--  XRAY
-- ============================================================
local XRayThread = nil

local function applyXRay()
    for _, v in pairs(workspace:GetDescendants()) do
        if v:IsA("BasePart") then
            local parent = v.Parent
            local isCharacter = parent and (
                parent:FindFirstChildWhichIsA("Humanoid") or
                (parent.Parent and parent.Parent:FindFirstChildWhichIsA("Humanoid"))
            )
            if not isCharacter then
                v.LocalTransparencyModifier = XRayEnabled and 0.5 or 0
            end
        end
    end
end

local function toggleXRay(state)
    XRayEnabled = state
    if XRayEnabled then
        XRayThread = task.spawn(function()
            while XRayEnabled do
                applyXRay()
                task.wait(0.3)
            end
        end)
    else
        applyXRay()
    end
end

-- ============================================================
--  FULLBRIGHT
-- ============================================================
local origLighting = {
    Ambient    = Lighting.Ambient,
    Brightness = Lighting.Brightness,
    FogEnd     = Lighting.FogEnd,
    ClockTime  = Lighting.ClockTime,
}

local function setFullbright(state)
    FullbrightEnabled = state
    if state then
        Lighting.Ambient    = Color3.fromRGB(255, 255, 255)
        Lighting.Brightness = 2
        Lighting.FogEnd     = 100000
        Lighting.ClockTime  = 14
    else
        Lighting.Ambient    = origLighting.Ambient
        Lighting.Brightness = origLighting.Brightness
        Lighting.FogEnd     = origLighting.FogEnd
        Lighting.ClockTime  = origLighting.ClockTime
    end
end

-- ============================================================
--  POTATO GRAPHICS
-- ============================================================
local potatoSaved = {}
local potatoConnections = {}

local function savePotatoProp(obj, prop, value)
    if not potatoSaved[obj] then potatoSaved[obj] = {} end
    if potatoSaved[obj][prop] == nil then
        potatoSaved[obj][prop] = value
    end
end

local function applyPotatoToObject(v)
    if v:IsA("PostEffect") or v:IsA("Smoke") or v:IsA("Fire")
       or v:IsA("Sparkles") or v:IsA("Clouds") then
        savePotatoProp(v, "Enabled", v.Enabled)
        v.Enabled = false
        return
    end
    if v:IsA("Light") then
        savePotatoProp(v, "Shadows", v.Shadows)
        v.Shadows = false
        return
    end
    if v:IsA("Atmosphere") then
        savePotatoProp(v, "Density", v.Density)
        v.Density = 0
        return
    end
    if not v:IsA("BasePart") then return end
    local model = v:FindFirstAncestorOfClass("Model")
    if model and Players:GetPlayerFromCharacter(model) then return end

    savePotatoProp(v, "Material", v.Material)
    savePotatoProp(v, "CastShadow", v.CastShadow)
    savePotatoProp(v, "Reflectance", v.Reflectance)
    v.Material = Enum.Material.Plastic
    v.CastShadow = false
    v.Reflectance = 0
end

local function applyPotato()
    savePotatoProp(Lighting, "GlobalShadows", Lighting.GlobalShadows)
    savePotatoProp(Lighting, "EnvironmentDiffuseScale", Lighting.EnvironmentDiffuseScale)
    savePotatoProp(Lighting, "EnvironmentSpecularScale", Lighting.EnvironmentSpecularScale)
    savePotatoProp(Lighting, "Brightness", Lighting.Brightness)
    savePotatoProp(Lighting, "FogEnd", Lighting.FogEnd)
    Lighting.GlobalShadows = false
    Lighting.EnvironmentDiffuseScale = 0
    Lighting.EnvironmentSpecularScale = 0
    Lighting.Brightness = 1.5
    Lighting.FogEnd = 1e6

    pcall(function()
        workspace.Terrain.Decoration = false
        workspace.Terrain.WaterWaveSize = 0
        workspace.Terrain.WaterWaveSpeed = 0
        workspace.Terrain.WaterReflectance = 0
    end)

    pcall(function()
        settings().Rendering.QualityLevel = Enum.QualityLevel.Level01
        settings().Rendering.MeshPartDetailLevel = Enum.MeshPartDetailLevel.Level01
    end)

    for _, v in pairs(workspace:GetDescendants()) do applyPotatoToObject(v) end
    for _, v in pairs(Lighting:GetDescendants()) do applyPotatoToObject(v) end

    potatoConnections[#potatoConnections + 1] =
        workspace.DescendantAdded:Connect(applyPotatoToObject)
    potatoConnections[#potatoConnections + 1] =
        Lighting.DescendantAdded:Connect(applyPotatoToObject)
end

local function undoPotato()
    for _, conn in ipairs(potatoConnections) do conn:Disconnect() end
    potatoConnections = {}

    for obj, props in pairs(potatoSaved) do
        if obj and obj.Parent then
            for prop, value in pairs(props) do
                pcall(function() obj[prop] = value end)
            end
        end
    end
    potatoSaved = {}

    pcall(function()
        settings().Rendering.QualityLevel = Enum.QualityLevel.Automatic
        settings().Rendering.MeshPartDetailLevel = Enum.MeshPartDetailLevel.Automatic
    end)
    pcall(function()
        workspace.Terrain.Decoration = true
        workspace.Terrain.WaterWaveSize = 0.15
        workspace.Terrain.WaterWaveSpeed = 1
        workspace.Terrain.WaterReflectance = 0.5
    end)
end

local function togglePotato(state)
    PotatoEnabled = state
    if state then applyPotato() else undoPotato() end
end

-- ============================================================
--  AIMBOT
-- ============================================================
local function getNearestTarget()
    local cam = workspace.CurrentCamera
    local center = Vector2.new(cam.ViewportSize.X / 2, cam.ViewportSize.Y / 2)
    local best, bestDist = nil, AimConfig.FOV

    for _, pl in ipairs(Players:GetPlayers()) do
        if pl ~= LocalPlayer and pl.Character then
            local hrp = pl.Character:FindFirstChild("HumanoidRootPart")
            local hum = pl.Character:FindFirstChildOfClass("Humanoid")
            if hrp and hum and hum.Health > 0 then
                if AimConfig.TeamCheck and pl.Team and pl.Team == LocalPlayer.Team then
                    continue
                end
                local sp, onScreen = cam:WorldToViewportPoint(hrp.Position)
                if onScreen then
                    local d = (Vector2.new(sp.X, sp.Y) - center).Magnitude
                    if d < bestDist then
                        bestDist = d
                        best = pl
                    end
                end
            end
        end
    end
    return best
end

-- ============================================================
--  AUTOFIRE
-- ============================================================
local function fireOnce()
    pcall(function()
        VIM:SendMouseButtonEvent(0, 0, 0, true, game, 0)
        task.wait(0.02)
        VIM:SendMouseButtonEvent(0, 0, 0, false, game, 0)
    end)
end

local function startAutoFire()
    if AutoFireThread then return end
    AutoFireThread = task.spawn(function()
        while AimConfig.Enabled do
            fireOnce()
            task.wait(AutoFireDelay)
        end
    end)
end

local function stopAutoFire()
    if AutoFireThread then
        task.cancel(AutoFireThread)
        AutoFireThread = nil
    end
end

RunService.RenderStepped:Connect(function()
    if not AimConfig.Enabled then return end
    local target = getNearestTarget()
    if target and target.Character then
        local part = target.Character:FindFirstChild(AimConfig.AimPart)
            or target.Character:FindFirstChild("Head")
        if part then
            local cam = workspace.CurrentCamera
            cam.CFrame = cam.CFrame:Lerp(
                CFrame.new(cam.CFrame.Position, part.Position),
                AimConfig.Smooth
            )
        end
    end
end)

-- ============================================================
--  ESP
-- ============================================================
local espObjects = {}
local espInitialized = false

local function createESP(player)
    if espObjects[player] or not Drawing then return end
    local box = Drawing.new("Square")
    box.Thickness = 1
    box.Color = Color3.fromRGB(0, 255, 100)
    box.Filled = false
    box.Visible = false

    local name = Drawing.new("Text")
    name.Size = 14
    name.Center = true
    name.Outline = true
    name.Color = Color3.fromRGB(255, 255, 255)
    name.Visible = false

    local dist = Drawing.new("Text")
    dist.Size = 12
    dist.Center = true
    dist.Outline = true
    dist.Color = Color3.fromRGB(200, 200, 200)
    dist.Visible = false

    local hpBg = Drawing.new("Square")
    hpBg.Thickness = 1
    hpBg.Color = Color3.fromRGB(0, 0, 0)
    hpBg.Filled = true
    hpBg.Visible = false

    local hpFill = Drawing.new("Square")
    hpFill.Thickness = 1
    hpFill.Color = Color3.fromRGB(0, 255, 0)
    hpFill.Filled = true
    hpFill.Visible = false

    espObjects[player] = {box = box, name = name, dist = dist,
                          hpBg = hpBg, hpFill = hpFill}
end

local function removeESP(player)
    local o = espObjects[player]
    if not o then return end
    for _, obj in pairs(o) do
        if obj and obj.Remove then obj:Remove() end
    end
    espObjects[player] = nil
end

local function initESP()
    if espInitialized then return end
    espInitialized = true
    for _, p in ipairs(Players:GetPlayers()) do createESP(p) end
    Players.PlayerAdded:Connect(createESP)
    Players.PlayerRemoving:Connect(removeESP)
end

local function updateESP()
    if not Drawing then return end
    local cam = workspace.CurrentCamera
    for player, o in pairs(espObjects) do
        local show = ESPEnabled and player ~= LocalPlayer and player.Character ~= nil
        local hrp = show and player.Character:FindFirstChild("HumanoidRootPart")
        local hum = show and player.Character:FindFirstChildOfClass("Humanoid")
        local head = show and player.Character:FindFirstChild("Head")

        if hrp and hum and head and hum.Health > 0 then
            local sp, onScreen = cam:WorldToViewportPoint(hrp.Position)
            if onScreen then
                local top = cam:WorldToViewportPoint(head.Position + Vector3.new(0, 1, 0))
                local bottom = cam:WorldToViewportPoint(hrp.Position - Vector3.new(0, 3, 0))
                local height = math.abs(bottom.Y - top.Y)
                local width = height / 2
                local x = sp.X - width / 2
                local y = top.Y

                o.box.Size = Vector2.new(width, height)
                o.box.Position = Vector2.new(x, y)
                o.box.Visible = true

                o.name.Text = player.Name
                o.name.Position = Vector2.new(sp.X, y - 16)
                o.name.Visible = true

                local distance = (hrp.Position - cam.CFrame.Position).Magnitude
                o.dist.Text = string.format("[%d studs]", math.floor(distance))
                o.dist.Position = Vector2.new(sp.X, y + height + 2)
                o.dist.Visible = true

                local hpRatio = hum.Health / hum.MaxHealth
                local barH = height * hpRatio
                o.hpBg.Size = Vector2.new(3, height)
                o.hpBg.Position = Vector2.new(x - 6, y)
                o.hpBg.Visible = true
                o.hpFill.Size = Vector2.new(3, barH)
                o.hpFill.Position = Vector2.new(x - 6, y + height - barH)
                o.hpFill.Color = Color3.fromRGB(255 * (1 - hpRatio), 255 * hpRatio, 0)
                o.hpFill.Visible = true
            else
                o.box.Visible = false; o.name.Visible = false
                o.dist.Visible = false; o.hpBg.Visible = false; o.hpFill.Visible = false
            end
        else
            o.box.Visible = false; o.name.Visible = false
            o.dist.Visible = false; o.hpBg.Visible = false; o.hpFill.Visible = false
        end
    end
end

-- ============================================================
--  FOV-КРУГ
-- ============================================================
local fovCircle
if Drawing then
    fovCircle = Drawing.new("Circle")
    fovCircle.Thickness = 1
    fovCircle.Color = Color3.fromRGB(0, 255, 100)
    fovCircle.Filled = false
    fovCircle.NumSides = 60
    fovCircle.Radius = AimConfig.FOV
    fovCircle.Visible = false
end

local function updateFOVCircle()
    if not fovCircle then return end
    local cam = workspace.CurrentCamera
    fovCircle.Position = Vector2.new(cam.ViewportSize.X / 2, cam.ViewportSize.Y / 2)
    fovCircle.Radius = AimConfig.FOV
    fovCircle.Visible = FOVCircleEnabled and AimConfig.Enabled
end

-- ============================================================
--  GUI
-- ============================================================
local screenGui = Instance.new("ScreenGui")
screenGui.Name = "RostClub"
screenGui.ResetOnSpawn = false
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screenGui.Parent = LocalPlayer:WaitForChild("PlayerGui")

local function makeDraggable(button, stateRef)
    local dragging = false
    local dragStart, startPos

    button.InputBegan:Connect(function(input)
        if not stateRef or not stateRef.dragging then return end
        if input.UserInputType == Enum.UserInputType.MouseButton1
           or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            dragStart = input.Position
            startPos = button.Position
            input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then
                    dragging = false
                end
            end)
        end
    end)

    UIS.InputChanged:Connect(function(input)
        if not stateRef or not stateRef.dragging then return end
        if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement
           or input.UserInputType == Enum.UserInputType.Touch) then
            local delta = input.Position - dragStart
            button.Position = UDim2.new(
                startPos.X.Scale, startPos.X.Offset + delta.X,
                startPos.Y.Scale, startPos.Y.Offset + delta.Y
            )
        end
    end)
end

-- ---------- КНОПКА МЕНЮ ----------
local menuBtn = Instance.new("TextButton")
menuBtn.Name = "MenuBtn"
menuBtn.Size = UDim2.new(0, 60, 0, 60)
menuBtn.Position = UDim2.new(0, 20, 0, 20)
menuBtn.BackgroundColor3 = Color3.fromRGB(30, 30, 45)
menuBtn.Text = "☰"
menuBtn.TextColor3 = Color3.fromRGB(200, 210, 255)
menuBtn.TextSize = 26
menuBtn.Font = Enum.Font.GothamBold
menuBtn.BorderSizePixel = 0
menuBtn.Parent = screenGui
Instance.new("UICorner", menuBtn).CornerRadius = UDim.new(1, 0)
local menuStroke = Instance.new("UIStroke")
menuStroke.Color = Color3.fromRGB(90, 130, 255)
menuStroke.Thickness = 2
menuStroke.Parent = menuBtn

-- ---------- КНОПКА AIM ----------
local aimBtn = Instance.new("TextButton")
aimBtn.Name = "AimBtn"
aimBtn.Size = UDim2.new(0, 70, 0, 70)
aimBtn.Position = UDim2.new(0, 20, 0.5, -35)
aimBtn.BackgroundColor3 = Color3.fromRGB(30, 30, 40)
aimBtn.Text = "AIM\nOFF"
aimBtn.TextColor3 = Color3.fromRGB(200, 200, 200)
aimBtn.TextSize = 14
aimBtn.Font = Enum.Font.GothamBold
aimBtn.BorderSizePixel = 0
aimBtn.Parent = screenGui
Instance.new("UICorner", aimBtn).CornerRadius = UDim.new(1, 0)
local aimStroke = Instance.new("UIStroke")
aimStroke.Color = Color3.fromRGB(255, 80, 80)
aimStroke.Thickness = 2
aimStroke.Parent = aimBtn

-- ---------- КНОПКА XRAY ----------
local xrayBtn = Instance.new("TextButton")
xrayBtn.Name = "XrayBtn"
xrayBtn.Size = UDim2.new(0, 70, 0, 70)
xrayBtn.Position = UDim2.new(1, -90, 0.5, -35)
xrayBtn.BackgroundColor3 = Color3.fromRGB(30, 30, 40)
xrayBtn.Text = "XRAY\nOFF"
xrayBtn.TextColor3 = Color3.fromRGB(200, 200, 200)
xrayBtn.TextSize = 14
xrayBtn.Font = Enum.Font.GothamBold
xrayBtn.BorderSizePixel = 0
xrayBtn.Parent = screenGui
Instance.new("UICorner", xrayBtn).CornerRadius = UDim.new(1, 0)

-- ---------- ГЛАВНАЯ ПАНЕЛЬ ----------
local panel = Instance.new("Frame")
panel.Name = "Panel"
panel.Size = UDim2.new(0, 320, 0, 500)
panel.Position = UDim2.new(0.5, -160, 0.5, -250)
panel.BackgroundColor3 = Color3.fromRGB(22, 22, 30)
panel.BackgroundTransparency = 0.05
panel.BorderSizePixel = 0
panel.Visible = false
panel.Parent = screenGui
Instance.new("UICorner", panel).CornerRadius = UDim.new(0, 14)
local panelStroke = Instance.new("UIStroke")
panelStroke.Color = Color3.fromRGB(90, 130, 255)
panelStroke.Thickness = 1.5
panelStroke.Parent = panel

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -80, 0, 44)
title.BackgroundTransparency = 1
title.Text = "ROSTCLUB"
title.TextColor3 = Color3.fromRGB(230, 235, 255)
title.Font = Enum.Font.GothamBold
title.TextSize = 18
title.Parent = panel

local closeBtn = Instance.new("TextButton")
closeBtn.Size = UDim2.new(0, 32, 0, 32)
closeBtn.Position = UDim2.new(1, -40, 0, 6)
closeBtn.BackgroundColor3 = Color3.fromRGB(45, 45, 60)
closeBtn.Text = "✕"
closeBtn.TextColor3 = Color3.fromRGB(220, 220, 220)
closeBtn.Font = Enum.Font.GothamBold
closeBtn.TextSize = 16
closeBtn.BorderSizePixel = 0
closeBtn.Parent = panel
Instance.new("UICorner", closeBtn).CornerRadius = UDim.new(0, 8)

-- ---------- ВКЛАДКИ ----------
local tabBar = Instance.new("Frame")
tabBar.Size = UDim2.new(1, -20, 0, 34)
tabBar.Position = UDim2.new(0, 10, 0, 50)
tabBar.BackgroundTransparency = 1
tabBar.Parent = panel

local tabNames = {"XRay", "Aimbot", "ESP", "Графика", "Управление"}
local tabButtons = {}
local pages = {}

for i, name in ipairs(tabNames) do
    local tab = Instance.new("TextButton")
    tab.Size = UDim2.new(0, 58, 1, 0)
    tab.Position = UDim2.new(0, (i - 1) * 60, 0, 0)
    tab.BackgroundColor3 = Color3.fromRGB(40, 40, 55)
    tab.Text = name
    tab.TextColor3 = Color3.fromRGB(200, 200, 210)
    tab.Font = Enum.Font.GothamBold
    tab.TextSize = 11
    tab.BorderSizePixel = 0
    tab.Parent = tabBar
    Instance.new("UICorner", tab).CornerRadius = UDim.new(0, 8)
    tabButtons[i] = tab
end

local pageArea = Instance.new("Frame")
pageArea.Size = UDim2.new(1, -20, 1, -100)
pageArea.Position = UDim2.new(0, 10, 0, 92)
pageArea.BackgroundTransparency = 1
pageArea.Parent = panel

local function makePage(index)
    local page = Instance.new("Frame")
    page.Size = UDim2.new(1, 0, 1, 0)
    page.BackgroundTransparency = 1
    page.Visible = (index == 1)
    page.Parent = pageArea
    pages[index] = page
    return page
end

local pageXRay   = makePage(1)
local pageAim    = makePage(2)
local pageESP    = makePage(3)
local pageGfx    = makePage(4)
local pageCtrl   = makePage(5)

local function switchTab(index)
    for i, p in ipairs(pages) do p.Visible = (i == index) end
    for i, t in ipairs(tabButtons) do
        t.BackgroundColor3 = (i == index) and Color3.fromRGB(90, 130, 255)
                                            or Color3.fromRGB(40, 40, 55)
        t.TextColor3 = (i == index) and Color3.fromRGB(255, 255, 255)
                                    or Color3.fromRGB(200, 200, 210)
    end
end

for i, tab in ipairs(tabButtons) do
    tab.MouseButton1Click:Connect(function() switchTab(i) end)
end
switchTab(1)

-- ============================================================
--  СОХРАНЕНИЕ ПОЗИЦИЙ
-- ============================================================
local function savePositions()
    if not hasFS() then return end
    local data = {
        menu  = {menuBtn.Position.X.Scale,  menuBtn.Position.X.Offset,
                 menuBtn.Position.Y.Scale,  menuBtn.Position.Y.Offset},
        aim   = {aimBtn.Position.X.Scale,   aimBtn.Position.X.Offset,
                 aimBtn.Position.Y.Scale,   aimBtn.Position.Y.Offset},
        xray  = {xrayBtn.Position.X.Scale,  xrayBtn.Position.X.Offset,
                 xrayBtn.Position.Y.Scale,  xrayBtn.Position.Y.Offset},
        panel = {panel.Position.X.Scale,    panel.Position.X.Offset,
                 panel.Position.Y.Scale,    panel.Position.Y.Offset},
    }
    pcall(function()
        writefile(CONFIG_FILE, HttpService:JSONEncode(data))
    end)
end

local function loadPositions()
    if not hasFS() then return end
    local ok, raw = pcall(function() return readfile(CONFIG_FILE) end)
    if not ok or not raw or raw == "" then return end
    local ok2, data = pcall(function() return HttpService:JSONDecode(raw) end)
    if not ok2 or type(data) ~= "table" then return end

    local function apply(obj, arr)
        if obj and type(arr) == "table" and #arr == 4 then
            obj.Position = UDim2.new(arr[1], arr[2], arr[3], arr[4])
        end
    end
    apply(menuBtn, data.menu)
    apply(aimBtn,  data.aim)
    apply(xrayBtn, data.xray)
    apply(panel,   data.panel)
end

loadPositions()

-- ============================================================
--  СТРАНИЦА XRAY
-- ============================================================
local xrayToggle = Instance.new("TextButton")
xrayToggle.Size = UDim2.new(1, -20, 0, 44)
xrayToggle.Position = UDim2.new(0, 10, 0, 10)
xrayToggle.BackgroundColor3 = Color3.fromRGB(40, 40, 55)
xrayToggle.Text = "XRay: ВЫКЛ"
xrayToggle.TextColor3 = Color3.fromRGB(200, 200, 210)
xrayToggle.Font = Enum.Font.GothamBold
xrayToggle.TextSize = 15
xrayToggle.BorderSizePixel = 0
xrayToggle.Parent = pageXRay
Instance.new("UICorner", xrayToggle).CornerRadius = UDim.new(0, 10)

xrayToggle.MouseButton1Click:Connect(function()
    toggleXRay(not XRayEnabled)
    xrayToggle.Text = XRayEnabled and "XRay: ВКЛ" or "XRay: ВЫКЛ"
    xrayToggle.BackgroundColor3 = XRayEnabled and Color3.fromRGB(40, 100, 50) or Color3.fromRGB(40, 40, 55)
    xrayBtn.Text = XRayEnabled and "XRAY\nON" or "XRAY\nOFF"
    xrayBtn.BackgroundColor3 = XRayEnabled and Color3.fromRGB(30, 80, 30) or Color3.fromRGB(30, 30, 40)
end)

-- ============================================================
--  СТРАНИЦА AIMBOT
-- ============================================================
local aimToggle = Instance.new("TextButton")
aimToggle.Size = UDim2.new(1, -20, 0, 44)
aimToggle.Position = UDim2.new(0, 10, 0, 10)
aimToggle.BackgroundColor3 = Color3.fromRGB(40, 40, 55)
aimToggle.Text = "Aimbot: ВЫКЛ"
aimToggle.TextColor3 = Color3.fromRGB(200, 200, 210)
aimToggle.Font = Enum.Font.GothamBold
aimToggle.TextSize = 15
aimToggle.BorderSizePixel = 0
aimToggle.Parent = pageAim
Instance.new("UICorner", aimToggle).CornerRadius = UDim.new(0, 10)

aimToggle.MouseButton1Click:Connect(function()
    AimConfig.Enabled = not AimConfig.Enabled
    aimToggle.Text = AimConfig.Enabled and "Aimbot: ВКЛ" or "Aimbot: ВЫКЛ"
    aimToggle.BackgroundColor3 = AimConfig.Enabled and Color3.fromRGB(40, 100, 50) or Color3.fromRGB(40, 40, 55)
    aimBtn.Text = AimConfig.Enabled and "AIM\nON" or "AIM\nOFF"
    aimBtn.BackgroundColor3 = AimConfig.Enabled and Color3.fromRGB(80, 30, 30) or Color3.fromRGB(30, 30, 40)
    aimStroke.Color = AimConfig.Enabled and Color3.fromRGB(0, 255, 100) or Color3.fromRGB(255, 80, 80)

    if AimConfig.Enabled then startAutoFire() else stopAutoFire() end
end)

local aimPartLabel = Instance.new("TextLabel")
aimPartLabel.Size = UDim2.new(1, -20, 0, 24)
aimPartLabel.Position = UDim2.new(0, 10, 0, 66)
aimPartLabel.BackgroundTransparency = 1
aimPartLabel.Text = "Цель: " .. AimConfig.AimPart
aimPartLabel.TextColor3 = Color3.fromRGB(200, 210, 240)
aimPartLabel.Font = Enum.Font.GothamMedium
aimPartLabel.TextSize = 13
aimPartLabel.TextXAlignment = Enum.TextXAlignment.Left
aimPartLabel.Parent = pageAim

local aimPartBtn = Instance.new("TextButton")
aimPartBtn.Size = UDim2.new(1, -20, 0, 38)
aimPartBtn.Position = UDim2.new(0, 10, 0, 94)
aimPartBtn.BackgroundColor3 = Color3.fromRGB(40, 40, 55)
aimPartBtn.Text = "Переключить цель"
aimPartBtn.TextColor3 = Color3.fromRGB(200, 200, 210)
aimPartBtn.Font = Enum.Font.GothamBold
aimPartBtn.TextSize = 14
aimPartBtn.BorderSizePixel = 0
aimPartBtn.Parent = pageAim
Instance.new("UICorner", aimPartBtn).CornerRadius = UDim.new(0, 10)

aimPartBtn.MouseButton1Click:Connect(function()
    AimConfig.AimPart = (AimConfig.AimPart == "Head") and "HumanoidRootPart" or "Head"
    aimPartLabel.Text = "Цель: " .. AimConfig.AimPart
end)

local fovToggle = Instance.new("TextButton")
fovToggle.Size = UDim2.new(1, -20, 0, 44)
fovToggle.Position = UDim2.new(0, 10, 0, 146)
fovToggle.BackgroundColor3 = Color3.fromRGB(40, 40, 55)
fovToggle.Text = "FOV-круг: ВКЛ"
fovToggle.TextColor3 = Color3.fromRGB(200, 200, 210)
fovToggle.Font = Enum.Font.GothamBold
fovToggle.TextSize = 15
fovToggle.BorderSizePixel = 0
fovToggle.Parent = pageAim
Instance.new("UICorner", fovToggle).CornerRadius = UDim.new(0, 10)

fovToggle.MouseButton1Click:Connect(function()
    FOVCircleEnabled = not FOVCircleEnabled
    fovToggle.Text = FOVCircleEnabled and "FOV-круг: ВКЛ" or "FOV-круг: ВЫКЛ"
    fovToggle.BackgroundColor3 = FOVCircleEnabled and Color3.fromRGB(40, 100, 50) or Color3.fromRGB(40, 40, 55)
end)

-- ============================================================
--  СТРАНИЦА ESP
-- ============================================================
local espToggle = Instance.new("TextButton")
espToggle.Size = UDim2.new(1, -20, 0, 44)
espToggle.Position = UDim2.new(0, 10, 0, 10)
espToggle.BackgroundColor3 = Color3.fromRGB(40, 40, 55)
espToggle.Text = "ESP: ВЫКЛ"
espToggle.TextColor3 = Color3.fromRGB(200, 200, 210)
espToggle.Font = Enum.Font.GothamBold
espToggle.TextSize = 15
espToggle.BorderSizePixel = 0
espToggle.Parent = pageESP
Instance.new("UICorner", espToggle).CornerRadius = UDim.new(0, 10)

espToggle.MouseButton1Click:Connect(function()
    ESPEnabled = not ESPEnabled
    if ESPEnabled then initESP() end
    espToggle.Text = ESPEnabled and "ESP: ВКЛ" or "ESP: ВЫКЛ"
    espToggle.BackgroundColor3 = ESPEnabled and Color3.fromRGB(40, 100, 50) or Color3.fromRGB(40, 40, 55)
end)

-- ============================================================
--  СТРАНИЦА ГРАФИКА
-- ============================================================
local fbToggle = Instance.new("TextButton")
fbToggle.Size = UDim2.new(1, -20, 0, 44)
fbToggle.Position = UDim2.new(0, 10, 0, 10)
fbToggle.BackgroundColor3 = Color3.fromRGB(40, 40, 55)
fbToggle.Text = "Fullbright: ВЫКЛ"
fbToggle.TextColor3 = Color3.fromRGB(200, 200, 210)
fbToggle.Font = Enum.Font.GothamBold
fbToggle.TextSize = 15
fbToggle.BorderSizePixel = 0
fbToggle.Parent = pageGfx
Instance.new("UICorner", fbToggle).CornerRadius = UDim.new(0, 10)

fbToggle.MouseButton1Click:Connect(function()
    setFullbright(not FullbrightEnabled)
    fbToggle.Text = FullbrightEnabled and "Fullbright: ВКЛ" or "Fullbright: ВЫКЛ"
    fbToggle.BackgroundColor3 = FullbrightEnabled and Color3.fromRGB(40, 100, 50) or Color3.fromRGB(40, 40, 55)
end)

local potatoToggle = Instance.new("TextButton")
potatoToggle.Size = UDim2.new(1, -20, 0, 44)
potatoToggle.Position = UDim2.new(0, 10, 0, 62)
potatoToggle.BackgroundColor3 = Color3.fromRGB(40, 40, 55)
potatoToggle.Text = "Potato Graphics: ВЫКЛ"
potatoToggle.TextColor3 = Color3.fromRGB(200, 200, 210)
potatoToggle.Font = Enum.Font.GothamBold
potatoToggle.TextSize = 15
potatoToggle.BorderSizePixel = 0
potatoToggle.Parent = pageGfx
Instance.new("UICorner", potatoToggle).CornerRadius = UDim.new(0, 10)

potatoToggle.MouseButton1Click:Connect(function()
    togglePotato(not PotatoEnabled)
    potatoToggle.Text = PotatoEnabled and "Potato Graphics: ВКЛ" or "Potato Graphics: ВЫКЛ"
    potatoToggle.BackgroundColor3 = PotatoEnabled and Color3.fromRGB(40, 100, 50) or Color3.fromRGB(40, 40, 55)
end)

local gfxHint = Instance.new("TextLabel")
gfxHint.Size = UDim2.new(1, -20, 0, 60)
gfxHint.Position = UDim2.new(0, 10, 0, 114)
gfxHint.BackgroundTransparency = 1
gfxHint.Text = "Potato Graphics режет тени, частицы и материалы локально — сервер не трогает."
gfxHint.TextColor3 = Color3.fromRGB(150, 160, 190)
gfxHint.Font = Enum.Font.GothamMedium
gfxHint.TextSize = 12
gfxHint.TextWrapped = true
gfxHint.TextXAlignment = Enum.TextXAlignment.Left
gfxHint.Parent = pageGfx

-- ============================================================
--  СТРАНИЦА УПРАВЛЕНИЕ
-- ============================================================
local ctrlInfo = Instance.new("TextLabel")
ctrlInfo.Size = UDim2.new(1, -20, 0, 36)
ctrlInfo.Position = UDim2.new(0, 10, 0, 6)
ctrlInfo.BackgroundTransparency = 1
ctrlInfo.Text = "Включи «Перемещать» и тяни кнопку куда удобно"
ctrlInfo.TextColor3 = Color3.fromRGB(160, 170, 200)
ctrlInfo.Font = Enum.Font.GothamMedium
ctrlInfo.TextSize = 12
ctrlInfo.TextWrapped = true
ctrlInfo.TextXAlignment = Enum.TextXAlignment.Left
ctrlInfo.Parent = pageCtrl

local buttonsToMove = {
    {name = "Меню",  btn = menuBtn},
    {name = "AIM",   btn = aimBtn},
    {name = "XRAY",  btn = xrayBtn},
}

for i, entry in ipairs(buttonsToMove) do
    local row = Instance.new("Frame")
    row.Size = UDim2.new(1, -20, 0, 46)
    row.Position = UDim2.new(0, 10, 0, 48 + (i - 1) * 52)
    row.BackgroundColor3 = Color3.fromRGB(32, 32, 44)
    row.BorderSizePixel = 0
    row.Parent = pageCtrl
    Instance.new("UICorner", row).CornerRadius = UDim.new(0, 10)

    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(0, 100, 1, 0)
    lbl.Position = UDim2.new(0, 10, 0, 0)
    lbl.BackgroundTransparency = 1
    lbl.Text = entry.name
    lbl.TextColor3 = Color3.fromRGB(210, 215, 235)
    lbl.Font = Enum.Font.GothamBold
    lbl.TextSize = 14
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.Parent = row

    local tog = Instance.new("TextButton")
    tog.Size = UDim2.new(0, 130, 0, 32)
    tog.Position = UDim2.new(1, -140, 0, 7)
    tog.BackgroundColor3 = Color3.fromRGB(50, 50, 65)
    tog.Text = "Перемещать: ВЫКЛ"
    tog.TextColor3 = Color3.fromRGB(200, 200, 210)
    tog.Font = Enum.Font.GothamBold
    tog.TextSize = 12
    tog.BorderSizePixel = 0
    tog.Parent = row
    Instance.new("UICorner", tog).CornerRadius = UDim.new(0, 8)

    local state = {dragging = false}
    tog.MouseButton1Click:Connect(function()
        state.dragging = not state.dragging
        tog.Text = state.dragging and "Перемещать: ВКЛ" or "Перемещать: ВЫКЛ"
        tog.BackgroundColor3 = state.dragging and Color3.fromRGB(90, 130, 255)
                                               or Color3.fromRGB(50, 50, 65)
    end)

    makeDraggable(entry.btn, state)
end

local saveBtn = Instance.new("TextButton")
saveBtn.Size = UDim2.new(1, -20, 0, 40)
saveBtn.Position = UDim2.new(0, 10, 0, 210)
saveBtn.BackgroundColor3 = Color3.fromRGB(40, 80, 50)
saveBtn.Text = "Сохранить позиции"
saveBtn.TextColor3 = Color3.fromRGB(220, 240, 220)
saveBtn.Font = Enum.Font.GothamBold
saveBtn.TextSize = 14
saveBtn.BorderSizePixel = 0
saveBtn.Parent = pageCtrl
Instance.new("UICorner", saveBtn).CornerRadius = UDim.new(0, 10)

saveBtn.MouseButton1Click:Connect(function()
    savePositions()
    saveBtn.Text = "Сохранено ✓"
    task.wait(1.2)
    saveBtn.Text = "Сохранить позиции"
end)

-- ============================================================
--  ОТКРЫТИЕ МЕНЮ
-- ============================================================
local function toggleMenu()
    panel.Visible = not panel.Visible
end

menuBtn.MouseButton1Click:Connect(toggleMenu)
closeBtn.MouseButton1Click:Connect(function() panel.Visible = false end)

local panelDragging = false
local panelDragStart, panelStartPos
title.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1
       or input.UserInputType == Enum.UserInputType.Touch then
        panelDragging = true
        panelDragStart = input.Position
        panelStartPos = panel.Position
        input.Changed:Connect(function()
            if input.UserInputState == Enum.UserInputState.End then
                panelDragging = false
                savePositions()
            end
        end)
    end
end)
UIS.InputChanged:Connect(function(input)
    if panelDragging and (input.UserInputType == Enum.UserInputType.MouseMovement
       or input.UserInputType == Enum.UserInputType.Touch) then
        local delta = input.Position - panelDragStart
        panel.Position = UDim2.new(
            panelStartPos.X.Scale, panelStartPos.X.Offset + delta.X,
            panelStartPos.Y.Scale, panelStartPos.Y.Offset + delta.Y
        )
    end
end)

-- ============================================================
--  ПЛАВАЮЩИЕ КНОПКИ
-- ============================================================
aimBtn.MouseButton1Click:Connect(function()
    AimConfig.Enabled = not AimConfig.Enabled
    aimBtn.Text = AimConfig.Enabled and "AIM\nON" or "AIM\nOFF"
    aimBtn.BackgroundColor3 = AimConfig.Enabled and Color3.fromRGB(80, 30, 30) or Color3.fromRGB(30, 30, 40)
    aimStroke.Color = AimConfig.Enabled and Color3.fromRGB(0, 255, 100) or Color3.fromRGB(255, 80, 80)

    if AimConfig.Enabled then startAutoFire() else stopAutoFire() end
end)

xrayBtn.MouseButton1Click:Connect(function()
    toggleXRay(not XRayEnabled)
    xrayBtn.Text = XRayEnabled and "XRAY\nON" or "XRAY\nOFF"
    xrayBtn.BackgroundColor3 = XRayEnabled and Color3.fromRGB(30, 80, 30) or Color3.fromRGB(30, 30, 40)
end)

-- ============================================================
--  ОБЩИЙ ЦИКЛ ОБНОВЛЕНИЯ
-- ============================================================
RunService.RenderStepped:Connect(function()
    if ESPEnabled then updateESP() end
    if AimConfig.Enabled then updateFOVCircle() end
end)

print("[RostClub] загружен. Drawing:", Drawing ~= nil, "FS:", hasFS())