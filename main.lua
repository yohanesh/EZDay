-- Sol's RNG Hub | Auto Fishing + Status UI
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local VirtualInputManager = game:GetService("VirtualInputManager")
local VirtualUser = game:GetService("VirtualUser")

local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")

-- Bersihkan instance lama jika re-execute
if getgenv().SolsFishCleanup then
	pcall(getgenv().SolsFishCleanup)
end

for _, container in ipairs({PlayerGui, game:GetService("CoreGui")}) do
	pcall(function()
		local old = container:FindFirstChild("SolsFishHub")
		if old then old:Destroy() end
	end)
end

local state = {
	autoFish = false, -- Default OFF biar aman saat baru load, tinggal geser switch
	antiAfk = true,
	minimized = false
}

local active = true
local isHolding = false
local idledConn = nil
local threads = {}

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

-- Anti-AFK
local function sendAntiAfkPulse()
	pcall(function()
		local cam = workspace.CurrentCamera
		local cf = cam and cam.CFrame or CFrame.new()
		VirtualUser:CaptureController()
		VirtualUser:ClickButton2(Vector2.new(), cf)
	end)
end

local function setAntiAfk(enabled)
	state.antiAfk = enabled
	if idledConn then
		idledConn:Disconnect()
		idledConn = nil
	end
	if enabled and active then
		idledConn = LocalPlayer.Idled:Connect(function()
			if active and state.antiAfk then
				sendAntiAfkPulse()
			end
		end)
		sendAntiAfkPulse()
	end
end

-- Helper Input
local function setHold(holdState)
	if isHolding == holdState then return end
	isHolding = holdState
	pcall(function()
		VirtualInputManager:SendMouseButtonEvent(500, 500, 0, holdState, game, 1)
	end)
end

local function triggerButton(btn)
	if not btn then return end
	if firesignal then
		local ok = pcall(function()
			if btn:IsA("TextButton") or btn:IsA("ImageButton") then
				firesignal(btn.MouseButton1Click)
				firesignal(btn.Activated)
			end
		end)
		if ok then return end
	end
	pcall(function()
		local pos = btn.AbsolutePosition
		local size = btn.AbsoluteSize
		local cx = pos.X + (size.X / 2)
		local cy = pos.Y + (size.Y / 2) + 36
		VirtualInputManager:SendMouseButtonEvent(cx, cy, 0, true, game, 1)
		task.wait(0.05)
		VirtualInputManager:SendMouseButtonEvent(cx, cy, 0, false, game, 1)
	end)
end

-- UI Construction
local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "SolsFishHub"
ScreenGui.ResetOnSpawn = false
ScreenGui.DisplayOrder = 999
ScreenGui.IgnoreGuiInset = true
ScreenGui.Parent = PlayerGui

local PANEL_W = 240
local EXPANDED_H = 186
local HEADER_H = 40

local Main = Instance.new("Frame")
Main.Name = "Main"
Main.Size = UDim2.new(0, PANEL_W, 0, EXPANDED_H)
Main.Position = UDim2.new(0.04, 0, 0.25, 0)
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
HeaderPatch.Parent = Header

local StatusDot = Instance.new("Frame")
StatusDot.Size = UDim2.new(0, 8, 0, 8)
StatusDot.Position = UDim2.new(0, 13, 0.5, -4)
StatusDot.BackgroundColor3 = Color3.fromRGB(130, 138, 160)
StatusDot.BorderSizePixel = 0
StatusDot.Parent = Header
addCorner(StatusDot, 4)

local Title = Instance.new("TextLabel")
Title.Size = UDim2.new(0, 95, 1, 0)
Title.Position = UDim2.new(0, 28, 0, 0)
Title.BackgroundTransparency = 1
Title.Text = "Sol's RNG"
Title.TextColor3 = Color3.fromRGB(244, 246, 252)
Title.Font = Enum.Font.GothamBold
Title.TextSize = 14
Title.TextXAlignment = Enum.TextXAlignment.Left
Title.Parent = Header

local Badge = Instance.new("TextLabel")
Badge.Size = UDim2.new(0, 42, 0, 18)
Badge.Position = UDim2.new(0, 102, 0.5, -9)
Badge.BackgroundColor3 = Color3.fromRGB(34, 40, 56)
Badge.Text = "FISH"
Badge.TextColor3 = Color3.fromRGB(145, 165, 210)
Badge.Font = Enum.Font.GothamBold
Badge.TextSize = 10
Badge.Parent = Header
addCorner(Badge, 5)

local MinBtn = Instance.new("TextButton")
MinBtn.Name = "MinBtn"
MinBtn.Size = UDim2.new(0, 26, 0, 26)
MinBtn.Position = UDim2.new(1, -34, 0.5, -13)
MinBtn.BackgroundColor3 = Color3.fromRGB(34, 3
