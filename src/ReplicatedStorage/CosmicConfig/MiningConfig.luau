--!strict
-- MiningConfig.luau : Escadron de Drones de Forage (MK-I..MK-VIII) & 7 Raretés de Météorites/Géodes Lunaires

export type MiningDroneTierDef = {
	Tier: number,
	Code: string,
	Name: string,
	MeshName: string,
	MeshScale: Vector3,
	VertexColor: Vector3,
	Color: Color3,
	BeamColor: Color3,
	UnlockCondenser: number,
	UnlockDimension: number,
	Cost: number,
	DroneCount: number,
	BaseDPS: number,
}

export type BreakableTierDef = {
	Id: string,
	Rarity: string,
	Label: string,
	MeshName: string,
	Scale: Vector3,
	Size: Vector3,
	GroundY: number,
	MeshOffset: Vector3?,
	Color: Color3,
	VertexColor: Vector3,
	RadiusMin: number,
	RadiusMax: number,
	MaxHP: number,
	CrystalsMin: number,
	CrystalsMax: number,
	GoldenChance: number,
	PrismaticChance: number,
	QuantumShards: number,
	AntimatterTokenChance: number,
	FeverBonus: number,
	IsCoop: boolean,
	TargetCount: number,
	RespawnDelay: number,
}

local DRONE_TIERS: { MiningDroneTierDef } = {
	{
		Tier = 1,
		Code = "MK-I",
		Name = "Foreur Basique",
		MeshName = "autocollector_drone",
		MeshScale = Vector3.new(0.75, 0.75, 0.75),
		VertexColor = Vector3.new(0.55, 1.0, 1.35),
		Color = Color3.fromRGB(0, 235, 255),
		BeamColor = Color3.fromRGB(0, 235, 255),
		UnlockCondenser = 0,
		UnlockDimension = 1,
		Cost = 0,
		DroneCount = 1,
		BaseDPS = 50,
	},
	{
		Tier = 2,
		Code = "MK-II",
		Name = "Étincelle Quantique",
		MeshName = "sat_quantum_spark",
		MeshScale = Vector3.new(0.75, 0.75, 0.75),
		VertexColor = Vector3.new(0.8, 1.2, 1.1),
		Color = Color3.fromRGB(0, 255, 200),
		BeamColor = Color3.fromRGB(0, 255, 200),
		UnlockCondenser = 6,
		UnlockDimension = 2,
		Cost = 2500,
		DroneCount = 1,
		BaseDPS = 110,
	},
	{
		Tier = 3,
		Code = "MK-III",
		Name = "Naine Blanche",
		MeshName = "sat_white_dwarf",
		MeshScale = Vector3.new(0.78, 0.78, 0.78),
		VertexColor = Vector3.new(1.1, 1.15, 1.3),
		Color = Color3.fromRGB(220, 235, 255),
		BeamColor = Color3.fromRGB(190, 225, 255),
		UnlockCondenser = 12,
		UnlockDimension = 4,
		Cost = 200000,
		DroneCount = 2,
		BaseDPS = 240,
	},
	{
		Tier = 4,
		Code = "MK-IV",
		Name = "Pulsar Néon",
		MeshName = "sat_neon_pulsar",
		MeshScale = Vector3.new(0.8, 0.8, 0.8),
		VertexColor = Vector3.new(0.8, 1.1, 1.4),
		Color = Color3.fromRGB(0, 190, 255),
		BeamColor = Color3.fromRGB(0, 190, 255),
		UnlockCondenser = 18,
		UnlockDimension = 6,
		Cost = 20000000,
		DroneCount = 2,
		BaseDPS = 460,
	},
	{
		Tier = 5,
		Code = "MK-V",
		Name = "Drone A.R.C.H.I.V.E.",
		MeshName = "archive_drone",
		MeshScale = Vector3.new(0.8, 0.8, 0.8),
		VertexColor = Vector3.new(1.1, 0.9, 1.4),
		Color = Color3.fromRGB(165, 110, 255),
		BeamColor = Color3.fromRGB(175, 115, 255),
		UnlockCondenser = 24,
		UnlockDimension = 8,
		Cost = 2000000000,
		DroneCount = 3,
		BaseDPS = 810,
	},
	{
		Tier = 6,
		Code = "MK-VI",
		Name = "Magnétar Solaire",
		MeshName = "sat_solar_magnetar",
		MeshScale = Vector3.new(0.82, 0.82, 0.82),
		VertexColor = Vector3.new(1.35, 1.05, 0.45),
		Color = Color3.fromRGB(255, 185, 40),
		BeamColor = Color3.fromRGB(255, 185, 40),
		UnlockCondenser = 30,
		UnlockDimension = 10,
		Cost = 200000000000,
		DroneCount = 3,
		BaseDPS = 1420,
	},
	{
		Tier = 7,
		Code = "MK-VII",
		Name = "Hyper-Cube Glitch",
		MeshName = "sat_glitch_hypercube",
		MeshScale = Vector3.new(0.85, 0.85, 0.85),
		VertexColor = Vector3.new(1.4, 0.45, 1.15),
		Color = Color3.fromRGB(255, 50, 160),
		BeamColor = Color3.fromRGB(255, 50, 160),
		UnlockCondenser = 36,
		UnlockDimension = 12,
		Cost = 20000000000000,
		DroneCount = 4,
		BaseDPS = 2100,
	},
	{
		Tier = 8,
		Code = "MK-VIII",
		Name = "Quasar Apex",
		MeshName = "sat_quasar_apex",
		MeshScale = Vector3.new(0.88, 0.88, 0.88),
		VertexColor = Vector3.new(1.35, 1.25, 0.8),
		Color = Color3.fromRGB(255, 230, 110),
		BeamColor = Color3.fromRGB(255, 230, 110),
		UnlockCondenser = 42,
		UnlockDimension = 14,
		Cost = 2000000000000000,
		DroneCount = 4,
		BaseDPS = 2850,
	},
}

