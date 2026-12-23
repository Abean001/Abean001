--!strict

export type Stock = { [string]: number }

local InventorySim = {}

function InventorySim.new(initial: Stock): Stock
	local stock = {}
	for key, value in initial do
		stock[key] = value
	end
	return stock
end

function InventorySim.get(stock: Stock, id: string): number
	return stock[id] or 0
end

function InventorySim.take(stock: Stock, id: string, amount: number): boolean
	local current = stock[id] or 0
	if current < amount then
		return false
	end
	stock[id] = current - amount
	return true
end

function InventorySim.add(stock: Stock, id: string, amount: number)
	stock[id] = (stock[id] or 0) + amount
end

function InventorySim.snapshot(stock: Stock): Stock
	local copy = {}
	for key, value in stock do
		copy[key] = value
	end
	return copy
end

return InventorySim
