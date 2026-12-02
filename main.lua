-- EZDay Hub | Modern Lightweight UI + Full Reversible AFK Saver + Anti-AFK & Auto Re-Inject
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")
local VirtualUser = game:GetService("VirtualUser")

local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")
local GymRemote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Gym")

local state = {
	autoClick = false,
	autoRebirth = false,
	antiAfk = true,
	afkSaver = false,
	minimized = false,
	targetFps = 20
}

local MIN_FPS = 5
local MAX_FPS = 30

local savedLighting = {}
local savedEffects = {}
local savedParts = {}
local savedVFX = {}
local savedTextures = {}
local descendantConn = nil
local idledConn = nil
local guiWatchConn = nil
local isRebuildingGui = false

local function clearMap(tbl)
	for k in pairs(tbl) do
		tbl[k] = nil
	end
end

local function addCorner(parent, radiusPx)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radiusPx)
	corner.Parent = parent
	return corner
end

local function addStroke(parent, color, thickness)
	local stroke = Instance.new("UIStroke")
	stroke.Color = color
	stroke.Thickness = thickness or 1
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = parent
	return stroke
end

local function setFps(fps)
	pcall(function()
		if setfpscap then
			setfpscap(fps)
		end
	end)
end

-- Kirim sinyal aktivitas ringan agar tidak terdeteksi idle
local function sendAntiAfkPulse()
	pcall(function()
		local cam = workspace.CurrentCamera
		local cf = cam and cam.CFrame or CFrame.new()
		VirtualUser:CaptureController()
		VirtualUser:ClickButton2(Vector2.new(), cf)
		if cam and cam.CameraType == Enum.CameraType.Custom then
			local orig = cam.CFrame
			cam.CFrame = orig * CFrame.Angles(0, math.rad(0.05), 0)
			task.wait(0.05)
			cam.CFrame = orig
		end
	end)
end

local function setAntiAfk(enabled)
	state.antiAfk = enabled
	if idledConn then
		idledConn:Disconnect()
		idledConn = nil
	end

	if enabled then
		idledConn = LocalPlayer.Idled:Connect(function()
			if state.antiAfk then
				sendAntiAfkPulse()
			end
		end)
		sendAntiAfkPulse()
	end
end

local function optimizeInstance(obj)
	if not obj or not obj.Parent then return end

	if obj:IsA("BasePart") then
		if not savedParts[obj] then
			savedParts[obj] = {
				Material = obj.Material,
				CastShadow = obj.CastShadow,
				Reflectance = obj.Reflectance
			}
		end
		obj.Material = Enum.Material.SmoothPlastic
		obj.CastShadow = false
		obj.Reflectance = 0
	elseif obj:IsA("ParticleEmitter") or obj:IsA("Trail") or obj:IsA("Beam") or obj:IsA("Fire") or obj:IsA("Smoke") or obj:IsA("Sparkles") then
		if savedVFX[obj] == nil then
			savedVFX[obj] = obj.Enabled
		end
		obj.Enabled = false
	elseif obj:IsA("PointLight") or obj:IsA("SpotLight") or obj:IsA("SurfaceLight") then
		if savedVFX[obj] == nil then
			savedVFX[obj] = obj.Enabled
		end
		obj.Enabled = false
	elseif obj:IsA("Decal") or obj:IsA("Texture") then
		if savedTextures[obj] == nil then
			savedTextures[obj] = obj.Transparency
		end
		obj.Transparency = 1
	elseif obj:IsA("PostEffect") then
		if savedEffects[obj] == nil then
			savedEffects[obj] = obj.Enabled
		end
		obj.Enabled = false
	end
end

