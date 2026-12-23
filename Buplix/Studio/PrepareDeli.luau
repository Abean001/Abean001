-- Run this in Roblox Studio's command bar AFTER the FBX files in Exports/Fbx
-- have been imported into the open place. It organizes the imported meshes.
-- It does not generate meshes and it does not publish the experience.

local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local METERS_TO_STUDS = 3.57

local stations = {
	{ asset = "equip_counter", name = "OrderCounter", folder = "Equipment", kind = "counter", cf = CFrame.new(0, 0.2, 0) },
	{ asset = "equip_meat_slicer", name = "MeatSlicer", folder = "Equipment", kind = "meatSlicer", cf = CFrame.new(-10, 3.4, -2) },
	{ asset = "equip_cheese_slicer", name = "CheeseSlicer", folder = "Equipment", kind = "cheeseSlicer", cf = CFrame.new(-6.5, 3.4, -2) },
	{ asset = "equip_scale", name = "DeliScale", folder = "Equipment", kind = "scale", cf = CFrame.new(6, 3.5, -1.5) },
	{ asset = "prop_pan", name = "BreadRack", folder = "Stations", kind = "bread", cf = CFrame.new(-3, 3.6, -3.2) },
	{ asset = "prop_pan", name = "TurkeyCase", folder = "Stations", kind = "meatCase", cf = CFrame.new(-12, 3.6, 2) },
	{ asset = "prop_pan", name = "CheeseCase", folder = "Stations", kind = "cheeseCase", cf = CFrame.new(-12, 3.6, 5) },
	{ asset = "prop_pan", name = "LettucePan", folder = "Stations", kind = "topping_shredded_lettuce", cf = CFrame.new(-2, 3.6, -1) },
	{ asset = "prop_pan", name = "TomatoPan", folder = "Stations", kind = "topping_tomato", cf = CFrame.new(0, 3.6, -1) },
	{ asset = "prop_pan", name = "OnionPan", folder = "Stations", kind = "topping_white_onion", cf = CFrame.new(2, 3.6, -1) },
	{ asset = "prop_pan", name = "Board", folder = "Stations", kind = "board", cf = CFrame.new(0, 3.55, 1.2) },
	{ asset = "pack_wrapper", name = "WrapStation", folder = "Stations", kind = "wrap", cf = CFrame.new(4, 3.55, 1.4) },
	{ asset = "pack_deli_paper", name = "PaperStack", folder = "Stations", kind = "paper", cf = CFrame.new(5, 3.6, 0.2) },
	{ asset = "prop_pan", name = "TimeClock", folder = "Stations", kind = "clock", cf = CFrame.new(-16, 3.2, -10) },
	{ asset = "prop_pan", name = "Handoff", folder = "Stations", kind = "handoff", cf = CFrame.new(0, 3.55, 3.2) },
}

local environment = {
	{ asset = "env_floor", name = "Floor", cf = CFrame.new(0, 0, 0) },
	{ asset = "env_wall", name = "WallBack", cf = CFrame.new(0, 0, -28) },
	{ asset = "env_wall", name = "WallFront", cf = CFrame.new(0, 0, 28) * CFrame.Angles(0, math.pi, 0) },
}

local function findImported(assetName: string): Instance?
	for _, child in Workspace:GetChildren() do
		if child.Name == assetName or string.find(child.Name, assetName, 1, true) then
			return child
		end
	end
	return nil
end

local function ensureFolder(parent: Instance, name: string): Folder
	local folder = parent:FindFirstChild(name)
	if folder and folder:IsA("Folder") then
		return folder
	end
	local created = Instance.new("Folder")
	created.Name = name
	created.Parent = parent
	return created
end

local function prepareInstance(inst: Instance)
	for _, descendant in inst:GetDescendants() do
		if descendant:IsA("BasePart") then
			descendant.Anchored = true
			descendant.CanCollide = true
			if descendant:IsA("MeshPart") then
				descendant.CollisionFidelity = Enum.CollisionFidelity.Box
			end
		end
	end
	if inst:IsA("BasePart") then
		inst.Anchored = true
		inst.CanCollide = true
	end
	if inst:IsA("Model") then
		local part = inst:FindFirstChildWhichIsA("BasePart", true)
		if part then
			inst.PrimaryPart = part
		end
	end
