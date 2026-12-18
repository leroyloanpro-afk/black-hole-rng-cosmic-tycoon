--!strict
-- UnstableCoreConfig.luau : Configuration de l'Événement Co-op Serveur "Cœur d'Astéroïde Instable"

export type CoreRank = "None" | "B" | "A" | "S"

export type EffortStats = {
	ActiveShots: number?,
	CritClicks: number?,
	DodgedWaves: number?,
	WeakSpots: number?,
}

export type CoreRewards = {
	Rank: CoreRank,
	Crystals: number,
	QuantumShards: number,
	AntimatterTokens: number,
	Cash: number,
	FeverBonus: number,
	IsPartial: boolean,
}

local UnstableCoreConfig = {
	-- Timing & Spawn
	FIRST_SPAWN_DELAY = 180, -- 3 minutes après le démarrage du serveur
	SPAWN_INTERVAL = 600,    -- Toutes les 10 minutes
	EVENT_DURATION = 90,     -- 90s d'extraction
	SPAWN_RADIUS_MIN = 132,  -- Cratères lunaires extérieurs (loin des stations & spawns)
	SPAWN_RADIUS_MAX = 166,
	GROUND_Y = 5.5,

	-- PV Adaptatifs selon le nombre de joueurs et le niveau du lobby (~32s, borné [1 500 .. 220 000])
	HP_SECONDS = 32,
	HP_MIN = 1500,
	HP_MAX = 220000,

	-- Portée des Drones Foreurs de l'Ingénieur
	DRONE_RANGE = 32,

	-- Ondes de Choc Sismiques
	SHOCKWAVE_INTERVAL = 6.5,
	SHOCKWAVE_TELEGRAPH = 1.2,
	SHOCKWAVE_RADIUS_MIN = 4,
	SHOCKWAVE_RADIUS_MAX = 36,
	PERFECT_DODGE_MULT = 1.5,
	PERFECT_DODGE_DURATION = 5.0,
	EMP_DURATION = 2.5,

	-- Points Faibles Thermiques
	WEAKSPOT_INTERVAL = 10.0,
	WEAKSPOT_WINDOW = 5.0,
	WEAKSPOT_HP_FRACTION = 0.05, -- -5% MaxHP en fracture critique
	WEAKSPOT_CRYSTALS = 3,       -- 3 cristaux éjectés par point faible

	-- Piñata finale à 0 PV
	PINATA_CRYSTALS_MIN = 35,
	PINATA_CRYSTALS_MAX = 50,

	-- Score d'Effort Normalisé (équitable quelle que soit la Dimension)
	SCORE_WEIGHTS = {
		ActiveShots = 1,
		CritClicks = 2,
		DodgedWaves = 8,
		WeakSpots = 12,
	},
	RANK_THRESHOLDS = {
		B = 8,
		A = 30,
		S = 60,
	},

	-- Récompenses par Rang (multipliées par GetCrystalPackCost(dim) et cps du joueur)
	REWARD_TIERS = {
		B = {
			CrystalPackMult = 8,
			QuantumShards = 4,
			AntimatterTokens = 1,
			CashSeconds = 450,
			FeverBonus = 20,
		},
		A = {
			CrystalPackMult = 14,
			QuantumShards = 8,
			AntimatterTokens = 2,
			CashSeconds = 1100,
			FeverBonus = 40,
		},
		S = {
			CrystalPackMult = 22,
			QuantumShards = 12,
			AntimatterTokens = 3,
			CashSeconds = 1800,
			FeverBonus = 75,
		},
	},
	PARTIAL_REWARD_RATIO = 0.45,
}

