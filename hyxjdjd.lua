-- [[ DeltaUserMenu: Fruits & Chests Custom UI Edition ]] --
local CoreGui = game:GetService("CoreGui")
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local TweenService = game:GetService("TweenService")
local LocalPlayer = Players.LocalPlayer

-- Автоматическая очистка старых версий при перезапуске
local function cleanOldMenu()
    local existingInCore = CoreGui:FindFirstChild("DeltaUserMenuGui")
    if existingInCore then existingInCore:Destroy() end
    local playerGui = LocalPlayer:FindFirstChildOfClass("PlayerGui")
    if playerGui then
        local existingInGui = playerGui:FindFirstChild("DeltaUserMenuGui")
        if existingInGui then existingInGui:Destroy() end
    end
end
cleanOldMenu()
task.wait(0.1)

-- Создание основы графического интерфейса
local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "DeltaUserMenuGui"
ScreenGui.ResetOnSpawn = false

local success, err = pcall(function()
    ScreenGui.Parent = CoreGui
end)
if not success then
    ScreenGui.Parent = LocalPlayer:WaitForChild("PlayerGui")
end

-- Главное меню (размер увеличен для двух тумблеров)
local MainFrame = Instance.new("Frame")
MainFrame.Name = "MainFrame"
MainFrame.Size = UDim2.new(0, 300, 0, 200)
MainFrame.Position = UDim2.new(0.5, -150, 0.4, -100)
MainFrame.BackgroundColor3 = Color3.fromRGB(15, 15, 20)
MainFrame.BorderSizePixel = 0
MainFrame.Active = true
MainFrame.Draggable = true
MainFrame.Parent = ScreenGui

local MainCorner = Instance.new("UICorner")
MainCorner.CornerRadius = UDim.new(0, 12)
MainCorner.Parent = MainFrame

local MainStroke = Instance.new("UIStroke")
MainStroke.Thickness = 1.5
MainStroke.Color = Color3.fromRGB(0, 180, 255)
MainStroke.Parent = MainFrame

-- Заголовок меню
local Title = Instance.new("TextLabel")
Title.Size = UDim2.new(1, 0, 0, 45)
Title.BackgroundTransparency = 1
Title.Text = "DELTAUSER MENU"
Title.TextColor3 = Color3.fromRGB(255, 255, 255)
Title.TextSize = 16
Title.Font = Enum.Font.GothamBold
Title.Parent = MainFrame

-- Информационная строка статуса
local StatusLabel = Instance.new("TextLabel")
StatusLabel.Size = UDim2.new(1, -30, 0, 30)
StatusLabel.Position = UDim2.new(0, 15, 0, 155)
StatusLabel.BackgroundTransparency = 1
StatusLabel.Text = "Статус: Ожидание"
StatusLabel.TextColor3 = Color3.fromRGB(150, 150, 150)
StatusLabel.TextSize = 12
StatusLabel.Font = Enum.Font.GothamSemibold
StatusLabel.TextXAlignment = Enum.TextXAlignment.Left
StatusLabel.Parent = MainFrame

-- Глобальные переменные потоков
local isFruitToggled = false
local isChestToggled = false
local fruitThread = nil
local chestThread = nil

-- Шаблон для быстрого и красивого создания переключателей
local function createToggle(labelText, yPos, callback)
    local Label = Instance.new("TextLabel")
    Label.Size = UDim2.new(0, 180, 0, 34)
    Label.Position = UDim2.new(0, 15, 0, yPos)
    Label.BackgroundTransparency = 1
    Label.Text = labelText
    Label.TextColor3 = Color3.fromRGB(220, 220, 220)
    Label.TextSize = 13
    Label.TextXAlignment = Enum.TextXAlignment.Left
    Label.Font = Enum.Font.GothamSemibold
    Label.Parent = MainFrame

    local SwitchBg = Instance.new("TextButton")
    SwitchBg.Size = UDim2.new(0, 56, 0, 26)
    SwitchBg.Position = UDim2.new(1, -71, 0, yPos + 4)
    SwitchBg.BackgroundColor3 = Color3.fromRGB(40, 40, 45)
    SwitchBg.Text = ""
    SwitchBg.AutoButtonColor = false
    SwitchBg.Parent = MainFrame

    local SwitchCorner = Instance.new("UICorner")
    SwitchCorner.CornerRadius = UDim.new(1, 0)
    SwitchCorner.Parent = SwitchBg

    local SliderCircle = Instance.new("Frame")
    SliderCircle.Size = UDim2.new(0, 20, 0, 20)
    SliderCircle.Position = UDim2.new(0, 3, 0.5, -10)
    SliderCircle.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    SliderCircle.BorderSizePixel = 0
    SliderCircle.Parent = SwitchBg

    local CircleCorner = Instance.new("UICorner")
    CircleCorner.CornerRadius = UDim.new(1, 0)
    CircleCorner.Parent = SliderCircle

    local active = false
    SwitchBg.MouseButton1Click:Connect(function()
        active = not active
        if active then
            TweenService:Create(SliderCircle, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
                Position = UDim2.new(1, -23, 0.5, -10)
            }):Play()
            TweenService:Create(SwitchBg, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
                BackgroundColor3 = Color3.fromRGB(0, 180, 255)
            }):Play()
        else
            TweenService:Create(SliderCircle, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
                Position = UDim2.new(0, 3, 0.5, -10)
            }):Play()
            TweenService:Create(SwitchBg, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
                BackgroundColor3 = Color3.fromRGB(40, 40, 45)
            }):Play()
        end
        callback(active)
    end)
