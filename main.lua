-- Sol's RNG Auto Fishing (Auto-Reel + Auto-Close + Auto-Refish)
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local VirtualInputManager = game:GetService("VirtualInputManager")

local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")

if getgenv().SolsFishLoop then
	pcall(task.cancel, getgenv().SolsFishLoop)
end

pcall(function()
	local old = PlayerGui:FindFirstChild("SolsFishHub")
	if old then old:Destroy() end
end)

local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "SolsFishHub"
ScreenGui.ResetOnSpawn = false
ScreenGui.DisplayOrder = 9999
ScreenGui.IgnoreGuiInset = true
ScreenGui.Parent = PlayerGui

local Main = Instance.new("Frame")
Main.Name = "Main"
Main.Size = UDim2.new(0, 240, 0, 165)
Main.Position = UDim2.new(0.04, 0, 0.25, 0)
Main.BackgroundColor3 = Color3.fromRGB(16, 18, 24)
Main.BorderSizePixel = 0
Main.Active = true
Main.Draggable = true
Main.Parent = ScreenGui

local Corner = Instance.new("UICorner")
Corner.CornerRadius = UDim.new(0, 12)
Corner.Parent = Main

local Title = Instance.new("TextLabel")
Title.Size = UDim2.new(1, -24, 0, 30)
Title.Position = UDim2.new(0, 12, 0, 6)
Title.BackgroundTransparency = 1
Title.Text = "Sol's RNG Fish Hub"
Title.TextColor3 = Color3.fromRGB(244, 246, 252)
Title.Font = Enum.Font.GothamBold
Title.TextSize = 14
Title.TextXAlignment = Enum.TextXAlignment.Left
Title.Parent = Main

local StatusLbl = Instance.new("TextLabel")
StatusLbl.Size = UDim2.new(1, -24, 0, 24)
StatusLbl.Position = UDim2.new(0, 12, 0, 34)
StatusLbl.BackgroundTransparency = 1
StatusLbl.Text = "Status: OFF"
StatusLbl.TextColor3 = Color3.fromRGB(170, 180, 205)
StatusLbl.Font = Enum.Font.Gotham
StatusLbl.TextSize = 11
StatusLbl.TextXAlignment = Enum.TextXAlignment.Left
StatusLbl.TextTruncate = Enum.TextTruncate.AtEnd
StatusLbl.Parent = Main

local ToggleBtn = Instance.new("TextButton")
ToggleBtn.Size = UDim2.new(1, -24, 0, 38)
ToggleBtn.Position = UDim2.new(0, 12, 0, 66)
ToggleBtn.BackgroundColor3 = Color3.fromRGB(45, 52, 68)
ToggleBtn.Text = "Auto Fish: OFF"
ToggleBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
ToggleBtn.Font = Enum.Font.GothamBold
ToggleBtn.TextSize = 13
ToggleBtn.Parent = Main

local BtnCorner = Instance.new("UICorner")
BtnCorner.CornerRadius = UDim.new(0, 8)
BtnCorner.Parent = ToggleBtn

local DumpBtn = Instance.new("TextButton")
DumpBtn.Size = UDim2.new(1, -24, 0, 32)
DumpBtn.Position = UDim2.new(0, 12, 0, 114)
DumpBtn.BackgroundColor3 = Color3.fromRGB(32, 42, 64)
DumpBtn.Text = "Dump UI ke Console"
DumpBtn.TextColor3 = Color3.fromRGB(185, 210, 255)
DumpBtn.Font = Enum.Font.GothamSemibold
DumpBtn.TextSize = 11
DumpBtn.Parent = Main

local DumpCorner = Instance.new("UICorner")
DumpCorner.CornerRadius = UDim.new(0, 8)
DumpCorner.Parent = DumpBtn

local running = false
local holding = false

local function setHold(state)
	if holding == state then return end
	holding = state
	pcall(function()
		VirtualInputManager:SendMouseButtonEvent(500, 500, 0, state, game, 1)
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
		local cx = pos.X + (size.X / 2)
		local cy = pos.Y + (size.Y / 2) + 36
		VirtualInputManager:SendMouseButtonEvent(cx, cy, 0, true, game, 1)
		task.wait(0.05)
		VirtualInputManager:SendMouseButtonEvent(cx, cy, 0, false, game, 1)
	end)
end

-- Fungsi dump elemen UI yang sedang terlihat untuk kalibrasi nama/posisi
local function dumpVisibleUI()
	print("========== [DUMP PLAYERGUI] ==========")
	for _, gui in ipairs(PlayerGui:GetChildren()) do
		if gui:IsA("ScreenGui") and gui.Enabled and gui ~= ScreenGui then
			for _, obj in ipairs(gui:GetDescendants()) do
				if obj:IsA("GuiObject") and obj.Visible then
					local info = ""
					if obj:IsA("TextLabel") or obj:IsA("TextButton") then
						info = " | Text='" .. tostring(obj.Text) .. "'"
					end
					print(string.format("%s | %s | Pos(%d,%d) Size(%d,%d)%s",
						obj.ClassName,
						obj:GetFullName(),
						math.floor(obj.AbsolutePosition.X),
						math.floor(obj.AbsolutePosition.Y),
						math.floor(obj.AbsoluteSize.X),
						math.floor(obj.AbsoluteSize.Y),
						info
					))
				end
			end
		end
	end
	print("======================================")
end

DumpBtn.MouseButton1Click:Connect(function()
	dumpVisibleUI()
	StatusLbl.Text = "Status: UI di-dump ke console"
end)

