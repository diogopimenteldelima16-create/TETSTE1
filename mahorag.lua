-- ========================================
-- 👑 MAHORAGA HUB - REFATORADO FINAL 👑
-- ========================================

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local Camera = workspace.CurrentCamera
local LP = Players.LocalPlayer
local Mouse = LP:GetMouse()

-- ========================================
-- ESTADO GLOBAL
-- ========================================
local State = {
    targetPart = "Head",
    fovRadius = 200,
    smoothness = 0.15,
    enabled = false,
    espEnabled = false,
    flyEnabled = false,
    noclipEnabled = false,
    killauraEnabled = false,
    killauraRange = 15,
    currentTarget = nil,
    teamCheck = true,
    noclipSpeed = 1 -- Velocidade do NoClip (1-5)
}

local flySpeed = 100 -- Velocidade aumentada de 50 para 100
local espCache = {}
local validTargetsCache = {} -- Cache de alvos já filtrados
local noclipOriginalStates = {} -- Estados originais para restaurar
local connections = {} -- Gerenciamento centralizado

-- ========================================
-- GERENCIAMENTO DE CONEXÕES
-- ========================================
local function AddConnection(name, conn)
    if connections[name] then
        connections[name]:Disconnect()
    end
    connections[name] = conn
end

local function RemoveConnection(name)
    if connections[name] then
        connections[name]:Disconnect()
        connections[name] = nil
    end
end

-- ========================================
-- VALIDAÇÃO
-- ========================================
local function IsAlive(char)
    if not char then return false end
    local hum = char:FindFirstChild("Humanoid")
    local hrp = char:FindFirstChild("HumanoidRootPart")
    return hum and hrp and hum.Health > 0
end

local function IsEnemy(player)
    if not State.teamCheck then return true end
    if not LP.Team then return true end
    return player.Team ~= LP.Team
end

-- ========================================
-- GUI SETUP
-- ========================================
local gui = Instance.new("ScreenGui")
gui.Name = "MahoragaHub"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

pcall(function() gui.Parent = game:GetService("CoreGui") end)
if not gui.Parent then gui.Parent = LP.PlayerGui end

local btn = Instance.new("ImageButton", gui)
btn.Size = UDim2.new(0, 80, 0, 80)
btn.Position = UDim2.new(0.9, -80, 0.1, 0)
btn.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
btn.BackgroundTransparency = 0.2
btn.Image = "rbxassetid://18928485814"
btn.ScaleType = Enum.ScaleType.Fit
btn.AnchorPoint = Vector2.new(0.5, 0.5)

Instance.new("UICorner", btn).CornerRadius = UDim.new(0.5, 0)
local stroke = Instance.new("UIStroke", btn)
stroke.Color = Color3.fromRGB(138, 43, 226)
stroke.Thickness = 3

local statusDot = Instance.new("Frame", btn)
statusDot.Size = UDim2.new(0, 15, 0, 15)
statusDot.Position = UDim2.new(0.85, 0, 0.15, 0)
statusDot.BackgroundColor3 = Color3.fromRGB(255, 0, 0)
statusDot.BorderSizePixel = 0
Instance.new("UICorner", statusDot).CornerRadius = UDim.new(1, 0)

-- Roda de adaptação no botão flutuante
local btnWheel = Instance.new("ImageLabel", btn)
btnWheel.Size = UDim2.new(0, 65, 0, 65)
btnWheel.Position = UDim2.new(0.5, 0, 0.5, 0)
btnWheel.AnchorPoint = Vector2.new(0.5, 0.5)
btnWheel.BackgroundTransparency = 1
btnWheel.Image = "rbxassetid://136311909583119"
btnWheel.ImageColor3 = Color3.fromRGB(138, 43, 226)
btnWheel.ScaleType = Enum.ScaleType.Fit
btnWheel.ZIndex = 0

-- Animação suave da roda no botão
local TweenService = game:GetService("TweenService")
local btnWheelTween = TweenService:Create(
    btnWheel,
    TweenInfo.new(3, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut, -1),
    {Rotation = 360}
)
btnWheelTween:Play()

local dragging, dragStart, startPos = false

btn.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        dragging = true
        dragStart = input.Position
        startPos = btn.Position
        input.Changed:Connect(function()
            if input.UserInputState == Enum.UserInputState.End then
                dragging = false
            end
        end)
    end
end)

AddConnection("ButtonDrag", UIS.InputChanged:Connect(function(input)
    if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
        local delta = input.Position - dragStart
        btn.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
    end
end))

