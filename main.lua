-- EZDay Auto Fish v2 | Fixed Reel Bar Tracking + No Spam SFX
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local VirtualInputManager = game:GetService("VirtualInputManager")
local VirtualUser = game:GetService("VirtualUser")
local CoreGui = game:GetService("CoreGui")

local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")

local function safeParent(gui)
	if pcall(function() gui.Parent = CoreGui end) then return end
	pcall(function() gui.Parent = PlayerGui end)
end

if getgenv().EZDayFishCleanup then
	pcall(getgenv().EZDayFishCleanup)
end

for _, root in ipairs({CoreGui, PlayerGui}) do
	pcall(function()
		local old = root:FindFirstChild("EZDayAutoFishGui")
		if old then old:Destroy() end
	end)
end

local function round(parent, px)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, px)
	c.Parent = parent
	return c
end

local function stroke(parent, color, thick)
	local s = Instance.new("UIStroke")
	s.Color = color
	s.Thickness = thick or 1
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = parent
	return s
end

local state = {
	autoFish = false,
	antiAfk = true,
	minimized = false
}

local active = true
local holding = false
local idledConn = nil

local function getTapCoords()
	local cam = workspace.CurrentCamera
	if cam and cam.ViewportSize.X > 0 and cam.ViewportSize.Y > 0 then
		return cam.ViewportSize.X * 0.5, cam.ViewportSize.Y * 0.65
	end
	return 500, 350
end

local function setHold(flag)
	if holding == flag then return end
	holding = flag
	local x, y = getTapCoords()
	pcall(function()
		VirtualInputManager:SendMouseButtonEvent(x, y, 0, flag, game, 1)
	end)
end

local function pulseTap()
	local x, y = getTapCoords()
	pcall(function()
		VirtualInputManager:SendMouseButtonEvent(x, y, 0, true, game, 1)
		task.wait(0.04)
		VirtualInputManager:SendMouseButtonEvent(x, y, 0, false, game, 1)
	end)
end

local function clickGui(btn)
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
		local cx = pos.X + (size.X * 0.5)
		local cy = pos.Y + (size.Y * 0.5) + 36
		VirtualInputManager:SendMouseButtonEvent(cx, cy, 0, true, game, 1)
		task.wait(0.04)
		VirtualInputManager:SendMouseButtonEvent(cx, cy, 0, false, game, 1)
	end)
end

local function pulseAntiAfk()
	pcall(function()
		local cam = workspace.CurrentCamera
		VirtualUser:CaptureController()
		VirtualUser:ClickButton2(Vector2.new(), cam and cam.CFrame or CFrame.new())
	end)
end

-- ==========================================
-- UI PANEL (Simple Minimize + Status)
-- ==========================================
local Gui = Instance.new("ScreenGui")
Gui.Name = "EZDayAutoFishGui"
Gui.ResetOnSpawn = false
Gui.DisplayOrder = 999999
Gui.IgnoreGuiInset = true
safeParent(Gui)

local W, H, MIN_H = 244, 172, 34

local Main = Instance.new("Frame")
Main.Size = UDim2.new(0, W, 0, H)
Main.Position = UDim2.new(0.04, 0, 0.25, 0)
Main.BackgroundColor3 = Color3.fromRGB(15, 17, 23)
Main.BorderSizePixel = 0
Main.Active = true
Main.Draggable = true
Main.ClipsDescendants = true
Main.Parent = Gui
round(Main, 10)
stroke(Main, Color3.fromRGB(48, 56, 76), 1.2)

local Header = Instance.new("Frame")
Header.Size = UDim2.new(1, 0, 0, MIN_H)
Header.BackgroundColor3 = Color3.fromRGB(22, 26, 36)
Header.BorderSizePixel = 0
Header.Parent = Main
round(Header, 10)

local Title = Instance.new("TextLabel")
Title.Size = UDim2.new(1, -66, 1, 0)
Title.Position = UDim2.new(0, 10, 0, 0)
Title.BackgroundTransparency = 1
Title.Text = "EZDay Auto Fish v2"
Title.TextColor3 = Color3.fromRGB(242, 246, 255)
Title.Font = Enum.Font.GothamBold
Title.TextSize = 12
Title.TextXAlignment = Enum.TextXAlignment.Left
Title.Parent = Header