function UnstableCoreConfig.ComputeCoreHP(playerDpsListOrSum: { number } | number): number
	if type(playerDpsListOrSum) == "number" then
		local raw = math.floor(math.max(0, playerDpsListOrSum) * UnstableCoreConfig.HP_SECONDS + 0.5)
		return math.clamp(raw, UnstableCoreConfig.HP_MIN, UnstableCoreConfig.HP_MAX)
	end

	local list = {}
	for _, v in ipairs(playerDpsListOrSum) do
		table.insert(list, math.max(50, v))
	end
	local n = #list
	if n == 0 then
		return UnstableCoreConfig.HP_MIN
	end

	table.sort(list)
	local medianDPS = list[math.ceil(n / 2)]
	local sumDPS = 0
	for _, v in ipairs(list) do
		sumDPS += v
	end
	local avgDPS = sumDPS / n

	-- Lissage lobby mixte (65% médiane + 35% moyenne) × facteur co-op sous-linéaire (n^0.72)
	local lobbyUnitDPS = (medianDPS * 0.65) + (avgDPS * 0.35)
	local coopFactor = n ^ 0.72
	local raw = math.floor(lobbyUnitDPS * coopFactor * UnstableCoreConfig.HP_SECONDS + 0.5)
	return math.clamp(raw, UnstableCoreConfig.HP_MIN, UnstableCoreConfig.HP_MAX)
end

function UnstableCoreConfig.ComputeEffortScore(stats: EffortStats?): number
	if not stats then
		return 0
	end
	local w = UnstableCoreConfig.SCORE_WEIGHTS
	local shots = math.max(0, math.floor(stats.ActiveShots or 0))
	local crits = math.max(0, math.floor(stats.CritClicks or 0))
	local dodges = math.max(0, math.floor(stats.DodgedWaves or 0))
	local weakSpots = math.max(0, math.floor(stats.WeakSpots or 0))
	return shots * w.ActiveShots + crits * w.CritClicks + dodges * w.DodgedWaves + weakSpots * w.WeakSpots
end

function UnstableCoreConfig.GetRankForScore(score: number): CoreRank
	local t = UnstableCoreConfig.RANK_THRESHOLDS
	if score >= t.S then
		return "S"
	elseif score >= t.A then
		return "A"
	elseif score >= t.B then
		return "B"
	end
	return "None"
end

function UnstableCoreConfig.ComputeRewards(rank: CoreRank, crystalPackCost: number, playerCPS: number, isVictory: boolean): CoreRewards
	if rank == "None" then
		return {
			Rank = "None",
			Crystals = 0,
			QuantumShards = 0,
			AntimatterTokens = 0,
			Cash = 0,
			FeverBonus = 0,
			IsPartial = not isVictory,
		}
	end

	local tier = UnstableCoreConfig.REWARD_TIERS[rank]
	local packCost = math.max(10, math.floor(crystalPackCost))
	local cps = math.max(0, playerCPS)

	local earlyPackScale = (packCost <= 25) and 0.45 or 1.0
	local lateCoreCrystalScale = (packCost >= 60) and 1.30 or 1.0 -- +30% Cristaux sur Cœurs D11-D15 sans toucher au Cash
	local crystals = math.max(packCost * 2, math.floor(packCost * tier.CrystalPackMult * earlyPackScale * lateCoreCrystalScale + 0.5))
	local shards = tier.QuantumShards
	local tokens = tier.AntimatterTokens
	local cash = math.max(250, math.floor(cps * tier.CashSeconds + 0.5))
	local fever = tier.FeverBonus

	if not isVictory then
		local ratio = UnstableCoreConfig.PARTIAL_REWARD_RATIO
		crystals = math.max(packCost, math.floor(crystals * ratio + 0.5))
		shards = math.max(1, math.floor(shards * ratio + 0.5))
		tokens = 0
		cash = math.max(150, math.floor(cash * ratio + 0.5))
		fever = math.floor(fever * ratio + 0.5)
	end

	return {
		Rank = rank,
		Crystals = crystals,
		QuantumShards = shards,
		AntimatterTokens = tokens,
		Cash = cash,
		FeverBonus = fever,
		IsPartial = not isVictory,
	}
end

return table.freeze(UnstableCoreConfig)
