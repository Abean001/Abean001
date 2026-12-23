--!strict
-- Edit-mode placement for the imported deli. Positions are Roblox studs.
-- Blender review scene uses meters; 1 meter = 3.57 studs.

export type Placement = {
	name: string,
	asset: string,
	folder: string,
	kind: string?,
	position: { number },
	yawDegrees: number,
}

local placements: { Placement } = {
	{ name = "Floor", asset = "env_floor", folder = "Environment", position = { 0, 0, 0 }, yawDegrees = 0 },
	{ name = "WallBack", asset = "env_wall", folder = "Environment", position = { 0, 0, -28 }, yawDegrees = 0 },
	{ name = "WallFront", asset = "env_wall", folder = "Environment", position = { 0, 0, 28 }, yawDegrees = 180 },
	{ name = "OrderCounter", asset = "equip_counter", folder = "Equipment", kind = "counter", position = { 0, 0.2, 0 }, yawDegrees = 0 },
	{ name = "SneezeGuard", asset = "equip_sneeze_guard", folder = "Equipment", position = { 0, 3.4, 1.5 }, yawDegrees = 0 },
	{ name = "MeatSlicer", asset = "equip_meat_slicer", folder = "Equipment", kind = "meatSlicer", position = { -10, 3.4, -2 }, yawDegrees = 0 },
	{ name = "CheeseSlicer", asset = "equip_cheese_slicer", folder = "Equipment", kind = "cheeseSlicer", position = { -6.5, 3.4, -2 }, yawDegrees = 0 },
	{ name = "DeliScale", asset = "equip_scale", folder = "Equipment", kind = "scale", position = { 4.1, 3.5, -1.5 }, yawDegrees = 0 },
	{ name = "Toaster", asset = "equip_toaster", folder = "Equipment", kind = "toaster", position = { 5.5, 3.4, -0.6 }, yawDegrees = 0 },
	{ name = "DisplayCase", asset = "equip_display_case", folder = "Equipment", position = { -12, 0, 5.5 }, yawDegrees = 0 },
	{ name = "BreadRack", asset = "equip_bread_rack", folder = "Stations", kind = "bread_white", position = { -3, 0, -5.5 }, yawDegrees = 0 },
	{ name = "BreadWhite", asset = "bread_white", folder = "Stations", kind = "bread_white", position = { -3.6, 3.9, -5.5 }, yawDegrees = 0 },
	{ name = "BreadWheat", asset = "bread_wheat", folder = "Stations", kind = "bread_wheat", position = { -2.4, 3.9, -5.5 }, yawDegrees = 0 },
	{ name = "BreadSoft", asset = "bread_soft_sub_roll", folder = "Stations", kind = "bread_soft_sub_roll", position = { -3.6, 5.1, -5.5 }, yawDegrees = 0 },
	{ name = "BreadFiveGrain", asset = "bread_five_grain", folder = "Stations", kind = "bread_five_grain", position = { -2.4, 5.1, -5.5 }, yawDegrees = 0 },
	{ name = "TurkeyCase", asset = "prop_pan", folder = "Stations", kind = "meatCase", position = { -12, 3.6, 2 }, yawDegrees = 0 },
	{ name = "CheeseCase", asset = "prop_pan", folder = "Stations", kind = "cheeseCase", position = { -12, 3.6, 4.2 }, yawDegrees = 0 },
	{ name = "ProvoloneCase", asset = "prop_pan", folder = "Stations", kind = "cheeseCaseProvolone", position = { -12, 3.6, 6.2 }, yawDegrees = 0 },
	{ name = "LettucePan", asset = "prop_pan", folder = "Stations", kind = "topping_shredded_lettuce", position = { -2, 3.6, -1 }, yawDegrees = 0 },
	{ name = "TomatoPan", asset = "prop_pan", folder = "Stations", kind = "topping_tomato", position = { 0, 3.6, -1 }, yawDegrees = 0 },
	{ name = "OnionPan", asset = "prop_pan", folder = "Stations", kind = "topping_white_onion", position = { 2, 3.6, -1 }, yawDegrees = 0 },
	{ name = "Board", asset = "prop_pan", folder = "Stations", kind = "board", position = { 0, 3.55, 1.2 }, yawDegrees = 0 },
	{ name = "WrapStation", asset = "pack_wrapper", folder = "Stations", kind = "wrap", position = { 4, 3.55, 1.4 }, yawDegrees = 0 },
	{ name = "PaperStack", asset = "pack_deli_paper", folder = "Stations", kind = "paper", position = { 5, 3.6, 0.2 }, yawDegrees = 0 },
	{ name = "TimeClock", asset = "prop_pan", folder = "Stations", kind = "clock", position = { -16, 3.2, -10 }, yawDegrees = 0 },
	{ name = "Handoff", asset = "prop_pan", folder = "Stations", kind = "handoff", position = { 0, 3.55, 3.2 }, yawDegrees = 0 },
}

return placements
