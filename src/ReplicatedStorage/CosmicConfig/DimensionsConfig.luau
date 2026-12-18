--!strict
export type DimensionDef = {
	Id: number,
	Name: string,
	Cost: number,
	ValueMultiplier: number,
	RequiredCodexPercentage: number, -- 75%
	VisualColor: Color3,
	AccretionColor: Color3,
	Scale: number,
	BoxId: string,
}

local DimensionsConfig: { [number]: DimensionDef } = {
	{
		Id = 1,
		Name = "Faille de Ferraille",
		Cost = 0,
		ValueMultiplier = 1.00,
		RequiredCodexPercentage = 0,
		VisualColor = Color3.fromRGB(0, 0, 0),
		AccretionColor = Color3.fromRGB(180, 0, 255),
		Scale = 1.0,
		BoxId = "C1_Scrap",
	},
	{
		Id = 2,
		Name = "Vortex Cyber",
		Cost = 2500,
		ValueMultiplier = 1.60,
		RequiredCodexPercentage = 75,
		VisualColor = Color3.fromRGB(10, 10, 30),
		AccretionColor = Color3.fromRGB(0, 255, 200),
		Scale = 1.12,
		BoxId = "C2_Cyber",
	},
	{
		Id = 3,
		Name = "Singularité Solaire",
		Cost = 25000,
		ValueMultiplier = 2.65,
		RequiredCodexPercentage = 75,
		VisualColor = Color3.fromRGB(40, 20, 0),
		AccretionColor = Color3.fromRGB(255, 170, 0),
		Scale = 1.22,
		BoxId = "C3_Solar",
	},
	{
		Id = 4,
		Name = "Nébuleuse Toxique",
		Cost = 850000,
		ValueMultiplier = 4.45,
		RequiredCodexPercentage = 75,
		VisualColor = Color3.fromRGB(15, 35, 10),
		AccretionColor = Color3.fromRGB(50, 255, 50),
		Scale = 1.32,
		BoxId = "C4_Toxic",
	},
	{
		Id = 5,
		Name = "Abîme Cryo-Quantique",
		Cost = 22000000,
		ValueMultiplier = 7.60,
		RequiredCodexPercentage = 75,
		VisualColor = Color3.fromRGB(10, 25, 45),
		AccretionColor = Color3.fromRGB(0, 220, 255),
		Scale = 1.42,
		BoxId = "C5_Cryo",
	},
	{
		Id = 6,
		Name = "Horizon Éclipse",
		Cost = 420000000,
		ValueMultiplier = 13.10,
		RequiredCodexPercentage = 75,
		VisualColor = Color3.fromRGB(35, 5, 10),
		AccretionColor = Color3.fromRGB(180, 40, 255),
		Scale = 1.52,
		BoxId = "C6_Eclipse",
	},
	{
		Id = 7,
		Name = "Creuset Sanglant",
		Cost = 7500000000,
		ValueMultiplier = 22.80,
		RequiredCodexPercentage = 75,
		VisualColor = Color3.fromRGB(25, 10, 40),
		AccretionColor = Color3.fromRGB(255, 20, 60),
		Scale = 1.62,
		BoxId = "C7_Blood",
	},
	{
		Id = 8,
		Name = "Sphère Neutronique",
		Cost = 90000000000,
		ValueMultiplier = 40.00,
		RequiredCodexPercentage = 75,
		VisualColor = Color3.fromRGB(45, 45, 55),
		AccretionColor = Color3.fromRGB(230, 230, 255),
		Scale = 1.72,
		BoxId = "C8_Neutron",
	},
	{
		Id = 9,
		Name = "Continuum Chrono",
		Cost = 1400000000000,
		ValueMultiplier = 70.50,
		RequiredCodexPercentage = 75,
		VisualColor = Color3.fromRGB(45, 40, 0),
		AccretionColor = Color3.fromRGB(255, 215, 0),
		Scale = 1.82,
		BoxId = "C9_Chrono",
	},
	{
		Id = 10,
		Name = "Brasier du Quasar",
		Cost = 20000000000000,
		ValueMultiplier = 125.00,
		RequiredCodexPercentage = 75,
		VisualColor = Color3.fromRGB(0, 45, 45),
		AccretionColor = Color3.fromRGB(0, 255, 240),
		Scale = 1.92,
		BoxId = "C10_Quasar",
	},
	{
		Id = 11,
		Name = "Genèse Primordiale",
		Cost = 180000000000000,
		ValueMultiplier = 222.00,
		RequiredCodexPercentage = 75,
		VisualColor = Color3.fromRGB(50, 15, 20),
		AccretionColor = Color3.fromRGB(255, 120, 80),
		Scale = 2.02,
		BoxId = "C11_Primordial",
	},
	{
		Id = 12,
		Name = "Abîme du Vide",
		Cost = 2500000000000000,
		ValueMultiplier = 396.00,
		RequiredCodexPercentage = 75,
		VisualColor = Color3.fromRGB(20, 5, 35),
		AccretionColor = Color3.fromRGB(150, 60, 255),
		Scale = 2.12,
		BoxId = "C12_Abyss",
	},
	{
		Id = 13,
		Name = "Horizon Infini",
		Cost = 22000000000000000,
		ValueMultiplier = 710.00,
		RequiredCodexPercentage = 75,
		VisualColor = Color3.fromRGB(45, 20, 35),
		AccretionColor = Color3.fromRGB(255, 170, 220),
		Scale = 2.22,
		BoxId = "C13_Horizon",
	},
	{
		Id = 14,
		Name = "Toile Multiverselle",
		Cost = 280000000000000000,
		ValueMultiplier = 1275.00,
		RequiredCodexPercentage = 75,
		VisualColor = Color3.fromRGB(0, 45, 30),
		AccretionColor = Color3.fromRGB(0, 255, 200),
		Scale = 2.32,
		BoxId = "C14_Multiverse",
	},
	{
		Id = 15,
		Name = "Cœur de l'Omnivers",
		Cost = 3800000000000000000,
		ValueMultiplier = 2300.00,
		RequiredCodexPercentage = 75,
		VisualColor = Color3.fromRGB(5, 5, 5),
		AccretionColor = Color3.fromRGB(255, 255, 255),
		Scale = 2.45,
		BoxId = "C15_Omniverse",
	},
}

local DimensionsModule = {
	RESISTANT_GRAVITY_DIVISOR = 4,
}

function DimensionsModule.GetDimensions(): { [number]: DimensionDef }
	return DimensionsConfig
end

function DimensionsModule.GetMaxDimension(): number
	return #DimensionsConfig
end

function DimensionsModule.GetDimensionById(id: number): DimensionDef?
	return DimensionsConfig[id]
end

-- Mécanique de « Masse Critique » (Soft-Cap) :
-- Chaque Dimension applique une Gravité Résistante qui divise par 4 l'efficacité
-- des Trous Noirs des dimensions précédentes (0.25^(D_actuelle - D_origine)).
function DimensionsModule.GetResistantGravityMultiplier(currentDim: number, bhOriginDim: number): number
	local diff = math.max(0, currentDim - bhOriginDim)
	if diff == 0 then return 1.0 end
	return 0.25 ^ diff
end

return table.freeze(DimensionsModule)
