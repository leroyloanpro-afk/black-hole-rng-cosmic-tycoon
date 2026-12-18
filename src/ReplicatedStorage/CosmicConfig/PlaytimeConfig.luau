--!strict
-- PlaytimeConfig.luau : Configuration des Récompenses de Temps de Jeu (AFK) & Boosts Quantiques
-- Dynamic Playtime Rewards (CPS-Indexed) & Early-Game Floor

export type BonusType = "Pity" | "Fever" | "RankA" | "LuckPotion" | "RareOrHigher"

export type PlaytimeReward = {
	Id: number,
	Minutes: number,
	Seconds: number,
	Title: string,
	CpsMultiplier: number, -- Seconds of CPS (30, 45, 60, 90, 120, 150, 180)
	MinCashFloor: number,  -- Minimum flat Cash floor (150, 400, 1200, 5000, 15000, 40000, 100000)
	Scrap: number,         -- Flat Scrap or calculated scrap (0, 250, 1000, 0, 0, 0 (forge scrap), 0)
	HasForgeScrapCost: boolean?, -- Tier 6 awards 1x Forge Scrap Cost of highest unlocked box/tier
	QuantumShards: number, -- Shards (5, 10, 15, 25, 40, 60, 100)
	BonusType: BonusType?,
	BonusParam: number?,   -- e.g. 5 for pity, 10 for fever seconds, 300 for luck potion
	BonusDescription: string?,
	Icon: string,
	Description: string,
}

export type QuantumBoost = {
	Id: string,
	Name: string,
	CostShards: number,
	DurationSeconds: number,
	Description: string,
	Icon: string,
	Badge: string,
}

local PlaytimeRewards: { PlaytimeReward } = {
	{
		Id = 1,
		Minutes = 2,
		Seconds = 120,
		Title = "📦 Cadeau de Bienvenue",
		CpsMultiplier = 25,
		MinCashFloor = 40,
		Scrap = 0,
		QuantumShards = 5,
		BonusType = nil,
		Icon = "📦",
		Description = "25s de Production (min $40) + 5 💎",
	},
	{
		Id = 2,
		Minutes = 5,
		Seconds = 300,
		Title = "🎁 Fournisseur d'Énergie",
		CpsMultiplier = 35,
		MinCashFloor = 120,
		Scrap = 50,
		QuantumShards = 10,
		BonusType = nil,
		Icon = "🎁",
		Description = "35s de Production (min $120) + 50 Ferraille + 10 💎",
	},
	{
		Id = 3,
		Minutes = 10,
		Seconds = 600,
		Title = "💎 Puits Quantique",
		CpsMultiplier = 50,
		MinCashFloor = 350,
		Scrap = 150,
		QuantumShards = 15,
		BonusType = "Pity",
		BonusParam = 5,
		BonusDescription = "+5 Pity sur le Coffre Max",
		Icon = "💎",
		Description = "50s de Production (min $350) + 150 Ferraille + 15 💎 + 5 Pity",
	},
	{
		Id = 4,
		Minutes = 15,
		Seconds = 900,
		Title = "⭐ Trésor Stellaire",
		CpsMultiplier = 70,
		MinCashFloor = 1000,
		Scrap = 0,
		QuantumShards = 25,
		BonusType = "Fever",
		BonusParam = 10,
		BonusDescription = "Fever Overdrive Instantané (10s)",
		Icon = "⭐",
		Description = "70s de Production (min $1K) + 25 💎 + Fever Overdrive (10s)",
	},
	{
		Id = 5,
		Minutes = 30,
		Seconds = 1800,
		Title = "🌌 Cargaison Néon",
		CpsMultiplier = 95,
		MinCashFloor = 3000,
		Scrap = 0,
		QuantumShards = 40,
		BonusType = "RankA",
		BonusParam = 1,
		BonusDescription = "1x Tirage Rang A+ Garanti sur Coffre Max",
		Icon = "🌌",
		Description = "95s de Production (min $3K) + 40 💎 + 1x Tirage Rang A+ Coffre Max",
	},
	{
		Id = 6,
		Minutes = 45,
		Seconds = 2700,
		Title = "🔮 Relique d'Antimatière",
		CpsMultiplier = 135,
		MinCashFloor = 8000,
		Scrap = 0,
		HasForgeScrapCost = true,
		QuantumShards = 60,
		BonusType = "LuckPotion",
		BonusParam = 300, -- 5 minutes
		BonusDescription = "1x Potion Chance Cosmique (5 min)",
		Icon = "🔮",
		Description = "135s de Production (min $8K) + 1x Coût Scrap Forge + 60 💎 + Potion Chance (5 min)",
	},
	{
		Id = 7,
		Minutes = 60,
		Seconds = 3600,
		Title = "👑 Jackpot du Vide",
		CpsMultiplier = 180,
		MinCashFloor = 25000,
		Scrap = 0,
		QuantumShards = 100,
		BonusType = "RareOrHigher",
		BonusParam = 1,
		BonusDescription = "1x Tirage Slot 3+ Garanti sur Coffre Max",
		Icon = "👑",
		Description = "180s de Production (min $25K) + 100 💎 + 1x Tirage Slot 3+ Coffre Max",
	},
}

local QuantumBoosts: { [string]: QuantumBoost } = {
	["LuckPotion"] = {
		Id = "LuckPotion",
		Name = "Potion de Chance Cosmique",
		CostShards = 45,
		DurationSeconds = 600, -- 10 minutes
		Description = "Double votre Chance (x2 Luck) sur tous les tirages pendant 10 minutes.",
		Icon = "🍀",
		Badge = "LUCK x2",
	},
	["SpeedPotion"] = {
		Id = "SpeedPotion",
		Name = "Potion d'Hyper-Vitesse",
		CostShards = 45,
		DurationSeconds = 600, -- 10 minutes
		Description = "Accélère la cadence du broyeur de 50% (-50% cooldown) pendant 10 minutes.",
		Icon = "⚡",
		Badge = "VITESSE x2",
	},
	["InstantFever"] = {
		Id = "InstantFever",
		Name = "Surcharge Fever Immédiate",
		CostShards = 60,
		DurationSeconds = 0,
		Description = "Remplit immédiatement la jauge de Fever à 100% et déclenche l'hyper-vitesse x3.",
		Icon = "🔥",
		Badge = "FEVER INSTANT",
	},
}

local PlaytimeModule = {}

function PlaytimeModule.GetRewards(): { PlaytimeReward }
	return PlaytimeRewards
end

function PlaytimeModule.GetRewardById(id: number): PlaytimeReward?
	for _, r in ipairs(PlaytimeRewards) do
		if r.Id == id then
			return r
		end
	end
	return nil
end

function PlaytimeModule.GetBoosts(): { [string]: QuantumBoost }
	return QuantumBoosts
end

function PlaytimeModule.GetBoost(boostId: string): QuantumBoost?
	return QuantumBoosts[boostId]
end

return PlaytimeModule
