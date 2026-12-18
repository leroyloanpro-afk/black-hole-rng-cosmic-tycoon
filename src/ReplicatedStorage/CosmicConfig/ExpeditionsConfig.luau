--!strict
-- ExpeditionsConfig.luau : Configuration des Expéditions Spatiales & Chambres de Résonance
local BlackHolesConfig = require(script.Parent:WaitForChild("BlackHolesConfig"))
local Mutations = require(script.Parent:WaitForChild("Mutations"))
local MonetizationConfig = require(script.Parent:WaitForChild("MonetizationConfig"))

export type ChamberDef = {
	Id: number,
	Name: string,
	Subtitle: string,
	MaxSlots: number,
	UnlockText: string,
	AccentColor: Color3,
}

export type DurationDef = {
	Id: string,
	Order: number,
	Label: string,
	Name: string,
	Description: string,
	DurationSeconds: number,
	CrystalFactor: number,
	CashSeconds: number,
	ShardBase: number,
	TokenBase: number,
	AccentColor: Color3,
}

export type ExpeditionRewards = {
	PackCrystals: number,
	CashSeconds: number,
	QuantumShards: number,
	AntimatterTokens: number,
	ResonanceScore: number,
}

local CHAMBERS: { ChamberDef } = {
	{
		Id = 1,
		Name = "Chambre I • Sonde Alpha",
		Subtitle = "Orbite d'exploration standard",
		MaxSlots = 3,
		UnlockText = "Débloquée au départ",
		AccentColor = Color3.fromRGB(0, 220, 255),
	},
	{
		Id = 2,
		Name = "Chambre II • Nexus Nébulaire",
		Subtitle = "Résonance gravitationnelle avancée",
		MaxSlots = 3,
		UnlockText = "Dimension 3+",
		AccentColor = Color3.fromRGB(120, 255, 140),
	},
	{
		Id = 3,
		Name = "Chambre III • Puits Abyssal",
		Subtitle = "Extraction haute énergie du Vide",
		MaxSlots = 3,
		UnlockText = "Dimension 7+",
		AccentColor = Color3.fromRGB(255, 175, 45),
	},
	{
		Id = 4,
		Name = "Chambre IV • Réacteur Oméga",
		Subtitle = "Chambre VIP à confinement quantique",
		MaxSlots = 3,
		UnlockText = "VIP / Baies Oméga requis",
		AccentColor = Color3.fromRGB(220, 85, 255),
	},
}

local DURATIONS: { DurationDef } = {
	{
		Id = "Short",
		Order = 1,
		Label = "5 min",
		Name = "Orbite Basse",
		Description = "Rendement rapide en Cristaux de Pack",
		DurationSeconds = 300,
		CrystalFactor = 0.35,
		CashSeconds = 24,
		ShardBase = 0,
		TokenBase = 0,
		AccentColor = Color3.fromRGB(0, 230, 255),
	},
	{
		Id = "Medium",
		Order = 2,
		Label = "30 min",
		Name = "Croisière Nébulaire",
		Description = "Gros Cristaux + Éclats Quantiques",
		DurationSeconds = 1800,
		CrystalFactor = 1.35,
		CashSeconds = 95,
		ShardBase = 4,
		TokenBase = 0,
		AccentColor = Color3.fromRGB(165, 95, 255),
	},
	{
		Id = "Long",
		Order = 3,
		Label = "2h",
		Name = "Horizon Profond",
		Description = "Cristaux massifs + Éclats + Jetons d'Antimatière",
		DurationSeconds = 7200,
		CrystalFactor = 3.80,
		CashSeconds = 280,
		ShardBase = 12,
		TokenBase = 1.5,
		AccentColor = Color3.fromRGB(255, 195, 40),
	},
}

local ExpeditionsConfig = {
	MAX_CHAMBERS = 4,
	MAX_SLOTS_PER_CHAMBER = 3,
}

function ExpeditionsConfig.GetChambers(): { ChamberDef }
	return CHAMBERS
end

function ExpeditionsConfig.GetChamberById(chamberId: number): ChamberDef?
	for _, c in ipairs(CHAMBERS) do
		if c.Id == chamberId then
			return c
		end
	end
	return nil
end

function ExpeditionsConfig.IsChamberUnlocked(chamberId: number, data: any): (boolean, string)
	if chamberId == 1 then
		return true, "Débloquée"
	end
	if not data then
		return false, "Profil non chargé"
	end

	local dim = tonumber(data.Dimension) or 1
	local isVip = (data.HasVipBays == true) or (data.OwnedPasses ~= nil and data.OwnedPasses.OmegaBays == true)

	if chamberId == 2 then
		if dim >= 3 then
			return true, "Débloquée"
		end
		return false, "Requiert Dimension 3"
	elseif chamberId == 3 then
		if dim >= 7 then
			return true, "Débloquée"
		end
		return false, "Requiert Dimension 7"
	elseif chamberId == 4 then
		if isVip then
			return true, "Débloquée (VIP Oméga)"
		end
		return false, "Requiert le Pass VIP / Baies Oméga"
	end

	return false, "Chambre inconnue"
end

function ExpeditionsConfig.GetDurations(): { DurationDef }
	return DURATIONS
end