local function setAfkSaver(active)
	if active then
		setFps(state.targetFps)

		pcall(function()
			settings().Rendering.QualityLevel = Enum.QualityLevel.Level01
		end)

		pcall(function()
			if next(savedLighting) == nil then
				savedLighting.GlobalShadows = Lighting.GlobalShadows
				savedLighting.FogEnd = Lighting.FogEnd
				savedLighting.EnvironmentDiffuseScale = Lighting.EnvironmentDiffuseScale
				savedLighting.EnvironmentSpecularScale = Lighting.EnvironmentSpecularScale
			end
			Lighting.GlobalShadows = false
			Lighting.EnvironmentDiffuseScale = 0
			Lighting.EnvironmentSpecularScale = 0

			for _, eff in ipairs(Lighting:GetDescendants()) do
				if eff:IsA("PostEffect") then
					if savedEffects[eff] == nil then
						savedEffects[eff] = eff.Enabled
					end
					eff.Enabled = false
				elseif eff:IsA("Atmosphere") then
					if savedEffects[eff] == nil then
						savedEffects[eff] = eff.Density
					end
					eff.Density = 0
				end
			end
		end)

		pcall(function()
			for _, obj in ipairs(workspace:GetDescendants()) do
				optimizeInstance(obj)
			end
		end)

		if descendantConn then
			descendantConn:Disconnect()
		end
		descendantConn = workspace.DescendantAdded:Connect(function(obj)
			if state.afkSaver then
				task.defer(function()
					optimizeInstance(obj)
				end)
			end
		end)
	else
		if descendantConn then
			descendantConn:Disconnect()
			descendantConn = nil
		end

		setFps(60)
		pcall(function()
			settings().Rendering.QualityLevel = Enum.QualityLevel.Automatic
		end)

		pcall(function()
			if next(savedLighting) ~= nil then
				Lighting.GlobalShadows = savedLighting.GlobalShadows
				Lighting.FogEnd = savedLighting.FogEnd
				Lighting.EnvironmentDiffuseScale = savedLighting.EnvironmentDiffuseScale
				Lighting.EnvironmentSpecularScale = savedLighting.EnvironmentSpecularScale
				clearMap(savedLighting)
			end

			for eff, origVal in pairs(savedEffects) do
				if eff and eff.Parent then
					if eff:IsA("PostEffect") then
						eff.Enabled = origVal
					elseif eff:IsA("Atmosphere") then
						eff.Density = origVal
					end
				end
			end
			clearMap(savedEffects)
		end)

		pcall(function()
			for part, props in pairs(savedParts) do
				if part and part.Parent then
					part.Material = props.Material
					part.CastShadow = props.CastShadow
					part.Reflectance = props.Reflectance
				end
			end
			clearMap(savedParts)

			for vfx, wasEnabled in pairs(savedVFX) do
				if vfx and vfx.Parent then
					vfx.Enabled = wasEnabled
				end
			end
			clearMap(savedVFX)

			for tex, origTrans in pairs(savedTextures) do
				if tex and tex.Parent then
					tex.Transparency = origTrans
				end
			end
			clearMap(savedTextures)
		end)
	end
end

local currentGui = nil

