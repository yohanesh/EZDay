-- Simple PlayerGui Spy (Delta / Mobile & PC)
local Players = game:GetService("Players")
local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")

pcall(function()
	local old = PlayerGui:FindFirstChild("SimpleUISpy")
	if old then old:Destroy() end
end)

local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "SimpleUISpy"
ScreenGui.ResetOnSpawn = false
ScreenGui.DisplayOrder = 10000
ScreenGui.IgnoreGuiInset = true
ScreenGui.Parent = PlayerGui

local Main = Instance.new("Frame")
Main.Size = UDim2.new(0, 320, 0, 260)
Main.Position = UDim2.new(0.05, 0, 0.15, 0)
Main.BackgroundColor3 = Color3.fromRGB(16, 18, 24)
Main.BorderSizePixel = 0
Main.Active = true
Main.Draggable = true
Main.Parent = ScreenGui

Instance.new("UICorner", Main).CornerRadius = UDim.new(0, 10)

local Top = Instance.new("Frame")
Top.Size = UDim2.new(1, 0, 0, 36)
Top.BackgroundColor3 = Color3.fromRGB(24, 28, 38)
Top.BorderSizePixel = 0
Top.Parent = Main
Instance.new("UICorner", Top).CornerRadius = UDim.new(0, 10)

local Title = Instance.new("TextLabel")
Title.Size = UDim2.new(1, -110, 1, 0)
Title.Position = UDim2.new(0, 10, 0, 0)
Title.BackgroundTransparency = 1
Title.Text = "PlayerGui Spy"
Title.TextColor3 = Color3.fromRGB(240, 244, 255)
Title.Font = Enum.Font.GothamBold
Title.TextSize = 13
Title.TextXAlignment = Enum.TextXAlignment.Left
Title.Parent = Top

local ScanBtn = Instance.new("TextButton")
ScanBtn.Size = UDim2.new(0, 56, 0, 24)
ScanBtn.Position = UDim2.new(1, -92, 0.5, -12)
ScanBtn.BackgroundColor3 = Color3.fromRGB(46, 184, 114)
ScanBtn.Text = "Scan"
ScanBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
ScanBtn.Font = Enum.Font.GothamBold
ScanBtn.TextSize = 11
ScanBtn.Parent = Top
Instance.new("UICorner", ScanBtn).CornerRadius = UDim.new(0, 6)

local CloseBtn = Instance.new("TextButton")
CloseBtn.Size = UDim2.new(0, 26, 0, 24)
CloseBtn.Position = UDim2.new(1, -32, 0.5, -12)
CloseBtn.BackgroundColor3 = Color3.fromRGB(185, 55, 65)
CloseBtn.Text = "X"
CloseBtn.TextColor3.fromRGB(255, 255, 255)
CloseBtn.Font = Enum.Font.GothamBold
CloseBtn.TextSize = 11
CloseBtn.Parent = Top
Instance.new("UICorner", CloseBtn).CornerRadius = UDim.new(0, 6)

local InfoBox = Instance.new("TextBox")
InfoBox.Size = UDim2.new(1, -16, 0, 44)
InfoBox.Position = UDim2.new(0, 8, 0, 42)
InfoBox.BackgroundColor3 = Color3.fromRGB(22, 25, 34)
InfoBox.Text = "Tap Scan saat UI target muncul, lalu tap salah satu item di bawah."
InfoBox.TextColor3 = Color3.fromRGB(190, 205, 235)
InfoBox.Font = Enum.Font.Code
InfoBox.TextSize = 10
InfoBox.TextWrapped = true
InfoBox.ClearTextOnFocus = false
InfoBox.TextEditable = false
InfoBox.Parent = Main
Instance.new("UICorner", InfoBox).CornerRadius = UDim.new(0, 6)

