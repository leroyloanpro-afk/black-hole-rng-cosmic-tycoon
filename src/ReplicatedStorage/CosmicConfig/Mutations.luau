--!strict
export type Mutation = {
	Id: string,
	Name: string,
	Badge: string,
	ProbabilityPercent: number, -- Ex: 75.0, 15.0, 7.0, 2.4, 0.5, 0.1
	ValueMultiplier: number,
	SpeedDivisor: number,       -- Diviseur de temps de cycle (Cadence = Cbase / SpeedDivisor)
	CritChance: number,         -- Bonus de chance critique (0.00 à 0.50)
	VisualEffect: string,
	Description: string,
	-- Thème visuel complet :
	PrimaryColor: Color3,
	SecondaryColor: Color3,
	CardBackgroundColor: Color3,
	StrokeColor: Color3,
	BadgeBackgroundColor: Color3,
	BadgeTextColor: Color3,
	TagText: string,
	StatBonusText: string,
	GlowEffect: string,
}

local Mutations: { [string]: Mutation } = {
	Normal = {
		Id = "Normal",
		Name = "Standard",
		Badge = "",
		ProbabilityPercent = 78.01,
		ValueMultiplier = 1.00,
		SpeedDivisor = 1.00,
		CritChance = 0.00,
		VisualEffect = "Standard",
		Description = "Modèle 3D standard.",
		PrimaryColor = Color3.fromRGB(160, 160, 180),
		SecondaryColor = Color3.fromRGB(90, 80, 110),
		CardBackgroundColor = Color3.fromRGB(24, 12, 38),
		StrokeColor = Color3.fromRGB(70, 50, 95),
		BadgeBackgroundColor = Color3.fromRGB(45, 30, 60),
		BadgeTextColor = Color3.fromRGB(255, 255, 255),
		TagText = "STANDARD",
		StatBonusText = "Production de base",
		GlowEffect = "None",
	},
	Ionized = {
		Id = "Ionized",
		Name = "Ionisé ⚡",
		Badge = "⚡",
		ProbabilityPercent = 15.0,
		ValueMultiplier = 1.12,
		SpeedDivisor = 1.08,
		CritChance = 0.04,
		VisualEffect = "ElectricSparks",
		Description = "Particules d'arcs électriques, cadence accélérée et +4% critique.",
		PrimaryColor = Color3.fromRGB(0, 240, 255),
		SecondaryColor = Color3.fromRGB(0, 140, 255),
		CardBackgroundColor = Color3.fromRGB(8, 26, 48),
		StrokeColor = Color3.fromRGB(0, 240, 255),
		BadgeBackgroundColor = Color3.fromRGB(0, 220, 255),
		BadgeTextColor = Color3.fromRGB(255, 255, 255),
		TagText = "⚡ IONISÉ",
		StatBonusText = "+12% Cash • 1.08x Vitesse • +4% Crit",
		GlowEffect = "ElectricSparks",
	},
	ComicFoil = {
		Id = "ComicFoil",
		Name = "Comic Foil ✨",
		Badge = "✨",
		ProbabilityPercent = 6.4,
		ValueMultiplier = 1.25,
		SpeedDivisor = 1.15,
		CritChance = 0.08,
		VisualEffect = "GoldSparkles",
		Description = "Texture Or brillant avec étincelles dorées, +8% critique.",
		PrimaryColor = Color3.fromRGB(255, 215, 0),
		SecondaryColor = Color3.fromRGB(255, 105, 180),
		CardBackgroundColor = Color3.fromRGB(42, 28, 16),
		StrokeColor = Color3.fromRGB(255, 215, 0),
		BadgeBackgroundColor = Color3.fromRGB(255, 215, 0),
		BadgeTextColor = Color3.fromRGB(255, 255, 255),
		TagText = "✨ COMIC FOIL",
		StatBonusText = "+25% Cash • 1.15x Vitesse • +8% Crit",
		GlowEffect = "GoldSparkles",
	},
	Glitch = {
		Id = "Glitch",
		Name = "Glitched 👾",
		Badge = "👾",
		ProbabilityPercent = 0.5,
		ValueMultiplier = 1.45,
		SpeedDivisor = 1.22,
		CritChance = 0.12,
		VisualEffect = "ChromaticAberration",
		Description = "Aberration chromatique Cyan/Magenta, sursauts spatiaux et +12% critique.",
		PrimaryColor = Color3.fromRGB(0, 255, 136),
		SecondaryColor = Color3.fromRGB(255, 0, 128),
		CardBackgroundColor = Color3.fromRGB(12, 28, 20),
		StrokeColor = Color3.fromRGB(0, 255, 136),
		BadgeBackgroundColor = Color3.fromRGB(0, 255, 136),
		BadgeTextColor = Color3.fromRGB(255, 255, 255),
		TagText = "👾 GLITCHED",
		StatBonusText = "+45% Cash • 1.22x Vitesse • +12% Crit",
		GlowEffect = "ChromaticGlitch",
	},
	Inked = {
		Id = "Inked",
		Name = "Inked ✒️",
		Badge = "✒️",
		ProbabilityPercent = 0.08,
		ValueMultiplier = 1.68,
		SpeedDivisor = 1.30,
		CritChance = 0.18,
		VisualEffect = "InkedMonochrome",
		Description = "Contours d'encre noire profonde, contraste extrême et +18% critique.",
		PrimaryColor = Color3.fromRGB(245, 245, 255),
		SecondaryColor = Color3.fromRGB(15, 15, 18),
		CardBackgroundColor = Color3.fromRGB(15, 15, 20),
		StrokeColor = Color3.fromRGB(255, 255, 255),
		BadgeBackgroundColor = Color3.fromRGB(240, 240, 255),
		BadgeTextColor = Color3.fromRGB(255, 255, 255),
		TagText = "✒️ ENCRÉ [MANGA NOIR]",
		StatBonusText = "+68% Cash • 1.30x Vitesse • +18% Crit",
		GlowEffect = "InkedMonochrome",
	},
	Antimatter = {
		Id = "Antimatter",
		Name = "Antimatière 🌌",
		Badge = "🌌",
		ProbabilityPercent = 0.01,
		ValueMultiplier = 1.85,
		SpeedDivisor = 1.35,
		CritChance = 0.25,
		VisualEffect = "CosmicVoidPulse",
		Description = "Singularité cosmique pourpre/noire pure, cadence ultra-rapide et +25% critique.",
		PrimaryColor = Color3.fromRGB(215, 0, 255),
		SecondaryColor = Color3.fromRGB(255, 0, 150),
		CardBackgroundColor = Color3.fromRGB(26, 4, 42),
		StrokeColor = Color3.fromRGB(220, 0, 255),
		BadgeBackgroundColor = Color3.fromRGB(215, 0, 255),
		BadgeTextColor = Color3.fromRGB(255, 255, 255),
		TagText = "🌌 ANTIMATIÈRE APEX",
		StatBonusText = "+85% Cash • 1.35x Vitesse • +25% Crit",
		GlowEffect = "CosmicVoidPulse",
	},
}

