--!strict

local function load(robloxGetter: () -> any, lunePath: string): any
	local ok, moduleScript = pcall(function()
		return script
	end)
	if ok and moduleScript ~= nil then
		return robloxGetter()
	end
	return require(lunePath)
end

local GameConfig = load(function()
	return require(script.Parent.Parent.Config.GameConfig)
end, "../Config/GameConfig")
local SandwichSim = load(function()
	return require(script.Parent.SandwichSim)
end, "./SandwichSim")

export type HiddenOrder = {
	orderId: string,
	recipeId: string,
	brand: string,
	size: string,
	breadId: string,
	meatIds: { string },
	cheeseId: string?,
	toppings: { string },
	condiments: { string },
	toasted: boolean,
	cut: string,
	doubleMeat: boolean,
}

local OrderEval = {}

local function contains(list: { string }, value: string): boolean
	for _, item in list do
		if item == value then
			return true
		end
	end
	return false
end

function OrderEval.evaluate(order: HiddenOrder, sandwich: SandwichSim.Sandwich): (number, { string })
	local notes = {}
	local score = 100

	if sandwich.breadId ~= order.breadId then
		score -= 20
		table.insert(notes, "Wrong bread")
	end
	if sandwich.size ~= order.size then
		score -= 15
		table.insert(notes, "Wrong size")
	end
	for _, meatId in order.meatIds do
		if not SandwichSim.hasIngredient(sandwich, meatId) then
			score -= 18
			table.insert(notes, "Missing " .. meatId)
		end
	end
	if order.cheeseId then
		if not SandwichSim.hasIngredient(sandwich, order.cheeseId) then
			score -= 12
			table.insert(notes, "Missing cheese")
		end
	end
	for _, topping in order.toppings do
		if not SandwichSim.hasIngredient(sandwich, topping) then
			score -= 6
			table.insert(notes, "Missing " .. topping)
		end
	end
	for _, condiment in order.condiments do
		if not SandwichSim.hasIngredient(sandwich, condiment) then
			score -= 5
			table.insert(notes, "Missing " .. condiment)
		end
	end

	local targetMeat = if order.size == "Half" then GameConfig.HalfMeatTargetOz else GameConfig.WholeMeatTargetOz
	if order.doubleMeat then
		targetMeat *= 2
	end
	if #order.meatIds > 0 then
		local oz = SandwichSim.gramsOf(sandwich, "Meat") / 28.3495
		local delta = math.abs(oz - targetMeat) / targetMeat
		if delta > GameConfig.PortionTolerance then
			score -= 10
			table.insert(notes, "Meat portion is off")
		end
	end

	if order.toasted and sandwich.toasted == "None" then
		score -= 8
		table.insert(notes, "Not toasted")
	end
	if sandwich.toasted == "Burnt" then
		score -= 16
		table.insert(notes, "Over-toasted")
	end
	if order.cut ~= sandwich.cut then
		score -= 4
		table.insert(notes, "Wrong cut")
	end
	if not sandwich.wrapped then
		score -= 10
		table.insert(notes, "Not wrapped")
	end
	if sandwich.label == nil then
		score -= 8
		table.insert(notes, "Missing label")
	elseif sandwich.label.orderNumber ~= order.orderId then
		score -= 8
		table.insert(notes, "Wrong label")
	end

	-- Extra ingredients that were not requested
	for _, layer in sandwich.layers do
		local requested = contains(order.meatIds, layer.id)
			or layer.id == order.cheeseId
			or contains(order.toppings, layer.id)
			or contains(order.condiments, layer.id)
		if not requested and layer.kind ~= "bread" then
			score -= 4
			table.insert(notes, "Unexpected " .. layer.id)
		end
	end

	score = math.clamp(score, 0, 100)
	if #notes == 0 then
		table.insert(notes, "Order matches")
	end
	return score, notes
end

return OrderEval
