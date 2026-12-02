-- EZDay Hub v2 (Clean & Stable UI)
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")

local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")
local GymRemote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Gym")

-- Bersihkan GUI lama jika ada
for _, container in ipairs({PlayerGui, game:GetService("CoreGui")}) do
	local old = container:FindFirstChild("EZDayHub")
	if old then
		old:Destroy()
	end
end

local state = {
	autoClick = false,
	autoRebirth = false,
	autoGym = false,
	afkSaver = false,
	minimized = false,
	targetFps = 20,
	walking = false
}

local function setFps(fps)
	pcall(function()
		if setfpscap then
			setfpscap(fps)
		end
	end)
end

local function applyAfkSaver(active)
	setFps(active and state.targetFps or 60)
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

local function walkAndEnterGym()
	if state.walking then return end
	state.walking = true
	pcall(function()
		local char = LocalPlayer.Character
		local hum = char and char:FindFirstChildWhichIsA("Humanoid")
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if not hum or not root then return end

		local bestPos, bestPrompt, bestDist = nil, nil, math.huge
		for _, obj in ipairs(workspace:GetDescendants()) do
			local n = string.lower(obj.Name)
			if string.find(n, "gym") or string.find(n, "curl") or string.find(n, "lift") or string.find(n, "train") then
				local pos, prompt = nil, nil
				if obj:IsA("ProximityPrompt") then
					prompt = obj
					local p = obj.Parent
					if p and p:IsA("BasePart") then pos = p.Position
					elseif p and p:IsA("Model") and p.PrimaryPart then pos = p.PrimaryPart.Position end
				elseif obj:IsA("BasePart") then
					pos = obj.Position
					prompt = obj:FindFirstChildWhichIsA("ProximityPrompt", true)
				elseif obj:IsA("Model") then
					pos = obj.PrimaryPart and obj.PrimaryPart.Position or (obj:FindFirstChildWhichIsA("BasePart", true) and obj:FindFirstChildWhichIsA("BasePart", true).Position)
					prompt = obj:FindFirstChildWhichIsA("ProximityPrompt", true)
				end
				if pos then
					local d = (pos - root.Position).Magnitude
					if d < bestDist and d > 2 then
						bestDist, bestPos, bestPrompt = d, pos, prompt
					end
				end
			end
		end

		if bestPos then
			hum:MoveTo(bestPos)
			local t = 0
			while t < 7 and state.autoGym do
				if (root.Position - bestPos).Magnitude <= 6 then break end
				task.wait(0.2)
				t += 0.2
			end
		end

		if bestPrompt and bestPrompt.Enabled then
			pcall(function() fireproximityprompt(bestPrompt) end)
		end
		pcall(function() GymRemote:FireServer("Enter") end)
		pcall(function() GymRemote:FireServer("Start") end)
		pcall(function() GymRemote:FireServer("Train") end)
	end)
	state.walking = false
end

-- Buat ScreenGui di PlayerGui agar selalu tampil jelas
local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "EZDayHub"
ScreenGui.ResetOnSpawn = false
ScreenGui.DisplayOrder = 999
ScreenGui.IgnoreGuiInset = true
ScreenGui.Parent = PlayerGui

local EXP_H = 232
local MIN_H = 36

local Main = Instance.new("Frame")
Main.Size = UDim2.new(0, 228, 0, EXP_H)
Main.Position = UDim2.new(0.04, 0, 0.22, 0)
Main.BackgroundColor3 = Color3.fromRGB(20, 22, 28)
Main.BorderSizePixel = 0
Main.Active = true
Main.Draggable = true
Main.ClipsDescendants = true
Main.Parent = ScreenGui

Instance.new("UICorner", Main).CornerRadius = UDim2.new(0, 10)

local Top = Instance.new("Frame")
Top.Size = UDim2.new(1, 0, 0, MIN_H)
Top.BackgroundColor3 = Color3.fromRGB(30, 33, 42)
Top.BorderSizePixel = 0
Top.Parent = Main

local Title = Instance.new("TextLabel")
Title.Size = UDim2.new(1, -46, 1, 0)
Title.Position = UDim2.new(0, 12, 0, 0)
Title.BackgroundTransparency = 1
Title.Text = "EZDay"
Title.TextColor3 = Color3.fromRGB(255, 255, 255)
Title.Font = Enum.Font.GothamBold
Title.TextSize = 14
Title.TextXAlignment = Enum.TextXAlignment.Left
Title.Parent = Top

local MinBtn = Instance.new("TextButton")
MinBtn.Size = UDim2.new(0, 26, 0, 24)
MinBtn.Position = UDim2.new(1, -32, 0.5, -12)
MinBtn.BackgroundColor3 = Color3.fromRGB(48, 52, 66)
MinBtn.Text = "-"
MinBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
MinBtn.Font = Enum.Font.GothamBold
MinBtn.TextSize = 14
MinBtn.Parent = Top
Instance.new("UICorner", MinBtn).CornerRadius = UDim2.new(0, 6)

local List = Instance.new("Frame")
List.Size = UDim2.new(1, -16, 1, -44)
List.Position = UDim2.new(0, 8, 0, 40)
List.BackgroundTransparency = 1
List.Parent = Main

