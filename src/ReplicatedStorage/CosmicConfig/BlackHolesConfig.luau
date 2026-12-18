--!strict
-- BlackHolesConfig.luau : 15 Core Boxes, 45 Tiers de Trous Noirs & 15 Anomalies Apex (Neuro-Équilibrage Hardcore RNG)
local MutationsModule = require(script.Parent:WaitForChild("Mutations"))
local RarityTiersModule = require(script.Parent:WaitForChild("RarityTiers"))
local CoPlayConfig = require(script.Parent:WaitForChild("CoPlayConfig"))
local AscensionConfig = require(script.Parent:WaitForChild("AscensionConfig"))

export type VisualArchetype =
	| "ScrapVortex"
	| "CyberGrid"
	| "SolarCorona"
	| "ToxicSwarm"
	| "CryoCrystal"
	| "EclipseHalo"
	| "BloodHypernova"
	| "NeutronPulsar"
	| "ChronoClockwork"
	| "QuasarJet"
	| "PrimordialGenesis"
	| "AbyssVoid"
	| "HorizonInfinite"
	| "MultiverseWeb"
	| "OmniverseHeart"

export type BlackHoleDef = {
	Id: string,
	Name: string,
	Tier: number,
	RarityName: string,
	RarityColor: Color3,
	SpawnInterval: number,
	ItemLuckMultiplier: number,
	DropValueMultiplier: number,
	OrbsPerDrop: number,
	ScrapValue: number,
	VisualColor: Color3,
	AccretionColor: Color3,
	Scale: number,
	OriginBoxId: string,
	IsApex: boolean?,
	VisualArchetype: VisualArchetype?,
}

export type BoxProbability = {
	SlotIndex: number,
	TierId: number?,
	ApexId: string?,
	Weight: number,
	Name: string?,
}

export type RollBoxDef = {
	Id: string,
	Name: string,
	Cost: number,
	Color: Color3,
	Description: string,
	Probabilities: { BoxProbability },
	PityRareThreshold: number,
	PityMythicThreshold: number,
	TargetRareTier: number,
	TargetMythicTier: number,
	ApexId: string,
	ApexWeight: number,
}

export type AnomalyRankDef = {
	Rank: string,
	Name: string,
	MinPurity: number,
	MaxPurity: number,
	WeightPercent: number,
	HasGoldenHalo: boolean,
}

local AnomalyRanks: { AnomalyRankDef } = {
	{ Rank = "C", Name = "Imparfait", MinPurity = 70.0, MaxPurity = 84.9, WeightPercent = 60.0, HasGoldenHalo = false },
	{ Rank = "B", Name = "Stable", MinPurity = 85.0, MaxPurity = 94.9, WeightPercent = 27.0, HasGoldenHalo = false },
	{ Rank = "A", Name = "Concentré", MinPurity = 95.0, MaxPurity = 104.9, WeightPercent = 9.5, HasGoldenHalo = false },
	{ Rank = "S", Name = "Surchargé", MinPurity = 105.0, MaxPurity = 114.9, WeightPercent = 3.0, HasGoldenHalo = false },
	{ Rank = "Z", Name = "Singularité Parfaite", MinPurity = 115.0, MaxPurity = 125.0, WeightPercent = 0.5, HasGoldenHalo = true },
}

