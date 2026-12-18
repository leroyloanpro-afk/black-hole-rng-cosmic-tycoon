--!strict
-- CodexConfig.luau : Catalogue exhaustif des 1365 entrées (45 Tiers x 5 Espèces x 6 Mutations + 15 Anomalies Apex) du Codex des Singularités
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CosmicConfig = ReplicatedStorage:WaitForChild("CosmicConfig")
local BlackHolesConfig = require(CosmicConfig:WaitForChild("BlackHolesConfig"))
local MutationsModule = require(CosmicConfig:WaitForChild("Mutations"))

export type CodexEntry = {
	Key: string,              -- Format "BlackHoleId:MutationId" (ex: "T1_Fissure:Normal")
	BlackHoleId: string,
	MutationId: string,
	Name: string,
	Tier: number,
	RarityName: string,
	RarityColor: Color3,
	VisualColor: Color3,
	MutationBadge: string,
	MutationName: string,
	Lore: string,             -- Description narrative de l'anomalie
	UnlockHint: string,       -- Indice sur où la trouver
	BaseLuckMultiplier: number,
	BaseDropMultiplier: number,
	BaseSpawnInterval: number,
	ScrapValue: number,
	RewardCredits: number,    -- Récompense en Cash (si Standard)
	RewardScrap: number,      -- Récompense en Ferraille (si Mutation > 1 ou Apex)
	RewardQuantumShards: number, -- Récompense en Éclats Quantiques (💎)
	RewardLabel: string,      -- Texte de la récompense affiché sur l'UI
	IsApex: boolean?,
}

export type MilestoneReward = {
	Threshold: number,
	Title: string,
	CrusherCashPercent: number, -- e.g. 5 for +5%, 10 for +10%
	QuantumShards: number,      -- e.g. 15
	ScrapCostDiscountPercent: number, -- e.g. 10 for -10% forge scrap cost
	LuckBonusPercent: number,   -- e.g. 15 for +15% luck
	FreeInventorySlots: number, -- e.g. 5
	SpeedDivisorBonusPercent: number, -- e.g. 15 for +15% speed divisor
	MinPurityRollFloor: number, -- e.g. 85.0
	FinalCashMultiplier: number,-- e.g. 1.50
	HasExclusiveTitleAndAura: boolean,
	Description: string,
	Badge: string,
}

