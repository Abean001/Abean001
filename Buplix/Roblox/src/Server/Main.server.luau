--!strict
-- Server-authoritative deli shift. Clients request actions; the server owns items, orders, and equipment.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared.Config.GameConfig)
local IngredientDatabase = require(Shared.Config.IngredientDatabase)
local RecipeDatabase = require(Shared.Config.RecipeDatabase)
local DialogueEngine = require(Shared.Dialogue.DialogueEngine)
local ScaleSim = require(Shared.Simulation.ScaleSim)
local SlicerSim = require(Shared.Simulation.SlicerSim)
local SandwichSim = require(Shared.Simulation.SandwichSim)
local OrderEval = require(Shared.Simulation.OrderEval)
local InventorySim = require(Shared.Simulation.InventorySim)

local remotes = Instance.new("Folder")
remotes.Name = "Remotes"
remotes.Parent = ReplicatedStorage

local function remote(name: string, className: string)
	local item = Instance.new(className)
	item.Name = name
	item.Parent = remotes
	return item
end

local Interact = remote("Interact", "RemoteEvent") :: RemoteEvent
local Ask = remote("Ask", "RemoteEvent") :: RemoteEvent
local ScaleAction = remote("ScaleAction", "RemoteEvent") :: RemoteEvent
local State = remote("State", "RemoteEvent") :: RemoteEvent
local Notify = remote("Notify", "RemoteEvent") :: RemoteEvent

local world = workspace:WaitForChild("BuplixDeli", 10)
assert(world, "Workspace.BuplixDeli is missing. Import the Blender FBX files and run Studio/PrepareDeli.luau before Play.")
local templates = ReplicatedStorage:WaitForChild("AssetTemplates", 10)
assert(templates, "ReplicatedStorage.AssetTemplates is missing. Run Studio/PrepareDeli.luau after importing the meshes.")

local items: { [string]: any } = {}
local players: { [number]: any } = {}
local nextItem = 1
local nextOrder = 100
local customer: any = nil
local stock = InventorySim.new({
	white = 12,
	soft_sub_roll = 8,
	wheat = 8,
	five_grain = 8,
	buplix_oven_roasted_turkey = 4,
	crown_golden_oven_turkey = 3,
	white_american = 4,
	provolone = 4,
	shredded_lettuce = 30,
	tomato = 24,
	white_onion = 20,
	mushroom = 16,
	bacon = 16,
	deli_paper = 80,
	wrapper = 40,
})

local meatSlicer = SlicerSim.new("Meat")
local cheeseSlicer = SlicerSim.new("Cheese")
local scale = ScaleSim.new("E01")
local scaleContents = { paper = false, grams = 0 }

local function newId(prefix: string): string
	nextItem += 1
	return prefix .. tostring(nextItem)
end

local function pivotOf(inst: Instance): CFrame
	if inst:IsA("Model") then
		return inst:GetPivot()
	elseif inst:IsA("BasePart") then
		return inst.CFrame
	end
	return CFrame.new()
end

local function setPivot(inst: Instance, cf: CFrame)
	if inst:IsA("Model") then
		inst:PivotTo(cf)
	elseif inst:IsA("BasePart") then
		inst.CFrame = cf
	end
end

local function cloneAsset(assetId: string): Instance
	local template = templates:FindFirstChild(assetId)
	assert(template, "Missing persistent mesh template " .. assetId)
	local clone = template:Clone()
	clone.Name = assetId
	for _, descendant in clone:GetDescendants() do
		if descendant:IsA("BasePart") then
			descendant.Anchored = true
		end
	end
	if clone:IsA("BasePart") then
		clone.Anchored = true
	end
	return clone
end

local function bindWorld()
	local base = workspace:FindFirstChild("Baseplate")
	if base then
		base:Destroy()
	end
	local required = {
		"OrderCounter",
		"MeatSlicer",
		"CheeseSlicer",
		"DeliScale",
		"BreadRack",
		"TurkeyCase",
		"CheeseCase",
		"Board",
		"WrapStation",
		"PaperStack",
		"TimeClock",
		"Handoff",
		"BreadWhite",
		"ProvoloneCase",
	}
	for _, name in required do
		assert(world:FindFirstChild(name, true), "Edit-mode deli is missing " .. name)
	end
end

