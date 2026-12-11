-- EZDay Spy v3.3 | Fixed Tap-to-Restore Floating Icons + Full Script
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local LogService = game:GetService("LogService")
local UserInputService = game:GetService("UserInputService")
local CoreGui = game:GetService("CoreGui")

local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer and LocalPlayer:FindFirstChildOfClass("PlayerGui")

local function safeParent(gui)
	if pcall(function() gui.Parent = CoreGui end) then return end
	if PlayerGui then
		pcall(function() gui.Parent = PlayerGui end)
	end
end

-- Bersihkan instance lama jika re-execute
for _, root in ipairs({CoreGui, PlayerGui}) do
	if root then
		pcall(function()
			for _, name in ipairs({"EZDaySpyController", "EZDaySpyViewer", "EZDaySpyPopup", "EZDaySpyMinIcons"}) do
				local old = root:FindFirstChild(name)
				if old then old:Destroy() end
			end
		end)
	end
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

-- Ikon bawaan murni UI native (spy lens / log lines / gear ring)
local function buildNativeIcon(parent, kind)
	local holder = Instance.new("Frame")
	holder.Size = UDim2.new(1, 0, 1, 0)
	holder.BackgroundTransparency = 1
	holder.Parent = parent

	if kind == "spy" then
		local ring = Instance.new("Frame")
		ring.Size = UDim2.new(0, 16, 0, 16)
		ring.Position = UDim2.new(0, 8, 0, 8)
		ring.BackgroundTransparency = 1
		ring.Parent = holder
		round(ring, 8)
		stroke(ring, Color3.fromRGB(70, 220, 145), 2.2)

		local pupil = Instance.new("Frame")
		pupil.Size = UDim2.new(0, 6, 0, 6)
		pupil.Position = UDim2.new(0.5, -3, 0.5, -3)
		pupil.BackgroundColor3 = Color3.fromRGB(250, 210, 65)
		pupil.BorderSizePixel = 0
		pupil.Parent = ring
		round(pupil, 3)

		local handle = Instance.new("Frame")
		handle.Size = UDim2.new(0, 8, 0, 3)
		handle.Position = UDim2.new(0, 22, 0, 24)
		handle.Rotation = 45
		handle.BackgroundColor3 = Color3.fromRGB(235, 242, 255)
		handle.BorderSizePixel = 0
		handle.Parent = holder
		round(handle, 2)
	elseif kind == "gear" then
		local outer = Instance.new("Frame")
		outer.Size = UDim2.new(0, 18, 0, 18)
		outer.Position = UDim2.new(0.5, -9, 0.5, -9)
		outer.BackgroundTransparency = 1
		outer.Parent = holder
		round(outer, 9)
		stroke(outer, Color3.fromRGB(165, 130, 250), 2.4)

		local inner = Instance.new("Frame")
		inner.Size = UDim2.new(0, 6, 0, 6)
		inner.Position = UDim2.new(0.5, -3, 0.5, -3)
		inner.BackgroundColor3 = Color3.fromRGB(95, 175, 255)
		inner.BorderSizePixel = 0
		inner.Parent = holder
		round(inner, 3)
	else
		local doc = Instance.new("Frame")
		doc.Size = UDim2.new(0, 18, 0, 22)
		doc.Position = UDim2.new(0.5, -9, 0.5, -11)
		doc.BackgroundColor3 = Color3.fromRGB(28, 34, 48)
		doc.BorderSizePixel = 0
		doc.Parent = holder
		round(doc, 3)
		stroke(doc, Color3.fromRGB(115, 195, 255), 1.5)

		for idx, yOff in ipairs({5, 10, 15}) do
			local line = Instance.new("Frame")
			line.Size = UDim2.new(0, (idx == 3) and 7 or 10, 0, 2)
			line.Position = UDim2.new(0, 4, 0, yOff)
			line.BackgroundColor3 = Color3.fromRGB(220, 232, 252)
			line.BorderSizePixel = 0
			line.Parent = doc
			round(line, 1)
		end
	end

	return holder
end

-- State utama
local state = {
	spyEnabled = false,
	skipChat = true,
	includeHidden = false,
	maxScanPerType = 120
}

local logs = {}
local MAX_LOGS = 400
local viewerVisible = true
local popupVisible = false