local BlackHoles: { [string]: BlackHoleDef } = {
	["T1_Fissure"] = {
		Id = "T1_Fissure",
		Name = "Fissure de Rouille",
		Tier = 1,
		RarityName = "Commun",
		RarityColor = Color3.fromRGB(150, 155, 165),
		SpawnInterval = 3.00,
		ItemLuckMultiplier = 1.0,
		DropValueMultiplier = 2,
		OrbsPerDrop = 1,
		ScrapValue = 12,
		VisualColor = Color3.fromRGB(255, 115, 35),
		AccretionColor = Color3.fromRGB(0, 235, 255),
		Scale = 1.00,
		OriginBoxId = "C1_Scrap",
		IsApex = false,
	},
	["T2_NeonVortex"] = {
		Id = "T2_NeonVortex",
		Name = "Puits d'Acier",
		Tier = 2,
		RarityName = "Inhabituel",
		RarityColor = Color3.fromRGB(0, 255, 170),
		SpawnInterval = 2.84,
		ItemLuckMultiplier = 1.5,
		DropValueMultiplier = 3,
		OrbsPerDrop = 1,
		ScrapValue = 16,
		VisualColor = Color3.fromRGB(0, 210, 255),
		AccretionColor = Color3.fromRGB(80, 255, 200),
		Scale = 1.04,
		OriginBoxId = "C1_Scrap",
		IsApex = false,
	},
	["T3_SolarSingularity"] = {
		Id = "T3_SolarSingularity",
		Name = "Orbe Magnétique",
		Tier = 3,
		RarityName = "Rare",
		RarityColor = Color3.fromRGB(0, 200, 255),
		SpawnInterval = 2.70,
		ItemLuckMultiplier = 2.0,
		DropValueMultiplier = 4,
		OrbsPerDrop = 1,
		ScrapValue = 22,
		VisualColor = Color3.fromRGB(45, 165, 255),
		AccretionColor = Color3.fromRGB(115, 245, 255),
		Scale = 1.08,
		OriginBoxId = "C1_Scrap",
		IsApex = false,
	},
	["T4_ToxicPlasma"] = {
		Id = "T4_ToxicPlasma",
		Name = "Vortex Cyber",
		Tier = 4,
		RarityName = "Épique",
		RarityColor = Color3.fromRGB(170, 0, 255),
		SpawnInterval = 2.57,
		ItemLuckMultiplier = 2.5,
		DropValueMultiplier = 16,
		OrbsPerDrop = 1,
		ScrapValue = 120,
		VisualColor = Color3.fromRGB(255, 50, 210),
		AccretionColor = Color3.fromRGB(0, 245, 255),
		Scale = 1.12,
		OriginBoxId = "C2_Cyber",
		IsApex = false,
	},
	["T5_CryoVortex"] = {
		Id = "T5_CryoVortex",
		Name = "Nœud Binaire",
		Tier = 5,
		RarityName = "Légendaire",
		RarityColor = Color3.fromRGB(255, 180, 0),
		SpawnInterval = 2.44,
		ItemLuckMultiplier = 3.0,
		DropValueMultiplier = 20,
		OrbsPerDrop = 1,
		ScrapValue = 160,
		VisualColor = Color3.fromRGB(255, 195, 30),
		AccretionColor = Color3.fromRGB(255, 240, 80),
		Scale = 1.16,
		OriginBoxId = "C2_Cyber",
		IsApex = false,
	},
	["T6_EclipseCore"] = {
		Id = "T6_EclipseCore",
		Name = "Matrice Quantique",
		Tier = 6,
		RarityName = "Mythique",
		RarityColor = Color3.fromRGB(255, 50, 80),
		SpawnInterval = 2.32,
		ItemLuckMultiplier = 3.5,
		DropValueMultiplier = 26,
		OrbsPerDrop = 1,
		ScrapValue = 220,
		VisualColor = Color3.fromRGB(255, 45, 130),
		AccretionColor = Color3.fromRGB(255, 110, 195),
		Scale = 1.20,
		OriginBoxId = "C2_Cyber",
		IsApex = false,
	},
	["T7_BloodRift"] = {
		Id = "T7_BloodRift",
		Name = "Faille Solaire",
		Tier = 7,
		RarityName = "Stellaire",
		RarityColor = Color3.fromRGB(255, 130, 0),
		SpawnInterval = 2.20,
		ItemLuckMultiplier = 4.0,
		DropValueMultiplier = 55,
		OrbsPerDrop = 2,
		ScrapValue = 1200,
		VisualColor = Color3.fromRGB(255, 135, 20),
		AccretionColor = Color3.fromRGB(255, 215, 55),
		Scale = 1.24,
		OriginBoxId = "C3_Solar",
		IsApex = false,
	},
	["T8_ChromaticQuasar"] = {
		Id = "T8_ChromaticQuasar",
		Name = "Couronne de Plasma",
		Tier = 8,
		RarityName = "Cosmique",
		RarityColor = Color3.fromRGB(255, 230, 50),
		SpawnInterval = 2.09,
		ItemLuckMultiplier = 4.5,
		DropValueMultiplier = 71,
		OrbsPerDrop = 2,
		ScrapValue = 1600,
		VisualColor = Color3.fromRGB(255, 225, 40),
		AccretionColor = Color3.fromRGB(255, 250, 120),
		Scale = 1.28,
		OriginBoxId = "C3_Solar",
		IsApex = false,
	},
	["T9_OmniverseEye"] = {
		Id = "T9_OmniverseEye",
		Name = "Géante Ardente",
		Tier = 9,
		RarityName = "Divin",
		RarityColor = Color3.fromRGB(255, 80, 0),
		SpawnInterval = 1.99,
		ItemLuckMultiplier = 5.0,
		DropValueMultiplier = 90,
		OrbsPerDrop = 2,
		ScrapValue = 2200,
		VisualColor = Color3.fromRGB(255, 85, 25),
		AccretionColor = Color3.fromRGB(255, 175, 45),
		Scale = 1.32,
		OriginBoxId = "C3_Solar",
		IsApex = false,
	},
	["T10_ToxicStar"] = {
		Id = "T10_ToxicStar",
		Name = "Singularité Toxique",
		Tier = 10,
		RarityName = "Transcendant",
		RarityColor = Color3.fromRGB(50, 255, 80),
		SpawnInterval = 1.89,
		ItemLuckMultiplier = 5.5,
		DropValueMultiplier = 391,
		OrbsPerDrop = 2,
		ScrapValue = 12000,
		VisualColor = Color3.fromRGB(45, 255, 115),
		AccretionColor = Color3.fromRGB(140, 255, 90),
		Scale = 1.36,
		OriginBoxId = "C4_Toxic",
		IsApex = false,
	},
	["T11_AcidNebula"] = {
		Id = "T11_AcidNebula",
		Name = "Nébuleuse Acide",
		Tier = 11,
		RarityName = "Primordial",
		RarityColor = Color3.fromRGB(120, 255, 0),
		SpawnInterval = 1.79,
		ItemLuckMultiplier = 6.0,
		DropValueMultiplier = 500,
		OrbsPerDrop = 2,
		ScrapValue = 16000,
		VisualColor = Color3.fromRGB(150, 255, 35),
		AccretionColor = Color3.fromRGB(205, 255, 80),
		Scale = 1.40,
		OriginBoxId = "C4_Toxic",
		IsApex = false,
	},
	["T12_RadioactiveAbyss"] = {
		Id = "T12_RadioactiveAbyss",
		Name = "Abîme Radioactif",
		Tier = 12,
		RarityName = "Éthéré",
		RarityColor = Color3.fromRGB(80, 255, 150),
		SpawnInterval = 1.70,
		ItemLuckMultiplier = 6.5,
		DropValueMultiplier = 633,
		OrbsPerDrop = 2,
		ScrapValue = 22000,
		VisualColor = Color3.fromRGB(50, 255, 175),
		AccretionColor = Color3.fromRGB(140, 255, 220),
		Scale = 1.44,
		OriginBoxId = "C4_Toxic",
		IsApex = false,
	},
	["T13_CryoSingularity"] = {
		Id = "T13_CryoSingularity",
		Name = "Vortex Cryo",
		Tier = 13,
		RarityName = "Astral",
		RarityColor = Color3.fromRGB(0, 240, 255),
		SpawnInterval = 1.62,
		ItemLuckMultiplier = 7.0,
		DropValueMultiplier = 1831,
		OrbsPerDrop = 3,
		ScrapValue = 120000,
		VisualColor = Color3.fromRGB(35, 225, 255),
		AccretionColor = Color3.fromRGB(130, 255, 255),
		Scale = 1.48,
		OriginBoxId = "C5_Cryo",
		IsApex = false,
	},
	["T14_AbsoluteZero"] = {
		Id = "T14_AbsoluteZero",
		Name = "Zéro Absolu",
		Tier = 14,
		RarityName = "Hyperespace",
		RarityColor = Color3.fromRGB(120, 220, 255),
		SpawnInterval = 1.54,
		ItemLuckMultiplier = 7.5,
		DropValueMultiplier = 2350,
		OrbsPerDrop = 3,
		ScrapValue = 160000,
		VisualColor = Color3.fromRGB(95, 205, 255),
		AccretionColor = Color3.fromRGB(190, 245, 255),
		Scale = 1.52,
		OriginBoxId = "C5_Cryo",
		IsApex = false,
	},
	["T15_SpectralComet"] = {
		Id = "T15_SpectralComet",
		Name = "Comète Spectrale",
		Tier = 15,
		RarityName = "Infini",
		RarityColor = Color3.fromRGB(200, 250, 255),
		SpawnInterval = 1.46,
		ItemLuckMultiplier = 8.0,
		DropValueMultiplier = 2970,
		OrbsPerDrop = 3,
		ScrapValue = 220000,
		VisualColor = Color3.fromRGB(155, 235, 255),
		AccretionColor = Color3.fromRGB(225, 255, 255),
		Scale = 1.56,
		OriginBoxId = "C5_Cryo",
		IsApex = false,
	},
	["T16_EclipseHeart"] = {
		Id = "T16_EclipseHeart",
		Name = "Cœur d'Éclipse",
		Tier = 16,
		RarityName = "Stellaire+",
		RarityColor = Color3.fromRGB(160, 40, 255),
		SpawnInterval = 1.38,
		ItemLuckMultiplier = 8.5,
		DropValueMultiplier = 12791,
		OrbsPerDrop = 3,
		ScrapValue = 1200000,
		VisualColor = Color3.fromRGB(30, 10, 50),
		AccretionColor = Color3.fromRGB(190, 80, 255),
		Scale = 1.60,
		OriginBoxId = "C6_Eclipse",
		IsApex = false,
	},
	["T17_VoraciousShadow"] = {
		Id = "T17_VoraciousShadow",
		Name = "Ombre Vorace",
		Tier = 17,
		RarityName = "Cosmique+",
		RarityColor = Color3.fromRGB(120, 0, 220),
		SpawnInterval = 1.32,
		ItemLuckMultiplier = 9.0,
		DropValueMultiplier = 16516,
		OrbsPerDrop = 3,
		ScrapValue = 1600000,
		VisualColor = Color3.fromRGB(25, 0, 45),
		AccretionColor = Color3.fromRGB(150, 30, 240),
		Scale = 1.64,
		OriginBoxId = "C6_Eclipse",
		IsApex = false,
	},
	["T18_BlackHorizon"] = {
		Id = "T18_BlackHorizon",
		Name = "Horizon Obscur",
		Tier = 18,
		RarityName = "Divin+",
		RarityColor = Color3.fromRGB(80, 0, 160),
		SpawnInterval = 1.25,
		ItemLuckMultiplier = 9.5,
		DropValueMultiplier = 20854,
		OrbsPerDrop = 3,
		ScrapValue = 2200000,
		VisualColor = Color3.fromRGB(20, 0, 35),
		AccretionColor = Color3.fromRGB(110, 20, 190),
		Scale = 1.68,
		OriginBoxId = "C6_Eclipse",
		IsApex = false,
	},
	["T19_ScarletRift"] = {
		Id = "T19_ScarletRift",
		Name = "Gouffre Écarlate",
		Tier = 19,
		RarityName = "Transcendant+",
		RarityColor = Color3.fromRGB(255, 30, 60),
		SpawnInterval = 1.19,
		ItemLuckMultiplier = 10.0,
		DropValueMultiplier = 67831,
		OrbsPerDrop = 4,
		ScrapValue = 12000000,
		VisualColor = Color3.fromRGB(50, 5, 15),
		AccretionColor = Color3.fromRGB(255, 70, 95),
		Scale = 1.72,
		OriginBoxId = "C7_Blood",
		IsApex = false,
	},
	["T20_BloodNova"] = {
		Id = "T20_BloodNova",
		Name = "Nova de Sang",
		Tier = 20,
		RarityName = "Primordial+",
		RarityColor = Color3.fromRGB(255, 70, 30),
		SpawnInterval = 1.13,
		ItemLuckMultiplier = 10.5,
		DropValueMultiplier = 86955,
		OrbsPerDrop = 4,
		ScrapValue = 16000000,
		VisualColor = Color3.fromRGB(50, 15, 5),
		AccretionColor = Color3.fromRGB(255, 100, 60),
		Scale = 1.76,
		OriginBoxId = "C7_Blood",
		IsApex = false,
	},
	["T21_StarReaper"] = {
		Id = "T21_StarReaper",
		Name = "Faucheur d'Étoiles",
		Tier = 21,
		RarityName = "Éthéré+",
		RarityColor = Color3.fromRGB(255, 120, 80),
		SpawnInterval = 1.07,
		ItemLuckMultiplier = 11.0,
		DropValueMultiplier = 109784,
		OrbsPerDrop = 4,
		ScrapValue = 22000000,
		VisualColor = Color3.fromRGB(50, 25, 15),
		AccretionColor = Color3.fromRGB(255, 150, 110),
		Scale = 1.80,
		OriginBoxId = "C7_Blood",
		IsApex = false,
	},
	["T22_NeutronCore"] = {
		Id = "T22_NeutronCore",
		Name = "Noyau Neutronique",
		Tier = 22,
		RarityName = "Pulsar",
		RarityColor = Color3.fromRGB(230, 230, 255),
		SpawnInterval = 1.02,
		ItemLuckMultiplier = 11.5,
		DropValueMultiplier = 476758,
		OrbsPerDrop = 4,
		ScrapValue = 120000000,
		VisualColor = Color3.fromRGB(45, 45, 55),
		AccretionColor = Color3.fromRGB(245, 245, 255),
		Scale = 1.84,
		OriginBoxId = "C8_Neutron",
		IsApex = false,
	},
	["T23_OverchargedMagnetar"] = {
		Id = "T23_OverchargedMagnetar",
		Name = "Magnétar Surchargé",
		Tier = 23,
		RarityName = "Pulsar+",
		RarityColor = Color3.fromRGB(180, 210, 255),
		SpawnInterval = 0.97,
		ItemLuckMultiplier = 12.0,
		DropValueMultiplier = 612074,
		OrbsPerDrop = 4,
		ScrapValue = 160000000,
		VisualColor = Color3.fromRGB(35, 40, 55),
		AccretionColor = Color3.fromRGB(210, 230, 255),
		Scale = 1.88,
		OriginBoxId = "C8_Neutron",
		IsApex = false,
	},
	["T24_DensePulsar"] = {
		Id = "T24_DensePulsar",
		Name = "Pulsar Hyperdense",
		Tier = 24,
		RarityName = "Quasar Alpha",
		RarityColor = Color3.fromRGB(140, 180, 255),
		SpawnInterval = 0.92,
		ItemLuckMultiplier = 12.5,
		DropValueMultiplier = 774031,
		OrbsPerDrop = 4,
		ScrapValue = 220000000,
		VisualColor = Color3.fromRGB(25, 35, 55),
		AccretionColor = Color3.fromRGB(170, 205, 255),
		Scale = 1.92,
		OriginBoxId = "C8_Neutron",
		IsApex = false,
	},
	["T25_TemporalWell"] = {
		Id = "T25_TemporalWell",
		Name = "Puits Temporel",
		Tier = 25,
		RarityName = "Chrono",
		RarityColor = Color3.fromRGB(255, 215, 0),
		SpawnInterval = 0.87,
		ItemLuckMultiplier = 13.0,
		DropValueMultiplier = 2667604,
		OrbsPerDrop = 5,
		ScrapValue = 1200000000,
		VisualColor = Color3.fromRGB(50, 45, 0),
		AccretionColor = Color3.fromRGB(255, 230, 80),
		Scale = 1.96,
		OriginBoxId = "C9_Chrono",
		IsApex = false,
	},
	["T26_TachyonLoop"] = {
		Id = "T26_TachyonLoop",
		Name = "Boucle Tachyonique",
		Tier = 26,
		RarityName = "Chrono+",
		RarityColor = Color3.fromRGB(255, 235, 100),
		SpawnInterval = 0.83,
		ItemLuckMultiplier = 13.5,
		DropValueMultiplier = 3435690,
		OrbsPerDrop = 5,
		ScrapValue = 1600000000,
		VisualColor = Color3.fromRGB(50, 48, 15),
		AccretionColor = Color3.fromRGB(255, 245, 150),
		Scale = 2.00,
		OriginBoxId = "C9_Chrono",
		IsApex = false,
	},
	["T27_CelestialParadox"] = {
		Id = "T27_CelestialParadox",
		Name = "Paradoxe Céleste",
		Tier = 27,
		RarityName = "Chrono Prime",
		RarityColor = Color3.fromRGB(255, 190, 0),
		SpawnInterval = 0.79,
		ItemLuckMultiplier = 14.0,
		DropValueMultiplier = 4360152,
		OrbsPerDrop = 5,
		ScrapValue = 2200000000,
		VisualColor = Color3.fromRGB(50, 40, 0),
		AccretionColor = Color3.fromRGB(255, 210, 60),
		Scale = 2.04,
		OriginBoxId = "C9_Chrono",
		IsApex = false,
	},
	["T28_MicroQuasar"] = {
		Id = "T28_MicroQuasar",
		Name = "Micro-Quasar",
		Tier = 28,
		RarityName = "Quasar Bêta",
		RarityColor = Color3.fromRGB(0, 255, 240),
		SpawnInterval = 0.75,
		ItemLuckMultiplier = 14.5,
		DropValueMultiplier = 18857199,
		OrbsPerDrop = 5,
		ScrapValue = 12000000000,
		VisualColor = Color3.fromRGB(0, 50, 48),
		AccretionColor = Color3.fromRGB(80, 255, 245),
		Scale = 2.08,
		OriginBoxId = "C10_Quasar",
		IsApex = false,
	},
	["T29_RelativisticQuasar"] = {
		Id = "T29_RelativisticQuasar",
		Name = "Quasar Relativiste",
		Tier = 29,
		RarityName = "Quasar Gamma",
		RarityColor = Color3.fromRGB(50, 220, 255),
		SpawnInterval = 0.71,
		ItemLuckMultiplier = 15.0,
		DropValueMultiplier = 24099501,
		OrbsPerDrop = 5,
		ScrapValue = 16000000000,
		VisualColor = Color3.fromRGB(10, 45, 55),
		AccretionColor = Color3.fromRGB(120, 235, 255),
		Scale = 2.12,
		OriginBoxId = "C10_Quasar",
		IsApex = false,
	},
	["T30_SupermassiveQuasar"] = {
		Id = "T30_SupermassiveQuasar",
		Name = "Quasar Supermassif",
		Tier = 30,
		RarityName = "Quasar Oméga",
		RarityColor = Color3.fromRGB(100, 180, 255),
		SpawnInterval = 0.67,
		ItemLuckMultiplier = 15.5,
		DropValueMultiplier = 30322377,
		OrbsPerDrop = 5,
		ScrapValue = 22000000000,
		VisualColor = Color3.fromRGB(20, 35, 55),
		AccretionColor = Color3.fromRGB(150, 210, 255),
		Scale = 2.16,
		OriginBoxId = "C10_Quasar",
		IsApex = false,
	},
	["T31_PrimalFissure"] = {
		Id = "T31_PrimalFissure",
		Name = "Fissure Originelle",
		Tier = 31,
		RarityName = "Primordial I",
		RarityColor = Color3.fromRGB(255, 90, 120),
		SpawnInterval = 0.64,
		ItemLuckMultiplier = 16.0,
		DropValueMultiplier = 109958425,
		OrbsPerDrop = 6,
		ScrapValue = 120000000000,
		VisualColor = Color3.fromRGB(50, 15, 25),
		AccretionColor = Color3.fromRGB(255, 130, 160),
		Scale = 2.20,
		OriginBoxId = "C11_Primordial",
		IsApex = false,
	},
	["T32_BigBangCore"] = {
		Id = "T32_BigBangCore",
		Name = "Noyau du Big Bang",
		Tier = 32,
		RarityName = "Primordial II",
		RarityColor = Color3.fromRGB(255, 140, 50),
		SpawnInterval = 0.61,
		ItemLuckMultiplier = 16.5,
		DropValueMultiplier = 141485567,
		OrbsPerDrop = 6,
		ScrapValue = 160000000000,
		VisualColor = Color3.fromRGB(50, 25, 10),
		AccretionColor = Color3.fromRGB(255, 175, 90),
		Scale = 2.24,
		OriginBoxId = "C11_Primordial",
		IsApex = false,
	},
	["T33_GenesisSingularity"] = {
		Id = "T33_GenesisSingularity",
		Name = "Singularité Genesis",
		Tier = 33,
		RarityName = "Primordial III",
		RarityColor = Color3.fromRGB(255, 200, 80),
		SpawnInterval = 0.58,
		ItemLuckMultiplier = 17.0,
		DropValueMultiplier = 179369681,
		OrbsPerDrop = 6,
		ScrapValue = 220000000000,
		VisualColor = Color3.fromRGB(50, 40, 15),
		AccretionColor = Color3.fromRGB(255, 225, 120),
		Scale = 2.28,
		OriginBoxId = "C11_Primordial",
		IsApex = false,
	},
	["T34_DarkAbyss"] = {
		Id = "T34_DarkAbyss",
		Name = "Abîme des Ténèbres",
		Tier = 34,
		RarityName = "Abyssal I",
		RarityColor = Color3.fromRGB(140, 70, 240),
		SpawnInterval = 0.55,
		ItemLuckMultiplier = 17.5,
		DropValueMultiplier = 774863277,
		OrbsPerDrop = 6,
		ScrapValue = 1200000000000,
		VisualColor = Color3.fromRGB(25, 10, 50),
		AccretionColor = Color3.fromRGB(170, 110, 255),
		Scale = 2.32,
		OriginBoxId = "C12_Abyss",
		IsApex = false,
	},
	["T35_VoidPit"] = {
		Id = "T35_VoidPit",
		Name = "Puits du Néant",
		Tier = 35,
		RarityName = "Abyssal II",
		RarityColor = Color3.fromRGB(100, 40, 200),
		SpawnInterval = 0.52,
		ItemLuckMultiplier = 18.0,
		DropValueMultiplier = 989007309,
		OrbsPerDrop = 6,
		ScrapValue = 1600000000000,
		VisualColor = Color3.fromRGB(20, 5, 40),
		AccretionColor = Color3.fromRGB(135, 80, 225),
		Scale = 2.36,
		OriginBoxId = "C12_Abyss",
		IsApex = false,
	},
	["T36_VoidCrucible"] = {
		Id = "T36_VoidCrucible",
		Name = "Creuset du Vide",
		Tier = 36,
		RarityName = "Abyssal III",
		RarityColor = Color3.fromRGB(70, 20, 160),
		SpawnInterval = 0.49,
		ItemLuckMultiplier = 18.5,
		DropValueMultiplier = 1242598927,
		OrbsPerDrop = 6,
		ScrapValue = 2200000000000,
		VisualColor = Color3.fromRGB(15, 2, 35),
		AccretionColor = Color3.fromRGB(105, 50, 195),
		Scale = 2.40,
		OriginBoxId = "C12_Abyss",
		IsApex = false,
	},
	["T37_GravityLedge"] = {
		Id = "T37_GravityLedge",
		Name = "Lisière Gravitationnelle",
		Tier = 37,
		RarityName = "Horizon I",
		RarityColor = Color3.fromRGB(255, 170, 200),
		SpawnInterval = 0.47,
		ItemLuckMultiplier = 19.0,
		DropValueMultiplier = 4654009976,
		OrbsPerDrop = 7,
		ScrapValue = 12000000000000,
		VisualColor = Color3.fromRGB(50, 30, 40),
		AccretionColor = Color3.fromRGB(255, 200, 220),
		Scale = 2.44,
		OriginBoxId = "C13_Horizon",
		IsApex = false,
	},
	["T38_SchwarzschildWall"] = {
		Id = "T38_SchwarzschildWall",
		Name = "Mur de Schwarzschild",
		Tier = 38,
		RarityName = "Horizon II",
		RarityColor = Color3.fromRGB(220, 140, 255),
		SpawnInterval = 0.44,
		ItemLuckMultiplier = 19.5,
		DropValueMultiplier = 5881876438,
		OrbsPerDrop = 7,
		ScrapValue = 16000000000000,
		VisualColor = Color3.fromRGB(40, 25, 55),
		AccretionColor = Color3.fromRGB(235, 180, 255),
		Scale = 2.48,
		OriginBoxId = "C13_Horizon",
		IsApex = false,
	},
	["T39_DimensionalCollapse"] = {
		Id = "T39_DimensionalCollapse",
		Name = "Effondrement Dimensionnel",
		Tier = 39,
		RarityName = "Horizon III",
		RarityColor = Color3.fromRGB(180, 100, 255),
		SpawnInterval = 0.42,
		ItemLuckMultiplier = 20.0,
		DropValueMultiplier = 7486024558,
		OrbsPerDrop = 7,
		ScrapValue = 22000000000000,
		VisualColor = Color3.fromRGB(35, 18, 55),
		AccretionColor = Color3.fromRGB(205, 140, 255),
		Scale = 2.52,
		OriginBoxId = "C13_Horizon",
		IsApex = false,
	},
	["T40_MultiverseWeave"] = {
		Id = "T40_MultiverseWeave",
		Name = "Trame Multiverselle",
		Tier = 40,
		RarityName = "Multivers I",
		RarityColor = Color3.fromRGB(0, 255, 180),
		SpawnInterval = 0.40,
		ItemLuckMultiplier = 20.5,
		DropValueMultiplier = 32479048346,
		OrbsPerDrop = 7,
		ScrapValue = 120000000000000,
		VisualColor = Color3.fromRGB(0, 50, 35),
		AccretionColor = Color3.fromRGB(80, 255, 210),
		Scale = 2.56,
		OriginBoxId = "C14_Multiverse",
		IsApex = false,
	},
	["T41_RealitiesRift"] = {
		Id = "T41_RealitiesRift",
		Name = "Faille des Réalités",
		Tier = 41,
		RarityName = "Multivers II",
		RarityColor = Color3.fromRGB(100, 255, 220),
		SpawnInterval = 0.40,
		ItemLuckMultiplier = 21.0,
		DropValueMultiplier = 43846715268,
		OrbsPerDrop = 7,
		ScrapValue = 160000000000000,
		VisualColor = Color3.fromRGB(20, 50, 45),
		AccretionColor = Color3.fromRGB(160, 255, 235),
		Scale = 2.60,
		OriginBoxId = "C14_Multiverse",
		IsApex = false,
	},
	["T42_OtherworldVortex"] = {
		Id = "T42_OtherworldVortex",
		Name = "Vortex d'Outre-Monde",
		Tier = 42,
		RarityName = "Multivers III",
		RarityColor = Color3.fromRGB(180, 255, 255),
		SpawnInterval = 0.40,
		ItemLuckMultiplier = 21.5,
		DropValueMultiplier = 58462287024,
		OrbsPerDrop = 7,
		ScrapValue = 220000000000000,
		VisualColor = Color3.fromRGB(35, 55, 55),
		AccretionColor = Color3.fromRGB(215, 255, 255),
		Scale = 2.64,
		OriginBoxId = "C14_Multiverse",
		IsApex = false,
	},
	["T43_OmniverseMatrix"] = {
		Id = "T43_OmniverseMatrix",
		Name = "Matrice de l'Omnivers",
		Tier = 43,
		RarityName = "Omnivers I",
		RarityColor = Color3.fromRGB(255, 220, 150),
		SpawnInterval = 0.40,
		ItemLuckMultiplier = 22.0,
		DropValueMultiplier = 233037171886,
		OrbsPerDrop = 8,
		ScrapValue = 1200000000000000,
		VisualColor = Color3.fromRGB(50, 45, 30),
		AccretionColor = Color3.fromRGB(255, 235, 185),
		Scale = 2.68,
		OriginBoxId = "C15_Omniverse",
		IsApex = false,
	},
	["T44_OmniverseEye"] = {
		Id = "T44_OmniverseEye",
		Name = "L'Œil de l'Omnivers",
		Tier = 44,
		RarityName = "Omnivers II",
		RarityColor = Color3.fromRGB(255, 240, 200),
		SpawnInterval = 0.40,
		ItemLuckMultiplier = 22.5,
		DropValueMultiplier = 314600182046,
		OrbsPerDrop = 8,
		ScrapValue = 1600000000000000,
		VisualColor = Color3.fromRGB(50, 48, 40),
		AccretionColor = Color3.fromRGB(255, 248, 225),
		Scale = 2.72,
		OriginBoxId = "C15_Omniverse",
		IsApex = false,
	},
	["T45_AbsoluteSingularity"] = {
		Id = "T45_AbsoluteSingularity",
		Name = "Singularité Absolue",
		Tier = 45,
		RarityName = "Omnivers Suprême",
		RarityColor = Color3.fromRGB(255, 255, 255),
		SpawnInterval = 0.40,
		ItemLuckMultiplier = 23.0,
		DropValueMultiplier = 419466909394,
		OrbsPerDrop = 8,
		ScrapValue = 2200000000000000,
		VisualColor = Color3.fromRGB(55, 55, 55),
		AccretionColor = Color3.fromRGB(255, 255, 255),
		Scale = 2.76,
		OriginBoxId = "C15_Omniverse",
		IsApex = false,
	},
	["Apex_B1"] = {
		Id = "Apex_B1",
		Name = "⭐ Singularité d'Acier Primordiale ⭐",
		Tier = 46,
		RarityName = "ANOMALIE APEX",
		RarityColor = Color3.fromRGB(255, 215, 0),
		SpawnInterval = 1.80,
		ItemLuckMultiplier = 60.0,
		DropValueMultiplier = 2,
		OrbsPerDrop = 2,
		ScrapValue = 50,
		VisualColor = Color3.fromRGB(20, 10, 30),
		AccretionColor = Color3.fromRGB(255, 215, 0),
		Scale = 1.85,
		OriginBoxId = "C1_Scrap",
		IsApex = true,
	},
	["Apex_B2"] = {
		Id = "Apex_B2",
		Name = "⭐ Noyau Cyber-Transmutation ⭐",
		Tier = 47,
		RarityName = "ANOMALIE APEX",
		RarityColor = Color3.fromRGB(0, 255, 255),
		SpawnInterval = 1.65,
		ItemLuckMultiplier = 70.0,
		DropValueMultiplier = 14,
		OrbsPerDrop = 2,
		ScrapValue = 500,
		VisualColor = Color3.fromRGB(20, 10, 30),
		AccretionColor = Color3.fromRGB(0, 255, 255),
		Scale = 1.90,
		OriginBoxId = "C2_Cyber",
		IsApex = true,
	},
	["Apex_B3"] = {
		Id = "Apex_B3",
		Name = "⭐ Hyper-Couronne Solaire ⭐",
		Tier = 48,
		RarityName = "ANOMALIE APEX",
		RarityColor = Color3.fromRGB(255, 200, 0),
		SpawnInterval = 1.52,
		ItemLuckMultiplier = 80.0,
		DropValueMultiplier = 72,
		OrbsPerDrop = 3,
		ScrapValue = 5000,
		VisualColor = Color3.fromRGB(20, 10, 30),
		AccretionColor = Color3.fromRGB(255, 200, 0),
		Scale = 1.95,
		OriginBoxId = "C3_Solar",
		IsApex = true,
	},
	["Apex_B4"] = {
		Id = "Apex_B4",
		Name = "⭐ Peste Gravitationnelle ⭐",
		Tier = 49,
		RarityName = "ANOMALIE APEX",
		RarityColor = Color3.fromRGB(50, 255, 100),
		SpawnInterval = 1.40,
		ItemLuckMultiplier = 90.0,
		DropValueMultiplier = 540,
		OrbsPerDrop = 3,
		ScrapValue = 50000,
		VisualColor = Color3.fromRGB(20, 10, 30),
		AccretionColor = Color3.fromRGB(50, 255, 100),
		Scale = 2.00,
		OriginBoxId = "C4_Toxic",
		IsApex = true,
	},
	["Apex_B5"] = {
		Id = "Apex_B5",
		Name = "⭐ Cryo-Glaciation Absolue ⭐",
		Tier = 50,
		RarityName = "ANOMALIE APEX",
		RarityColor = Color3.fromRGB(100, 240, 255),
		SpawnInterval = 1.28,
		ItemLuckMultiplier = 100.0,
		DropValueMultiplier = 3038,
		OrbsPerDrop = 4,
		ScrapValue = 500000,
		VisualColor = Color3.fromRGB(20, 10, 30),
		AccretionColor = Color3.fromRGB(100, 240, 255),
		Scale = 2.05,
		OriginBoxId = "C5_Cryo",
		IsApex = true,
	},
	["Apex_B6"] = {
		Id = "Apex_B6",
		Name = "⭐ Apex de l'Éclipse Totale ⭐",
		Tier = 51,
		RarityName = "ANOMALIE APEX",
		RarityColor = Color3.fromRGB(200, 80, 255),
		SpawnInterval = 1.18,
		ItemLuckMultiplier = 110.0,
		DropValueMultiplier = 22967,
		OrbsPerDrop = 4,
		ScrapValue = 5000000,
		VisualColor = Color3.fromRGB(20, 10, 30),
		AccretionColor = Color3.fromRGB(200, 80, 255),
		Scale = 2.10,
		OriginBoxId = "C6_Eclipse",
		IsApex = true,
	},
	["Apex_B7"] = {
		Id = "Apex_B7",
		Name = "⭐ Colère de l'Hypernova ⭐",
		Tier = 52,
		RarityName = "ANOMALIE APEX",
		RarityColor = Color3.fromRGB(255, 40, 80),
		SpawnInterval = 1.09,
		ItemLuckMultiplier = 120.0,
		DropValueMultiplier = 139174,
		OrbsPerDrop = 5,
		ScrapValue = 50000000,
		VisualColor = Color3.fromRGB(20, 10, 30),
		AccretionColor = Color3.fromRGB(255, 40, 80),
		Scale = 2.15,
		OriginBoxId = "C7_Blood",
		IsApex = true,
	},
	["Apex_B8"] = {
		Id = "Apex_B8",
		Name = "⭐ Singularité Neutronique Dense ⭐",
		Tier = 53,
		RarityName = "ANOMALIE APEX",
		RarityColor = Color3.fromRGB(240, 240, 255),
		SpawnInterval = 1.00,
		ItemLuckMultiplier = 130.0,
		DropValueMultiplier = 1046999,
		OrbsPerDrop = 5,
		ScrapValue = 500000000,
		VisualColor = Color3.fromRGB(20, 10, 30),
		AccretionColor = Color3.fromRGB(240, 240, 255),
		Scale = 2.20,
		OriginBoxId = "C8_Neutron",
		IsApex = true,
	},
	["Apex_B9"] = {
		Id = "Apex_B9",
		Name = "⭐ Distorsion Chrono-Temporelle ⭐",
		Tier = 54,
		RarityName = "ANOMALIE APEX",
		RarityColor = Color3.fromRGB(255, 230, 50),
		SpawnInterval = 0.92,
		ItemLuckMultiplier = 140.0,
		DropValueMultiplier = 6582134,
		OrbsPerDrop = 6,
		ScrapValue = 5000000000,
		VisualColor = Color3.fromRGB(20, 10, 30),
		AccretionColor = Color3.fromRGB(255, 230, 50),
		Scale = 2.25,
		OriginBoxId = "C9_Chrono",
		IsApex = true,
	},
	["Apex_B10"] = {
		Id = "Apex_B10",
		Name = "⭐ Quasar Omnidimensionnel ⭐",
		Tier = 55,
		RarityName = "ANOMALIE APEX",
		RarityColor = Color3.fromRGB(50, 255, 240),
		SpawnInterval = 0.84,
		ItemLuckMultiplier = 150.0,
		DropValueMultiplier = 49280148,
		OrbsPerDrop = 6,
		ScrapValue = 50000000000,
		VisualColor = Color3.fromRGB(20, 10, 30),
		AccretionColor = Color3.fromRGB(50, 255, 240),
		Scale = 2.30,
		OriginBoxId = "C10_Quasar",
		IsApex = true,
	},
	["Apex_B11"] = {
		Id = "Apex_B11",
		Name = "⭐ Écho de la Genèse Cosmique ⭐",
		Tier = 56,
		RarityName = "ANOMALIE APEX",
		RarityColor = Color3.fromRGB(255, 140, 90),
		SpawnInterval = 0.78,
		ItemLuckMultiplier = 160.0,
		DropValueMultiplier = 321628393,
		OrbsPerDrop = 7,
		ScrapValue = 500000000000,
		VisualColor = Color3.fromRGB(20, 10, 30),
		AccretionColor = Color3.fromRGB(255, 140, 90),
		Scale = 2.35,
		OriginBoxId = "C11_Primordial",
		IsApex = true,
	},
	["Apex_B12"] = {
		Id = "Apex_B12",
		Name = "⭐ Dévoreur d'Univers Abyssal ⭐",
		Tier = 57,
		RarityName = "ANOMALIE APEX",
		RarityColor = Color3.fromRGB(180, 70, 255),
		SpawnInterval = 0.71,
		ItemLuckMultiplier = 170.0,
		DropValueMultiplier = 2400667315,
		OrbsPerDrop = 7,
		ScrapValue = 5000000000000,
		VisualColor = Color3.fromRGB(20, 10, 30),
		AccretionColor = Color3.fromRGB(180, 70, 255),
		Scale = 2.40,
		OriginBoxId = "C12_Abyss",
		IsApex = true,
	},
	["Apex_B13"] = {
		Id = "Apex_B13",
		Name = "⭐ Monolithe de l'Événement ⭐",
		Tier = 58,
		RarityName = "ANOMALIE APEX",
		RarityColor = Color3.fromRGB(255, 190, 230),
		SpawnInterval = 0.66,
		ItemLuckMultiplier = 180.0,
		DropValueMultiplier = 16011774749,
		OrbsPerDrop = 8,
		ScrapValue = 50000000000000,
		VisualColor = Color3.fromRGB(20, 10, 30),
		AccretionColor = Color3.fromRGB(255, 190, 230),
		Scale = 2.45,
		OriginBoxId = "C13_Horizon",
		IsApex = true,
	},
	["Apex_B14"] = {
		Id = "Apex_B14",
		Name = "⭐ Nexus des Réalités Éternelles ⭐",
		Tier = 59,
		RarityName = "ANOMALIE APEX",
		RarityColor = Color3.fromRGB(100, 255, 230),
		SpawnInterval = 0.60,
		ItemLuckMultiplier = 190.0,
		DropValueMultiplier = 119360502673,
		OrbsPerDrop = 8,
		ScrapValue = 500000000000000,
		VisualColor = Color3.fromRGB(20, 10, 30),
		AccretionColor = Color3.fromRGB(100, 255, 230),
		Scale = 2.50,
		OriginBoxId = "C14_Multiverse",
		IsApex = true,
	},
	["Apex_B15"] = {
		Id = "Apex_B15",
		Name = "⭐ L'ŒIL SUPRÊME DE L'OMNIVERS ⭐",
		Tier = 60,
		RarityName = "ANOMALIE APEX",
		RarityColor = Color3.fromRGB(255, 255, 255),
		SpawnInterval = 0.56,
		ItemLuckMultiplier = 200.0,
		DropValueMultiplier = 812005078926,
		OrbsPerDrop = 9,
		ScrapValue = 5000000000000000,
		VisualColor = Color3.fromRGB(20, 10, 30),
		AccretionColor = Color3.fromRGB(255, 255, 255),
		Scale = 2.55,
		OriginBoxId = "C15_Omniverse",
		IsApex = true,
	},
}

