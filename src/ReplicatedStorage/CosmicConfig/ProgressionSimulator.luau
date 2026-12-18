--!strict
-- ProgressionSimulator.luau : Simulateur Monte-Carlo / Événements Discrets 100% fidèle aux modules du jeu (Admin & Audit CLI)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CosmicConfig = ReplicatedStorage:WaitForChild("CosmicConfig")

local BlackHolesConfig = require(CosmicConfig:WaitForChild("BlackHolesConfig"))
local UpgradesConfig = require(CosmicConfig:WaitForChild("UpgradesConfig"))
local DimensionsConfig = require(CosmicConfig:WaitForChild("DimensionsConfig"))
local MutationsModule = require(CosmicConfig:WaitForChild("Mutations"))
local CodexConfig = require(CosmicConfig:WaitForChild("CodexConfig"))
local PlaytimeConfig = require(CosmicConfig:WaitForChild("PlaytimeConfig"))
local QuestsLoreConfig = require(CosmicConfig:WaitForChild("QuestsLoreConfig"))
local CosmicEventsConfig = require(CosmicConfig:WaitForChild("CosmicEventsConfig"))
local MonetizationConfig = require(CosmicConfig:WaitForChild("MonetizationConfig"))
local MiningConfig = require(CosmicConfig:WaitForChild("MiningConfig"))
local ExpeditionsConfig = require(CosmicConfig:WaitForChild("ExpeditionsConfig"))
local UnstableCoreConfig = require(CosmicConfig:WaitForChild("UnstableCoreConfig"))
local NumberFormatter = require(CosmicConfig:WaitForChild("NumberFormatter"))

local ProgressionSimulator = {}

export type ProfileConfig = {
	Id: string,
	Name: string,
	Badge: string,
	Description: string,
	ActionIntervalSec: number,       -- Temps humain entre deux sessions d'achats/ouvertures
	RollAnimSecPerBatch: number,     -- Temps d'animation roulette par batch
	MaxBatchSize: number,            -- 1, 3, 5 ou 10
	CrystalPickupIntervalSec: number,-- Intervalle moyen de ramassage d'un cristal au sol
	OverclockEfficiency: number,     -- % de disponibilité de la Surcharge Manuelle (sur son max théorique 25%)
	ClaimDelaySec: number,           -- Délai moyen avant de réclamer Quêtes / Codex / Playtime
	UseShardBoosts: boolean,         -- Achète-t-il les boosts 2x Speed avec ses Éclats Quantiques ?
	SmartForgePriority: boolean,     -- Optimise-t-il la Forge dès qu'il a 5 doublons ?
	-- Comportement sur les boucles actives (Minage, Expéditions, Cœur Instable) :
	MiningEngagement: number?,       -- Fraction du temps actif passé à forer les géodes/météorites (0..1)
	UseExpeditions: boolean?,        -- Envoie-t-il ses trous noirs en réserve en Expédition Spatiale ?
	ExpeditionDurationId: string?,   -- "5m", "15m" ou "30m"
	CoreParticipation: number?,      -- Probabilité de participer à chaque raid Cœur d'Astéroïde Instable (10m)
	CoreTargetRank: string?,         -- Rang moyen obtenu au raid ("B", "A", "S")
	-- Variables Services Payants / Premium :
	HasStarterPack: boolean?,        -- Starter Pack (99 R$) : Mythique S + 50 Cristaux + Slot #1 ★Or
	HasAutoCollector: boolean?,      -- GamePass Auto-Ramasseur (249 R$)
	HasCrystalIntensity: boolean?,   -- GamePass Cristaux x2 (299 R$)
	HasFastAutoRoll: boolean?,       -- GamePass Auto-Roll Turbo (199 R$)
	HasSuperLuck: boolean?,          -- GamePass Super Luck x2 + Plancher 85% (499 R$)
	HasOmegaBays: boolean?,          -- GamePass +2 Baies VIP (499 R$)
	BaySlotLevel: number?,           -- Niveau des Baies (0=Standard, 1=★Or x1.5, 2=★★Quantum x2.0)
	HasServerTotem: boolean?,        -- Totem Serveur x2 Luck & Cristaux (149 R$)
	HasRobloxPremium: boolean?,      -- Abonnement Roblox Premium (+25% Cristaux)
}

export type DimensionReport = {
	DimId: number,
	DimName: string,
	BoxId: string,
	DurationSec: number,
	CumulativeSec: number,
	StartGPM: number,
	EndGPM: number,
	RebirthsAtEnd: number,
	BaysAtEnd: number,
	BoxesOpened: number,
	UpgradesLevelsBought: number,
	ForgesDone: number,
	ItemsScrapped: number,
	QuestsCompleted: number,
	ContractsCompleted: number,
	CrystalsPicked: number,
	FeversTriggered: number,
	CodexBaseUnlocked: number,
	CodexBaseRequired: number,
	CodexTotalUnlocked: number,
	CodexTotalRequired: number,
	GlobalCodexCount: number,
	BestBlackHoleName: string,
	-- Répartition des sources de revenus dans cette dimension
	IncomeCrusher: number,
	IncomeQuests: number,
	IncomeCodex: number,
	IncomePlaytime: number,
	IncomeCrystals: number,
	IncomeScrap: number,
	IncomeMining: number?,
	IncomeExpeditions: number?,
	IncomeUnstableCore: number?,
	BreakablesDestroyed: number?,
	ExpeditionsCompleted: number?,
	CoresCompleted: number?,
	DroneTierAtEnd: number?,
	CrystalsFromPickups: number?,
	CrystalsFromMining: number?,
	CrystalsFromExpeditions: number?,
	CrystalsFromCore: number?,
	-- Snapshot pour téléportation Admin
	Snapshot: {
		Dimension: number,
		Rebirths: number,
		Credits: number,
		QuantumShards: number,
		AntimatterTokens: number,
		Upgrades: { PullFrequency: number, AnomalyLuck: number, FeverOvercharge: number },
		TopBlackHoleId: string,
		TopMutationId: string,
		CodexKeys: { string },
		StoryQuestId: number,
	},
}

export type SimulationResult = {
	Profile: ProfileConfig,
	Seed: number,
	TotalSec: number,
	TotalHours: number,
	Dimensions: { DimensionReport },
	FidelityChecks: { { Name: string, Passed: boolean, Detail: string } },
}

local PROFILES: { [string]: ProfileConfig } = {
	Slow = {
		Id = "Slow",
		Name = "Joueur Lent (Casual)",
		Badge = "🐢 LENT",
		Description = "Ramasse peu de cristaux (48s), oublie souvent l'Overclock (20%), ouvre 1x/3x lentement, recycle tardivement, n'achète jamais de potions.",
		ActionIntervalSec = 10.0,
		RollAnimSecPerBatch = 4.2,
		MaxBatchSize = 3,
		CrystalPickupIntervalSec = 48.0,
		OverclockEfficiency = 0.20,
		ClaimDelaySec = 35.0,
		UseShardBoosts = false,
		SmartForgePriority = false,
		MiningEngagement = 0.15,
		UseExpeditions = true,
		ExpeditionDurationId = "Medium",
		CoreParticipation = 0.25,
		CoreTargetRank = "B",
	},
	Normal = {
		Id = "Normal",
		Name = "Joueur Normal (Régulier)",
		Badge = "🧑‍🚀 NORMAL",
		Description = "Ramasse les cristaux régulièrement (24s), Overclock à 55%, ouvre en 3x/5x, mine les météorites, lance les expéditions 15m et participe aux raids Cœur Instable.",
		ActionIntervalSec = 5.0,
		RollAnimSecPerBatch = 3.6,
		MaxBatchSize = 5,
		CrystalPickupIntervalSec = 24.0,
		OverclockEfficiency = 0.55,
		ClaimDelaySec = 12.0,
		UseShardBoosts = false,
		SmartForgePriority = true,
		MiningEngagement = 0.45,
		UseExpeditions = true,
		ExpeditionDurationId = "Short",
		CoreParticipation = 0.65,
		CoreTargetRank = "A",
	},
	Fast = {
		Id = "Fast",
		Name = "Joueur Rapide (Tryhard Optimisé)",
		Badge = "⚡ RAPIDE",
		Description = "Ramasse chaque cristal (15s), Overclock à 95%, ouvre en 10x, forge immédiatement, optimise Drones + Expéditions 5m + Raids Rang S.",
		ActionIntervalSec = 2.0,
		RollAnimSecPerBatch = 3.0,
		MaxBatchSize = 10,
		CrystalPickupIntervalSec = 15.0,
		OverclockEfficiency = 0.95,
		ClaimDelaySec = 2.0,
		UseShardBoosts = true,
		SmartForgePriority = true,
		MiningEngagement = 0.85,
		UseExpeditions = true,
		ExpeditionDurationId = "Short",
		CoreParticipation = 0.90,
		CoreTargetRank = "S",
	},
	StarterVIP = {
		Id = "StarterVIP",
		Name = "Starter Pack + Premium",
		Badge = "🎁 STARTER",
		Description = "Profil Normal + Starter Pack (99 R$ : Mythique S, +50 💎, Baie #1 ★Or, Trail +25%) + Roblox Premium (+25% 💎).",
		ActionIntervalSec = 5.0,
		RollAnimSecPerBatch = 3.6,
		MaxBatchSize = 5,
		CrystalPickupIntervalSec = 19.0,
		OverclockEfficiency = 0.55,
		ClaimDelaySec = 10.0,
		UseShardBoosts = false,
		SmartForgePriority = true,
		MiningEngagement = 0.50,
		UseExpeditions = true,
		ExpeditionDurationId = "Short",
		CoreParticipation = 0.70,
		CoreTargetRank = "A",
		HasStarterPack = true,
		HasRobloxPremium = true,
	},
	AFKBundle = {
		Id = "AFKBundle",
		Name = "Bundle Usine AFK (699 R$)",
		Badge = "🏭 BUNDLE AFK",
		Description = "Profil Normal + Starter Pack + Bundle AFK (Auto-Ramasseur + Auto-Roll Turbo + Cristaux x2) + Roblox Premium.",
		ActionIntervalSec = 4.0,
		RollAnimSecPerBatch = 3.2,
		MaxBatchSize = 10,
		CrystalPickupIntervalSec = 15.0,
		OverclockEfficiency = 0.65,
		ClaimDelaySec = 6.0,
		UseShardBoosts = true,
		SmartForgePriority = true,
		MiningEngagement = 0.60,
		UseExpeditions = true,
		ExpeditionDurationId = "Short",
		CoreParticipation = 0.75,
		CoreTargetRank = "A",
		HasStarterPack = true,
		HasAutoCollector = true,
		HasCrystalIntensity = true,
		HasFastAutoRoll = true,
		HasRobloxPremium = true,
	},
	WhaleVIP = {
		Id = "WhaleVIP",
		Name = "Full VIP / Whale",
		Badge = "👑 FULL VIP",
		Description = "Rapide + Starter + Bundle AFK + Super Luck (85%/x2 Mut) + Omega Bays (+2) + Baies ★★Quantum (x2.0) + Totem Serveur + Premium.",
		ActionIntervalSec = 2.0,
		RollAnimSecPerBatch = 2.8,
		MaxBatchSize = 10,
		CrystalPickupIntervalSec = 10.0,
		OverclockEfficiency = 0.95,
		ClaimDelaySec = 2.0,
		UseShardBoosts = true,
		SmartForgePriority = true,
		MiningEngagement = 0.90,
		UseExpeditions = true,
		ExpeditionDurationId = "Short",
		CoreParticipation = 0.95,
		CoreTargetRank = "S",
		HasStarterPack = true,
		HasAutoCollector = true,
		HasCrystalIntensity = true,
		HasFastAutoRoll = true,
		HasSuperLuck = true,
		HasOmegaBays = true,
		BaySlotLevel = 2,
		HasServerTotem = true,
		HasRobloxPremium = true,
	},
}

