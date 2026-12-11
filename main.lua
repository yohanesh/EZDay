-- EZDay Spy v2.1 (Copy All Logs + Anti-Lag + Skip Chat)
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local LogService = game:GetService("LogService")
local CoreGui = game:GetService("CoreGui")

local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer and LocalPlayer:FindFirstChildOfClass("PlayerGui")

local function safeParent(gui)
	if pcall(function() gui.Parent = CoreGui end) then return end
	if PlayerGui then
		pcall(function() gui.Parent = PlayerGui end)
	end
end

-- Cleanup instance lama
pcall(function()
	local c = CoreGui:FindFirstChild("EZDaySpyGui")
	if c then c:Destroy() end
end)
if PlayerGui then
	pcall(function()
		local p = PlayerGui:FindFirstChild("EZDaySpyGui")
		if p then p:Destroy() end
	end)
end

local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "EZDaySpyGui"
ScreenGui.ResetOnSpawn = false
ScreenGui.DisplayOrder = 999999
ScreenGui.IgnoreGuiInset = true
safeParent(ScreenGui)

local function round(parent, px)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, px)
	c.Parent = parent
end

local function stroke(parent, color, thick)
	local s = Instance.new("UIStroke")
	s.Color = color
	s.Thickness = thick or 1
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = parent
end

local MAX_RENDER_ROWS = 250
local currentTab = "UI"
local showHiddenUI = false
local skipChatUI = true
local selectedCopyText = ""
local clearConfirmArmed = false
local logs = {}

local function addLog(source, msg)
	table.insert(logs, {
		time = os.date("%H:%M:%S"),
		source = source,
		msg = tostring(msg)
	})
	if #logs > 300 then
		table.remove(logs, 1)
	end
end

