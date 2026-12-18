--!strict
-- WildRiftConfig.luau : Configuration des Singularités Sauvages (Wild Rogue Singularities)
local WildRiftConfig = {
	INITIAL_SPAWN_DELAY = 75,
	SPAWN_INTERVAL = 180,
	RIFT_LIFETIME = 45,
	DUEL_DURATION = 4.5,
}

export type WildTierEntry = {
	RarityKey: string,
	DisplayName: string,
	SlotOffset: number, -- 1..3 dans la dimension du joueur, ou 0 si IsApex
	IsApex: boolean,
	Weight: number,
	Color: Color3,
	AnnounceGlobal: boolean,
}

export type DuelDifficulty = {
	Duration: number,
	CoreSpeed: number,
	ZoneWidth: number,
	FillRate: number,
	DrainRate: number,
	WinThreshold: number,
}

WildRiftConfig.SPAWN_POSITIONS = {
	Vector3.new(44, 4.5, -24),
	Vector3.new(-44, 4.5, -24),
	Vector3.new(0, 4.5, 50),
	Vector3.new(54, 4.5, 38),
	Vector3.new(-54, 4.5, 38),
	Vector3.new(0, 4.5, -54),
}

WildRiftConfig.WILD_TIERS = {
	{
		RarityKey = "Uncommon",
		DisplayName = "Inhabituel",
		SlotOffset = 1,
		IsApex = false,
		Weight = 42.0,
		Color = Color3.fromRGB(0, 255, 170),
		AnnounceGlobal = false,
	},
	{
		RarityKey = "Rare",
		DisplayName = "Rare",
		SlotOffset = 2,
		IsApex = false,
		Weight = 33.0,
		Color = Color3.fromRGB(0, 210, 255),
		AnnounceGlobal = false,
	},
	{
		RarityKey = "Epic",
		DisplayName = "Épique",
		SlotOffset = 2,
		IsApex = false,
		Weight = 16.0,
		Color = Color3.fromRGB(185, 0, 255),
		AnnounceGlobal = false,
	},
	{
		RarityKey = "Legendary",
		DisplayName = "Légendaire",
		SlotOffset = 3,
		IsApex = false,
		Weight = 6.5,
		Color = Color3.fromRGB(255, 205, 0),
		AnnounceGlobal = true,
	},
	{
		RarityKey = "Mythic",
		DisplayName = "Mythique",
		SlotOffset = 3,
		IsApex = false,
		Weight = 2.0,
		Color = Color3.fromRGB(255, 50, 90),
		AnnounceGlobal = true,
	},
	{
		RarityKey = "Apex",
		DisplayName = "ANOMALIE APEX",
		SlotOffset = 0,
		IsApex = true,
		Weight = 0.5,
		Color = Color3.fromRGB(255, 255, 255),
		AnnounceGlobal = true,
	},
}

WildRiftConfig.DUEL_DIFFICULTIES = {
	Uncommon = { Duration = 4.5, CoreSpeed = 0.85, ZoneWidth = 0.28, FillRate = 0.44, DrainRate = 0.22, WinThreshold = 0.70 },
	Rare = { Duration = 4.5, CoreSpeed = 1.05, ZoneWidth = 0.25, FillRate = 0.42, DrainRate = 0.25, WinThreshold = 0.75 },
	Epic = { Duration = 4.5, CoreSpeed = 1.25, ZoneWidth = 0.22, FillRate = 0.40, DrainRate = 0.28, WinThreshold = 0.75 },
	Legendary = { Duration = 4.5, CoreSpeed = 1.50, ZoneWidth = 0.19, FillRate = 0.38, DrainRate = 0.31, WinThreshold = 0.75 },
	Mythic = { Duration = 4.5, CoreSpeed = 1.75, ZoneWidth = 0.17, FillRate = 0.36, DrainRate = 0.34, WinThreshold = 0.75 },
	Apex = { Duration = 4.5, CoreSpeed = 2.05, ZoneWidth = 0.15, FillRate = 0.35, DrainRate = 0.38, WinThreshold = 0.75 },
}

function WildRiftConfig.RollWildRift(): WildTierEntry
	local totalW = 0
	for _, entry in ipairs(WildRiftConfig.WILD_TIERS) do
		totalW += entry.Weight
	end
	local roll = math.random() * totalW
	local cum = 0
	for _, entry in ipairs(WildRiftConfig.WILD_TIERS) do
		cum += entry.Weight
		if roll <= cum then
			return entry
		end
	end
	return WildRiftConfig.WILD_TIERS[1]
end

function WildRiftConfig.GetDifficulty(rarityKey: string): DuelDifficulty
	return WildRiftConfig.DUEL_DIFFICULTIES[rarityKey] or WildRiftConfig.DUEL_DIFFICULTIES.Rare
end

function WildRiftConfig.GetTierEntry(rarityKey: string): WildTierEntry
	for _, entry in ipairs(WildRiftConfig.WILD_TIERS) do
		if entry.RarityKey == rarityKey then
			return entry
		end
	end
	return WildRiftConfig.WILD_TIERS[1]
end

return table.freeze(WildRiftConfig)
