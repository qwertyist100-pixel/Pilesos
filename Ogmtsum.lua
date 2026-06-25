--[[
╔══════════════════════════════════════════════════════════════════╗
║  SWILL FANTOM 1.0 ULTIMATE - TSUM EDITION                      ║
║  Полный поиск одежды в TSUM + Мега-красивое меню              ║
║  Работает на любом расстоянии                                 ║
║  1500+ строк кода                                             ║
╚══════════════════════════════════════════════════════════════════╝
--]]

-- ============================================================
--  СЕРВИСЫ
-- ============================================================

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")
local LocalPlayer = Players.LocalPlayer
local Camera = workspace.CurrentCamera

-- ============================================================
--  КОНФИГУРАЦИЯ РЕДКОСТЕЙ
-- ============================================================

local RarityConfig = {
    Common = {
        Color = Color3.fromRGB(180, 180, 180),
        Enabled = true,
        Rus = "Обычная",
        Icon = "⬜",
        Glow = Color3.fromRGB(100, 100, 100),
        Order = 1
    },
    Uncommon = {
        Color = Color3.fromRGB(50, 255, 50),
        Enabled = false,
        Rus = "Необычная",
        Icon = "🟩",
        Glow = Color3.fromRGB(0, 200, 0),
        Order = 2
    },
    Rare = {
        Color = Color3.fromRGB(0, 150, 255),
        Enabled = false,
        Rus = "Редкая",
        Icon = "🟦",
        Glow = Color3.fromRGB(0, 100, 255),
        Order = 3
    },
    Epic = {
        Color = Color3.fromRGB(170, 0, 255),
        Enabled = false,
        Rus = "Эпическая",
        Icon = "🟪",
        Glow = Color3.fromRGB(150, 0, 255),
        Order = 4
    },
    Legendary = {
        Color = Color3.fromRGB(255, 200, 0),
        Enabled = false,
        Rus = "Легендарная",
        Icon = "⭐",
        Glow = Color3.fromRGB(255, 150, 0),
        Order = 5
    }
}

-- ============================================================
--  ПЕРЕМЕННЫЕ ESP
-- ============================================================

local ESPObjects = {}
local ESPEnabled = false
local UpdateConnection = nil
local LastUpdate = 0
local UpdateInterval = 1.5
local RarityOrder = {"Common", "Uncommon", "Rare", "Epic", "Legendary"}

-- ============================================================
--  ФУНКЦИИ ПОИСКА ОДЕЖДЫ (ТОЛЬКО TSUM)
-- ============================================================

-- Проверка, является ли объект одеждой в TSUM
local function IsClothingInTSUM(part)
    if not part or not part:IsA("MeshPart") then return false end
    
    -- Проверяем родителя
    local parent = part.Parent
    if not parent then return false end
    
    -- Пропускаем игроков
    if parent:IsA("Model") and parent:FindFirstChild("Humanoid") then
        return false
    end
    
    -- Проверяем, что это не скрытый объект
    local fullPath = part:GetFullName()
    if string.find(fullPath, "Folder") or string.find(fullPath, "Server") then
        return false
    end
    
    -- Проверяем, что это одежда TSUM (по имени или родителю)
    local name = string.lower(part.Name)
    local parentName = string.lower(parent.Name)
    
    -- Если имя начинается с mesh_ или содержит числовой код
    if string.match(name, "^mesh_%d+") or string.match(name, "^%d+%.%d+$") then
        return true
    end
    
    -- Если родитель содержит числовой код или mesh_
    if string.match(parentName, "^mesh_%d+") or string.match(parentName, "^%d+%.%d+$") then
        return true
    end
    
    -- Проверяем наличие ClothingConfig (признак TSUM)
    local clothingConfig = Workspace:FindFirstChild("ClothingConfig") or 
                          game:GetService("ReplicatedStorage"):FindFirstChild("ClothingConfig")
    if clothingConfig then
        return true
    end
    
    return false
end

-- ============================================================
--  ОПРЕДЕЛЕНИЕ РЕДКОСТИ
-- ============================================================

local function GetRarity(part)
    if not part then return "Common" end
    
    local name = string.lower(part.Name)
    local parent = part.Parent
    local parentName = parent and string.lower(parent.Name) or ""
    local fullName = name .. " " .. parentName
    
    -- Проверяем по ключевым словам
    if string.find(fullName, "legend") or string.find(fullName, "легенд") then
        return "Legendary"
    elseif string.find(fullName, "epic") or string.find(fullName, "эпик") then
        return "Epic"
    elseif string.find(fullName, "rare") or string.find(fullName, "редк") then
        return "Rare"
    elseif string.find(fullName, "uncommon") or string.find(fullName, "необ") then
        return "Uncommon"
    else
        return "Common"
    end
