-- EZDay Auto Fish v4 | Manual Target Lock + Fallback Scanner
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local VirtualUser = game:GetService("VirtualUser")
local CoreGui = game:GetService("CoreGui")

local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")

-- ==========================================
-- CONFIG PATH MANUAL (Isi dari Spy saat bar Reel muncul)
-- Contoh: "Players.Yooshen2.PlayerGui.FishingGui.ReelFrame.TargetBar"
-- Kosongkan "" jika ingin pakai deteksi otomatis
-- ==========================================
local CONFIG = {
	TargetZonePath = "", -- Path zona target (bar atas merah / angka 0.4)
	PointerBarPath = "", -- Path bar/garis penunjuk yang gerak (bar bawah)
	ReFishBtnPath  = "", -- Path tombol Fish / Cast ulang (opsional)
	DeadZonePx     = 8,  -- Toleransi jarak tengah sebelum tahan/lepas
	InvertHold     = false -- Ubah ke true jika arah tahan/lepas terbalik
}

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
		local oldTouch = root:FindFirstChild("EZDayFishTouchLayer")
		if oldTouch then oldTouch:Destroy() end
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

local function resolvePath(pathStr)
	if type(pathStr) ~= "string" or pathStr == "" then
		return nil
	end
	local clean = pathStr:gsub("^game%.", "")
	local curr = game
	for seg in string.gmatch(clean, "[^%.]+") do
		if type(curr) ~= "table" and typeof(curr) ~= "Instance" then
			return nil
		end
		local ok, nextObj = pcall(function()
			return curr:FindFirstChild(seg) or curr[seg]
		end)
		if not ok or not nextObj then
			return nil
		end
		curr = nextObj
	end
	if typeof(curr) == "Instance" and curr:IsA("GuiObject") then
		return curr
	end
	return nil
end

local state = {
	autoFish = false,
	antiAfk = true,
	minimized = false
}

local active = true
local holdingReel = false
local idledConn = nil

local TouchGui = Instance.new("ScreenGui")
TouchGui.Name = "EZDayFishTouchLayer"
TouchGui.ResetOnSpawn = false
TouchGui.DisplayOrder = 500000
TouchGui.IgnoreGuiInset = true
safeParent(TouchGui)

local TouchCatcher = Instance.new("TextButton")
TouchCatcher.Size = UDim2.new(1, 0, 1, 0)
TouchCatcher.BackgroundTransparency = 1
TouchCatcher.Text = ""
TouchCatcher.Active = false
TouchCatcher.Visible = false
TouchCatcher.ZIndex = 1
TouchCatcher.Parent = TouchGui

local function setReelHold(flag)
	if holdingReel == flag then return end
	holdingReel = flag
	TouchCatcher.Active = flag
	TouchCatcher.Visible = flag
	if firesignal then
		pcall(function()
			if flag then
				firesignal(TouchCatcher.MouseButton1Down)
			else
				firesignal(TouchCatcher.MouseButton1Up)
				firesignal(TouchCatcher.MouseButton1Click)
			end
		end)
	end
end

local function triggerGuiButton(btn)
	if not btn or not btn.Visible then return false end
	local fired = false
	if firesignal then
		pcall(function()
			if btn:IsA("TextButton") or btn:IsA("ImageButton") then
				firesignal(btn.MouseButton1Down)
				firesignal(btn.MouseButton1Up)
				firesignal(btn.MouseButton1Click)
				firesignal(btn.Activated)
				fired = true
			end
		end)
	end
	return fired
end

local function pulseAntiAfk()
	pcall(function()
		local cam = workspace.CurrentCamera
		VirtualUser:CaptureController()
		VirtualUser:ClickButton2(Vector2.new(), cam and cam.CFrame or CFrame.new())
	end)
end

-- ==========================================
-- UI PANEL
-- ==========================================
local Gui = Instance.new("ScreenGui")
Gui.Name = "EZDayAutoFishGui"
Gui.ResetOnSpawn = false
Gui.DisplayOrder = 999999
Gui.IgnoreGuiInset = true
safeParent(Gui)

local W, H, MIN_H = 252, 178, 34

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
Title.Text = "EZDay Auto Fish v4"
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
StatusBox.Size = UDim2.new(1, -16, 0, 46)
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
		setStatus("Aktif: cek manual path / auto scan")
	else
		setReelHold(false)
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
-- TRACKER MANUAL + FALLBACK AUTO
-- ==========================================
local function isOwnGui(nameStr)
	return nameStr == "EZDayAutoFishGui"
		or nameStr == "EZDayFishTouchLayer"
		or nameStr:match("^EZDaySpy")
end

local cachedTargetObj = nil
local cachedPointerObj = nil
local cachedFishBtn = nil

