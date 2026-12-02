-- EZDay Hub | Lightweight Modern UI + Auto Walk Gym + Custom FPS (5 - 30)
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")
local CoreGui = game:GetService("CoreGui")

local LocalPlayer = Players.LocalPlayer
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
	autoGym = false,
	afkSaver = false,
	minimized = false,
	targetFps = 20, -- Rentang: 5 sampai 30 FPS
	walkingToGym = false
}

local MIN_FPS = 5
local MAX_FPS = 30

-- Fungsi terapkan FPS
local function applyFpsCap()
	pcall(function()
		if setfpscap then
			setfpscap(state.targetFps)
		end
	end)
end

-- Fungsi AFK Saver (Low Graphic + FPS aktif)
local function applyAfkSaver(active)
	if active then
		applyFpsCap()
	else
		pcall(function()
			if setfpscap then
				setfpscap(60)
			end
		end)
	end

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

-- Cari target posisi/prompt Gym terdekat
local function findGymTarget()
	local char = LocalPlayer.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not root then
		return nil
	end

	local bestPos = nil
	local bestPrompt = nil
	local bestDist = math.huge

	for _, obj in ipairs(workspace:GetDescendants()) do
		local n = string.lower(obj.Name)
		if string.find(n, "gym") or string.find(n, "curl") or string.find(n, "lift") or string.find(n, "train") then
			local pos = nil
			local prompt = nil

			if obj:IsA("ProximityPrompt") then
				prompt = obj
				local parent = obj.Parent
				if parent and parent:IsA("BasePart") then
					pos = parent.Position
				elseif parent and parent:IsA("Model") and parent.PrimaryPart then
					pos = parent.PrimaryPart.Position
				end
			elseif obj:IsA("BasePart") then
				pos = obj.Position
				prompt = obj:FindFirstChildWhichIsA("ProximityPrompt", true)
			elseif obj:IsA("Model") then
				if obj.PrimaryPart then
					pos = obj.PrimaryPart.Position
				else
					local part = obj:FindFirstChildWhichIsA("BasePart", true)
					if part then
						pos = part.Position
					end
				end
				prompt = obj:FindFirstChildWhichIsA("ProximityPrompt", true)
			end

			if pos then
				local dist = (pos - root.Position).Magnitude
				if dist < bestDist and dist > 2 then
					bestDist = dist
					bestPos = pos
					bestPrompt = prompt
				end
			end
		end
	end

	return bestPos, bestPrompt
end

-- Jalan ke Gym lalu coba masuk mode training
local function walkAndEnterGym()
	if state.walkingToGym then
		return
	end
	state.walkingToGym = true

	pcall(function()
		local char = LocalPlayer.Character
		local humanoid = char and char:FindFirstChildWhichIsA("Humanoid")
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if not humanoid or not root then
			return
		end

		local targetPos, prompt = findGymTarget()
		if targetPos then
			humanoid:MoveTo(targetPos)
			local reached = false
			local conn
			conn = humanoid.MoveToFinished:Connect(function(ok)
				reached = true
				if conn then
					conn:Disconnect()
				end
			end)

			local timer = 0
			while not reached and timer < 8 and state.autoGym do
				if (root.Position - targetPos).Magnitude <= 6 then
					break
				end
				task.wait(0.2)
				timer += 0.2
			end
			if conn then
				conn:Disconnect()
			end
		end

		if prompt and prompt.Enabled then
			pcall(function()
				fireproximityprompt(prompt)
			end)
		end

		-- Coba pemicu remote umum jika game memakai argumen masuk/train
		pcall(function()
			GymRemote:FireServer("Enter")
		end)
		pcall(function()
			GymRemote:FireServer("Start")
		end)
		pcall(function()
			GymRemote:FireServer("Train")
		end)
	end)

	state.walkingToGym = false
end

-- ScreenGui
local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "EZDayHub"
ScreenGui.ResetOnSpawn = false
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
ScreenGui.Parent = parentGui

-- Main Container (diperlebar sedikit agar muat kontrol FPS)
local EXPANDED_HEIGHT = 234
local MIN_HEIGHT = 36