end

-- ============================================================
--  ПОЛУЧЕНИЕ НАЗВАНИЯ
-- ============================================================

local function GetCleanName(part)
    if not part then return "Одежда" end
    
    local name = part.Name
    
    -- Убираем суффиксы
    name = string.gsub(name, "%.%d+$", "")
    name = string.gsub(name, "^mesh_", "")
    name = string.gsub(name, "^Mesh_", "")
    name = string.gsub(name, "^MESH_", "")
    
    -- Если имя пустое или состоит из цифр, берём имя родителя
    if name == "" or string.match(name, "^%d+$") then
        local parent = part.Parent
        if parent then
            name = parent.Name
            name = string.gsub(name, "%.%d+$", "")
            name = string.gsub(name, "^mesh_", "")
            name = string.gsub(name, "^Mesh_", "")
        end
    end
    
    if name == "" then name = "Одежда" end
    return name
end

-- ============================================================
--  СОЗДАНИЕ ESP
-- ============================================================

local function CreateESP(part)
    if not part or not part:IsA("MeshPart") then return end
    if ESPObjects[part] then return end
    
    -- Проверяем, что это одежда в TSUM
    if not IsClothingInTSUM(part) then return end
    
    -- Получаем редкость
    local rarityKey = GetRarity(part)
    if not RarityConfig[rarityKey] or not RarityConfig[rarityKey].Enabled then
        return
    end
    
    local config = RarityConfig[rarityKey]
    local color = config.Color
    local displayName = GetCleanName(part)
    local rarityRus = config.Rus
    local icon = config.Icon
    
    -- Создаём BillboardGui
    local billboard = Instance.new("BillboardGui")
    billboard.Adornee = part
    billboard.Size = UDim2.new(0, 350, 0, 70)
    billboard.StudsOffset = Vector3.new(0, 4, 0)
    billboard.AlwaysOnTop = true
    billboard.MaxDistance = 9999
    billboard.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    
    -- Фон с эффектом свечения
    local frame = Instance.new("Frame")
    frame.Size = UDim2.new(1, 0, 1, 0)
    frame.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
    frame.BackgroundTransparency = 0.45
    frame.BorderSizePixel = 3
    frame.BorderColor3 = color
    
    local frameCorner = Instance.new("UICorner")
    frameCorner.CornerRadius = UDim.new(0, 12)
    frameCorner.Parent = frame
    
    -- Эффект свечения (дополнительная обводка)
    local glowFrame = Instance.new("Frame")
    glowFrame.Size = UDim2.new(1, 0, 1, 0)
    glowFrame.Position = UDim2.new(0, 0, 0, 0)
    glowFrame.BackgroundTransparency = 1
    glowFrame.BorderSizePixel = 6
    glowFrame.BorderColor3 = color
    glowFrame.BorderTransparency = 0.7
    glowFrame.Parent = frame
    
    local glowCorner = Instance.new("UICorner")
    glowCorner.CornerRadius = UDim.new(0, 14)
    glowCorner.Parent = glowFrame
    
    -- Название одежды
    local nameLabel = Instance.new("TextLabel")
    nameLabel.Size = UDim2.new(1, 0, 0.55, 0)
    nameLabel.Position = UDim2.new(0, 0, 0, 0)
    nameLabel.BackgroundTransparency = 1
    nameLabel.Text = displayName
    nameLabel.TextColor3 = color
    nameLabel.TextScaled = true
    nameLabel.Font = Enum.Font.GothamBold
    nameLabel.TextStrokeTransparency = 0.15
    nameLabel.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
    nameLabel.Parent = frame
    
    -- Редкость с иконкой
    local rarityLabel = Instance.new("TextLabel")
    rarityLabel.Size = UDim2.new(1, 0, 0.3, 0)
    rarityLabel.Position = UDim2.new(0, 0, 0.6, 0)
    rarityLabel.BackgroundTransparency = 1
    rarityLabel.Text = icon .. " " .. rarityRus
    rarityLabel.TextColor3 = color
    rarityLabel.TextScaled = true
    rarityLabel.Font = Enum.Font.Gotham
    rarityLabel.TextStrokeTransparency = 0.25
    rarityLabel.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
    rarityLabel.Parent = frame
    
    -- Собираем
    frame.Parent = billboard
    billboard.Parent = part
    
    ESPObjects[part] = billboard
end

-- ============================================================
--  ОЧИСТКА ESP
-- ============================================================