local LoreDatabase: { [string]: string } = {
	["T1_Fissure"] = "Une déchirure basique dans le continuum espace-temps générée par un excès de compression d'acier dense.",
	["T2_NeonVortex"] = "Un vortex alimenté par des condensateurs cybernétiques abandonnés qui pulse une onde électromagnétique continue.",
	["T3_SolarSingularity"] = "Un champ magnétique sphérique concentré capable de piéger les particules métalliques légères.",
	["T4_ToxicPlasma"] = "Un vortex numérique tourbillonnant de données corrompues et d'arcs d'énergie quantique.",
	["T5_CryoVortex"] = "Un réseau de logique quantique condensé sous forme de singularité binaire.",
	["T6_EclipseCore"] = "Une matrice cristallisée orchestrant les flux subatomiques de la dimension cybernétique.",
	["T7_BloodRift"] = "Le vestige condensé d'une étoile naine orangée, retenant une énergie thermique colossale.",
	["T8_ChromaticQuasar"] = "Une couronne solaire en fusion émettant des éjections de masse coronale continues.",
	["T9_OmniverseEye"] = "Une géante rouge en fin de cycle gravitationnel, dévorant son propre système stellaire.",
	["T10_ToxicStar"] = "Une singularité chimique corrosive émettant des radiations plasmiques vertes hautement instables.",
	["T11_AcidNebula"] = "Un nuage nébuleux dense d'acide subatomique dissolvant les métaux spatiaux.",
	["T12_RadioactiveAbyss"] = "Un gouffre radioactif irradiant des faisceaux gamma de forte intensité.",
	["T13_CryoSingularity"] = "Un vortex à zéro absolu capable de figer la lumière elle-même dans son sillage d'accrétion.",
	["T14_AbsoluteZero"] = "Le point thermodynamique nul matérialisé sous la forme d'un puits de gravité glacé.",
	["T15_SpectralComet"] = "Un noyau cométaire spectral traversant les éthers à des vitesses supraluminiques.",
	["T16_EclipseHeart"] = "Une singularité obscure totale qui absorbe 99.9% de toute onde visible, créant un silence spatial absolu.",
	["T17_VoraciousShadow"] = "Une ombre dimensionnelle insatiable étendant ses filaments de matière sombre.",
	["T18_BlackHorizon"] = "La limite infranchissable où le temps et l'espace s'effondrent en un point infini.",
	["T19_ScarletRift"] = "Une anomalie violente écarlate née lors de collisions d'étoiles supermassives dans les confins de la galaxie.",
	["T20_BloodNova"] = "L'explosion résiduelle d'une supernova écarlate piégée dans une bulle temporelle fermée.",
	["T21_StarReaper"] = "Une entité stellaire mythique moissonnant l'hydrogène stellaire des galaxies voisines.",
	["T22_NeutronCore"] = "Noyau d'une étoile à neutrons dont la densité défie les lois gravitationnelles ordinaires.",
	["T23_OverchargedMagnetar"] = "Un champ électromagnétique titanesque capable de désintégrer toute liaison atomique.",
	["T24_DensePulsar"] = "Un pulsar hyperdense émettant des impulsions périodiques balayant le cosmos.",
	["T25_TemporalWell"] = "Une distorsion gravitationnelle ralentissant l'écoulement temporel à son approche.",
	["T26_TachyonLoop"] = "Un flux de tachyons supraluminiques circulant en boucle fermée à travers les dimensions.",
	["T27_CelestialParadox"] = "Une convergence temporelle où causes et effets s'entremêlent indéfiniment.",
	["T28_MicroQuasar"] = "Une version miniature d'un quasar crachant des jets relativistes continus.",
	["T29_RelativisticQuasar"] = "Une puissance cataclysmique accélérant la matière à 99% de la vitesse de la lumière.",
	["T30_SupermassiveQuasar"] = "Le monstre énergétique ultime des temps géologiques de l'espace.",
	["T31_PrimalFissure"] = "Une brèche apparue au tout premier millième de seconde de l'expansion cosmique.",
	["T32_BigBangCore"] = "Une température et une densité théoriquement infinies contenues dans une poche spatiale.",
	["T33_GenesisSingularity"] = "La forge matricielle d'où jaillissent toutes les constantes physiques fondamentales.",
	["T34_DarkAbyss"] = "Un vide absolu dénué de photons, avalant toute particule tentant de le franchir.",
	["T35_VoidPit"] = "Un puits sans fond où même la matière sombre s'annihile sous sa propre gravité.",
	["T36_VoidCrucible"] = "Le creuset primordial où le néant se transmute en énergie pure du vide.",
	["T37_GravityLedge"] = "La lisière extrême où l'horizon des événements devient une frontière physique tangible.",
	["T38_SchwarzschildWall"] = "La barrière théorique infranchissable calculée aux origines de la relativité.",
	["T39_DimensionalCollapse"] = "L'effondrement simultané de trois dimensions spatiales en un filament unidimensionnel.",
	["T40_MultiverseWeave"] = "Le tissage délicat reliant entre elles une infinité de lignes temporelles parallèles.",
	["T41_RealitiesRift"] = "Une brèche béante à travers laquelle les réalités alternatives s'entrechoquent.",
	["T42_OtherworldVortex"] = "Un maelström d'outre-monde aspirant les fragments de réalités instables.",
	["T43_OmniverseMatrix"] = "Le plan supérieur régissant les lois fondamentales de tous les multivers réunis.",
	["T44_OmniverseEye"] = "L'observatoire suprême d'où l'ensemble des univers observables peut être contemplé.",
	["T45_AbsoluteSingularity"] = "Le sommet inviolable de l'existence. La fin et le commencement absolu de toute existence.",
}