ToggleBtn.MouseButton1Click:Connect(function()
	running = not running
	if running then
		ToggleBtn.Text = "Auto Fish: ON"
		ToggleBtn.BackgroundColor3 = Color3.fromRGB(46, 184, 114)
		StatusLbl.Text = "Status: Aktif..."
	else
		running = false
		setHold(false)
		ToggleBtn.Text = "Auto Fish: OFF"
		ToggleBtn.BackgroundColor3 = Color3.fromRGB(45, 52, 68)
		StatusLbl.Text = "Status: OFF"
	end
end)

local function findCloseOrResultButton()
	for _, gui in ipairs(PlayerGui:GetChildren()) do
		if gui:IsA("ScreenGui") and gui.Enabled and gui ~= ScreenGui then
			local hasResultText = false
			local buttons = {}

			for _, obj in ipairs(gui:GetDescendants()) do
				if obj:IsA("GuiObject") and obj.Visible then
					if obj:IsA("TextLabel") or obj:IsA("TextButton") then
						local t = obj.Text:lower()
						if t:find("fishing failed") or t:find("failed") or t:find("caught") or t:find("you got") or t:find("claim") or t:find("continue") or t:find("close") or t:find("ok") then
							hasResultText = true
						end
					end
					if obj:IsA("TextButton") or obj:IsA("ImageButton") then
						table.insert(buttons, obj)
					end
				end
			end

			if hasResultText and #buttons > 0 then
				-- Prioritaskan tombol close / ok / claim / continue
				for _, b in ipairs(buttons) do
					local bn = b.Name:lower()
					local bt = b:IsA("TextButton") and b.Text:lower() or ""
					if bn:find("close") or bn:find("ok") or bn:find("exit") or bt:find("close") or bt:find("ok") or bt:find("claim") or bt:find("continue") then
						return b
					end
				end
				return buttons[1]
			end
		end
	end
	return nil
end

local function findReelBars()
	-- Cari bar horizontal panjang (minigame reeling) yang punya anak bar/zone
	for _, gui in ipairs(PlayerGui:GetChildren()) do
		if gui:IsA("ScreenGui") and gui.Enabled and gui ~= ScreenGui then
			for _, frame in ipairs(gui:GetDescendants()) do
				if frame:IsA("GuiObject") and frame.Visible and frame.AbsoluteSize.X >= 140 and frame.AbsoluteSize.Y <= 120 then
					local candidates = {}
					for _, child in ipairs(frame:GetDescendants()) do
						if child:IsA("GuiObject") and child.Visible and child ~= frame and child.AbsoluteSize.X > 6 then
							table.insert(candidates, child)
						end
					end

					if #candidates >= 2 then
						-- Sort berdasarkan lebar: zona target biasanya lebih lebar dari pointer, atau cek nama
						local targetZone = nil
						local pointerBar = nil

						for _, c in ipairs(candidates) do
							local cn = c.Name:lower()
							if cn:find("target") or cn:find("zone") or cn:find("safe") or cn:find("green") or cn:find("hit") then
								targetZone = c
							elseif cn:find("pointer") or cn:find("cursor") or cn:find("bar") or cn:find("blue") or cn:find("indicator") then
								pointerBar = c
							end
						end

						if not targetZone or not pointerBar then
							table.sort(candidates, function(a, b)
								return a.AbsoluteSize.X > b.AbsoluteSize.X
							end)
							targetZone = targetZone or candidates[1]
							pointerBar = pointerBar or candidates[#candidates]
						end

						if targetZone and pointerBar and targetZone ~= pointerBar then
							return frame, targetZone, pointerBar
						end
					end
				end
			end
		end
	end
	return nil, nil, nil
end

local function findFishButton()
	for _, gui in ipairs(PlayerGui:GetChildren()) do
		if gui:IsA("ScreenGui") and gui.Enabled and gui ~= ScreenGui then
			for _, obj in ipairs(gui:GetDescendants()) do
				if (obj:IsA("TextButton") or obj:IsA("ImageButton")) and obj.Visible then
					local n = obj.Name:lower()
					local t = obj:IsA("TextButton") and obj.Text:lower() or ""
					if n:find("fish") or n:find("cast") or t == "fish" or t:find("fish") or t:find("cast") then
						return obj
					end
				end
			end
		end
	end
	return nil
end

getgenv().SolsFishLoop = task.spawn(function()
	while ScreenGui.Parent do
		if running then
			-- 1. Cek apakah ada pop-up hasil / Fishing failed yang perlu ditutup
			local closeBtn = findCloseOrResultButton()
			if closeBtn then
				setHold(false)
				StatusLbl.Text = "Status: Close UI (" .. closeBtn.Name .. ")"
				clickGui(closeBtn)
				task.wait(0.6)
			else
				-- 2. Cek apakah minigame reeling sedang aktif
				local reelFrame, targetZone, pointerBar = findReelBars()
				if reelFrame and targetZone and pointerBar then
					StatusLbl.Text = "Status: Reeling -> " .. targetZone.Name
					local zoneCenter = targetZone.AbsolutePosition.X + (targetZone.AbsoluteSize.X * 0.5)
					local ptrPos = pointerBar.AbsolutePosition.X + (pointerBar.AbsoluteSize.X * 0.5)

					if ptrPos < zoneCenter then
						setHold(true)
					else
						setHold(false)
					end
					RunService.Heartbeat:Wait()
				else
					-- 3. Tidak reeling & tidak ada pop-up -> klik tombol Fish untuk mulai / refish
					setHold(false)
					local fishBtn = findFishButton()
					if fishBtn then
						StatusLbl.Text = "Status: Klik Fish (" .. fishBtn.Name .. ")"
						clickGui(fishBtn)
						task.wait(1.4)
					else
						StatusLbl.Text = "Status: Menunggu / dekat air"
						task.wait(0.3)
					end
				end
			end
		else
			setHold(false)
			task.wait(0.25)
		end
	end
	setHold(false)
end)