local function snapshotFor(player: Player)
	local session = players[player.UserId]
	local notes = {}
	local transcript = {}
	if customer and customer.session then
		notes = DialogueEngine.publicNotes(customer.session, session and session.difficulty or "Standard")
		transcript = customer.session.transcript
	end
	return {
		clockedIn = session and session.clockedIn or false,
		held = session and session.held or nil,
		notes = notes,
		transcript = transcript,
		scale = ScaleSim.snapshot(scale),
		meatSlicer = {
			powered = meatSlicer.powered,
			thickness = meatSlicer.thicknessName,
			remaining = meatSlicer.remainingMm,
			loaded = meatSlicer.loadedProductId,
		},
		cheeseSlicer = {
			powered = cheeseSlicer.powered,
			thickness = cheeseSlicer.thicknessName,
			remaining = cheeseSlicer.remainingMm,
			loaded = cheeseSlicer.loadedProductId,
		},
		customer = if customer then { name = customer.name, orderId = customer.order.orderId } else nil,
		stock = InventorySim.snapshot(stock),
		questions = DialogueEngine.Questions,
	}
end

local function push(player: Player)
	State:FireClient(player, snapshotFor(player))
end

local function pushAll()
	for _, player in Players:GetPlayers() do
		push(player)
	end
end

local function tell(player: Player, text: string)
	Notify:FireClient(player, text)
end

local function spawnVisual(item: any)
	local visual = cloneAsset(item.asset)
	visual.Name = item.id
	setPivot(visual, item.cf)
	visual:SetAttribute("ItemId", item.id)
	visual:SetAttribute("InteractKind", "item")
	for _, descendant in visual:GetDescendants() do
		if descendant:IsA("BasePart") then
			descendant:SetAttribute("ItemId", item.id)
			descendant:SetAttribute("InteractKind", "item")
		end
	end
	visual.Parent = world
	item.part = visual
end

local function createItem(kind: string, asset: string, cf: CFrame, extra: any?): any
	local item = {
		id = newId("I"),
		kind = kind,
		asset = asset,
		cf = cf,
		extra = extra or {},
	}
	items[item.id] = item
	spawnVisual(item)
	return item
end

local function destroyItem(item: any)
	if item.part then
		item.part:Destroy()
	end
	items[item.id] = nil
end

local function hold(player: Player, item: any)
	local session = players[player.UserId]
	if session.held then
		tell(player, "Your hands are full.")
		return false
	end
	session.held = item.id
	if item.part then
		item.part.Parent = nil
	end
	return true
end

local function dropHeld(player: Player, cf: CFrame)
	local session = players[player.UserId]
	if not session.held then
		return nil
	end
	local item = items[session.held]
	session.held = nil
	if item then
		item.cf = cf
		if item.part then
			setPivot(item.part, cf)
			item.part.Parent = world
		end
	end
	return item
end

local function heldItem(player: Player)
	local session = players[player.UserId]
	if session and session.held then
		return items[session.held]
	end
	return nil
end

local function near(player: Player, part: BasePart): boolean
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") then
		return false
	end
	return (root.Position - part.Position).Magnitude <= GameConfig.InteractDistance + 4
end

local function makeHiddenOrder()
	nextOrder += 1
	-- First playable loop stocks the standard turkey the slicer currently serves.
	-- Premium orders stay in the recipe database for the next catalog pass.
	local recipe = RecipeDatabase.get("buplix_turkey")
	assert(recipe)
	return {
		orderId = "A" .. tostring(nextOrder),
		recipeId = recipe.id,
		brand = recipe.brand,
		size = if nextOrder % 3 == 0 then "Half" else "Whole",
		breadId = recipe.bread,
		meatIds = recipe.meats,
		cheeseId = recipe.cheese,
		toppings = recipe.toppings,
		condiments = {},
		toasted = false,
		cut = "Half",
		doubleMeat = false,
		price = RecipeDatabase.price(recipe, if nextOrder % 3 == 0 then "Half" else "Whole"),
	}
end

