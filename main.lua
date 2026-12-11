-- EZDay Universal Inspector & Log Spy (UI + Remotes + Console/LogService)
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local LogService = game:GetService("LogService")
local CoreGui = game:GetService("CoreGui")

local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer and LocalPlayer:FindFirstChildOfClass("PlayerGui")

local function safeParentGui(gui)
	local ok = pcall(function()
		gui.Parent = CoreGui
	end)
	if not ok and PlayerGui then
		pcall(function()
			gui.Parent = PlayerGui
		end)
	end
end

-- Bersihkan instance lama jika re-execute
pcall(function()
	local oldCore = CoreGui:FindFirstChild("EZDaySpyGui")
	if oldCore then oldCore:Destroy() end
end)
if PlayerGui then
	pcall(function()
		local oldPlr = PlayerGui:FindFirstChild("EZDaySpyGui")
		if oldPlr then oldPlr:Destroy() end
	end)
end

local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "EZDaySpyGui"
ScreenGui.ResetOnSpawn = false
ScreenGui.DisplayOrder = 999999
ScreenGui.IgnoreGuiInset = true
safeParentGui(ScreenGui)

local function round(parent, px)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, px)
	c.Parent = parent
end

local function border(parent, color, thick)
	local s = Instance.new("UIStroke")
	s.Color = color
	s.Thickness = thick or 1
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = parent
end

-- Main Window
local Main = Instance.new("Frame")
Main.Name = "Main"
Main.Size = UDim2.new(0, 340, 0, 290)
Main.Position = UDim2.new(0.04, 0, 0.14, 0)
Main.BackgroundColor3 = Color3.fromRGB(15, 17, 23)
Main.BorderSizePixel = 0
Main.Active = true
Main.Draggable = true
Main.ClipsDescendants = true
Main.Parent = ScreenGui
round(Main, 10)
border(Main, Color3.fromRGB(48, 56, 76), 1.2)

-- Header
local Header = Instance.new("Frame")
Header.Size = UDim2.new(1, 0, 0, 36)
Header.BackgroundColor3 = Color3.fromRGB(22, 26, 36)
Header.BorderSizePixel = 0
Header.Parent = Main
round(Header, 10)

local Title = Instance.new("TextLabel")
Title.Size = UDim2.new(1, -90, 1, 0)
Title.Position = UDim2.new(0, 10, 0, 0)
Title.BackgroundTransparency = 1
Title.Text = "EZDay Spy & Log"
Title.TextColor3 = Color3.fromRGB(240, 244, 255)
Title.Font = Enum.Font.GothamBold
Title.TextSize = 13
Title.TextXAlignment = Enum.TextXAlignment.Left
Title.Parent = Header

local ActionBtn = Instance.new("TextButton")
ActionBtn.Size = UDim2.new(0, 52, 0, 24)
ActionBtn.Position = UDim2.new(1, -86, 0.5, -12)
ActionBtn.BackgroundColor3 = Color3.fromRGB(46, 184, 114)
ActionBtn.Text = "Scan"
ActionBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
ActionBtn.Font = Enum.Font.GothamBold
ActionBtn.TextSize = 11
ActionBtn.AutoButtonColor = false
ActionBtn.Parent = Header
round(ActionBtn, 6)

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

-- Tab Bar (UI | Remotes | Logs)
local TabBar = Instance.new("Frame")
TabBar.Size = UDim2.new(1, -16, 0, 28)
TabBar.Position = UDim2.new(0, 8, 0, 42)
TabBar.BackgroundColor3 = Color3.fromRGB(20, 23, 32)
TabBar.BorderSizePixel = 0
TabBar.Parent = Main
round(TabBar, 7)

local TabLayout = Instance.new("UIListLayout")
TabLayout.FillDirection = Enum.FillDirection.Horizontal
TabLayout.Padding = UDim.new(0, 4)
TabLayout.Parent = TabBar

local currentTab = "UI"
local showHiddenUI = false
local logBuffer = {}
local MAX_LOGS = 200

local function pushLog(kind, msg)
	table.insert(logBuffer, {
		kind = kind,
		msg = tostring(msg),
		time = os.date("%H:%M:%S")
	})
	if #logBuffer > MAX_LOGS then
		table.remove(logBuffer, 1)
	end
end

-- Tangkap semua log output / print / warn / error Roblox & script
local logConn = LogService.MessageOut:Connect(function(message, messageType)
	local tag = "LOG"
	if messageType == Enum.MessageType.MessageWarning then
		tag = "WARN"
	elseif messageType == Enum.MessageType.MessageError then
		tag = "ERR"
	elseif messageType == Enum.MessageType.MessageInfo then
		tag = "INFO"
	end
	pushLog(tag, message)
end)