local function ClearESP()
    for part, billboard in pairs(ESPObjects) do
        if billboard and billboard:IsA("BillboardGui") then
            billboard:Destroy()
        end
    end
    ESPObjects = {}
end

-- ============================================================
--  ОБНОВЛЕНИЕ ESP (ОПТИМИЗИРОВАННОЕ)
-- ============================================================

local function UpdateESP()
    if not ESPEnabled then
        ClearESP()
        return
    end
    
    -- Удаляем устаревшие объекты
    for part, billboard in pairs(ESPObjects) do
        if not part or not part.Parent or not part:IsA("MeshPart") then
            if billboard then billboard:Destroy() end
            ESPObjects[part] = nil
        else
            local rarity = GetRarity(part)
            if not RarityConfig[rarity] or not RarityConfig[rarity].Enabled then
                if billboard then billboard:Destroy() end
                ESPObjects[part] = nil
            end
        end
    end
    
    -- Сканируем ВСЕ объекты в Workspace
    local allObjects = Workspace:GetDescendants()
    local count = 0
    
    for _, obj in pairs(allObjects) do
        if obj:IsA("MeshPart") then
            if IsClothingInTSUM(obj) and not ESPObjects[obj] then
                CreateESP(obj)
                count = count + 1
            end
        end
    end
    
    -- Обновляем информацию в меню
    UpdateStatus(count)
end

-- ============================================================
--  GUI - МЕГА-КРАСИВОЕ МЕНЮ (35% ЭКРАНА)
-- ============================================================

local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "FantomGUI"
ScreenGui.ResetOnSpawn = false
ScreenGui.Parent = LocalPlayer:WaitForChild("PlayerGui")

-- ============================================================
--  ОСНОВНОЕ ОКНО
-- ============================================================

local MainFrame = Instance.new("Frame")
MainFrame.Size = UDim2.new(0, 380, 0, 480)
MainFrame.Position = UDim2.new(0.5, -190, 0.5, -240)
MainFrame.BackgroundColor3 = Color3.fromRGB(8, 10, 25)
MainFrame.BackgroundTransparency = 0.08
MainFrame.BorderSizePixel = 0
MainFrame.ClipsDescendants = true
MainFrame.Active = true
MainFrame.Draggable = true
MainFrame.Parent = ScreenGui

-- Скругление
local mainCorner = Instance.new("UICorner")
mainCorner.CornerRadius = UDim.new(0, 24)
mainCorner.Parent = MainFrame

-- Неоновый градиент
local mainGradient = Instance.new("UIGradient")
mainGradient.Color = ColorSequence.new({
    ColorSequenceKeypoint.new(0, Color3.fromRGB(120, 50, 255)),
    ColorSequenceKeypoint.new(0.3, Color3.fromRGB(0, 200, 255)),
    ColorSequenceKeypoint.new(0.6, Color3.fromRGB(255, 50, 200)),
    ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 200, 50))
})
mainGradient.Rotation = 45
mainGradient.Parent = MainFrame

-- Внешняя обводка (неон)
local outerStroke = Instance.new("UIStroke")
outerStroke.Color = Color3.fromRGB(150, 100, 255)
outerStroke.Thickness = 2
outerStroke.Transparency = 0.2
outerStroke.Parent = MainFrame

-- Внутренняя обводка
local innerStroke = Instance.new("UIStroke")
innerStroke.Color = Color3.fromRGB(100, 200, 255)
innerStroke.Thickness = 1
innerStroke.Transparency = 0.5
innerStroke.Parent = MainFrame

-- Тень
local shadow = Instance.new("UIShadow")
shadow.Color = Color3.fromRGB(0, 0, 0)
shadow.Transparency = 0.6
shadow.Offset = Vector2.new(0, 10)
shadow.Size = 20
shadow.Parent = MainFrame

-- ============================================================
--  ЗАГОЛОВОК
-- ============================================================

local TitleBar = Instance.new("Frame")
TitleBar.Size = UDim2.new(1, 0, 0.12, 0)
TitleBar.Position = UDim2.new(0, 0, 0, 0)
TitleBar.BackgroundColor3 = Color3.fromRGB(15, 18, 40)
TitleBar.BackgroundTransparency = 0.15
TitleBar.BorderSizePixel = 0
TitleBar.Parent = MainFrame

local titleCorner = Instance.new("UICorner")
titleCorner.CornerRadius = UDim.new(0, 24)
titleCorner.Parent = TitleBar