end

-- ====================================================================
-- ЛОГИКА ОПТИМИЗИРОВАННОГО ПОИСКА
-- ====================================================================

-- 1. Поиск фруктов на карте
local function findSpawnedFruit()
    for _, obj in ipairs(Workspace:GetChildren()) do
        if (obj:IsA("Tool") or obj:IsA("Model")) and string.find(obj.Name:lower(), "fruit") then
            local rootModel = obj:FindFirstAncestorOfClass("Model")
            if not (rootModel and rootModel:FindFirstChildOfClass("Humanoid")) then
                local targetPart = obj:FindFirstChild("Handle") 
                    or obj:FindFirstChildOfClass("Part") 
                    or obj:FindFirstChildOfClass("MeshPart")
                if targetPart then
                    return obj, targetPart
                end
            end
        end
    end
    return nil, nil
end

-- 2. Сбор сундуков без микрофризов (потоковое кэширование)
local function getActiveChests()
    local chests = {}
    local count = 0
    for _, v in ipairs(Workspace:GetDescendants()) do
        count = count + 1
        -- Умная разгрузка: каждые 350 итераций даем движку "вздохнуть", предотвращая лаги
        if count % 350 == 0 then task.wait() end 
        
        if v:IsA("Part") and string.find(v.Name:lower(), "chest") then
            table.insert(chests, v)
        end
    end
    return chests
end

-- ====================================================================
-- ИНИЦИАЛИЗАЦИЯ ФУНКЦИЙ
-- ====================================================================

-- Переключатель 1: Авто ТП к Фруктам
createToggle("Авто ТП к фруктам", 50, function(state)
    isFruitToggled = state
    if isFruitToggled then
        fruitThread = task.spawn(function()
            while isFruitToggled do
                local fruit, part = findSpawnedFruit()
                if fruit and part then
                    StatusLabel.Text = "Найден фрукт: " .. fruit.Name
                    StatusLabel.TextColor3 = Color3.fromRGB(0, 255, 120)
                    local char = LocalPlayer.Character
                    if char and char:FindFirstChild("HumanoidRootPart") then
                        char.HumanoidRootPart.Velocity = Vector3.new(0, 0, 0)
                        char.HumanoidRootPart.CFrame = part.CFrame * CFrame.new(0, 2.5, 0)
                    end
                    task.wait(1.5)
                else
                    StatusLabel.Text = "Поиск фруктов на карте..."
                    StatusLabel.TextColor3 = Color3.fromRGB(0, 180, 255)
                end
                task.wait(1)
            end
        end)
    else
        if fruitThread then
            task.cancel(fruitThread)
            fruitThread = nil
        end
        StatusLabel.Text = "Статус: Ожидание"
        StatusLabel.TextColor3 = Color3.fromRGB(150, 150, 150)
    end
end)

-- Переключатель 2: Авто сбор сундуков
createToggle("Авто сбор сундуков", 100, function(state)
    isChestToggled = state
    if isChestToggled then
        chestThread = task.spawn(function()
            local chestList = {}
            while isChestToggled do
                local char = LocalPlayer.Character
                local hrp = char and char:FindFirstChild("HumanoidRootPart")
                if not hrp then task.wait(1) continue end

                local closest = nil
                local minDist = math.huge
                local closestIndex = nil

                -- Поиск ближайшего сундука из закэшированного списка
                for i, chest in ipairs(chestList) do
                    if chest and chest.Parent then
                        local dist = (chest.Position - hrp.Position).Magnitude
                        if dist < minDist then
                            minDist = dist
                            closest = chest
                            closestIndex = i
                        end
                    else
                        table.remove(chestList, i)
                    end
                end

                if closest then
                    StatusLabel.Text = "Сбор: " .. closest.Name
                    StatusLabel.TextColor3 = Color3.fromRGB(255, 200, 0)
                    hrp.Velocity = Vector3.new(0, 0, 0)
                    hrp.CFrame = closest.CFrame * CFrame.new(0, 2, 0)
                    table.remove(chestList, closestIndex) -- удаляем из кэша после сбора
                    task.wait(0.6) -- задержка на успешную регистрацию сервером
                else
                    -- Если кэш пуст — сканируем карту заново
                    StatusLabel.Text = "Анализ карты на сундуки..."
                    StatusLabel.TextColor3 = Color3.fromRGB(0, 180, 255)
                    chestList = getActiveChests()
                    if #chestList == 0 then
                        StatusLabel.Text = "Сундуков нет, ожидание респавна..."
                        StatusLabel.TextColor3 = Color3.fromRGB(220, 80, 80)
                        task.wait(5)
                    end
                end
                task.wait(0.1)
            end
        end)
    else
        if chestThread then
            task.cancel(chestThread)
            chestThread = nil
        end
        StatusLabel.Text = "Статус: Ожидание"
        StatusLabel.TextColor3 = Color3.fromRGB(150, 150, 150)
    end
end)