local Layout = Instance.new("UIListLayout")
Layout.Padding = UDim2.new(0, 6)
Layout.SortOrder = Enum.SortOrder.LayoutOrder
Layout.Parent = List

local function addToggle(name, order, onToggle)
	local Btn = Instance.new("TextButton")
	Btn.Size = UDim2.new(1, 0, 0, 34)
	Btn.BackgroundColor3 = Color3.fromRGB(34, 37, 48)
	Btn.Text = name .. ": OFF"
	Btn.TextColor3 = Color3.fromRGB(240, 240, 240)
	Btn.Font = Enum.Font.GothamSemibold
	Btn.TextSize = 12
	Btn.LayoutOrder = order
	Btn.Parent = List
	Instance.new("UICorner", Btn).CornerRadius = UDim2.new(0, 8)

	local on = false
	Btn.MouseButton1Click:Connect(function()
		on = not on
		Btn.Text = name .. (on and ": ON" or ": OFF")
		Btn.BackgroundColor3 = on and Color3.fromRGB(38, 145, 85) or Color3.fromRGB(34, 37, 48)
		onToggle(on)
	end)
end

addToggle("Auto Click", 1, function(v) state.autoClick = v end)
addToggle("Auto Rebirth", 2, function(v) state.autoRebirth = v end)
addToggle("Auto Walk & Gym", 3, function(v)
	state.autoGym = v
	if v then task.spawn(walkAndEnterGym) end
end)

-- Kontrol FPS (-5 / +5, min 5, max 30)
local FpsBox = Instance.new("Frame")
FpsBox.Size = UDim2.new(1, 0, 0, 34)
FpsBox.BackgroundColor3 = Color3.fromRGB(34, 37, 48)
FpsBox.BorderSizePixel = 0
FpsBox.LayoutOrder = 4
FpsBox.Parent = List
Instance.new("UICorner", FpsBox).CornerRadius = UDim2.new(0, 8)

local FpsTxt = Instance.new("TextLabel")
FpsTxt.Size = UDim2.new(1, -92, 1, 0)
FpsTxt.Position = UDim2.new(0, 10, 0, 0)
FpsTxt.BackgroundTransparency = 1
FpsTxt.Text = "FPS: 20"
FpsTxt.TextColor3 = Color3.fromRGB(240, 240, 240)
FpsTxt.Font = Enum.Font.GothamSemibold
FpsTxt.TextSize = 12
FpsTxt.TextXAlignment = Enum.TextXAlignment.Left
FpsTxt.Parent = FpsBox

local SubBtn = Instance.new("TextButton")
SubBtn.Size = UDim2.new(0, 38, 0, 24)
SubBtn.Position = UDim2.new(1, -84, 0.5, -12)
SubBtn.BackgroundColor3 = Color3.fromRGB(55, 60, 76)
SubBtn.Text = "-5"
SubBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
SubBtn.Font = Enum.Font.GothamBold
SubBtn.TextSize = 11
SubBtn.Parent = FpsBox
Instance.new("UICorner", SubBtn).CornerRadius = UDim2.new(0, 6)

local AddBtn = Instance.new("TextButton")
AddBtn.Size = UDim2.new(0, 38, 0, 24)
AddBtn.Position = UDim2.new(1, -42, 0.5, -12)
AddBtn.BackgroundColor3 = Color3.fromRGB(55, 60, 76)
AddBtn.Text = "+5"
AddBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
AddBtn.Font = Enum.Font.GothamBold
AddBtn.TextSize = 11
AddBtn.Parent = FpsBox
Instance.new("UICorner", AddBtn).CornerRadius = UDim2.new(0, 6)

local function refreshFps()
	FpsTxt.Text = "FPS: " .. tostring(state.targetFps)
	if state.afkSaver then
		setFps(state.targetFps)
	end
end

SubBtn.MouseButton1Click:Connect(function()
	state.targetFps = math.clamp(state.targetFps - 5, 5, 30)
	refreshFps()
end)

AddBtn.MouseButton1Click:Connect(function()
	state.targetFps = math.clamp(state.targetFps + 5, 5, 30)
	refreshFps()
end)

addToggle("AFK Saver", 5, function(v)
	state.afkSaver = v
	applyAfkSaver(v)
end)

MinBtn.MouseButton1Click:Connect(function()
	state.minimized = not state.minimized
	MinBtn.Text = state.minimized and "+" or "-"
	TweenService:Create(Main, TweenInfo.new(0.18), {
		Size = state.minimized and UDim2.new(0, 228, 0, MIN_H) or UDim2.new(0, 228, 0, EXP_H)
	}):Play()
end)

task.spawn(function()
	while ScreenGui.Parent do
		if state.autoClick then
			pcall(function() GymRemote:FireServer("Click") end)
		end
		task.wait(0.1)
	end
end)

task.spawn(function()
	while ScreenGui.Parent do
		if state.autoRebirth then
			pcall(function()
				GymRemote:FireServer("Rebirth")
				local r = ReplicatedStorage.Remotes:FindFirstChild("Rebirth")
				if r and r:IsA("RemoteEvent") then r:FireServer() end
			end)
		end
		task.wait(1)
	end
end)

task.spawn(function()
	while ScreenGui.Parent do
		if state.autoGym and not state.walking then
			walkAndEnterGym()
		end
		task.wait(4)
	end
end)