-- ========================================
-- PAINEL
-- ========================================
local panel = Instance.new("Frame", gui)
panel.Size = UDim2.new(0, 450, 0, 650)
panel.Position = UDim2.new(0.5, -225, 0.5, -325)
panel.BackgroundColor3 = Color3.fromRGB(15, 15, 15)
panel.BorderSizePixel = 0
panel.Visible = false

Instance.new("UICorner", panel).CornerRadius = UDim.new(0, 12)
local panelStroke = Instance.new("UIStroke", panel)
panelStroke.Color = Color3.fromRGB(138, 43, 226)
panelStroke.Thickness = 3

local header = Instance.new("Frame", panel)
header.Size = UDim2.new(1, 0, 0, 100)
header.BackgroundColor3 = Color3.fromRGB(138, 43, 226)
header.BorderSizePixel = 0
Instance.new("UICorner", header).CornerRadius = UDim.new(0, 12)

local wheelFrame = Instance.new("Frame", header)
wheelFrame.Size = UDim2.new(0, 70, 0, 70)
wheelFrame.Position = UDim2.new(0, 10, 0.5, -35)
wheelFrame.BackgroundTransparency = 1

local wheel = Instance.new("ImageLabel", wheelFrame)
wheel.Size = UDim2.new(1, 0, 1, 0)
wheel.BackgroundTransparency = 1
wheel.Image = "rbxassetid://136311909583119"
wheel.ImageColor3 = Color3.fromRGB(255, 255, 255)
wheel.ScaleType = Enum.ScaleType.Fit

-- Animação suave da roda no header
local headerWheelTween = TweenService:Create(
    wheel,
    TweenInfo.new(3, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut, -1),
    {Rotation = 360}
)
headerWheelTween:Play()

local title = Instance.new("TextLabel", header)
title.Size = UDim2.new(1, -90, 1, 0)
title.Position = UDim2.new(0, 90, 0, 0)
title.BackgroundTransparency = 1
title.Text = "⚡ MAHORAGA HUB"
title.TextColor3 = Color3.new(1, 1, 1)
title.TextSize = 28
title.Font = Enum.Font.GothamBold
title.TextXAlignment = Enum.TextXAlignment.Left

local subtitle = Instance.new("TextLabel", header)
subtitle.Size = UDim2.new(1, -90, 0, 20)
subtitle.Position = UDim2.new(0, 90, 0, 50)
subtitle.BackgroundTransparency = 1
subtitle.Text = "Adaptação Infinita"
subtitle.TextColor3 = Color3.fromRGB(200, 200, 200)
subtitle.TextSize = 14
subtitle.Font = Enum.Font.Gotham
subtitle.TextXAlignment = Enum.TextXAlignment.Left

local content = Instance.new("ScrollingFrame", panel)
content.Size = UDim2.new(1, -20, 1, -120)
content.Position = UDim2.new(0, 10, 0, 110)
content.BackgroundTransparency = 1
content.BorderSizePixel = 0
content.ScrollBarThickness = 4
content.CanvasSize = UDim2.new(0, 0, 0, 0)
content.AutomaticCanvasSize = Enum.AutomaticSize.Y

-- ========================================
-- UI COMPONENTS
-- ========================================
local function CreateSection(name, yPos)
    local section = Instance.new("Frame", content)
    section.Size = UDim2.new(1, -10, 0, 50)
    section.Position = UDim2.new(0, 0, 0, yPos)
    section.BackgroundColor3 = Color3.fromRGB(25, 25, 25)
    section.BorderSizePixel = 0
    Instance.new("UICorner", section).CornerRadius = UDim.new(0, 8)
    
    local label = Instance.new("TextLabel", section)
    label.Size = UDim2.new(0.6, 0, 1, 0)
    label.Position = UDim2.new(0, 15, 0, 0)
    label.BackgroundTransparency = 1
    label.Text = name
    label.TextColor3 = Color3.new(1, 1, 1)
    label.TextSize = 16
    label.Font = Enum.Font.GothamBold
    label.TextXAlignment = Enum.TextXAlignment.Left
    
    local toggle = Instance.new("TextButton", section)
    toggle.Size = UDim2.new(0, 70, 0, 30)
    toggle.Position = UDim2.new(1, -85, 0.5, -15)
    toggle.BackgroundColor3 = Color3.fromRGB(255, 0, 0)
    toggle.Text = "OFF"
    toggle.TextColor3 = Color3.new(1, 1, 1)
    toggle.TextSize = 14
    toggle.Font = Enum.Font.GothamBold
    toggle.BorderSizePixel = 0
    Instance.new("UICorner", toggle).CornerRadius = UDim.new(0, 8)
    
    return section, toggle
