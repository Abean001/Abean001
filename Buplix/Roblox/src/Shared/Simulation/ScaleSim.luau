--!strict
-- Original Buplix scale logic inspired by a commercial price-computing scale.
-- This is game logic, not Bizerba software.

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
local IngredientDatabase = load(function()
	return require(script.Parent.Parent.Config.IngredientDatabase)
end, "../Config/IngredientDatabase")

export type ScaleState = {
	grossGrams: number,
	tareGrams: number,
	stable: boolean,
	selectedPlu: number?,
	pendingPlu: string,
	labelRoll: number,
	printerOpen: boolean,
	labelWaiting: boolean,
	lastLabel: any?,
	message: string,
	employeeId: string,
}

local ScaleSim = {}

local GRAMS_PER_LB = 453.59237

function ScaleSim.new(employeeId: string): ScaleState
	return {
		grossGrams = 0,
		tareGrams = 0,
		stable = true,
		selectedPlu = nil,
		pendingPlu = "",
		labelRoll = GameConfig.LabelRollCount,
		printerOpen = false,
		labelWaiting = false,
		lastLabel = nil,
		message = "READY",
		employeeId = employeeId,
	}
end

function ScaleSim.netGrams(state: ScaleState): number
	return math.max(0, state.grossGrams - state.tareGrams)
end

function ScaleSim.pounds(grams: number): number
	local lb = grams / GRAMS_PER_LB
	local step = GameConfig.ScaleDivisionLb
	return math.floor(lb / step + 0.5) * step
end

function ScaleSim.setGross(state: ScaleState, grams: number, stable: boolean)
	state.grossGrams = math.max(0, grams)
	state.stable = stable
	if state.grossGrams / GRAMS_PER_LB > GameConfig.ScaleCapacityLb then
		state.message = "OVER CAPACITY"
	elseif not stable then
		state.message = "UNSTABLE"
	else
		state.message = "READY"
	end
end

function ScaleSim.zero(state: ScaleState): (boolean, string)
	if not state.stable then
		return false, "UNSTABLE"
	end
	state.tareGrams = 0
	state.grossGrams = 0
	state.message = "ZERO"
	return true, "ZERO"
end

function ScaleSim.tare(state: ScaleState): (boolean, string)
	if not state.stable then
		return false, "UNSTABLE"
	end
	if state.grossGrams <= 0 then
		return false, "EMPTY"
	end
	state.tareGrams = state.grossGrams
	state.message = "TARE"
	return true, "TARE"
end

function ScaleSim.typeDigit(state: ScaleState, digit: string)
	if #state.pendingPlu >= 6 then
		return
	end
	state.pendingPlu ..= digit
end

function ScaleSim.clear(state: ScaleState)
	state.pendingPlu = ""
	state.selectedPlu = nil
	state.message = "CLEARED"
end

function ScaleSim.enterPlu(state: ScaleState): (boolean, string)
	local number = tonumber(state.pendingPlu)
	if number == nil then
		state.message = "INVALID PLU"
		return false, state.message
	end
	local product = IngredientDatabase.byPlu(number)
	if product == nil then
		state.message = "UNKNOWN PLU"
		return false, state.message
	end
	state.selectedPlu = number
	state.message = product.name
	return true, product.name
end

function ScaleSim.printLabel(state: ScaleState, context: { [string]: any }): (boolean, string, any?)
	if state.printerOpen then
		state.message = "PRINTER OPEN"
		return false, state.message, nil
	end
	if state.labelWaiting then
		state.message = "REMOVE LABEL"
		return false, state.message, nil
	end
	if state.labelRoll <= 0 then
		state.message = "NO LABELS"
		return false, state.message, nil
	end
	if not state.stable then
		state.message = "UNSTABLE"
		return false, state.message, nil
	end
	if state.selectedPlu == nil then
		state.message = "SELECT PRODUCT"
		return false, state.message, nil
	end
	local product = IngredientDatabase.byPlu(state.selectedPlu)
	if product == nil then
		state.message = "UNKNOWN PLU"
		return false, state.message, nil
	end

	local net = ScaleSim.netGrams(state)
	local weightBased = product.pricePerLb ~= nil and context.weightBased ~= false
	if weightBased and state.tareGrams <= 0 and context.requireTare ~= false then
		state.message = "TARE REQUIRED"
		return false, state.message, nil
	end
	if weightBased and net <= 1 then
		state.message = "NO WEIGHT"
		return false, state.message, nil
	end

	local pounds = ScaleSim.pounds(net)
	local total = 0
	if weightBased and product.pricePerLb then
		total = math.floor(pounds * product.pricePerLb * 100 + 0.5) / 100
	else
		total = context.unitPrice or product.unitPrice or 0
	end

	state.labelRoll -= 1
	state.labelWaiting = true
	local label = {
		brand = "Buplix",
		department = "Deli",
		productName = product.name,
		productId = product.id,
		plu = product.plu,
		premium = product.brand == "Boar's Crown",
		size = context.size,
		extras = context.extras,
		netLb = if weightBased then pounds else nil,
		unitPrice = product.pricePerLb or product.unitPrice,
		total = total,
		employeeId = state.employeeId,
		orderNumber = context.orderNumber,
		barcode = string.format("BPX%05d%04d", product.plu, math.floor(pounds * 100)),
		preparedAt = context.preparedAt or "",
	}
	state.lastLabel = label
	state.message = "LABEL READY"
	return true, state.message, label
end

function ScaleSim.takeLabel(state: ScaleState): any?
	if not state.labelWaiting then
		return nil
	end
	state.labelWaiting = false
	state.message = "READY"
	return state.lastLabel
end

function ScaleSim.replaceRoll(state: ScaleState)
	state.labelRoll = GameConfig.LabelRollCount
	state.printerOpen = false
	state.message = "ROLL REPLACED"
end

function ScaleSim.snapshot(state: ScaleState)
	local product = if state.selectedPlu then IngredientDatabase.byPlu(state.selectedPlu) else nil
	local net = ScaleSim.netGrams(state)
	local pounds = ScaleSim.pounds(net)
	local total = 0
	if product and product.pricePerLb then
		total = math.floor(pounds * product.pricePerLb * 100 + 0.5) / 100
	end
	return {
		grossLb = ScaleSim.pounds(state.grossGrams),
		tareLb = ScaleSim.pounds(state.tareGrams),
		netLb = pounds,
		productName = if product then product.name else "",
		plu = state.selectedPlu,
		pendingPlu = state.pendingPlu,
		unitPrice = if product then product.pricePerLb else nil,
		total = total,
		labelRoll = state.labelRoll,
		message = state.message,
		labelWaiting = state.labelWaiting,
		printerOpen = state.printerOpen,
		employeeId = state.employeeId,
		stable = state.stable,
	}
end

return ScaleSim