local MinBtn = Instance.new("TextButton")
MinBtn.Size = UDim2.new(0, 24, 0, 22)
MinBtn.Position = UDim2.new(1, -56, 0.5, -11)
MinBtn.BackgroundColor3 = Color3.fromRGB(45, 52, 70)
MinBtn.Text = "-"
MinBtn.TextColor3 = Color3.fromRGB(235, 240, 252)
MinBtn.Font = Enum.Font.GothamBold
MinBtn.TextSize = 13
MinBtn.AutoButtonColor = false
MinBtn.Parent = Header
round(MinBtn, 6)

local CloseBtn = Instance.new("TextButton")
CloseBtn.Size = UDim2.new(0, 24, 0, 22)
CloseBtn.Position = UDim2.new(1, -28, 0.5, -11)
CloseBtn.BackgroundColor3 = Color3.fromRGB(185, 55, 65)
CloseBtn.Text = "X"
CloseBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
CloseBtn.Font = Enum.Font.GothamBold
CloseBtn.TextSize = 11
CloseBtn.AutoButtonColor = false
CloseBtn.Parent = Header
round(CloseBtn, 6)

local bodyItems = {}

local ToggleBtn = Instance.new("TextButton")
ToggleBtn.Size = UDim2.new(1, -16, 0, 34)
ToggleBtn.Position = UDim2.new(0, 8, 0, 42)
ToggleBtn.BackgroundColor3 = Color3.fromRGB(52, 58, 76)
ToggleBtn.Text = "Auto Fish: OFF"
ToggleBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
ToggleBtn.Font = Enum.Font.GothamBold
ToggleBtn.TextSize = 12
ToggleBtn.AutoButtonColor = false
ToggleBtn.Parent = Main
round(ToggleBtn, 8)
table.insert(bodyItems, ToggleBtn)

local AfkBtn = Instance.new("TextButton")
AfkBtn.Size = UDim2.new(1, -16, 0, 28)
AfkBtn.Position = UDim2.new(0, 8, 0, 82)
AfkBtn.BackgroundColor3 = Color3.fromRGB(28, 34, 48)
AfkBtn.Text = "Anti-AFK: ON"
AfkBtn.TextColor3 = Color3.fromRGB(110, 225, 160)
AfkBtn.Font = Enum.Font.GothamBold
AfkBtn.TextSize = 11
AfkBtn.AutoButtonColor = false
AfkBtn.Parent = Main
round(AfkBtn, 7)
table.insert(bodyItems, AfkBtn)

local StatusBox = Instance.new("TextLabel")
StatusBox.Size = UDim2.new(1, -16, 0, 40)
StatusBox.Position = UDim2.new(0, 8, 0, 118)
StatusBox.BackgroundColor3 = Color3.fromRGB(11, 13, 18)
StatusBox.Text = "Status: Standby (OFF)"
StatusBox.TextColor3 = Color3.fromRGB(185, 198, 225)
StatusBox.Font = Enum.Font.Code
StatusBox.TextSize = 10
StatusBox.TextWrapped = true
StatusBox.TextXAlignment = Enum.TextXAlignment.Left
StatusBox.Parent = Main
round(StatusBox, 7)
table.insert(bodyItems, StatusBox)

local function setStatus(msg)
	StatusBox.Text = "Status: " .. tostring(msg)
end

ToggleBtn.MouseButton1Click:Connect(function()
	state.autoFish = not state.autoFish
	if state.autoFish then
		ToggleBtn.Text = "Auto Fish: ON"
		ToggleBtn.BackgroundColor3 = Color3.fromRGB(46, 184, 114)
		setStatus("Mencari bar Reel / tombol Fish...")
	else
		setHold(false)
		ToggleBtn.Text = "Auto Fish: OFF"
		ToggleBtn.BackgroundColor3 = Color3.fromRGB(52, 58, 76)
		setStatus("Standby (OFF)")
	end
end)

AfkBtn.MouseButton1Click:Connect(function()
	state.antiAfk = not state.antiAfk
	AfkBtn.Text = state.antiAfk and "Anti-AFK: ON" or "Anti-AFK: OFF"
	AfkBtn.TextColor3 = state.antiAfk and Color3.fromRGB(110, 225, 160) or Color3.fromRGB(180, 188, 205)
end)

MinBtn.MouseButton1Click:Connect(function()
	state.minimized = not state.minimized
	MinBtn.Text = state.minimized and "+" or "-"
	for _, item in ipairs(bodyItems) do
		item.Visible = not state.minimized
	end
	Main.Size = UDim2.new(0, W, 0, state.minimized and MIN_H or H)
end)

