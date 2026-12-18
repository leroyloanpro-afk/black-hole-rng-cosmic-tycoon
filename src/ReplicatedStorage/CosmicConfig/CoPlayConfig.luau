--!strict
-- CoPlayConfig.luau : Configuration partagée Pilier 2 (Co-Play & Invitation d'Amis Natifs)

local CoPlayConfig = {}

CoPlayConfig.MAX_FRIENDS = 4
CoPlayConfig.GPM_PER_FRIEND = 0.05      -- +5% GPM par ami (max +20% à 4 amis)
CoPlayConfig.LUCK_PER_FRIEND = 0.08     -- +8% Luck par ami (max +32% à 4 amis)
CoPlayConfig.CRYSTAL_PER_FRIEND = 0.08  -- +8% Cristaux par ami (max +32% à 4 amis)

function CoPlayConfig.ClampFriends(friendCount: number?): number
	local n = tonumber(friendCount) or 0
	if n ~= n then -- NaN guard
		return 0
	end
	return math.clamp(math.floor(n), 0, CoPlayConfig.MAX_FRIENDS)
end

function CoPlayConfig.GetGpmMultiplier(friendCount: number?): number
	return 1.0 + CoPlayConfig.ClampFriends(friendCount) * CoPlayConfig.GPM_PER_FRIEND
end

function CoPlayConfig.GetLuckMultiplier(friendCount: number?): number
	return 1.0 + CoPlayConfig.ClampFriends(friendCount) * CoPlayConfig.LUCK_PER_FRIEND
end

function CoPlayConfig.GetCrystalMultiplier(friendCount: number?): number
	return 1.0 + CoPlayConfig.ClampFriends(friendCount) * CoPlayConfig.CRYSTAL_PER_FRIEND
end

return table.freeze(CoPlayConfig)