Mutations["Glitched"] = Mutations["Glitch"]

-- Ordre de rareté (du plus rare au plus commun) pour le tirage pondéré
local OrderedTiers: { Mutation } = {
	Mutations.Antimatter, -- 0.01%
	Mutations.Inked,      -- 0.08%
	Mutations.Glitch,     -- 0.5%
	Mutations.ComicFoil,  -- 6.4%
	Mutations.Ionized,    -- 15.0%
	Mutations.Normal,     -- 78.01%
}

-- Échelle séquentielle pour la Forge à Mutations (8 identiques -> mutation suivante)
local ForgeUpgradePath: { [string]: string } = {
	Normal = "Ionized",
	Ionized = "ComicFoil",
	ComicFoil = "Glitch",
	Glitch = "Inked",
	Inked = "Antimatter",
}

local MutationModule = {
	FORGE_REQUIRED_COUNT = 5,
	FORGE_SCRAP_COST_MULTIPLIER = 3,
}

function MutationModule.GetMutations(): { [string]: Mutation }
	return Mutations
end

function MutationModule.GetMutationById(id: string): Mutation?
	-- Support des alias éventuels
	if id == "Glitched" then
		return Mutations.Glitch
	end
	if id == "Ionise" then
		return Mutations.Ionized
	end
	return Mutations[id]
end

function MutationModule.GetNextMutation(id: string): string?
	local resolvedId = id
	if resolvedId == "Glitched" then
		resolvedId = "Glitch"
	end
	return ForgeUpgradePath[resolvedId]
end

function MutationModule.GetOrderedTiers(): { Mutation }
	return OrderedTiers
end

function MutationModule.GetOrderedList(): { Mutation }
	return {
		Mutations.Normal,
		Mutations.Ionized,
		Mutations.ComicFoil,
		Mutations.Glitch,
		Mutations.Inked,
		Mutations.Antimatter,
	}
end

-- Tirage indépendant sur 100%
function MutationModule.RollMutation(rngGen: Random?): Mutation
	local rng = rngGen or Random.new()
	local roll = rng:NextNumber(0, 100)
	local cumulative = 0.0

	for _, mutation in ipairs(OrderedTiers) do
		cumulative += mutation.ProbabilityPercent
		if roll < cumulative then
			return mutation
		end
	end

	return Mutations.Normal
end

function MutationModule.GetThemedStyle(mutationId: string?): Mutation
	local resolved = mutationId or "Normal"
	if resolved == "Glitched" then resolved = "Glitch" end
	return Mutations[resolved] or Mutations.Normal
end

return table.freeze(MutationModule)