local function buildUi()
	if isRebuildingGui then return end
	isRebuildingGui = true

	for _, container in ipairs({PlayerGui, game:GetService("CoreGui")}) do
		pcall(function()
			local old = container:FindFirstChild("EZDayHub")
			if old then
				old:Destroy()
			end
		end)
	end

	local ScreenGui = Instance.new("ScreenGui")
	ScreenGui.Name = "EZDayHub"
	ScreenGui.ResetOnSpawn = false
	ScreenGui.DisplayOrder = 999
	ScreenGui.IgnoreGuiInset = true
	ScreenGui.Parent = PlayerGui
	currentGui = ScreenGui

	local PANEL_W = 240
	local EXPANDED_H = 260
	local HEADER_H = 40

	local Main = Instance.new("Frame")
	Main.Name = "Main"
	Main.Size = UDim2.new(0, PANEL_W, 0, state.minimized and HEADER_H or EXPANDED_H)
	Main.Position = UDim2.new(0.04, 0, 0.22, 0)
	Main.BackgroundColor3 = Color3.fromRGB(16, 18, 24)
	Main.BorderSizePixel = 0
	Main.Active = true
	Main.Draggable = true
	Main.ClipsDescendants = true
	Main.Parent = ScreenGui
	addCorner(Main, 12)
	addStroke(Main, Color3.fromRGB(46, 52, 68), 1.2)

	local Header = Instance.new("Frame")
	Header.Name = "Header"
	Header.Size = UDim2.new(1, 0, 0, HEADER_H)
	Header.BackgroundColor3 = Color3.fromRGB(22, 25, 34)
	Header.BorderSizePixel = 0
	Header.Parent = Main
	addCorner(Header, 12)

	local HeaderPatch = Instance.new("Frame")
	HeaderPatch.Size = UDim2.new(1, 0, 0, 12)
	HeaderPatch.Position = UDim2.new(0, 0, 1, -12)
	HeaderPatch.BackgroundColor3 = Color3.fromRGB(22, 25, 34)
	HeaderPatch.BorderSizePixel = 0
	HeaderPatch.Visible = not state.minimized
	HeaderPatch.Parent = Header

	local StatusDot = Instance.new("Frame")
	StatusDot.Size = UDim2.new(0, 8, 0, 8)
	StatusDot.Position = UDim2.new(0, 13, 0.5, -4)
	StatusDot.BackgroundColor3 = Color3.fromRGB(56, 189, 124)
	StatusDot.BorderSizePixel = 0
	StatusDot.Parent = Header
	addCorner(StatusDot, 4)

	local Title = Instance.new("TextLabel")
	Title.Size = UDim2.new(0, 80, 1, 0)
	Title.Position = UDim2.new(0, 28, 0, 0)
	Title.BackgroundTransparency = 1
	Title.Text = "EZDay"
	Title.TextColor3 = Color3.fromRGB(244, 246, 252)
	Title.Font = Enum.Font.GothamBold
	Title.TextSize = 14
	Title.TextXAlignment = Enum.TextXAlignment.Left
	Title.Parent = Header

	local Badge = Instance.new("TextLabel")
	Badge.Size = UDim2.new(0, 38, 0, 18)
	Badge.Position = UDim2.new(0, 78, 0.5, -9)
	Badge.BackgroundColor3 = Color3.fromRGB(34, 40, 56)
	Badge.Text = "AFK"
	Badge.TextColor3 = Color3.fromRGB(145, 165, 210)
	Badge.Font = Enum.Font.GothamBold
	Badge.TextSize = 10
	Badge.Parent = Header
	addCorner(Badge, 5)

	local MinBtn = Instance.new("TextButton")
	MinBtn.Name = "MinBtn"
	MinBtn.Size = UDim2.new(0, 26, 0, 26)
	MinBtn.Position = UDim2.new(1, -34, 0.5, -13)
	MinBtn.BackgroundColor3 = Color3.fromRGB(34, 38, 52)
	MinBtn.Text = state.minimized and "+" or "−"
	MinBtn.TextColor3 = Color3.fromRGB(225, 230, 242)
	MinBtn.Font = Enum.Font.GothamBold
	MinBtn.TextSize = 15
	MinBtn.AutoButtonColor = false
	MinBtn.Parent = Header
	addCorner(MinBtn, 7)

	local Body = Instance.new("Frame")
	Body.Name = "Body"
	Body.Size = UDim2.new(1, -20, 1, -(HEADER_H + 12))
	Body.Position = UDim2.new(0, 10, 0, HEADER_H + 6)
	Body.BackgroundTransparency = 1
	Body.Visible = not state.minimized
	Body.Parent = Main

	local ListLayout = Instance.new("UIListLayout")
	ListLayout.Padding = UDim.new(0, 7)
	ListLayout.SortOrder = Enum.SortOrder.LayoutOrder
	ListLayout.Parent = Body

	local function createSwitchRow(titleText, subText, order, initialVal, onChanged)
		local Card = Instance.new("TextButton")
		Card.Size = UDim2.new(1, 0, 0, 38)
		Card.BackgroundColor3 = Color3.fromRGB(24, 27, 36)
		Card.Text = ""
		Card.AutoButtonColor = false
		Card.LayoutOrder = order
		Card.Parent = Body
		addCorner(Card, 9)
		local cardStroke = addStroke(Card, initialVal and Color3.fromRGB(46, 184, 114) or Color3.fromRGB(38, 43, 56), 1)

		local NameLbl = Instance.new("TextLabel")
		NameLbl.Size = UDim2.new(1, -64, 0, 18)
		NameLbl.Position = UDim2.new(0, 12, 0, 4)
		NameLbl.BackgroundTransparency = 1
		NameLbl.Text = titleText
		NameLbl.TextColor3 = Color3.fromRGB(236, 240, 248)
		NameLbl.Font = Enum.Font.GothamSemibold
		NameLbl.TextSize = 12
		NameLbl.TextXAlignment = Enum.TextXAlignment.Left
		NameLbl.Parent = Card

		local SubLbl = Instance.new("TextLabel")
		SubLbl.Size = UDim2.new(1, -64, 0, 14)
		SubLbl.Position = UDim2.new(0, 12, 0, 20)
		SubLbl.BackgroundTransparency = 1
		SubLbl.Text = subText
		SubLbl.TextColor3 = Color3.fromRGB(130, 138, 160)
		SubLbl.Font = Enum.Font.Gotham
		SubLbl.TextSize = 10
		SubLbl.TextXAlignment = Enum.TextXAlignment.Left
		SubLbl.Parent = Card

		local Track = Instance.new("Frame")
		Track.Size = UDim2.new(0, 38, 0, 20)
		Track.Position = UDim2.new(1, -48, 0.5, -10)
		Track.BackgroundColor3 = initialVal and Color3.fromRGB(46, 184, 114) or Color3.fromRGB(46, 51, 66)
		Track.BorderSizePixel = 0
		Track.Parent = Card
		addCorner(Track, 10)

		local Thumb = Instance.new("Frame")
		Thumb.Size = UDim2.new(0, 14, 0, 14)
		Thumb.Position = initialVal and UDim2.new(1, -17, 0.5, -7) or UDim2.new(0, 3, 0.5, -7)
		Thumb.BackgroundColor3 = Color3.fromRGB(245, 247, 252)
		Thumb.BorderSizePixel = 0
		Thumb.Parent = Track
		addCorner(Thumb, 7)

		local active = initialVal
		local tInfo = TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

		Card.MouseButton1Click:Connect(function()
			active = not active
			TweenService:Create(Track, tInfo, {
				BackgroundColor3 = active and Color3.fromRGB(46, 184, 114) or Color3.fromRGB(46, 51, 66)
			}):Play()
			TweenService:Create(Thumb, tInfo, {
				Position = active and UDim2.new(1, -17, 0.5, -7) or UDim2.new(0, 3, 0.5, -7)
			}):Play()
			TweenService:Create(cardStroke, tInfo, {
				Color = active and Color3.fromRGB(46, 184, 114) or Color3.fromRGB(38, 43, 56)
			}):Play()
			onChanged(active)
		end)
	end

	createSwitchRow("Auto Click", "Fast server curl packet", 1, state.autoClick, function(v)
		state.autoClick = v
	end)

	createSwitchRow("Auto Rebirth", "Auto claim when max level", 2, state.autoRebirth, function(v)
		state.autoRebirth = v
	end)

	createSwitchRow("Anti-AFK", "Keep session alive & re-show UI", 3, state.antiAfk, function(v)
		setAntiAfk(v)
	end)

	createSwitchRow("AFK Saver", "No VFX, shadows & FPS cap", 4, state.afkSaver, function(v)
		state.afkSaver = v
		setAfkSaver(v)
	end)

	local FpsCard = Instance.new("Frame")
	FpsCard.Size = UDim2.new(1, 0, 0, 36)
	FpsCard.BackgroundColor3 = Color3.fromRGB(24, 27, 36)
	FpsCard.BorderSizePixel = 0
	FpsCard.LayoutOrder = 5
	FpsCard.Parent = Body
	addCorner(FpsCard, 9)
	addStroke(FpsCard, Color3.fromRGB(38, 43, 56), 1)

	local FpsLbl = Instance.new("TextLabel")
	FpsLbl.Size = UDim2.new(1, -96, 1, 0)
	FpsLbl.Position = UDim2.new(0, 12, 0, 0)
	FpsLbl.BackgroundTransparency = 1
	FpsLbl.Text = "Target FPS: " .. tostring(state.targetFps)
	FpsLbl.TextColor3 = Color3.fromRGB(236, 240, 248)
	FpsLbl.Font = Enum.Font.GothamSemibold
	FpsLbl.TextSize = 12
	FpsLbl.TextXAlignment = Enum.TextXAlignment.Left
	FpsLbl.Parent = FpsCard

	local MinusBtn = Instance.new("TextButton")
	MinusBtn.Size = UDim2.new(0, 36, 0, 24)
	MinusBtn.Position = UDim2.new(1, -84, 0.5, -12)
	MinusBtn.BackgroundColor3 = Color3.fromRGB(38, 43, 58)
	MinusBtn.Text = "-5"
	MinusBtn.TextColor3 = Color3.fromRGB(236, 240, 248)
	MinusBtn.Font = Enum.Font.GothamBold
	MinusBtn.TextSize = 11
	MinusBtn.AutoButtonColor = false
	MinusBtn.Parent = FpsCard
	addCorner(MinusBtn, 6)

	local PlusBtn = Instance.new("TextButton")
	PlusBtn.Size = UDim2.new(0, 36, 0, 24)
	PlusBtn.Position = UDim2.new(1, -42, 0.5, -12)
	PlusBtn.BackgroundColor3 = Color3.fromRGB(38, 43, 58)
	PlusBtn.Text = "+5"
	PlusBtn.TextColor3 = Color3.fromRGB(236, 240, 248)
	PlusBtn.Font = Enum.Font.GothamBold
	PlusBtn.TextSize = 11
	PlusBtn.AutoButtonColor = false
	PlusBtn.Parent = FpsCard
	addCorner(PlusBtn, 6)

	local function updateFpsUi()
		FpsLbl.Text = "Target FPS: " .. tostring(state.targetFps)
		if state.afkSaver then
			setFps(state.targetFps)
		end
	end

	MinusBtn.MouseButton1Click:Connect(function()
		state.targetFps = math.clamp(state.targetFps - 5, MIN_FPS, MAX_FPS)
		updateFpsUi()
	end)

	PlusBtn.MouseButton1Click:Connect(function()
		state.targetFps = math.clamp(state.targetFps + 5, MIN_FPS, MAX_FPS)
		updateFpsUi()
	end)

	local minDebounce = false
	MinBtn.MouseButton1Click:Connect(function()
		if minDebounce then return end
		minDebounce = true

		state.minimized = not state.minimized
		MinBtn.Text = state.minimized and "+" or "−"
		HeaderPatch.Visible = not state.minimized

		if state.minimized then
			Body.Visible = false
			local tw = TweenService:Create(Main, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				Size = UDim2.new(0, PANEL_W, 0, HEADER_H)
			})
			tw:Play()
			tw.Completed:Wait()
		else
			local tw = TweenService:Create(Main, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				Size = UDim2.new(0, PANEL_W, 0, EXPANDED_H)
			})
			tw:Play()
			tw.Completed:Wait()
			Body.Visible = true
		end

		minDebounce = false
	end)

	if guiWatchConn then
		guiWatchConn:Disconnect()
	end
	guiWatchConn = ScreenGui.AncestryChanged:Connect(function(_, parent)
		if not parent and not isRebuildingGui then
			task.delay(0.5, function()
				if PlayerGui and PlayerGui.Parent then
					buildUi()
				end
			end)
		end
	end)

	isRebuildingGui = false
end

buildUi()
setAntiAfk(true)

-- Pulse Anti-AFK setiap 4 menit agar timer reconnect/idle game tetap ter-reset
task.spawn(function()
	while true do
		task.wait(240)
		if state.antiAfk then
			sendAntiAfkPulse()
		end
	end
end)

-- Loop Auto Click
task.spawn(function()
	while true do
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
	while true do
		if state.autoRebirth then
			pcall(function()
				GymRemote:FireServer("Rebirth")
				local r = ReplicatedStorage.Remotes:FindFirstChild("Rebirth")
				if r and r:IsA("RemoteEvent") then
					r:FireServer()
				end
			end)
		end
		task.wait(1)
	end
end)