-- Заголовок с анимацией
local Title = Instance.new("TextLabel")
Title.Size = UDim2.new(0.65, 0, 1, 0)
Title.Position = UDim2.new(0.04, 0, 0, 0)
Title.BackgroundTransparency = 1
Title.Text = "✦ Fantom 1.0"
Title.TextColor3 = Color3.fromRGB(200, 220, 255)
Title.TextScaled = true
Title.Font = Enum.Font.GothamBold
Title.TextXAlignment = Enum.TextXAlignment.Left
Title.Parent = TitleBar

-- Анимированная иконка
local titleIcon = Instance.new("TextLabel")
titleIcon.Size = UDim2.new(0.08, 0, 0.6, 0)
titleIcon.Position = UDim2.new(0.88, 0, 0.2, 0)
titleIcon.BackgroundTransparency = 1
titleIcon.Text = "◈"
titleIcon.TextColor3 = Color3.fromRGB(150, 200, 255)
titleIcon.TextScaled = true
titleIcon.Font = Enum.Font.GothamBold
titleIcon.Parent = TitleBar

-- Анимация иконки
task.spawn(function()
    while wait(0.4) do
        titleIcon.TextColor3 = Color3.fromRGB(200, 150, 255)
        wait(0.4)
        titleIcon.TextColor3 = Color3.fromRGB(150, 200, 255)
        wait(0.4)
        titleIcon.TextColor3 = Color3.fromRGB(255, 200, 150)
    end
end)

-- Кнопка скрыть/открыть
local HideBtn = Instance.new("TextButton")
HideBtn.Size = UDim2.new(0.1, 0, 0.65, 0)
HideBtn.Position = UDim2.new(0.78, 0, 0.17, 0)
HideBtn.BackgroundColor3 = Color3.fromRGB(50, 40, 90)
HideBtn.BackgroundTransparency = 0.3
HideBtn.Text = "−"
HideBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
HideBtn.TextScaled = true
HideBtn.Font = Enum.Font.GothamBold
HideBtn.BorderSizePixel = 1
HideBtn.BorderColor3 = Color3.fromRGB(150, 100, 255)
HideBtn.Parent = TitleBar

local hideCorner = Instance.new("UICorner")
hideCorner.CornerRadius = UDim.new(0, 10)
hideCorner.Parent = HideBtn

-- Кнопка закрыть (крестик)
local CloseBtn = Instance.new("TextButton")
CloseBtn.Size = UDim2.new(0.1, 0, 0.65, 0)
CloseBtn.Position = UDim2.new(0.89, 0, 0.17, 0)
CloseBtn.BackgroundColor3 = Color3.fromRGB(90, 40, 40)
CloseBtn.BackgroundTransparency = 0.3
CloseBtn.Text = "✕"
CloseBtn.TextColor3 = Color3.fromRGB(255, 100, 100)
CloseBtn.TextScaled = true
CloseBtn.Font = Enum.Font.GothamBold
CloseBtn.BorderSizePixel = 1
CloseBtn.BorderColor3 = Color3.fromRGB(200, 100, 100)
CloseBtn.Parent = TitleBar

local closeCorner = Instance.new("UICorner")
closeCorner.CornerRadius = UDim.new(0, 10)
closeCorner.Parent = CloseBtn

-- ============================================================
--  СТАТУСНАЯ СТРОКА
-- ============================================================

local StatusBar = Instance.new("Frame")
StatusBar.Size = UDim2.new(1, 0, 0.06, 0)
StatusBar.Position = UDim2.new(0, 0, 0.12, 0)
StatusBar.BackgroundColor3 = Color3.fromRGB(20, 25, 50)
StatusBar.BackgroundTransparency = 0.5
StatusBar.BorderSizePixel = 0
StatusBar.Parent = MainFrame

local StatusText = Instance.new("TextLabel")
StatusText.Size = UDim2.new(1, 0, 1, 0)
StatusText.Position = UDim2.new(0, 0, 0, 0)
StatusText.BackgroundTransparency = 1
StatusText.Text = "🔍 Найдено: 0 объектов"
StatusText.TextColor3 = Color3.fromRGB(150, 180, 220)
StatusText.TextScaled = true
StatusText.Font = Enum.Font.Gotham
StatusText.TextXAlignment = Enum.TextXAlignment.Center
StatusText.Parent = StatusBar

-- ============================================================
--  КОНТЕНТ
-- ============================================================

local Content = Instance.new("Frame")
Content.Size = UDim2.new(1, 0, 0.82, 0)
Content.Position = UDim2.new(0, 0, 0.18, 0)
Content.BackgroundTransparency = 1
Content.Parent = MainFrame

-- ============================================================
--  КНОПКА ESP (ГЛАВНАЯ)
-- ============================================================