end

local aimbotSection, aimbotToggle = CreateSection("🎯 Aimbot", 10)
local targetLabel = Instance.new("TextLabel", aimbotSection)
targetLabel.Size = UDim2.new(1, -20, 0, 20)
targetLabel.Position = UDim2.new(0, 15, 1, 5)
targetLabel.BackgroundTransparency = 1
targetLabel.Text = "Alvo: Nenhum"
targetLabel.TextColor3 = Color3.fromRGB(150, 150, 150)
targetLabel.TextSize = 12
targetLabel.Font = Enum.Font.Gotham
targetLabel.TextXAlignment = Enum.TextXAlignment.Left

local partSection = Instance.new("Frame", content)
partSection.Size = UDim2.new(1, -10, 0, 100)
partSection.Position = UDim2.new(0, 0, 0, 90)
partSection.BackgroundColor3 = Color3.fromRGB(25, 25, 25)
partSection.BorderSizePixel = 0
Instance.new("UICorner", partSection).CornerRadius = UDim.new(0, 8)

local partTitle = Instance.new("TextLabel", partSection)
partTitle.Size = UDim2.new(1, 0, 0, 30)
partTitle.BackgroundTransparency = 1
partTitle.Text = "🎯 Parte do Corpo"
partTitle.TextColor3 = Color3.new(1, 1, 1)
partTitle.TextSize = 16
partTitle.Font = Enum.Font.GothamBold

local headBtn = Instance.new("TextButton", partSection)
headBtn.Size = UDim2.new(0.45, 0, 0, 40)
headBtn.Position = UDim2.new(0.05, 0, 0.5, 0)
headBtn.BackgroundColor3 = Color3.fromRGB(0, 255, 0)
headBtn.Text = "CABEÇA"
headBtn.TextColor3 = Color3.new(0, 0, 0)
headBtn.TextSize = 16
headBtn.Font = Enum.Font.GothamBold
headBtn.BorderSizePixel = 0
Instance.new("UICorner", headBtn).CornerRadius = UDim.new(0, 8)

local bodyBtn = Instance.new("TextButton", partSection)
bodyBtn.Size = UDim2.new(0.45, 0, 0, 40)
bodyBtn.Position = UDim2.new(0.5, 0, 0.5, 0)
bodyBtn.BackgroundColor3 = Color3.fromRGB(60, 60, 60)
bodyBtn.Text = "CORPO"
bodyBtn.TextColor3 = Color3.new(1, 1, 1)
bodyBtn.TextSize = 16
bodyBtn.Font = Enum.Font.GothamBold
bodyBtn.BorderSizePixel = 0
Instance.new("UICorner", bodyBtn).CornerRadius = UDim.new(0, 8)

local espSection, espToggle = CreateSection("👁️ ESP Players", 210)
local flySection, flyToggle = CreateSection("✈️ Voar", 270)
local noclipSection, noclipToggle = CreateSection("👻 Atravessar Paredes", 330)

-- Controle de velocidade NoClip
local noclipSpeedSection = Instance.new("Frame", content)
noclipSpeedSection.Size = UDim2.new(1, -10, 0, 70)
noclipSpeedSection.Position = UDim2.new(0, 0, 0, 390)
noclipSpeedSection.BackgroundColor3 = Color3.fromRGB(25, 25, 25)
noclipSpeedSection.BorderSizePixel = 0
Instance.new("UICorner", noclipSpeedSection).CornerRadius = UDim.new(0, 8)

local noclipSpeedLabel = Instance.new("TextLabel", noclipSpeedSection)
noclipSpeedLabel.Size = UDim2.new(1, -20, 0, 25)
noclipSpeedLabel.Position = UDim2.new(0, 10, 0, 5)
noclipSpeedLabel.BackgroundTransparency = 1
noclipSpeedLabel.Text = "⚡ Velocidade NoClip: 1"
noclipSpeedLabel.TextColor3 = Color3.new(1, 1, 1)
noclipSpeedLabel.TextSize = 14
noclipSpeedLabel.Font = Enum.Font.GothamBold
noclipSpeedLabel.TextXAlignment = Enum.TextXAlignment.Left