local MutationBadges: { [string]: string } = {
	["Normal"] = "STANDARD",
	["Ionized"] = "⚡ IONISÉ",
	["ComicFoil"] = "✨ FOIL",
	["Glitch"] = "👾 GLITCHED",
	["Inked"] = "✒️ INKED",
	["Antimatter"] = "🌌 ANTIMATIÈRE",
}

local MutationDescriptions: { [string]: string } = {
	["Normal"] = "Forme standard de la singularité sans anomalie structurelle additionnelle.",
	["Ionized"] = "⚡ IONISÉ : Arcs électriques continus, cadence accélérée de +10% et +5% critique.",
	["ComicFoil"] = "✨ METALLIC FOIL : Enveloppée d'un champ réflecteur holographique scintillant qui décuple ses gains.",
	["Glitch"] = "👾 GLITCHED MATRIX : Fissurée à travers les dimensions numériques, causant des sauts spatiaux et +20% critique !",
	["Inked"] = "✒️ INKED COMIC : Tracée à l'encre dimensionnelle pure, cette singularité légendaire booste massivement les profits !",
	["Antimatter"] = "🌌 ANTIMATIÈRE : L'état d'énergie ultime du vide cosmique, dotée d'une vitesse destructrice et +50% critique.",
}

-- Les 6 Paliers Globaux du Codex (sur 1365 entrées)
local MilestoneRewards: { MilestoneReward } = {
	{
		Threshold = 10,
		Title = "📦 Éveil Gravitationnel",
		CrusherCashPercent = 5,
		QuantumShards = 15,
		ScrapCostDiscountPercent = 0,
		LuckBonusPercent = 0,
		FreeInventorySlots = 0,
		SpeedDivisorBonusPercent = 0,
		MinPurityRollFloor = 80.0,
		FinalCashMultiplier = 1.0,
		HasExclusiveTitleAndAura = false,
		Description = "+5% Revenus Broyeurs & +15 💎",
		Badge = "📦 10/1365",
	},
	{
		Threshold = 30,
		Title = "⚡ Broyeur Surchargé",
		CrusherCashPercent = 10,
		QuantumShards = 0,
		ScrapCostDiscountPercent = 10,
		LuckBonusPercent = 0,
		FreeInventorySlots = 0,
		SpeedDivisorBonusPercent = 0,
		MinPurityRollFloor = 80.0,
		FinalCashMultiplier = 1.0,
		HasExclusiveTitleAndAura = false,
		Description = "+10% Revenus Broyeurs & -10% Coût Ferraille Forge",
		Badge = "⚡ 30/1365",
	},
	{
		Threshold = 65,
		Title = "🍀 Trèfle Cosmique",
		CrusherCashPercent = 0,
		QuantumShards = 0,
		ScrapCostDiscountPercent = 0,
		LuckBonusPercent = 15,
		FreeInventorySlots = 5,
		SpeedDivisorBonusPercent = 0,
		MinPurityRollFloor = 80.0,
		FinalCashMultiplier = 1.0,
		HasExclusiveTitleAndAura = false,
		Description = "+15% Chance de Base & +5 Emplacements d'Inventaire",
		Badge = "🍀 65/1365",
	},
	{
		Threshold = 110,
		Title = "⏳ Distorsion Temporelle",
		CrusherCashPercent = 0,
		QuantumShards = 0,
		ScrapCostDiscountPercent = 0,
		LuckBonusPercent = 0,
		FreeInventorySlots = 0,
		SpeedDivisorBonusPercent = 15,
		MinPurityRollFloor = 80.0,
		FinalCashMultiplier = 1.0,
		HasExclusiveTitleAndAura = false,
		Description = "+15% Fréquence de Cycle (Vitesse Broyeur)",
		Badge = "⏳ 110/1365",
	},
	{
		Threshold = 175,
		Title = "⭐ Pureté Astrale",
		CrusherCashPercent = 0,
		QuantumShards = 0,
		ScrapCostDiscountPercent = 0,
		LuckBonusPercent = 0,
		FreeInventorySlots = 0,
		SpeedDivisorBonusPercent = 0,
		MinPurityRollFloor = 85.0,
		FinalCashMultiplier = 1.0,
		HasExclusiveTitleAndAura = false,
		Description = "Plancher de Pureté Gravitationnelle relevé à 85.0%",
		Badge = "⭐ 175/1365",
	},
	{
		Threshold = 240,
		Title = "👑 Souverain de l'Omnivers",
		CrusherCashPercent = 0,
		QuantumShards = 0,
		ScrapCostDiscountPercent = 0,
		LuckBonusPercent = 0,
		FreeInventorySlots = 0,
		SpeedDivisorBonusPercent = 0,
		MinPurityRollFloor = 85.0,
		FinalCashMultiplier = 1.50,
		HasExclusiveTitleAndAura = true,
		Description = "x1.50 Revenus Finaux permanents • Titre & Aura Exclusifs",
		Badge = "👑 240/1365",
	},
}