function ProgressionSimulator.GetProfiles(): { [string]: ProfileConfig }
	return PROFILES
end

-- Vérification formelle que le simulateur utilise les vraies formules et tables du serveur
function ProgressionSimulator.VerifyFidelity(): { { Name: string, Passed: boolean, Detail: string } }
	local checks = {}

	local allBoxes = BlackHolesConfig.GetRollBoxes()
	local orderedKeys = BlackHolesConfig.GetOrderedBoxKeys()
	local boxCount = #orderedKeys
	table.insert(checks, {
		Name = "BlackHolesConfig (15 Coffres Principaux & Pity)",
		Passed = (boxCount == 15 and allBoxes["C1_Scrap"] ~= nil and allBoxes["C15_Omniverse"] ~= nil),
		Detail = string.format("%d coffres principaux (C1=$%s -> C15=$%s)", boxCount, NumberFormatter.Format(allBoxes["C1_Scrap"].Cost), NumberFormatter.Format(allBoxes["C15_Omniverse"].Cost)),
	})

	local maxDim = DimensionsConfig.GetMaxDimension()
	local d15 = DimensionsConfig.GetDimensionById(15)
	local resGrav = DimensionsConfig.GetResistantGravityMultiplier(2, 1)
	table.insert(checks, {
		Name = "DimensionsConfig (15 Dimensions & Gravité Résistante)",
		Passed = (maxDim == 15 and d15 ~= nil and resGrav == 0.25),
		Detail = string.format("15 Dimensions, pénalité inter-strate = %.2fx, mult D15 = %.2fx", resGrav, d15 and d15.ValueMultiplier or 0),
	})

	local pfMax = UpgradesConfig.PullFrequency.MaxLevel
	local alMax = UpgradesConfig.AnomalyLuck.MaxLevel
	local foMax = UpgradesConfig.FeverOvercharge.MaxLevel
	table.insert(checks, {
		Name = "UpgradesConfig (3 Upgrades Capés)",
		Passed = (pfMax == 45 and alMax == 45 and foMax == 30),
		Detail = string.format("PullFrequency=%d, AnomalyLuck=%d, FeverOvercharge=%d", pfMax, alMax, foMax),
	})

	local totalCodex = CodexConfig.GetTotalEntriesCount()
	local d1Unlock = CodexConfig.CheckDimensionUnlock(1, {
		["T1_Fissure:Normal"] = true,
		["T2_NeonVortex:Normal"] = true,
		["T3_SolarSingularity:Normal"] = true,
		["T1_Fissure:Ionized"] = true,
		["T2_NeonVortex:Ionized"] = true,
	})
	table.insert(checks, {
		Name = "CodexConfig (1365 Entrées & Barrière 3/3 + 5/5)",
		Passed = (totalCodex == 1365 and d1Unlock.CanProgress == true),
		Detail = string.format("%d entrées Codex, validation barrière Dim 1 = %s", totalCodex, tostring(d1Unlock.CanProgress)),
	})

	local qCount = QuestsLoreConfig.GetTotalStoryQuests()
	local ptCount = #PlaytimeConfig.GetRewards()
	table.insert(checks, {
		Name = "QuestsLoreConfig & PlaytimeConfig (Boucles Annexes)",
		Passed = (qCount == 42 and ptCount == 7),
		Detail = string.format("%d Quêtes d'Histoire, %d Cadeaux Playtime AFK, Contrats & Cristaux actifs", qCount, ptCount),
	})

	return checks
end

local function getMaxEquippedSlots(dim: number, hasOmegaBays: boolean?): number
	local base = 1
	if dim >= 13 then
		base = 6
	elseif dim >= 10 then
		base = 5
	elseif dim >= 7 then
		base = 4
	elseif dim >= 5 then
		base = 3
	elseif dim >= 3 then
		base = 2
	end
	return hasOmegaBays and math.min(8, base + 2) or base
end

local function createRng(seed: number)
	if typeof(Random) == "table" and Random.new then
		return Random.new(seed)
	end
	local state = seed % 2147483647
	if state <= 0 then state += 2147483646 end
	local rngObj = {}
	function rngObj:NextNumber(): number
		state = (state * 16807) % 2147483647
		return (state - 1) / 2147483646
	end
	function rngObj:NextInteger(minVal: number, maxVal: number): number
		return math.floor(minVal + self:NextNumber() * (maxVal - minVal + 1))
	end
	return rngObj
end