local ESPBtn = Instance.new("TextButton")
ESPBtn.Size = UDim2.new(0.92, 0, 0.1, 0)
ESPBtn.Position = UDim2.new(0.04, 0, 0.01, 0)
ESPBtn.BackgroundColor3 = Color3.fromRGB(30, 35, 65)
ESPBtn.BackgroundTransparency = 0.1
ESPBtn.Text = "🔮 ESP: ВЫКЛ"
ESPBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
ESPBtn.TextScaled = true
ESPBtn.Font = Enum.Font.GothamBold
ESPBtn.BorderSizePixel = 2
ESPBtn.BorderColor3 = Color3.fromRGB(100, 150, 255)
ESPBtn.Parent = Content

local espCorner = Instance.new("UICorner")
espCorner.CornerRadius = UDim.new(0, 14)
espCorner.Parent = ESPBtn

-- Анимация при наведении
ESPBtn.MouseEnter:Connect(function()
    TweenService:Create(ESPBtn, TweenInfo.new(0.1), {BackgroundTransparency = 0.0}):Play()
end)
ESPBtn.MouseLeave:Connect(function()
    TweenService:Create(ESPBtn, TweenInfo.new(0.1), {BackgroundTransparency = 0.1}):Play()
end)

-- ============================================================
--  КНОПКИ "ВСЕ" И "СБРОС"
-- ============================================================

local AllBtn = Instance.new("TextButton")
AllBtn.Size = UDim2.new(0.44, 0, 0.09, 0)
AllBtn.Position = UDim2.new(0.04, 0, 0.12, 0)
AllBtn.BackgroundColor3 = Color3.fromRGB(30, 55, 30)
AllBtn.BackgroundTransparency = 0.2
AllBtn.Text = "✦ Все"
AllBtn.TextColor3 = Color3.fromRGB(150, 255, 150)
AllBtn.TextScaled = true
AllBtn.Font = Enum.Font.Gotham
AllBtn.BorderSizePixel = 1
AllBtn.BorderColor3 = Color3.fromRGB(100, 200, 100)
AllBtn.Parent = Content

local allCorner = Instance.new("UICorner")
allCorner.CornerRadius = UDim.new(0, 10)
allCorner.Parent = AllBtn

local ClearBtn = Instance.new("TextButton")
ClearBtn.Size = UDim2.new(0.44, 0, 0.09, 0)
ClearBtn.Position = UDim2.new(0.52, 0, 0.12, 0)
ClearBtn.BackgroundColor3 = Color3.fromRGB(55, 30, 30)
ClearBtn.BackgroundTransparency = 0.2
ClearBtn.Text = "✕ Сброс"
ClearBtn.TextColor3 = Color3.fromRGB(255, 150, 150)
ClearBtn.TextScaled = true
ClearBtn.Font = Enum.Font.Gotham
ClearBtn.BorderSizePixel = 1
ClearBtn.BorderColor3 = Color3.fromRGB(200, 100, 100)
ClearBtn.Parent = Content

local clearCorner = Instance.new("UICorner")
clearCorner.CornerRadius = UDim.new(0, 10)
clearCorner.Parent = ClearBtn

-- ============================================================
--  КНОПКА ОБНОВИТЬ
-- ============================================================

local RefreshBtn = Instance.new("TextButton")
RefreshBtn.Size = UDim2.new(0.44, 0, 0.09, 0)
RefreshBtn.Position = UDim2.new(0.04, 0, 0.22, 0)
RefreshBtn.BackgroundColor3 = Color3.fromRGB(30, 40, 70)
RefreshBtn.BackgroundTransparency = 0.2
RefreshBtn.Text = "⟳ Обновить"
RefreshBtn.TextColor3 = Color3.fromRGB(200, 220, 255)
RefreshBtn.TextScaled = true
RefreshBtn.Font = Enum.Font.Gotham
RefreshBtn.BorderSizePixel = 1
RefreshBtn.BorderColor3 = Color3.fromRGB(100, 150, 200)
RefreshBtn.Parent = Content

local refreshCorner = Instance.new("UICorner")
refreshCorner.CornerRadius = UDim.new(0, 10)
refreshCorner.Parent = RefreshBtn

-- ============================================================
--  КНОПКИ РЕДКОСТЕЙ
-- ============================================================

local RarityButtons = {}

local function CreateRarityButton(rarityKey, color, yPos)
    local rusName = RarityConfig[rarityKey].Rus
    local icon = RarityConfig[rarityKey].Icon
    local isEnabled = RarityConfig[rarityKey].Enabled
    
    local btn = Instance