-- Alias de rétrocompatibilité
local IdAliases: { [string]: string } = {
	["T1"] = "T1_Fissure", ["T2"] = "T2_NeonVortex", ["T3"] = "T3_SolarSingularity",
	["T4"] = "T4_ToxicPlasma", ["T5"] = "T5_CryoVortex", ["T6"] = "T6_EclipseCore",
	["T7"] = "T7_BloodRift", ["T8"] = "T8_ChromaticQuasar", ["T9"] = "T9_OmniverseEye",
}

local RollBoxes: { [string]: RollBoxDef } = {
	["C1_Scrap"] = {
		Id = "C1_Scrap",
		Name = "🟢 Ferraille Core",
		Cost = 100,
		Color = Color3.fromRGB(150, 155, 165),
		Description = "Paliers 1 à 3 d'initiation gravitationnelle.",
		Probabilities = {
			{ SlotIndex = 1, TierId = 1, Weight = 70.00, Name = "Slot 1 (Commun)" },
			{ SlotIndex = 2, TierId = 2, Weight = 24.00, Name = "Slot 2 (Inhabituel)" },
			{ SlotIndex = 3, TierId = 3, Weight = 5.50, Name = "Slot 3 (Rare)" },
			{ SlotIndex = 4, TierId = 4, Weight = 0.49, Name = "Slot 4 (Mythique / Clé)" },
			{ SlotIndex = 5, ApexId = "Apex_B1", Weight = 0.01, Name = "Slot 5 (Anomalie Apex)" },
		},
		PityRareThreshold = 30,
		PityMythicThreshold = 250,
		TargetRareTier = 3,
		TargetMythicTier = 4,
		ApexId = "Apex_B1",
		ApexWeight = 0.01,
	},
	["C2_Cyber"] = {
		Id = "C2_Cyber",
		Name = "🔵 Cyber Core",
		Cost = 1000,
		Color = Color3.fromRGB(0, 200, 255),
		Description = "Circuits quantiques et condensateurs haute fréquence.",
		Probabilities = {
			{ SlotIndex = 1, TierId = 4, Weight = 70.00, Name = "Slot 1 (Commun)" },
			{ SlotIndex = 2, TierId = 5, Weight = 24.00, Name = "Slot 2 (Inhabituel)" },
			{ SlotIndex = 3, TierId = 6, Weight = 5.50, Name = "Slot 3 (Rare)" },
			{ SlotIndex = 4, TierId = 7, Weight = 0.49, Name = "Slot 4 (Mythique / Clé)" },
			{ SlotIndex = 5, ApexId = "Apex_B2", Weight = 0.01, Name = "Slot 5 (Anomalie Apex)" },
		},
		PityRareThreshold = 30,
		PityMythicThreshold = 250,
		TargetRareTier = 6,
		TargetMythicTier = 7,
		ApexId = "Apex_B2",
		ApexWeight = 0.01,
	},
	["C3_Solar"] = {
		Id = "C3_Solar",
		Name = "🟡 Solaire Core",
		Cost = 10000,
		Color = Color3.fromRGB(255, 180, 0),
		Description = "Chaleur stellaire condensée et plasma pur.",
		Probabilities = {
			{ SlotIndex = 1, TierId = 7, Weight = 70.00, Name = "Slot 1 (Commun)" },
			{ SlotIndex = 2, TierId = 8, Weight = 24.00, Name = "Slot 2 (Inhabituel)" },
			{ SlotIndex = 3, TierId = 9, Weight = 5.50, Name = "Slot 3 (Rare)" },
			{ SlotIndex = 4, TierId = 10, Weight = 0.49, Name = "Slot 4 (Mythique / Clé)" },
			{ SlotIndex = 5, ApexId = "Apex_B3", Weight = 0.01, Name = "Slot 5 (Anomalie Apex)" },
		},
		PityRareThreshold = 30,
		PityMythicThreshold = 250,
		TargetRareTier = 9,
		TargetMythicTier = 10,
		ApexId = "Apex_B3",
		ApexWeight = 0.01,
	},
	["C4_Toxic"] = {
		Id = "C4_Toxic",
		Name = "🟢 Toxique Core",
		Cost = 100000,
		Color = Color3.fromRGB(50, 255, 60),
		Description = "Radiations plasmiques hautement instables.",
		Probabilities = {
			{ SlotIndex = 1, TierId = 10, Weight = 70.00, Name = "Slot 1 (Commun)" },
			{ SlotIndex = 2, TierId = 11, Weight = 24.00, Name = "Slot 2 (Inhabituel)" },
			{ SlotIndex = 3, TierId = 12, Weight = 5.50, Name = "Slot 3 (Rare)" },
			{ SlotIndex = 4, TierId = 13, Weight = 0.49, Name = "Slot 4 (Mythique / Clé)" },
			{ SlotIndex = 5, ApexId = "Apex_B4", Weight = 0.01, Name = "Slot 5 (Anomalie Apex)" },
		},
		PityRareThreshold = 30,
		PityMythicThreshold = 250,
		TargetRareTier = 12,
		TargetMythicTier = 13,
		ApexId = "Apex_B4",
		ApexWeight = 0.01,
	},
	["C5_Cryo"] = {
		Id = "C5_Cryo",
		Name = "❄️ Cryo Core",
		Cost = 1000000,
		Color = Color3.fromRGB(0, 220, 255),
		Description = "Zéro absolu figeant le continuum de l'espace.",
		Probabilities = {
			{ SlotIndex = 1, TierId = 13, Weight = 70.00, Name = "Slot 1 (Commun)" },
			{ SlotIndex = 2, TierId = 14, Weight = 24.00, Name = "Slot 2 (Inhabituel)" },
			{ SlotIndex = 3, TierId = 15, Weight = 5.50, Name = "Slot 3 (Rare)" },
			{ SlotIndex = 4, TierId = 16, Weight = 0.49, Name = "Slot 4 (Mythique / Clé)" },
			{ SlotIndex = 5, ApexId = "Apex_B5", Weight = 0.01, Name = "Slot 5 (Anomalie Apex)" },
		},
		PityRareThreshold = 30,
		PityMythicThreshold = 250,
		TargetRareTier = 15,
		TargetMythicTier = 16,
		ApexId = "Apex_B5",
		ApexWeight = 0.01,
	},
	["C6_Eclipse"] = {
		Id = "C6_Eclipse",
		Name = "🟣 Éclipse Core",
		Cost = 10000000,
		Color = Color3.fromRGB(180, 50, 255),
		Description = "Obscurité gravitationnelle totale absorbant la lumière.",
		Probabilities = {
			{ SlotIndex = 1, TierId = 16, Weight = 70.00, Name = "Slot 1 (Commun)" },
			{ SlotIndex = 2, TierId = 17, Weight = 24.00, Name = "Slot 2 (Inhabituel)" },
			{ SlotIndex = 3, TierId = 18, Weight = 5.50, Name = "Slot 3 (Rare)" },
			{ SlotIndex = 4, TierId = 19, Weight = 0.49, Name = "Slot 4 (Mythique / Clé)" },
			{ SlotIndex = 5, ApexId = "Apex_B6", Weight = 0.01, Name = "Slot 5 (Anomalie Apex)" },
		},
		PityRareThreshold = 30,
		PityMythicThreshold = 250,
		TargetRareTier = 18,
		TargetMythicTier = 19,
		ApexId = "Apex_B6",
		ApexWeight = 0.01,
	},
	["C7_Blood"] = {
		Id = "C7_Blood",
		Name = "🔴 Sanglant Core",
		Cost = 100000000,
		Color = Color3.fromRGB(255, 30, 50),
		Description = "Anomalies destructrices issues d'hypernovas stellaires.",
		Probabilities = {
			{ SlotIndex = 1, TierId = 19, Weight = 70.00, Name = "Slot 1 (Commun)" },
			{ SlotIndex = 2, TierId = 20, Weight = 24.00, Name = "Slot 2 (Inhabituel)" },
			{ SlotIndex = 3, TierId = 21, Weight = 5.50, Name = "Slot 3 (Rare)" },
			{ SlotIndex = 4, TierId = 22, Weight = 0.49, Name = "Slot 4 (Mythique / Clé)" },
			{ SlotIndex = 5, ApexId = "Apex_B7", Weight = 0.01, Name = "Slot 5 (Anomalie Apex)" },
		},
		PityRareThreshold = 30,
		PityMythicThreshold = 250,
		TargetRareTier = 21,
		TargetMythicTier = 22,
		ApexId = "Apex_B7",
		ApexWeight = 0.01,
	},
	["C8_Neutron"] = {
		Id = "C8_Neutron",
		Name = "⚪ Neutronique Core",
		Cost = 1000000000,
		Color = Color3.fromRGB(230, 230, 255),
		Description = "Matière stellaire compressée à l'extrême densité.",
		Probabilities = {
			{ SlotIndex = 1, TierId = 22, Weight = 70.00, Name = "Slot 1 (Commun)" },
			{ SlotIndex = 2, TierId = 23, Weight = 24.00, Name = "Slot 2 (Inhabituel)" },
			{ SlotIndex = 3, TierId = 24, Weight = 5.50, Name = "Slot 3 (Rare)" },
			{ SlotIndex = 4, TierId = 25, Weight = 0.49, Name = "Slot 4 (Mythique / Clé)" },
			{ SlotIndex = 5, ApexId = "Apex_B8", Weight = 0.01, Name = "Slot 5 (Anomalie Apex)" },
		},
		PityRareThreshold = 30,
		PityMythicThreshold = 250,
		TargetRareTier = 24,
		TargetMythicTier = 25,
		ApexId = "Apex_B8",
		ApexWeight = 0.01,
	},
	["C9_Chrono"] = {
		Id = "C9_Chrono",
		Name = "⏳ Chrono Core",
		Cost = 10000000000,
		Color = Color3.fromRGB(255, 215, 0),
		Description = "Courbures temporelles et tachyons supraluminiques.",
		Probabilities = {
			{ SlotIndex = 1, TierId = 25, Weight = 70.00, Name = "Slot 1 (Commun)" },
			{ SlotIndex = 2, TierId = 26, Weight = 24.00, Name = "Slot 2 (Inhabituel)" },
			{ SlotIndex = 3, TierId = 27, Weight = 5.50, Name = "Slot 3 (Rare)" },
			{ SlotIndex = 4, TierId = 28, Weight = 0.49, Name = "Slot 4 (Mythique / Clé)" },
			{ SlotIndex = 5, ApexId = "Apex_B9", Weight = 0.01, Name = "Slot 5 (Anomalie Apex)" },
		},
		PityRareThreshold = 30,
		PityMythicThreshold = 250,
		TargetRareTier = 27,
		TargetMythicTier = 28,
		ApexId = "Apex_B9",
		ApexWeight = 0.01,
	},
	["C10_Quasar"] = {
		Id = "C10_Quasar",
		Name = "✨ Quasar Core",
		Cost = 100000000000,
		Color = Color3.fromRGB(0, 255, 240),
		Description = "Jets relativistes et rayonnement synchrotron cosmique.",
		Probabilities = {
			{ SlotIndex = 1, TierId = 28, Weight = 70.00, Name = "Slot 1 (Commun)" },
			{ SlotIndex = 2, TierId = 29, Weight = 24.00, Name = "Slot 2 (Inhabituel)" },
			{ SlotIndex = 3, TierId = 30, Weight = 5.50, Name = "Slot 3 (Rare)" },
			{ SlotIndex = 4, TierId = 31, Weight = 0.49, Name = "Slot 4 (Mythique / Clé)" },
			{ SlotIndex = 5, ApexId = "Apex_B10", Weight = 0.01, Name = "Slot 5 (Anomalie Apex)" },
		},
		PityRareThreshold = 30,
		PityMythicThreshold = 250,
		TargetRareTier = 30,
		TargetMythicTier = 31,
		ApexId = "Apex_B10",
		ApexWeight = 0.01,
	},
	["C11_Primordial"] = {
		Id = "C11_Primordial",
		Name = "💥 Primordial Core",
		Cost = 1000000000000,
		Color = Color3.fromRGB(255, 120, 80),
		Description = "Énergie résiduelle du premier instant de l'univers.",
		Probabilities = {
			{ SlotIndex = 1, TierId = 31, Weight = 70.00, Name = "Slot 1 (Commun)" },
			{ SlotIndex = 2, TierId = 32, Weight = 24.00, Name = "Slot 2 (Inhabituel)" },
			{ SlotIndex = 3, TierId = 33, Weight = 5.50, Name = "Slot 3 (Rare)" },
			{ SlotIndex = 4, TierId = 34, Weight = 0.49, Name = "Slot 4 (Mythique / Clé)" },
			{ SlotIndex = 5, ApexId = "Apex_B11", Weight = 0.01, Name = "Slot 5 (Anomalie Apex)" },
		},
		PityRareThreshold = 30,
		PityMythicThreshold = 250,
		TargetRareTier = 33,
		TargetMythicTier = 34,
		ApexId = "Apex_B11",
		ApexWeight = 0.01,
	},
	["C12_Abyss"] = {
		Id = "C12_Abyss",
		Name = "🌌 Abyssal Core",
		Cost = 10000000000000,
		Color = Color3.fromRGB(140, 50, 220),
		Description = "Gouffre dimensionnel insondable du vide quantique.",
		Probabilities = {
			{ SlotIndex = 1, TierId = 34, Weight = 70.00, Name = "Slot 1 (Commun)" },
			{ SlotIndex = 2, TierId = 35, Weight = 24.00, Name = "Slot 2 (Inhabituel)" },
			{ SlotIndex = 3, TierId = 36, Weight = 5.50, Name = "Slot 3 (Rare)" },
			{ SlotIndex = 4, TierId = 37, Weight = 0.49, Name = "Slot 4 (Mythique / Clé)" },
			{ SlotIndex = 5, ApexId = "Apex_B12", Weight = 0.01, Name = "Slot 5 (Anomalie Apex)" },
		},
		PityRareThreshold = 30,
		PityMythicThreshold = 250,
		TargetRareTier = 36,
		TargetMythicTier = 37,
		ApexId = "Apex_B12",
		ApexWeight = 0.01,
	},
	["C13_Horizon"] = {
		Id = "C13_Horizon",
		Name = "🪐 Horizon Core",
		Cost = 100000000000000,
		Color = Color3.fromRGB(255, 170, 220),
		Description = "Limite absolue de l'espace-temps et des événements.",
		Probabilities = {
			{ SlotIndex = 1, TierId = 37, Weight = 70.00, Name = "Slot 1 (Commun)" },
			{ SlotIndex = 2, TierId = 38, Weight = 24.00, Name = "Slot 2 (Inhabituel)" },
			{ SlotIndex = 3, TierId = 39, Weight = 5.50, Name = "Slot 3 (Rare)" },
			{ SlotIndex = 4, TierId = 40, Weight = 0.49, Name = "Slot 4 (Mythique / Clé)" },
			{ SlotIndex = 5, ApexId = "Apex_B13", Weight = 0.01, Name = "Slot 5 (Anomalie Apex)" },
		},
		PityRareThreshold = 30,
		PityMythicThreshold = 250,
		TargetRareTier = 39,
		TargetMythicTier = 40,
		ApexId = "Apex_B13",
		ApexWeight = 0.01,
	},
	["C14_Multiverse"] = {
		Id = "C14_Multiverse",
		Name = "🔮 Multivers Core",
		Cost = 1000000000000000,
		Color = Color3.fromRGB(0, 255, 200),
		Description = "Confluence infinie des réalités parallèles.",
		Probabilities = {
			{ SlotIndex = 1, TierId = 40, Weight = 70.00, Name = "Slot 1 (Commun)" },
			{ SlotIndex = 2, TierId = 41, Weight = 24.00, Name = "Slot 2 (Inhabituel)" },
			{ SlotIndex = 3, TierId = 42, Weight = 5.50, Name = "Slot 3 (Rare)" },
			{ SlotIndex = 4, TierId = 43, Weight = 0.49, Name = "Slot 4 (Mythique / Clé)" },
			{ SlotIndex = 5, ApexId = "Apex_B14", Weight = 0.01, Name = "Slot 5 (Anomalie Apex)" },
		},
		PityRareThreshold = 30,
		PityMythicThreshold = 250,
		TargetRareTier = 42,
		TargetMythicTier = 43,
		ApexId = "Apex_B14",
		ApexWeight = 0.01,
	},
	["C15_Omniverse"] = {
		Id = "C15_Omniverse",
		Name = "👑 Omnivers Apex Core",
		Cost = 10000000000000000,
		Color = Color3.fromRGB(255, 255, 255),
		Description = "Le sommet ultime de l'existence quantique.",
		Probabilities = {
			{ SlotIndex = 1, TierId = 43, Weight = 70.00, Name = "Slot 1 (Commun)" },
			{ SlotIndex = 2, TierId = 44, Weight = 24.00, Name = "Slot 2 (Inhabituel)" },
			{ SlotIndex = 3, TierId = 45, Weight = 5.50, Name = "Slot 3 (Rare)" },
			{ SlotIndex = 4, TierId = 45, Weight = 0.49, Name = "Slot 4 (Mythique / Clé)" },
			{ SlotIndex = 5, ApexId = "Apex_B15", Weight = 0.01, Name = "Slot 5 (Anomalie Apex)" },
		},
		PityRareThreshold = 30,
		PityMythicThreshold = 250,
		TargetRareTier = 45,
		TargetMythicTier = 45,
		ApexId = "Apex_B15",
		ApexWeight = 0.01,
	},
}