local function spawnCustomer()
	if customer then
		return
	end
	local order = makeHiddenOrder()
	local asset = if nextOrder % 2 == 0 then "char_customer_a" else "char_customer_b"
	local model = Instance.new("Model")
	model.Name = "Customer"
	model.Parent = world
	local root = Instance.new("Part")
	root.Name = "HumanoidRootPart"
	root.Size = Vector3.new(2, 2, 1)
	root.Transparency = 1
	root.Anchored = true
	root.CanCollide = false
	root.CFrame = CFrame.new(0, 3, 10)
	root.Parent = model
	local visual = cloneAsset(asset)
	setPivot(visual, CFrame.new(0, 0, 10))
	visual.Parent = model
	visual:SetAttribute("InteractKind", "customer")
	for _, descendant in visual:GetDescendants() do
		if descendant:IsA("BasePart") then
			descendant.CanCollide = false
			descendant:SetAttribute("InteractKind", "customer")
		end
	end
	model.PrimaryPart = root
	customer = {
		name = if asset == "char_customer_a" then "Regular" else "Guest",
		order = order,
		session = DialogueEngine.new(order, if nextOrder % 2 == 0 then "unfamiliar" else "friendly", GameConfig.PatienceSeconds.Standard),
		model = model,
		visual = visual,
	}
	pushAll()
end

local function hideDefaultCharacter(character: Model)
	for _, descendant in character:GetDescendants() do
		if descendant:IsA("BasePart") and descendant.Name ~= "HumanoidRootPart" then
			descendant.Transparency = 1
			descendant.CanCollide = false
		elseif descendant:IsA("Decal") then
			descendant.Transparency = 1
		end
	end
end