local noclipMinusBtn = Instance.new("TextButton", noclipSpeedSection)
noclipMinusBtn.Size = UDim2.new(0.4, 0, 0, 30)
noclipMinusBtn.Position = UDim2.new(0.05, 0, 0.55, 0)
noclipMinusBtn.BackgroundColor3 = Color3.fromRGB(138, 43, 226)
noclipMinusBtn.Text = "−"
noclipMinusBtn.TextColor3 = Color3.new(1, 1, 1)
noclipMinusBtn.TextSize = 20
noclipMinusBtn.Font = Enum.Font.GothamBold
noclipMinusBtn.BorderSizePixel = 0
Instance.new("UICorner", noclipMinusBtn).CornerRadius = UDim.new(0, 8)

local noclipPlusBtn = Instance.new("TextButton", noclipSpeedSection)
noclipPlusBtn.Size = UDim2.new(0.4, 0, 0, 30)
noclipPlusBtn.Position = UDim2.new(0.55, 0, 0.55, 0)
noclipPlusBtn.BackgroundColor3 = Color3.fromRGB(138, 43, 226)
noclipPlusBtn.Text = "+"
noclipPlusBtn.TextColor3 = Color3.new(1, 1, 1)
noclipPlusBtn.TextSize = 20
noclipPlusBtn.Font = Enum.Font.GothamBold
noclipPlusBtn.BorderSizePixel = 0
Instance.new("UICorner", noclipPlusBtn).CornerRadius = UDim.new(0, 8)

local killauraSection, killauraToggle = CreateSection("⚔️ Kill Aura", 470)

local fovSection = Instance.new("Frame", content)
fovSection.Size = UDim2.new(1, -10, 0, 70)
fovSection.Position = UDim2.new(0, 0, 0, 550)
fovSection.BackgroundColor3 = Color3.fromRGB(25, 25, 25)
fovSection.BorderSizePixel = 0
Instance.new("UICorner", fovSection).CornerRadius = UDim.new(0, 8)

local fovLabel = Instance.new("TextLabel", fovSection)
fovLabel.Size = UDim2.new(1, -20, 0, 25)
fovLabel.Position = UDim2.new(0, 10, 0, 5)
fovLabel.BackgroundTransparency = 1
fovLabel.Text = "🎯 FOV: 200"
fovLabel.TextColor3 = Color3.new(1, 1, 1)
fovLabel.TextSize = 14
fovLabel.Font = Enum.Font.GothamBold
fovLabel.TextXAlignment = Enum.TextXAlignment.Left

local fovSlider = Instance.new("Frame", fovSection)
fovSlider.Size = UDim2.new(0.9, 0, 0, 8)
fovSlider.Position = UDim2.new(0.05, 0, 0.65, 0)
fovSlider.BackgroundColor3 = Color3.fromRGB(50, 50, 50)
fovSlider.BorderSizePixel = 0
Instance.new("UICorner", fovSlider).CornerRadius = UDim.new(1, 0)

local fovFill = Instance.new("Frame", fovSlider)
fovFill.Size = UDim2.new(0.3, 0, 1, 0)
fovFill.BackgroundColor3 = Color3.fromRGB(138, 43, 226)
fovFill.BorderSizePixel = 0
Instance.new("UICorner", fovFill).CornerRadius = UDim.new(1, 0)

local closeBtn = Instance.new("TextButton", content)
closeBtn.Size = UDim2.new(1, -10, 0, 45)
closeBtn.Position = UDim2.new(0, 0, 0, 630)
closeBtn.BackgroundColor3 = Color3.fromRGB(138, 43, 226)
closeBtn.Text = "✓ FECHAR"
closeBtn.TextColor3 = Color3.new(1, 1, 1)
closeBtn.TextSize = 18
closeBtn.Font = Enum.Font.GothamBold
closeBtn.BorderSizePixel = 0
Instance.new("UICorner", closeBtn).CornerRadius = UDim.new(0, 8)

-- ========================================
-- FOV CIRCLE
-- ========================================
local fovCircle = Drawing.new("Circle")
fovCircle.Thickness = 2
fovCircle.NumSides = 64
fovCircle.Radius = 200
fovCircle.Filled = false
fovCircle.Color = Color3.new(0.54, 0.17, 0.89)
fovCircle.Transparency = 1
fovCircle.Visible = true

-- ========================================
-- AIMBOT - Cache de Alvos (atualizado 10Hz)
-- ========================================
task.spawn(function()
    while task.wait(0.1) do
        if not State.enabled then
            validTargetsCache = {}
            continue
        end
        
        local newCache = {}
        for _, player in ipairs(Players:GetPlayers()) do
            if player == LP or not IsEnemy(player) or not IsAlive(player.Character) then continue end
            
            local part = player.Character:FindFirstChild(State.targetPart) or player.Character:FindFirstChild("HumanoidRootPart")
            if part then
                table.insert(newCache, {player = player, part = part})
            end
        end
        validTargetsCache = newCache
    end
end)

