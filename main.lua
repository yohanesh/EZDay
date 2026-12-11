-- Sol's RNG Auto Fishing (Standalone Test + Debug)
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local VirtualInputManager = game:GetService("VirtualInputManager")

local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")

if getgenv().StopAutoFish then
	pcall(getgenv().StopAutoFish)
end

getgenv().AutoFish = true
local isHolding = false
local lastStatus = ""

local function logStatus(msg)
	if lastStatus ~= msg then
		lastStatus = msg
		print("[AutoFish] " .. msg)
	end
end

local function setHold(state)
	if isHolding == state then return end
	isHolding = state
	pcall(function()
		VirtualInputManager:SendMouseButtonEvent(500, 500, 0, state, game, 1)
	end)
end

local function triggerButton(btn)
	if not btn then return end
	if firesignal then
		local fired = pcall(function()
			if btn:IsA("TextButton") or btn:IsA("ImageButton") then
				firesignal(btn.MouseButton1Click)
				firesignal(btn.Activated)
			end
		end)
		if fired then return end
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

local function scanUI()
	local fishBtn = nil
	local greenArea = nil
	local blueBar = nil
	local reelContainer = nil

	for _, gui in ipairs(PlayerGui:GetChildren()) do
		if gui:IsA("ScreenGui") and gui.Enabled then
			for _, obj in ipairs(gui:GetDescendants()) do
				if obj:IsA("GuiObject") and obj.Visible then
					local n = obj.Name:lower()

					-- Cari tombol Fish
					if obj:IsA("TextButton") or obj:IsA("ImageButton") then
						local txt = obj:IsA("TextButton") and obj.Text:lower() or ""
						if n:find("fish") or txt == "fish" or txt:find("cast") then
							fishBtn = obj
						end
					end

					-- Cari zona target / hijau
					if n:find("green") or n:find("target") or n:find("zone") or n:find("safe") then
						if obj.Parent and obj.Parent.AbsoluteSize.X > 100 then
							greenArea = obj
							reelContainer = obj.Parent
						end
					end
				end
			end

			-- Cari bar / pointer di dalam container reeling yang sama
			if reelContainer then
				for _, child in ipairs(reelContainer:GetDescendants()) do
					if child:IsA("GuiObject") and child.Visible and child ~= greenArea then
						local cn = child.Name:lower()
						if cn:find("blue") or cn:find("pointer") or cn:find("cursor") or cn:find("indicator") or cn:find("bar") then
							blueBar = child
							break
						end
					end
				end
			end
		end
	end

	return fishBtn, reelContainer, greenArea, blueBar
end

local loopThread = task.spawn(function()
	logStatus("Mulai. Berdiri di dekat air...")
	while getgenv().AutoFish do
		local fishBtn, reelContainer, greenArea, blueBar = scanUI()

		if reelContainer and reelContainer.Visible and greenArea and blueBar then
			logStatus("Reeling aktif")
			local greenCenter = greenArea.AbsolutePosition.X + (greenArea.AbsoluteSize.X * 0.5)
			local pointerX = blueBar.AbsolutePosition.X + blueBar.AbsoluteSize.X

			if pointerX < greenCenter then
				setHold(true)
			else
				setHold(false)
			end
			RunService.Heartbeat:Wait()
		else
			setHold(false)
			if fishBtn and fishBtn.Visible then
				logStatus("Klik tombol Fish: " .. fishBtn.Name)
				triggerButton(fishBtn)
				task.wait(1.5)
			else
				logStatus("Menunggu UI / fase mancing...")
				task.wait(0.3)
			end
		end
	end

	setHold(false)
	logStatus("Dihentikan.")
end)

getgenv().StopAutoFish = function()
	getgenv().AutoFish = false
	setHold(false)
	pcall(task.cancel, loopThread)
end