function ExpeditionsConfig.GetDurationById(durationId: string): DurationDef?
	for _, d in ipairs(DURATIONS) do
		if d.Id == durationId then
			return d
		end
	end
	return nil
end

function ExpeditionsConfig.CalculateItemResonanceScore(item: any): number
	if not item then
		return 0
	end
	local bhDef = BlackHolesConfig.GetBlackHoleById(item.Id)
	local tier = bhDef and bhDef.Tier or 1
	local isApex = bhDef and (bhDef.IsApex == true) or false

	local mutDef = Mutations.GetMutationById(item.Mutation or "Normal") or Mutations.GetMutationById("Normal")
	local mutMult = mutDef and mutDef.ValueMultiplier or 1.0

	local purity = math.clamp(tonumber(item.Purity) or 75.0, 50.0, 150.0)
	local purityMult = purity / 100.0
	local apexBonus = isApex and 1.35 or 1.0
	local tierScore = 1.0 + math.max(0, tier - 1) * 0.12

	return tierScore * mutMult * purityMult * apexBonus
end

function ExpeditionsConfig.CalculateTeamResonance(items: { any }): number
	if not items or #items == 0 then
		return 0
	end
	local sum = 0
	for _, item in ipairs(items) do
		sum += ExpeditionsConfig.CalculateItemResonanceScore(item)
	end
	local synergy = 1.0 + math.max(0, #items - 1) * 0.10
	return sum * synergy
end

function ExpeditionsConfig.CalculateRewards(dimension: number, durationId: string, items: { any }): ExpeditionRewards
	if not items or #items == 0 then
		return {
			PackCrystals = 0,
			CashSeconds = 0,
			QuantumShards = 0,
			AntimatterTokens = 0,
			ResonanceScore = 0,
		}
	end

	local durDef = ExpeditionsConfig.GetDurationById(durationId)
	if not durDef then
		durDef = DURATIONS[1]
	end

	local dim = math.clamp(math.floor(dimension or 1), 1, 15)
	local packCost = MonetizationConfig.GetCrystalPackCost(dim) -- 10 (Dim 1) -> 80 (Dim 15)
	local resonance = ExpeditionsConfig.CalculateTeamResonance(items)
	local teamFactor = math.min(6.0, 0.75 + resonance * 0.22)
	-- Boost Cristaux Late Game D11-D15 (+21% -> +45%, sans gonfler le Cash)
	local lateCrystalMult = (dim >= 11) and (1.15 + (dim - 10) * 0.06) or 1.0

	local crystals = math.max(5, math.round(packCost * durDef.CrystalFactor * teamFactor * lateCrystalMult))
	local shards = 0
	if durDef.ShardBase > 0 then
		local dimBonus = (durDef.Id == "Long") and (dim * 1.5) or (dim * 0.5)
		shards = math.max(2, math.round(durDef.ShardBase * teamFactor + dimBonus))
	end

	local tokens = 0
	if durDef.TokenBase > 0 then
		tokens = math.max(2, math.floor(durDef.TokenBase * teamFactor + dim * 0.35))
	end

	return {
		PackCrystals = crystals,
		CashSeconds = math.round(durDef.CashSeconds * math.min(3.6, 0.45 + resonance * 0.22)),
		QuantumShards = shards,
		AntimatterTokens = tokens,
		ResonanceScore = math.round(resonance * 100) / 100,
	}
end

function ExpeditionsConfig.CalculateBonusOdds(items: { any }): (number, number)
	if not items or #items == 0 then
		return 0, 0
	end
	local resonance = ExpeditionsConfig.CalculateTeamResonance(items)
	local avgRes = resonance / math.max(1, #items)
	-- Plus les Trous Noirs envoyés sont haut Tier / Mutés / Apex, plus les probabilités montent
	local qualityRatio = math.clamp((avgRes - 0.80) / 3.20, 0, 1)
	local surchargeChance = math.round((8 + qualityRatio * 32) * 10) / 10 -- 8% -> 40% (x1.35)
	local jackpotChance = math.round((2 + qualityRatio * 13) * 10) / 10   -- 2% -> 15% (x1.75 + 1 Jeton)
	return surchargeChance, jackpotChance
end

function ExpeditionsConfig.RollExpeditionRewards(dimension: number, durationId: string, items: { any }): any
	local base = ExpeditionsConfig.CalculateRewards(dimension, durationId, items)
	local surchargePct, jackpotPct = ExpeditionsConfig.CalculateBonusOdds(items)
	local roll = math.random() * 100

	local bonusTag = "STANDARD"
	local bonusMult = 1.0
	local extraTokens = 0

	if roll <= jackpotPct then
		bonusTag = "JACKPOT"
		bonusMult = 1.75
		extraTokens = 1
	elseif roll <= (jackpotPct + surchargePct) then
		bonusTag = "SURCHARGE"
		bonusMult = 1.35
	end

	return {
		PackCrystals = math.round(base.PackCrystals * bonusMult),
		CashSeconds = math.round((base.CashSeconds or 0) * bonusMult),
		QuantumShards = math.round(base.QuantumShards * bonusMult),
		AntimatterTokens = base.AntimatterTokens + extraTokens,
		ResonanceScore = base.ResonanceScore,
		BonusTag = bonusTag,
		BonusMult = bonusMult,
	}
end

return ExpeditionsConfig