-- Alias des anciennes boîtes
RollBoxes["BasicCore"] = RollBoxes["C1_Scrap"]
RollBoxes["StellarCore"] = RollBoxes["C3_Solar"]
RollBoxes["VoidCore"] = RollBoxes["C6_Eclipse"]
RollBoxes["C8_Omniverse"] = RollBoxes["C15_Omniverse"]

local OrderedBoxKeys = {
	"C1_Scrap",
	"C2_Cyber",
	"C3_Solar",
	"C4_Toxic",
	"C5_Cryo",
	"C6_Eclipse",
	"C7_Blood",
	"C8_Neutron",
	"C9_Chrono",
	"C10_Quasar",
	"C11_Primordial",
	"C12_Abyss",
	"C13_Horizon",
	"C14_Multiverse",
	"C15_Omniverse",
}


local TierVariants: { [number]: { { Id: string, Name: string, VisualColor: Color3, AccretionColor: Color3 } } } = {
	[1] = {
		{ Id = "T1_IronShard", Name = "Éclat de Boulon", VisualColor = Color3.fromRGB(20, 18, 25), AccretionColor = Color3.fromRGB(140, 130, 150) },
		{ Id = "T1_ScrapVortex", Name = "Vortex de Tôle", VisualColor = Color3.fromRGB(22, 16, 20), AccretionColor = Color3.fromRGB(160, 110, 90) },
		{ Id = "T1_RustSpire", Name = "Spire de Ferraille", VisualColor = Color3.fromRGB(18, 14, 22), AccretionColor = Color3.fromRGB(130, 140, 135) },
		{ Id = "T1_WasteSingularity", Name = "Puits de Rouille", VisualColor = Color3.fromRGB(25, 15, 18), AccretionColor = Color3.fromRGB(175, 125, 100) },
	},
	[2] = {
		{ Id = "T2_MagneticSink", Name = "Siphon Magnétique", VisualColor = Color3.fromRGB(12, 22, 28), AccretionColor = Color3.fromRGB(0, 240, 180) },
		{ Id = "T2_ReinforcedCore", Name = "Noyau Renforcé", VisualColor = Color3.fromRGB(15, 25, 32), AccretionColor = Color3.fromRGB(0, 225, 210) },
		{ Id = "T2_AlloySingularity", Name = "Singularité d'Alliage", VisualColor = Color3.fromRGB(10, 28, 25), AccretionColor = Color3.fromRGB(40, 255, 190) },
		{ Id = "T2_SteelVortex", Name = "Vortex d'Acier Pur", VisualColor = Color3.fromRGB(18, 20, 28), AccretionColor = Color3.fromRGB(20, 230, 220) },
	},
	[3] = {
		{ Id = "T3_FluxOrb", Name = "Orbe de Flux", VisualColor = Color3.fromRGB(12, 28, 45), AccretionColor = Color3.fromRGB(0, 160, 255) },
		{ Id = "T3_PolarSingularity", Name = "Singularité Polaire", VisualColor = Color3.fromRGB(15, 22, 42), AccretionColor = Color3.fromRGB(0, 210, 255) },
		{ Id = "T3_CoilWell", Name = "Puits Bobiné", VisualColor = Color3.fromRGB(18, 30, 48), AccretionColor = Color3.fromRGB(50, 190, 255) },
		{ Id = "T3_MagneticEye", Name = "L'Œil Magnétique", VisualColor = Color3.fromRGB(8, 20, 38), AccretionColor = Color3.fromRGB(0, 230, 255) },
	},
	[4] = {
		{ Id = "T4_DataRift", Name = "Faille de Données", VisualColor = Color3.fromRGB(18, 5, 32), AccretionColor = Color3.fromRGB(190, 30, 255) },
		{ Id = "T4_BinaryVortex", Name = "Maelström Binaire", VisualColor = Color3.fromRGB(14, 8, 30), AccretionColor = Color3.fromRGB(160, 0, 240) },
		{ Id = "T4_SiliconCore", Name = "Cœur de Silicium", VisualColor = Color3.fromRGB(20, 10, 35), AccretionColor = Color3.fromRGB(210, 50, 255) },
		{ Id = "T4_LogicSingularity", Name = "Singularité Logique", VisualColor = Color3.fromRGB(12, 6, 28), AccretionColor = Color3.fromRGB(180, 20, 255) },
	},
	[5] = {
		{ Id = "T5_BitStream", Name = "Flux de Bits", VisualColor = Color3.fromRGB(22, 10, 28), AccretionColor = Color3.fromRGB(255, 120, 20) },
		{ Id = "T5_CyberNode", Name = "Nœud Cybernétique", VisualColor = Color3.fromRGB(25, 8, 22), AccretionColor = Color3.fromRGB(255, 90, 0) },
		{ Id = "T5_QuantumBus", Name = "Bus Quantique", VisualColor = Color3.fromRGB(18, 12, 30), AccretionColor = Color3.fromRGB(255, 150, 50) },
		{ Id = "T5_MemoryWell", Name = "Puits de Mémoire", VisualColor = Color3.fromRGB(28, 14, 25), AccretionColor = Color3.fromRGB(240, 100, 10) },
	},
	[6] = {
		{ Id = "T6_HoloMatrix", Name = "Matrice Holographique", VisualColor = Color3.fromRGB(30, 5, 20), AccretionColor = Color3.fromRGB(255, 60, 120) },
		{ Id = "T6_NeuralVoid", Name = "Vide Neuronal", VisualColor = Color3.fromRGB(25, 8, 25), AccretionColor = Color3.fromRGB(255, 40, 100) },
		{ Id = "T6_CyberNexus", Name = "Nexus Cybernétique", VisualColor = Color3.fromRGB(28, 10, 18), AccretionColor = Color3.fromRGB(255, 80, 140) },
		{ Id = "T6_OverclockCore", Name = "Noyau Surcadencé", VisualColor = Color3.fromRGB(32, 12, 22), AccretionColor = Color3.fromRGB(255, 30, 90) },
	},
	[7] = {
		{ Id = "T7_HeliosRift", Name = "Faille d'Hélios", VisualColor = Color3.fromRGB(35, 18, 5), AccretionColor = Color3.fromRGB(255, 190, 20) },
		{ Id = "T7_PlasmaSingularity", Name = "Singularité de Plasma", VisualColor = Color3.fromRGB(32, 15, 8), AccretionColor = Color3.fromRGB(255, 170, 0) },
		{ Id = "T7_SolarProminence", Name = "Protubérance Solaire", VisualColor = Color3.fromRGB(38, 22, 10), AccretionColor = Color3.fromRGB(255, 210, 50) },
		{ Id = "T7_SolarWell", Name = "Puits Solaire", VisualColor = Color3.fromRGB(30, 14, 6), AccretionColor = Color3.fromRGB(255, 180, 10) },
	},
	[8] = {
		{ Id = "T8_SolarHalo", Name = "Halo Photosphérique", VisualColor = Color3.fromRGB(38, 20, 8), AccretionColor = Color3.fromRGB(255, 230, 80) },
		{ Id = "T8_IncandescentCore", Name = "Cœur Incandescent", VisualColor = Color3.fromRGB(40, 25, 10), AccretionColor = Color3.fromRGB(255, 215, 40) },
		{ Id = "T8_SolarStorm", Name = "Tempête Coronale", VisualColor = Color3.fromRGB(36, 18, 5), AccretionColor = Color3.fromRGB(255, 200, 60) },
		{ Id = "T8_FusionSingularity", Name = "Singularité de Fusion", VisualColor = Color3.fromRGB(42, 22, 12), AccretionColor = Color3.fromRGB(255, 240, 100) },
	},
	[9] = {
		{ Id = "T9_StarFurnace", Name = "Fournaise Stellaire", VisualColor = Color3.fromRGB(45, 15, 15), AccretionColor = Color3.fromRGB(255, 120, 60) },
		{ Id = "T9_SolarEye", Name = "L'Œil d'Hélios", VisualColor = Color3.fromRGB(42, 18, 12), AccretionColor = Color3.fromRGB(255, 150, 40) },
		{ Id = "T9_HyperFlare", Name = "Hyper-Éruption", VisualColor = Color3.fromRGB(48, 20, 18), AccretionColor = Color3.fromRGB(255, 100, 50) },
		{ Id = "T9_NovaSingularity", Name = "Singularité Nova", VisualColor = Color3.fromRGB(40, 14, 20), AccretionColor = Color3.fromRGB(255, 140, 80) },
	},
	[10] = {
		{ Id = "T10_VenomWell", Name = "Puits de Venin", VisualColor = Color3.fromRGB(10, 32, 12), AccretionColor = Color3.fromRGB(70, 255, 80) },
		{ Id = "T10_CorrosiveVortex", Name = "Vortex Corrosif", VisualColor = Color3.fromRGB(8, 28, 15), AccretionColor = Color3.fromRGB(40, 255, 90) },
		{ Id = "T10_RadSink", Name = "Siphon Radioactif", VisualColor = Color3.fromRGB(12, 35, 10), AccretionColor = Color3.fromRGB(80, 255, 60) },
		{ Id = "T10_ToxinCore", Name = "Noyau Toxique", VisualColor = Color3.fromRGB(14, 30, 18), AccretionColor = Color3.fromRGB(60, 255, 110) },
	},
	[11] = {
		{ Id = "T11_AcidVortex", Name = "Maelström Acide", VisualColor = Color3.fromRGB(12, 36, 14), AccretionColor = Color3.fromRGB(100, 255, 70) },
		{ Id = "T11_CausticEye", Name = "L'Œil Caustique", VisualColor = Color3.fromRGB(15, 38, 12), AccretionColor = Color3.fromRGB(120, 255, 90) },
		{ Id = "T11_BiochemCore", Name = "Noyau Biochimique", VisualColor = Color3.fromRGB(10, 34, 18), AccretionColor = Color3.fromRGB(80, 255, 100) },
		{ Id = "T11_IsotopeRift", Name = "Faille Isotopique", VisualColor = Color3.fromRGB(14, 40, 16), AccretionColor = Color3.fromRGB(110, 255, 80) },
	},
	[12] = {
		{ Id = "T12_GammaAbyss", Name = "Gouffre Gamma", VisualColor = Color3.fromRGB(14, 42, 16), AccretionColor = Color3.fromRGB(140, 255, 100) },
		{ Id = "T12_FissionCore", Name = "Cœur de Fission", VisualColor = Color3.fromRGB(16, 45, 14), AccretionColor = Color3.fromRGB(160, 255, 80) },
		{ Id = "T12_PlutoniumWell", Name = "Puits de Plutonium", VisualColor = Color3.fromRGB(12, 38, 20), AccretionColor = Color3.fromRGB(130, 255, 120) },
		{ Id = "T12_CriticalMass", Name = "Masse Critique", VisualColor = Color3.fromRGB(18, 44, 18), AccretionColor = Color3.fromRGB(150, 255, 90) },
	},
	[13] = {
		{ Id = "T13_FrostVortex", Name = "Vortex de Givre", VisualColor = Color3.fromRGB(8, 25, 42), AccretionColor = Color3.fromRGB(0, 230, 255) },
		{ Id = "T13_GlacialWell", Name = "Puits Glaciaire", VisualColor = Color3.fromRGB(10, 28, 45), AccretionColor = Color3.fromRGB(40, 240, 255) },
		{ Id = "T13_BorealRift", Name = "Faille Boréale", VisualColor = Color3.fromRGB(6, 22, 40), AccretionColor = Color3.fromRGB(20, 215, 255) },
		{ Id = "T13_IceSingularity", Name = "Singularité de Glace", VisualColor = Color3.fromRGB(12, 30, 48), AccretionColor = Color3.fromRGB(60, 245, 255) },
	},
	[14] = {
		{ Id = "T14_KelvinZero", Name = "Zéro Kelvin", VisualColor = Color3.fromRGB(6, 28, 48), AccretionColor = Color3.fromRGB(80, 245, 255) },
		{ Id = "T14_CryoCore", Name = "Cœur Cryogénique", VisualColor = Color3.fromRGB(8, 32, 52), AccretionColor = Color3.fromRGB(100, 250, 255) },
		{ Id = "T14_FrozenHorizon", Name = "Horizon Gelé", VisualColor = Color3.fromRGB(10, 26, 44), AccretionColor = Color3.fromRGB(70, 235, 255) },
		{ Id = "T14_PermafrostSink", Name = "Siphon Pergélisol", VisualColor = Color3.fromRGB(5, 30, 50), AccretionColor = Color3.fromRGB(90, 240, 255) },
	},
	[15] = {
		{ Id = "T15_BlizzardEye", Name = "L'Œil du Blizzard", VisualColor = Color3.fromRGB(10, 35, 55), AccretionColor = Color3.fromRGB(140, 250, 255) },
		{ Id = "T15_SpectralVoid", Name = "Vide Spectral", VisualColor = Color3.fromRGB(12, 38, 58), AccretionColor = Color3.fromRGB(160, 255, 255) },
		{ Id = "T15_CometCore", Name = "Noyau Cométaire", VisualColor = Color3.fromRGB(8, 32, 52), AccretionColor = Color3.fromRGB(120, 245, 255) },
		{ Id = "T15_AstralFrost", Name = "Givre Astral", VisualColor = Color3.fromRGB(14, 40, 60), AccretionColor = Color3.fromRGB(150, 255, 255) },
	},
	[16] = {
		{ Id = "T16_UmbraCore", Name = "Noyau d'Ombre", VisualColor = Color3.fromRGB(24, 8, 38), AccretionColor = Color3.fromRGB(170, 40, 245) },
		{ Id = "T16_EclipseVeil", Name = "Voile d'Éclipse", VisualColor = Color3.fromRGB(20, 6, 32), AccretionColor = Color3.fromRGB(150, 30, 230) },
		{ Id = "T16_NocturneWell", Name = "Puits Nocturne", VisualColor = Color3.fromRGB(26, 10, 42), AccretionColor = Color3.fromRGB(190, 60, 255) },
		{ Id = "T16_LunarShadow", Name = "Ombre Lunaire", VisualColor = Color3.fromRGB(22, 5, 35), AccretionColor = Color3.fromRGB(160, 45, 240) },
	},
	[17] = {
		{ Id = "T17_DarkMaw", Name = "Gueule Noire", VisualColor = Color3.fromRGB(22, 5, 38), AccretionColor = Color3.fromRGB(190, 50, 255) },
		{ Id = "T17_ShadowVortex", Name = "Vortex des Ténèbres", VisualColor = Color3.fromRGB(25, 8, 42), AccretionColor = Color3.fromRGB(210, 70, 255) },
		{ Id = "T17_NightfallSingularity", Name = "Singularité du Crépuscule", VisualColor = Color3.fromRGB(20, 4, 35), AccretionColor = Color3.fromRGB(180, 40, 245) },
		{ Id = "T17_ObscureWell", Name = "Puits Obscur", VisualColor = Color3.fromRGB(28, 10, 45), AccretionColor = Color3.fromRGB(200, 60, 255) },
	},
	[18] = {
		{ Id = "T18_BlackVeil", Name = "Voile Noir", VisualColor = Color3.fromRGB(24, 4, 42), AccretionColor = Color3.fromRGB(220, 80, 255) },
		{ Id = "T18_VoidEclipse", Name = "Éclipse du Vide", VisualColor = Color3.fromRGB(20, 2, 38), AccretionColor = Color3.fromRGB(200, 60, 255) },
		{ Id = "T18_SilentDarkness", Name = "Ténèbres Silencieuses", VisualColor = Color3.fromRGB(26, 6, 45), AccretionColor = Color3.fromRGB(230, 90, 255) },
		{ Id = "T18_EternalShadow", Name = "Ombre Éternelle", VisualColor = Color3.fromRGB(22, 5, 40), AccretionColor = Color3.fromRGB(215, 75, 255) },
	},
	[19] = {
		{ Id = "T19_CrimsonRift", Name = "Faille Cramoisie", VisualColor = Color3.fromRGB(40, 8, 12), AccretionColor = Color3.fromRGB(255, 40, 70) },
		{ Id = "T19_BloodSink", Name = "Siphon Sanglant", VisualColor = Color3.fromRGB(36, 6, 10), AccretionColor = Color3.fromRGB(245, 25, 55) },
		{ Id = "T19_RubySingularity", Name = "Singularité Rubis", VisualColor = Color3.fromRGB(44, 10, 15), AccretionColor = Color3.fromRGB(255, 60, 90) },
		{ Id = "T19_ScarletVortex", Name = "Vortex Écarlate", VisualColor = Color3.fromRGB(38, 8, 14), AccretionColor = Color3.fromRGB(250, 35, 65) },
	},
	[20] = {
		{ Id = "T20_CarnageCore", Name = "Noyau de Carnage", VisualColor = Color3.fromRGB(45, 6, 14), AccretionColor = Color3.fromRGB(255, 50, 80) },
		{ Id = "T20_BloodWell", Name = "Puits de Sang", VisualColor = Color3.fromRGB(42, 5, 12), AccretionColor = Color3.fromRGB(255, 30, 60) },
		{ Id = "T20_FuryNova", Name = "Nova de Fureur", VisualColor = Color3.fromRGB(48, 8, 18), AccretionColor = Color3.fromRGB(255, 70, 100) },
		{ Id = "T20_CrimsonStorm", Name = "Tempête Cramoisie", VisualColor = Color3.fromRGB(40, 4, 10), AccretionColor = Color3.fromRGB(240, 20, 50) },
	},
	[21] = {
		{ Id = "T21_StarConsumer", Name = "Dévoreur d'Étoiles", VisualColor = Color3.fromRGB(50, 8, 18), AccretionColor = Color3.fromRGB(255, 80, 110) },
		{ Id = "T21_BloodReaper", Name = "Moissonneur Sanglant", VisualColor = Color3.fromRGB(46, 5, 15), AccretionColor = Color3.fromRGB(255, 60, 90) },
		{ Id = "T21_SanguineEye", Name = "L'Œil Sanguin", VisualColor = Color3.fromRGB(52, 10, 20), AccretionColor = Color3.fromRGB(255, 90, 120) },
		{ Id = "T21_CrimsonOblivion", Name = "Oubli Cramoisi", VisualColor = Color3.fromRGB(44, 4, 12), AccretionColor = Color3.fromRGB(255, 40, 70) },
	},
	[22] = {
		{ Id = "T22_PulsarCore", Name = "Cœur de Pulsar", VisualColor = Color3.fromRGB(12, 18, 48), AccretionColor = Color3.fromRGB(0, 245, 255) },
		{ Id = "T22_NeutronWell", Name = "Puits Neutronique", VisualColor = Color3.fromRGB(15, 20, 52), AccretionColor = Color3.fromRGB(30, 255, 255) },
		{ Id = "T22_DenseSingularity", Name = "Singularité Dense", VisualColor = Color3.fromRGB(10, 15, 45), AccretionColor = Color3.fromRGB(0, 230, 250) },
		{ Id = "T22_MagneticCore", Name = "Noyau Magnétisé", VisualColor = Color3.fromRGB(18, 22, 55), AccretionColor = Color3.fromRGB(60, 255, 255) },
	},
	[23] = {
		{ Id = "T23_HyperMagnetar", Name = "Hyper-Magnétar", VisualColor = Color3.fromRGB(15, 22, 55), AccretionColor = Color3.fromRGB(50, 255, 255) },
		{ Id = "T23_FluxPulsar", Name = "Pulsar de Flux", VisualColor = Color3.fromRGB(18, 25, 58), AccretionColor = Color3.fromRGB(80, 255, 255) },
		{ Id = "T23_MagneticStorm", Name = "Tempête Magnétique", VisualColor = Color3.fromRGB(12, 20, 50), AccretionColor = Color3.fromRGB(40, 240, 255) },
		{ Id = "T23_OverchargedWell", Name = "Puits Surchargé", VisualColor = Color3.fromRGB(20, 28, 62), AccretionColor = Color3.fromRGB(100, 255, 255) },
	},
	[24] = {
		{ Id = "T24_PulsarBeam", Name = "Faisceau de Pulsar", VisualColor = Color3.fromRGB(20, 28, 62), AccretionColor = Color3.fromRGB(100, 255, 255) },
		{ Id = "T24_UltraDenseStar", Name = "Étoile Ultra-Dense", VisualColor = Color3.fromRGB(22, 30, 65), AccretionColor = Color3.fromRGB(120, 255, 255) },
		{ Id = "T24_QuasarAlphaCore", Name = "Cœur Alpha Neutronique", VisualColor = Color3.fromRGB(18, 25, 58), AccretionColor = Color3.fromRGB(80, 250, 255) },
		{ Id = "T24_GravityPulsar", Name = "Pulsar Gravitationnel", VisualColor = Color3.fromRGB(25, 32, 68), AccretionColor = Color3.fromRGB(140, 255, 255) },
	},
	[25] = {
		{ Id = "T25_ChronoRift", Name = "Faille Chronologique", VisualColor = Color3.fromRGB(32, 24, 10), AccretionColor = Color3.fromRGB(255, 210, 60) },
		{ Id = "T25_TimeDilation", Name = "Dilatation Temporelle", VisualColor = Color3.fromRGB(35, 26, 12), AccretionColor = Color3.fromRGB(255, 225, 80) },
		{ Id = "T25_HourglassSingularity", Name = "Singularité Sablier", VisualColor = Color3.fromRGB(30, 22, 8), AccretionColor = Color3.fromRGB(255, 195, 40) },
		{ Id = "T25_ChronoWell", Name = "Puits de Chronos", VisualColor = Color3.fromRGB(38, 28, 15), AccretionColor = Color3.fromRGB(255, 235, 100) },
	},
	[26] = {
		{ Id = "T26_TachyonVortex", Name = "Vortex Tachyonique", VisualColor = Color3.fromRGB(35, 26, 12), AccretionColor = Color3.fromRGB(255, 225, 80) },
		{ Id = "T26_TimeLoop", Name = "Boucle Temporelle", VisualColor = Color3.fromRGB(38, 28, 15), AccretionColor = Color3.fromRGB(255, 235, 100) },
		{ Id = "T26_TemporalFold", Name = "Pli Temporel", VisualColor = Color3.fromRGB(32, 24, 10), AccretionColor = Color3.fromRGB(255, 210, 60) },
		{ Id = "T26_TachyonStream", Name = "Flux de Tachyons", VisualColor = Color3.fromRGB(40, 30, 18), AccretionColor = Color3.fromRGB(255, 245, 120) },
	},
	[27] = {
		{ Id = "T27_TimelineCollapse", Name = "Effondrement Temporel", VisualColor = Color3.fromRGB(40, 30, 15), AccretionColor = Color3.fromRGB(255, 240, 100) },
		{ Id = "T27_ChronoPrime", Name = "Chrono-Prime", VisualColor = Color3.fromRGB(42, 32, 18), AccretionColor = Color3.fromRGB(255, 250, 120) },
		{ Id = "T27_ParadoxWell", Name = "Puits du Paradoxe", VisualColor = Color3.fromRGB(38, 28, 12), AccretionColor = Color3.fromRGB(255, 230, 80) },
		{ Id = "T27_EternalLoop", Name = "Boucle Éternelle", VisualColor = Color3.fromRGB(45, 35, 20), AccretionColor = Color3.fromRGB(255, 255, 140) },
	},
	[28] = {
		{ Id = "T28_QuasarJet", Name = "Jet de Quasar", VisualColor = Color3.fromRGB(38, 18, 5), AccretionColor = Color3.fromRGB(255, 150, 20) },
		{ Id = "T28_RelativisticBeam", Name = "Faisceau Relativiste", VisualColor = Color3.fromRGB(40, 20, 8), AccretionColor = Color3.fromRGB(255, 165, 30) },
		{ Id = "T28_MiniQuasar", Name = "Quasar Miniature", VisualColor = Color3.fromRGB(35, 15, 4), AccretionColor = Color3.fromRGB(255, 135, 10) },
		{ Id = "T28_QuasarVortex", Name = "Vortex de Quasar", VisualColor = Color3.fromRGB(42, 22, 10), AccretionColor = Color3.fromRGB(255, 180, 40) },
	},
	[29] = {
		{ Id = "T29_GammaQuasar", Name = "Quasar Gamma", VisualColor = Color3.fromRGB(42, 22, 8), AccretionColor = Color3.fromRGB(255, 180, 40) },
		{ Id = "T29_RelativisticWell", Name = "Puits Relativiste", VisualColor = Color3.fromRGB(45, 24, 10), AccretionColor = Color3.fromRGB(255, 195, 50) },
		{ Id = "T29_HyperJet", Name = "Hyper-Jet Cosmique", VisualColor = Color3.fromRGB(40, 20, 6), AccretionColor = Color3.fromRGB(255, 165, 30) },
		{ Id = "T29_QuasarFlare", Name = "Éruption de Quasar", VisualColor = Color3.fromRGB(48, 26, 12), AccretionColor = Color3.fromRGB(255, 210, 60) },
	},
	[30] = {
		{ Id = "T30_QuasarOmega", Name = "Quasar Oméga", VisualColor = Color3.fromRGB(48, 26, 12), AccretionColor = Color3.fromRGB(255, 210, 60) },
		{ Id = "T30_GalacticCenter", Name = "Cœur Galactique", VisualColor = Color3.fromRGB(50, 28, 15), AccretionColor = Color3.fromRGB(255, 225, 75) },
		{ Id = "T30_SupermassiveWell", Name = "Puits Supermassif", VisualColor = Color3.fromRGB(45, 24, 10), AccretionColor = Color3.fromRGB(255, 195, 50) },
		{ Id = "T30_QuasarTitan", Name = "Titan des Quasars", VisualColor = Color3.fromRGB(52, 30, 18), AccretionColor = Color3.fromRGB(255, 240, 90) },
	},
	[31] = {
		{ Id = "T31_PrimeGenesis", Name = "Genèse Première", VisualColor = Color3.fromRGB(12, 35, 30), AccretionColor = Color3.fromRGB(40, 255, 215) },
		{ Id = "T31_CosmicDawn", Name = "L'Aube Cosmique", VisualColor = Color3.fromRGB(15, 38, 32), AccretionColor = Color3.fromRGB(60, 255, 230) },
		{ Id = "T31_ProtoSingularity", Name = "Proto-Singularité", VisualColor = Color3.fromRGB(10, 32, 28), AccretionColor = Color3.fromRGB(20, 245, 200) },
		{ Id = "T31_PrimalWell", Name = "Puits Originel", VisualColor = Color3.fromRGB(18, 40, 35), AccretionColor = Color3.fromRGB(80, 255, 240) },
	},
	[32] = {
		{ Id = "T32_BigBangSpark", Name = "Étincelle du Big Bang", VisualColor = Color3.fromRGB(15, 38, 32), AccretionColor = Color3.fromRGB(60, 255, 230) },
		{ Id = "T32_QuarkPlasma", Name = "Plasma de Quarks", VisualColor = Color3.fromRGB(18, 42, 35), AccretionColor = Color3.fromRGB(80, 255, 245) },
		{ Id = "T32_InfinitesimalCore", Name = "Noyau Infinitésimal", VisualColor = Color3.fromRGB(12, 35, 30), AccretionColor = Color3.fromRGB(40, 250, 220) },
		{ Id = "T32_CosmicIgnition", Name = "Allumage Cosmique", VisualColor = Color3.fromRGB(20, 45, 38), AccretionColor = Color3.fromRGB(100, 255, 255) },
	},
	[33] = {
		{ Id = "T33_CreationForge", Name = "Forge de la Création", VisualColor = Color3.fromRGB(20, 42, 36), AccretionColor = Color3.fromRGB(100, 255, 245) },
		{ Id = "T33_PrimordialSource", Name = "Source Primordiale", VisualColor = Color3.fromRGB(22, 45, 38), AccretionColor = Color3.fromRGB(120, 255, 255) },
		{ Id = "T33_MatrixGenesis", Name = "Genèse Matricielle", VisualColor = Color3.fromRGB(18, 40, 34), AccretionColor = Color3.fromRGB(80, 250, 235) },
		{ Id = "T33_AlphaSingularity", Name = "Singularité Alpha", VisualColor = Color3.fromRGB(25, 48, 40), AccretionColor = Color3.fromRGB(140, 255, 255) },
	},
	[34] = {
		{ Id = "T34_DeepVoid", Name = "Vide Profond", VisualColor = Color3.fromRGB(18, 10, 38), AccretionColor = Color3.fromRGB(90, 45, 170) },
		{ Id = "T34_AbyssalSink", Name = "Siphon Abyssal", VisualColor = Color3.fromRGB(20, 12, 42), AccretionColor = Color3.fromRGB(110, 55, 190) },
		{ Id = "T34_DarkTrenches", Name = "Fosse des Ténèbres", VisualColor = Color3.fromRGB(15, 8, 35), AccretionColor = Color3.fromRGB(75, 35, 150) },
		{ Id = "T34_SilentAbyss", Name = "Abîme Silencieux", VisualColor = Color3.fromRGB(22, 14, 45), AccretionColor = Color3.fromRGB(125, 65, 205) },
	},
	[35] = {
		{ Id = "T35_VoidCrucible", Name = "Vortex du Néant", VisualColor = Color3.fromRGB(22, 12, 45), AccretionColor = Color3.fromRGB(120, 60, 200) },
		{ Id = "T35_NullDimension", Name = "Dimension Nulle", VisualColor = Color3.fromRGB(25, 15, 48), AccretionColor = Color3.fromRGB(140, 75, 220) },
		{ Id = "T35_EntropySink", Name = "Siphon d'Entropie", VisualColor = Color3.fromRGB(18, 10, 40), AccretionColor = Color3.fromRGB(100, 50, 180) },
		{ Id = "T35_OblivionWell", Name = "Puits de l'Oubli", VisualColor = Color3.fromRGB(28, 18, 52), AccretionColor = Color3.fromRGB(160, 90, 235) },
	},
	[36] = {
		{ Id = "T36_VoidFurnace", Name = "Fournaise du Vide", VisualColor = Color3.fromRGB(28, 16, 52), AccretionColor = Color3.fromRGB(160, 85, 235) },
		{ Id = "T36_AnnihilationCore", Name = "Cœur d'Annihilation", VisualColor = Color3.fromRGB(30, 18, 55), AccretionColor = Color3.fromRGB(180, 100, 250) },
		{ Id = "T36_DarkInfinity", Name = "Infini Sombre", VisualColor = Color3.fromRGB(24, 14, 48), AccretionColor = Color3.fromRGB(140, 70, 215) },
		{ Id = "T36_AbyssalHeart", Name = "Cœur Abyssal", VisualColor = Color3.fromRGB(32, 20, 58), AccretionColor = Color3.fromRGB(195, 115, 255) },
	},
	[37] = {
		{ Id = "T37_EventBorder", Name = "Frontière de l'Événement", VisualColor = Color3.fromRGB(38, 18, 38), AccretionColor = Color3.fromRGB(255, 130, 255) },
		{ Id = "T37_GravityThreshold", Name = "Seuil Gravitationnel", VisualColor = Color3.fromRGB(42, 20, 42), AccretionColor = Color3.fromRGB(255, 150, 255) },
		{ Id = "T37_HorizonWell", Name = "Puits de l'Horizon", VisualColor = Color3.fromRGB(35, 15, 35), AccretionColor = Color3.fromRGB(255, 115, 255) },
		{ Id = "T37_CurvatureRift", Name = "Courbure Spatiale", VisualColor = Color3.fromRGB(45, 22, 45), AccretionColor = Color3.fromRGB(255, 165, 255) },
	},
	[38] = {
		{ Id = "T38_SchwarzschildBarrier", Name = "Barrière Relativiste", VisualColor = Color3.fromRGB(42, 22, 42), AccretionColor = Color3.fromRGB(255, 160, 255) },
		{ Id = "T38_PhotonSphere", Name = "Sphère de Photons", VisualColor = Color3.fromRGB(45, 25, 45), AccretionColor = Color3.fromRGB(255, 180, 255) },
		{ Id = "T38_NoReturnPoint", Name = "Point de Non-Retour", VisualColor = Color3.fromRGB(38, 20, 38), AccretionColor = Color3.fromRGB(255, 140, 255) },
		{ Id = "T38_HorizonWall", Name = "Mur Gravitationnel", VisualColor = Color3.fromRGB(48, 28, 48), AccretionColor = Color3.fromRGB(255, 195, 255) },
	},
	[39] = {
		{ Id = "T39_DimensionalRupture", Name = "Rupture Dimensionnelle", VisualColor = Color3.fromRGB(48, 28, 48), AccretionColor = Color3.fromRGB(255, 195, 255) },
		{ Id = "T39_SpaceCrush", Name = "Écrasement Spatial", VisualColor = Color3.fromRGB(50, 30, 50), AccretionColor = Color3.fromRGB(255, 210, 255) },
		{ Id = "T39_CollapseSingularity", Name = "Singularité d'Effondrement", VisualColor = Color3.fromRGB(44, 25, 44), AccretionColor = Color3.fromRGB(255, 175, 255) },
		{ Id = "T39_InfiniteCompression", Name = "Compression Infinie", VisualColor = Color3.fromRGB(52, 32, 52), AccretionColor = Color3.fromRGB(255, 225, 255) },
	},
	[40] = {
		{ Id = "T40_ParallelNexus", Name = "Nexus Parallèle", VisualColor = Color3.fromRGB(28, 12, 45), AccretionColor = Color3.fromRGB(180, 50, 255) },
		{ Id = "T40_MultiverseWeft", Name = "Filament Multiversel", VisualColor = Color3.fromRGB(30, 15, 48), AccretionColor = Color3.fromRGB(195, 70, 255) },
		{ Id = "T40_RealitiesWeb", Name = "Toile des Réalités", VisualColor = Color3.fromRGB(25, 10, 42), AccretionColor = Color3.fromRGB(165, 35, 255) },
		{ Id = "T40_TimelineWeave", Name = "Trame des Lignes", VisualColor = Color3.fromRGB(32, 18, 52), AccretionColor = Color3.fromRGB(210, 90, 255) },
	},
	[41] = {
		{ Id = "T41_AlternateRift", Name = "Faille Alternative", VisualColor = Color3.fromRGB(32, 16, 50), AccretionColor = Color3.fromRGB(205, 80, 255) },
		{ Id = "T41_QuantumBridge", Name = "Pont Quantique", VisualColor = Color3.fromRGB(35, 18, 54), AccretionColor = Color3.fromRGB(220, 100, 255) },
		{ Id = "T41_RealitiesCollision", Name = "Collision de Réalités", VisualColor = Color3.fromRGB(28, 14, 46), AccretionColor = Color3.fromRGB(190, 65, 255) },
		{ Id = "T41_MultiverseVortex", Name = "Vortex des Mondes", VisualColor = Color3.fromRGB(38, 20, 58), AccretionColor = Color3.fromRGB(235, 120, 255) },
	},
	[42] = {
		{ Id = "T42_OtherworldGate", Name = "Porte d'Outre-Monde", VisualColor = Color3.fromRGB(38, 20, 55), AccretionColor = Color3.fromRGB(235, 115, 255) },
		{ Id = "T42_ParallelSingularity", Name = "Singularité Parallèle", VisualColor = Color3.fromRGB(40, 22, 58), AccretionColor = Color3.fromRGB(245, 135, 255) },
		{ Id = "T42_MirrorUniverse", Name = "Univers Miroir", VisualColor = Color3.fromRGB(35, 18, 52), AccretionColor = Color3.fromRGB(220, 100, 255) },
		{ Id = "T42_AstralConvergence", Name = "Convergence Astrale", VisualColor = Color3.fromRGB(42, 25, 62), AccretionColor = Color3.fromRGB(255, 150, 255) },
	},
	[43] = {
		{ Id = "T43_OmniMatrix", Name = "Omni-Matrice", VisualColor = Color3.fromRGB(45, 38, 25), AccretionColor = Color3.fromRGB(255, 230, 170) },
		{ Id = "T43_CosmicCore", Name = "Cœur de la Matrice", VisualColor = Color3.fromRGB(48, 40, 28), AccretionColor = Color3.fromRGB(255, 240, 190) },
		{ Id = "T43_OmniNexus", Name = "Nexus de l'Omnivers", VisualColor = Color3.fromRGB(42, 35, 22), AccretionColor = Color3.fromRGB(255, 220, 150) },
		{ Id = "T43_UniversalLattice", Name = "Réseau Universel", VisualColor = Color3.fromRGB(50, 42, 30), AccretionColor = Color3.fromRGB(255, 245, 200) },
	},
	[44] = {
		{ Id = "T44_OmniscientEye", Name = "L'Œil Omniscient", VisualColor = Color3.fromRGB(48, 42, 32), AccretionColor = Color3.fromRGB(255, 245, 215) },
		{ Id = "T44_EternalSight", Name = "Regard Éternel", VisualColor = Color3.fromRGB(50, 45, 35), AccretionColor = Color3.fromRGB(255, 250, 230) },
		{ Id = "T44_ApexObservatory", Name = "Observatoire Suprême", VisualColor = Color3.fromRGB(45, 38, 28), AccretionColor = Color3.fromRGB(255, 238, 200) },
		{ Id = "T44_OmniWatcher", Name = "Le Veilleur Cosmique", VisualColor = Color3.fromRGB(52, 48, 38), AccretionColor = Color3.fromRGB(255, 255, 240) },
	},
	[45] = {
		{ Id = "T45_EternalSingularity", Name = "Singularité Éternelle", VisualColor = Color3.fromRGB(52, 52, 52), AccretionColor = Color3.fromRGB(255, 255, 255) },
		{ Id = "T45_OmniverseApex", Name = "Sommet de l'Omnivers", VisualColor = Color3.fromRGB(55, 55, 55), AccretionColor = Color3.fromRGB(255, 255, 255) },
		{ Id = "T45_OmegaSingularity", Name = "Singularité Oméga", VisualColor = Color3.fromRGB(48, 48, 48), AccretionColor = Color3.fromRGB(250, 250, 255) },
		{ Id = "T45_InfinityHeart", Name = "Cœur de l'Infini", VisualColor = Color3.fromRGB(58, 58, 58), AccretionColor = Color3.fromRGB(255, 255, 255) },
	},
}

