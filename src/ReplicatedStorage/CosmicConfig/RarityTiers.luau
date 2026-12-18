--!strict
export type RarityTier = {
	Id: number,
	Name: string,
	BaseChance: number,       -- 1 in X (ex: 5, 12.5, 50000)
	PercentageStr: string,
	ValueMultiplier: number,
	ExampleItem: string,
	HighlightColor: Color3,
	SoundEffect: string?,
	ScreenShakeIntensity: number,
	AnnounceGlobal: boolean,
}

local RarityTiers: { [number]: RarityTier } = {
	{
		Id = 1,
		Name = "Commun (Trash)",
		BaseChance = 1.0,
		PercentageStr = "~71.1%",
		ValueMultiplier = 0.56,
		ExampleItem = "Boulon rouillé",
		HighlightColor = Color3.fromRGB(138, 142, 148), -- Gris Acier
		ScreenShakeIntensity = 0,
		AnnounceGlobal = false,
	},
	{
		Id = 2,
		Name = "Inhabituel (Uncommon)",
		BaseChance = 5.0,
		PercentageStr = "17.8%",
		ValueMultiplier = 1.35,
		ExampleItem = "Casque d'Astronaute Fêlé",
		HighlightColor = Color3.fromRGB(0, 255, 170), -- Vert Menthe Fluo
		ScreenShakeIntensity = 0.05,
		AnnounceGlobal = false,
	},
	{
		Id = 3,
		Name = "Rare (Rare)",
		BaseChance = 12.5,
		PercentageStr = "7.7%",
		ValueMultiplier = 2.20,
		ExampleItem = "Satellite Soviétique",
		HighlightColor = Color3.fromRGB(0, 229, 255), -- Bleu Électrique
		ScreenShakeIntensity = 0.1,
		AnnounceGlobal = false,
	},
	{
		Id = 4,
		Name = "Épique (Epic)",
		BaseChance = 40.0,
		PercentageStr = "2.5%",
		ValueMultiplier = 3.80,
		ExampleItem = "Astéroïde d'Or Pur",
		HighlightColor = Color3.fromRGB(189, 0, 255), -- Violet Néon
		ScreenShakeIntensity = 0.2,
		AnnounceGlobal = false,
	},
	{
		Id = 5,
		Name = "Légendaire (Legendary)",
		BaseChance = 150.0,
		PercentageStr = "0.67%",
		ValueMultiplier = 7.50,
		ExampleItem = "Réacteur d'OVNI",
		HighlightColor = Color3.fromRGB(255, 215, 0), -- Jaune Or Solaire
		ScreenShakeIntensity = 0.4,
		AnnounceGlobal = false,
	},
	{
		Id = 6,
		Name = "Mythique (Mythical)",
		BaseChance = 600.0,
		PercentageStr = "0.17%",
		ValueMultiplier = 15.0,
		ExampleItem = "Cœur d'Étoile à Neutrons",
		HighlightColor = Color3.fromRGB(220, 20, 60), -- Rouge Crimson & Noir
		ScreenShakeIntensity = 0.6,
		AnnounceGlobal = true,
	},
	{
		Id = 7,
		Name = "Exotique (Exotic)",
		BaseChance = 2500.0,
		PercentageStr = "0.04%",
		ValueMultiplier = 30.0,
		ExampleItem = "Tête de Méca-Galactus",
		HighlightColor = Color3.fromRGB(255, 0, 128), -- Arc-en-Ciel Néon base
		ScreenShakeIntensity = 0.8,
		AnnounceGlobal = true,
	},
	{
		Id = 8,
		Name = "Céleste (Celestial)",
		BaseChance = 10000.0,
		PercentageStr = "0.01%",
		ValueMultiplier = 60.0,
		ExampleItem = "Sablier du Temps Brisé",
		HighlightColor = Color3.fromRGB(140, 80, 255), -- Galaxie Animée
		ScreenShakeIntensity = 1.0,
		AnnounceGlobal = true,
	},
	{
		Id = 9,
		Name = "Singularité (Omniversal)",
		BaseChance = 50000.0,
		PercentageStr = "0.002%",
		ValueMultiplier = 125.0,
		ExampleItem = "L'Ancre de la Réalité",
		HighlightColor = Color3.fromRGB(255, 255, 255), -- Inversion N&B
		ScreenShakeIntensity = 1.5,
		AnnounceGlobal = true,
	},
}

local RarityModule = {}

function RarityModule.GetTiers(): { [number]: RarityTier }
	return RarityTiers
end

function RarityModule.GetTierById(id: number): RarityTier?
	return RarityTiers[id]
end

-- Algorithme de roll professionnel sécurisé et optimisé
-- Roll du plus rare (Tier 9) au plus commun (Tier 1)
function RarityModule.RollTier(luck: number, rngGen: Random?): RarityTier
	local rng = rngGen or Random.new()
	local effectiveLuck = math.max(1, luck)
	
	-- On teste du tier le plus élevé au plus bas
	for i = #RarityTiers, 2, -1 do
		local tier = RarityTiers[i]
		local rawRoll = rng:NextNumber(0, 1)
		local threshold = (1 / tier.BaseChance) * effectiveLuck
		if rawRoll <= threshold then
			return tier
		end
	end
	
	return RarityTiers[1]
end

-- Calcul exact de l'Espérance Mathématique E[Débris] selon la Luck
function RarityModule.GetExpectedMultiplier(luck: number): number
	local effectiveLuck = math.max(1.0, luck)
	local remainingProb = 1.0
	local expectedVal = 0.0

	for i = #RarityTiers, 2, -1 do
		local tier = RarityTiers[i]
		local pSuccess = math.clamp(effectiveLuck / tier.BaseChance, 0.0, 1.0)
		local actualProb = remainingProb * pSuccess
		expectedVal += actualProb * tier.ValueMultiplier
		remainingProb *= (1.0 - pSuccess)
	end

	expectedVal += remainingProb * RarityTiers[1].ValueMultiplier
	return expectedVal
end

return table.freeze(RarityModule)
