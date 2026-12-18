--!strict
export type SatelliteTierDef = {
	Tier: number,
	Name: string,
	DropMultiplier: number,
	LuckBonusPercent: number, -- Ex: 5 = +5%
	Color: Color3,
}

local SatelliteTiers: { [number]: SatelliteTierDef } = {
	{
		Tier = 1,
		Name = "Étincelle Quantique",
		DropMultiplier = 1.5,
		LuckBonusPercent = 5,
		Color = Color3.fromRGB(0, 255, 200),
	},
	{
		Tier = 2,
		Name = "Naine Blanche",
		DropMultiplier = 5.2,
		LuckBonusPercent = 15,
		Color = Color3.fromRGB(240, 240, 255),
	},
	{
		Tier = 3,
		Name = "Pulsar Néon",
		DropMultiplier = 18.0,
		LuckBonusPercent = 40,
		Color = Color3.fromRGB(0, 200, 255),
	},
	{
		Tier = 4,
		Name = "Magnétar Solaire",
		DropMultiplier = 65.0,
		LuckBonusPercent = 100,
		Color = Color3.fromRGB(255, 180, 0),
	},
	{
		Tier = 5,
		Name = "Cœur Symbiote",
		DropMultiplier = 225.0,
		LuckBonusPercent = 250,
		Color = Color3.fromRGB(200, 0, 255),
	},
	{
		Tier = 6,
		Name = "Hyper-Cube Glitch",
		DropMultiplier = 800.0,
		LuckBonusPercent = 600,
		Color = Color3.fromRGB(255, 0, 100),
	},
}

local SatellitesModule = {}

function SatellitesModule.GetTier(tierNumber: number): SatelliteTierDef
	if SatelliteTiers[tierNumber] then
		return SatelliteTiers[tierNumber]
	end
	
	-- Pour Tier 7+ (Quasar I, II, III...) scaling automatique x3.5
	local baseMult = 800.0 * (3.5 ^ (tierNumber - 6))
	local baseLuck = 600 + ((tierNumber - 6) * 500)
	return {
		Tier = tierNumber,
		Name = string.format("Quasar-%d", tierNumber - 6),
		DropMultiplier = baseMult,
		LuckBonusPercent = baseLuck,
		Color = Color3.fromRGB(255, 255, 255),
	}
end

-- Formule: Coût = 10 * (2.5 ^ Total_Satellites_Achetés)
function SatellitesModule.GetCost(totalPurchased: number): number
	return math.floor(10 * (2.5 ^ totalPurchased))
end

function SatellitesModule.GetMaxSlots(): number
	return 8 -- 6 standard + 2 gamepass
end

return table.freeze(SatellitesModule)