local BREAKABLE_TIERS: { [string]: BreakableTierDef } = {
	CommonQuartz = {
		Id = "CommonQuartz",
		Rarity = "Commun",
		Label = "🪨 VEINE DE QUARTZ",
		MeshName = "meteor_vein_quartz_v2",
		Scale = Vector3.new(0.95, 0.95, 0.95),
		Size = Vector3.new(5.6, 5.7, 5.6),
		GroundY = -0.35,
		MeshOffset = Vector3.new(0, -2.85, 0),
		Color = Color3.fromRGB(165, 225, 255),
		VertexColor = Vector3.new(1.0, 1.04, 1.08),
		RadiusMin = 128,
		RadiusMax = 146,
		MaxHP = 450,
		CrystalsMin = 2,
		CrystalsMax = 4,
		GoldenChance = 0.08,
		PrismaticChance = 0.0,
		QuantumShards = 0,
		AntimatterTokenChance = 0.0,
		FeverBonus = 0,
		IsCoop = false,
		TargetCount = 6,
		RespawnDelay = 6,
	},
	RareQuantumGeode = {
		Id = "RareQuantumGeode",
		Rarity = "Rare",
		Label = "💎 GÉODE QUANTIQUE",
		MeshName = "meteor_vein_quartz_v2",
		Scale = Vector3.new(1.18, 1.18, 1.18),
		Size = Vector3.new(6.8, 7.0, 6.8),
		GroundY = -0.35,
		MeshOffset = Vector3.new(0, -3.5, 0),
		Color = Color3.fromRGB(0, 225, 255),
		VertexColor = Vector3.new(0.88, 1.05, 1.18),
		RadiusMin = 128,
		RadiusMax = 146,
		MaxHP = 1200,
		CrystalsMin = 4,
		CrystalsMax = 6,
		GoldenChance = 0.18,
		PrismaticChance = 0.02,
		QuantumShards = 0,
		AntimatterTokenChance = 0.0,
		FeverBonus = 0,
		IsCoop = false,
		TargetCount = 4,
		RespawnDelay = 10,
	},
	EpicSolarCluster = {
		Id = "EpicSolarCluster",
		Rarity = "Épique",
		Label = "✨ AMAS SOLAIRE DORÉ",
		MeshName = "meteor_solar_basalt_v2",
		Scale = Vector3.new(1.55, 1.55, 1.55),
		Size = Vector3.new(8.8, 5.2, 8.8),
		GroundY = -0.35,
		MeshOffset = Vector3.new(0, -2.6, 0),
		Color = Color3.fromRGB(255, 200, 35),
		VertexColor = Vector3.new(1.08, 1.02, 0.92),
		RadiusMin = 144,
		RadiusMax = 164,
		MaxHP = 3500,
		CrystalsMin = 6,
		CrystalsMax = 9,
		GoldenChance = 0.35,
		PrismaticChance = 0.05,
		QuantumShards = 0,
		AntimatterTokenChance = 0.0,
		FeverBonus = 0,
		IsCoop = false,
		TargetCount = 3,
		RespawnDelay = 16,
	},
	LegendaryCryoMonolith = {
		Id = "LegendaryCryoMonolith",
		Rarity = "Légendaire",
		Label = "❄️ MONOLITHE CRYO-STELLAIRE",
		MeshName = "meteor_cryo_monolith_v2",
		Scale = Vector3.new(1.40, 1.40, 1.40),
		Size = Vector3.new(6.2, 8.4, 6.2),
		GroundY = -0.35,
		MeshOffset = Vector3.new(0, -4.2, 0),
		Color = Color3.fromRGB(80, 175, 255),
		VertexColor = Vector3.new(0.95, 1.02, 1.12),
		RadiusMin = 144,
		RadiusMax = 164,
		MaxHP = 9500,
		CrystalsMin = 9,
		CrystalsMax = 12,
		GoldenChance = 0.45,
		PrismaticChance = 0.10,
		QuantumShards = 1,
		AntimatterTokenChance = 0.0,
		FeverBonus = 0,
		IsCoop = false,
		TargetCount = 2,
		RespawnDelay = 24,
	},
	MythicHypernova = {
		Id = "MythicHypernova",
		Rarity = "Mythique",
		Label = "💥 ASTÉROÏDE HYPERNOVA",
		MeshName = "meteor_omega_impact_v2",
		Scale = Vector3.new(1.35, 1.35, 1.35),
		Size = Vector3.new(8.2, 8.1, 8.2),
		GroundY = -0.35,
		MeshOffset = Vector3.new(0, -4.05, 0),
		Color = Color3.fromRGB(255, 70, 150),
		VertexColor = Vector3.new(1.12, 0.92, 1.05),
		RadiusMin = 158,
		RadiusMax = 178,
		MaxHP = 24000,
		CrystalsMin = 12,
		CrystalsMax = 16,
		GoldenChance = 0.50,
		PrismaticChance = 0.18,
		QuantumShards = 2,
		AntimatterTokenChance = 0.0,
		FeverBonus = 0,
		IsCoop = false,
		TargetCount = 2,
		RespawnDelay = 32,
	},
	ExoticAntimatterCore = {
		Id = "ExoticAntimatterCore",
		Rarity = "Exotique",
		Label = "🔮 NOYAU GLITCH D'ANTIMATIÈRE",
		MeshName = "sat_glitch_hypercube",
		Scale = Vector3.new(3.6, 3.6, 3.6),
		Size = Vector3.new(8.5, 8.5, 8.5),
		GroundY = 3.80,
		Color = Color3.fromRGB(200, 40, 255),
		VertexColor = Vector3.new(1.3, 0.35, 1.8),
		RadiusMin = 158,
		RadiusMax = 178,
		MaxHP = 55000,
		CrystalsMin = 16,
		CrystalsMax = 22,
		GoldenChance = 0.55,
		PrismaticChance = 0.25,
		QuantumShards = 3,
		AntimatterTokenChance = 0.25,
		FeverBonus = 0,
		IsCoop = false,
		TargetCount = 1,
		RespawnDelay = 42,
	},
	CosmicOmegaMeteor = {
		Id = "CosmicOmegaMeteor",
		Rarity = "Cosmique",
		Label = "☄️ MÉTÉORE OMÉGA D'OMNIVERS",
		MeshName = "meteor_omega_impact_v2",
		Scale = Vector3.new(1.85, 1.85, 1.85),
		Size = Vector3.new(11.2, 11.1, 11.2),
		GroundY = -0.35,
		MeshOffset = Vector3.new(0, -5.55, 0),
		Color = Color3.fromRGB(255, 220, 80),
		VertexColor = Vector3.new(1.12, 1.06, 0.94),
		RadiusMin = 158,
		RadiusMax = 178,
		MaxHP = 3500,
		CrystalsMin = 28,
		CrystalsMax = 38,
		GoldenChance = 0.50,
		PrismaticChance = 0.35,
		QuantumShards = 5,
		AntimatterTokenChance = 1.0,
		FeverBonus = 40,
		IsCoop = true,
		TargetCount = 1,
		RespawnDelay = 55,
	},
}

