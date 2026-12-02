-- EZDay Hub v5 (Empty Non-1.5x Gym Slot + Auto Click TRAIN)
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local PathfindingService = game:GetService("PathfindingService")
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")
local GuiService = game:GetService("GuiService")
local VirtualInputManager = game:GetService("VirtualInputManager")

local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")
local GymRemote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Gym")

for _, container in ipairs({PlayerGui, game:GetService("CoreGui")}) do
	pcall(function()
		local old = container:FindFirstChild("EZDayHub")
		if old then
			old:Destroy()
		end
	end)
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

local function addCorner(instance, px)
	pcall(function()
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(0, px)
		c.Parent = instance
	end)
end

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

-- Cek apakah objek / sekitar objek berlabel 1.5x / heavy / premium
local function isPremiumOr15x(obj)
	local blockedKeywords = {"1.5", "15x", "1.5x", "heavy", "vip", "premium", "pass", "robux", "x1.5"}
	local function hasBlockedText(str)
		local s = string.lower(tostring(str or ""))
		for _, kw in ipairs(blockedKeywords) do
			if string.find(s, kw, 1, true) then
				return true
			end
		end
		return false
	end

	if hasBlockedText(obj.Name) then
		return true
	end

	for _, d in ipairs(obj:GetDescendants()) do
		if hasBlockedText(d.Name) then
			return true
		end
		if (d:IsA("TextLabel") or d:IsA("TextButton")) and hasBlockedText(d.Text) then
			return true
		end
	end

	return false
end

-- Cek apakah posisi dekat dengan pemain lain (dianggap sudah ditempati)
local function isOccupiedByOtherPlayer(pos)
	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= LocalPlayer and plr.Character then
			local otherRoot = plr.Character:FindFirstChild("HumanoidRootPart")
			if otherRoot and (otherRoot.Position - pos).Magnitude <= 8.5 then
				return true
			end
		end
	end
	return false
end

-- Cari slot/station gym kosong dan bukan 1.5x
local function findEmptyNormalGymTarget()
	local char = LocalPlayer.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not root then
		return nil
	end

	local bestData = nil
	local bestDist = math.huge

	for _, obj in ipairs(workspace:GetDescendants()) do
		if isPremiumOr15x(obj) then
			continue
		end

		local n = string.lower(obj.Name)
		local isCandidate = string.find(n, "gym") or string.find(n, "curl") or string.find(n, "lift") or string.find(n, "train") or string.find(n, "station") or string.find(n, "bench") or string.find(n, "rack")

		if isCandidate then
			local pos = nil
			local targetPart = nil
			local prompt = nil
			local clickDet = nil

			if obj:IsA("BasePart") then
				pos = obj.Position
				targetPart = obj
				prompt = obj:FindFirstChildWhichIsA("ProximityPrompt", true)
				clickDet = obj:FindFirstChildWhichIsA("ClickDetector", true)
			elseif obj:IsA("Model") then
				targetPart = obj.PrimaryPart or obj:FindFirstChildWhichIsA("BasePart", true)
				if targetPart then
					pos = targetPart.Position
				end
				prompt = obj:FindFirstChildWhichIsA("ProximityPrompt", true)
				clickDet = obj:FindFirstChildWhichIsA("ClickDetector", true)
			elseif obj:IsA("ProximityPrompt") or obj:IsA("ClickDetector") then
				local p = obj.Parent
				if p and p:IsA("BasePart") then
					pos = p.Position
					targetPart = p
				elseif p and p:IsA("Model") then
					targetPart = p.PrimaryPart or p:FindFirstChildWhichIsA("BasePart", true)
					if targetPart then pos = targetPart.Position end
				end
				if obj:IsA("ProximityPrompt") then prompt = obj end
				if obj:IsA("ClickDetector") then clickDet = obj end
			end

			if pos and not isOccupiedByOtherPlayer(pos) then
				local dist = (pos - root.Position).Magnitude
				if dist < bestDist and dist > 2 then
					bestDist = dist
					bestData = {
						pos = pos,
						part = targetPart,
						prompt = prompt,
						click = clickDet,
						name = obj.Name
					}
				end
			end
		end
	end

	return bestData
end

-- Klik tombol TRAIN yang muncul di UI
local function clickTrainButton()
	local clicked = false

	for _, g in ipairs(PlayerGui:GetDescendants()) do
		if g:IsA("GuiObject") and g.Visible and g.AbsoluteSize.X > 10 and g.AbsoluteSize.Y > 10 then
			local txt = ""
			if g:IsA("TextButton") or g:IsA("TextLabel") then
				txt = string.lower(g.Text)
			end
			local nm = string.lower(g.Name)

			if string.find(txt, "train", 1, true) or string.find(nm, "train", 1, true) then
				local btn = g:IsA("GuiButton") and g or g:FindFirstAncestorWhichIsA("GuiButton")
				if btn and btn.Visible then
					pcall(function()
						if firesignal and btn.MouseButton1Click then
							firesignal(btn.MouseButton1Click)
							clicked = true
						end
					end)

					if not clicked then
						pcall(function()
							local absPos = btn.AbsolutePosition
							local absSize = btn.AbsoluteSize
							local cx = absPos.X + (absSize.X * 0.5)
							local cy = absPos.Y + (absSize.Y * 0.5) + GuiService:GetGuiInset().Y
							VirtualInputManager:SendMouseButtonEvent(cx, cy, 0, true, game, 1)
							task.wait(0.05)
							VirtualInputManager:SendMouseButtonEvent(cx, cy, 0, false, game, 1)
							clicked = true
						end)
					end
				end
			end
		end
	end

	if not clicked then
		pcall(function() GymRemote:FireServer("Train") end)
		pcall(function() GymRemote:FireServer("Start") end)
	end
