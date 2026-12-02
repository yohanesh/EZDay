-- EZDay Hub | Lightweight Modern UI
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")
local CoreGui = game:GetService("CoreGui")

local GymRemote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Gym")

-- Hapus UI lama jika script dijalankan ulang
local parentGui = (gethui and gethui()) or CoreGui
if parentGui:FindFirstChild("EZDayHub") then
    parentGui:FindFirstChild("EZDayHub"):Destroy()
end

-- State
local state = {
    autoClick = false,
    autoRebirth = false,
    afkSaver = false,
    minimized = false
}

-- ScreenGui
local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "EZDayHub"
ScreenGui.ResetOnSpawn = false
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
ScreenGui.Parent = parentGui

-- Main Container
local Main = Instance.new("Frame")
Main.Name = "Main"
Main.Size = UDim2.new(0, 220, 0, 182)
Main.Position = UDim2.new(0.05, 0, 0.28, 0)
Main.BackgroundColor3 = Color3.fromRGB(18, 19, 24)
Main.BorderSizePixel = 0
Main.Active = true
Main.Draggable = true
Main.ClipsDescendants = true
Main.Parent = ScreenGui

local MainCorner = Instance.new("UICorner")
MainCorner.CornerRadius = UDim.new(0, 12)
MainCorner.Parent = Main

local MainStroke = Instance.new("UIStroke")
MainStroke.Color = Color3.fromRGB(48, 52, 66)
MainStroke.Thickness = 1.2
MainStroke.Parent = Main

-- Top Bar
local TopBar = Instance.new("Frame")
TopBar.Size = UDim2.new(1, 0, 0, 36)
TopBar.BackgroundColor3 = Color3.fromRGB(24, 26, 33)
TopBar.BorderSizePixel = 0
TopBar.Parent = Main

local TopCorner = Instance.new("UICorner")
TopCorner.CornerRadius = UDim.new(0, 12)
TopCorner.Parent = TopBar

-- Accent Dot
local Dot = Instance.new("Frame")
Dot.Size = UDim2.new(0, 8, 0, 8)
Dot.Position = UDim2.new(0, 12, 0.5, -4)
Dot.BackgroundColor3 = Color3.fromRGB(245, 175, 45)
Dot.BorderSizePixel = 0
Dot.Parent = TopBar

local DotCorner = Instance.new("UICorner")
DotCorner.CornerRadius = UDim.new(1, 0)
DotCorner.Parent = Dot

-- Title
local Title = Instance.new("TextLabel")
Title.Size = UDim2.new(1, -60, 1, 0)
Title.Position = UDim2.new(0, 26, 0, 0)
Title.BackgroundTransparency = 1
Title.Text = "EZDay"
Title.TextColor3 = Color3.fromRGB(240, 242, 248)
Title.Font = Enum.Font.GothamBold
Title.TextSize = 14
Title.TextXAlignment = Enum.TextXAlignment.Left
Title.Parent = TopBar

-- Minimize Button
local MinBtn = Instance.new("TextButton")
MinBtn.Size = UDim2.new(0, 26, 0, 26)
MinBtn.Position = UDim2.new(1, -32, 0.5, -13)
MinBtn.BackgroundColor3 = Color3.fromRGB(34, 37, 48)
MinBtn.Text = "−"
MinBtn.TextColor3 = Color3.fromRGB(200, 205, 220)
MinBtn.Font = Enum.Font.GothamBold
MinBtn.TextSize = 16
MinBtn.AutoButtonColor = false
MinBtn.Parent = TopBar

local MinCorner = Instance.new("UICorner")
MinCorner.CornerRadius = UDim.new(0, 7)
MinCorner.Parent = MinBtn

-- Content Container
local Content = Instance.new("Frame")
Content.Size = UDim2.new(1, -20, 1, -46)
Content.Position = UDim2.new(0, 10, 0, 42)
Content.BackgroundTransparency = 1
Content.Parent = Main

local ListLayout = Instance.new("UIListLayout")
ListLayout.Padding = UDim.new(0, 8)
ListLayout.SortOrder = Enum.SortOrder.LayoutOrder
ListLayout.Parent = Content