local MiningConfig = {
	TICK_INTERVAL = 0.45,
	OVERCLOCK_MULT = 1.25,
	FEVER_MULT = 1.50,
	CRIT_MULT = 1.55,
	MAX_DRONES = 4,
	COOP_HP_SECONDS = 14,
	COOP_HP_MIN = 3500,
	COOP_HP_MAX = 75000,
	MAX_DRONE_UPGRADE_LEVEL = 30,
}

function MiningConfig.GetLateCrystalMultiplier(dimension: number?): number
	local d = math.max(1, math.floor(dimension or 1))
	if d < 11 then
		return 1.0
	end
	return 1.15 + math.min(5, d - 10) * 0.06 -- D11=1.21x .. D15=1.45x
end

function MiningConfig.GetDroneUpgradeCost(level: number): number
	local lvl = math.max(0, math.floor(level))
	return math.floor(150 * (1.85 ^ lvl))
end

function MiningConfig.GetDroneUpgradeMultiplier(level: number?): number
	local lvl = math.clamp(math.floor(level or 0), 0, MiningConfig.MAX_DRONE_UPGRADE_LEVEL)
	return 1 + lvl * 0.08
end

function MiningConfig.GetDroneTiers(): { MiningDroneTierDef }
	return DRONE_TIERS