-- ==========================================
-- DETEKSI MINIGAME REEL (DUA BAR HORIZONTAL)
-- ==========================================
local function findReelMinigame()
	local cam = workspace.CurrentCamera
	local vw = cam and cam.ViewportSize.X or 1280
	local vh = cam and cam.ViewportSize.Y or 720

	for _, gui in ipairs(PlayerGui:GetChildren()) do
		if gui:IsA("ScreenGui") and gui.Enabled and gui.Name ~= "EZDayAutoFishGui" then
			local hasReelPrompt = false
			local horizontalBars = {}

			for _, obj in ipairs(gui:GetDescendants()) do
				if obj:IsA("GuiObject") and obj.Visible then
					if obj:IsA("TextLabel") or obj:IsA("TextButton") then
						local low = obj.Text:lower()
						if low:find("reel") or low:find("catch") or low:find("bite") then
							hasReelPrompt = true
						end
					end

					local sx = obj.AbsoluteSize.X
					local sy = obj.AbsoluteSize.Y
					local px = obj.AbsolutePosition.X
					local py = obj.AbsolutePosition.Y

					-- Bar horizontal lebar di area tengah-bawah layar
					if sx >= (vw * 0.16) and sy >= 6 and sy <= 65 and py > (vh * 0.35) then
						table.insert(horizontalBars, {
							obj = obj,
							x = px,
							y = py,
							w = sx,
							h = sy
						})
					end
				end
			end

			if #horizontalBars >= 2 then
				table.sort(horizontalBars, function(a, b)
					if math.abs(a.y - b.y) > 4 then
						return a.y < b.y
					end
					return a.w > b.w
				end)

				local topBar = horizontalBars[1]
				local bottomBar = horizontalBars[2]
				return topBar, bottomBar, hasReelPrompt
			end
		end
	end

	return nil, nil, false
end

local function findFishButton()
	for _, gui in ipairs(PlayerGui:GetChildren()) do
		if gui:IsA("ScreenGui") and gui.Enabled and gui.Name ~= "EZDayAutoFishGui" then
			for _, obj in ipairs(gui:GetDescendants()) do
				if (obj:IsA("TextButton") or obj:IsA("ImageButton")) and obj.Visible then
					local n = obj.Name:lower()
					local t = obj:IsA("TextButton") and obj.Text:lower() or ""
					if n:find("fish") or n:find("cast") or t == "fish" or t:find("cast") then
						return obj
					end
				end
			end
		end
	end
	return nil
end

local lastCastTime = 0

local loopThread = task.spawn(function()
	while active and Gui.Parent do
		if state.autoFish then
			local topBar, bottomBar, hasPrompt = findReelMinigame()
			if topBar and bottomBar then
				-- Bar atas = zona target, bar bawah = bar reel/penanda
				local targetCenter = topBar.x + (topBar.w * 0.5)
				local currentPos = bottomBar.x + (bottomBar.w * 0.5)

				if currentPos < targetCenter - 8 then
					setHold(true)
					setStatus("Reel: Tahan (kiri zona)")
				elseif currentPos > targetCenter + 8 then
					setHold(false)
					setStatus("Reel: Lepas (kanan zona)")
				else
					setStatus("Reel: Pas di zona")
				end
				RunService.Heartbeat:Wait()
			else
				setHold(false)
				local fishBtn = findFishButton()
				if fishBtn and (os.clock() - lastCastTime) > 2.2 then
					lastCastTime = os.clock()
					setStatus("Cast: " .. fishBtn.Name)
					clickGui(fishBtn)
					task.wait(0.8)
				else
					setStatus(hasPrompt and "Menunggu bar reel..." or "Idle / menunggu cast")
					task.wait(0.25)
				end
			end
		else
			setHold(false)
			task.wait(0.25)
		end
	end
	setHold(false)
end)

idledConn = LocalPlayer.Idled:Connect(function()
	if active and state.antiAfk then
		pulseAntiAfk()
	end
end)

local function cleanup()
	active = false
	setHold(false)
	pcall(task.cancel, loopThread)
	if idledConn then
		idledConn:Disconnect()
		idledConn = nil
	end
	if Gui and Gui.Parent then
		Gui:Destroy()
	end
end

CloseBtn.MouseButton1Click:Connect(cleanup)
getgenv().EZDayFishCleanup = cleanup