-- Detail Box
local DetailBox = Instance.new("TextBox")
DetailBox.Size = UDim2.new(1, -16, 0, 46)
DetailBox.Position = UDim2.new(0, 8, 0, 76)
DetailBox.BackgroundColor3 = Color3.fromRGB(21, 24, 34)
DetailBox.Text = "Pilih tab UI, Remotes, atau Logs lalu tap Scan."
DetailBox.TextColor3 = Color3.fromRGB(195, 208, 235)
DetailBox.Font = Enum.Font.Code
DetailBox.TextSize = 10
DetailBox.TextWrapped = true
DetailBox.ClearTextOnFocus = false
DetailBox.TextEditable = false
DetailBox.Parent = Main
round(DetailBox, 6)
border(DetailBox, Color3.fromRGB(38, 44, 60), 1)

-- Filter / Mode Strip
local FilterBtn = Instance.new("TextButton")
FilterBtn.Size = UDim2.new(1, -16, 0, 22)
FilterBtn.Position = UDim2.new(0, 8, 0, 126)
FilterBtn.BackgroundColor3 = Color3.fromRGB(28, 33, 46)
FilterBtn.Text = "Mode UI: Visible Only (Tap: Include Hidden)"
FilterBtn.TextColor3 = Color3.fromRGB(160, 185, 230)
FilterBtn.Font = Enum.Font.GothamMedium
FilterBtn.TextSize = 10
FilterBtn.AutoButtonColor = false
FilterBtn.Parent = Main
round(FilterBtn, 6)

-- Scroll List
local List = Instance.new("ScrollingFrame")
List.Size = UDim2.new(1, -16, 1, -160)
List.Position = UDim2.new(0, 8, 0, 153)
List.BackgroundColor3 = Color3.fromRGB(12, 14, 19)
List.BorderSizePixel = 0
List.ScrollBarThickness = 5
List.CanvasSize = UDim2.new(0, 0, 0, 0)
List.Parent = Main
round(List, 6)

local ListGrid = Instance.new("UIListLayout")
ListGrid.Padding = UDim.new(0, 4)
ListGrid.SortOrder = Enum.SortOrder.LayoutOrder
ListGrid.Parent = List

local Highlight = Instance.new("Frame")
Highlight.BackgroundColor3 = Color3.fromRGB(255, 220, 50)
Highlight.BackgroundTransparency = 0.7
Highlight.BorderColor3 = Color3.fromRGB(255, 70, 70)
Highlight.BorderSizePixel = 2
Highlight.Visible = false
Highlight.ZIndex = 9999999
Highlight.Parent = ScreenGui

local function clearRows()
	for _, child in ipairs(List:GetChildren()) do
		if child:IsA("TextButton") then
			child:Destroy()
		end
	end
	Highlight.Visible = false
end

local function addRow(order, labelText, copyText, colorAccent, onTap)
	local row = Instance.new("TextButton")
	row.Size = UDim2.new(1, -8, 0, 32)
	row.BackgroundColor3 = Color3.fromRGB(24, 28, 38)
	row.Text = labelText
	row.TextColor3 = colorAccent or Color3.fromRGB(228, 234, 248)
	row.Font = Enum.Font.Code
	row.TextSize = 10
	row.TextXAlignment = Enum.TextXAlignment.Left
	row.TextTruncate = Enum.TextTruncate.AtEnd
	row.LayoutOrder = order
	row.AutoButtonColor = false
	row.Parent = List
	round(row, 5)

	row.MouseButton1Click:Connect(function()
		DetailBox.Text = copyText
		if setclipboard then
			pcall(setclipboard, copyText)
		end
		if onTap then
			pcall(onTap)
		end
	end)
end

local function refreshCanvas()
	task.wait()
	List.CanvasSize = UDim2.new(0, 0, 0, ListGrid.AbsoluteContentSize.Y + 8)
end