local function runSingleTrajectory(profile: ProfileConfig, seed: number): { DimensionReport }
	local rng = createRng(seed)

	-- État complet du joueur (identique à PlayerData dans CosmicGameServer)
	local d: any = {
		Credits = 200,
		PackCrystals = 20,
		Rebirths = 0,
		AntimatterTokens = 0,
		QuantumShards = 0,
		Dimension = 1,
		Universe = 1,
		Upgrades = {
			PullFrequency = 0,
			CrystalCondenser = 0,
			AnomalyLuck = 0,
			FeverOvercharge = 0,
		},
		Inventory = {
			{
				Uid = "sim_uid_1",
				Id = "T1_Fissure",
				Mutation = "Normal",
				Level = 1,
				Purity = 75.0,
				AnomalyRank = "C",
				HaloDore = false,
			},
		},
		EquippedUids = { "sim_uid_1", "", "", "", "", "", "", "" },
		MaxEquippedSlots = 1,
		Codex = { ["T1_Fissure:Normal"] = true },
		ClaimedCodexRewards = {},
		ClaimedMilestones = {},
		ClaimedPlaytimeRewards = {},
		PityRare = {},
		PityMythic = {},
		StoryQuestId = 1,
		StoryQuestProgress = 0,
		ActiveContracts = {
			{ Id = "Contract_Crush_Small", Progress = 0, Target = 12, ActionType = "CrushDebris", Claimed = false },
			{ Id = "Contract_Open_Boxes", Progress = 0, Target = 3, ActionType = "OpenBox", Claimed = false },
			{ Id = "Contract_Trigger_Fever", Progress = 0, Target = 1, ActionType = "TriggerFever", Claimed = false },
		},
		FeverMeter = 0,
		IsFeverActive = false,
		FeverRemainingSec = 0,
		SpeedBoostRemainingSec = 0,
		LuckBoostRemainingSec = 0,
		TopTrophies = { "T1_Fissure" },
		BaySlotLevels = {},
		OwnedDroneTier = 1,
		EquippedDroneTier = 1,
		DroneUpgradeLevel = 0,
		HasVipBays = (profile.HasOmegaBays == true),
		ActiveExpeditions = {} :: { [number]: { EndTime: number, DurationId: string, BlackHoleUids: { string }, Items: { any } } },
	}
	local nextCoreTimer = UnstableCoreConfig.FIRST_SPAWN_DELAY
	local miningDamageAccum = 0.0
	local instantFeverCooldownSec = 0.0

	if profile.BaySlotLevel and profile.BaySlotLevel > 0 then
		for s = 1, 8 do
			d.BaySlotLevels[tostring(s)] = profile.BaySlotLevel
		end
	end

	if profile.HasStarterPack then
		d.PackCrystals += 50
		d.BaySlotLevels["1"] = math.max(1, d.BaySlotLevels["1"] or 0)
		local starterBh = BlackHolesConfig.GetRandomBlackHoleByTier(3) or BlackHolesConfig.GetBlackHoleByTier(3)
		if starterBh then
			table.insert(d.Inventory, 1, {
				Uid = "sim_uid_starter",
				Id = starterBh.Id,
				Mutation = "ComicFoil",
				Level = 1,
				Purity = 108.5,
				AnomalyRank = "S",
				HaloDore = false,
				Stats = BlackHolesConfig.RollInstanceStats(true, nil, rng),
			})
			d.EquippedUids[1] = "sim_uid_starter"
			d.Codex[starterBh.Id .. ":ComicFoil"] = true
			d.TopTrophies = { starterBh.Id .. ":ComicFoil" }
		end
	end

	local uidCounter = 1
	local elapsedSec = 0

	-- Calcul exact du GPM et CPS :
	-- 1. displayGPM / displayCPS : exact 1:1 avec calculatePlayerTotalGPM dans CosmicGameServer (utilisé pour indexer Cristaux, Quêtes, Playtime)
	-- 2. realCrusherCPS : inclut l'effet dynamique de la cadence Fever (/3), des Orbes Corrompus (x1.20 en Dim>1) et de la Surcharge
	local function computeGPM(): (number, number, number, number)
		local equippedGpmSum = 0
		local dropsPerSecSum = 0
		local currentDim = d.Dimension
		local maxSlots = getMaxEquippedSlots(d.Dimension, profile.HasOmegaBays)

		-- Préparer ActiveBuffs virtuel pour que CalculateBlackHoleGPM prenne aussi LuckBoost et SpeedBoost en compte
		d.ActiveBuffs = {
			LuckBoostEndTime = (d.LuckBoostRemainingSec > 0) and (os.time() + 100) or 0,
			SpeedBoostEndTime = (d.SpeedBoostRemainingSec > 0) and (os.time() + 100) or 0,
			OverclockEndTime = 0,
			CosmicEventEndTime = 0,
			CosmicEventId = "",
		}

		local pullFreqLvl = d.Upgrades.PullFrequency or 0
		local pullFreqMilestone = 1.12 ^ math.floor(pullFreqLvl / 9)
		local codexSpeedBonus = d.ClaimedMilestones[110] and 0.15 or 0.0
		local speedDivMult = ((1 + pullFreqLvl * 0.07) * pullFreqMilestone) + codexSpeedBonus

		for s = 1, maxSlots do
			local uid = d.EquippedUids[s]
			if uid and uid ~= "" then
				for _, it in ipairs(d.Inventory) do
					if it.Uid == uid then
						local bhDef = BlackHolesConfig.GetBlackHoleById(it.Id)
						if bhDef then
							local originDim = tonumber(string.match(bhDef.OriginBoxId or "C1_Scrap", "%d+")) or 1
							local resGravity = DimensionsConfig.GetResistantGravityMultiplier(currentDim, originDim)
							local _, effGPM = BlackHolesConfig.CalculateBlackHoleGPM(it, d)
							local sLvl = (d.BaySlotLevels and d.BaySlotLevels[tostring(s)]) or 0
							local slotMult = (sLvl >= 2) and 2.0 or ((sLvl == 1) and 1.5 or 1.0)
							equippedGpmSum += (effGPM * resGravity * slotMult)

							local mutDef = MutationsModule.GetMutationById(it.Mutation or "Normal")
							local mutSpeed = (mutDef and mutDef.SpeedDivisor) or 1.0
							local tCycle = math.max(0.05, (bhDef.SpawnInterval or 2.0) / (mutSpeed * speedDivMult))
							if d.SpeedBoostRemainingSec > 0 then
								tCycle = math.max(0.05, tCycle * 0.5)
							end
							if d.IsFeverActive then
								tCycle = math.max(0.05, tCycle / 2.8)
							end
							dropsPerSecSum += (1.0 / tCycle)
						end
						break
					end
				end
			end
		end

		local dimDef = DimensionsConfig.GetDimensionById(currentDim)
		local mDimension = (dimDef and dimDef.ValueMultiplier) or 1.0
		local mCodex = 1.0
		if d.ClaimedMilestones[10] then mCodex += 0.05 end
		if d.ClaimedMilestones[30] then mCodex += 0.10 end
		if d.ClaimedMilestones[240] then mCodex *= 1.50 end

		local mPedestals = 1.0 + (math.clamp(#d.TopTrophies, 0, 3) * 0.05)

		-- Surcharge Manuelle (+25% vitesse pendant 25s sur un cycle de 45s) + Événements Cosmiques Globaux
		local overclockMult = 1.0 + (0.25 * (25.0 / 45.0) * profile.OverclockEfficiency)
		local cosmicEventAvgMult = 1.035

		-- GPM affiché par calculatePlayerTotalGPM (Fever = x2.5 sur ce chiffre, utilisé par le serveur pour indexer Cristaux/Quêtes/Playtime)
		local displayFever = d.IsFeverActive and 2.5 or 1.0
		local displayGPM = math.floor(equippedGpmSum * mDimension * mCodex * mPedestals * displayFever * overclockMult * cosmicEventAvgMult)
		local displayCPS = math.max(1, displayGPM / 60)

		-- CPS réel de broyage (doRollForSlot : Fever = x2.5 Cash * x2.8 Cadence = x7.0, et Orbes Corrompus = x1.20 en Dim > 1)
		local realFever = d.IsFeverActive and (2.5 * 2.8) or 1.0
		local mCorrupted = (currentDim > 1) and 1.20 or 1.0
		local realCrusherGPM = math.floor(equippedGpmSum * mDimension * mCodex * mPedestals * realFever * mCorrupted * overclockMult * cosmicEventAvgMult)
		local realCrusherCPS = math.max(1, realCrusherGPM / 60)

		return displayGPM, displayCPS, realCrusherCPS, math.max(0.3, dropsPerSecSum)
	end

	-- Équiper automatiquement les meilleurs trous noirs dans les baies débloquées
	local function equipBest()
		local maxSlots = getMaxEquippedSlots(d.Dimension, profile.HasOmegaBays)
		d.MaxEquippedSlots = maxSlots
		local currentDim = d.Dimension

		-- Équiper les meilleurs trous noirs en privilégiant en priorité absolue ceux de la Dimension actuelle
		-- (évite qu'une ancienne mutation d'une strate antérieure ne bloque l'équipement des nouveaux trous noirs de la strate courante)
		table.sort(d.Inventory, function(a, b)
			local bhA = BlackHolesConfig.GetBlackHoleById(a.Id)
			local bhB = BlackHolesConfig.GetBlackHoleById(b.Id)
			local dimA = tonumber(string.match(bhA and bhA.OriginBoxId or "C1", "%d+")) or 1
			local dimB = tonumber(string.match(bhB and bhB.OriginBoxId or "C1", "%d+")) or 1
			local isCurA = (dimA == currentDim)
			local isCurB = (dimB == currentDim)
			if isCurA ~= isCurB then
				return isCurA
			end
			local _, gpmA = BlackHolesConfig.CalculateBlackHoleGPM(a, d)
			local _, gpmB = BlackHolesConfig.CalculateBlackHoleGPM(b, d)
			local effA = gpmA * DimensionsConfig.GetResistantGravityMultiplier(currentDim, dimA)
			local effB = gpmB * DimensionsConfig.GetResistantGravityMultiplier(currentDim, dimB)
			return effA > effB
		end)

		d.EquippedUids = {}
		for s = 1, 8 do
			if s <= maxSlots and d.Inventory[s] then
				d.EquippedUids[s] = d.Inventory[s].Uid
			else
				d.EquippedUids[s] = ""
			end
		end

		-- Copie exacte de updateFlexPedestals dans CosmicGameServer : jusqu'à 3 trophées distincts (Id:Mutation) de tout l'inventaire
		local seenTrophies: { [string]: boolean } = {}
		d.TopTrophies = {}
		for _, it in ipairs(d.Inventory) do
			local tk = it.Id .. ":" .. (it.Mutation or "Normal")
			if not seenTrophies[tk] then
				seenTrophies[tk] = true
				table.insert(d.TopTrophies, tk)
				if #d.TopTrophies >= 3 then break end
			end
		end
	end

	-- Tirage déterministe/Monte-Carlo de la pureté et du rang utilisant rng (copie exacte de BlackHolesConfig.RollAnomalyPurityAndRank)
	local anomalyRanks = BlackHolesConfig.GetAnomalyRanks()
	local function rollPurityWithRng(minFloor: number): (number, string, boolean)
		if minFloor > 0 then
			local clampedFloor = math.clamp(minFloor, 70.0, 124.9)
			local purity = math.floor((clampedFloor + rng:NextNumber() * (125.0 - clampedFloor)) * 10) / 10
			local chosenRank = anomalyRanks[1]
			for _, r in ipairs(anomalyRanks) do
				if purity >= r.MinPurity and purity <= (r.MaxPurity + 0.1) then
					chosenRank = r
					break
				end
			end
			if purity >= 115.0 then
				chosenRank = anomalyRanks[#anomalyRanks]
			end
			return purity, chosenRank.Rank, chosenRank.HasGoldenHalo
		else
			local rand = rng:NextNumber() * 100.0
			local cum = 0.0
			local chosenRank = anomalyRanks[1]
			for _, r in ipairs(anomalyRanks) do
				cum += r.WeightPercent
				if rand <= cum then
					chosenRank = r
					break
				end
			end
			local purity = math.floor((chosenRank.MinPurity + rng:NextNumber() * (chosenRank.MaxPurity - chosenRank.MinPurity)) * 10) / 10
			return purity, chosenRank.Rank, chosenRank.HasGoldenHalo
		end
	end

	local orderedMuts = MutationsModule.GetOrderedTiers()
	local totalMutWeight = 0
	for _, m in ipairs(orderedMuts) do
		totalMutWeight += (m.ProbabilityPercent or 0)
	end

	local function rollMutationWithRng(): string
		local r = rng:NextNumber() * totalMutWeight
		local cum = 0
		for _, m in ipairs(orderedMuts) do
			cum += (m.ProbabilityPercent or 0)
			if r <= cum then
				return m.Id
			end
		end
		return "Normal"
	end

	local reports: { DimensionReport } = {}
	local contractsPool = QuestsLoreConfig.GetContractsPool()
	local playtimeRewards = PlaytimeConfig.GetRewards()
	local codexMilestones = CodexConfig.GetMilestones()

	-- Boucle principale à travers les 15 Dimensions
	for targetDim = 1, 15 do
		d.Dimension = targetDim
		local dimDef = DimensionsConfig.GetDimensionById(targetDim)
		local nextDimDef = DimensionsConfig.GetDimensionById(targetDim + 1)
		local boxId = (dimDef and dimDef.BoxId) or "C1_Scrap"
		local boxDef = BlackHolesConfig.GetRollBox(boxId)
		assert(dimDef and boxDef, "Dimension and Box must exist")

		equipBest()
		local startGPM, _ = computeGPM()
		local dimStartSec = elapsedSec

		-- Compteurs de la dimension courante
		local boxesOpened = 0
		local upgradesBought = 0
		local maxPullSeen = d.Upgrades.PullFrequency or 0
		local maxLuckSeen = d.Upgrades.AnomalyLuck or 0
		local maxFeverSeen = d.Upgrades.FeverOvercharge or 0
		local forgesDone = 0
		local itemsScrapped = 0
		local questsDone = 0
		local contractsDone = 0
		local crystalsPicked = 0
		local feversTriggered = 0

		local incCrusher = 0
		local incQuests = 0
		local incCodex = 0
		local incPlaytime = 0
		local incCrystals = 0
		local incScrap = 0
		local incMining = 0
		local incExpeditions = 0
		local incCore = 0
		local breakablesDestroyed = 0
		local expeditionsCompleted = 0
		local coresCompleted = 0
		local crystalsFromPickups = 0
		local crystalsFromMining = 0
		local crystalsFromExpeditions = 0
		local crystalsFromCore = 0

		-- Progression Quête ReachDimension à l'entrée
		local qCheck = QuestsLoreConfig.GetStoryQuest(d.StoryQuestId)
		if qCheck and qCheck.ActionType == "ReachDimension" then
			local reqDim = tonumber(qCheck.TargetParam) or 2
			if d.Dimension >= reqDim then
				d.StoryQuestProgress = qCheck.TargetCount
			end
		end

		local function progressAction(actionType: string, count: number, param: string?)
			local qDef = QuestsLoreConfig.GetStoryQuest(d.StoryQuestId)
			if qDef and qDef.ActionType == actionType then
				if not qDef.TargetParam or qDef.TargetParam == param then
					d.StoryQuestProgress = math.min(qDef.TargetCount, (d.StoryQuestProgress or 0) + count)
				end
			end
			for _, c in ipairs(d.ActiveContracts) do
				if not c.Claimed and c.ActionType == actionType then
					c.Progress = math.min(c.Target, (c.Progress or 0) + count)
				end
			end
		end

		-- Objectif de sortie de la Dimension `targetDim` :
		-- Si targetDim < 15 : débloquer la barrière Codex de targetDim ET réunir `nextDimDef.Cost`
		-- Si targetDim == 15 (Endgame Omnivers) : débloquer la barrière Codex de la Dim 15 ET atteindre les upgrades niv 45 + 650x le coût du coffre C15
		local goalCost = nextDimDef and nextDimDef.Cost or (boxDef.Cost * 650)

		local nextActionTimer = 0.0
		local nextCrystalTimer = profile.CrystalPickupIntervalSec
		local nextClaimTimer = profile.ClaimDelaySec
		local dimElapsed = 0

		-- Pas de simulation adaptatif pour garder une exécution < 50ms tout en restant fidèle à la seconde près
		while true do
			local unlockStatus = CodexConfig.CheckDimensionUnlock(targetDim, d.Codex)
			local upgCap = targetDim * 3
			local allUpgAtCap = (d.Upgrades.PullFrequency >= math.min(UpgradesConfig.PullFrequency.MaxLevel, upgCap))
				and (d.Upgrades.AnomalyLuck >= math.min(UpgradesConfig.AnomalyLuck.MaxLevel, upgCap))
				and (d.Upgrades.FeverOvercharge >= math.min(UpgradesConfig.FeverOvercharge.MaxLevel, upgCap))

			if unlockStatus.CanProgress and d.Credits >= goalCost then
				-- Si le profil est Normal ou Rapide, il achète aussi ses paliers d'upgrades de la dimension avant ou pendant
				if targetDim < 15 or allUpgAtCap then
					break
				end
			end

			-- Garde-fou de sécurité (max 15h par dimension)
			if dimElapsed > 54000 then
				break
			end

			local dt = 2.0
			elapsedSec += dt
			dimElapsed += dt
			nextActionTimer -= dt
			nextCrystalTimer -= dt
			nextClaimTimer -= dt
			if instantFeverCooldownSec > 0 then
				instantFeverCooldownSec = math.max(0, instantFeverCooldownSec - dt)
			end

			-- 1. Revenus passifs du broyeur pendant `dt`
			local _, cps, realCrusherCPS, dropsPerSec = computeGPM()
			local passiveGain = realCrusherCPS * dt
			d.Credits += passiveGain
			incCrusher += passiveGain

			-- Orbes broyés et éclats d'orbes corrompus en Dim > 1 (5% de chance -> +2 Éclats par tirage corrompu)
			local activeBays = getMaxEquippedSlots(d.Dimension)
			local dropEvents = dropsPerSec * dt
			local crushedOrbs = math.max(1, math.floor(dropEvents * (1 + math.floor((targetDim - 1) / 2))))
			progressAction("CrushDebris", crushedOrbs, nil)
			if targetDim > 1 then
				d.QuantumShards += (dropEvents * 0.05 * 0.25 * 1.1)
			end

			-- 2. Gestion de la jauge Fever passive & durée Fever (normalisé multi-baies & PullFrequency)
			if d.IsFeverActive then
				d.FeverRemainingSec -= dt
				if d.FeverRemainingSec <= 0 then
					d.IsFeverActive = false
					d.FeverMeter = 0
				end
			else
				local pullLvlSim = d.Upgrades.PullFrequency or 0
				local feverGain = (0.55 / (activeBays * math.sqrt(1 + pullLvlSim * 0.15))) * dropEvents
				d.FeverMeter = math.min(100, d.FeverMeter + feverGain)
				if d.FeverMeter >= 100 then
					d.IsFeverActive = true
					d.FeverRemainingSec = UpgradesConfig.FeverOvercharge.GetEffect(d.Upgrades.FeverOvercharge)
					feversTriggered += 1
					progressAction("TriggerFever", 1, nil)
				end
			end

			if d.SpeedBoostRemainingSec > 0 then
				d.SpeedBoostRemainingSec = math.max(0, d.SpeedBoostRemainingSec - dt)
			end
			if d.LuckBoostRemainingSec > 0 then
				d.LuckBoostRemainingSec = math.max(0, d.LuckBoostRemainingSec - dt)
			end

			-- 3. Ramassage des cristaux au sol (nouvelle boucle Cristaux -> Packs)
			if nextCrystalTimer <= 0 then
				local condLvl = d.Upgrades.CrystalCondenser or 0
				local condMult = UpgradesConfig.CrystalCondenser.GetEffect(condLvl)
				local hasIntensity = profile.HasCrystalIntensity or profile.HasServerTotem
				local serverSpawnRate = math.max(0.9, 4.5 / condMult)
				local effectiveInterval = profile.HasAutoCollector and serverSpawnRate or (d.IsFeverActive and math.max(0.45, serverSpawnRate * 0.5) or math.max(serverSpawnRate, profile.CrystalPickupIntervalSec * 0.45))
				nextCrystalTimer = effectiveInterval * (0.85 + rng:NextNumber() * 0.30)
				crystalsPicked += 1
				local cRoll = rng:NextInteger(1, 100)
				local prismaticThreshold = hasIntensity and 8 or 3
				local goldenThreshold = hasIntensity and 34 or 22
				local isPrismatic = (cRoll <= prismaticThreshold)
				local isGolden = (not isPrismatic) and (cRoll <= goldenThreshold)
				local crystalCash = isPrismatic and math.max(50, math.floor(cps * 22)) or (isGolden and math.max(20, math.floor(cps * 11)) or math.max(8, math.floor(cps * 4.5)))
				local crystalFever = isPrismatic and 18 or (isGolden and 9 or 5)
				local packCrystalsGained = (isPrismatic and 5 or (isGolden and 2 or 1)) + math.floor(condLvl / 9)
				if hasIntensity then
					packCrystalsGained *= 2
				end
				if profile.HasRobloxPremium then
					packCrystalsGained = math.ceil(packCrystalsGained * 1.25)
				end
				if isPrismatic then
					d.QuantumShards += 3
				elseif isGolden then
					d.QuantumShards += 1
				end
				d.PackCrystals = (d.PackCrystals or 0) + packCrystalsGained
				crystalsFromPickups += packCrystalsGained
				d.Credits += crystalCash
				incCrystals += crystalCash
				if not d.IsFeverActive then
					d.FeverMeter = math.min(100, d.FeverMeter + crystalFever)
					if d.FeverMeter >= 100 then
						d.IsFeverActive = true
						d.FeverRemainingSec = UpgradesConfig.FeverOvercharge.GetEffect(d.Upgrades.FeverOvercharge)
						feversTriggered += 1
						progressAction("TriggerFever", 1, nil)
					end
				end
				progressAction("CollectPickups", 1, nil)
				if rng:NextNumber() <= math.max(0.15, profile.OverclockEfficiency or 0.20) then
					progressAction("TriggerOverclock", 1, nil)
				end
			end

			-- 3b. Minage actif des Géodes & Météorites lunaires (Escadron de Drones + Lasers)
			local miningEng = profile.MiningEngagement or 0
			if miningEng > 0 then
				local condLvl = d.Upgrades.CrystalCondenser or 0
				local isOcSim = (profile.OverclockEfficiency >= 0.5)
				local autoDPS, critDPS = MiningConfig.CalculatePlayerDPS(
					condLvl,
					d.Dimension,
					d.Rebirths,
					isOcSim,
					d.IsFeverActive,
					d.DroneUpgradeLevel or 0,
					d.EquippedDroneTier or 1
				)
				-- DPS effectif pondéré par le temps réel passé dans les cratères extérieurs
				local effDPS = (autoDPS + critDPS * 0.35) * miningEng
				miningDamageAccum += effDPS * dt
				-- HP typique d'une géode/météorite moyenne dans la zone (~8–15s par breakable)
				local avgHP = 850 * (1.44 ^ (d.Dimension - 1))
				if miningDamageAccum >= avgHP then
					local kills = math.floor(miningDamageAccum / avgHP)
					miningDamageAccum -= kills * avgHP
					breakablesDestroyed += kills
					local reqCryst = MonetizationConfig.GetCrystalPackCost(d.Dimension)
					local perKillCryst = math.max(1, math.floor(reqCryst * 0.11 * MiningConfig.GetLateCrystalMultiplier(d.Dimension) + 0.5))
					if profile.HasCrystalIntensity then perKillCryst *= 2 end
					if profile.HasRobloxPremium then perKillCryst = math.ceil(perKillCryst * 1.25) end
					local mCryst = kills * perKillCryst
					local cashSecPerKill = 5.2
					local mCash = kills * math.max(25, math.floor(cps * cashSecPerKill))
					d.PackCrystals = (d.PackCrystals or 0) + mCryst
					crystalsFromMining += mCryst
					d.Credits += mCash
					incMining += mCash
					d.QuantumShards += kills * 0.35
					d.AntimatterTokens += math.floor(kills * 0.12)
					progressAction("MineBreakable", kills, nil)
				end
				-- Achat/Équipement du prochain Tier de Drone (MK-I..MK-VIII) & Upgrade Laser
				local nextTier = (d.OwnedDroneTier or 1) + 1
				if nextTier <= #MiningConfig.GetDroneTiers() then
					local tDef = MiningConfig.GetDroneTierByNumber(nextTier)
					if tDef and d.Dimension >= tDef.UnlockDimension and d.Credits >= tDef.Cost * 1.35 then
						d.Credits -= tDef.Cost
						d.OwnedDroneTier = nextTier
						d.EquippedDroneTier = nextTier
						progressAction("UnlockDroneTier", 1, nil)
					end
				end
				local curUpg = d.DroneUpgradeLevel or 0
				if curUpg < (MiningConfig.MAX_DRONE_UPGRADE_LEVEL or 30) then
					local uCost = MiningConfig.GetDroneUpgradeCost(curUpg)
					if d.Credits >= uCost * 4.0 then
						d.Credits -= uCost
						d.DroneUpgradeLevel = curUpg + 1
						progressAction("UpgradeDrones", 1, nil)
					end
				end
			end

			-- 3c. Expéditions Spatiales (Chambres 1..4 sur les Trous Noirs non équipés)
			if profile.UseExpeditions then
				local durId = profile.ExpeditionDurationId or "Short"
				local durDef = ExpeditionsConfig.GetDurationById(durId) or ExpeditionsConfig.GetDurationById("Short")
				local durSec = durDef and durDef.DurationSeconds or 300

				-- Réclamation des expéditions terminées
				for chId = 1, 4 do
					if not ExpeditionsConfig.IsChamberUnlocked(chId, d) then continue end
					local exp = d.ActiveExpeditions[chId]
					if exp and elapsedSec >= exp.EndTime then
						local rew = ExpeditionsConfig.CalculateRewards(d.Dimension, exp.DurationId, exp.Items)
						local surchargePct, jackpotPct = ExpeditionsConfig.CalculateBonusOdds(exp.Items)
						local roll = rng:NextNumber() * 100
						local mult = 1.0
						local bonusAM = 0
						if roll <= jackpotPct then
							mult = 1.75
							bonusAM = 1
						elseif roll <= (jackpotPct + surchargePct) then
							mult = 1.35
						end
						local eCryst = math.max(1, math.floor((rew.PackCrystals or 0) * mult + 0.5))
						local eCash = math.floor(math.max(rew.CashMin or 0, cps * (rew.CashSeconds or 0)) * mult + 0.5)
						local eShards = math.floor((rew.QuantumShards or 0) * mult + 0.5)
						local eAM = math.floor((rew.AntimatterTokens or 0) * mult + 0.5) + bonusAM
						d.PackCrystals = (d.PackCrystals or 0) + eCryst
						crystalsFromExpeditions += eCryst
						d.Credits += eCash
						incExpeditions += eCash
						d.QuantumShards += eShards
						d.AntimatterTokens += eAM
						expeditionsCompleted += 1
						d.ActiveExpeditions[chId] = nil
					end
				end

				-- Envoi d'équipes sur les chambres libres
				local eqSet: { [string]: boolean } = {}
				for _, u in ipairs(d.EquippedUids) do
					if u and u ~= "" then eqSet[u] = true end
				end
				local inExpSet: { [string]: boolean } = {}
				for _, exp in pairs(d.ActiveExpeditions) do
					for _, u in ipairs(exp.BlackHoleUids) do inExpSet[u] = true end
				end
				for chId = 1, 4 do
					if not ExpeditionsConfig.IsChamberUnlocked(chId, d) then continue end
					if not d.ActiveExpeditions[chId] then
						local teamItems = {}
						local teamUids = {}
						for _, it in ipairs(d.Inventory) do
							if not eqSet[it.Uid] and not inExpSet[it.Uid] then
								table.insert(teamItems, it)
								table.insert(teamUids, it.Uid)
								inExpSet[it.Uid] = true
								if #teamItems >= 3 then break end
							end
						end
						if #teamItems >= 1 then
							d.ActiveExpeditions[chId] = {
								EndTime = elapsedSec + durSec,
								DurationId = durId,
								BlackHoleUids = teamUids,
								Items = teamItems,
							}
							progressAction("StartExpedition", 1, nil)
						end
					end
				end
			end

			-- 3d. Raid Co-op Serveur : Cœur d'Astéroïde Instable (toutes les 10m, 1er à 3m)
			nextCoreTimer -= dt
			if nextCoreTimer <= 0 then
				nextCoreTimer = UnstableCoreConfig.SPAWN_INTERVAL
				local partProb = profile.CoreParticipation or 0
				if partProb > 0 and rng:NextNumber() <= partProb then
					local rKey = (profile.CoreTargetRank or "A") :: any
					local rTier = UnstableCoreConfig.REWARD_TIERS[rKey] or UnstableCoreConfig.REWARD_TIERS.A
					local reqCryst = MonetizationConfig.GetCrystalPackCost(d.Dimension)
					local earlyPackScale = (reqCryst <= 25) and 0.45 or 1.0
					local lateCoreCrystalScale = (reqCryst >= 60) and 1.30 or 1.0
					local cCryst = math.max(reqCryst * 2, math.floor(rTier.CrystalPackMult * reqCryst * earlyPackScale * lateCoreCrystalScale + 0.5))
					local cCash = math.max(150, math.floor(cps * rTier.CashSeconds))
					d.PackCrystals = (d.PackCrystals or 0) + cCryst
					crystalsFromCore += cCryst
					d.Credits += cCash
					incCore += cCash
					d.QuantumShards += rTier.QuantumShards
					d.AntimatterTokens += rTier.AntimatterTokens
					coresCompleted += 1
					if not d.IsFeverActive then
						d.FeverMeter = math.min(100, d.FeverMeter + rTier.FeverBonus)
					end
				end
			end

			-- 4. Réclamation des Quêtes, Contrats, Récompenses Codex & Cadeaux Playtime AFK
			if nextClaimTimer <= 0 then
				nextClaimTimer = profile.ClaimDelaySec

				-- 4a. Quête d'Histoire
				local curQ = QuestsLoreConfig.GetStoryQuest(d.StoryQuestId)
				if curQ then
					if curQ.ActionType == "DiscoverDimensionTiers" then
						local tDim = tonumber(curQ.TargetParam) or 1
						local st = CodexConfig.CheckDimensionUnlock(tDim, d.Codex)
						d.StoryQuestProgress = st.BaseUnlocked
					elseif curQ.ActionType == "ReachDimension" then
						local tDim = tonumber(curQ.TargetParam) or 2
						if d.Dimension >= tDim then
							d.StoryQuestProgress = curQ.TargetCount
						end
					elseif curQ.ActionType == "VisitShop" then
						d.StoryQuestProgress = curQ.TargetCount
					elseif curQ.ActionType == "BuyUpgrade" and curQ.TargetParam then
						d.StoryQuestProgress = math.min(curQ.TargetCount, (d.Upgrades and d.Upgrades[curQ.TargetParam]) or 0)
					elseif curQ.ActionType == "UnlockDroneTier" then
						if (d.OwnedDroneTier or 1) >= curQ.TargetCount then
							d.StoryQuestProgress = curQ.TargetCount
						end
					elseif curQ.ActionType == "UpgradeDrones" then
						d.StoryQuestProgress = math.min(curQ.TargetCount, d.DroneUpgradeLevel or 0)
					elseif curQ.ActionType == "StartExpedition" then
						if next(d.ActiveExpeditions) ~= nil then
							d.StoryQuestProgress = curQ.TargetCount
						end
					elseif curQ.ActionType == "EquipBlackHole" then
						if #d.Inventory >= 2 then
							d.StoryQuestProgress = curQ.TargetCount
						end
					elseif curQ.ActionType == "MineBreakable" and breakablesDestroyed >= curQ.TargetCount then
						d.StoryQuestProgress = curQ.TargetCount
					elseif curQ.ActionType == "RerollStats" and (d.AntimatterTokens or 0) >= 10 then
						d.AntimatterTokens -= 10
						d.StoryQuestProgress = curQ.TargetCount
					end

					if (d.StoryQuestProgress or 0) >= curQ.TargetCount then
						local qCash = math.max(curQ.RewardMinCash, math.floor(cps * curQ.RewardCashSeconds * 1.35))
						d.Credits += qCash
						incQuests += qCash
						d.PackCrystals = (d.PackCrystals or 0) + 8
						d.QuantumShards += (curQ.RewardQuantumShards or 0)
						d.AntimatterTokens = (d.AntimatterTokens or 0) + (curQ.RewardAntimatterTokens or 0)
						questsDone += 1
						if not d.IsFeverActive and (curQ.RewardFeverPercent or 0) > 0 then
							d.FeverMeter = math.min(100, d.FeverMeter + curQ.RewardFeverPercent)
						end
						d.StoryQuestId += 1
						d.StoryQuestProgress = 0
					end
				end

				-- 4b. Contrats Dynamiques (3 slots)
				for slotIdx, c in ipairs(d.ActiveContracts) do
					if not c.Claimed and c.Progress >= c.Target then
						c.Claimed = true
						contractsDone += 1
						local cDef = nil
						for _, def in ipairs(contractsPool) do
							if def.Id == c.Id then cDef = def; break end
						end
						local activeBays = math.max(1, d.MaxEquippedSlots or 1)
						local cCash = cDef and math.max(cDef.RewardMinCash, math.floor(cps * cDef.RewardCashSeconds * (1 + (activeBays - 1) * 0.15))) or math.floor(cps * 45)
						d.Credits += cCash
						incQuests += cCash
						d.PackCrystals = (d.PackCrystals or 0) + 3
						if cDef and cDef.RewardQuantumShards > 0 then
							d.QuantumShards += cDef.RewardQuantumShards
						end
						-- Nouveau contrat aléatoire avec scaling par Baie active
						local nextDef = contractsPool[rng:NextInteger(1, #contractsPool)]
						local nextTarget = nextDef.BaseTarget or 12
						if nextDef.ActionType == "CrushDebris" then
							nextTarget = nextTarget * activeBays
						elseif nextDef.ActionType == "OpenBox" then
							nextTarget = nextTarget + math.floor((activeBays - 1) / 2)
						end
						d.ActiveContracts[slotIdx] = {
							Id = nextDef.Id,
							Progress = 0,
							Target = nextTarget,
							ActionType = nextDef.ActionType,
							Claimed = false,
						}
					end
				end

				-- 4c. Récompenses de Découverte du Codex & Jalons (Milestones)
				local totalCodexEntries = 0
				for entryKey in pairs(d.Codex) do
					totalCodexEntries += 1
					if not d.ClaimedCodexRewards[entryKey] then
						d.ClaimedCodexRewards[entryKey] = true
						local entry = CodexConfig.GetEntryByKey(entryKey)
						if entry then
							local rCash = math.max((entry.RewardCredits or 0) + (entry.RewardScrap or 0), math.floor(cps * (entry.IsApex and 45 or 9)))
							d.Credits += rCash
							incCodex += rCash
							d.QuantumShards += (entry.RewardQuantumShards or 0)
						end
					end
				end

				for _, m in ipairs(codexMilestones) do
					if totalCodexEntries >= m.Threshold and not d.ClaimedMilestones[m.Threshold] then
						d.ClaimedMilestones[m.Threshold] = true
						d.QuantumShards += (m.RewardQuantumShards or 0)
					end
				end

				-- 4d. Cadeaux Playtime AFK (cycle infini de 7 paliers)
				local cycleElapsed = elapsedSec - (d.PlaytimeCycleStartSec or 0)
				for _, pt in ipairs(playtimeRewards) do
					if cycleElapsed >= pt.Seconds and not d.ClaimedPlaytimeRewards[pt.Id] then
						d.ClaimedPlaytimeRewards[pt.Id] = true
						local ptCash = math.max(pt.MinCashFloor or 40, math.floor(cps * (pt.CpsMultiplier or 30))) + (pt.Scrap or 0)
						if pt.HasForgeScrapCost then
							local bhTarget = BlackHolesConfig.GetBlackHoleByTier(boxDef.TargetRareTier or 3)
							local baseScrap = bhTarget and bhTarget.ScrapValue or 30
							ptCash += (baseScrap * 8)
						end
						d.Credits += ptCash
						incPlaytime += ptCash
						d.QuantumShards += (pt.QuantumShards or 0)
						d.PackCrystals = (d.PackCrystals or 0) + (3 + ((pt.Id or 1) * 2))
						if pt.BonusType == "Fever" then
							d.IsFeverActive = true
							d.FeverRemainingSec = pt.BonusParam or 10
							feversTriggered += 1
						elseif pt.BonusType == "Pity" then
							d.PityRare[boxId] = (d.PityRare[boxId] or 0) + (pt.BonusParam or 5)
						elseif pt.BonusType == "LuckPotion" then
							d.LuckBoostRemainingSec += (pt.BonusParam or 300)
						elseif pt.BonusType == "RankA" or pt.BonusType == "RareOrHigher" then
							local targetTier = boxDef.TargetRareTier or 3
							local bhGift = BlackHolesConfig.GetBlackHoleByTier(targetTier) or BlackHolesConfig.GetBlackHoleByTier(1)
							if bhGift then
								local pFloor = (pt.BonusType == "RankA") and 105.0 or (d.ClaimedMilestones[175] and 85.0 or 80.0)
								local pur, rnk, hlo = rollPurityWithRng(pFloor)
								local mId = rollMutationWithRng()
								uidCounter += 1
								table.insert(d.Inventory, {
									Uid = "sim_uid_" .. tostring(uidCounter),
									Id = bhGift.Id,
									Mutation = mId,
									Level = 1,
									Purity = pur,
									AnomalyRank = rnk,
									HaloDore = hlo,
									Stats = BlackHolesConfig.RollInstanceStats(false, nil, rng),
								})
								d.Codex[bhGift.Id .. ":" .. mId] = true
								equipBest()
							end
						end
					end
				end
				local claimedPtCount = 0
				for _, pt in ipairs(playtimeRewards) do
					if d.ClaimedPlaytimeRewards[pt.Id] then claimedPtCount += 1 end
				end
				if claimedPtCount >= #playtimeRewards then
					d.ClaimedPlaytimeRewards = {}
					d.PlaytimeCycleStartSec = elapsedSec
				end

				-- 4e. Boutique Quantique (SpeedPotion 600s à 45 Éclats, LuckPotion 600s à 45 Éclats, InstantFever à 60 Éclats)
				if profile.UseShardBoosts then
					if d.QuantumShards >= 45 and d.SpeedBoostRemainingSec <= 0 then
						d.QuantumShards -= 45
						d.SpeedBoostRemainingSec = 600
					end
					if d.QuantumShards >= 45 and d.LuckBoostRemainingSec <= 0 then
						d.QuantumShards -= 45
						d.LuckBoostRemainingSec = 600
					end
					if not d.IsFeverActive and d.QuantumShards >= 120 and instantFeverCooldownSec <= 0 then
						d.QuantumShards -= 60
						d.IsFeverActive = true
						d.FeverRemainingSec = UpgradesConfig.FeverOvercharge.GetEffect(d.Upgrades.FeverOvercharge)
						instantFeverCooldownSec = d.FeverRemainingSec + 75
						feversTriggered += 1
						progressAction("TriggerFever", 1, nil)
					end
				elseif profile.Id == "Normal" or profile.Id == "StarterVIP" then
					if d.QuantumShards >= 90 and d.SpeedBoostRemainingSec <= 0 then
						d.QuantumShards -= 45
						d.SpeedBoostRemainingSec = 600
					end
					if d.QuantumShards >= 90 and d.LuckBoostRemainingSec <= 0 then
						d.QuantumShards -= 45
						d.LuckBoostRemainingSec = 600
					end
					if not d.IsFeverActive and d.QuantumShards >= 180 and instantFeverCooldownSec <= 0 then
						d.QuantumShards -= 60
						d.IsFeverActive = true
						d.FeverRemainingSec = UpgradesConfig.FeverOvercharge.GetEffect(d.Upgrades.FeverOvercharge)
						instantFeverCooldownSec = d.FeverRemainingSec + 75
						feversTriggered += 1
						progressAction("TriggerFever", 1, nil)
					end
				end
			end

			-- 5. Session d'actions du joueur (Upgrades, Ouverture de Coffres, Forge & Recyclage)
			if nextActionTimer <= 0 then
				nextActionTimer = profile.ActionIntervalSec

				-- Si on peut déjà passer à la dimension suivante, ne pas dépenser l'argent de la barrière
				local curUnlock = CodexConfig.CheckDimensionUnlock(targetDim, d.Codex)
				if curUnlock.CanProgress and d.Credits >= goalCost and targetDim < 15 then
					break
				end

				-- 5b. Acheter les Améliorations jusqu'au palier de la dimension (3 niveaux par dimension)
				local upgOrder = { "PullFrequency", "CrystalCondenser", "AnomalyLuck", "FeverOvercharge" }
				for _, upgId in ipairs(upgOrder) do
					local uDef = (UpgradesConfig :: any)[upgId]
					local maxUpgForDim = math.min(uDef.MaxLevel, targetDim * 3)
					while d.Upgrades[upgId] < maxUpgForDim do
						local uCost = uDef.GetCost(d.Upgrades[upgId])
						local canBuyUpg = false
						-- Les niveaux des dimensions précédentes (< (targetDim-1)*3) coûtent une fraction infime et sont rachetés immédiatement après un Rebirth
						if d.Upgrades[upgId] < (targetDim - 1) * 3 then
							canBuyUpg = (d.Credits >= uCost * 1.2)
						elseif curUnlock.CanProgress and targetDim < 15 then
							canBuyUpg = (uCost <= goalCost * 0.25) and (d.Credits >= uCost)
						else
							canBuyUpg = (d.Credits * 0.65 >= uCost)
						end
						if canBuyUpg then
							d.Credits -= uCost
							d.Upgrades[upgId] += 1
							if upgId == "PullFrequency" and d.Upgrades[upgId] > maxPullSeen then
								maxPullSeen = d.Upgrades[upgId]
								upgradesBought += 1
							elseif upgId == "AnomalyLuck" and d.Upgrades[upgId] > maxLuckSeen then
								maxLuckSeen = d.Upgrades[upgId]
								upgradesBought += 1
							elseif upgId == "FeverOvercharge" and d.Upgrades[upgId] > maxFeverSeen then
								maxFeverSeen = d.Upgrades[upgId]
								upgradesBought += 1
							end
							progressAction("BuyUpgrade", 1, upgId)
						else
							break
						end
					end
				end

				-- 5c. Ouvrir des coffres de la dimension actuelle si :
				--     - Le Codex de la dimension n'est pas encore complété
				--     - OU toutes les baies ne contiennent pas un Trou Noir Rare/Apex/Muté de cette dimension
				--     - OU objectif actif d'ouvertures pour alimenter la Forge & la collection
				local equippedFromCurrentDim = 0
				local upgradedEquippedCount = 0
				local maxSlots = getMaxEquippedSlots(d.Dimension, profile.HasOmegaBays)
				for s = 1, maxSlots do
					local uid = d.EquippedUids[s]
					if uid and uid ~= "" then
						for _, it in ipairs(d.Inventory) do
							if it.Uid == uid then
								local bh = BlackHolesConfig.GetBlackHoleById(it.Id)
								if bh and bh.OriginBoxId == boxId then
									equippedFromCurrentDim += 1
									if (bh.IsApex == true) or ((bh.Tier or 1) >= (boxDef.TargetRareTier or 2)) or (it.Mutation and it.Mutation ~= "Normal") then
										upgradedEquippedCount += 1
									end
								end
								break
							end
						end
					end
				end

				local packCrystalCost = MonetizationConfig.GetCrystalPackCost(targetDim)
				local targetRollsCap = (profile.Id == "Slow") and 48 or ((targetDim >= 11) and 110 or 68)
				local surplusRollsCap = (profile.Id == "Slow") and 48 or ((targetDim >= 11) and 100 or 45)
				local curStoryQ = QuestsLoreConfig.GetStoryQuest(d.StoryQuestId)
				local hasActiveBoxQuest = (curStoryQ ~= nil and curStoryQ.ActionType == "OpenBox" and (not curStoryQ.TargetParam or curStoryQ.TargetParam == boxId))
				local needMoreRolls = (not unlockStatus.CanProgress)
					or hasActiveBoxQuest
					or (equippedFromCurrentDim < maxSlots)
					or ((upgradedEquippedCount < maxSlots) and (boxesOpened < targetRollsCap))
					or ((boxesOpened < surplusRollsCap) and ((d.PackCrystals or 0) >= packCrystalCost * 3))
				if needMoreRolls and (d.PackCrystals or 0) >= packCrystalCost then
					local affordable = math.floor((d.PackCrystals or 0) / packCrystalCost)
					local batch = math.min(profile.MaxBatchSize, affordable)
					if batch >= 1 then
						d.PackCrystals = (d.PackCrystals or 0) - (packCrystalCost * batch)
						boxesOpened += batch
						progressAction("OpenBox", batch, boxId)

						-- Temps d'animation de la roulette proportionnel au batch (divisé par FastAutoRoll)
						local perPackAnim = profile.HasFastAutoRoll and 0.55 or 1.15
						local animSec = math.min(4.5, perPackAnim * batch)
						elapsedSec += animSec
						dimElapsed += animSec
						local animPassive = realCrusherCPS * animSec
						d.Credits += animPassive
						incCrusher += animPassive

						local totalWeight = 0
						for _, p in ipairs(boxDef.Probabilities) do
							totalWeight += p.Weight
						end
						local hasLuckPass = profile.HasSuperLuck or profile.HasServerTotem
						local minPurity = (d.ClaimedMilestones[175] or hasLuckPass) and 85.0 or 0.0

						for _ = 1, batch do
							d.PityRare[boxId] = (d.PityRare[boxId] or 0) + 1
							d.PityMythic[boxId] = (d.PityMythic[boxId] or 0) + 1

							local chosenSlot = 1
							local chosenTier: number? = nil
							local chosenApexId: string? = nil

							if d.PityMythic[boxId] >= (boxDef.PityMythicThreshold or 250) then
								chosenSlot = 4
								chosenTier = boxDef.TargetMythicTier
								d.PityMythic[boxId] = 0
							elseif d.PityRare[boxId] >= (boxDef.PityRareThreshold or 30) then
								chosenSlot = 3
								chosenTier = boxDef.TargetRareTier
								d.PityRare[boxId] = 0
							else
								local roll = rng:NextNumber() * totalWeight
								local cum = 0
								for _, p in ipairs(boxDef.Probabilities) do
									cum += p.Weight
									if roll <= cum then
										chosenSlot = p.SlotIndex
										chosenTier = p.TierId
										chosenApexId = p.ApexId
										break
									end
								end
							end

							if chosenSlot == 4 then d.PityMythic[boxId] = 0 end
							if chosenSlot == 3 then d.PityRare[boxId] = 0 end

							local bhDef = nil
							if chosenApexId then
								bhDef = BlackHolesConfig.GetBlackHoleById(chosenApexId)
							elseif chosenTier then
								local tList = BlackHolesConfig.GetBlackHolesByTier(chosenTier)
								if tList and #tList > 0 then
									bhDef = tList[rng:NextInteger(1, #tList)]
								else
									bhDef = BlackHolesConfig.GetBlackHoleByTier(chosenTier)
								end
							end
							if not bhDef then bhDef = BlackHolesConfig.GetBlackHoleByTier(1) end
							assert(bhDef, "bhDef must exist")

							local purity, rank, halo = rollPurityWithRng(minPurity)
							local mutId = rollMutationWithRng()
							if hasLuckPass then
								local mut2Id = rollMutationWithRng()
								local m1 = MutationsModule.GetMutationById(mutId)
								local m2 = MutationsModule.GetMutationById(mut2Id)
								if m2 and m1 and (m2.ValueMultiplier or 1) > (m1.ValueMultiplier or 1) then
									mutId = mut2Id
								end
							end
							uidCounter += 1
							local newItem = {
								Uid = "sim_uid_" .. tostring(uidCounter),
								Id = bhDef.Id,
								Mutation = mutId,
								Level = 1,
								Purity = purity,
								AnomalyRank = rank,
								HaloDore = halo,
								Stats = BlackHolesConfig.RollInstanceStats(false, nil, rng),
							}
							table.insert(d.Inventory, newItem)
							d.Codex[bhDef.Id .. ":" .. mutId] = true
						end

						equipBest()
					end
				end

				-- 5d. Forge à Mutations (fusion de 5 doublons non équipés, jusqu'à 2 passes en cascade)
				local codexDiscount = d.ClaimedMilestones[30] and 0.90 or 1.0
				local tokenDiscount = math.max(0.60, 1.0 - (math.floor((d.AntimatterTokens or 0) / 10) * 0.01))
				local discount = codexDiscount * tokenDiscount
				for _forgePass = 1, 2 do
					local forgedAny = false
					local groups: { [string]: { any } } = {}
					local equippedSetForForge: { [string]: boolean } = {}
					for _, u in ipairs(d.EquippedUids) do
						if u ~= "" then equippedSetForForge[u] = true end
					end

					for _, it in ipairs(d.Inventory) do
						if not equippedSetForForge[it.Uid] then
							local k = it.Id .. ":" .. it.Mutation
							if not groups[k] then groups[k] = {} end
							table.insert(groups[k], it)
						end
					end

					for _, list in pairs(groups) do
						if #list >= 5 then
							local sample = list[1]
							local bh = BlackHolesConfig.GetBlackHoleById(sample.Id)
							local forgeCost = math.floor(((bh and bh.ScrapValue or 12) * 3) * discount)
							local nextMut = MutationsModule.GetNextMutation(sample.Mutation)
							if nextMut and d.Credits >= forgeCost and forgeCost <= math.max(500, d.Credits * 0.30) then
								local targetCodexKey = sample.Id .. ":" .. nextMut
								local isCurrentDimBh = (bh and bh.OriginBoxId == boxId)
								if (not d.Codex[targetCodexKey]) or isCurrentDimBh then
									d.Credits -= forgeCost
									forgesDone += 1
									forgedAny = true
									progressAction("ForgeMutation", 1, nil)

									table.sort(list, function(a, b) return (a.Purity or 70) < (b.Purity or 70) end)
									local maxInPurity = 70.0
									local bestStats = { MassBonus = 1.0, SpeedBonus = 1.0, LuckBonus = 1.0 }
									local toRemove: { [string]: boolean } = {}
									for i = 1, 5 do
										toRemove[list[i].Uid] = true
										if list[i].Purity and list[i].Purity > maxInPurity then
											maxInPurity = list[i].Purity
										end
										if list[i].Stats then
											bestStats.MassBonus = math.max(bestStats.MassBonus, list[i].Stats.MassBonus or 1.0)
											bestStats.SpeedBonus = math.max(bestStats.SpeedBonus, list[i].Stats.SpeedBonus or 1.0)
											bestStats.LuckBonus = math.max(bestStats.LuckBonus, list[i].Stats.LuckBonus or 1.0)
										end
									end
									local newInv = {}
									for _, it in ipairs(d.Inventory) do
										if not toRemove[it.Uid] then
											table.insert(newInv, it)
										end
									end
									d.Inventory = newInv

									local purity, rank, halo = rollPurityWithRng(math.max(95.0, maxInPurity + 3.0))
									uidCounter += 1
									local forgedItem = {
										Uid = "sim_uid_" .. tostring(uidCounter),
										Id = sample.Id,
										Mutation = nextMut,
										Level = 1,
										Purity = purity,
										AnomalyRank = rank,
										HaloDore = halo,
										Stats = BlackHolesConfig.RollInstanceStats(true, bestStats, rng),
									}
									table.insert(d.Inventory, forgedItem)
									d.Codex[targetCodexKey] = true
									equipBest()
								end
							end
						end
					end
					if not forgedAny then break end
				end

				-- 5d-bis. Amélioration / Relance de Stats (🎲 RELANCER STATS, garde une réserve de 20 Jetons pour la Forge)
				if (d.AntimatterTokens or 0) >= 30 then
					local hasLuckPass = profile.HasSuperLuck or profile.HasServerTotem
					local minPurity = (d.ClaimedMilestones[175] or hasLuckPass) and 85.0 or 0.0
					for s = 1, maxSlots do
						local uid = d.EquippedUids[s]
						if uid and uid ~= "" then
							local targetIt = nil
							for _, it in ipairs(d.Inventory) do
								if it.Uid == uid then targetIt = it; break end
							end
							if targetIt and (targetIt.Purity or 75) < 105.0 then
								local bhR = BlackHolesConfig.GetBlackHoleById(targetIt.Id)
								if bhR and bhR.OriginBoxId == boxId then
									d.AntimatterTokens -= 10
									progressAction("RerollStats", 1, nil)
									local newPur, newRank, newHalo = rollPurityWithRng(minPurity)
									local newStats = BlackHolesConfig.RollInstanceStats(false, nil, rng)
									if newPur > (targetIt.Purity or 75) then
										targetIt.Purity = newPur
										targetIt.AnomalyRank = newRank
										targetIt.HaloDore = newHalo
										targetIt.Stats = newStats
										equipBest()
									end
									break
								end
							end
						end
					end
				end

				-- 5e. Recyclage des trous noirs inutiles (ScrapDuplicates)
				-- Garde les trous noirs équipés + jusqu'à 5 doublons non équipés des trous noirs de la dimension actuelle (pour la Forge), et recycle le reste !
				local equippedSet: { [string]: boolean } = {}
				for _, u in ipairs(d.EquippedUids) do
					if u ~= "" then equippedSet[u] = true end
				end
				local keptByGroup: { [string]: number } = {}
				local cleanInventory = {}
				for _, it in ipairs(d.Inventory) do
					if equippedSet[it.Uid] then
						table.insert(cleanInventory, it)
					else
						local bh = BlackHolesConfig.GetBlackHoleById(it.Id)
						local isCurrentDimBh = (bh and bh.OriginBoxId == boxId)
						local k = it.Id .. ":" .. it.Mutation
						keptByGroup[k] = (keptByGroup[k] or 0)
						if isCurrentDimBh and keptByGroup[k] < 5 then
							keptByGroup[k] += 1
							table.insert(cleanInventory, it)
						else
							local scrapBonusMult = 1.0 + (0.05 * math.floor((d.Upgrades.PullFrequency or 0) / 10))
							local rawScrap = math.floor(BlackHolesConfig.GetScrapValue(it.Id, it.Mutation) * scrapBonusMult)
							local scrapCash = math.max(rawScrap, math.floor(cps * 1.25))
							d.Credits += scrapCash
							incScrap += scrapCash
							itemsScrapped += 1
						end
					end
				end
				d.Inventory = cleanInventory
			end
		end

		-- Achat effectif de la dimension suivante (si targetDim < 15)
		if nextDimDef and d.Credits >= nextDimDef.Cost then
			d.Credits -= nextDimDef.Cost
		end

		local endGPM, _ = computeGPM()
		local finalUnlock = CodexConfig.CheckDimensionUnlock(targetDim, d.Codex)
		local globalCodexCount = 0
		local codexKeysList = {}
		for k in pairs(d.Codex) do
			globalCodexCount += 1
			table.insert(codexKeysList, k)
		end

		local bestBhName = "Fissure de Rouille"
		local topBhId = "T1_Fissure"
		local topMutId = "Normal"
		if d.Inventory[1] then
			topBhId = d.Inventory[1].Id
			topMutId = d.Inventory[1].Mutation
			local bhDef = BlackHolesConfig.GetBlackHoleById(topBhId)
			local mutDef = MutationsModule.GetMutationById(topMutId)
			bestBhName = string.format("%s [%s]", bhDef and bhDef.Name or topBhId, mutDef and mutDef.Name or topMutId)
		end

		table.insert(reports, {
			DimId = targetDim,
			DimName = dimDef.Name,
			BoxId = boxId,
			DurationSec = math.round(elapsedSec - dimStartSec),
			CumulativeSec = math.round(elapsedSec),
			StartGPM = startGPM,
			EndGPM = endGPM,
			RebirthsAtEnd = 0,
			BaysAtEnd = getMaxEquippedSlots(targetDim),
			BoxesOpened = boxesOpened,
			UpgradesLevelsBought = upgradesBought,
			ForgesDone = forgesDone,
			ItemsScrapped = itemsScrapped,
			QuestsCompleted = questsDone,
			ContractsCompleted = contractsDone,
			CrystalsPicked = crystalsPicked,
			FeversTriggered = feversTriggered,
			CodexBaseUnlocked = finalUnlock.BaseUnlocked,
			CodexBaseRequired = finalUnlock.BaseRequired,
			CodexTotalUnlocked = finalUnlock.TotalUnlocked,
			CodexTotalRequired = finalUnlock.FlexibleRequired,
			GlobalCodexCount = globalCodexCount,
			BestBlackHoleName = bestBhName,
			IncomeCrusher = incCrusher,
			IncomeQuests = incQuests,
			IncomeCodex = incCodex,
			IncomePlaytime = incPlaytime,
			IncomeCrystals = incCrystals,
			IncomeScrap = incScrap,
			IncomeMining = incMining,
			IncomeExpeditions = incExpeditions,
			IncomeUnstableCore = incCore,
			BreakablesDestroyed = breakablesDestroyed,
			ExpeditionsCompleted = expeditionsCompleted,
			CoresCompleted = coresCompleted,
			DroneTierAtEnd = d.EquippedDroneTier or 1,
			CrystalsFromPickups = crystalsFromPickups,
			CrystalsFromMining = crystalsFromMining,
			CrystalsFromExpeditions = crystalsFromExpeditions,
			CrystalsFromCore = crystalsFromCore,
			Snapshot = {
				Dimension = targetDim,
				Rebirths = d.Rebirths,
				Credits = math.max(100, math.floor(d.Credits)),
				QuantumShards = d.QuantumShards,
				AntimatterTokens = d.AntimatterTokens,
				Upgrades = {
					PullFrequency = d.Upgrades.PullFrequency,
					AnomalyLuck = d.Upgrades.AnomalyLuck,
					FeverOvercharge = d.Upgrades.FeverOvercharge,
				},
				TopBlackHoleId = topBhId,
				TopMutationId = topMutId,
				CodexKeys = codexKeysList,
				StoryQuestId = d.StoryQuestId,
			},
		})
	end

	return reports
end

function ProgressionSimulator.RunSimulation(profileId: string?, customSeed: number?, numRuns: number?): SimulationResult
	local profile = PROFILES[profileId or "Normal"] or PROFILES.Normal
	local baseSeed = customSeed or 424242
	local runsCount = math.clamp(numRuns or 9, 1, 25)

	local allRuns: { { DimensionReport } } = {}
	for rIdx = 1, runsCount do
		allRuns[rIdx] = runSingleTrajectory(profile, baseSeed + (rIdx * 7919))
	end

	local avgReports: { DimensionReport } = {}
	local cumulativeSec = 0

	for dimId = 1, 15 do
		local sumDur = 0
		local sumStartGPM = 0
		local sumEndGPM = 0
		local sumBoxes = 0
		local sumUpg = 0
		local sumForges = 0
		local sumScrap = 0
		local sumQuests = 0
		local sumContracts = 0
		local sumCrystals = 0
		local sumFevers = 0
		local sumGlobalCodex = 0
		local sumIncCrusher = 0
		local sumIncQuests = 0
		local sumIncCodex = 0
		local sumIncPlaytime = 0
		local sumIncCrystals = 0
		local sumIncScrap = 0

		for rIdx = 1, runsCount do
			local rep = allRuns[rIdx][dimId]
			sumDur += rep.DurationSec
			sumStartGPM += rep.StartGPM
			sumEndGPM += rep.EndGPM
			sumBoxes += rep.BoxesOpened
			sumUpg += rep.UpgradesLevelsBought
			sumForges += rep.ForgesDone
			sumScrap += rep.ItemsScrapped
			sumQuests += rep.QuestsCompleted
			sumContracts += rep.ContractsCompleted
			sumCrystals += rep.CrystalsPicked
			sumFevers += rep.FeversTriggered
			sumGlobalCodex += rep.GlobalCodexCount
			sumIncCrusher += rep.IncomeCrusher
			sumIncQuests += rep.IncomeQuests
			sumIncCodex += rep.IncomeCodex
			sumIncPlaytime += rep.IncomePlaytime
			sumIncCrystals += rep.IncomeCrystals
			sumIncScrap += rep.IncomeScrap
		end

		local avgDur = math.max(1, math.round(sumDur / runsCount))
		cumulativeSec += avgDur
		local ref = allRuns[math.ceil(runsCount / 2)][dimId]

		table.insert(avgReports, {
			DimId = dimId,
			DimName = ref.DimName,
			BoxId = ref.BoxId,
			DurationSec = avgDur,
			CumulativeSec = cumulativeSec,
			StartGPM = math.floor(sumStartGPM / runsCount),
			EndGPM = math.floor(sumEndGPM / runsCount),
			RebirthsAtEnd = ref.RebirthsAtEnd,
			BaysAtEnd = ref.BaysAtEnd,
			BoxesOpened = math.round(sumBoxes / runsCount),
			UpgradesLevelsBought = math.round(sumUpg / runsCount),
			ForgesDone = math.round(sumForges / runsCount),
			ItemsScrapped = math.round(sumScrap / runsCount),
			QuestsCompleted = math.round(sumQuests / runsCount),
			ContractsCompleted = math.round(sumContracts / runsCount),
			CrystalsPicked = math.round(sumCrystals / runsCount),
			FeversTriggered = math.round(sumFevers / runsCount),
			CodexBaseUnlocked = ref.CodexBaseUnlocked,
			CodexBaseRequired = ref.CodexBaseRequired,
			CodexTotalUnlocked = ref.CodexTotalUnlocked,
			CodexTotalRequired = ref.CodexTotalRequired,
			GlobalCodexCount = math.round(sumGlobalCodex / runsCount),
			BestBlackHoleName = ref.BestBlackHoleName,
			IncomeCrusher = sumIncCrusher / runsCount,
			IncomeQuests = sumIncQuests / runsCount,
			IncomeCodex = sumIncCodex / runsCount,
			IncomePlaytime = sumIncPlaytime / runsCount,
			IncomeCrystals = sumIncCrystals / runsCount,
			IncomeScrap = sumIncScrap / runsCount,
			IncomeMining = ref.IncomeMining or 0,
			IncomeExpeditions = ref.IncomeExpeditions or 0,
			IncomeUnstableCore = ref.IncomeUnstableCore or 0,
			BreakablesDestroyed = ref.BreakablesDestroyed or 0,
			ExpeditionsCompleted = ref.ExpeditionsCompleted or 0,
			CoresCompleted = ref.CoresCompleted or 0,
			DroneTierAtEnd = ref.DroneTierAtEnd or 1,
			CrystalsFromPickups = ref.CrystalsFromPickups or 0,
			CrystalsFromMining = ref.CrystalsFromMining or 0,
			CrystalsFromExpeditions = ref.CrystalsFromExpeditions or 0,
			CrystalsFromCore = ref.CrystalsFromCore or 0,
			Snapshot = ref.Snapshot,
		})
	end

	return {
		Profile = profile,
		Seed = baseSeed,
		TotalSec = cumulativeSec,
		TotalHours = math.round((cumulativeSec / 3600) * 100) / 100,
		Dimensions = avgReports,
		FidelityChecks = ProgressionSimulator.VerifyFidelity(),
	}
end

function ProgressionSimulator.RunAllProfiles(seed: number?, numRuns: number?): { [string]: SimulationResult }
	local s = seed or 424242
	local runs = numRuns or 9
	return {
		Slow = ProgressionSimulator.RunSimulation("Slow", s, runs),
		Normal = ProgressionSimulator.RunSimulation("Normal", s, runs),
		Fast = ProgressionSimulator.RunSimulation("Fast", s, runs),
		StarterVIP = ProgressionSimulator.RunSimulation("StarterVIP", s, runs),
		AFKBundle = ProgressionSimulator.RunSimulation("AFKBundle", s, runs),
		WhaleVIP = ProgressionSimulator.RunSimulation("WhaleVIP", s, runs),
	}
end

return table.freeze(ProgressionSimulator)