local function getManualOrAutoPair()
	-- 1. Cek path manual dulu kalau diisi
	if CONFIG.TargetZonePath ~= "" and CONFIG.PointerBarPath ~= "" then
		if not cachedTargetObj or not cachedTargetObj.Parent then
			cachedTargetObj = resolvePath(CONFIG.TargetZonePath)
		end
		if not cachedPointerObj or not cachedPointerObj.Parent then
			cachedPointerObj = resolvePath(CONFIG.PointerBarPath)
		end
		if cachedTargetObj and cachedPointerObj and cachedTargetObj.Visible and cachedPointerObj.Visible then
			return cachedTargetObj.AbsolutePosition.X + cachedTargetObj.AbsoluteSize.X * 0.5,
				   cachedPointerObj.AbsolutePosition.X + cachedPointerObj.AbsoluteSize.X * 0.5,
				   "ManualLock"
		end
		return nil, nil, "ManualPathNotVisible"
	end

	-- 2. Fallback auto cari elemen yang punya teks "Click / Touch Screen to Reel"
	for _, gui in ipairs(PlayerGui:GetChildren()) do
		if gui:IsA("ScreenGui") and gui.Enabled and not isOwnGui(gui.Name) then
			local reelLabel = nil
			for _, obj in ipairs(gui:GetDescendants()) do
				if obj:IsA("TextLabel") and obj.Visible and obj.Text:lower():find("reel") then
					reelLabel = obj
					break
				end
			end

			if reelLabel and reelLabel.Parent then
				local container = reelLabel.Parent
				local candidates = {}
				for _, child in ipairs(container:GetDescendants()) do
					if child:IsA("GuiObject") and child.Visible and child ~= reelLabel then
						local sx = child.AbsoluteSize.X
						local sy = child.AbsoluteSize.Y
						if sx >= 6 and sy >= 4 and sy <= 60 then
							table.insert(candidates, child)
						end
					end
				end

				if #candidates >= 2 then
					table.sort(candidates, function(a, b)
						return a.AbsolutePosition.Y < b.AbsolutePosition.Y
					end)
					local z = candidates[1]
					local p = candidates[#candidates]
					if z ~= p then
						return z.AbsolutePosition.X + z.AbsoluteSize.X * 0.5,
							   p.AbsolutePosition.X + p.AbsoluteSize.X * 0.5,
							   z.Name .. " vs " .. p.Name
					end
				end
			end
		end
	end

	return nil, nil, nil
end

local function findReFishButton()
	if CONFIG.ReFishBtnPath ~= "" then
		if not cachedFishBtn or not cachedFishBtn.Parent then
			cachedFishBtn = resolvePath(CONFIG.ReFishBtnPath)
		end
		if cachedFishBtn and cachedFishBtn.Visible then
			return cachedFishBtn
		end
		return nil
	end

	for _, gui in ipairs(PlayerGui:GetChildren()) do
		if gui:IsA("ScreenGui") and gui.Enabled and not isOwnGui(gui.Name) then
			for _, obj in ipairs(gui:GetDescendants()) do
				if (obj:IsA("TextButton") or obj:IsA("ImageButton")) and obj.Visible then
					local n = obj.Name:lower()
					local t = obj:IsA("TextButton") and obj.Text:lower() or ""
					if n:find("fish") or n:find("cast") or t == "fish" or t:find("fish again") or t:find("cast") then
						return obj
					end
				end
			end
		end
	end
	return nil
end

local wasReeling = false
local lastReFishAt = 0

local loopThread = task.spawn(function()
	while active and Gui.Parent do
		if state.autoFish then
			local targetX, ptrX, modeTag = getManualOrAutoPair()
			if targetX and ptrX then
				wasReeling = true
				local diff = targetX - ptrX
				local wantHold = (math.abs(diff) > CONFIG.DeadZonePx) and (diff > 0)
				if CONFIG.InvertHold then
					wantHold = not wantHold
				end

				setReelHold(wantHold)
				setStatus(string.format("Reel [%s]: %s", modeTag, wantHold and "TAHAN" or "LEPAS"))
				RunService.Heartbeat:Wait()
			else
				setReelHold(false)
				if wasReeling then
					wasReeling = false
					setStatus("Selesai reel, tunggu re-fish...")
					task.wait(1.0)
				end

				local fishBtn = findReFishButton()
				if fishBtn and (os.clock() - lastReFishAt) > 2.2 then
					lastReFishAt = os.clock()
					setStatus("Re-Fish: " .. fishBtn.Name)
					triggerGuiButton(fishBtn)
					task.wait(0.8)
				else
					setStatus(modeTag == "ManualPathNotVisible" and "Manual path belum visible" or "Menunggu UI Reel / Fish")
					task.wait(0.25)
				end
			end
		else
			setReelHold(false)
			wasReeling = false
			task.wait(0.25)
		end
	end
	setReelHold(false)
end)

idledConn = LocalPlayer.Idled:Connect(function()
	if active and state.antiAfk then
		pulseAntiAfk()
	end
end)

local function cleanup()
	active = false
	setReelHold(false)
	pcall(task.cancel, loopThread)
	if idledConn then
		idledConn:Disconnect()
		idledConn = nil
	end
	if TouchGui and TouchGui.Parent then
		TouchGui:Destroy()
	end
	if Gui and Gui.Parent then
		Gui:Destroy()
	end
end

CloseBtn.MouseButton1Click:Connect(cleanup)
getgenv().EZDayFishCleanup = cleanup
