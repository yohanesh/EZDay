-- Auto Click & Auto Rebirth (Simple UI)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local LocalPlayer = Players.LocalPlayer

-- Target Remote
local GymRemote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Gym")

-- Status Toggle
local autoClick = false
local autoRebirth = false

-- Buat UI Sederhana
local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "EZDayGui"
ScreenGui.ResetOnSpawn = false
ScreenGui.Parent = game:GetService("CoreGui")

local Frame = Instance.new("Frame")
Frame.Size = UDim2.new(0, 170, 0, 115)
Frame.Position = UDim2.new(0.05, 0, 0.3, 0)
Frame.BackgroundColor3 = Color3.fromRGB(25, 25, 30)
Frame.BorderSizePixel = 0
Frame.Active = true
Frame.Draggable = true
Frame.Parent = ScreenGui

local Title = Instance.new("TextLabel")
Title.Size = UDim2.new(1, 0, 0, 28)
Title.BackgroundColor3 = Color3.fromRGB(35, 35, 45)
Title.Text = "EZDay Menu"
Title.TextColor3 = Color3.fromRGB(255, 255, 255)
Title.Font = Enum.Font.GothamBold
Title.TextSize = 13
Title.Parent = Frame

-- Tombol Auto Click
local ClickBtn = Instance.new("TextButton")
ClickBtn.Size = UDim2.new(0.9, 0, 0, 32)
ClickBtn.Position = UDim2.new(0.05, 0, 0, 35)
ClickBtn.BackgroundColor3 = Color3.fromRGB(180, 50, 50)
ClickBtn.Text = "Auto Click: OFF"
ClickBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
ClickBtn.Font = Enum.Font.GothamSemibold
ClickBtn.TextSize = 12
ClickBtn.Parent = Frame

-- Tombol Auto Rebirth
local RebirthBtn = Instance.new("TextButton")
RebirthBtn.Size = UDim2.new(0.9, 0, 0, 32)
RebirthBtn.Position = UDim2.new(0.05, 0, 0, 74)
RebirthBtn.BackgroundColor3 = Color3.fromRGB(180, 50, 50)
RebirthBtn.Text = "Auto Rebirth: OFF"
RebirthBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
RebirthBtn.Font = Enum.Font.GothamSemibold
RebirthBtn.TextSize = 12
RebirthBtn.Parent = Frame

-- Logika Tombol
ClickBtn.MouseButton1Click:Connect(function()
    autoClick = not autoClick
    ClickBtn.Text = autoClick and "Auto Click: ON" or "Auto Click: OFF"
    ClickBtn.BackgroundColor3 = autoClick and Color3.fromRGB(45, 160, 75) or Color3.fromRGB(180, 50, 50)
end)

RebirthBtn.MouseButton1Click:Connect(function()
    autoRebirth = not autoRebirth
    RebirthBtn.Text = autoRebirth and "Auto Rebirth: ON" or "Auto Rebirth: OFF"
    RebirthBtn.BackgroundColor3 = autoRebirth and Color3.fromRGB(45, 160, 75) or Color3.fromRGB(180, 50, 50)
end)

-- Loop Auto Click (10x per detik agar stabil)
task.spawn(function()
    while true do
        if autoClick then
            pcall(function()
                GymRemote:FireServer("Click")
            end)
        end
        task.wait(0.1)
    end
end)

-- Loop Auto Rebirth (cek setiap 1 detik)
task.spawn(function()
    while true do
        if autoRebirth then
            pcall(function()
                -- Mencoba remote Rebirth standar pada remote Gym
                GymRemote:FireServer("Rebirth")
                
                -- Cadangan: jika game memakai Remote terpisah bernama Rebirth
                local otherRebirth = ReplicatedStorage.Remotes:FindFirstChild("Rebirth")
                if otherRebirth and otherRebirth:IsA("RemoteEvent") then
                    otherRebirth:FireServer()
                end
            end)
        end
        task.wait(1)
    end
end)