local function buildAllLogsText()
	if #logs == 0 then
		return ""
	end
	local lines = table.create(#logs)
	for i, entry in ipairs(logs) do
		lines[i] = string.format("[%s][%s] %s", entry.time, entry.source, entry.msg)
	end
	return table.concat(lines, "\n")
end

local logConn = LogService.MessageOut:Connect(function(message, msgType)
	local tag = "OUT"
	if msgType == Enum.MessageType.MessageWarning then
		tag = "WARN"
	elseif msgType == Enum.MessageType.MessageError then
		tag = "ERR"
	end
	addLog(tag, message)
end)

-- Main Window
local Main = Instance.new("Frame")
Main.Name = "Main"
Main.Size = UDim2.new(0, 346, 0, 305)
Main.Position = UDim2.new(0.03, 0, 0.14, 0)
Main.BackgroundColor3 = Color3.fromRGB(15, 17, 23)
Main.BorderSizePixel = 0
Main.Active = true
Main.Draggable = true
Main.ClipsDescendants = true
Main.Parent = ScreenGui
round(Main, 10)
stroke(Main, Color3.fromRGB(48, 56, 76), 1.2)

-- Header
local Header = Instance.new("Frame")
Header.Size = UDim2.new(1, 0, 0, 36)
Header.BackgroundColor3 = Color3.fromRGB(22, 26, 36)
Header.BorderSizePixel = 0
Header.Parent = Main
round(Header, 10)

local Title = Instance.new("TextLabel")
Title.Size = UDim2.new(1, -96, 1, 0)
Title.Position = UDim2.new(0, 10, 0, 0)
Title.BackgroundTransparency = 1
Title.Text = "EZDay Spy v2.1"
Title.TextColor3 = Color3.fromRGB(242, 246, 255)
Title.Font = Enum.Font.GothamBold
Title.TextSize = 13
Title.TextXAlignment = Enum.TextXAlignment.Left
Title.Parent = Header

local ScanBtn = Instance.new("TextButton")
ScanBtn.Size = UDim2.new(0, 56, 0, 24)
ScanBtn.Position = UDim2.new(1, -90, 0.5, -12)
ScanBtn.BackgroundColor3 = Color3.fromRGB(46, 184, 114)
ScanBtn.Text = "Scan"
ScanBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
ScanBtn.Font = Enum.Font.GothamBold
ScanBtn.TextSize = 11
ScanBtn.AutoButtonColor = false
ScanBtn.Parent = Header
round(ScanBtn, 6)

local ExitBtn = Instance.new("TextButton")
ExitBtn.Size = UDim2.new(0, 24, 0, 24)
ExitBtn.Position = UDim2.new(1, -30, 0.5, -12)
ExitBtn.BackgroundColor3 = Color3.fromRGB(185, 55, 65)
ExitBtn.Text = "X"
ExitBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
ExitBtn.Font = Enum.Font.GothamBold
ExitBtn.TextSize = 11
ExitBtn.AutoButtonColor = false
ExitBtn.Parent = Header
round(ExitBtn, 6)

-- Tabs
local TabBar = Instance.new("Frame")
TabBar.Size = UDim2.new(1, -16, 0, 28)
TabBar.Position = UDim2.new(0, 8, 0, 42)
TabBar.BackgroundColor3 = Color3.fromRGB(20, 23, 32)
TabBar.BorderSizePixel = 0
TabBar.Parent = Main
round(TabBar, 7)

local TabList = Instance.new("UIListLayout")
TabList.FillDirection = Enum.FillDirection.Horizontal
TabList.Padding = UDim.new(0, 4)
TabList.Parent = TabBar

-- Info & Copy Bar
local InfoCard = Instance.new("Frame")
InfoCard.Size = UDim2.new(1, -16, 0, 54)
InfoCard.Position = UDim2.new(0, 8, 0, 75)
InfoCard.BackgroundColor3 = Color3.fromRGB(21, 24, 34)
InfoCard.BorderSizePixel = 0
InfoCard.Parent = Main
round(InfoCard, 7)
stroke(InfoCard, Color3.fromRGB(38, 44, 60), 1)

local InfoBox = Instance.new("TextBox")
InfoBox.Size = UDim2.new(1, -86, 1, -8)
InfoBox.Position = UDim2.new(0, 8, 0, 4)
InfoBox.BackgroundTransparency = 1
InfoBox.Text = "Tap item di bawah lalu tekan Copy."
InfoBox.TextColor3 = Color3.fromRGB(200, 212, 238)
InfoBox.Font = Enum.Font.Code
InfoBox.TextSize = 10
InfoBox.TextWrapped = true
InfoBox.ClearTextOnFocus = false
InfoBox.TextEditable = false
InfoBox.Parent = InfoCard

local CopyBtn = Instance.new("TextButton")
CopyBtn.Size = UDim2.new(0, 72, 0, 34)
CopyBtn.Position = UDim2.new(1, -78, 0.5, -17)
CopyBtn.BackgroundColor3 = Color3.fromRGB(56, 120, 220)
CopyBtn.Text = "Copy"
CopyBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
CopyBtn.Font = Enum.Font.GothamBold
CopyBtn.TextSize = 11
CopyBtn.AutoButtonColor = false
CopyBtn.Parent = InfoCard
round(CopyBtn, 6)

-- Sub-controls
local SubBar = Instance.new("Frame")
SubBar.Size = UDim2.new(1, -16, 0, 24)
SubBar.Position = UDim2.new(0, 8, 0, 134)
SubBar.BackgroundTransparency = 1
SubBar.Parent = Main

local ModeBtn = Instance.new("TextButton")
ModeBtn.Size = UDim2.new(0.5, -2, 1, 0)
ModeBtn.Position = UDim2.new(0, 0, 0, 0)
ModeBtn.BackgroundColor3 = Color3.fromRGB(28, 33, 46)
ModeBtn.Text = "UI: Visible Only"
ModeBtn.TextColor3 = Color3.fromRGB(170, 192, 235)
ModeBtn.Font = Enum.Font.GothamMedium
ModeBtn.TextSize = 10
ModeBtn.AutoButtonColor = false
ModeBtn.Parent = SubBar
round(ModeBtn, 6)

local ExtraBtn = Instance.new("TextButton")
ExtraBtn.Size = UDim2.new(0.5, -2, 1, 0)
ExtraBtn.Position = UDim2.new(0.5, 2, 0, 0)
ExtraBtn.BackgroundColor3 = Color3.fromRGB(28, 33, 46)
ExtraBtn.Text = "Skip Chat: ON"
ExtraBtn.TextColor3 = Color3.fromRGB(110, 220, 160)
ExtraBtn.Font = Enum.Font.GothamMedium
ExtraBtn.TextSize = 10
ExtraBtn.AutoButtonColor = false
ExtraBtn.Parent = SubBar
round(ExtraBtn, 6)

-- List Container
local Scroll = Instance.new("ScrollingFrame")
Scroll.Size = UDim2.new(1, -16, 1, -170)
Scroll.Position = UDim2.new(0, 8, 0, 163)
Scroll.BackgroundColor3 = Color3.fromRGB(12, 14, 19)
Scroll.BorderSizePixel = 0
Scroll.ScrollBarThickness = 5
Scroll.CanvasSize = UDim2.new(0, 0, 0, 0)
Scroll.Parent = Main
round(Scroll, 7)

local ScrollLayout = Instance.new("UIListLayout")
ScrollLayout.Padding = UDim.new(0, 4)
ScrollLayout.SortOrder = Enum.SortOrder.LayoutOrder
ScrollLayout.Parent = Scroll

-- Highlight overlay
local Highlight = Instance.new("Frame")
Highlight.BackgroundColor3 = Color3.fromRGB(255, 220, 50)
Highlight.BackgroundTransparency = 0.72
Highlight.BorderColor3 = Color3.fromRGB(255, 70, 70)
Highlight.BorderSizePixel = 2
Highlight.Visible = false
Highlight.ZIndex = 9999999
Highlight.Parent = ScreenGui

local function doCopy(text, countLabel)
	if not text or text == "" then
		InfoBox.Text = "Tidak ada data untuk di-copy."
		return
	end
	InfoBox.Text = text
	local copied = false
	if setclipboard then
		copied = pcall(setclipboard, text)
	end
	CopyBtn.Text = copied and (countLabel or "Copied!") or "Selected"
	CopyBtn.BackgroundColor3 = copied and Color3.fromRGB(46, 184, 114) or Color3.fromRGB(95, 115, 160)
	task.delay(1.3, function()
		if CopyBtn and CopyBtn.Parent then
			CopyBtn.Text = (currentTab == "Logs") and "Copy All" or "Copy"
			CopyBtn.BackgroundColor3 = Color3.fromRGB(56, 120, 220)
		end
	end)
end

CopyBtn.MouseButton1Click:Connect(function()
	if currentTab == "Logs" then
		local allText = buildAllLogsText()
		doCopy(allText, "Copied " .. tostring(#logs))
	else
		doCopy(selectedCopyText ~= "" and selectedCopyText or InfoBox.Text, "Copied!")
	end
end)

local function isChatGui(nameStr)
	local low = nameStr:lower()
	return low:find("chat") or low:find("bubble") or low:find("textchat") or low:find("experiencechat")
end

local function clearRows()
	for _, child in ipairs(Scroll:GetChildren()) do
		if child:IsA("TextButton") then
			child:Destroy()
		end
	end
	Highlight.Visible = false
	clearConfirmArmed = false
end

local function finalizeCanvas()
	Scroll.CanvasSize = UDim2.new(0, 0, 0, ScrollLayout.AbsoluteContentSize.Y + 8)
	Scroll.CanvasPosition = Vector2.new(0, 0)
end

local function makeRow(order, labelText, copyValue, color, onSelect)
	local row = Instance.new("TextButton")
	row.Size = UDim2.new(1, -8, 0, 30)
	row.BackgroundColor3 = Color3.fromRGB(24, 28, 38)
	row.Text = labelText
	row.TextColor3 = color or Color3.fromRGB(228, 234, 248)
	row.Font = Enum.Font.Code
	row.TextSize = 10
	row.TextXAlignment = Enum.TextXAlignment.Left
	row.TextTruncate = Enum.TextTruncate.AtEnd
	row.LayoutOrder = order
	row.AutoButtonColor = false
	row.Parent = Scroll
	round(row, 5)

	row.MouseButton1Click:Connect(function()
		selectedCopyText = copyValue
		InfoBox.Text = copyValue
		if onSelect then
			pcall(onSelect)
		end
	end)
end

local function scanUI()
	clearRows()
	local totalMatched = 0
	local rendered = 0

	local roots = {}
	if PlayerGui then table.insert(roots, PlayerGui) end
	table.insert(roots, CoreGui)

	for _, root in ipairs(roots) do
		for _, gui in ipairs(root:GetChildren()) do
			if gui:IsA("ScreenGui") and gui.Name ~= "EZDaySpyGui" then
				if not (skipChatUI and isChatGui(gui.Name)) then
					if showHiddenUI or gui.Enabled then
						for _, obj in ipairs(gui:GetDescendants()) do
							if obj:IsA("GuiObject") and (showHiddenUI or obj.Visible) then
								if not (skipChatUI and isChatGui(obj.Name)) then
									totalMatched += 1
									if rendered < MAX_RENDER_ROWS then
										rendered += 1
										local txt = ""
										if obj:IsA("TextLabel") or obj:IsA("TextButton") or obj:IsA("TextBox") then
											local clean = tostring(obj.Text):gsub("\n", " "):sub(1, 24)
											if clean ~= "" then
												txt = " | '" .. clean .. "'"
											end
										end

										local line = string.format("[%s] %s (%dx%d)%s",
											obj.ClassName,
											obj.Name,
											math.floor(obj.AbsoluteSize.X),
											math.floor(obj.AbsoluteSize.Y),
											txt
										)

										makeRow(rendered, line, obj.Name, obj.Visible and Color3.fromRGB(228, 234, 248) or Color3.fromRGB(145, 155, 175), function()
											local fullPath = obj:GetFullName()
											local detail = string.format("%s | Vis:%s | Pos(%d,%d) Size(%d,%d)",
												fullPath,
												tostring(obj.Visible),
												math.floor(obj.AbsolutePosition.X),
												math.floor(obj.AbsolutePosition.Y),
												math.floor(obj.AbsoluteSize.X),
												math.floor(obj.AbsoluteSize.Y)
											)
											selectedCopyText = fullPath
											InfoBox.Text = detail
											addLog("UI", obj.Name .. " (" .. obj.ClassName .. ") -> " .. fullPath)

											if obj.Visible and obj.AbsoluteSize.X > 1 and obj.AbsoluteSize.Y > 1 then
												Highlight.Position = UDim2.new(0, obj.AbsolutePosition.X, 0, obj.AbsolutePosition.Y)
												Highlight.Size = UDim2.new(0, obj.AbsoluteSize.X, 0, obj.AbsoluteSize.Y)
												Highlight.Visible = true
												task.delay(1.5, function()
													if Highlight and Highlight.Parent then
														Highlight.Visible = false
													end
												end)
											end
										end)
									end
								end
							end
						end
					end
				end
			end
		end
	end

	InfoBox.Text = string.format("UI: %d total (tampil %d). Tap item lalu tekan Copy.", totalMatched, rendered)
	finalizeCanvas()
end

local function scanRemotes()
	clearRows()
	local count = 0
	local containers = {ReplicatedStorage}
	if LocalPlayer then table.insert(containers, LocalPlayer) end

	for _, c in ipairs(containers) do
		for _, obj in ipairs(c:GetDescendants()) do
			if obj:IsA("RemoteEvent") or obj:IsA("RemoteFunction") or obj:IsA("BindableEvent") or obj:IsA("BindableFunction") then
				if count < MAX_RENDER_ROWS then
					count += 1
					local path = obj:GetFullName()
					makeRow(count, "[" .. obj.ClassName .. "] " .. obj.Name, path, Color3.fromRGB(130, 215, 255), function()
						selectedCopyText = path
						InfoBox.Text = path
						addLog("REMOTE", obj.Name .. " -> " .. path)
					end)
				end
			end
		end
	end

	InfoBox.Text = "Remotes: " .. tostring(count) .. " item. Tap item lalu tekan Copy."
	finalizeCanvas()
end

local function renderLogs()
	clearRows()
	local startIdx = math.max(1, #logs - MAX_RENDER_ROWS + 1)
	local rowNum = 0
	for i = #logs, startIdx, -1 do
		rowNum += 1
		local entry = logs[i]
		local col = Color3.fromRGB(220, 226, 240)
		if entry.source == "WARN" then
			col = Color3.fromRGB(250, 204, 21)
		elseif entry.source == "ERR" then
			col = Color3.fromRGB(248, 113, 113)
		elseif entry.source == "UI" then
			col = Color3.fromRGB(110, 220, 160)
		elseif entry.source == "REMOTE" then
			col = Color3.fromRGB(130, 215, 255)
		end

		local textLine = string.format("[%s][%s] %s", entry.time, entry.source, entry.msg)
		makeRow(rowNum, textLine, textLine, col, function()
			selectedCopyText = textLine
			InfoBox.Text = textLine
		end)
	end

	InfoBox.Text = "Logs: " .. tostring(#logs) .. " baris. Tap 'Copy All' buat salin semua."
	finalizeCanvas()
end

local function refreshCurrentTab()
	if currentTab == "UI" then
		CopyBtn.Text = "Copy"
		ModeBtn.Text = showHiddenUI and "UI: Include Hidden" or "UI: Visible Only"
		ExtraBtn.Text = skipChatUI and "Skip Chat: ON" or "Skip Chat: OFF"
		ExtraBtn.TextColor3 = skipChatUI and Color3.fromRGB(110, 220, 160) or Color3.fromRGB(248, 165, 115)
		scanUI()
	elseif currentTab == "Remotes" then
		CopyBtn.Text = "Copy"
		ModeBtn.Text = "Scan All Remotes"
		ExtraBtn.Text = "Log Remotes: Auto"
		ExtraBtn.TextColor3 = Color3.fromRGB(130, 215, 255)
		scanRemotes()
	else
		CopyBtn.Text = "Copy All"
		ModeBtn.Text = "Refresh Logs"
		ExtraBtn.Text = "Clear Logs (2x)"
		ExtraBtn.TextColor3 = Color3.fromRGB(248, 113, 113)
		renderLogs()
	end
end

local tabs = {}
for _, name in ipairs({"UI", "Remotes", "Logs"}) do
	local b = Instance.new("TextButton")
	b.Size = UDim2.new(0.333, -3, 1, 0)
	b.BackgroundColor3 = Color3.fromRGB(30, 35, 48)
	b.Text = name
	b.TextColor3 = Color3.fromRGB(185, 195, 215)
	b.Font = Enum.Font.GothamBold
	b.TextSize = 11
	b.AutoButtonColor = false
	b.Parent = TabBar
	round(b, 6)
	tabs[name] = b

	b.MouseButton1Click:Connect(function()
		currentTab = name
		for k, btn in pairs(tabs) do
			local activeTab = (k == currentTab)
			btn.BackgroundColor3 = activeTab and Color3.fromRGB(56, 120, 220) or Color3.fromRGB(30, 35, 48)
			btn.TextColor3 = activeTab and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(185, 195, 215)
		end
		refreshCurrentTab()
	end)
end

tabs["UI"].BackgroundColor3 = Color3.fromRGB(56, 120, 220)
tabs["UI"].TextColor3 = Color3.fromRGB(255, 255, 255)

ModeBtn.MouseButton1Click:Connect(function()
	if currentTab == "UI" then
		showHiddenUI = not showHiddenUI
		scanUI()
	elseif currentTab == "Remotes" then
		scanRemotes()
	else
		renderLogs()
	end
end)

ExtraBtn.MouseButton1Click:Connect(function()
	if currentTab == "UI" then
		skipChatUI = not skipChatUI
		scanUI()
	elseif currentTab == "Logs" then
		if not clearConfirmArmed then
			clearConfirmArmed = true
			ExtraBtn.Text = "Tap Lagi: Clear!"
		else
			table.clear(logs)
			clearConfirmArmed = false
			addLog("INFO", "Log buffer dibersihkan.")
			renderLogs()
		end
	end
end)

ScanBtn.MouseButton1Click:Connect(refreshCurrentTab)

ExitBtn.MouseButton1Click:Connect(function()
	pcall(function()
		if logConn then logConn:Disconnect() end
	end)
	ScreenGui:Destroy()
end)

addLog("INFO", "EZDay Spy v2.1 aktif.")
refreshCurrentTab()
