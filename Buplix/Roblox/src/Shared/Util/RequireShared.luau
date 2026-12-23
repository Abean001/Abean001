--!strict
-- Dual require helper so shared modules can run in Roblox and in Lune tests.

local RequireShared = {}

function RequireShared.sibling(moduleScript: ModuleScript?, lunePath: string, robloxLookup: () -> any): any
	if moduleScript ~= nil then
		return robloxLookup()
	end
	return require(lunePath)
end

return RequireShared