-- Aimbot usa cache pré-filtrado (barato)
local function GetClosestPlayerFromCache()
    if #validTargetsCache == 0 then return nil end
    
    local closest, shortestDistance = nil, State.fovRadius
    local mousePos = Vector2.new(Mouse.X, Mouse.Y)
    
    for _, data in ipairs(validTargetsCache) do
        local screenPos, onScreen = Camera:WorldToViewportPoint(data.part.Position)
        if onScreen then
            local distance = (Vector2.new(screenPos.X, screenPos.Y) - mousePos).Magnitude
            if distance < shortestDistance then
                shortestDistance = distance
                closest = data
            end
        end
    end
    
    return closest
end

-- ========================================
-- ESP
-- ========================================
local function CreateESP(player)
    if espCache[player] or not player.Character then return end
    
    local char = player.Character
    local hrp = char:FindFirstChild("HumanoidRootPart")
    if not hrp then return end
    
    local billboard = Instance.new("BillboardGui")
    billboard.Parent = hrp
    billboard.Size = UDim2.new(0, 200, 0, 50)
    billboard.StudsOffset = Vector3.new(0, 3, 0)
    billboard.AlwaysOnTop = true
    billboard.MaxDistance = 2000
    
    local nameLabel = Instance.new("TextLabel", billboard)
    nameLabel.Size = UDim2.new(1, 0, 0.5, 0)
    nameLabel.BackgroundTransparency = 1
    nameLabel.Text = player.Name
    nameLabel.TextColor3 = Color3.new(1, 1, 1)
    nameLabel.TextSize = 16
    nameLabel.Font = Enum.Font.GothamBold
    nameLabel.TextStrokeTransparency = 0.5
    
    local healthLabel = Instance.new("TextLabel", billboard)
    healthLabel.Size = UDim2.new(1, 0, 0.5, 0)
    healthLabel.Position = UDim2.new(0, 0, 0.5, 0)
    healthLabel.BackgroundTransparency = 1
    healthLabel.Text = "HP: 100"
    healthLabel.TextColor3 = Color3.fromRGB(0, 255, 0)
    healthLabel.TextSize = 14
    healthLabel.Font = Enum.Font.Gotham
    healthLabel.TextStrokeTransparency = 0.5
    
    local highlight = Instance.new("Highlight")
    highlight.Parent = char
    highlight.FillColor = IsEnemy(player) and Color3.fromRGB(255, 0, 0) or Color3.fromRGB(0, 255, 0)
    highlight.OutlineColor = Color3.new(1, 1, 1)
    highlight.FillTransparency = 0.5
    highlight.OutlineTransparency = 0
    
    espCache[player] = {billboard = billboard, highlight = highlight, healthLabel = healthLabel}
end

local function RemoveESP(player)
    if espCache[player] then
        pcall(function()
            if espCache[player].billboard then espCache[player].billboard:Destroy() end
            if espCache[player].highlight then espCache[player].highlight:Destroy() end
        end)
        espCache[player] = nil
    end
end

-- ESP Update (10Hz) - atualiza cores dinamicamente
task.spawn(function()
    while task.wait(0.1) do
        if not State.espEnabled then
            for player in pairs(espCache) do RemoveESP(player) end
            continue
        end
        
        for _, player in ipairs(Players:GetPlayers()) do
            if player == LP then continue end
            
            if IsAlive(player.Character) then
                if not espCache[player] then
                    CreateESP(player)
                elseif espCache[player] then
                    -- Atualizar cores sem recriar
                    if espCache[player].highlight then
                        espCache[player].highlight.FillColor = IsEnemy(player) and Color3.fromRGB(255, 0, 0) or Color3.fromRGB(0, 255, 0)
                    end
                    
                    if espCache[player].healthLabel then
                        local hum = player.Character:FindFirstChild("Humanoid")
                        if hum then
                            local hp = math.floor(hum.Health)
                            local myHrp = LP.Character and LP.Character:FindFirstChild("HumanoidRootPart")
                            local theirHrp = player.Character:FindFirstChild("HumanoidRootPart")
                            
                            if myHrp and theirHrp then
                                local dist = math.floor((myHrp.Position - theirHrp.Position).Magnitude)
                                espCache[player].healthLabel.Text = "HP: " .. hp .. " | " .. dist .. "m"
                            else
                                espCache[player].healthLabel.Text = "HP: " .. hp
                            end
                        end
                    end
                end
            else
                RemoveESP(player)
            end
        end
    end
end)