local Main = Instance.new("Frame")
Main.Name = "Main"
Main.Size = UDim2.new(0, 232, 0, EXPANDED_HEIGHT)
Main.Position = UDim2.new(0.05, 0, 0.24, 0)
Main.BackgroundColor3 = Color3.fromRGB(18, 19, 24)
Main.BorderSizePixel = 0
Main.Active = true
Main.Draggable = true
Main.ClipsDescendants = true
Main.Parent = ScreenGui

local MainCorner = Instance.new("UICorner")
MainCorner.CornerRadius = UDim2.new(0, 12)
MainCorner.Parent = Main

local MainStroke = Instance.new("UIStroke")
MainStroke.Color = Color3.fromRGB(48, 52, 66)
MainStroke.Thickness = 1.2
MainStroke.Parent = Main

-- Top Bar
local TopBar = Instance.new("Frame")
TopBar.Size = UDim2.new(1, 0, 0, MIN_HEIGHT)
TopBar.BackgroundColor3 = Color3.fromRGB(24, 26, 33)
TopBar.BorderSizePixel = 0
TopBar.Parent = Main

local TopCorner = Instance.new("UICorner")
TopCorner.CornerRadius = UDim2.new(0, 12)
TopCorner.Parent = TopBar

local Dot = Instance.new("Frame")
Dot.Size = UDim2.new(0, 8, 0, 8)
Dot.Position = UDim2.new(0, 12, 0.5, -4)
Dot.BackgroundColor3 = Color3.fromRGB(245, 175, 45)
Dot.BorderSizePixel = 0
Dot.Parent = TopBar

local DotCorner = Instance.new("UICorner")
DotCorner.CornerRadius = UDim2.new(1, 0)
DotCorner.Parent = Dot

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
MinCorner.CornerRadius = UDim2.new(0, 7)
MinCorner.Parent = MinBtn

-- Content Container
local Content = Instance.new("Frame")
Content.Size = UDim2.new(1, -20, 1, -46)
Content.Position = UDim2.new(0, 10, 0, 42)
Content.BackgroundTransparency = 1
Content.Parent = Main

local ListLayout = Instance.new("UIListLayout")
ListLayout.Padding = UDim2.new(0, 7)
ListLayout.SortOrder = Enum.SortOrder.LayoutOrder
ListLayout.Parent = Content

-- Helper pembuat row toggle modern
local function createToggle(labelText, order, callback)
	local Row = Instance.new("TextButton")
	Row.Size = UDim2.new(1, 0, 0, 36)
	Row.BackgroundColor3 = Color3.fromRGB(26, 28, 36)
	Row.Text = ""
	Row.AutoButtonColor = false
	Row.LayoutOrder = order
	Row.Parent = Content

	local RowCorner = Instance.new("UICorner")
	RowCorner.CornerRadius = UDim2.new(0, 9)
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

	local Pill = Instance.new("Frame")
	Pill.Size = UDim2.new(0, 38, 0, 20)
	Pill.Position = UDim2.new(1, -48, 0.5, -10)
	Pill.BackgroundColor3 = Color3.fromRGB(48, 52, 65)
	Pill.BorderSizePixel = 0
	Pill.Parent = Row

	local PillCorner = Instance.new("UICorner")
	PillCorner.CornerRadius = UDim2.new(1, 0)
	PillCorner.Parent = Pill

	local Knob = Instance.new("Frame")
	Knob.Size = UDim2.new(0, 14, 0, 14)
	Knob.Position = UDim2.new(0, 3, 0.5, -7)
	Knob.BackgroundColor3 = Color3.fromRGB(240, 242, 248)
	Knob.BorderSizePixel = 0
	Knob.Parent = Pill

	local KnobCorner = Instance.new("UICorner")
	KnobCorner.CornerRadius = UDim2.new(1, 0)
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

-- Row Kontrol FPS (-5 / +5) dengan batas 5 sampai 30 FPS
local FpsRow = Instance.new("Frame")
FpsRow.Size = UDim2.new(1, 0, 0, 36)
FpsRow.BackgroundColor3 = Color3.fromRGB(26, 28, 36)
FpsRow.BorderSizePixel = 0
FpsRow.LayoutOrder = 4
FpsRow.Parent = Content