end

function MiningConfig.GetDroneTierByNumber(tierNum: number): MiningDroneTierDef
	local idx = math.clamp(math.floor(tierNum), 1, #DRONE_TIERS)
	return DRONE_TIERS[idx]
end

function MiningConfig.GetDroneTier(condenserLevel: number?, dimension: number?, equippedTier: number?): MiningDroneTierDef
	if equippedTier and equippedTier >= 1 then
		return MiningConfig.GetDroneTierByNumber(equippedTier)
	end
	local cond = math.max(0, math.floor(condenserLevel or 0))
	local dim = math.max(1, math.floor(dimension or 1))
	local best = DRONE_TIERS[1]
	for _, tier in ipairs(DRONE_TIERS) do
		if cond >= tier.UnlockCondenser or dim >= tier.UnlockDimension then
			best = tier
		end
	end
	return best
end

function MiningConfig.GetNextDroneTier(currentTier: number): MiningDroneTierDef?
	return DRONE_TIERS[currentTier + 1]
end

function MiningConfig.CalculatePlayerDPS(
	condenserLevel: number?,
	dimension: number?,
	_legacyRebirths: number?,
	isOverclock: boolean?,
	isFever: boolean?,
	droneUpgradeLevel: number?,
	equippedTier: number?
): (number, number, MiningDroneTierDef)
	local tier = MiningConfig.GetDroneTier(condenserLevel, dimension, equippedTier)
	local d = math.max(1, math.floor(dimension or 1))
	local dimBonusMult = 1 + math.min(0.40, math.floor((d - 1) / 3) * 0.08)
	local upgMult = MiningConfig.GetDroneUpgradeMultiplier(droneUpgradeLevel)
	local autoDPS = tier.BaseDPS * dimBonusMult * upgMult
	if isOverclock then
		autoDPS *= MiningConfig.OVERCLOCK_MULT
	end
	if isFever then
		autoDPS *= MiningConfig.FEVER_MULT
	end
	local critDPS = autoDPS * MiningConfig.CRIT_MULT
	return math.floor(autoDPS + 0.5), math.floor(critDPS + 0.5), tier
end

function MiningConfig.GetBreakableTiers(): { [string]: BreakableTierDef }
	return BREAKABLE_TIERS
end

function MiningConfig.GetBreakableTier(id: string): BreakableTierDef?
	return BREAKABLE_TIERS[id]
end

function MiningConfig.ComputeCoopMeteorHP(combinedServerDPS: number): number
	local raw = math.floor(math.max(0, combinedServerDPS) * MiningConfig.COOP_HP_SECONDS)
	return math.clamp(raw, MiningConfig.COOP_HP_MIN, MiningConfig.COOP_HP_MAX)
end

return table.freeze(MiningConfig)