local CodexModule = {}

local Entries: { CodexEntry } = {}
local EntriesByKey: { [string]: CodexEntry } = {}

local orderedMutationKeys = {
	"Normal",
	"Ionized",
	"ComicFoil",
	"Glitch",
	"Inked",
	"Antimatter",
}

-- 1. Indexation des 45 Tiers x 5 Espèces x 6 Mutations (1350 Anomalies de Base)
for tier = 1, 45 do
	local tierList = BlackHolesConfig.GetBlackHolesByTier(tier)
	for _, bhDef in ipairs(tierList) do
		local box = BlackHolesConfig.GetRollBox(bhDef.OriginBoxId)
		local boxPrice = box and box.Cost or 100

		for _, mutKey in ipairs(orderedMutationKeys) do
			local mutDef = MutationsModule.GetMutationById(mutKey)
			if mutDef then
				local key = bhDef.Id .. ":" .. mutDef.Id
				local loreText = (LoreDatabase[bhDef.Id] or "Une anomalie gravitationnelle fascinante.") .. " " .. (MutationDescriptions[mutDef.Id] or "")
				local badge = MutationBadges[mutDef.Id] or mutDef.Name
				local hint = string.format("Coffre : %s (Tier %d)", bhDef.OriginBoxId, bhDef.Tier)

				local rewardCredits = 0
				local rewardScrap = 0
				local rewardShards = 0
				local rewardLabel = ""

				if mutDef.Id == "Normal" then
					rewardCredits = math.floor(0.15 * boxPrice)
					rewardShards = 1
					rewardLabel = string.format("+$%d & +1 💎", rewardCredits)
				elseif mutDef.Id == "Ionized" then
					rewardScrap = math.floor(0.25 * boxPrice)
					rewardShards = 2
					rewardLabel = string.format("+%d Ferraille & +2 💎", rewardScrap)
				elseif mutDef.Id == "ComicFoil" then
					rewardScrap = math.floor(0.50 * boxPrice)
					rewardShards = 5
					rewardLabel = string.format("+%d Ferraille & +5 💎", rewardScrap)
				elseif mutDef.Id == "Glitch" then
					rewardScrap = math.floor(1.00 * boxPrice)
					rewardShards = 15
					rewardLabel = string.format("+%d Ferraille & +15 💎", rewardScrap)
				elseif mutDef.Id == "Inked" then
					rewardScrap = math.floor(2.00 * boxPrice)
					rewardShards = 40
					rewardLabel = string.format("+%d Ferraille & +40 💎", rewardScrap)
				elseif mutDef.Id == "Antimatter" then
					rewardScrap = math.floor(4.00 * boxPrice)
					rewardShards = 100
					rewardLabel = string.format("+%d Ferraille & +100 💎", rewardScrap)
				end

				local entry: CodexEntry = {
					Key = key,
					BlackHoleId = bhDef.Id,
					MutationId = mutDef.Id,
					Name = bhDef.Name,
					Tier = bhDef.Tier,
					RarityName = bhDef.RarityName,
					RarityColor = bhDef.RarityColor,
					VisualColor = bhDef.VisualColor,
					MutationBadge = badge,
					MutationName = mutDef.Name,
					Lore = loreText,
					UnlockHint = hint,
					BaseLuckMultiplier = bhDef.ItemLuckMultiplier,
					BaseDropMultiplier = bhDef.DropValueMultiplier * mutDef.ValueMultiplier,
					BaseSpawnInterval = math.max(0.05, bhDef.SpawnInterval / mutDef.SpeedDivisor),
					ScrapValue = BlackHolesConfig.GetScrapValue(bhDef.Id, mutDef.Id),
					RewardCredits = rewardCredits,
					RewardScrap = rewardScrap,
					RewardQuantumShards = rewardShards,
					RewardLabel = rewardLabel,
					IsApex = false,
				}

				table.insert(Entries, entry)
				EntriesByKey[key] = entry
			end
		end
	end
