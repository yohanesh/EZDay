-- Tes UI Minimal (Tanpa loop/tween/workspace scan)
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local lp = Players.LocalPlayer
local pg = lp:WaitForChild("PlayerGui")
local gymRemote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Gym")

if pg:FindFirstChild("EZDayTest") then
	pg.EZDayTest:Destroy()
end

local gui = Instance.new("ScreenGui")
gui.Name = "EZDayTest"
gui.ResetOnSpawn = false
gui.Parent = pg

local box = Instance.new("Frame")
box.Size = UDim2.new(0, 210, 0, 150)
box.Position = UDim2.new(0.05, 0, 0.25, 0)
box.BackgroundColor3 = Color3.fromRGB(25, 25, 30)
box.Active = true
box.Draggable = true
box.Parent = gui

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, 0, 0, 28)
title.BackgroundColor3 = Color3.fromRGB(40, 40, 50)
title.Text = "EZDay Tes"
title.TextColor3 = Color3.fromRGB(255, 255, 255)
title.TextSize = 14
title.Parent = box

local clickOn = false
local clickBtn = Instance.new("TextButton")
clickBtn.Size = UDim2.new(0.9, 0, 0, 32)
clickBtn.Position = UDim2.new(0.05, 0, 0, 36)
clickBtn.BackgroundColor3 = Color3.fromRGB(160, 45, 45)
clickBtn.Text = "Auto Click: OFF"
clickBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
clickBtn.TextSize = 13
clickBtn.Parent = box

clickBtn.MouseButton1Click:Connect(function()
	clickOn = not clickOn
	clickBtn.Text = clickOn and "Auto Click: ON" or "Auto Click: OFF"
	clickBtn.BackgroundColor3 = clickOn and Color3.fromRGB(40, 140, 70) or Color3.fromRGB(160, 45, 45)
end)

local rebOn = false
local rebBtn = Instance.new("TextButton")
rebBtn.Size = UDim2.new(0.9, 0, 0, 32)
rebBtn.Position = UDim2.new(0.05, 0, 0, 74)
rebBtn.BackgroundColor3 = Color3.fromRGB(160, 45, 45)
rebBtn.Text = "Auto Rebirth: OFF"
rebBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
rebBtn.TextSize = 13
rebBtn.Parent = box

rebBtn.MouseButton1Click:Connect(function()
	rebOn = not rebOn
	rebBtn.Text = rebOn and "Auto Rebirth: ON" or "Auto Rebirth: OFF"
	rebBtn.BackgroundColor3 = rebOn and Color3.fromRGB(40, 140, 70) or Color3.fromRGB(160, 45, 45)
end)

local fps = 20
local fpsBtn = Instance.new("TextButton")
fpsBtn.Size = UDim2.new(0.9, 0, 0, 28)
fpsBtn.Position = UDim2.new(0.05, 0, 0, 112)
fpsBtn.BackgroundColor3 = Color3.fromRGB(55, 55, 70)
fpsBtn.Text = "FPS Cap: 20 (Tap -5)"
fpsBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
fpsBtn.TextSize = 12
fpsBtn.Parent = box

fpsBtn.MouseButton1Click:Connect(function()
	fps = fps - 5
	if fps < 5 then fps = 30 end
	fpsBtn.Text = "FPS Cap: " .. fps .. " (Tap -5)"
	pcall(function() if setfpscap then setfpscap(fps) end end)
end)

task.spawn(function()
	while gui.Parent do
		if clickOn then
			pcall(function() gymRemote:FireServer("Click") end)
		end
		task.wait(0.1)
	end
end)

task.spawn(function()
	while gui.Parent do
		if rebOn then
			pcall(function() gymRemote:FireServer("Rebirth") end)
		end
		task.wait(1)
	end
end)
