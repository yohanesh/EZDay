local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local VirtualInputManager = game:GetService("VirtualInputManager")

local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")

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
Main.Size = UDim2.new(0, 230, 0, 155)
Main.Position = UDim2.new(0.05, 0, 0.25, 0)
Main.BackgroundColor3 = Color3.fromRGB(16, 18, 24)
Main.BorderSizePixel = 0
Main.Active = true
Main.Draggable = true
Main.Parent = ScreenGui

local Corner = Instance.new("UICorner")
Corner.CornerRadius = UDim.new(0, 12)
Corner.Parent = Main

local Title = Instance.new("TextLabel")
Title.Size = UDim2.new(1, -20, 0, 32)
Title.Position = UDim2.new(0, 12, 0, 6)
Title.BackgroundTransparency = 1
Title.Text = "Sol's RNG Fish Hub"
Title.TextColor3 = Color3.fromRGB(244, 246, 252)
Title.Font = Enum.Font.GothamBold
Title.TextSize = 14
Title.TextXAlignment = Enum.TextXAlignment.Left
Title.Parent = Main

local StatusLbl = Instance.new("TextLabel")
StatusLbl.Size = UDim2.new(1, -20, 0, 22)
StatusLbl.Position = UDim2.new(0, 12, 0, 36)
StatusLbl.BackgroundTransparency = 1
StatusLbl.Text = "Status: OFF"
StatusLbl.TextColor3 = Color3.fromRGB(170, 180, 205)
StatusLbl.Font = Enum.Font.Gotham
StatusLbl.TextSize = 12
StatusLbl.TextXAlignment = Enum.TextXAlignment.Left
StatusLbl.Parent = Main

local ToggleBtn = Instance.new("TextButton")
ToggleBtn.Size = UDim2.new(1, -24, 0, 38)
ToggleBtn.Position = UDim2.new(0, 12, 0, 68)
ToggleBtn.BackgroundColor3 = Color3.fromRGB(45, 52, 68)
ToggleBtn.Text = "Auto Fish: OFF"
ToggleBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
ToggleBtn.Font = Enum.Font.GothamBold
ToggleBtn.TextSize = 13
ToggleBtn.Parent = Main

local BtnCorner = Instance.new("UICorner")
BtnCorner.CornerRadius = UDim.new(0, 8)
BtnCorner.Parent = ToggleBtn

local running = false
local holding = false

local function setHold(state)
	if holding == state then return end
	holding = state
	pcall(function()
		VirtualInputManager:SendMouseButtonEvent(500, 500, 0, state, game, 1)
	end)
end

ToggleBtn.MouseButton1Click:Connect(function()
	running = not running
	if running then
		ToggleBtn.Text = "Auto Fish: ON"
		ToggleBtn.BackgroundColor3 = Color3.fromRGB(46, 184, 114)
		StatusLbl.Text = "Status: Mencari UI..."
	else
		running = false
		setHold(false)
		ToggleBtn.Text = "Auto Fish: OFF"
		ToggleBtn.BackgroundColor3 = Color3.fromRGB(45, 52, 68)
		StatusLbl.Text = "Status: OFF"
	end
end)

task.spawn(function()
	while ScreenGui.Parent do
		if running then
			local fishBtn, greenArea, blueBar, reelFrame = nil, nil, nil, nil
			for _, gui in ipairs(PlayerGui:GetChildren()) do
				if gui:IsA("ScreenGui") and gui.Enabled and gui ~= ScreenGui then
					for _, obj in ipairs(gui:GetDescendants()) do
						if obj:IsA("GuiObject") and obj.Visible then
							local n = obj.Name:lower()
							if (obj:IsA("TextButton") or obj:IsA("ImageButton")) and (n:find("fish") or (obj:IsA("TextButton") and obj.Text:lower() == "fish")) then
								fishBtn = obj
							end
							if (n:find("green") or n:find("target") or n:find("zone")) and obj.Parent and obj.Parent.AbsoluteSize.X > 100 then
								greenArea = obj
								reelFrame = obj.Parent
							end
						end
					end
					if reelFrame then
						for _, child in ipairs(reelFrame:GetDescendants()) do
							if child:IsA("GuiObject") and child.Visible and child ~= greenArea then
								local cn = child.Name:lower()
								if cn:find("blue") or cn:find("pointer") or cn:find("cursor") or cn:find("bar") then
									blueBar = child
									break
								end
							end
						end
					end
				end
			end

			if reelFrame and reelFrame.Visible and greenArea and blueBar then
				StatusLbl.Text = "Status: Reeling"
				local greenMid = greenArea.AbsolutePosition.X + (greenArea.AbsoluteSize.X * 0.5)
				local ptrX = blueBar.AbsolutePosition.X + blueBar.AbsoluteSize.X
				setHold(ptrX < greenMid)
				RunService.Heartbeat:Wait()
			else
				setHold(false)
				if fishBtn and fishBtn.Visible then
					StatusLbl.Text = "Status: Klik " .. fishBtn.Name
					pcall(function()
						if firesignal then
							firesignal(fishBtn.MouseButton1Click)
							firesignal(fishBtn.Activated)
						end
					end)
					task.wait(1.5)
				else
					StatusLbl.Text = "Status: Dekat air / tunggu"
					task.wait(0.3)
				end
			end
		else
			setHold(false)
			task.wait(0.25)
		end
	end
	setHold(false)
end)