-- Mapping déterministe des trous noirs de base (Tier 1 à 45)
local BaseBlackHoleByTier: { [number]: BlackHoleDef } = {}
for _, bh in pairs(BlackHoles) do
	if not bh.IsApex and bh.Tier and bh.Tier >= 1 and bh.Tier <= 45 then
		BaseBlackHoleByTier[bh.Tier] = bh
	end
end

-- Génération des 4 variantes supplémentaires par Tier (225 espèces au total)
local BlackHolesByTier: { [number]: { BlackHoleDef } } = {}
for tier = 1, 45 do
	local baseBh = BaseBlackHoleByTier[tier]
	if baseBh then
		local tierList: { BlackHoleDef } = { baseBh }
		local variants = TierVariants[tier]
		if variants then
			for _, var in ipairs(variants) do
				local varDef: BlackHoleDef = {
					Id = var.Id,
					Name = var.Name,
					Tier = tier,
					RarityName = baseBh.RarityName,
					RarityColor = baseBh.RarityColor,
					SpawnInterval = baseBh.SpawnInterval,
					ItemLuckMultiplier = baseBh.ItemLuckMultiplier,
					DropValueMultiplier = baseBh.DropValueMultiplier,
					OrbsPerDrop = baseBh.OrbsPerDrop,
					ScrapValue = baseBh.ScrapValue,
					VisualColor = var.VisualColor,
					AccretionColor = var.AccretionColor,
					Scale = baseBh.Scale,
					OriginBoxId = baseBh.OriginBoxId,
					IsApex = false,
				}
				BlackHoles[var.Id] = varDef
				table.insert(tierList, varDef)
			end
		end
		BlackHolesByTier[tier] = tierList
	end