local function formatValue(val, indent)
	indent = indent or 0
	local pad = string.rep("    ", indent)
	local nextPad = string.rep("    ", indent + 1)
	local t = typeof(val)

	if t == "string" then
		return string.format("%q", val)
	elseif t == "number" or t == "boolean" then
		return tostring(val)
	elseif t == "nil" then
		return "nil"
	elseif t == "Vector3" then
		return string.format("Vector3.new(%s, %s, %s)", tostring(val.X), tostring(val.Y), tostring(val.Z))
	elseif t == "Vector2" then
		return string.format("Vector2.new(%s, %s)", tostring(val.X), tostring(val.Y))
	elseif t == "CFrame" then
		local p = val.Position
		return string.format("CFrame.new(%s, %s, %s)", tostring(p.X), tostring(p.Y), tostring(p.Z))
	elseif t == "Instance" then
		return val:GetFullName()
	elseif t == "table" then
		local parts = {"{"}
		for k, v in pairs(val) do
			local keyStr = (type(k) == "string") and string.format("[%q]", k) or string.format("[%s]", tostring(k))
			table.insert(parts, string.format("%s%s = %s,", nextPad, keyStr, formatValue(v, indent + 1)))
		end
		table.insert(parts, pad .. "}")
		return table.concat(parts, "\n")
	else
		return string.format("%s(%s)", t, tostring(val))
	end
end

local function buildRemoteCallSnippet(remoteObj, methodName, args)
	local path = remoteObj:GetFullName()
	local fullPathExpr = path:match("^game%.") and path or ("game." .. path)
	if #args == 0 then
		return string.format("%s:%s()", fullPathExpr, methodName)
	end
	local formattedArgs = {}
	for _, a in ipairs(args) do
		table.insert(formattedArgs, formatValue(a, 0))
	end
	return string.format("%s:%s(%s)", fullPathExpr, methodName, table.concat(formattedArgs, ", "))
end

local function pushLog(category, title, detail)
	table.insert(logs, {
		time = os.date("%H:%M:%S"),
		category = category,
		title = tostring(title),
		detail = tostring(detail)
	})
	if #logs > MAX_LOGS then
		table.remove(logs, 1)
	end
end

local function getAllLogsText()
	if #logs == 0 then return "" end
	local out = table.create(#logs)
	for i, entry in ipairs(logs) do
		out[i] = string.format("[%s][%s] %s\n%s", entry.time, entry.category, entry.title, entry.detail)
	end
	return table.concat(out, "\n\n---\n\n")
end

local logServiceConn = nil
pcall(function()
	logServiceConn = LogService.MessageOut:Connect(function(message, msgType)
		if not state.spyEnabled then return end
		local cat = "CONSOLE"
		if msgType == Enum.MessageType.MessageWarning then
			cat = "WARN"
		elseif msgType == Enum.MessageType.MessageError then
			cat = "ERR"
		end
		pushLog(cat, message, string.format("Type: %s\nMessage: %s", tostring(msgType.Name), tostring(message)))
	end)
end)

local hooked = false
pcall(function()
	if not hooked and hookmetamethod and getnamecallmethod then
		hooked = true
		local oldNamecall
		oldNamecall = hookmetamethod(game, "__namecall", function(self, ...)
			local method = getnamecallmethod()
			if state.spyEnabled and typeof(self) == "Instance" and (method == "FireServer" or method == "InvokeServer") then
				if self:IsA("RemoteEvent") or self:IsA("RemoteFunction") then
					local args = {...}
					local snippet = buildRemoteCallSnippet(self, method, args)
					pushLog("REMOTE", self.Name .. ":" .. method, snippet)
				end
			end
			return oldNamecall(self, ...)
		end)
	end
end)

-- ==========================================
-- FLOATING MINIMIZE ICONS GUI (Tap-to-Restore Aman)
-- ==========================================
local MinIconGui = Instance.new("ScreenGui")
MinIconGui.Name = "EZDaySpyMinIcons"
MinIconGui.ResetOnSpawn = false
MinIconGui.DisplayOrder = 1000005
MinIconGui.IgnoreGuiInset = true
safeParent(MinIconGui)

local function makeFloatingIcon(xPos, yPos, kind, accentColor, onRestore)
	local iconBtn = Instance.new("TextButton")
	iconBtn.Size = UDim2.new(0, 46, 0, 46)
	iconBtn.Position = UDim2.new(0, xPos, 0, yPos)
	iconBtn.BackgroundColor3 = Color3.fromRGB(18, 21, 30)
	iconBtn.Text = ""
	iconBtn.AutoButtonColor = false
	iconBtn.Active = true
	iconBtn.Draggable = true
	iconBtn.Visible = false
	iconBtn.Parent = MinIconGui
	round(iconBtn, 12)
	stroke(iconBtn, accentColor, 1.8)

	pcall(function()
		buildNativeIcon(iconBtn, kind)
	end)

	local pressStart = nil
	local movedDistance = 0

	iconBtn.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			pressStart = input.Position
			movedDistance = 0
		end
	end)

	UserInputService.InputChanged:Connect(function(input)
		if pressStart and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			movedDistance = math.max(movedDistance, (input.Position - pressStart).Magnitude)
		end
	end)

	iconBtn.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			local wasTap = pressStart ~= nil and movedDistance <= 12
			pressStart = nil
			movedDistance = 0
			if wasTap and iconBtn.Visible then
				iconBtn.Visible = false
				pcall(onRestore)
			end
		end
	end)

	-- Fallback klik standar bila InputEnded tidak terpanggil
	iconBtn.MouseButton1Click:Connect(function()
		if iconBtn.Visible then
			iconBtn.Visible = false
			pcall(onRestore)
		end
	end)

	return iconBtn