end

local importScale = 1

local function measureImportScale()
	local floor = findImported("env_floor")
	if not floor then
		return
	end
	local size = if floor:IsA("Model") then floor:GetExtentsSize() else (floor :: BasePart).Size
	-- A meter-authored floor imported as studs is only about 18 studs wide.
	if size.X < 30 then
		importScale = METERS_TO_STUDS
	end
end

local function scaleIfNeeded(inst: Instance)
	if importScale == 1 then
		return
	end
	if inst:IsA("Model") then
		inst:ScaleTo(importScale)
	elseif inst:IsA("BasePart") then
		inst.Size *= importScale
	end
end

local deli = Workspace:FindFirstChild("BuplixDeli")
if deli then
	deli:Destroy()
end
deli = Instance.new("Folder")
deli.Name = "BuplixDeli"
deli.Parent = Workspace

local envFolder = ensureFolder(deli, "Environment")
local equipmentFolder = ensureFolder(deli, "Equipment")
local stationFolder = ensureFolder(deli, "Stations")

local templates = ReplicatedStorage:FindFirstChild("AssetTemplates")
if templates then
	templates:Destroy()
end
templates = Instance.new("Folder")
templates.Name = "AssetTemplates"
templates.Parent = ReplicatedStorage

local used: { [Instance]: boolean } = {}
measureImportScale()

local function take(assetName: string): Instance
	for _, child in Workspace:GetChildren() do
		if not used[child] and (child.Name == assetName or string.sub(child.Name, 1, #assetName) == assetName) then
			used[child] = true
			return child
		end
	end
	-- One imported copy is enough. Extra stations clone that persistent mesh.
	for _, child in Workspace:GetChildren() do
		if child.Name == assetName or string.sub(child.Name, 1, #assetName) == assetName then
			local clone = child:Clone()
			clone.Parent = Workspace
			used[clone] = true
			return clone
		end
	end
	error("Import " .. assetName .. ".fbx before running this script")
end

local placements = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("PlacementManifest"))

for _, spec in placements do
	local inst = take(spec.asset)
	prepareInstance(inst)
	scaleIfNeeded(inst)
	inst.Name = spec.name
	if spec.kind then
		inst:SetAttribute("InteractKind", spec.kind)
		for _, descendant in inst:GetDescendants() do
			if descendant:IsA("BasePart") then
				descendant:SetAttribute("InteractKind", spec.kind)
			end
		end
	end
	local folder = if spec.folder == "Environment"
		then envFolder
		elseif spec.folder == "Equipment" then equipmentFolder
		else stationFolder
	inst.Parent = folder
	local cf = CFrame.new(spec.position[1], spec.position[2], spec.position[3])
		* CFrame.Angles(0, math.rad(spec.yawDegrees), 0)
	if inst:IsA("Model") then
		inst:PivotTo(cf)
	elseif inst:IsA("BasePart") then
		inst.CFrame = cf
	end
end

-- Remaining imported meshes become clone templates for food, hands, and customers.
for _, child in Workspace:GetChildren() do
	if child ~= deli and (child:IsA("Model") or child:IsA("MeshPart")) then
		prepareInstance(child)
		scaleIfNeeded(child)
		local template = child:Clone()
		template.Name = child.Name
		template.Parent = templates
		child:Destroy()
	end
end

local spawn = deli:FindFirstChild("EmployeeSpawn")
if not spawn then
	spawn = Instance.new("SpawnLocation")
	spawn.Name = "EmployeeSpawn"
	spawn.Anchored = true
	spawn.CanCollide = false
	spawn.Transparency = 1
	spawn.Size = Vector3.new(4, 1, 4)
	spawn.CFrame = CFrame.new(-16, 1, -14)
	spawn.Duration = 0
	spawn.Parent = deli
end

print("Buplix deli is now in Workspace.BuplixDeli. Save the place locally. Do not publish unless you choose to.")