-- ========================================
-- FLY
-- ========================================
local function StartFly()
    if not LP.Character or connections["Fly"] then return end
    
    local char = LP.Character
    local hrp = char:FindFirstChild("HumanoidRootPart")
    local hum = char:FindFirstChild("Humanoid")
    if not hrp or not hum then return end
    
    local bv = Instance.new("BodyVelocity")
    bv.Velocity = Vector3.zero
    bv.MaxForce = Vector3.new(9e9, 9e9, 9e9)
    bv.Parent = hrp
    
    local bg = Instance.new("BodyGyro")
    bg.P = 9e4
    bg.MaxTorque = Vector3.new(9e9, 9e9, 9e9)
    bg.CFrame = hrp.CFrame
    bg.Parent = hrp
    
    hum.PlatformStand = true
    
    AddConnection("Fly", RunService.Heartbeat:Connect(function()
        if not State.flyEnabled or not hrp.Parent then return end
        
        bg.CFrame = Camera.CFrame
        
        local move = Vector3.zero
        if UIS:IsKeyDown(Enum.KeyCode.W) then move = move + Camera.CFrame.LookVector end
        if UIS:IsKeyDown(Enum.KeyCode.S) then move = move - Camera.CFrame.LookVector end
        if UIS:IsKeyDown(Enum.KeyCode.D) then move = move + Camera.CFrame.RightVector end
        if UIS:IsKeyDown(Enum.KeyCode.A) then move = move - Camera.CFrame.RightVector end
        if UIS:IsKeyDown(Enum.KeyCode.Space) then move = move + Vector3.new(0, 1, 0) end
        if UIS:IsKeyDown(Enum.KeyCode.LeftShift) then move = move - Vector3.new(0, 1, 0) end
        
        bv.Velocity = move.Magnitude > 0 and move.Unit * flySpeed or Vector3.zero
    end))
end

local function StopFly()
    RemoveConnection("Fly")
    
    if LP.Character then
        local hrp = LP.Character:FindFirstChild("HumanoidRootPart")
        local hum = LP.Character:FindFirstChild("Humanoid")
        
        if hrp then
            for _, obj in pairs(hrp:GetChildren()) do
                if obj:IsA("BodyVelocity") or obj:IsA("BodyGyro") then
                    obj:Destroy()
                end
            end
        end
        
        if hum then hum.PlatformStand = false end
    end
end

-- ========================================
-- NOCLIP - Sistema forçado real (atravessa qualquer parede)
-- ========================================
local function StartNoclip()
    if connections["Noclip"] then return end
    
    AddConnection("Noclip", RunService.Stepped:Connect(function()
        if not State.noclipEnabled or not LP.Character then return end
        
        local char = LP.Character
        local hum = char:FindFirstChild("Humanoid")
        local hrp = char:FindFirstChild("HumanoidRootPart")
        
        if not hum or not hrp then return end
        
        -- Desativar colisão em TODAS as BaseParts (forçado)
        for _, part in pairs(char:GetDescendants()) do
            if part:IsA("BasePart") then
                if noclipOriginalStates[part] == nil then
                    noclipOriginalStates[part] = {
                        CanCollide = part.CanCollide,
                        Massless = part.Massless
                    }
                end
                part.CanCollide = false
                part.Massless = true
            end
        end
        
        -- Forçar estado Physics
        if hum:GetState() ~= Enum.HumanoidStateType.Physics then
            hum:ChangeState(Enum.HumanoidStateType.Physics)
        end
        
        -- Movimento forçado por CFrame (atravessa paredes grossas)
        local moveVector = Vector3.zero
        local cameraCF = Camera.CFrame
        
        if UIS:IsKeyDown(Enum.KeyCode.W) then moveVector = moveVector + cameraCF.LookVector end
        if UIS:IsKeyDown(Enum.KeyCode.S) then moveVector = moveVector - cameraCF.LookVector end
        if UIS:IsKeyDown(Enum.KeyCode.D) then moveVector = moveVector + cameraCF.RightVector end
        if UIS:IsKeyDown(Enum.KeyCode.A) then moveVector = moveVector - cameraCF.RightVector end
        if UIS:IsKeyDown(Enum.KeyCode.Space) then moveVector = moveVector + Vector3.new(0, 1, 0) end
        if UIS:IsKeyDown(Enum.KeyCode.LeftShift) then moveVector = moveVector - Vector3.new(0, 1, 0) end
        
        if moveVector.Magnitude > 0 then
            -- Aplicar velocidade configurável
            local baseSpeed = 0.5
            local speed = baseSpeed * State.noclipSpeed
            hrp.CFrame = hrp.CFrame + (moveVector.Unit * speed)
            hrp.Velocity = Vector3.zero
            hrp.RotVelocity = Vector3.zero
        end
    end))