end

-- 2. Indexation des 15 Anomalies Apex (Slot 5)
for boxIdx = 1, 15 do
	local apexId = string.format("Apex_B%d", boxIdx)
	local bhDef = BlackHolesConfig.GetBlackHoleById(apexId)
	if bhDef then
		local box = BlackHolesConfig.GetRollBox(bhDef.OriginBoxId)
		local boxPrice = box and box.Cost or 100

		local key = bhDef.Id .. ":Normal"
		local loreText = (LoreDatabase[bhDef.Id] or "L'anomalie Apex ultime de sa catégorie dimensionnelle.")
		local hint = string.format("Coffre : %s (Slot 5 Apex)", bhDef.OriginBoxId)

		local rewardScrap = math.floor(3.00 * boxPrice)
		local rewardShards = 75
		local rewardLabel = string.format("+%d Ferraille & +75 💎", rewardScrap)

		local entry: CodexEntry = {
			Key = key,
			BlackHoleId = bhDef.Id,
			MutationId = "Normal",
			Name = bhDef.Name,
			Tier = bhDef.Tier,
			RarityName = bhDef.RarityName,
			RarityColor = bhDef.RarityColor,
			VisualColor = bhDef.VisualColor,
			MutationBadge = "👑 APEX",
			MutationName = "Anomalie Apex",
			Lore = loreText,
			UnlockHint = hint,
			BaseLuckMultiplier = bhDef.ItemLuckMultiplier,
			BaseDropMultiplier = bhDef.DropValueMultiplier,
			BaseSpawnInterval = bhDef.SpawnInterval,
			ScrapValue = BlackHolesConfig.GetScrapValue(bhDef.Id, "Normal"),
			RewardCredits = 0,
			RewardScrap = rewardScrap,
			RewardQuantumShards = rewardShards,
			RewardLabel = rewardLabel,
			IsApex = true,
		}

		table.insert(Entries, entry)
		EntriesByKey[key] = entry
	end
end

function CodexModule.GetTotalEntriesCount(): number
	return #Entries
end

function CodexModule.GetAllEntries(): { CodexEntry }
	return Entries
end

function CodexModule.GetEntryByKey(key: string): CodexEntry?
	return EntriesByKey[key]
end

CodexModule.GetEntry = CodexModule.GetEntryByKey

function CodexModule.GetMilestones(): { MilestoneReward }
	return MilestoneRewards
end

