-- Headless checks for shared deli logic. Run from Buplix/Roblox:
-- lune run Tests/run.luau

local fs = require("@lune/fs")
local process = require("@lune/process")

local root = "src/Shared"
if not fs.isDir(root) then
	root = "Buplix/Roblox/src/Shared"
end

local function load(rel: string)
	return require("../" .. root .. "/" .. rel)
end

-- Lune resolves requires relative to the file that calls require.
-- Re-require from this test file's directory.
local ScaleSim = require("../src/Shared/Simulation/ScaleSim")
local SlicerSim = require("../src/Shared/Simulation/SlicerSim")
local SandwichSim = require("../src/Shared/Simulation/SandwichSim")
local OrderEval = require("../src/Shared/Simulation/OrderEval")
local InventorySim = require("../src/Shared/Simulation/InventorySim")
local DialogueEngine = require("../src/Shared/Dialogue/DialogueEngine")
local IngredientDatabase = require("../src/Shared/Config/IngredientDatabase")
local RecipeDatabase = require("../src/Shared/Config/RecipeDatabase")

local passed = 0
local failed = 0

local function check(name: string, condition: boolean, detail: string?)
	if condition then
		passed += 1
		print("PASS  " .. name)
	else
		failed += 1
		print("FAIL  " .. name .. if detail then " — " .. detail else "")
	end
end

