--!strict
-- Persistent sandwich composition. Visuals follow this state; they do not replace it.

export type Layer = {
	id: string,
	kind: string,
	zone: string,
	amount: string,
	grams: number?,
}

export type Sandwich = {
	id: string,
	breadId: string,
	size: string,
	opened: boolean,
	closed: boolean,
	toasted: string,
	cut: string,
	wrapped: boolean,
	bagged: boolean,
	label: any?,
	layers: { Layer },
	orderId: string?,
}

local SandwichSim = {}

function SandwichSim.new(id: string, breadId: string, size: string): Sandwich
	return {
		id = id,
		breadId = breadId,
		size = size,
		opened = false,
		closed = false,
		toasted = "None",
		cut = "None",
		wrapped = false,
		bagged = false,
		label = nil,
		layers = {},
		orderId = nil,
	}
end

function SandwichSim.open(sandwich: Sandwich): boolean
	if sandwich.wrapped then
		return false
	end
	sandwich.opened = true
	sandwich.closed = false
	return true
end

function SandwichSim.addLayer(sandwich: Sandwich, layer: Layer): boolean
	if not sandwich.opened or sandwich.closed or sandwich.wrapped then
		return false
	end
	table.insert(sandwich.layers, layer)
	return true
end

function SandwichSim.close(sandwich: Sandwich): boolean
	if not sandwich.opened or sandwich.wrapped then
		return false
	end
	sandwich.closed = true
	return true
end

function SandwichSim.toast(sandwich: Sandwich, level: string): boolean
	if not sandwich.closed or sandwich.wrapped then
		return false
	end
	sandwich.toasted = level
	return true
end

function SandwichSim.cutSandwich(sandwich: Sandwich, cut: string): boolean
	if not sandwich.closed or sandwich.wrapped then
		return false
	end
	sandwich.cut = cut
	return true
end

function SandwichSim.wrap(sandwich: Sandwich): boolean
	if not sandwich.closed then
		return false
	end
	sandwich.wrapped = true
	return true
end

function SandwichSim.applyLabel(sandwich: Sandwich, label: any): boolean
	if not sandwich.wrapped or label == nil then
		return false
	end
	sandwich.label = label
	return true
end

function SandwichSim.hasIngredient(sandwich: Sandwich, ingredientId: string): boolean
	for _, layer in sandwich.layers do
		if layer.id == ingredientId then
			return true
		end
	end
	return false
end

function SandwichSim.gramsOf(sandwich: Sandwich, kind: string): number
	local total = 0
	for _, layer in sandwich.layers do
		if layer.kind == kind and layer.grams then
			total += layer.grams
		end
	end
	return total
end

return SandwichSim