end

-- Picu interaksi masuk saat tiba di slot kosong
local function triggerEnterGym(targetData)
	local char = LocalPlayer.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")

	if targetData then
		if targetData.prompt and targetData.prompt.Enabled then
			pcall(function()
				if fireproximityprompt then
					fireproximityprompt(targetData.prompt)
				end
			end)
		end

		if targetData.click then
			pcall(function()
				if fireclickdetector then
					fireclickdetector(targetData.click)
				end
			end)
		end

		if targetData.part and root and firetouchinterest then
			pcall(function()
				firetouchinterest(root, targetData.part, 0)
				task.wait(0.05)
				firetouchinterest(root, targetData.part, 1)
			end)
		end
	end

	task.wait(0.35)
	clickTrainButton()
end

-- Jalan ke slot kosong pakai PathfindingService + anti-stuck
local function walkAndEnterGym()
	if state.walking then return end
	state.walking = true

	pcall(function()
		local char = LocalPlayer.Character
		local hum = char and char:FindFirstChildWhichIsA("Humanoid")
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if not hum or not root then return end

		local target = findEmptyNormalGymTarget()
		if not target or not target.pos then return end

		local path = PathfindingService:CreatePath({
			AgentRadius = 2.5,
			AgentHeight = 5,
			AgentCanJump = true,
			WaypointSpacing = 4
		})

		local ok = pcall(function()
			path:ComputeAsync(root.Position, target.pos)
		end)

		if ok and path.Status == Enum.PathStatus.Success then
			local waypoints = path:GetWaypoints()
			for i = 2, #waypoints do
				if not state.autoGym then break end
				if isOccupiedByOtherPlayer(target.pos) then
					break -- Batalkan jika tiba-tiba ditempati orang lain
				end

				local wp = waypoints[i]
				if wp.Action == Enum.PathWaypointAction.Jump then
					hum.Jump = true
				end
				hum:MoveTo(wp.Position)

				local lastPos = root.Position
				local stuckTimer = 0
				local stepTimer = 0

				while state.autoGym and stepTimer < 3.5 do
					if (root.Position - wp.Position).Magnitude <= 4.5 then
						break
					end
					task.wait(0.15)
					stepTimer += 0.15

					if (root.Position - lastPos).Magnitude < 0.45 then
						stuckTimer += 0.15
						if stuckTimer >= 0.75 then
							hum.Jump = true
							hum:MoveTo(wp.Position + Vector3.new(math.random(-3, 3), 0, math.random(-3, 3)))
							stuckTimer = 0
						end
					else
						stuckTimer = 0
						lastPos = root.Position
					end
				end
			end
		else
			hum:MoveTo(target.pos)
			local lastPos = root.Position
			local stuckTimer = 0
			local t = 0
			while state.autoGym and t < 7 do
				if (root.Position - target.pos).Magnitude <= 6 then break end
				task.wait(0.2)
				t += 0.2
				if (root.Position - lastPos).Magnitude < 0.5 then
					stuckTimer += 0.2
					if stuckTimer >= 0.8 then
						hum.Jump = true
						hum:MoveTo(target.pos)
						stuckTimer = 0
					end
				else
					stuckTimer = 0
					lastPos = root.Position
				end
			end
		end

		if root and (root.Position - target.pos).Magnitude <= 12 and not isOccupiedByOtherPlayer(target.pos) then
			triggerEnterGym(target)
		end
	end)

	state.walking = false
end

-- UI Simpel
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
addCorner(Main, 10)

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
addCorner(MinBtn, 6)

local List = Instance.new("Frame")
List.Size = UDim2.new(1, -16, 1, -44)
List.Position = UDim2.new(0, 8, 0, 40)
List.BackgroundTransparency = 1
List.Parent = Main

local Layout = Instance.new("UIListLayout")
Layout.Padding = UDim.new(0, 6)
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
	addCorner(Btn, 8)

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

local FpsBox = Instance.new("Frame")
FpsBox.Size = UDim2.new(1, 0, 0, 34)
FpsBox.BackgroundColor3 = Color3.fromRGB(34, 37, 48)
FpsBox.BorderSizePixel = 0
FpsBox.LayoutOrder = 4
FpsBox.Parent = List
addCorner(FpsBox, 8)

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
addCorner(SubBtn, 6)

local AddBtn = Instance.new("TextButton")
AddBtn.Size = UDim2.new(0, 38, 0, 24)
AddBtn.Position = UDim2.new(1, -42, 0.5, -12)
AddBtn.BackgroundColor3 = Color3.fromRGB(55, 60, 76)
AddBtn.Text = "+5"
AddBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
AddBtn.Font = Enum.Font.GothamBold
AddBtn.TextSize = 11
AddBtn.Parent = FpsBox
addCorner(AddBtn, 6)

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