local function onInteract(player: Player, target: Instance?)
	local session = players[player.UserId]
	if not session or typeof(target) ~= "Instance" then
		return
	end
	local hit: BasePart? = nil
	if target:IsA("BasePart") then
		hit = target
	elseif target:IsA("Model") then
		hit = target.PrimaryPart or target:FindFirstChildWhichIsA("BasePart", true)
	end
	if not hit or not hit:IsDescendantOf(world) or not near(player, hit) then
		return
	end
	local kind = target:GetAttribute("InteractKind") or hit:GetAttribute("InteractKind")
	local targetCf = pivotOf(target)
	local held = heldItem(player)

	if kind == "clock" then
		session.clockedIn = not session.clockedIn
		tell(player, if session.clockedIn then "Clocked in. A customer will come to the counter." else "Clocked out.")
		if session.clockedIn then
			task.delay(2, spawnCustomer)
		end
		push(player)
		return
	end
	if not session.clockedIn then
		tell(player, "Clock in at the time clock first.")
		return
	end

	if kind == "customer" and customer then
		tell(player, "Ask the customer a question from the order pad.")
		return
	end

	if (kind == "bread" or (typeof(kind) == "string" and string.sub(kind, 1, 6) == "bread_")) and not held then
		local breadId = if kind == "bread" then "white" else string.sub(kind, 7)
		if not InventorySim.take(stock, breadId, 1) then
			tell(player, "That bread is out.")
			return
		end
		local item = createItem("bread", "bread_" .. breadId, targetCf, { breadId = breadId, size = "Whole" })
		hold(player, item)
		tell(player, "You picked up " .. breadId .. ".")
	elseif kind == "meatCase" and not held then
		if not InventorySim.take(stock, "buplix_oven_roasted_turkey", 0) then
			-- presence check only; loaf is taken when loaded
		end
		if InventorySim.get(stock, "buplix_oven_roasted_turkey") <= 0 then
			tell(player, "Oven-roasted turkey is out.")
			return
		end
		local item = createItem("loaf", "meat_buplix_turkey_loaf", targetCf, {
			productId = "buplix_oven_roasted_turkey",
			sliceKind = "Meat",
			remainingMm = GameConfig.LoafLengthMm.Meat,
		})
		hold(player, item)
	elseif (kind == "cheeseCase" or kind == "cheeseCaseProvolone") and not held then
		local cheeseId = if kind == "cheeseCaseProvolone" then "provolone" else "white_american"
		local loafAsset = if cheeseId == "provolone" then "cheese_provolone_loaf" else "cheese_white_american_loaf"
		if InventorySim.get(stock, cheeseId) <= 0 then
			tell(player, "That cheese is out.")
			return
		end
		local item = createItem("loaf", loafAsset, targetCf, {
			productId = cheeseId,
			sliceKind = "Cheese",
			remainingMm = GameConfig.LoafLengthMm.Cheese,
		})
		hold(player, item)
	elseif (kind == "meatSlicer" or kind == "cheeseSlicer") then
		local slicer = if kind == "meatSlicer" then meatSlicer else cheeseSlicer
		if held and held.kind == "loaf" and slicer.loadedProductId == nil then
			local ok, msg = SlicerSim.load(slicer, held.extra.productId, held.extra.sliceKind, held.extra.remainingMm)
			if not ok then
				tell(player, msg)
				return
			end
			InventorySim.take(stock, held.extra.productId, 1)
			session.held = nil
			destroyItem(held)
			slicer.powered = true
			tell(player, "Product loaded. Press the slicer again to run the carriage.")
		elseif slicer.loadedProductId then
			local ok, msg, grams = SlicerSim.stroke(slicer)
			if not ok then
				tell(player, msg)
				return
			end
			local sliceAsset = "meat_buplix_turkey_slice"
			if slicer.loadedProductId == "crown_golden_oven_turkey" then
				sliceAsset = "meat_crown_turkey_slice"
			elseif slicer.loadedProductId == "provolone" then
				sliceAsset = "cheese_provolone_slice"
			elseif slicer.kind == "Cheese" then
				sliceAsset = "cheese_white_american_slice"
			end
			createItem("slice", sliceAsset, targetCf * CFrame.new(1.2, 0.2, 0), {
				productId = slicer.loadedProductId,
				sliceKind = slicer.kind,
				grams = grams,
			})
			tell(player, string.format("Slice cut, %.1f g. %s", grams or 0, slicer.thicknessName))
		else
			tell(player, "Load a product onto this slicer.")
		end
	elseif kind == "paper" and not held then
		if not InventorySim.take(stock, "deli_paper", 1) then
			tell(player, "Deli paper is out.")
			return
		end
		hold(player, createItem("paper", "pack_deli_paper", targetCf, { grams = GameConfig.PaperGrams }))
	elseif kind == "scale" then
		if held and held.kind == "paper" then
			scaleContents.paper = true
			scaleContents.grams = GameConfig.PaperGrams
			ScaleSim.setGross(scale, scaleContents.grams, true)
			session.held = nil
			destroyItem(held)
			tell(player, "Paper is on the scale. Tare it before adding product.")
		elseif held and held.kind == "slice" then
			if not scaleContents.paper then
				tell(player, "Put deli paper on the scale first.")
				return
			end
			scaleContents.grams += held.extra.grams or 0
			ScaleSim.setGross(scale, scaleContents.grams, true)
			session.held = nil
			destroyItem(held)
			tell(player, "Slice added. Watch the weight.")
		else
			tell(player, "Use the scale screen to tare, enter a PLU, and print.")
		end
	elseif kind == "item" then
		local itemId = target:GetAttribute("ItemId")
		local item = if typeof(itemId) == "string" then items[itemId] else nil
		if item and not held then
			hold(player, item)
		end
	elseif kind == "board" then
		if held and held.kind == "bread" then
			local sandwich = SandwichSim.new(newId("S"), held.extra.breadId, "Whole")
			SandwichSim.open(sandwich)
			held.kind = "sandwich"
			held.extra.sandwich = sandwich
			held.asset = held.asset
			dropHeld(player, targetCf * CFrame.new(0, 0.2, 0))
			tell(player, "Bread is open on the board.")
		elseif held and (held.kind == "slice" or held.kind == "topping") then
			local boardItem = nil
			for _, item in items do
				if item.kind == "sandwich" and item.part and (pivotOf(item.part).Position - target.Position).Magnitude < 4 then
					boardItem = item
				end
			end
			if not boardItem then
				tell(player, "Put bread on the board first.")
				return
			end
			local layerKind = if held.kind == "slice" then held.extra.sliceKind else "topping"
			local layerId = held.extra.productId or held.extra.toppingId
			SandwichSim.addLayer(boardItem.extra.sandwich, {
				id = layerId,
				kind = layerKind,
				zone = "Entire",
				amount = "Regular",
				grams = held.extra.grams,
			})
			session.held = nil
			destroyItem(held)
			tell(player, "Added to the sandwich.")
		elseif not held then
			for _, item in items do
				if item.kind == "sandwich" and item.part and (pivotOf(item.part).Position - target.Position).Magnitude < 4 then
					SandwichSim.close(item.extra.sandwich)
					SandwichSim.cutSandwich(item.extra.sandwich, "Half")
					hold(player, item)
					tell(player, "Sandwich closed and cut.")
					break
				end
			end
		end
	elseif typeof(kind) == "string" and string.sub(kind, 1, 8) == "topping_" and not held then
		local toppingId = string.sub(kind, 9)
		if not InventorySim.take(stock, toppingId, 1) then
			tell(player, "That pan is empty.")
			return
		end
		local asset = if toppingId == "tomato" then "veg_tomato_0" elseif toppingId == "white_onion" then "veg_onion_0" else "veg_lettuce_0"
		hold(player, createItem("topping", asset, targetCf, { toppingId = toppingId }))
	elseif kind == "wrap" then
		if held and held.kind == "sandwich" then
			if not held.extra.sandwich.closed then
				SandwichSim.close(held.extra.sandwich)
			end
			if not InventorySim.take(stock, "wrapper", 1) then
				tell(player, "Wrappers are out.")
				return
			end
			SandwichSim.wrap(held.extra.sandwich)
			held.asset = "pack_wrapper"
			if held.part then
				held.part:Destroy()
				held.part = nil
			end
			spawnVisual(held)
			if held.part then
				held.part.Parent = nil
			end
			tell(player, "Sandwich wrapped. Apply the printed label.")
		elseif held and held.kind == "label" then
			tell(player, "Hold the wrapped sandwich, then use the label on it.")
		end
	elseif kind == "handoff" then
		if held and held.kind == "sandwich" and customer then
			if held.extra.sandwich.label == nil then
				tell(player, "The sandwich needs its label.")
				return
			end
			local score, notes = OrderEval.evaluate(customer.order, held.extra.sandwich)
			tell(player, string.format("Customer score %d. %s", score, table.concat(notes, "; ")))
			session.held = nil
			destroyItem(held)
			if customer.model then
				customer.model:Destroy()
			end
			customer = nil
			task.delay(6, function()
				if session.clockedIn then
					spawnCustomer()
				end
			end)
		end
	elseif held and held.kind == "label" and kind == "item" then
		local itemId = target:GetAttribute("ItemId")
		local item = if typeof(itemId) == "string" then items[itemId] else nil
		if item and item.kind == "sandwich" then
			if SandwichSim.applyLabel(item.extra.sandwich, held.extra.label) then
				session.held = nil
				destroyItem(held)
				tell(player, "Label applied.")
			end
		end
	end

	pushAll()