end

local BlackHolesModule = {
	PITY_RARE_THRESHOLD = 35,
	PITY_MYTHIC_THRESHOLD = 400,
	MAX_TIER = 45,
}

local ArchetypeByDimension: { [number]: VisualArchetype } = {
	[1] = "ScrapVortex",
	[2] = "CyberGrid",
	[3] = "SolarCorona",
	[4] = "ToxicSwarm",
	[5] = "CryoCrystal",
	[6] = "EclipseHalo",
	[7] = "BloodHypernova",
	[8] = "NeutronPulsar",
	[9] = "ChronoClockwork",
	[10] = "QuasarJet",
	[11] = "PrimordialGenesis",
	[12] = "AbyssVoid",
	[13] = "HorizonInfinite",
	[14] = "MultiverseWeb",
	[15] = "OmniverseHeart",
}

function BlackHolesModule.GetVisualArchetype(bhIdOrTier: string | number): VisualArchetype
	local tier = 1
	if typeof(bhIdOrTier) == "number" then
		tier = bhIdOrTier
	elseif typeof(bhIdOrTier) == "string" then
		local bh = BlackHolesModule.GetBlackHoleById(bhIdOrTier)
		if bh then
			tier = bh.Tier
		else
			local num = tonumber(string.match(bhIdOrTier, "T(%d+)"))
			if num then tier = num end
		end
	end
	local dimIdx = math.clamp(math.floor((tier - 1) / 3) + 1, 1, 15)
	return ArchetypeByDimension[dimIdx] or "ScrapVortex"