-- Catalog
check("four breads", #IngredientDatabase.breads() == 4)
check("standard turkey exists", IngredientDatabase.get("buplix_oven_roasted_turkey") ~= nil)
check("premium golden turkey exists", IngredientDatabase.get("crown_golden_oven_turkey") ~= nil)
check("london broil exists", IngredientDatabase.get("crown_london_broil") ~= nil)
check("white american has plu", IngredientDatabase.get("white_american").plu == 3101)
check("recipes include turkey", RecipeDatabase.get("buplix_turkey") ~= nil)
check("premium costs more", RecipeDatabase.get("crown_turkey").wholePrice > RecipeDatabase.get("buplix_turkey").wholePrice)

-- Slicer
local meat = SlicerSim.new("Meat")
local cheese = SlicerSim.new("Cheese")
local okReject = SlicerSim.load(cheese, "white_american", "Cheese", 220)
check("cheese loads on cheese slicer", okReject)
local meatReject, meatMsg = SlicerSim.load(meat, "white_american", "Cheese", 220)
check("meat slicer rejects cheese", meatReject == false, meatMsg)
SlicerSim.load(meat, "buplix_oven_roasted_turkey", "Meat", 280)
meat.powered = true
local sliced, _, grams = SlicerSim.stroke(meat)
check("powered stroke cuts a slice", sliced and grams ~= nil and grams > 0)
local before = meat.remainingMm
SlicerSim.setThickness(meat, "Thick")
SlicerSim.stroke(meat)
check("product shortens after slice", meat.remainingMm < before)
local deplete = SlicerSim.new("Meat")
deplete.powered = true
SlicerSim.load(deplete, "buplix_oven_roasted_turkey", "Meat", 2)
deplete.thicknessName = "Regular"
local depleted = SlicerSim.stroke(deplete)
check("depleted loaf refuses another regular slice", depleted == false)
local thin = SlicerSim.new("Meat")
thin.powered = true
SlicerSim.load(thin, "buplix_oven_roasted_turkey", "Meat", 280)
SlicerSim.setThickness(thin, "Shaved")
local _, _, thinGrams = SlicerSim.stroke(thin)
local thick = SlicerSim.new("Meat")
thick.powered = true
SlicerSim.load(thick, "buplix_oven_roasted_turkey", "Meat", 280)
SlicerSim.setThickness(thick, "Thick")
local _, _, thickGrams = SlicerSim.stroke(thick)
check("thicker slice weighs more", (thickGrams or 0) > (thinGrams or 0))

-- Scale
local scale = ScaleSim.new("E12")
ScaleSim.setGross(scale, 4, true)
local printedEarly = ScaleSim.printLabel(scale, { requireTare = true })
check("print without product fails", printedEarly == false)
ScaleSim.tare(scale)
check("tare stores paper weight", scale.tareGrams == 4)
ScaleSim.setGross(scale, 4 + 85, true)
scale.pendingPlu = "1101"
local entered = ScaleSim.enterPlu(scale)
check("plu 1101 is oven roasted turkey", entered)
local printed, printMsg, label = ScaleSim.printLabel(scale, {
	requireTare = true,
	orderNumber = "A100",
	size = "Half",
})
check("label prints after tare and plu", printed, printMsg)
check("label carries order number", label ~= nil and label.orderNumber == "A100")
check("label waits for removal", scale.labelWaiting == true)
local blocked = ScaleSim.printLabel(scale, { orderNumber = "A100" })
check("second print blocked until label removed", blocked == false)
ScaleSim.takeLabel(scale)
scale.labelRoll = 0
scale.pendingPlu = "1101"
ScaleSim.enterPlu(scale)
local noRoll = ScaleSim.printLabel(scale, { orderNumber = "A101" })
check("empty label roll blocks print", noRoll == false)
ScaleSim.replaceRoll(scale)
check("roll replacement restores labels", scale.labelRoll > 0)

local missingTare = ScaleSim.new("E12")
ScaleSim.setGross(missingTare, 40, true)
missingTare.pendingPlu = "1101"
ScaleSim.enterPlu(missingTare)
local tareFail = ScaleSim.printLabel(missingTare, { requireTare = true, orderNumber = "A102" })
check("missing tare is rejected", tareFail == false)

-- Sandwich and evaluation
local sandwich = SandwichSim.new("S1", "white", "Half")
SandwichSim.open(sandwich)
SandwichSim.addLayer(sandwich, { id = "buplix_oven_roasted_turkey", kind = "Meat", zone = "Entire", amount = "Regular", grams = 85 })
SandwichSim.addLayer(sandwich, { id = "provolone", kind = "Cheese", zone = "Entire", amount = "Regular", grams = 42 })
SandwichSim.addLayer(sandwich, { id = "shredded_lettuce", kind = "topping", zone = "Entire", amount = "Regular" })
SandwichSim.addLayer(sandwich, { id = "tomato", kind = "topping", zone = "Entire", amount = "Regular" })
SandwichSim.close(sandwich)
SandwichSim.cutSandwich(sandwich, "Half")
SandwichSim.wrap(sandwich)
SandwichSim.applyLabel(sandwich, { orderNumber = "A100" })

local order = {
	orderId = "A100",
	recipeId = "buplix_turkey",
	brand = "Buplix",
	size = "Half",
	breadId = "white",
	meatIds = { "buplix_oven_roasted_turkey" },
	cheeseId = "provolone",
	toppings = { "shredded_lettuce", "tomato" },
	condiments = {},
	toasted = false,
	cut = "Half",
	doubleMeat = false,
}
local score = OrderEval.evaluate(order, sandwich)
check("matching turkey half scores high", score >= 90, tostring(score))

local wrong = SandwichSim.new("S2", "wheat", "Whole")
SandwichSim.open(wrong)
SandwichSim.close(wrong)
local low = OrderEval.evaluate(order, wrong)
check("wrong sandwich scores low", low < 50, tostring(low))

-- Inventory
local stock = InventorySim.new({ white = 4, lettuce = 2 })
check("take succeeds", InventorySim.take(stock, "white", 1))
check("stock decreases", InventorySim.get(stock, "white") == 3)
check("take fails when empty", InventorySim.take(stock, "lettuce", 5) == false)

-- Dialogue
local session = DialogueEngine.new(order, "friendly", 150)
local greet = DialogueEngine.ask(session, "greet")
check("customer does not dump full order", string.find(greet, "tomato") == nil, greet)
local sizeEarly = DialogueEngine.ask(session, "size")
check("brand question is required before size", string.find(string.lower(sizeEarly), "premium") ~= nil or string.find(string.lower(sizeEarly), "regular") ~= nil, sizeEarly)
DialogueEngine.ask(session, "brand")
local size = DialogueEngine.ask(session, "size")
check("size revealed after brand", string.find(size, "Half") ~= nil, size)
local realistic = DialogueEngine.publicNotes(session, "Realistic")
check("realistic mode hides order notes", #realistic == 0)
local standard = DialogueEngine.publicNotes(session, "Standard")
check("standard mode shows revealed brand", #standard > 0)

local unfamiliarOrder = table.clone(order)
unfamiliarOrder.brand = "Boar's Crown"
local unfamiliar = DialogueEngine.new(unfamiliarOrder, "unfamiliar", 150)
DialogueEngine.ask(unfamiliar, "greet")
local askDiff = DialogueEngine.ask(unfamiliar, "brand")
check("unfamiliar customer asks the difference", string.find(askDiff, "difference") ~= nil, askDiff)
local explanation = DialogueEngine.ask(unfamiliar, "brand_difference")
check("employee can explain brands", string.find(explanation, "premium") ~= nil, explanation)

print(string.format("\n%d passed, %d failed", passed, failed))
if failed > 0 then
	process.exit(1)
end