local function scanUI()
	clearRows()
	local idx = 0
	local roots = {}
	if PlayerGui then table.insert(roots, PlayerGui) end
	table.insert(roots, CoreGui)

	for _, root in ipairs(roots) do
		for _, gui in ipairs(root:GetChildren()) do
			if gui:IsA("ScreenGui") and gui.Name ~= "EZDaySpyGui" then
				if showHiddenUI or gui.Enabled then
					for _, obj in ipairs(gui:GetDescendants()) do
						if obj:IsA("GuiObject") and (showHiddenUI or obj.Visible) then
							idx += 1
							local txt = ""
							if obj:IsA("TextLabel") or obj:IsA("TextButton") or obj:IsA("TextBox") then
								txt = " | '" .. tostring(obj.Text):gsub("\n", " ") .. "'"
							end
							local full = obj:GetFullName()
							local line = string.format("[%s] %s (%dx%d)%s",
								obj.ClassName,
								obj.Name,
								math.floor(obj.AbsoluteSize.X),
								math.floor(obj.AbsoluteSize.Y),
								txt
							)
							local info = string.format("%s | Vis:%s | Pos(%d,%d) Size(%d,%d)",
								full,
								tostring(obj.Visible),
								math.floor(obj.AbsolutePosition.X),
								math.floor(obj.AbsolutePosition.Y),
								math.floor(obj.AbsoluteSize.X),
								math.floor(obj.AbsoluteSize.Y)
							)
							addRow(idx, line, info, obj.Visible and Color3.fromRGB(228, 234, 248) or Color3.fromRGB(145, 155, 175), function()
								if obj.Visible and obj.AbsoluteSize.X > 1 and obj.AbsoluteSize.Y > 1 then
									Highlight.Position = UDim2.new(0, obj.AbsolutePosition.X, 0, obj.AbsolutePosition.Y)
									Highlight.Size = UDim2.new(0, obj.AbsoluteSize.X, 0, obj.AbsoluteSize.Y)
									Highlight.Visible = true
									task.delay(1.6, function()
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

	DetailBox.Text = "UI Scan: " .. tostring(idx) .. " item. Tap baris untuk copy path & highlight."
	refreshCanvas()
end

local function scanRemotes()
	clearRows()
	local idx = 0
	local searchContainers = {ReplicatedStorage}
	if LocalPlayer then
		table.insert(searchContainers, LocalPlayer)
	end

	for _, container in ipairs(searchContainers) do
		for _, obj in ipairs(container:GetDescendants()) do
			if obj:IsA("RemoteEvent") or obj:IsA("RemoteFunction") or obj:IsA("BindableEvent") or obj:IsA("BindableFunction") then
				idx += 1
				local line = string.format("[%s] %s", obj.ClassName, obj.Name)
				addRow(idx, line, obj:GetFullName(), Color3.fromRGB(130, 215, 255), nil)
			end
		end
	end

	DetailBox.Text = "Remotes/Bindables: " .. tostring(idx) .. " ditemukan. Tap untuk copy path."
	refreshCanvas()
end

local function scanLogs()
	clearRows()
	for i, entry in ipairs(logBuffer) do
		local col = Color3.fromRGB(220, 226, 240)
		if entry.kind == "WARN" then
			col = Color3.fromRGB(250, 204, 21)
		elseif entry.kind == "ERR" then
			col = Color3.fromRGB(248, 113, 113)
		end
		local line = string.format("[%s][%s] %s", entry.time, entry.kind, entry.msg)
		addRow(i, line, line, col, nil)
	end

	DetailBox.Text = "Logs tercatat: " .. tostring(#logBuffer) .. " baris. Tap untuk copy log."
	refreshCanvas()
end

local function runScan()
	if currentTab == "UI" then
		scanUI()
	elseif currentTab == "Remotes" then
		scanRemotes()
	else
		scanLogs()
	end
end

local tabButtons = {}
local function makeTab(name)
	local btn = Instance.new("TextButton")
	btn.Size = UDim2.new(0.333, -3, 1, 0)
	btn.BackgroundColor3 = Color3.fromRGB(30, 35, 48)
	btn.Text = name
	btn.TextColor3 = Color3.fromRGB(185, 195, 215)
	btn.Font = Enum.Font.GothamBold
	btn.TextSize = 11
	btn.AutoButtonColor = false
	btn.Parent = TabBar
	round(btn, 6)
	tabButtons[name] = btn

	btn.MouseButton1Click:Connect(function()
		currentTab = name
		for k, b in pairs(tabButtons) do
			local sel = (k == currentTab)
			b.BackgroundColor3 = sel and Color3.fromRGB(56, 120, 220) or Color3.fromRGB(30, 35, 48)
			b.TextColor3 = sel and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(185, 195, 215)
		end

		if currentTab == "UI" then
			FilterBtn.Text = showHiddenUI and "Mode UI: Include Hidden (Tap: Visible Only)" or "Mode UI: Visible Only (Tap: Include Hidden)"
		elseif currentTab == "Remotes" then
			FilterBtn.Text = "Scan RemoteEvent / RemoteFunction / Bindable"
		else
			FilterBtn.Text = "Tap di sini buat Clear Log Buffer"
		end

		runScan()
	end)
end

makeTab("UI")
makeTab("Remotes")
makeTab("Logs")

-- Set default tab UI aktif
tabButtons["UI"].BackgroundColor3 = Color3.fromRGB(56, 120, 220)
tabButtons["UI"].TextColor3 = Color3.fromRGB(255, 255, 255)

FilterBtn.MouseButton1Click:Connect(function()
	if currentTab == "UI" then
		showHiddenUI = not showHiddenUI
		FilterBtn.Text = showHiddenUI and "Mode UI: Include Hidden (Tap: Visible Only)" or "Mode UI: Visible Only (Tap: Include Hidden)"
		scanUI()
	elseif currentTab == "Logs" then
		table.clear(logBuffer)
		scanLogs()
	else
		scanRemotes()
	end
end)

ActionBtn.MouseButton1Click:Connect(runScan)

ExitBtn.MouseButton1Click:Connect(function()
	pcall(function()
		if logConn then logConn:Disconnect() end
	end)
	ScreenGui:Destroy()
end)

pushLog("INFO", "EZDay Spy siap.")
scanUI()