end

local CtrlFloatIcon
local ViewerFloatIcon
local PopupFloatIcon

-- ==========================================
-- 1. POPUP DETAIL LOG
-- ==========================================
local PopupGui = Instance.new("ScreenGui")
PopupGui.Name = "EZDaySpyPopup"
PopupGui.ResetOnSpawn = false
PopupGui.DisplayOrder = 1000001
PopupGui.IgnoreGuiInset = true
safeParent(PopupGui)

local PopupFrame = Instance.new("Frame")
PopupFrame.Size = UDim2.new(0, 360, 0, 235)
PopupFrame.Position = UDim2.new(0.5, -180, 0.5, -117)
PopupFrame.BackgroundColor3 = Color3.fromRGB(16, 19, 27)
PopupFrame.BorderSizePixel = 0
PopupFrame.Active = true
PopupFrame.Draggable = true
PopupFrame.Visible = false
PopupFrame.Parent = PopupGui
round(PopupFrame, 10)
stroke(PopupFrame, Color3.fromRGB(70, 130, 235), 1.4)

local PopupHeader = Instance.new("Frame")
PopupHeader.Size = UDim2.new(1, 0, 0, 36)
PopupHeader.BackgroundColor3 = Color3.fromRGB(24, 29, 41)
PopupHeader.BorderSizePixel = 0
PopupHeader.Parent = PopupFrame
round(PopupHeader, 10)

local PopupTitle = Instance.new("TextLabel")
PopupTitle.Size = UDim2.new(1, -144, 1, 0)
PopupTitle.Position = UDim2.new(0, 10, 0, 0)
PopupTitle.BackgroundTransparency = 1
PopupTitle.Text = "Detail Log"
PopupTitle.TextColor3 = Color3.fromRGB(245, 248, 255)
PopupTitle.Font = Enum.Font.GothamBold
PopupTitle.TextSize = 12
PopupTitle.TextXAlignment = Enum.TextXAlignment.Left
PopupTitle.TextTruncate = Enum.TextTruncate.AtEnd
PopupTitle.Parent = PopupHeader

local PopupCopyBtn = Instance.new("TextButton")
PopupCopyBtn.Size = UDim2.new(0, 60, 0, 24)
PopupCopyBtn.Position = UDim2.new(1, -124, 0.5, -12)
PopupCopyBtn.BackgroundColor3 = Color3.fromRGB(46, 184, 114)
PopupCopyBtn.Text = "Copy"
PopupCopyBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
PopupCopyBtn.Font = Enum.Font.GothamBold
PopupCopyBtn.TextSize = 11
PopupCopyBtn.AutoButtonColor = false
PopupCopyBtn.Parent = PopupHeader
round(PopupCopyBtn, 6)

local PopupMinBtn = Instance.new("TextButton")
PopupMinBtn.Size = UDim2.new(0, 24, 0, 24)
PopupMinBtn.Position = UDim2.new(1, -58, 0.5, -12)
PopupMinBtn.BackgroundColor3 = Color3.fromRGB(45, 52, 70)
PopupMinBtn.Text = "-"
PopupMinBtn.TextColor3 = Color3.fromRGB(235, 240, 252)
PopupMinBtn.Font = Enum.Font.GothamBold
PopupMinBtn.TextSize = 14
PopupMinBtn.AutoButtonColor = false
PopupMinBtn.Parent = PopupHeader
round(PopupMinBtn, 6)