-- Helper pembuat row toggle modern
local function createToggle(labelText, order, callback)
    local Row = Instance.new("TextButton")
    Row.Size = UDim2.new(1, 0, 0, 38)
    Row.BackgroundColor3 = Color3.fromRGB(26, 28, 36)
    Row.Text = ""
    Row.AutoButtonColor = false
    Row.LayoutOrder = order
    Row.Parent = Content

    local RowCorner = Instance.new("UICorner")
    RowCorner.CornerRadius = UDim.new(0, 9)
    RowCorner.Parent = Row

    local RowStroke = Instance.new("UIStroke")
    RowStroke.Color = Color3.fromRGB(40, 43, 55)
    RowStroke.Thickness = 1
    RowStroke.Parent = Row

    local Label = Instance.new("TextLabel")
    Label.Size = UDim2.new(1, -60, 1, 0)
    Label.Position = UDim2.new(0, 12, 0, 0)
    Label.BackgroundTransparency = 1
    Label.Text = labelText
    Label.TextColor3 = Color3.fromRGB(220, 224, 235)
    Label.Font = Enum.Font.GothamMedium
    Label.TextSize = 12
    Label.TextXAlignment = Enum.TextXAlignment.Left
    Label.Parent = Row

    -- Switch Pill
    local Pill = Instance.new("Frame")
    Pill.Size = UDim2.new(0, 38, 0, 20)
    Pill.Position = UDim2.new(1, -48, 0.5, -10)
    Pill.BackgroundColor3 = Color3.fromRGB(48, 52, 65)
    Pill.BorderSizePixel = 0
    Pill.Parent = Row

    local PillCorner = Instance.new("UICorner")
    PillCorner.CornerRadius = UDim.new(1, 0)
    PillCorner.Parent = Pill

    local Knob = Instance.new("Frame")
    Knob.Size = UDim2.new(0, 14, 0, 14)
    Knob.Position = UDim2.new(0, 3, 0.5, -7)
    Knob.BackgroundColor3 = Color3.fromRGB(240, 242, 248)
    Knob.BorderSizePixel = 0
    Knob.Parent = Pill

    local KnobCorner = Instance.new("UICorner")
    KnobCorner.CornerRadius = UDim.new(1, 0)
    KnobCorner.Parent = Knob

    local enabled = false
    local tweenInfo = TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

    Row.MouseButton1Click:Connect(function()
        enabled = not enabled
        TweenService:Create(Pill, tweenInfo, {
            BackgroundColor3 = enabled and Color3.fromRGB(46, 184, 114) or Color3.fromRGB(48, 52, 65)
        }):Play()
        TweenService:Create(Knob, tweenInfo, {
            Position = enabled and UDim2.new(1, -17, 0.5, -7) or UDim2.new(0, 3, 0.5, -7)
        }):Play()
        TweenService:Create(RowStroke, tweenInfo, {
            Color = enabled and Color3.fromRGB(46, 184, 114) or Color3.fromRGB(40, 43, 55)
        }):Play()
        callback(enabled)
    end)
end

-- Fungsi AFK Saver (Low Graphic + 20 FPS)
local function applyAfkSaver(active)
    pcall(function()
        if setfpscap then
            setfpscap(active and 20 or 60)
        end
    end)
    pcall(function()
        settings().Rendering.QualityLevel = active and Enum.QualityLevel.Level01 or Enum.QualityLevel.Automatic
    end)
    pcall(function()
        Lighting.GlobalShadows = not active
        for _, v in ipairs(Lighting:GetDescendants()) do
            if v:IsA("BloomEffect") or v:IsA("SunRaysEffect") or v:IsA("DepthOfFieldEffect") or v:IsA("BlurEffect") then
                v.Enabled = not active
            end
        end
        if active then
            for _, obj in ipairs(workspace:GetDescendants()) do
                if obj:IsA("BasePart") then
                    obj.Material = Enum.Material.SmoothPlastic
                    obj.CastShadow = false
                elseif obj:IsA("ParticleEmitter") or obj:IsA("Trail") or obj:IsA("Beam") then
                    obj.Enabled = false
                end
            end
        end
    end)
end

-- Pasang 3 Toggle Utama
createToggle("Auto Click", 1, function(v)
    state.autoClick = v
end)

createToggle("Auto Rebirth", 2, function(v)
    state.autoRebirth = v
end)

createToggle("AFK Saver (20 FPS)", 3, function(v)
    state.afkSaver = v
    applyAfkSaver(v)
end)

-- Animasi Minimize
MinBtn.MouseButton1Click:Connect(function()
    state.minimized = not state.minimized
    MinBtn.Text = state.minimized and "+" or "−"
    TweenService:Create(Main, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
        Size = state.minimized and UDim2.new(0, 220, 0, 36) or UDim2.new(0, 220, 0, 182)
    }):Play()
end)

-- Loop Auto Click
task.spawn(function()
    while ScreenGui.Parent do
        if state.autoClick then
            pcall(function()
                GymRemote:FireServer("Click")
            end)
        end
        task.wait(0.1)
    end
end)

-- Loop Auto Rebirth
task.spawn(function()
    while ScreenGui.Parent do
        if state.autoRebirth then
            pcall(function()
                GymRemote:FireServer("Rebirth")
                local otherRebirth = ReplicatedStorage.Remotes:FindFirstChild("Rebirth")
                if otherRebirth and otherRebirth:IsA("RemoteEvent") then
                    otherRebirth:FireServer()
                end
            end)
        end
        task.wait(1)
    end
end)