end

local function onAsk(player: Player, questionId: any)
	local session = players[player.UserId]
	if not session or not session.clockedIn or typeof(questionId) ~= "string" or not customer then
		return
	end
	local reply = DialogueEngine.ask(customer.session, questionId)
	tell(player, customer.name .. ": " .. reply)
	pushAll()
end

local function onScale(player: Player, action: any, payload: any)
	local session = players[player.UserId]
	if not session or not session.clockedIn or typeof(action) ~= "string" then
		return
	end
	if action == "tare" then
		local ok, msg = ScaleSim.tare(scale)
		tell(player, if ok then "Tare set." else msg)
	elseif action == "digit" and typeof(payload) == "string" then
		ScaleSim.typeDigit(scale, payload)
	elseif action == "enter" then
		local ok, msg = ScaleSim.enterPlu(scale)
		tell(player, msg)
	elseif action == "clear" then
		ScaleSim.clear(scale)
	elseif action == "print" then
		local orderNumber = if customer then customer.order.orderId else "WALK"
		local size = if customer then customer.order.size else "Whole"
		local ok, msg, label = ScaleSim.printLabel(scale, {
			requireTare = true,
			orderNumber = orderNumber,
			size = size,
			preparedAt = os.date("%H:%M"),
		})
		tell(player, msg)
		if ok and label then
			local item = createItem("label", "pack_label", CFrame.new(6.8, 3.8, -1.2), { label = label })
			hold(player, item)
			ScaleSim.takeLabel(scale)
		end
	elseif action == "replace" then
		ScaleSim.replaceRoll(scale)
	end
	pushAll()
end

Players.PlayerAdded:Connect(function(player)
	players[player.UserId] = {
		clockedIn = false,
		held = nil,
		difficulty = "Standard",
	}
	player.CharacterAdded:Connect(function(character)
		hideDefaultCharacter(character)
		task.defer(function()
			push(player)
		end)
	end)
end)

Players.PlayerRemoving:Connect(function(player)
	local session = players[player.UserId]
	if session and session.held and items[session.held] then
		local item = items[session.held]
		if item.part then
			item.part.Parent = world
		end
	end
	players[player.UserId] = nil
end)

Interact.OnServerEvent:Connect(onInteract)
Ask.OnServerEvent:Connect(onAsk)
ScaleAction.OnServerEvent:Connect(onScale)

bindWorld()
print("Buplix deli server ready")

-- Keep a light heartbeat so late clients receive state.
task.spawn(function()
	while true do
		task.wait(4)
		pushAll()
	end
end)

local _ = RunService
