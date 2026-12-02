-- EZDay Hub | Modern Lightweight UI + Full Reversible AFK Saver
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")

local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")
local GymRemote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Gym")

-- Bersihkan UI lama jika script dijalankan ulang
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

-- UI Modern & Ringan
local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "EZDayHub"
ScreenGui.ResetOnSpawn = false
ScreenGui.DisplayOrder = 999
ScreenGui.IgnoreGuiInset = true
ScreenGui.Parent = PlayerGui

local PANEL_W = 240
local EXPANDED_H = 216
local HEADER_H = 40

local Main = Instance.new("Frame")
Main.Name = "Main"
Main.Size = UDim2.new(0, PANEL_W, 0, EXPANDED_H)
Main.Position = UDim2.new(0.04, 0, 0.24, 0)
Main.BackgroundColor3 = Color3.fromRGB(16, 18, 24)
Main.BorderSizePixel = 0
Main.Active = true
Main.Draggable = true
Main.ClipsDescendants = true
Main.Parent = ScreenGui
addCorner(Main, 12)
local mainStroke = addStroke(Main, Color3.fromRGB(46, 52, 68), 1.2)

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
MinBtn.BackgroundColor3 = Color3.fromRGB(34,