local Scroll = Instance.new("ScrollingFrame")
Scroll.Size = UDim2.new(1, -16, 1, -96)
Scroll.Position = UDim2.new(0, 8, 0, 92)
Scroll.BackgroundColor3 = Color3.fromRGB(12, 14, 19)
Scroll.BorderSizePixel = 0
Scroll.ScrollBarThickness = 5
Scroll.CanvasSize = UDim2.new(0, 0, 0, 0)
Scroll.Parent = Main
Instance.new("UICorner", Scroll).CornerRadius = UDim.new(0, 6)

local Layout = Instance.new("UIListLayout")
Layout.Padding = UDim.new(0, 4)
Layout.Parent = Scroll

-- Box highlight sementara buat nunjukin objek mana yang kepilih
local HighlightBox = Instance.new("Frame")
HighlightBox.BackgroundTransparency = 0.65
HighlightBox.BackgroundColor3 = Color3.fromRGB(255, 220, 40)
HighlightBox.BorderColor3 = Color3.fromRGB(255, 80, 80)
HighlightBox.BorderSizePixel = 2
HighlightBox.Visible = false
HighlightBox.ZIndex = 99999
HighlightBox.Parent = ScreenGui

local function clearList()
	for _, child in ipairs(Scroll:GetChildren()) do
		if child:IsA("TextButton") then
			child:Destroy()
		end
	end
end

local function scanVisible()
	clearList()
	HighlightBox.Visible = false
	local count = 0

	for _, gui in ipairs(PlayerGui:GetChildren()) do
		if gui:IsA("ScreenGui") and gui.Enabled and gui ~= ScreenGui then
			for _, obj in ipairs(gui:GetDescendants()) do
				if obj:IsA("GuiObject") and obj.Visible then
					count += 1
					local extra = ""
					if obj:IsA("TextLabel") or obj:IsA("TextButton") or obj:IsA("TextBox") then
						extra = " | Txt: '" .. tostring(obj.Text) .. "'"
					end

					local row = Instance.new("TextButton")
					row.Size = UDim2.new(1, -8, 0, 34)
					row.BackgroundColor3 = Color3.fromRGB(26, 30, 40)
					row.Text = string.format("[%s] %s (%dx%d)%s",
						obj.ClassName,
						obj.Name,
						math.floor(obj.AbsoluteSize.X),
						math.floor(obj.AbsoluteSize.Y),
						extra
					)
					row.TextColor3 = Color3.fromRGB(225, 232, 248)
					row.Font = Enum.Font.Code
					row.TextSize = 10
					row.TextXAlignment = Enum.TextXAlignment.Left
					row.TextTruncate = Enum.TextTruncate.AtEnd
					row.Parent = Scroll
					Instance.new("UICorner", row).CornerRadius = UDim.new(0, 5)

					row.MouseButton1Click:Connect(function()
						local fullPath = obj:GetFullName()
						InfoBox.Text = string.format("%s | Pos(%d,%d) Size(%d,%d)",
							fullPath,
							math.floor(obj.AbsolutePosition.X),
							math.floor(obj.AbsolutePosition.Y),
							math.floor(obj.AbsoluteSize.X),
							math.floor(obj.AbsoluteSize.Y)
						)
						if setclipboard then
							pcall(setclipboard, fullPath)
						end
						HighlightBox.Position = UDim2.new(0, obj.AbsolutePosition.X, 0, obj.AbsolutePosition.Y)
						HighlightBox.Size = UDim2.new(0, obj.AbsoluteSize.X, 0, obj.AbsoluteSize.Y)
						HighlightBox.Visible = true
						task.delay(1.8, function()
							if HighlightBox and HighlightBox.Parent then
								HighlightBox.Visible = false
							end
						end)
					end)
				end
			end
		end
	end

	task.wait()
	Scroll.CanvasSize = UDim2.new(0, 0, 0, Layout.AbsoluteContentSize.Y + 8)
	InfoBox.Text = "Ketemu " .. tostring(count) .. " objek Visible. Tap baris untuk highlight & copy path."
end

ScanBtn.MouseButton1Click:Connect(scanVisible)
CloseBtn.MouseButton1Click:Connect(function()
	ScreenGui:Destroy()
end)