local PopupCloseBtn = Instance.new("TextButton")
PopupCloseBtn.Size = UDim2.new(0, 24, 0, 24)
PopupCloseBtn.Position = UDim2.new(1, -29, 0.5, -12)
PopupCloseBtn.BackgroundColor3 = Color3.fromRGB(185, 55, 65)
PopupCloseBtn.Text = "X"
PopupCloseBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
PopupCloseBtn.Font = Enum.Font.GothamBold
PopupCloseBtn.TextSize = 11
PopupCloseBtn.AutoButtonColor = false
PopupCloseBtn.Parent = PopupHeader
round(PopupCloseBtn, 6)

local PopupScroll = Instance.new("ScrollingFrame")
PopupScroll.Size = UDim2.new(1, -16, 1, -46)
PopupScroll.Position = UDim2.new(0, 8, 0, 42)
PopupScroll.BackgroundColor3 = Color3.fromRGB(11, 13, 18)
PopupScroll.BorderSizePixel = 0
PopupScroll.ScrollBarThickness = 5
PopupScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
PopupScroll.AutomaticCanvasSize = Enum.AutomaticSize.XY
PopupScroll.Parent = PopupFrame
round(PopupScroll, 7)

local PopupDetailBox = Instance.new("TextBox")
PopupDetailBox.Size = UDim2.new(1, -12, 0, 175)
PopupDetailBox.Position = UDim2.new(0, 6, 0, 6)
PopupDetailBox.BackgroundTransparency = 1
PopupDetailBox.Text = ""
PopupDetailBox.TextColor3 = Color3.fromRGB(215, 228, 250)
PopupDetailBox.Font = Enum.Font.Code
PopupDetailBox.TextSize = 11
PopupDetailBox.TextXAlignment = Enum.TextXAlignment.Left
PopupDetailBox.TextYAlignment = Enum.TextYAlignment.Top
PopupDetailBox.TextWrapped = false
PopupDetailBox.ClearTextOnFocus = false
PopupDetailBox.TextEditable = false
PopupDetailBox.AutomaticSize = Enum.AutomaticSize.XY
PopupDetailBox.Parent = PopupScroll

local currentPopupText = ""

local function openPopup(entry)
	PopupGui.Enabled = true
	PopupTitle.Text = string.format("[%s] %s (%s)", entry.category, entry.title, entry.time)
	currentPopupText = entry.detail
	PopupDetailBox.Text = entry.detail
	PopupCopyBtn.Text = "Copy"
	PopupCopyBtn.BackgroundColor3 = Color3.fromRGB(46, 184, 114)
	popupVisible = true
	PopupFrame.Visible = true
	if PopupFloatIcon then PopupFloatIcon.Visible = false end
end

PopupCopyBtn.MouseButton1Click:Connect(function()
	if currentPopupText == "" then return end
	local ok = false
	if setclipboard then
		ok = pcall(setclipboard, currentPopupText)
	end
	PopupCopyBtn.Text = ok and "Copied!" or "Ready"
	task.delay(1.2, function()
		if PopupCopyBtn and PopupCopyBtn.Parent then
			PopupCopyBtn.Text = "Copy"
		end
	end)
end)

PopupMinBtn.MouseButton1Click:Connect(function()
	PopupFrame.Visible = false
	if PopupFloatIcon then PopupFloatIcon.Visible = true end
end)

PopupCloseBtn.MouseButton1Click:Connect(function()
	popupVisible = false
	PopupFrame.Visible = false
	if PopupFloatIcon then PopupFloatIcon.Visible = false end
end)

-- ==========================================
-- 2. LOG VIEWER WINDOW
-- ==========================================
local ViewerGui = Instance.new("ScreenGui")
ViewerGui.Name = "EZDaySpyViewer"
ViewerGui.ResetOnSpawn = false
ViewerGui.DisplayOrder = 999999
ViewerGui.IgnoreGuiInset = true
safeParent(ViewerGui)