-- Calcul du pourcentage et statut de complétion pour une dimension donnée
-- Two-Tier Check (Section 3 du prompt) :
-- 1. Core Requirement: 100% des formes Standard (Normal) découvertes (les 3 tiers de la dimension)
-- 2. Mutation/Flexibility Allowance: Total découvertes dans la dimension >= math.ceil(totalForDim * 0.75)
function CodexModule.GetDimensionCompletion(dimensionId: number, unlockedEntriesMap: { [string]: boolean }): (number, number, number)
	local startTier = (dimensionId - 1) * 3 + 1
	local endTier = dimensionId * 3

	local totalForDim = 0
	local unlockedForDim = 0

	for _, entry in ipairs(Entries) do
		if not entry.IsApex and entry.Tier >= startTier and entry.Tier <= endTier then
			totalForDim += 1
			if unlockedEntriesMap[entry.Key] then
				unlockedForDim += 1
			end
		end
	end

	local percentage = 0
	if totalForDim > 0 then
		percentage = math.floor((unlockedForDim / totalForDim) * 100)
	end

	return percentage, unlockedForDim, totalForDim
end

-- Évaluation détaillée de la porte d'accès Two-Tier 75%
export type DimensionProgressionStatus = {
	CanProgress: boolean,
	BaseUnlocked: number,
	BaseRequired: number,
	AllBaseDiscovered: boolean,
	TotalUnlocked: number,
	FlexibleRequired: number,
	ThresholdReached: boolean,
	Reason: string?,
}

function CodexModule.CheckDimensionUnlock(dimensionId: number, unlockedEntriesMap: { [string]: boolean }): DimensionProgressionStatus
	local startTier = (dimensionId - 1) * 3 + 1
	local endTier = dimensionId * 3

	local tiersWithNormal: { [number]: boolean } = {}
	local totalUnlocked = 0
	local totalPossible = 0

	for _, entry in ipairs(Entries) do
		if not entry.IsApex and entry.Tier >= startTier and entry.Tier <= endTier then
			totalPossible += 1
			local isUnlocked = unlockedEntriesMap[entry.Key] == true
			if isUnlocked then
				totalUnlocked += 1
				if entry.MutationId == "Normal" then
					tiersWithNormal[entry.Tier] = true
				end
			end
		end
	end

	local baseRequired = (endTier - startTier + 1) -- 3 Tiers par Dimension
	local baseUnlocked = 0
	for t = startTier, endTier do
		if tiersWithNormal[t] then
			baseUnlocked += 1
		end
	end

	-- Barrière du Codex progressive par palier de Dimension (Early accessible -> Mid-Game Forge -> Late-Game Tryhard)
	-- D1-D3 : 5/18 (3 Normales + 2 variantes Ionized/Foil)
	-- D4-D6 : 8/18 (3 Normales + 5 variantes -> oblige à compléter les Ionized + 2 Foil via Forge 5x)
	-- D7-D9 : 9/18 (3 Normales + 6 variantes -> 50% de la strate, maîtrise complète Foil)
	-- D10-D11 : 10/18 (3 Normales + 7 variantes -> transition lissée vers Glitch)
	-- D12-D13 : 11/18 (3 Normales + 8 variantes -> maîtrise Glitch via Forge 5x)
	-- D14-D15 : 12/18 (3 Normales + 9 variantes -> Endgame Tryhard soutenu sans falaise brutale)
	local requiredByDim = 5
	if dimensionId >= 14 then
		requiredByDim = 12
	elseif dimensionId >= 12 then
		requiredByDim = 11
	elseif dimensionId >= 10 then
		requiredByDim = 10
	elseif dimensionId >= 7 then
		requiredByDim = 9
	elseif dimensionId >= 4 then
		requiredByDim = 8
	end
	local flexibleRequired = math.clamp(requiredByDim, baseRequired, totalPossible > 0 and totalPossible or 18)
	local allBaseDiscovered = (baseUnlocked >= baseRequired) and (baseRequired > 0)
	local thresholdReached = totalUnlocked >= flexibleRequired

	local canProgress = allBaseDiscovered and thresholdReached
	local reason = nil
	if not allBaseDiscovered then
		reason = string.format("Découvrez les %d formes Standard de la Dim %d (%d/%d)", baseRequired, dimensionId, baseUnlocked, baseRequired)
	elseif not thresholdReached then
		reason = string.format("Complétez au moins %d anomalies dans la Dim %d (%d/%d)", flexibleRequired, dimensionId, totalUnlocked, flexibleRequired)
	end

	return {
		CanProgress = canProgress,
		BaseUnlocked = baseUnlocked,
		BaseRequired = baseRequired,
		AllBaseDiscovered = allBaseDiscovered,
		TotalUnlocked = totalUnlocked,
		FlexibleRequired = flexibleRequired,
		ThresholdReached = thresholdReached,
		Reason = reason,
	}
