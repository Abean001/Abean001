--!strict
-- First-person employee client. Interaction is look-and-use, with a small order pad.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer
player.CameraMode = Enum.CameraMode.LockFirstPerson
local camera = Workspace.CurrentCamera
local Shared = ReplicatedStorage:WaitForChild("Shared")
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local Interact = remotes:WaitForChild("Interact") :: RemoteEvent
local Ask = remotes:WaitForChild("Ask") :: RemoteEvent
local ScaleAction = remotes:WaitForChild("ScaleAction") :: RemoteEvent
local State = remotes:WaitForChild("State") :: RemoteEvent
local Notify = remotes:WaitForChild("Notify") :: RemoteEvent

local gui = Instance.new("ScreenGui")
gui.Name = "BuplixHud"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.Parent = player:WaitForChild("PlayerGui")

local function label(parent: Instance, text: string, pos: UDim2, size: UDim2, textSize: number?): TextLabel
	local item = Instance.new("TextLabel")
	item.BackgroundTransparency = 1
	item.Text = text
	item.TextColor3 = Color3.fromRGB(244, 243, 239)
	item.Font = Enum.Font.Gotham
	item.TextSize = textSize or 16
	item.TextXAlignment = Enum.TextXAlignment.Left
	item.TextYAlignment = Enum.TextYAlignment.Top
	item.TextWrapped = true
	item.Position = pos
	item.Size = size
	item.Parent = parent
	return item
end

local hint = label(gui, "Look at the time clock and press E", UDim2.new(0.5, -180, 0.86, 0), UDim2.new(0, 360, 0, 28), 16)
hint.TextXAlignment = Enum.TextXAlignment.Center
hint.BackgroundTransparency = 0.35
hint.BackgroundColor3 = Color3.fromRGB(0, 63, 43)

local notes = label(gui, "", UDim2.new(0, 16, 0, 16), UDim2.new(0, 320, 0, 220), 15)
notes.BackgroundTransparency = 0.4
notes.BackgroundColor3 = Color3.fromRGB(38, 43, 41)

local status = label(gui, "", UDim2.new(0, 16, 1, -80), UDim2.new(0, 520, 0, 64), 15)

local pad = Instance.new("Frame")
pad.Name = "OrderPad"
pad.BackgroundColor3 = Color3.fromRGB(244, 243, 239)
pad.BackgroundTransparency = 0.08
pad.Position = UDim2.new(1, -280, 0, 16)
pad.Size = UDim2.new(0, 264, 0, 420)
pad.Visible = false
pad.Parent = gui

local padTitle = label(pad, "Order questions", UDim2.new(0, 10, 0, 8), UDim2.new(1, -20, 0, 24), 16)
padTitle.TextColor3 = Color3.fromRGB(0, 63, 43)

local padList = Instance.new("ScrollingFrame")
padList.BackgroundTransparency = 1
padList.Position = UDim2.new(0, 8, 0, 36)
padList.Size = UDim2.new(1, -16, 1, -44)
padList.CanvasSize = UDim2.new(0, 0, 0, 640)
padList.ScrollBarThickness = 4
padList.Parent = pad

local scalePanel = Instance.new("Frame")
scalePanel.BackgroundColor3 = Color3.fromRGB(20, 24, 22)
scalePanel.Position = UDim2.new(0.5, -170, 0.18, 0)
scalePanel.Size = UDim2.new(0, 340, 0, 250)
scalePanel.Visible = false
scalePanel.Parent = gui

local scaleText = label(scalePanel, "", UDim2.new(0, 12, 0, 8), UDim2.new(1, -24, 0, 110), 16)

local function scaleButton(text: string, x: number, y: number, action: string, payload: string?)
	local button = Instance.new("TextButton")
	button.Text = text
	button.Font = Enum.Font.GothamMedium
	button.TextSize = 14
	button.BackgroundColor3 = Color3.fromRGB(0, 107, 67)
	button.TextColor3 = Color3.new(1, 1, 1)
	button.Position = UDim2.new(0, x, 0, y)
	button.Size = UDim2.new(0, 72, 0, 28)
	button.Parent = scalePanel
	button.MouseButton1Click:Connect(function()
		ScaleAction:FireServer(action, payload)
	end)
end

for i = 0, 9 do
	local col = i % 5
	local row = math.floor(i / 5)
	scaleButton(tostring(i), 12 + col * 64, 126 + row * 32, "digit", tostring(i))
end
scaleButton("Tare", 12, 196, "tare")
scaleButton("Enter", 88, 196, "enter")
scaleButton("Print", 164, 196, "print")
scaleButton("Clear", 240, 196, "clear")

local highlight = Instance.new("Highlight")
highlight.FillTransparency = 0.85
highlight.OutlineTransparency = 0.2
highlight.FillColor = Color3.fromRGB(18, 132, 81)
highlight.OutlineColor = Color3.fromRGB(244, 243, 239)
highlight.Enabled = false
highlight.Parent = gui

local latest: any = nil
local looking: BasePart? = nil