end

local function StopNoclip()
    RemoveConnection("Noclip")
    
    if LP.Character then
        local hum = LP.Character:FindFirstChild("Humanoid")
        if hum then
            hum:ChangeState(Enum.HumanoidStateType.GettingUp)
        end
        
        for part, states in pairs(noclipOriginalStates) do
            if part and part.Parent then
                part.CanCollide = states.CanCollide
                part.Massless = states.Massless
            end
        end
    end
    
    noclipOriginalStates = {}
end

-- ========================================
-- KILL AURA - Cooldown variável humano
-- ========================================
task.spawn(function()
    while task.wait(0.05) do
        if not State.killauraEnabled or not IsAlive(LP.Character) then continue end
        
        -- Cooldown variável (0.12-0.25s)
        local randomCooldown = math.random(12, 25) / 100
        task.wait(randomCooldown)
        
        local myHrp = LP.Character.HumanoidRootPart
        local tool = LP.Character:FindFirstChildOfClass("Tool")
        
        for _, player in ipairs(Players:GetPlayers()) do
            if player == LP or not IsEnemy(player) or not IsAlive(player.Character) then continue end
            
            local theirHrp = player.Character.HumanoidRootPart
            local distance = (myHrp.Position - theirHrp.Position).Magnitude
            
            if distance <= State.killauraRange then
                if tool then tool:Activate() end
                break
            end
        end
    end
end)

-- ========================================
-- EVENTOS
-- ========================================
btn.MouseButton1Click:Connect(function()
    if not dragging then panel.Visible = not panel.Visible end
end)

aimbotToggle.MouseButton1Click:Connect(function()
    State.enabled = not State.enabled
    aimbotToggle.Text = State.enabled and "ON" or "OFF"
    aimbotToggle.BackgroundColor3 = State.enabled and Color3.fromRGB(0, 255, 0) or Color3.fromRGB(255, 0, 0)
    statusDot.BackgroundColor3 = State.enabled and Color3.fromRGB(0, 255, 0) or Color3.fromRGB(255, 0, 0)
end)

headBtn.MouseButton1Click:Connect(function()
    State.targetPart = "Head"
    headBtn.BackgroundColor3 = Color3.fromRGB(0, 255, 0)
    headBtn.TextColor3 = Color3.new(0, 0, 0)
    bodyBtn.BackgroundColor3 = Color3.fromRGB(60, 60, 60)
    bodyBtn.TextColor3 = Color3.new(1, 1, 1)
end)

bodyBtn.MouseButton1Click:Connect(function()
    State.targetPart = "HumanoidRootPart"
    bodyBtn.BackgroundColor3 = Color3.fromRGB(0, 255, 0)
    bodyBtn.TextColor3 = Color3.new(0, 0, 0)
    headBtn.BackgroundColor3 = Color3.fromRGB(60, 60, 60)
    headBtn.TextColor3 = Color3.new(1, 1, 1)
end)

espToggle.MouseButton1Click:Connect(function()
    State.espEnabled = not State.espEnabled
    espToggle.Text = State.espEnabled and "ON" or "OFF"
    espToggle.BackgroundColor3 = State.espEnabled and Color3.fromRGB(0, 255, 0) or Color3.fromRGB(255, 0, 0)
end)

flyToggle.MouseButton1Click:Connect(function()
    State.flyEnabled = not State.flyEnabled
    flyToggle.Text = State.flyEnabled and "ON" or "OFF"
    flyToggle.BackgroundColor3 = State.flyEnabled and Color3.fromRGB(0, 255, 0) or Color3.fromRGB(255, 0, 0)
    
    if State.flyEnabled then StartFly() else StopFly() end
end)

noclipToggle.MouseButton1Click:Connect(function()
    State.noclipEnabled = not State.noclipEnabled
    noclipToggle.Text = State.noclipEnabled and "ON" or "OFF"
    noclipToggle.BackgroundColor3 = State.noclipEnabled and Color3.fromRGB(0, 255, 0) or Color3.fromRGB(255, 0, 0)
    
    if State.noclipEnabled then StartNoclip() else StopNoclip() end
end)

