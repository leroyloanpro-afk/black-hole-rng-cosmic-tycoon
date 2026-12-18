--!strict
-- MonetizationConfig.luau : Écosystème complet Robux, Dopamine Triggers, Cristaux -> Packs, Slots de Baies, Cosmétiques & Battle Pass
local RunService = game:GetService("RunService")
local MarketplaceService = game:GetService("MarketplaceService")

export type ProductCategory = "Starter" | "CrystalPasses" | "DopamineTriggers" | "BaySlots" | "BattlePass" | "Cosmetics"

export type ProductDef = {
	Key: string,
	Id: number,
	Name: string,
	Description: string,
	PriceRobux: number,
	Type: "GamePass" | "DevProduct",
	Category: ProductCategory,
	Icon: string,
	BadgeText: string?,
	AccentColor: Color3,
	IsPaidRandom: boolean?,
	OddsDisclosure: string?,
	GiftProductId: number?,
}

export type BattlePassReward = {
	Tier: number,
	XPRequired: number,
	FreeLabel: string,
	FreeType: "Crystals" | "Credits" | "Shards" | "FreePack",
	FreeAmount: number,
	PremiumLabel: string,
	PremiumType: "Crystals" | "Shards" | "SlotUpgrade" | "CosmeticTrail" | "CosmeticAura" | "AntimatterToken" | "ApexPack",
	PremiumAmount: number,
	PremiumItemId: string?,
}

export type ForeverPackStep = {
	Step: number,
	IsFree: boolean,
	PriceRobux: number,
	ProductKey: string?,
	Label: string,
	Icon: string,
	RewardType: "Crystals" | "Credits" | "Shards" | "RareRoll" | "MythicRoll" | "SlotUpgrade" | "Fever",
	Amount: number,
}

