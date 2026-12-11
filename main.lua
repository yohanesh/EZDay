-- EZDay Spy v3.1 | Controller + Viewer + Detail Popup + Floating Minimize Icons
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

-- Helper bikin ikon buatan sendiri (Gear / Spy Lens / Log Doc)
local function buildCustomIcon(parent, kind)
	-- Coba buat EditableImage kalau runtime mendukung (gambar piksel murni tanpa asset eksternal)
	local okEditable = false
	pcall(function()
		if Instance.new("EditableImage") then
			okEditable = true
		end
	end)

	local iconHolder = Instance.new("Frame")
	iconHolder.Size = UDim2.new(1, 0, 1, 0)
	iconHolder.BackgroundTransparency = 1
	iconHolder.Parent = parent

	if okEditable then
		local okDraw = pcall(function()
			local sz = 32
			local img = Instance.new("EditableImage")
			img.Size = Vector2.new(sz, sz)

			local function setPx(x, y, r, g, b, a)
				if x >= 0 and x < sz and y >= 0 and y < sz then
					img:WritePixels(Vector2.new(x, y), Vector2.new(1, 1), {r, g, b, a or 1})
				end
			end

			local function drawCircleOutline(cx, cy, rad, r, g, b)
				for deg = 0, 359 do
					local radAng = math.rad(deg)
					local px = math.floor(cx + math.cos(radAng) * rad + 0.5)
					local py = math.floor(cy + math.sin(radAng) * rad + 0.5)
					setPx(px, py, r, g, b, 1)
				end
			end

			local function drawFilledCircle(cx, cy, rad, r, g, b)
				for y = math.floor(cy - rad), math.ceil(cy + rad) do
					for x = math.floor(cx - rad), math.ceil(cx + rad) do
						local dx = x - cx
						local dy = y - cy
						if (dx * dx + dy * dy) <= (rad * rad) then
							setPx(x, y, r, g, b, 1)
						end
					end
				end
			end

			if kind == "gear" then
				-- Ikon Gear (Setting)
				drawCircleOutline(16, 16, 8, 0.92, 0.95, 1)
				drawCircleOutline(16, 16, 7, 0.92, 0.95, 1)
				drawFilledCircle(16, 16, 3.2, 0.36, 0.75, 0.98)
				for i = 0, 7 do
					local ang = math.rad(i * 45)
					local tx = math.floor(16 + math.cos(ang) * 10.5 + 0.5)
					local ty = math.floor(16 + math.sin(ang) * 10.5 + 0.5)
					drawFilledCircle(tx, ty, 2.2, 0.92, 0.95, 1)
				end
			elseif kind == "spy" then
				-- Ikon Spy (Kaca pembesar / lensa pengintai)
				drawCircleOutline(14, 14, 7.5, 0.35, 0.88, 0.65)
				drawCircleOutline(14, 14, 6.5, 0.35, 0.88, 0.65)
				drawFilledCircle(14, 14, 2.5, 0.95, 0.82, 0.25)
				for step = 0, 9 do
					local hx = math.floor(19.5 + step * 0.85)
					local hy = math.floor(19.5 + step * 0.85)
					drawFilledCircle(hx, hy, 2.1, 0.92, 0.95, 1)
				end
			else
				-- Ikon Log (Dokumen / garis catatan)
				for y = 6, 26 do
					for x = 8, 24 do
						if x == 8 or x == 24 or y == 6 or y == 26 then
							setPx(x, y, 0.92, 0.95, 1, 1)
						end
					end
				end
				for rowY = 11, 21, 5 do
					for x = 11, 21 do
						setPx(x, rowY, 0.45, 0.78, 0.98, 1)
					end
				end
			end

			local imgLbl = Instance.new("ImageLabel")
			imgLbl.Size = UDim2.new(0, 26, 0, 26)
			imgLbl.Position = UDim2.new(0.5, -13, 0.5, -13)
			imgLbl.BackgroundTransparency = 1
			imgLbl.ImageContent = Content.fromObject(img)
			imgLbl.Parent = iconHolder
		end)

		if okDraw then
			return iconHolder
		end
	end

	-- Fallback visual geometris kalau EditableImage tidak tersedia
	local badge = Instance.new("Frame")
	badge.Size = UDim2.new(0, 20, 0, 20)
	badge.Position = UDim2.new(0.5, -10, 0.5, -10)
	badge.BackgroundColor3 = (kind == "spy") and Color3.fromRGB(46, 184, 114)
		or (kind == "gear") and Color3.fromRGB(56, 120, 220)
		or Color3.fromRGB(145, 110, 235)
	badge.BorderSizePixel = 0
	badge.Parent = iconHolder
	round(badge, (kind == "spy") and 10 or 5)

	local core = Instance.new("Frame")
	core.Size = UDim2.new(0, 8, 0, 8)
	core.Position = UDim2.new(0.5, -4, 0.5, -4)
	core.BackgroundColor3 = Color3.fromRGB(16, 18, 24)
	core.BorderSizePixel = 0
	core.Parent = badge
	round(core, 4)

	return iconHolder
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

-- Helper format nilai Lua untuk detail remote / log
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

-- Tangkap console output jika Spy aktif
local logServiceConn = LogService.MessageOut:Connect(function(message, msgType)
	if not state.spyEnabled then return end
	local cat = "CONSOLE"
	if msgType == Enum.MessageType.MessageWarning then
		cat = "WARN"
	elseif msgType == Enum.MessageType.MessageError then
		cat = "ERR"
	end
	pushLog(cat, message, string.format("Type: %s\nMessage: %s", tostring(msgType.Name), tostring(message)))
end)

-- Hook namecall RemoteEvent / RemoteFunction saat Spy aktif
local hooked = false
local function setupRemoteHook()
	if hooked or not hookmetamethod then return end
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
pcall(setupRemoteHook)

-- ==========================================
-- FLOATING MINIMIZE ICONS GUI (Ala Delta)
-- ==========================================
local MinIconGui = Instance.new("ScreenGui")
MinIconGui.Name = "EZDaySpyMinIcons"
MinIconGui.ResetOnSpawn = false
MinIconGui.DisplayOrder = 1000002
MinIconGui.IgnoreGuiInset = true
safeParent(MinIconGui)

local function makeFloatingIcon(xPos, yPos, kind, accentColor, onRestore)
	local iconBtn = Instance.new("TextButton")
	iconBtn.Size = UDim2.new(0, 44, 0, 44)
	iconBtn.Position = UDim2.new(0, xPos, 0, yPos)
	iconBtn.BackgroundColor3 = Color3.fromRGB(18, 21, 30)
	iconBtn.Text = ""
	iconBtn.AutoButtonColor = false
	iconBtn.Active = true
	iconBtn.Draggable = true
	iconBtn.Visible = false
	iconBtn.Parent = MinIconGui
	round(iconBtn, 12)
	stroke(iconBtn, accentColor, 1.6)

	buildCustomIcon(iconBtn, kind)

	local dragMoved = false
	local startPos = iconBtn.Position
	iconBtn.MouseButton1Down:Connect(function()
		dragMoved = false
		startPos = iconBtn.Position
	end)
	iconBtn.MouseButton1Click:Connect(function()
		if (iconBtn.Position - startPos).Magnitude > 6 then
			dragMoved = true
		end
		if not dragMoved then
			iconBtn.Visible = false
			onRestore()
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
PopupMinBtn.Text = "−"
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
VMinBtn.Text = "−"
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

ClearBtn.MouseButton1Click