local function rebuildQuestions(questions: any)
	for _, child in padList:GetChildren() do
		if child:IsA("TextButton") then
			child:Destroy()
		end
	end
	if typeof(questions) ~= "table" then
		return
	end
	for index, question in questions do
		local button = Instance.new("TextButton")
		button.BackgroundColor3 = Color3.fromRGB(0, 107, 67)
		button.TextColor3 = Color3.new(1, 1, 1)
		button.Font = Enum.Font.Gotham
		button.TextSize = 13
		button.TextWrapped = true
		button.Text = question.text
		button.Size = UDim2.new(1, -8, 0, 32)
		button.Position = UDim2.new(0, 0, 0, (index - 1) * 36)
		button.Parent = padList
		button.MouseButton1Click:Connect(function()
			Ask:FireServer(question.id)
		end)
	end
end

State.OnClientEvent:Connect(function(snapshot)
	latest = snapshot
	local lines = {}
	if snapshot.clockedIn then
		table.insert(lines, "On shift")
	else
		table.insert(lines, "Clock in to start")
	end
	if snapshot.customer then
		table.insert(lines, "Customer " .. snapshot.customer.orderId)
	end
	for _, note in snapshot.notes or {} do
		table.insert(lines, note)
	end
	notes.Text = table.concat(lines, "\n")
	pad.Visible = snapshot.customer ~= nil and snapshot.clockedIn == true
	rebuildQuestions(snapshot.questions)

	local scale = snapshot.scale
	if scale then
		scaleText.Text = string.format(
			"%s\nNet %.2f lb   Tare %.2f lb\nPLU %s  %s\n%s",
			scale.message or "",
			scale.netLb or 0,
			scale.tareLb or 0,
			tostring(scale.pendingPlu or ""),
			scale.productName or "",
			if scale.unitPrice then string.format("$%.2f/lb", scale.unitPrice) else ""
		)
	end
end)

Notify.OnClientEvent:Connect(function(text)
	if typeof(text) == "string" then
		status.Text = text
	end
end)

local function rayTarget(): BasePart?
	if not camera then
		return nil
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { player.Character :: any }
	local result = Workspace:Raycast(camera.CFrame.Position, camera.CFrame.LookVector * 14, params)
	if result and result.Instance and result.Instance:IsA("BasePart") then
		return result.Instance
	end
	return nil
end

RunService.RenderStepped:Connect(function()
	looking = rayTarget()
	local interactTarget = looking
	local kindAttr = if looking then looking:GetAttribute("InteractKind") else nil
	if looking and kindAttr == nil then
		local ancestor = looking.Parent
		while ancestor and ancestor ~= Workspace do
			if ancestor:GetAttribute("InteractKind") then
				kindAttr = ancestor:GetAttribute("InteractKind")
				break
			end
			ancestor = ancestor.Parent
		end
	end
	if looking and kindAttr then
		highlight.Adornee = looking
		highlight.Enabled = true
		local kind = tostring(kindAttr)
		hint.Text = "E  " .. kind
		scalePanel.Visible = kind == "scale"
	else
		highlight.Enabled = false
		hint.Text = if latest and latest.held then "Holding an item" else "Look at a station"
		if looking == nil or looking:GetAttribute("InteractKind") ~= "scale" then
			-- keep scale visible briefly only while looking at it
			scalePanel.Visible = false
		end
	end
end)

UserInputService.InputBegan:Connect(function(input, processed)
	if processed then
		return
	end
	if input.KeyCode == Enum.KeyCode.LeftAlt then
		UserInputService.MouseBehavior = if UserInputService.MouseBehavior == Enum.MouseBehavior.LockCenter
			then Enum.MouseBehavior.Default
			else Enum.MouseBehavior.LockCenter
	elseif input.KeyCode == Enum.KeyCode.E and looking then
		local target: Instance = looking
		if looking:GetAttribute("InteractKind") == nil then
			local ancestor = looking.Parent
			while ancestor and ancestor ~= Workspace do
				if ancestor:GetAttribute("InteractKind") then
					target = ancestor
					break
				end
				ancestor = ancestor.Parent
			end
		end
		Interact:FireServer(target)
	end
end)

local hands: Instance? = nil
local function attachHands()
	if hands then
		hands:Destroy()
	end
	local templates = ReplicatedStorage:FindFirstChild("AssetTemplates")
	local template = templates and templates:FindFirstChild("char_hand_right")
	if not template then
		return
	end
	local clone = template:Clone()
	clone.Parent = camera
	for _, descendant in clone:GetDescendants() do
		if descendant:IsA("BasePart") then
			descendant.Anchored = true
			descendant.CanCollide = false
		end
	end
	if clone:IsA("BasePart") then
		clone.Anchored = true
		clone.CanCollide = false
	end
	hands = clone
end

RunService.RenderStepped:Connect(function()
	if hands and camera then
		local cf = camera.CFrame * CFrame.new(0.45, -0.4, -0.8) * CFrame.Angles(math.rad(-10), math.rad(15), 0)
		if hands:IsA("Model") then
			hands:PivotTo(cf)
		elseif hands:IsA("BasePart") then
			hands.CFrame = cf
		end
	end
end)

player.CharacterAdded:Connect(function()
	task.wait(0.2)
	attachHands()
end)
if player.Character then
	attachHands()
end

UserInputService.MouseBehavior = Enum.MouseBehavior.LockCenter