local Viewer = Instance.new("Frame")
Viewer.Size = UDim2.new(0, 340, 0, 230)
Viewer.Position = UDim2.new(0.42, 0, 0.16, 0)
Viewer.BackgroundColor3 = Color3.fromRGB(15, 17, 23)
Viewer.BorderSizePixel = 0
Viewer.Active = true
Viewer.Draggable = true
Viewer.ClipsDescendants = true
Viewer.Visible = viewerVisible
Viewer.Parent = ViewerGui
round(Viewer, 10)
stroke(Viewer, Color3.fromRGB(48, 56, 76), 1.2)

local VHeader = Instance.new("Frame")
VHeader.Size = UDim2.new(1, 0, 0, 34)
VHeader.BackgroundColor3 = Color3.fromRGB(22, 26, 36)
VHeader.BorderSizePixel = 0
VHeader.Parent = Viewer
round(VHeader, 10)

local VTitle = Instance.new("TextLabel")
VTitle.Size = UDim2.new(1, -178, 1, 0)
VTitle.Position = UDim2.new(0, 10, 0, 0)
VTitle.BackgroundTransparency = 1
VTitle.Text = "Captured Logs"
VTitle.TextColor3 = Color3.fromRGB(240, 245, 255)
VTitle.Font = Enum.Font.GothamBold
VTitle.TextSize = 12
VTitle.TextXAlignment = Enum.TextXAlignment.Left
VTitle.Parent = VHeader

local CopyAllBtn = Instance.new("TextButton")
CopyAllBtn.Size = UDim2.new(0, 68, 0, 22)
CopyAllBtn.Position = UDim2.new(1, -168, 0.5, -11)
CopyAllBtn.BackgroundColor3 = Color3.fromRGB(56, 120, 220)
CopyAllBtn.Text = "Copy All"
CopyAllBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
CopyAllBtn.Font = Enum.Font.GothamBold
CopyAllBtn.TextSize = 10
CopyAllBtn.AutoButtonColor = false
CopyAllBtn.Parent = VHeader
round(CopyAllBtn, 6)

local ClearBtn = Instance.new("TextButton")
ClearBtn.Size = UDim2.new(0, 48, 0, 22)
ClearBtn.Position = UDim2.new(1, -94, 0.5, -11)
ClearBtn.BackgroundColor3 = Color3.fromRGB(165, 52, 62)
ClearBtn.Text = "Clear"
ClearBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
ClearBtn.Font = Enum.Font.GothamBold
ClearBtn.TextSize = 10
ClearBtn.AutoButtonColor = false
ClearBtn.Parent = VHeader
round(ClearBtn, 6)

local VMinBtn = Instance.new("TextButton")
VMinBtn.Size = UDim2.new(0, 24, 0, 22)
VMinBtn.Position = UDim2.new(1, -40, 0.5, -11)
VMinBtn.BackgroundColor3 = Color3.fromRGB(45, 52, 70)
VMinBtn.Text = "-"
VMinBtn.TextColor3 = Color3.fromRGB(235, 240, 252)
VMinBtn.Font = Enum.Font.GothamBold
VMinBtn.TextSize = 13
VMinBtn.AutoButtonColor = false
VMinBtn.Parent = VHeader
round(VMinBtn, 6)

local LogScroll = Instance.new("ScrollingFrame")
LogScroll.Size = UDim2.new(1, -16, 1, -44)
LogScroll.Position = UDim2.new(0, 8, 0, 40)
LogScroll.BackgroundColor3 = Color3.fromRGB(11, 13, 18)
LogScroll.BorderSizePixel = 0
LogScroll.ScrollBarThickness = 5
LogScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
LogScroll.Parent = Viewer
round(LogScroll, 7)

local LogLayout = Instance.new("UIListLayout")
LogLayout.Padding = UDim.new(0, 4)
LogLayout.SortOrder = Enum.SortOrder.LayoutOrder
LogLayout.Parent = LogScroll