end

function BlackHolesModule.GetBlackHoles(): { [string]: BlackHoleDef }
	return BlackHoles
end

function BlackHolesModule.GetBlackHoleById(id: string): BlackHoleDef?
	if not id then return nil end
	local resolved = IdAliases[id] or id
	return BlackHoles[resolved]
end

function BlackHolesModule.GetBlackHoleByTier(tier: number): BlackHoleDef?
	local list = BlackHolesByTier[tier]
	if list and #list > 0 then
		return list[1]
	end
	return BlackHoles["T1_Fissure"]
end

function BlackHolesModule.GetBlackHolesByTier(tier: number): { BlackHoleDef }
	return BlackHolesByTier[tier] or {}
end

function BlackHolesModule.GetRandomBlackHoleByTier(tier: number): BlackHoleDef?
	local list = BlackHolesByTier[tier]
	if list and #list > 0 then
		return list[math.random(1, #list)]
	end
	return BlackHolesModule.GetBlackHoleByTier(tier)
end

function BlackHolesModule.GetRollBoxes(): { [string]: RollBoxDef }
	return RollBoxes
end

function BlackHolesModule.GetBoxes(): { [string]: RollBoxDef }
	return RollBoxes
end

function BlackHolesModule.GetOrderedBoxKeys(): { string }
	return OrderedBoxKeys
end

function BlackHolesModule.GetRollBox(boxId: string): RollBoxDef?
	if not boxId then return nil end
	return RollBoxes[boxId]
end

function BlackHolesModule.GetMutations()
	return MutationsModule.GetMutations()
end

function BlackHolesModule.RollMutation(luckMultiplier: number?): any
	local luckMult = math.max(1.0, luckMultiplier or 1.0)
	local rand = math.random() * 100.0
	local cum = 0.0
	for _, mut in ipairs(MutationsModule.GetOrderedTiers()) do
		if mut.Id ~= "Normal" then
			cum += mut.ProbabilityPercent * luckMult
			if rand <= cum then
				return mut
			end
		end
	end
	return MutationsModule.GetMutationById("Normal")
end

-- Calcul des Tranches de Stats et Rangs d'Anomalie (Section 3 du PDF)
function BlackHolesModule.GetAnomalyRanks(): { AnomalyRankDef }
	return AnomalyRanks
end

function BlackHolesModule.RollAnomalyPurityAndRank(minPurityFloor: number?): { Purity: number, Rank: string, RankName: string, HaloDore: boolean }
	local floorVal = minPurityFloor or 0
	local purity: number
	local chosenRank = AnomalyRanks[1]

	if floorVal > 0 then
		local clampedFloor = math.clamp(floorVal, 70.0, 124.9)
		purity = clampedFloor + (math.random() * (125.0 - clampedFloor))
		purity = math.floor(purity * 10) / 10
		for _, r in ipairs(AnomalyRanks) do
			if purity >= r.MinPurity and purity <= (r.MaxPurity + 0.1) then
				chosenRank = r
				break
			end
		end
		if purity >= 115.0 then
			chosenRank = AnomalyRanks[#AnomalyRanks]
		end
	else
		local rand = math.random() * 100.0
		local cum = 0.0
		for _, r in ipairs(AnomalyRanks) do
			cum += r.WeightPercent
			if rand <= cum then
				chosenRank = r
				break
			end
		end
		local delta = chosenRank.MaxPurity - chosenRank.MinPurity
		purity = chosenRank.MinPurity + (math.random() * delta)
		purity = math.floor(purity * 10) / 10
	end

	return {
		Purity = purity,
		Rank = chosenRank.Rank,
		RankName = chosenRank.Name,
		HaloDore = chosenRank.HasGoldenHalo,
	}
end

function BlackHolesModule.BaseOrbValue(tier: number): number
	local t = math.clamp(tier, 1, 45)
	local k = math.floor((t - 1) / 3) + 1
	local s = ((t - 1) % 3) + 1
	local mult = if s == 1 then 1.00 elseif s == 2 then 1.35 else 1.80
	-- Courbe de croissance amortie en Mid/Late Game pour compenser la multiplication des Baies (1->6), Rebirths (1.65^R) et Upgrades (x25)
	-- et garantir une progression de plus en plus exigeante (Tryhard Late-Game sur plusieurs heures) au lieu d'une explosion instantanée
	local dimGrowth = 1.0
	for d = 2, k do
		if d <= 3 then
			dimGrowth *= 6.60
		elseif d <= 6 then
			dimGrowth *= 3.05
		elseif d <= 9 then
			dimGrowth *= 3.45
		elseif d <= 12 then
			dimGrowth *= 3.65
		else
			dimGrowth *= 3.75
		end
	end
	local tgtGPM = (45.0 * dimGrowth) * mult
	local cad = BlackHolesModule.BaseCadence(t)
	local orbs = BlackHolesModule.OrbsPerShot(t)
	local dpm = (60.0 / cad) * orbs
	return math.max(1, math.round(tgtGPM / dpm))
end

function BlackHolesModule.BaseCadence(tier: number): number
	local t = math.clamp(tier, 1, 45)
	return math.max(0.40, math.floor(3.00 * (0.95 ^ (t - 1)) * 100) / 100)
end

function BlackHolesModule.OrbsPerShot(tier: number): number
	local t = math.clamp(tier, 1, 45)
	return 1 + math.floor((t - 1) / 6)
end

export type QuantumTraitDef = {
	Id: string,
	Name: string,
	Badge: string,
	Description: string,
	Weight: number,
	Color: Color3,
}

export type SpeciesRoleDef = {
	Id: string,
	Name: string,
	Badge: string,
	CadenceMod: number, -- < 1 = plus rapide, > 1 = plus lent
	MassMod: number,
	LuckMod: number,
	InnateCrit: number,
	FeverChargeMod: number,
	Color: Color3,
}

local QuantumTraits: { [string]: QuantumTraitDef } = {
	["Overcharger"] = {
		Id = "Overcharger",
		Name = "Surchargeur",
		Badge = "⚡ Surchargeur",
		Description = "+25% charge de jauge Fever par débris broyé",
		Weight = 25,
		Color = Color3.fromRGB(255, 190, 0),
	},
	["DoublePull"] = {
		Id = "DoublePull",
		Name = "Double Attraction",
		Badge = "☄️ Double Tir",
		Description = "20% de chance d'aspirer +1 orbe bonus par cycle",
		Weight = 20,
		Color = Color3.fromRGB(0, 225, 255),
	},
	["CritCore"] = {
		Id = "CritCore",
		Name = "Noyau Critique",
		Badge = "💥 Critique",
		Description = "+12% de chance de broyage critique (x1.5 Cash)",
		Weight = 20,
		Color = Color3.fromRGB(255, 70, 100),
	},
	["ShardExtractor"] = {
		Id = "ShardExtractor",
		Name = "Extracteur d'Éclats",
		Badge = "💎 Extracteur",
		Description = "Double les chances d'Orbes Corrompues (x5 Cash & +2 Éclats)",
		Weight = 18,
		Color = Color3.fromRGB(180, 90, 255),
	},
	["BayResonance"] = {
		Id = "BayResonance",
		Name = "Résonance de Baie",
		Badge = "🔗 Résonance",
		Description = "+5% GPM par Baie active équipée sur la station",
		Weight = 17,
		Color = Color3.fromRGB(0, 255, 150),
	},
}

local OrderedTraitKeys = { "Overcharger", "DoublePull", "CritCore", "ShardExtractor", "BayResonance" }

function BlackHolesModule.GetQuantumTrait(traitId: string?): QuantumTraitDef?
	if not traitId then return nil end
	return QuantumTraits[traitId]
end

function BlackHolesModule.GetSpeciesRole(bhDef: BlackHoleDef?): SpeciesRoleDef
	if not bhDef then
		return { Id = "Burst", Name = "Rafale", Badge = "⚡ Rafale", CadenceMod = 0.87, MassMod = 0.87, LuckMod = 1.0, InnateCrit = 0.0, FeverChargeMod = 1.25, Color = Color3.fromRGB(0, 220, 255) }
	end
	if bhDef.IsApex then
		return {
			Id = "Sovereign",
			Name = "Souverain",
			Badge = "👑 Souverain",
			CadenceMod = 0.90,
			MassMod = 1.15,
			LuckMod = 1.25,
			InnateCrit = 0.15,
			FeverChargeMod = 1.20,
			Color = Color3.fromRGB(255, 215, 0),
		}
	end
	local s = (((bhDef.Tier or 1) - 1) % 3) + 1
	if s == 1 then
		return {
			Id = "Burst",
			Name = "Rafale",
			Badge = "⚡ Rafale",
			CadenceMod = 0.87, -- +15% vitesse
			MassMod = 0.87,    -- Iso-GPM (1.15 * 0.87 = 1.00)
			LuckMod = 1.0,
			InnateCrit = 0.0,
			FeverChargeMod = 1.25,
			Color = Color3.fromRGB(0, 220, 255),
		}
	elseif s == 2 then
		return {
			Id = "Distortion",
			Name = "Distorsion",
			Badge = "🍀 Distorsion",
			CadenceMod = 1.00,
			MassMod = 0.92,
			LuckMod = 1.25, -- Chance de débris augmentée (+12% espérance)
			InnateCrit = 0.03,
			FeverChargeMod = 1.0,
			Color = Color3.fromRGB(140, 255, 110),
		}
	else
		return {
			Id = "Colossus",
			Name = "Colosse",
			Badge = "🪐 Colosse",
			CadenceMod = 1.12, -- -11% vitesse mais orbes massives
			MassMod = 1.18,
			LuckMod = 1.05,
			InnateCrit = 0.10, -- +10% crit inné
			FeverChargeMod = 1.0,
			Color = Color3.fromRGB(255, 110, 60),
		}
	end
end

function BlackHolesModule.RollInstanceStats(isForged: boolean?, bestInputStats: any?, customRng: any?): { MassBonus: number, SpeedBonus: number, LuckBonus: number, TraitId: string }
	local function nextFloat(minV: number, maxV: number): number
		local r = customRng and customRng:NextNumber() or math.random()
		return math.floor((minV + r * (maxV - minV)) * 100) / 100
	end

	local minB = isForged and 1.00 or 0.92
	local maxB = isForged and 1.15 or 1.10

	local massB = nextFloat(minB, maxB)
	local speedB = nextFloat(minB, maxB)
	local luckB = nextFloat(minB, maxB)

	if isForged and bestInputStats then
		massB = math.min(1.18, math.max(massB, (bestInputStats.MassBonus or 1.0) + 0.02))
		speedB = math.min(1.18, math.max(speedB, (bestInputStats.SpeedBonus or 1.0) + 0.02))
		luckB = math.min(1.18, math.max(luckB, (bestInputStats.LuckBonus or 1.0) + 0.02))
	end

	local totalW = 0
	for _, k in ipairs(OrderedTraitKeys) do totalW += QuantumTraits[k].Weight end
	local roll = (customRng and customRng:NextNumber() or math.random()) * totalW
	local cum = 0
	local chosenTrait = "Overcharger"
	for _, k in ipairs(OrderedTraitKeys) do
		cum += QuantumTraits[k].Weight
		if roll <= cum then
			chosenTrait = k
			break
		end
	end

	return {
		MassBonus = massB,
		SpeedBonus = speedB,
		LuckBonus = luckB,
		TraitId = chosenTrait,
	}
end

function BlackHolesModule.CalculateBlackHoleGPM(itemData: any, playerState: any?): (number, number)
	if not itemData then return 0, 0 end
	local bhId = itemData.Id
	local bhDef = BlackHolesModule.GetBlackHoleById(bhId)
	if not bhDef then return 0, 0 end

	local tier = bhDef.Tier or 1
	local isApex = bhDef.IsApex == true
	local role = BlackHolesModule.GetSpeciesRole(bhDef)
	local stats = itemData.Stats or {}
	local massStat = stats.MassBonus or 1.0
	local speedStat = stats.SpeedBonus or 1.0
	local luckStat = stats.LuckBonus or 1.0
	local traitId = stats.TraitId or ""

	local baseOrbVal = (isApex and (bhDef.DropValueMultiplier or 1) or BlackHolesModule.BaseOrbValue(tier)) * role.MassMod * massStat
	local baseCadence = (bhDef.SpawnInterval or (isApex and 1.0 or BlackHolesModule.BaseCadence(tier))) * role.CadenceMod
	local orbsCount = bhDef.OrbsPerDrop or (isApex and 3 or BlackHolesModule.OrbsPerShot(tier))
	if traitId == "DoublePull" then
		orbsCount += 0.20 -- +20% espérance d'orbe bonus
	end

	local mutId = itemData.Mutation or "Normal"
	local mutDef = MutationsModule.GetMutationById(mutId)
	local mutSpeedDiv = ((mutDef and mutDef.SpeedDivisor) or 1.0) * speedStat
	local mutCashMult = (mutDef and mutDef.ValueMultiplier) or 1.0
	local purity = itemData.Purity or 100.0

	-- 1. Base / Intrinsic GPM
	local tBaseMut = math.max(0.05, baseCadence / mutSpeedDiv)
	local baseGPM = math.floor((60 / tBaseMut) * orbsCount * baseOrbVal * (purity / 100) * mutCashMult)

	-- 2. Effective GPM (if playerState provided)
	if not playerState then
		return baseGPM, baseGPM
	end

	local pullFreqLvl = 0
	local luckLvl = 0
	if playerState.Upgrades then
		pullFreqLvl = playerState.Upgrades.PullFrequency or playerState.Upgrades.SpawnSpeed or 0
		luckLvl = playerState.Upgrades.AnomalyLuck or playerState.Upgrades.SpatialDistortion or playerState.Upgrades.Luck or 0
	end
	local pullFreqMilestone = 1.12 ^ math.floor(pullFreqLvl / 9)
	local pullFreqBonus = pullFreqLvl * 0.07
	local codexSpeedBonus = 0.0
	if playerState.ClaimedMilestones and (playerState.ClaimedMilestones["110"] or playerState.ClaimedMilestones[110]) then
		codexSpeedBonus = 0.15
	end

	local tCycle = math.max(0.05, baseCadence / (mutSpeedDiv * (((1 + pullFreqBonus) * pullFreqMilestone) + codexSpeedBonus)))
	if playerState.ActiveBuffs and playerState.ActiveBuffs.SpeedBoostEndTime and (playerState.ActiveBuffs.SpeedBoostEndTime > os.time()) then
		tCycle = math.max(0.05, tCycle * 0.5)
	end
	if playerState.ActiveBuffs and playerState.ActiveBuffs.OverclockEndTime and (playerState.ActiveBuffs.OverclockEndTime > os.time()) then
		tCycle = math.max(0.05, tCycle / 1.25)
	end

	local eventLuckMult = 1.0
	local eventValueMult = 1.0
	if playerState.ActiveBuffs and playerState.ActiveBuffs.CosmicEventEndTime and (playerState.ActiveBuffs.CosmicEventEndTime > os.time()) then
		local evId = playerState.ActiveBuffs.CosmicEventId
		if evId == "LowGravity" then
			tCycle = math.max(0.05, tCycle / 1.20)
		elseif evId == "SolarFlare" then
			eventLuckMult = 1.25
			eventValueMult = 1.20
		end
	end

	-- Espérance Mathématique du tirage de débris selon la Luck (Rôle + SubStat + Upgrades + Potion)
	local luckMilestone = 1.12 ^ math.floor(luckLvl / 9)
	local luckBonus = (1.0 + (luckLvl * 0.06)) * luckMilestone
	local milestoneLuckMult = (playerState.ClaimedMilestones and (playerState.ClaimedMilestones["65"] or playerState.ClaimedMilestones[65])) and 1.15 or 1.0
	local potionLuckMult = (playerState.ActiveBuffs and (playerState.ActiveBuffs.LuckBoostEndTime and playerState.ActiveBuffs.LuckBoostEndTime > os.time())) and 2.0 or 1.0
	local speciesLuckMult = (bhDef.ItemLuckMultiplier and math.min(2.0, 1.0 + (bhDef.ItemLuckMultiplier - 1.0) * 0.15) or 1.0) * role.LuckMod * luckStat
	local friendCount = (playerState.ActiveBuffs and tonumber(playerState.ActiveBuffs.FriendCount)) or 0
	local friendLuckMult = CoPlayConfig.GetLuckMultiplier(friendCount)
	local universeLuckMult = AscensionConfig.GetUniverseMutationLuckMultiplier(playerState.Universe)
	local totalDropLuck = luckBonus * milestoneLuckMult * potionLuckMult * eventLuckMult * speciesLuckMult * friendLuckMult * universeLuckMult
	local expectedDebrisMult = RarityTiersModule.GetExpectedMultiplier(totalDropLuck)

	-- Espérance de critique (Mutation + Rôle inné + Trait Critique)
	local critChance = ((mutDef and mutDef.CritChance) or 0.0) + role.InnateCrit + (traitId == "CritCore" and 0.12 or 0.0)
	local expectedCritMult = 1.0 + (math.min(0.8, critChance) * 0.5)

	-- Trait Résonance de Baie (+5% par baie active)
	local bayResonanceMult = 1.0
	if traitId == "BayResonance" then
		local activeBays = playerState.MaxEquippedSlots or 1
		bayResonanceMult = 1.0 + (0.05 * activeBays)
	end

	local effectiveGPM = math.floor((60 / tCycle) * orbsCount * baseOrbVal * (purity / 100) * mutCashMult * expectedDebrisMult * expectedCritMult * eventValueMult * bayResonanceMult)
	return baseGPM, effectiveGPM
end

function BlackHolesModule.GetTierVisualTheme(tier: number, isApex: boolean?)
	if isApex then
		return {
			BadgeText = "👑 APEX 👑",
			BadgeColor = Color3.fromRGB(255, 40, 110),
			BadgeTextColor = Color3.fromRGB(255, 255, 255),
			StrokeThickness = 4,
			MultiplierColor = Color3.fromRGB(255, 215, 0),
			PowerTitle = "ANOMALIE APEX ULTIME",
			GlowColor = Color3.fromRGB(255, 0, 100),
		}
	end

	local t = math.clamp(tier, 1, 45)
	if t <= 3 then
		return {
			BadgeText = "TIER " .. t,
			BadgeColor = Color3.fromRGB(110, 110, 130),
			BadgeTextColor = Color3.fromRGB(255, 255, 255),
			StrokeThickness = 2,
			MultiplierColor = Color3.fromRGB(0, 255, 170),
			PowerTitle = "FERRAILLE",
			GlowColor = Color3.fromRGB(150, 150, 170),
		}
	elseif t <= 6 then
		return {
			BadgeText = "TIER " .. t,
			BadgeColor = Color3.fromRGB(0, 200, 255),
			BadgeTextColor = Color3.fromRGB(255, 255, 255),
			StrokeThickness = 3,
			MultiplierColor = Color3.fromRGB(0, 255, 220),
			PowerTitle = "CYBER-TECH",
			GlowColor = Color3.fromRGB(0, 200, 255),
		}
	elseif t <= 9 then
		return {
			BadgeText = "TIER " .. t,
			BadgeColor = Color3.fromRGB(255, 170, 0),
			BadgeTextColor = Color3.fromRGB(255, 255, 255),
			StrokeThickness = 3,
			MultiplierColor = Color3.fromRGB(255, 215, 0),
			PowerTitle = "SOLAIRE FLAMBOYANT",
			GlowColor = Color3.fromRGB(255, 180, 0),
		}
	elseif t <= 15 then
		return {
			BadgeText = "TIER " .. t,
			BadgeColor = Color3.fromRGB(0, 255, 140),
			BadgeTextColor = Color3.fromRGB(255, 255, 255),
			StrokeThickness = 3,
			MultiplierColor = Color3.fromRGB(255, 230, 50),
			PowerTitle = "PLASMIQUE SUPÉRIEUR",
			GlowColor = Color3.fromRGB(0, 255, 150),
		}
	elseif t <= 24 then
		return {
			BadgeText = "TIER " .. t,
			BadgeColor = Color3.fromRGB(255, 50, 80),
			BadgeTextColor = Color3.fromRGB(255, 255, 255),
			StrokeThickness = 4,
			MultiplierColor = Color3.fromRGB(255, 100, 200),
			PowerTitle = "HYPER-DENSITÉ STELLAIRE",
			GlowColor = Color3.fromRGB(255, 60, 100),
		}
	elseif t <= 36 then
		return {
			BadgeText = "TIER " .. t,
			BadgeColor = Color3.fromRGB(180, 0, 255),
			BadgeTextColor = Color3.fromRGB(255, 255, 255),
			StrokeThickness = 4,
			MultiplierColor = Color3.fromRGB(255, 215, 0),
			PowerTitle = "ASTRAL COSMO-QUANTIQUE",
			GlowColor = Color3.fromRGB(200, 0, 255),
		}
	else
		return {
			BadgeText = "TIER " .. t,
			BadgeColor = Color3.fromRGB(255, 215, 0),
			BadgeTextColor = Color3.fromRGB(255, 255, 255),
			StrokeThickness = 4,
			MultiplierColor = Color3.fromRGB(255, 255, 255),
			PowerTitle = "DIVINITÉ DE L'OMNIVERS",
			GlowColor = Color3.fromRGB(255, 230, 100),
		}
	end
end

local function formatOddsNumber(odds: number): string
	if odds >= 1e9 then
		return string.format("%.2fB", odds / 1e9)
	elseif odds >= 1e6 then
		return string.format("%.2fM", odds / 1e6)
	elseif odds >= 1000 then
		local s = tostring(math.floor(odds))
		local k
		repeat
			s, k = string.gsub(s, "^(-?%d+)(%d%d%d)", "%1,%2")
		until k == 0
		return s
	else
		return tostring(math.max(1, math.floor(odds)))
	end
end

function BlackHolesModule.GetExactDropOdds(bhId: string, mutationId: string?, sourceBoxId: string?): (number, string)
	local bh = BlackHolesModule.GetBlackHoleById(bhId)
	if not bh then
		return 2, "1 SUR 2"
	end

	local function resolveSlotProb(boxIdToCheck: string?): number?
		if not boxIdToCheck or boxIdToCheck == "" then return nil end
		local box = BlackHolesModule.GetRollBox(boxIdToCheck)
		if box and box.Probabilities then
			local totalWeight = 0
			local matchedWeight = 0
			for _, p in ipairs(box.Probabilities) do
				totalWeight += p.Weight
				if (p.ApexId and p.ApexId == bh.Id) or (p.TierId and p.TierId == bh.Tier) then
					matchedWeight = p.Weight
				end
			end
			if totalWeight > 0 and matchedWeight > 0 then
				return matchedWeight / totalWeight
			end
		end
		return nil
	end

	local slotProb = resolveSlotProb(sourceBoxId) or resolveSlotProb(bh.OriginBoxId) or 1.0

	local mutFactor = 1.0
	if mutationId and mutationId ~= "" and mutationId ~= "Normal" then
		local mut = MutationsModule.GetMutationById(mutationId)
		if mut and mut.ProbabilityPercent and mut.ProbabilityPercent > 0 then
			mutFactor = mut.ProbabilityPercent / 100.0
		end
	end

	local variantCount = 1
	if not bh.IsApex and bh.Tier and BlackHolesByTier[bh.Tier] then
		variantCount = math.max(1, #BlackHolesByTier[bh.Tier])
	end

	local combinedProb = math.max(1e-12, (slotProb / variantCount) * mutFactor)
	local minOdds = (combinedProb < 0.99) and 2 or 1
	local odds = math.max(minOdds, math.round(1.0 / combinedProb))
	return odds, "1 SUR " .. formatOddsNumber(odds)
end

function BlackHolesModule.GetSolarMassAndPrefix(bhId: string, purity: number?, anomalyRank: string?): (number, string, string)
	local bh = BlackHolesModule.GetBlackHoleById(bhId)
	local tier = (bh and bh.Tier) or 1
	local isApex = (bh and bh.IsApex == true) or false

	local p = math.clamp(purity or 100.0, 70.0, 125.0)
	local rank = anomalyRank
	if not rank or rank == "" then
		if p >= 115.0 then
			rank = "Z"
		elseif p >= 105.0 then
			rank = "S"
		elseif p >= 95.0 then
			rank = "A"
		elseif p >= 85.0 then
			rank = "B"
		else
			rank = "C"
		end
	end

	local tierNorm = math.clamp((tier - 1) / 44.0, 0.0, 1.0)
	if isApex then
		tierNorm = math.min(1.0, tierNorm + 0.15)
	end

	local minP, maxP = 85.0, 94.9
	if rank == "C" then
		minP, maxP = 70.0, 84.9
	elseif rank == "A" then
		minP, maxP = 95.0, 104.9
	elseif rank == "S" then
		minP, maxP = 105.0, 114.9
	elseif rank == "Z" then
		minP, maxP = 115.0, 125.0
	end

	local purityNorm = math.clamp((p - minP) / math.max(0.1, maxP - minP), 0.0, 1.0)
	local blend = math.clamp(0.65 * purityNorm + 0.35 * tierNorm + (isApex and 0.15 or 0.0), 0.0, 1.0)

	if rank == "C" then
		local mass = math.floor((0.8 + blend * (4.9 - 0.8)) * 10 + 0.5) / 10
		return mass, "Instable", ""
	elseif rank == "B" then
		local mass = math.floor((5.0 + blend * (24.9 - 5.0)) * 10 + 0.5) / 10
		return mass, "Stable", ""
	elseif rank == "A" then
		local mass = math.floor(25 + blend * (120 - 25) + 0.5)
		return mass, "Massif", ""
	elseif rank == "S" then
		local mass = math.floor(120 + blend * (499 - 120) + 0.5)
		return mass, "Supermassif", "⚡ Impulsion Gravitationnelle"
	else -- "Z"
		local mass = math.floor(500 + blend * (9999 - 500) + 0.5)
		return mass, "GARGANTUESQUE", "🌟 Supernova Critique"
	end
end

function BlackHolesModule.GetScrapValue(id: string, mutationId: string?): number
	local bh = BlackHolesModule.GetBlackHoleById(id)
	if not bh then return 30 end
	local baseScrap = bh.ScrapValue
	local mut = mutationId and MutationsModule.GetMutationById(mutationId)
	local mutMult = mut and mut.ValueMultiplier or 1.0
	return math.floor(baseScrap * math.sqrt(mutMult))
end

return table.freeze(BlackHolesModule)
