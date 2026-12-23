--!strict
-- Manual gravity slicer simulation. Entertainment only; not equipment training.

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

export type SlicerState = {
	kind: string,
	powered: boolean,
	thicknessName: string,
	loadedProductId: string?,
	loadedKind: string?,
	remainingMm: number,
	slicesMade: number,
	carriage: number,
	guardClosed: boolean,
}

local SlicerSim = {}

function SlicerSim.new(kind: string): SlicerState
	return {
		kind = kind,
		powered = false,
		thicknessName = "Regular",
		loadedProductId = nil,
		loadedKind = nil,
		remainingMm = 0,
		slicesMade = 0,
		carriage = 0,
		guardClosed = true,
	}
end

function SlicerSim.setThickness(state: SlicerState, name: string): boolean
	if GameConfig.SliceThicknessMm[name] == nil then
		return false
	end
	state.thicknessName = name
	return true
end

function SlicerSim.thicknessMm(state: SlicerState): number
	return GameConfig.SliceThicknessMm[state.thicknessName] or GameConfig.SliceThicknessMm.Regular
end

function SlicerSim.load(state: SlicerState, productId: string, productKind: string, remainingMm: number): (boolean, string)
	if state.loadedProductId ~= nil then
		return false, "SLICER OCCUPIED"
	end
	if state.kind == "Meat" and productKind ~= "Meat" then
		return false, "MEAT SLICER REJECTS CHEESE"
	end
	if state.kind == "Cheese" and productKind ~= "Cheese" then
		return false, "CHEESE SLICER REJECTS MEAT"
	end
	state.loadedProductId = productId
	state.loadedKind = productKind
	state.remainingMm = remainingMm
	return true, "LOADED"
end

function SlicerSim.unload(state: SlicerState): (string?, string?, number)
	local id = state.loadedProductId
	local kind = state.loadedKind
	local remaining = state.remainingMm
	state.loadedProductId = nil
	state.loadedKind = nil
	state.remainingMm = 0
	return id, kind, remaining
end

function SlicerSim.sliceWeightGrams(state: SlicerState): number
	local regular = GameConfig.SliceGramsRegular[state.kind] or 16
	local mm = SlicerSim.thicknessMm(state)
	local regularMm = GameConfig.SliceThicknessMm.Regular
	return math.floor((regular * (mm / regularMm)) * 10 + 0.5) / 10
end

-- One completed carriage stroke produces one slice when the machine is ready.
function SlicerSim.stroke(state: SlicerState): (boolean, string, number?)
	if not state.powered then
		return false, "SLICER OFF", nil
	end
	if not state.guardClosed then
		return false, "GUARD OPEN", nil
	end
	if state.loadedProductId == nil then
		return false, "NO PRODUCT", nil
	end
	local mm = SlicerSim.thicknessMm(state)
	if state.remainingMm < mm then
		return false, "PRODUCT DEPLETED", nil
	end
	state.remainingMm -= mm
	state.slicesMade += 1
	state.carriage = 1
	return true, "SLICE", SlicerSim.sliceWeightGrams(state)
end

function SlicerSim.remainingFraction(state: SlicerState): number
	local full = GameConfig.LoafLengthMm[state.kind] or 240
	if full <= 0 then
		return 0
	end
	return math.clamp(state.remainingMm / full, 0, 1)
end

return SlicerSim
