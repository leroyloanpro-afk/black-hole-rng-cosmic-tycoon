--!strict
export type UpgradeDefinition = {
	Id: string,
	Name: string,
	Description: string,
	MaxLevel: number,
	GetCost: (level: number) -> number,
	GetEffect: (level: number) -> number,
	FormatEffect: (effectValue: number) -> string,
	GetMilestoneBonus: ((level: number) -> string)?,
}

local UpgradesConfig: { [string]: UpgradeDefinition } = {
	-- 1. Attraction Gravitationnelle (PullFrequency)
	-- MaxLevel = 45 (3 niveaux par coffre)
	-- Coût: math.floor(45 * (2.154 ^ level)) [Synchronisé sur le pas x10 des coffres : 2.154^3 ≈ 10]
	-- Effet: Diviseur 1 + level * 0.07 (+21% vitesse par palier de 3 niveaux, jusqu'à x4.15 au niveau 45)
	-- Bonus passif Scrap: +5% Ferraille tous les 5 niveaux (1 + 0.05 * math.floor(level / 5))
	PullFrequency = {
		Id = "PullFrequency",
		Name = "Attraction Gravitationnelle",
		Description = "Accélère la fréquence d'aspiration et octroie un bonus de Ferraille au recyclage.",
		MaxLevel = 45,
		GetCost = function(level: number): number
			return math.floor(45 * (2.154 ^ level))
		end,
		GetEffect = function(level: number): number
			local milestoneMult = 1.12 ^ math.floor(level / 9)
			return (1 + (level * 0.07)) * milestoneMult
		end,
		FormatEffect = function(effectValue: number): string
			return string.format("x%.2f Vitesse", effectValue)
		end,
		GetMilestoneBonus = function(level: number): string
			local nextTier = (math.floor(level / 9) + 1) * 9
			local debrisNames = {
				[9] = "Satellite",
				[18] = "Lune",
				[27] = "Planète",
				[36] = "Étoile",
				[45] = "Étoile à Neutrons",
			}
			local dName = debrisNames[nextTier] or "Débris Élite"
			if nextTier <= 45 then
				return string.format("Palier Niv. %d : Évolution (%s) + Boost x1.12 Vitesse", nextTier, dName)
			else
				return "Palier Maximum Atteint (Boost x1.76 Actif)"
			end
		end,
	},

	-- 2. Distorsion Spatiale (AnomalyLuck)
	-- MaxLevel = 45 (3 niveaux par coffre)
	-- Coût: math.floor(65 * (2.154 ^ level)) [Synchronisé sur le pas x10 des coffres : 2.154^3 ≈ 10]
	-- Effet: LuckMultiplier = (1 + level * 0.06) * (1.12 ^ math.floor(level / 9)) (augmente le taux de débris rares dans le broyeur et le GPM estimé)
	AnomalyLuck = {
		Id = "AnomalyLuck",
		Name = "Distorsion Spatiale",
		Description = "Attire des débris spatiaux plus rares et précieux dans le broyeur, augmentant votre GPM moyen.",
		MaxLevel = 45,
		GetCost = function(level: number): number
			return math.floor(65 * (2.154 ^ level))
		end,
		GetEffect = function(level: number): number
			local milestoneMult = 1.12 ^ math.floor(level / 9)
			return (1 + (level * 0.06)) * milestoneMult
		end,
		FormatEffect = function(effectValue: number): string
			local bonusPct = math.floor(((effectValue - 1) * 0.40) * 100) -- Rendement estimé sur le GPM
			return string.format("x%.2f Luck Débris (+%d%% GPM)", effectValue, bonusPct)
		end,
		GetMilestoneBonus = function(level: number): string
			local nextTier = (math.floor(level / 9) + 1) * 9
			if nextTier <= 45 then
				return string.format("Palier Niv. %d : Boost de Résonance x1.12 Luck", nextTier)
			else
				return "Palier Maximum Atteint (Boost x1.76 Actif)"
			end
		end,
	},

	-- 3. Surcharge Fever (FeverOvercharge)
	-- MaxLevel = 30 (2 niveaux par coffre)
	-- Coût: math.floor(120 * (3.162 ^ level)) [3.162^2 ≈ 10]
	-- Effet: Duration = 10 + (level * 0.4) secondes (x2.5 fixe pendant Fever)
	FeverOvercharge = {
		Id = "FeverOvercharge",
		Name = "Surcharge Fever",
		Description = "Prolonge la durée du mode Fever Overdrive (multiplicateur x2.5 fixe).",
		MaxLevel = 30,
		GetCost = function(level: number): number
			return math.floor(120 * (3.162 ^ level))
		end,
		GetEffect = function(level: number): number
			return 10 + (level * 0.4)
		end,
		FormatEffect = function(effectValue: number): string
			return string.format("%.1fs Durée", effectValue)
		end,
	},

	-- 4. Condenseur de Cristaux (CrystalCondenser)
	-- MaxLevel = 45 (3 niveaux par dimension)
	-- Coût: math.floor(55 * (2.154 ^ level))
	-- Effet: Accélère la chute des cristaux (4.5s -> 0.9s), augmente le max au sol (5 -> 15), +1 💎 tous les 9 niveaux et fait évoluer l'Escadron de Forage (MK-I..MK-VIII)
	CrystalCondenser = {
		Id = "CrystalCondenser",
		Name = "Condenseur de Cristaux",
		Description = "Accélère la chute des cristaux, augmente leur rendement 💎 et fait évoluer votre Escadron de Forage Spatial (MK-I à MK-VIII).",
		MaxLevel = 45,
		GetCost = function(level: number): number
			return math.floor(55 * (2.154 ^ level))
		end,
		GetEffect = function(level: number): number
			local milestoneMult = 1.10 ^ math.floor(level / 9)
			return (1 + (level * 0.08)) * milestoneMult
		end,
		FormatEffect = function(effectValue: number): string
			local interval = math.max(0.9, 4.5 / effectValue)
			return string.format("☄️ Chute %.2fs (x%.2f)", interval, effectValue)
		end,
		GetMilestoneBonus = function(level: number): string
			local nextTier = (math.floor(level / 9) + 1) * 9
			local curBonus = math.floor(level / 9)
			if nextTier <= 45 then
				return string.format("Palier Niv. %d : +1 💎 & Évolution Escadron (+%d 💎)", nextTier, curBonus)
			else
				return "Palier Max Atteint (+5 💎 & Escadron MK-VIII !)"
			end
		end,
	},
}

-- Alias rétrocompatibles pour les anciennes clés de sauvegarde / scripts internes
UpgradesConfig["SpawnSpeed"] = UpgradesConfig["PullFrequency"]
UpgradesConfig["SpatialDistortion"] = UpgradesConfig["AnomalyLuck"]
UpgradesConfig["Luck"] = UpgradesConfig["AnomalyLuck"]
UpgradesConfig["EnergyOvercharge"] = UpgradesConfig["FeverOvercharge"]
UpgradesConfig["FeverDuration"] = UpgradesConfig["FeverOvercharge"]

return table.freeze(UpgradesConfig)