end

-- Calcul de la complétion du Codex pour un Tier spécifique (ex: Tier 1 -> 6 mutations)
function CodexModule.GetTierCompletion(tier: number, unlockedEntriesMap: { [string]: boolean }): (number, number, number)
	local totalForTier = 0
	local unlockedForTier = 0

	for _, entry in ipairs(Entries) do
		if not entry.IsApex and entry.Tier == tier then
			totalForTier += 1
			if unlockedEntriesMap[entry.Key] then
				unlockedForTier += 1
			end
		end
	end

	local percentage = 0
	if totalForTier > 0 then
		percentage = math.floor((unlockedForTier / totalForTier) * 100)
	end

	return percentage, unlockedForTier, totalForTier
end

-- Nombre d'entrées requises pour atteindre le seuil dans une dimension
function CodexModule.GetRequiredCountFor75Percent(dimensionId: number): number
	local status = CodexModule.CheckDimensionUnlock(dimensionId, {})
	return status.FlexibleRequired
end

export type SpeciesGroup = {
	BlackHoleId: string,
	Name: string,
	Tier: number,
	RarityName: string,
	RarityColor: Color3,
	Entries: { CodexEntry },
}

export type TierSpeciesGroup = {
	Tier: number,
	RarityName: string,
	RarityColor: Color3,
	Species: { SpeciesGroup },
}

-- Retourne les 3 Tiers d'une Dimension groupés par Espèce (5 espèces x 6 mutations ordonnées Normal -> Antimatter)
function CodexModule.GetDimensionSpeciesGroups(dimensionId: number): { TierSpeciesGroup }
	local startTier = (dimensionId - 1) * 3 + 1
	local endTier = dimensionId * 3
	local groups: { TierSpeciesGroup } = {}

	for tier = startTier, endTier do
		local tierList = BlackHolesConfig.GetBlackHolesByTier(tier)
		if #tierList > 0 then
			local speciesList: { SpeciesGroup } = {}
			for _, bhDef in ipairs(tierList) do
				local speciesEntries: { CodexEntry } = {}
				for _, mutKey in ipairs(orderedMutationKeys) do
					local entry = EntriesByKey[bhDef.Id .. ":" .. mutKey]
					if entry then
						table.insert(speciesEntries, entry)
					end
				end
				table.insert(speciesList, {
					BlackHoleId = bhDef.Id,
					Name = bhDef.Name,
					Tier = bhDef.Tier,
					RarityName = bhDef.RarityName,
					RarityColor = bhDef.RarityColor,
					Entries = speciesEntries,
				})
			end
			table.insert(groups, {
				Tier = tier,
				RarityName = tierList[1].RarityName,
				RarityColor = tierList[1].RarityColor,
				Species = speciesList,
			})
		end
	end

	return groups
end

-- Retourne les 15 Anomalies Apex triées par Tier / Coffre
function CodexModule.GetApexEntries(): { CodexEntry }
	local apexList: { CodexEntry } = {}
	for _, entry in ipairs(Entries) do
		if entry.IsApex then
			table.insert(apexList, entry)
		end
	end
	table.sort(apexList, function(a, b)
		return a.Tier < b.Tier
	end)
	return apexList
end

return table.freeze(CodexModule)