local Products: { [string]: ProductDef } = {
	-- 1. STARTER PACK D'ANCRAGE (-80%)
	StarterPackVoid = {
		Key = "StarterPackVoid",
		Id = 3743409236,
		Name = "🎁 Starter Pack : Architecte du Vide",
		Description = "1 Trou Noir Mythique (Rang S) + 50 💎 Cristaux (5 Packs) + Baie #1 Surchargée ★Or (x1.5 GPM) + Trail Vitesse (+50% WalkSpeed) !",
		PriceRobux = 99,
		Type = "DevProduct",
		Category = "Starter",
		Icon = "🎁",
		BadgeText = "OFFRE UNIQUE -80%",
		AccentColor = Color3.fromRGB(255, 200, 0),
		IsPaidRandom = true,
		OddsDisclosure = "100% Trou Noir Mythique (Rang S aléatoire parmi les Mythiques de votre Dimension).",
	},

	-- 2. PASSES CRISTAUX, AUTO-RAMASSEUR & VITESSE RNG
	AutoCollectorPass = {
		Key = "AutoCollectorPass",
		Id = 2121176314,
		GiftProductId = 3743409796,
		Name = "🤖 Auto-Ramasseur & Drone Aimant",
		Description = "Débloque un Drone 3D qui aspire automatiquement tous les Cristaux qui tombent sur l'île vers vous !",
		PriceRobux = 249,
		Type = "GamePass",
		Category = "CrystalPasses",
		Icon = "🤖",
		BadgeText = "BEST-SELLER",
		AccentColor = Color3.fromRGB(0, 240, 255),
	},
	CrystalIntensityPass = {
		Key = "CrystalIntensityPass",
		Id = 2121740307,
		GiftProductId = 3743409804,
		Name = "☄️ Intensificateur de Cristaux x2",
		Description = "Double la fréquence de chute des cristaux du ciel, x2 cristaux par ramassage et +5% de chance brute de Noyaux Prismatiques (8% vs 3%) !",
		PriceRobux = 349,
		Type = "GamePass",
		Category = "CrystalPasses",
		Icon = "☄️",
		BadgeText = "x2 PACKS",
		AccentColor = Color3.fromRGB(255, 140, 0),
	},
	FastAutoRoll = {
		Key = "FastAutoRoll",
		Id = 2120780339,
		GiftProductId = 3743409810,
		Name = "⚡ Mode Turbo (1.2s) & Auto-Roll",
		Description = "Ouvre les packs 3x plus vite (1.2s) et enchaîne automatiquement les ouvertures dès que vos Cristaux sont prêts !",
		PriceRobux = 399,
		Type = "GamePass",
		Category = "CrystalPasses",
		Icon = "⚡",
		BadgeText = "AUTO-FARM",
		AccentColor = Color3.fromRGB(0, 255, 160),
	},
	AFKFactoryBundle = {
		Key = "AFKFactoryBundle",
		Id = 2121134331,
		GiftProductId = 3743409816,
		Name = "⚡ Bundle Usine AFK (-25%)",
		Description = "Débloque d'un coup : 🤖 Auto-Ramasseur + 🔄 Auto-Roll Turbo + ☄️ Cristaux x2 à vie (-25% sur le bundle) !",
		PriceRobux = 699,
		Type = "GamePass",
		Category = "CrystalPasses",
		Icon = "🏭",
		BadgeText = "PACK AFK -25%",
		AccentColor = Color3.fromRGB(0, 255, 220),
	},
	CelestialGuaranteedRoll = {
		Key = "CelestialGuaranteedRoll",
		Id = 3743409531,
		Name = "🌌 Tirage Céleste (Rare/Mythique/Apex Garanti)",
		Description = "Supprime les Communs & Inhabituels ! Garantit un Rare, Mythique ou Apex en Rang S/Z de votre Dimension !",
		PriceRobux = 49,
		Type = "DevProduct",
		Category = "DopamineTriggers",
		Icon = "🌌",
		BadgeText = "0% COMMUNS",
		AccentColor = Color3.fromRGB(160, 80, 255),
		IsPaidRandom = true,
		OddsDisclosure = "80% Rare / 18% Mythique / 2% Anomalie Apex (75% Rang S / 25% Rang Z).",
	},
	MultiOpen5x = {
		Key = "MultiOpen5x",
		Id = 2120552355,
		GiftProductId = 3743409823,
		Name = "📦 Penta-Roll (Ouverture 5x)",
		Description = "Ouvre 5 Packs de Cristaux simultanément en un seul clic.",
		PriceRobux = 199,
		Type = "GamePass",
		Category = "CrystalPasses",
		Icon = "📦",
		BadgeText = "5X ROLL",
		AccentColor = Color3.fromRGB(255, 180, 0),
	},
	MultiOpen10x = {
		Key = "MultiOpen10x",
		Id = 2120816331,
		GiftProductId = 3743409831,
		Name = "🔥 Décryptage Décimal (Ouverture 10x)",
		Description = "Ouvre 10 Packs de Cristaux simultanément pour faire exploser votre Pity !",
		PriceRobux = 499,
		Type = "GamePass",
		Category = "CrystalPasses",
		Icon = "🔥",
		BadgeText = "10X ROLL",
		AccentColor = Color3.fromRGB(255, 60, 90),
	},
	SuperLuckPass = {
		Key = "SuperLuckPass",
		Id = 2121086317,
		GiftProductId = 3743409887,
		Name = "🍀 Super Luck & Pureté 85%+",
		Description = "Double les chances de Mutations rares et garantit une pureté minimale de 85.0% sur tous vos tirages !",
		PriceRobux = 699,
		Type = "GamePass",
		Category = "CrystalPasses",
		Icon = "🍀",
		BadgeText = "WHALE LUCK",
		AccentColor = Color3.fromRGB(80, 255, 120),
	},
	ExtraSlots100 = {
		Key = "ExtraSlots100",
		Id = 2120624343,
		GiftProductId = 3743409898,
		Name = "🎒 +150 Slots Vault",
		Description = "Agrandit définitivement votre inventaire de 150 places pour ne jamais bloquer l'Auto-Roll.",
		PriceRobux = 199,
		Type = "GamePass",
		Category = "CrystalPasses",
		Icon = "🎒",
		BadgeText = "+150 SLOTS",
		AccentColor = Color3.fromRGB(160, 140, 255),
	},

	-- 3. AMÉLIORATION & DÉBLOCAGE DES SLOTS DE BAIES
	OmegaBays = {
		Key = "OmegaBays",
		Id = 2120558339,
		GiftProductId = 3743409906,
		Name = "👑 VIP & +2 Baies Oméga (Slots 7 & 8)",
		Description = "Débloque définitivement les Baies 7 et 8 + Bonus +25% Cash permanent + Tag [👑 VIP].",
		PriceRobux = 499,
		Type = "GamePass",
		Category = "BaySlots",
		Icon = "👑",
		BadgeText = "VIP OMÉGA",
		AccentColor = Color3.fromRGB(255, 215, 0),
	},
	UnlockNextBay = {
		Key = "UnlockNextBay",
		Id = 3743409540,
		Name = "🔓 Débloquer le Prochain Slot de Baie",
		Description = "Déverrouille immédiatement une Baie supplémentaire sans attendre la Dimension requise !",
		PriceRobux = 99,
		Type = "DevProduct",
		Category = "BaySlots",
		Icon = "🔓",
		BadgeText = "+1 BAIE ACTIVE",
		AccentColor = Color3.fromRGB(0, 255, 180),
	},
	UpgradeBaySlotGold = {
		Key = "UpgradeBaySlotGold",
		Id = 3743409549,
		Name = "⬆️ Surcharger un Slot de Baie (★Or x1.5 / ★★Quantum x2.0)",
		Description = "Améliore définitivement un Slot de Baie en Or Solaire (x1.5 GPM) puis Quantum (x2.0 GPM) pour tout Trou Noir posé dessus !",
		PriceRobux = 99,
		Type = "DevProduct",
		Category = "BaySlots",
		Icon = "⬆️",
		BadgeText = "x1.5 / x2.0 GPM",
		AccentColor = Color3.fromRGB(255, 195, 0),
	},

	-- 4. DÉCLENCHEURS DE DOPAMINE (MICROTRANSACTIONS CONTEXTUELLES)
	NearMissSecondChance = {
		Key = "NearMissSecondChance",
		Id = 3743409556,
		Name = "⏪ Seconde Chance : Capturer le Voisin Rare !",
		Description = "Vous avez frôlé un Mythique ou un Apex à 1 case près ! Capturez-le immédiatement avant qu'il ne disparaisse !",
		PriceRobux = 39,
		Type = "DevProduct",
		Category = "DopamineTriggers",
		Icon = "⏪",
		BadgeText = "NEAR-MISS !",
		AccentColor = Color3.fromRGB(255, 70, 70),
	},
	RerollRankSZ = {
		Key = "RerollRankSZ",
		Id = 3743409564,
		Name = "🎲 Surcharge Pureté : Rang S ou Z Garanti (100%+)",
		Description = "Propulse immédiatement votre dernier Trou Noir (ou le meilleur équipé) en Rang S ou Z Halo Doré avec Trait Légendaire !",
		PriceRobux = 79,
		Type = "DevProduct",
		Category = "DopamineTriggers",
		Icon = "🎲",
		BadgeText = "RANG S/Z 100%",
		AccentColor = Color3.fromRGB(255, 215, 0),
		IsPaidRandom = true,
		OddsDisclosure = "55% Rang S (Pureté 102%–114.5%) / 45% Rang Z Halo Doré (Pureté 116%–125%) + Trait Légendaire.",
	},
	InstantAntimatter = {
		Key = "InstantAntimatter",
		Id = 3743409570,
		Name = "✨ Injection d'Antimatière Directe (x2.50 GPM)",
		Description = "Transforme instantanément la mutation de votre Trou Noir en ANTIMATIÈRE sans sacrifier 5 doublons !",
		PriceRobux = 149,
		Type = "DevProduct",
		Category = "DopamineTriggers",
		Icon = "✨",
		BadgeText = "MUTATION MAX",
		AccentColor = Color3.fromRGB(210, 60, 255),
	},
	FinishCrystalGauge = {
		Key = "FinishCrystalGauge",
		Id = 3743409573,
		Name = "⚡ Charger +30 Cristaux de Pack Immédiats",
		Description = "Ajoute instantanément +30 💎 Cristaux (3 Packs prêts à ouvrir immédiatement) !",
		PriceRobux = 19,
		Type = "DevProduct",
		Category = "DopamineTriggers",
		Icon = "💎",
		BadgeText = "+3 PACKS",
		AccentColor = Color3.fromRGB(0, 240, 255),
	},
	CrystalStormBoost = {
		Key = "CrystalStormBoost",
		Id = 3743409579,
		Name = "☄️ Pluie Intensive de Cristaux Dorés (x2 Intensité)",
		Description = "Fait pleuvoir immédiatement 14 Cristaux Dorés & Prismatiques du ciel sur votre station + 5 min d'Intensité x2 !",
		PriceRobux = 49,
		Type = "DevProduct",
		Category = "DopamineTriggers",
		Icon = "☄️",
		BadgeText = "TEMPÊTE 3D",
		AccentColor = Color3.fromRGB(255, 160, 20),
	},
	SkipPity10 = {
		Key = "SkipPity10",
		Id = 3743409584,
		Name = "⏩ Sauter +25 Tirages de Pity",
		Description = "Avance immédiatement vos compteurs de Pity Rare et Mythique de +25.",
		PriceRobux = 39,
		Type = "DevProduct",
		Category = "DopamineTriggers",
		Icon = "⏩",
		BadgeText = "+25 PITY",
		AccentColor = Color3.fromRGB(0, 210, 255),
	},
	ForceAnomaly = {
		Key = "ForceAnomaly",
		Id = 3743409678,
		Name = "💥 Forcer le Mythique Immédiat (Pity MAX)",
		Description = "Remplit votre jauge Pity Mythique à 100% (250/250) : le prochain pack donne le Mythique garanti !",
		PriceRobux = 99,
		Type = "DevProduct",
		Category = "DopamineTriggers",
		Icon = "💥",
		BadgeText = "100% MYTHIQUE",
		AccentColor = Color3.fromRGB(255, 80, 120),
	},
	SummonApexDirect = {
		Key = "SummonApexDirect",
		Id = 3743409686,
		Name = "🌌 Capsule Faille Apex (85% Mythique / 15% APEX)",
		Description = "Élimine tous les bas tiers ! 85% Mythique ou 15% ANOMALIE APEX (x1500 chance) en Rang S/Z !",
		PriceRobux = 249,
		Type = "DevProduct",
		Category = "DopamineTriggers",
		Icon = "🌌",
		BadgeText = "15% APEX !",
		AccentColor = Color3.fromRGB(255, 40, 100),
		IsPaidRandom = true,
		OddsDisclosure = "85% Mythique / 15% Anomalie Apex (Rang Z Antimatière garanti si Apex).",
	},
	ServerSuperLuckTotem = {
		Key = "ServerSuperLuckTotem",
		Id = 3743409695,
		Name = "🗿 Totem Serveur : x2 Luck & Cristaux (10m)",
		Description = "Active x2 Cristaux & x2 Luck Mutation pour TOUS les joueurs du serveur pendant 10 min + Annonce Globale !",
		PriceRobux = 149,
		Type = "DevProduct",
		Category = "DopamineTriggers",
		Icon = "🗿",
		BadgeText = "BOOST SERVEUR",
		AccentColor = Color3.fromRGB(255, 200, 40),
	},
	LimitedEclipsePack = {
		Key = "LimitedEclipsePack",
		Id = 3743409697,
		Name = "⏳ Pack Rotation 48h : Singularité Éclipsée",
		Description = "Offre Limitée 48h : 1 Trou Noir Rare/Mythique MUTÉ GARANTI (Glitch/Inked/Antimatière, Rang S/Z) + 60 💎 !",
		PriceRobux = 179,
		Type = "DevProduct",
		Category = "Starter",
		Icon = "⏳",
		BadgeText = "LIMITÉ 48H",
		AccentColor = Color3.fromRGB(200, 90, 255),
		IsPaidRandom = true,
		OddsDisclosure = "65% Rare / 35% Mythique • Mutation 33.3% Glitch / 33.3% Inked / 33.3% Antimatière (70% Rang S / 30% Rang Z).",
	},
	ForeverPackTier1 = {
		Key = "ForeverPackTier1",
		Id = 3743409704,
		Name = "♾️ Forever Pack Palier 1",
		Description = "Débloque le palier Forever Pack et révèle la suite gratuite !",
		PriceRobux = 29,
		Type = "DevProduct",
		Category = "DopamineTriggers",
		Icon = "♾️",
		AccentColor = Color3.fromRGB(0, 240, 255),
	},
	ForeverPackTier2 = {
		Key = "ForeverPackTier2",
		Id = 3743409710,
		Name = "♾️ Forever Pack Palier 2",
		Description = "Débloque le palier Forever Pack Supérieur !",
		PriceRobux = 49,
		Type = "DevProduct",
		Category = "DopamineTriggers",
		Icon = "♾️",
		AccentColor = Color3.fromRGB(255, 195, 0),
	},
	ForeverPackTier3 = {
		Key = "ForeverPackTier3",
		Id = 3743409715,
		Name = "♾️ Forever Pack Palier 3",
		Description = "Débloque le palier Forever Pack Mythique !",
		PriceRobux = 99,
		Type = "DevProduct",
		Category = "DopamineTriggers",
		Icon = "♾️",
		AccentColor = Color3.fromRGB(255, 80, 140),
		IsPaidRandom = true,
		OddsDisclosure = "100% Trou Noir Mythique (Rang S/Z aléatoire) ou Palier Forever Pack.",
	},
	ForeverPackTier4 = {
		Key = "ForeverPackTier4",
		Id = 3743409721,
		Name = "♾️ Forever Pack Palier 4",
		Description = "Débloque le palier Forever Pack Oméga !",
		PriceRobux = 179,
		Type = "DevProduct",
		Category = "DopamineTriggers",
		Icon = "♾️",
		AccentColor = Color3.fromRGB(200, 70, 255),
	},

	-- 5. PASSE DE COMBAT (SAISON 1 : L'ÈRE DES CRISTAUX)
	BattlePassPremium = {
		Key = "BattlePassPremium",
		Id = 2120468339,
		GiftProductId = 3743409912,
		Name = "👑 Passe de Combat PREMIUM (Saison 1)",
		Description = "Débloque la voie Premium sur les 30 Paliers : Cosmétiques exclusifs, Surcharges de Slots, Jetons Antimatière & Apex !",
		PriceRobux = 399,
		Type = "GamePass",
		Category = "BattlePass",
		Icon = "🎟️",
		BadgeText = "SAISON 1",
		AccentColor = Color3.fromRGB(255, 215, 0),
	},
	SkipBattlePassTier = {
		Key = "SkipBattlePassTier",
		Id = 3743409725,
		Name = "⏭️ Acheter +1 Palier du Passe",
		Description = "Monte immédiatement au palier supérieur du Passe de Combat !",
		PriceRobux = 29,
		Type = "DevProduct",
		Category = "BattlePass",
		Icon = "⏭️",
		BadgeText = "+1 PALIER",
		AccentColor = Color3.fromRGB(0, 230, 255),
	},

	-- 6. COSMÉTIQUES & VITESSE DE COURSE
	TrailTachyon = {
		Key = "TrailTachyon",
		Id = 2122232281,
		GiftProductId = 3743409920,
		Name = "⚡ Trail Cosmétique : Éclair Tachyon (+50% Vitesse)",
		Description = "Un sillage néon cyan/doré derrière votre avatar + +50% de vitesse de course (24 WalkSpeed) pour ramasser les cristaux !",
		PriceRobux = 149,
		Type = "GamePass",
		Category = "Cosmetics",
		Icon = "👟",
		BadgeText = "+50% VITESSE",
		AccentColor = Color3.fromRGB(0, 255, 230),
	},
	AuraEventHorizon = {
		Key = "AuraEventHorizon",
		Id = 2120708341,
		GiftProductId = 3743409926,
		Name = "🌌 Aura Cosmétique : Souverain de l'Horizon",
		Description = "Entoure votre avatar d'un anneau d'accrétion gravitationnel doré et violet + +1 💎 Cristal bonus par ramassage !",
		PriceRobux = 199,
		Type = "GamePass",
		Category = "Cosmetics",
		Icon = "✨",
		BadgeText = "AURA PRESTIGE",
		AccentColor = Color3.fromRGB(190, 80, 255),
	},
}

-- Génération des 30 Paliers du Passe de Combat (courbe progressive : 120 XP Palier 1 -> 15 000 XP Palier 30)
local BattlePassTiers: { BattlePassReward } = {}
do
	for tier = 1, 30 do
		local rawXp = 110 * tier + 13 * tier * tier
		local xpReq = if tier == 30 then 15000 else math.max(100, math.round(rawXp / 25) * 25)
		local freeType: "Crystals" | "Credits" | "Shards" | "FreePack" = "Crystals"
		local freeAmt = 10 + (tier * 2)
		local freeLbl = string.format("+%d 💎 Cristaux", freeAmt)

		if tier % 3 == 0 then
			freeType = "Shards"
			freeAmt = 5 * tier
			freeLbl = string.format("+%d 🔮 Éclats", freeAmt)
		elseif tier % 5 == 0 then
			freeType = "Crystals"
			freeAmt = 30
			freeLbl = "📦 +30 💎 (3 Packs)"
		end

		local premType: "Crystals" | "Shards" | "SlotUpgrade" | "CosmeticTrail" | "CosmeticAura" | "AntimatterToken" | "ApexPack" = "Crystals"
		local premAmt = 30 + (tier * 5)
		local premLbl = string.format("👑 +%d 💎 Cristaux", premAmt)
		local premItem: string? = nil

		if tier == 1 then
			premType = "CosmeticTrail"
			premAmt = 1
			premItem = "TrailTachyon"
			premLbl = "👟 Trail Tachyon (+50% Vitesse)"
		elseif tier == 5 or tier == 15 or tier == 25 then
			premType = "SlotUpgrade"
			premAmt = 1
			premLbl = "⬆️ +1 Surcharge de Slot Baie (★Or x1.5)"
		elseif tier == 10 or tier == 20 then
			premType = "AntimatterToken"
			premAmt = 1
			premLbl = "✨ Mutation Antimatière Directe"
		elseif tier == 12 then
			premType = "CosmeticAura"
			premAmt = 1
			premItem = "AuraEventHorizon"
			premLbl = "🌌 Aura Horizon des Événements"
		elseif tier == 30 then
			premType = "ApexPack"
			premAmt = 1
			premLbl = "🌌 ANOMALIE APEX GARANTIE (Rang Z) !"
		end

		table.insert(BattlePassTiers, {
			Tier = tier,
			XPRequired = xpReq,
			FreeLabel = freeLbl,
			FreeType = freeType,
			FreeAmount = freeAmt,
			PremiumLabel = premLbl,
			PremiumType = premType,
			PremiumAmount = premAmt,
			PremiumItemId = premItem,
		})
	end
end

local MonetizationModule = {}

function MonetizationModule.GetProducts(): { [string]: ProductDef }
	return Products
end

function MonetizationModule.GetProduct(productKey: string): ProductDef?
	return Products[productKey]
end

function MonetizationModule.GetProductById(productId: number): ProductDef?
	for _, prod in pairs(Products) do
		if prod.Id == productId then
			return prod
		end
	end
	return nil
end

function MonetizationModule.GetPassByGiftProductId(productId: number): ProductDef?
	for _, prod in pairs(Products) do
		if prod.Type == "GamePass" and prod.GiftProductId == productId then
			return prod
		end
	end
	return nil
end

function MonetizationModule.GetBattlePassTiers(): { BattlePassReward }
	return BattlePassTiers
end

function MonetizationModule.GetBattlePassMaxXP(): number
	local last = BattlePassTiers[#BattlePassTiers]
	return last and last.XPRequired or 15000
end

function MonetizationModule.GetBattlePassTierFromXP(xp: number): (number, number, number)
	local curTier = 0
	local prevReq = 0
	for _, tDef in ipairs(BattlePassTiers) do
		if xp >= tDef.XPRequired then
			curTier = tDef.Tier
			prevReq = tDef.XPRequired
		else
			return curTier, prevReq, tDef.XPRequired
		end
	end
	local maxXp = MonetizationModule.GetBattlePassMaxXP()
	return #BattlePassTiers, maxXp, maxXp
end

-- Coût en Cristaux pour ouvrir 1 Pack selon la Dimension du coffre
function MonetizationModule.GetCrystalPackCost(boxDim: number?): number
	local d = math.clamp(math.floor(boxDim or 1), 1, 15)
	local base = 10 + (d - 1) * 5
	local curve = (d > 4) and math.floor(((d - 4) ^ 1.80) * 2.8) or 0
	return base + curve
end

-- Paliers infinis du Forever Pack Cosmique (Gratuit -> Gratuit -> Robux)
function MonetizationModule.GetForeverPackStep(stepIndex: number): ForeverPackStep
	local s = math.max(1, math.floor(stepIndex))
	if s % 3 ~= 0 then
		if s % 3 == 1 then
			local amt = 12 + math.min(40, math.floor(s / 3) * 4)
			return {
				Step = s,
				IsFree = true,
				PriceRobux = 0,
				ProductKey = nil,
				Label = string.format("+%d 💎 Cristaux", amt),
				Icon = "💎",
				RewardType = "Crystals",
				Amount = amt,
			}
		else
			if s == 5 or s % 12 == 5 then
				return {
					Step = s,
					IsFree = true,
					PriceRobux = 0,
					ProductKey = nil,
					Label = "1x Tirage Rare+ [Rang A/S]",
					Icon = "🎲",
					RewardType = "RareRoll",
					Amount = 1,
				}
			elseif s == 8 or s % 15 == 8 then
				return {
					Step = s,
					IsFree = true,
					PriceRobux = 0,
					ProductKey = nil,
					Label = "+1 Slot Baie ★Or (x1.5)",
					Icon = "⬆️",
					RewardType = "SlotUpgrade",
					Amount = 1,
				}
			else
				local amt = 10 + math.min(50, s * 2)
				return {
					Step = s,
					IsFree = true,
					PriceRobux = 0,
					ProductKey = nil,
					Label = string.format("+%d 🔮 Éclats", amt),
					Icon = "🔮",
					RewardType = "Shards",
					Amount = amt,
				}
			end
		end
	end

	local gateNum = math.floor(s / 3)
	if gateNum == 1 then
		return {
			Step = s,
			IsFree = false,
			PriceRobux = 29,
			ProductKey = "ForeverPackTier1",
			Label = "+45 💎 Cristaux",
			Icon = "💎",
			RewardType = "Crystals",
			Amount = 45,
		}
	elseif gateNum == 2 then
		return {
			Step = s,
			IsFree = false,
			PriceRobux = 49,
			ProductKey = "ForeverPackTier2",
			Label = "+80 💎 Cristaux",
			Icon = "🔥",
			RewardType = "Crystals",
			Amount = 80,
		}
	elseif gateNum == 3 then
		return {
			Step = s,
			IsFree = false,
			PriceRobux = 99,
			ProductKey = "ForeverPackTier3",
			Label = "1x MYTHIQUE [Rang S/Z]",
			Icon = "🌌",
			RewardType = "MythicRoll",
			Amount = 1,
		}
	end

	local mod = (gateNum - 4) % 3
	if mod == 0 then
		return {
			Step = s,
			IsFree = false,
			PriceRobux = 49,
			ProductKey = "ForeverPackTier2",
			Label = "+90 💎 Cristaux",
			Icon = "💎",
			RewardType = "Crystals",
			Amount = 90,
		}
	elseif mod == 1 then
		return {
			Step = s,
			IsFree = false,
			PriceRobux = 99,
			ProductKey = "ForeverPackTier3",
			Label = "1x MYTHIQUE [Rang S/Z]",
			Icon = "🌌",
			RewardType = "MythicRoll",
			Amount = 1,
		}
	else
		return {
			Step = s,
			IsFree = false,
			PriceRobux = 179,
			ProductKey = "ForeverPackTier4",
			Label = "Surcharge Slot + 150 💎",
			Icon = "👑",
			RewardType = "SlotUpgrade",
			Amount = 1,
		}
	end
end

function MonetizationModule.GetRotationRemainingSeconds(nowSec: number?): number
	local t = nowSec or os.time()
	local period = 48 * 3600
	return period - (t % period)
end

function MonetizationModule.IsStudioSandbox(): boolean
	return RunService:IsStudio()
end

local _dynamicPriceCache: { [string]: number } = {}
local _dynamicGiftPriceCache: { [string]: number } = {}
local _prewarmStarted = false

function MonetizationModule.GetCachedRobuxPrice(productKey: string): number
	local cached = _dynamicPriceCache[productKey]
	if cached then
		return cached
	end
	local prod = Products[productKey]
	return prod and prod.PriceRobux or 0
end

function MonetizationModule.GetCachedGiftRobuxPrice(productKey: string): number
	local cached = _dynamicGiftPriceCache[productKey]
	if cached then
		return cached
	end
	local prod = Products[productKey]
	return prod and prod.PriceRobux or 0
end

function MonetizationModule.FetchDynamicPriceAsync(productKey: string): number
	local prod = Products[productKey]
	if not prod then
		return 0
	end
	if _dynamicPriceCache[productKey] then
		return _dynamicPriceCache[productKey]
	end
	if prod.Id <= 0 then
		return prod.PriceRobux
	end
	local infoType = if prod.Type == "GamePass" then Enum.InfoType.GamePass else Enum.InfoType.Product
	local ok, info = pcall(function()
		return MarketplaceService:GetProductInfo(prod.Id, infoType)
	end)
	if ok and type(info) == "table" and type(info.PriceInRobux) == "number" and info.PriceInRobux > 0 then
		_dynamicPriceCache[productKey] = info.PriceInRobux
		return info.PriceInRobux
	end
	return prod.PriceRobux
end

function MonetizationModule.FetchDynamicGiftPriceAsync(productKey: string): number
	local prod = Products[productKey]
	if not prod then
		return 0
	end
	if _dynamicGiftPriceCache[productKey] then
		return _dynamicGiftPriceCache[productKey]
	end
	if not prod.GiftProductId or prod.GiftProductId <= 0 then
		return prod.PriceRobux
	end
	local ok, info = pcall(function()
		return MarketplaceService:GetProductInfo(prod.GiftProductId, Enum.InfoType.Product)
	end)
	if ok and type(info) == "table" and type(info.PriceInRobux) == "number" and info.PriceInRobux > 0 then
		_dynamicGiftPriceCache[productKey] = info.PriceInRobux
		return info.PriceInRobux
	end
	return prod.PriceRobux
end

function MonetizationModule.PrewarmAllDynamicPricesAsync(onUpdated: (() -> ())?)
	if _prewarmStarted then
		return
	end
	_prewarmStarted = true
	task.spawn(function()
		local changed = false
		for key, prod in pairs(Products) do
			local oldPrice = _dynamicPriceCache[key] or prod.PriceRobux
			local newPrice = MonetizationModule.FetchDynamicPriceAsync(key)
			if newPrice ~= oldPrice then
				changed = true
			end
			if prod.GiftProductId and prod.GiftProductId > 0 then
				local oldGift = _dynamicGiftPriceCache[key] or prod.PriceRobux
				local newGift = MonetizationModule.FetchDynamicGiftPriceAsync(key)
				if newGift ~= oldGift then
					changed = true
				end
			end
			task.wait(0.03)
		end
		if changed and onUpdated then
			task.defer(onUpdated)
		end
	end)
end

return table.freeze(MonetizationModule)