noclipMinusBtn.MouseButton1Click:Connect(function()
    State.noclipSpeed = math.max(1, State.noclipSpeed - 1)
    noclipSpeedLabel.Text = "⚡ Velocidade NoClip: " .. State.noclipSpeed
end)

noclipPlusBtn.MouseButton1Click:Connect(function()
    State.noclipSpeed = math.min(5, State.noclipSpeed + 1)
    noclipSpeedLabel.Text = "⚡ Velocidade NoClip: " .. State.noclipSpeed
end)

killauraToggle.MouseButton1Click:Connect(function()
    State.killauraEnabled = not State.killauraEnabled
    killauraToggle.Text = State.killauraEnabled and "ON" or "OFF"
    killauraToggle.BackgroundColor3 = State.killauraEnabled and Color3.fromRGB(0, 255, 0) or Color3.fromRGB(255, 0, 0)
end)

closeBtn.MouseButton1Click:Connect(function()
    panel.Visible = false
end)

-- FOV Slider
local fovDragging = false

fovSlider.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        fovDragging = true
    end
end)

AddConnection("FOVSliderEnd", UIS.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        fovDragging = false
    end
end))

AddConnection("FOVSliderMove", UIS.InputChanged:Connect(function(input)
    if fovDragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
        local pos = math.clamp((input.Position.X - fovSlider.AbsolutePosition.X) / fovSlider.AbsoluteSize.X, 0, 1)
        local value = math.floor(50 + (450 * pos))
        
        fovFill.Size = UDim2.new(pos, 0, 1, 0)
        fovLabel.Text = "🎯 FOV: " .. value
        State.fovRadius = value
        fovCircle.Radius = value
    end
end))

-- ========================================
-- LOOP PRINCIPAL - RenderStepped
-- ========================================
AddConnection("MainLoop", RunService.RenderStepped:Connect(function()
    -- FOV Circle
    local center = Vector2.new(Camera.ViewportSize.X / 2, Camera.ViewportSize.Y / 2)
    fovCircle.Position = center
    fovCircle.Radius = State.fovRadius
    fovCircle.Visible = not panel.Visible
    fovCircle.Color = State.enabled and Color3.fromRGB(138, 43, 226) or Color3.new(1, 1, 1)
    
    -- Aimbot (usa cache pré-filtrado)
    if State.enabled and IsAlive(LP.Character) then
        local target = GetClosestPlayerFromCache()
        
        if target then
            State.currentTarget = target.player
            targetLabel.Text = "Alvo: " .. target.player.Name
            targetLabel.TextColor3 = Color3.fromRGB(0, 255, 0)
            
            local targetPos = target.part.Position
            local camera = Camera.CFrame.Position
            local aimCFrame = CFrame.new(camera, targetPos)
            
            Camera.CFrame = Camera.CFrame:Lerp(aimCFrame, State.smoothness)
        else
            State.currentTarget = nil
            targetLabel.Text = "Alvo: Nenhum"
            targetLabel.TextColor3 = Color3.fromRGB(150, 150, 150)
        end
    else
        State.currentTarget = nil
        targetLabel.Text = "Alvo: Nenhum"
        targetLabel.TextColor3 = Color3.fromRGB(150, 150, 150)
    end
end))

-- ========================================
-- CLEANUP
-- ========================================
Players.PlayerRemoving:Connect(function(player)
    RemoveESP(player)
end)

LP.CharacterAdded:Connect(function()
    task.wait(0.5)
    noclipOriginalStates = {}
    if State.flyEnabled then StartFly() end
    if State.noclipEnabled then StartNoclip() end
end)

-- ========================================
-- NOTIFICAÇÃO
-- ========================================
game:GetService("StarterGui"):SetCore("SendNotification", {
    Title = "👑 MAHORAGA HUB";
    Text = "Carregado com sucesso! ⚡";
    Duration = 5;
})

print("========================================")
print("👑 MAHORAGA HUB - REFATORADO FINAL")
print("✅ Cache de alvos (10Hz)")
print("✅ Kill Aura humanizado (0.12-0.25s)")
print("✅ NoClip FORÇADO com CFrame")
print("✅ Controle de velocidade NoClip (1-5)")
print("✅ ESP com atualização dinâmica de cores")
print("✅ Gerenciamento centralizado de conexões")
print("✅ Roda Mahoraga: rbxassetid://136311909583119")
print("========================================")