local function refreshLogsUI()
	for _, ch in ipairs(LogScroll:GetChildren()) do
		if ch:IsA("TextButton") then
			ch:Destroy()
		end
	end

	local rowIdx = 0
	for i = #logs, 1, -1 do
		rowIdx += 1
		local entry = logs[i]
		local col = Color3.fromRGB(220, 228, 242)
		if entry.category == "REMOTE" then
			col = Color3.fromRGB(115, 215, 255)
		elseif entry.category == "UI" then
			col = Color3.fromRGB(110, 225, 160)
		elseif entry.category == "WARN" then
			col = Color3.fromRGB(250, 204, 21)
		elseif entry.category == "ERR" then
			col = Color3.fromRGB(248, 113, 113)
		end

		local btn = Instance.new("TextButton")
		btn.Size = UDim2.new(1, -8, 0, 28)
		btn.BackgroundColor3 = Color3.fromRGB(23, 27, 37)
		btn.Text = string.format("[%s][%s] %s", entry.time, entry.category, entry.title)
		btn.TextColor3 = col
		btn.Font = Enum.Font.Code
		btn.TextSize = 10
		btn.TextXAlignment = Enum.TextXAlignment.Left
		btn.TextTruncate = Enum.TextTruncate.AtEnd
		btn.LayoutOrder = rowIdx
		btn.AutoButtonColor = false
		btn.Parent = LogScroll
		round(btn, 5)

		btn.MouseButton1Click:Connect(function()
			openPopup(entry)
		end)
	end

	VTitle.Text = "Captured Logs (" .. tostring(#logs) .. ")"
	LogScroll.CanvasSize = UDim2.new(0, 0, 0, LogLayout.AbsoluteContentSize.Y + 8)
end

CopyAllBtn.MouseButton1Click:Connect(function()
	local text = getAllLogsText()
	if text == "" then return end
	local ok = false
	if setclipboard then
		ok = pcall(setclipboard, text)
	end
	CopyAllBtn.Text = ok and "Copied All!" or "No Clip"
	task.delay(1.2, function()
		if CopyAllBtn and CopyAllBtn.Parent then
			CopyAllBtn.Text = "Copy All"
		end
	end)
end)

ClearBtn.MouseButton1Click:Connect(function()
	table.clear(logs)
	refreshLogsUI()
end)

local ViewerToggleBtn

VMinBtn.MouseButton1Click:Connect(function()
	viewerVisible = false
	Viewer.Visible = false
	if ViewerFloatIcon then ViewerFloatIcon.Visible = true end
	if ViewerToggleBtn then ViewerToggleBtn.Text = "Log Window: Hidden" end
end)

-- ==========================================
-- 3. SCAN FUNCTIONS
-- ==========================================
local function isChatName(n)
	local low = n:lower()
	return low:find("chat") or low:find("bubble") or low:find("textchat") or low:find("experiencechat")
end

local function doScanUI()
	if not state.spyEnabled then
		pushLog("SYS", "Spy OFF", "Nyalakan Spy ON di Controller terlebih dahulu.")
		refreshLogsUI()
		return
	end

	local count = 0
	local roots = {}
	if PlayerGui then table.insert(roots, PlayerGui) end
	table.insert(roots, CoreGui)

	for _, root in ipairs(roots) do
		for _, gui in ipairs(root:GetChildren()) do
			if gui:IsA("ScreenGui") and not gui.Name:match("^EZDaySpy") then
				if not (state.skipChat and isChatName(gui.Name)) then
					if state.includeHidden or gui.Enabled then
						for _, obj in ipairs(gui:GetDescendants()) do
							if obj:IsA("GuiObject") and (state.includeHidden or obj.Visible) then
								if not (state.skipChat and isChatName(obj.Name)) then
									if count < state.maxScanPerType then
										count += 1
										local extraText = ""
										if obj:IsA("TextLabel") or obj:IsA("TextButton") or obj:IsA("TextBox") then
											extraText = "\nText: " .. tostring(obj.Text)
										end
										local detail = string.format(
											"Class: %s\nName: %s\nPath: %s\nVisible: %s\nPosition: (%d, %d)\nSize: (%d, %d)%s",
											obj.ClassName,
											obj.Name,
											obj:GetFullName(),
											tostring(obj.Visible),
											math.floor(obj.AbsolutePosition.X),
											math.floor(obj.AbsolutePosition.Y),
											math.floor(obj.AbsoluteSize.X),
											math.floor(obj.AbsoluteSize.Y),
											extraText
										)
										pushLog("UI", obj.Name .. " [" .. obj.ClassName .. "]", detail)
									end
								end
							end
						end
					end
				end
			end
		end
	end

	pushLog("SYS", "Scan UI Selesai", "Tercatat " .. tostring(count) .. " item UI ke logs.")
	refreshLogsUI()
end

local function doScanRemotes()
	if not state.spyEnabled then
		pushLog("SYS", "Spy OFF", "Nyalakan Spy ON di Controller terlebih dahulu.")
		refreshLogsUI()
		return
	end

	local count = 0
	local containers = {ReplicatedStorage}
	if LocalPlayer then table.insert(containers, LocalPlayer) end

	for _, c in ipairs(containers) do
		for _, obj in ipairs(c:GetDescendants()) do
			if obj:IsA("RemoteEvent") or obj:IsA("RemoteFunction") or obj:IsA("BindableEvent") or obj:IsA("BindableFunction") then
				if count < state.maxScanPerType then
					count += 1
					local path = obj:GetFullName()
					local fullExpr = path:match("^game%.") and path or ("game." .. path)
					local methodHint = obj:IsA("RemoteFunction") and "InvokeServer()" or "FireServer()"
					local detail = string.format(
						"Class: %s\nName: %s\nPath: %s\nSample Call:\n%s:%s",
						obj.ClassName,
						obj.Name,
						path,
						fullExpr,
						methodHint
					)
					pushLog("REMOTE", obj.Name .. " [" .. obj.ClassName .. "]", detail)
				end
			end
		end
	end

	pushLog("SYS", "Scan Remotes Selesai", "Tercatat " .. tostring(count) .. " remote ke logs.")
	refreshLogsUI()
end

local function doScanAll()
	if not state.spyEnabled then
		pushLog("SYS", "Spy OFF", "Nyalakan Spy ON di Controller terlebih dahulu.")
		refreshLogsUI()
		return
	end
	doScanUI()
	doScanRemotes()
end

-- ==========================================
-- 4. CONTROLLER WINDOW
-- ==========================================
local CtrlGui = Instance.new("ScreenGui")
CtrlGui.Name = "EZDaySpyController"
CtrlGui.ResetOnSpawn = false
CtrlGui.DisplayOrder = 1000000
CtrlGui.IgnoreGuiInset = true
safeParent(CtrlGui)

local Ctrl = Instance.new("Frame")
Ctrl.Size = UDim2.new(0, 236, 0, 242)
Ctrl.Position = UDim2.new(0.04, 0, 0.16, 0)
Ctrl.BackgroundColor3 = Color3.fromRGB(15, 17, 23)
Ctrl.BorderSizePixel = 0
Ctrl.Active = true
Ctrl.Draggable = true
Ctrl.Parent = CtrlGui
round(Ctrl, 10)
stroke(Ctrl, Color3.fromRGB(48, 56, 76), 1.2)

local CHeader = Instance.new("Frame")
CHeader.Size = UDim2.new(1, 0, 0, 34)
CHeader.BackgroundColor3 = Color3.fromRGB(22, 26, 36)
CHeader.BorderSizePixel = 0
CHeader.Parent = Ctrl
round(CHeader, 10)

local CTitle = Instance.new("TextLabel")
CTitle.Size = UDim2.new(1, -68, 1, 0)
CTitle.Position = UDim2.new(0, 10, 0, 0)
CTitle.BackgroundTransparency = 1
CTitle.Text = "Spy Controller"
CTitle.TextColor3 = Color3.fromRGB(242, 246, 255)
CTitle.Font = Enum.Font.GothamBold
CTitle.TextSize = 12
CTitle.TextXAlignment = Enum.TextXAlignment.Left
CTitle.Parent = CHeader

local CMinBtn = Instance.new("TextButton")
CMinBtn.Size = UDim2.new(0, 24, 0, 24)
CMinBtn.Position = UDim2.new(1, -56, 0.5, -12)
CMinBtn.BackgroundColor3 = Color3.fromRGB(45, 52, 70)
CMinBtn.Text = "-"
CMinBtn.TextColor3 = Color3.fromRGB(235, 240, 252)
CMinBtn.Font = Enum.Font.GothamBold
CMinBtn.TextSize = 14
CMinBtn.AutoButtonColor = false
CMinBtn.Parent = CHeader
round(CMinBtn, 6)

local CExit = Instance.new("TextButton")
CExit.Size = UDim2.new(0, 24, 0, 24)
CExit.Position = UDim2.new(1, -28, 0.5, -12)
CExit.BackgroundColor3 = Color3.fromRGB(185, 55, 65)
CExit.Text = "X"
CExit.TextColor3 = Color3.fromRGB(255, 255, 255)
CExit.Font = Enum.Font.GothamBold
CExit.TextSize = 11
CExit.AutoButtonColor = false
CExit.Parent = CHeader
round(CExit, 6)

local function makeCtrlBtn(text, yPos, bgColor, onClick)
	local b = Instance.new("TextButton")
	b.Size = UDim2.new(1, -16, 0, 28)
	b.Position = UDim2.new(0, 8, 0, yPos)
	b.BackgroundColor3 = bgColor
	b.Text = text
	b.TextColor3 = Color3.fromRGB(255, 255, 255)
	b.Font = Enum.Font.GothamBold
	b.TextSize = 11
	b.AutoButtonColor = false
	b.Parent = Ctrl
	round(b, 7)
	b.MouseButton1Click:Connect(onClick)
	return b
end

local SpyToggleBtn = makeCtrlBtn("Spy: OFF (Idle)", 42, Color3.fromRGB(68, 74, 92), function() end)
SpyToggleBtn.MouseButton1Click:Connect(function()
	state.spyEnabled = not state.spyEnabled
	if state.spyEnabled then
		SpyToggleBtn.Text = "Spy: ON (Active)"
		SpyToggleBtn.BackgroundColor3 = Color3.fromRGB(46, 184, 114)
		pushLog("SYS", "Spy Diaktifkan", "Siap scan UI / Remotes atau tangkap activity.")
	else
		SpyToggleBtn.Text = "Spy: OFF (Idle)"
		SpyToggleBtn.BackgroundColor3 = Color3.fromRGB(68, 74, 92)
		pushLog("SYS", "Spy Dimatikan", "Mode idle, tidak melakukan scan/log otomatis.")
	end
	refreshLogsUI()
end)

makeCtrlBtn("Scan UI", 76, Color3.fromRGB(36, 98, 186), doScanUI)
makeCtrlBtn("Scan Remotes", 110, Color3.fromRGB(36, 98, 186), doScanRemotes)
makeCtrlBtn("Scan All (UI + Remotes)", 144, Color3.fromRGB(78, 64, 188), doScanAll)

local ChatToggleBtn = makeCtrlBtn("Skip Chat: ON", 178, Color3.fromRGB(28, 34, 48), function() end)
ChatToggleBtn.MouseButton1Click:Connect(function()
	state.skipChat = not state.skipChat
	ChatToggleBtn.Text = state.skipChat and "Skip Chat: ON" or "Skip Chat: OFF"
	ChatToggleBtn.BackgroundColor3 = state.skipChat and Color3.fromRGB(28, 34, 48) or Color3.fromRGB(140, 82, 32)
end)

ViewerToggleBtn = makeCtrlBtn("Log Window: Shown", 210, Color3.fromRGB(28, 34, 48), function() end)
ViewerToggleBtn.Size = UDim2.new(1, -16, 0, 24)
ViewerToggleBtn.MouseButton1Click:Connect(function()
	viewerVisible = not viewerVisible
	Viewer.Visible = viewerVisible
	if ViewerFloatIcon then ViewerFloatIcon.Visible = not viewerVisible end
	ViewerToggleBtn.Text = viewerVisible and "Log Window: Shown" or "Log Window: Hidden"
end)
Ctrl.Size = UDim2.new(0, 236, 0, 242)

CtrlFloatIcon = makeFloatingIcon(18, 110, "spy", Color3.fromRGB(46, 184, 114), function()
	CtrlGui.Enabled = true
	Ctrl.Visible = true
end)

ViewerFloatIcon = makeFloatingIcon(18, 164, "log", Color3.fromRGB(56, 120, 220), function()
	ViewerGui.Enabled = true
	viewerVisible = true
	Viewer.Visible = true
	ViewerToggleBtn.Text = "Log Window: Shown"
end)

PopupFloatIcon = makeFloatingIcon(18, 218, "gear", Color3.fromRGB(165, 115, 245), function()
	if popupVisible then
		PopupGui.Enabled = true
		PopupFrame.Visible = true
	end
end)

CMinBtn.MouseButton1Click:Connect(function()
	Ctrl.Visible = false
	if CtrlFloatIcon then CtrlFloatIcon.Visible = true end
end)

CExit.MouseButton1Click:Connect(function()
	state.spyEnabled = false
	pcall(function()
		if logServiceConn then logServiceConn:Disconnect() end
	end)
	CtrlGui:Destroy()
	ViewerGui:Destroy()
	PopupGui:Destroy()
	MinIconGui:Destroy()
end)

refreshLogsUI()