local FpsCorner = Instance.new("UICorner")
FpsCorner.CornerRadius = UDim2.new(0, 9)
FpsCorner.Parent = FpsRow

local FpsStroke = Instance.new("UIStroke")
FpsStroke.Color = Color3.fromRGB(40, 43, 55)
FpsStroke.Thickness = 1
FpsStroke.Parent = FpsRow

local FpsLabel = Instance.new("TextLabel")
FpsLabel.Size = UDim2.new(1, -96, 1, 0)
FpsLabel.Position = UDim2.new(0, 12, 0, 0)
FpsLabel.BackgroundTransparency = 1
FpsLabel.Text = "FPS Cap: " .. tostring(state.targetFps)
FpsLabel.TextColor3 = Color3.fromRGB(220, 224, 235)
FpsLabel.Font = Enum.Font.GothamMedium
FpsLabel.TextSize = 12
FpsLabel.TextXAlignment = Enum.TextXAlignment.Left
FpsLabel.Parent = FpsRow

local MinusBtn = Instance.new("TextButton")
MinusBtn.Size = UDim2.new(0, 38, 0, 24)
MinusBtn.Position = UDim2.new(1, -86, 0.5, -12)
MinusBtn.BackgroundColor3 = Color3.fromRGB(42, 46, 60)
MinusBtn.Text = "-5"
MinusBtn.TextColor3 = Color3.fromRGB(240, 242, 248)
MinusBtn.Font = Enum.Font.GothamBold
MinusBtn.TextSize = 11
MinusBtn.AutoButtonColor = false
MinusBtn.Parent = FpsRow

local MinusCorner = Instance.new("UICorner")
MinusCorner.CornerRadius = UDim2.new(0, 6)
MinusCorner.Parent = MinusBtn

local PlusBtn = Instance.new("TextButton")
PlusBtn.Size = UDim2.new(0, 38, 0, 24)
PlusBtn.Position = UDim2.new(1, -44, 0.5, -12)
PlusBtn.BackgroundColor3 = Color3.fromRGB(42, 46, 60)
PlusBtn.Text = "+5"
PlusBtn.TextColor3 = Color3.fromRGB(240, 242, 248)
PlusBtn.Font = Enum.Font.GothamBold
PlusBtn.TextSize = 11
PlusBtn.AutoButtonColor = false
PlusBtn.Parent = FpsRow

local PlusCorner = Instance.new("UICorner")
PlusCorner.CornerRadius = UDim2.new(0, 6)
PlusCorner.Parent = PlusBtn

local function updateFpsDisplay()
	FpsLabel.Text = "FPS Cap: " .. tostring(state.targetFps)
	if state.afkSaver then
		applyFpsCap()
	end
end

MinusBtn.MouseButton1Click:Connect(function()
	state.targetFps = math.clamp(state.targetFps - 5, MIN_FPS, MAX_FPS)
	updateFpsDisplay()
end)

PlusBtn.MouseButton1Click:Connect(function()
	state.targetFps = math.clamp(state.targetFps + 5, MIN_FPS, MAX_FPS)
	updateFpsDisplay()
end)

-- Pasang Toggle Fitur
createToggle("Auto Click", 1, function(v)
	state.autoClick = v
end)

createToggle("Auto Rebirth", 2, function(v)
	state.autoRebirth = v
end)

createToggle("Auto Walk & Gym", 3, function(v)
	state.autoGym = v
	if v then
		task.spawn(walkAndEnterGym)
	end
end)

createToggle("AFK Saver", 5, function(v)
	state.afkSaver = v
	applyAfkSaver(v)
end)

-- Animasi Minimize
MinBtn.MouseButton1Click:Connect(function()
	state.minimized = not state.minimized
	MinBtn.Text = state.minimized and "+" or "−"
	TweenService:Create(Main, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = state.minimized and UDim2.new(0, 232, 0, MIN_HEIGHT) or UDim2.new(0, 232, 0, EXPANDED_HEIGHT)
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

-- Loop Auto Walk & Enter Gym berkala (jika keluar arena atau habis respawn)
task.spawn(function()
	while ScreenGui.Parent do
		if state.autoGym and not state.walkingToGym then
			walkAndEnterGym()
		end
		task.wait(4)
	end
end)
