--!strict
-- CosmicEventsConfig.luau : Configuration des 3 Événements Cosmiques Globaux classiques et équilibrés

export type CosmicEventDef = {
	Id: string,
	Title: string,
	Subtitle: string,
	BannerText: string,
	PillText: string,
	Duration: number,
	ThemeColor: Color3,
	Gravity: number,
	SpeedMultiplier: number,
	LuckMultiplier: number,
	ValueMultiplier: number,
	PickupInterval: number,
	MaxPickups: number,
}

local CosmicEventsConfig = {}

CosmicEventsConfig.RotationInterval = 300 -- Toutes les 5 minutes (300s)
CosmicEventsConfig.FirstEventDelay = 45   -- 1er événement 45s après le démarrage

CosmicEventsConfig.Events = {
	{
		Id = "MeteorShower",
		Title = "☄️ PLUIE DE MÉTÉORES",
		Subtitle = "Plus de cristaux tombent du ciel sur la station !",
		BannerText = "☄️ PLUIE DE MÉTÉORES EN COURS ! (Apparition des cristaux accélérée pendant 60s)",
		PillText = "☄️ MÉTÉORES",
		Duration = 60,
		ThemeColor = Color3.fromRGB(255, 165, 40),
		Gravity = 196.2,
		SpeedMultiplier = 1.0,
		LuckMultiplier = 1.0,
		ValueMultiplier = 1.0,
		PickupInterval = 6,
		MaxPickups = 7,
	},
	{
		Id = "LowGravity",
		Title = "🌌 ONDE ZÉRO-G",
		Subtitle = "Gravité réduite & +20% Vitesse de broyage",
		BannerText = "🌌 ONDE ZÉRO-G ! (Gravité lunaire & +20% Vitesse des Trous Noirs pendant 60s)",
		PillText = "🌌 ZÉRO-G (+20% VIT)",
		Duration = 60,
		ThemeColor = Color3.fromRGB(0, 210, 255),
		Gravity = 75.0,
		SpeedMultiplier = 1.20,
		LuckMultiplier = 1.0,
		ValueMultiplier = 1.0,
		PickupInterval = 14,
		MaxPickups = 4,
	},
	{
		Id = "SolarFlare",
		Title = "☀️ ÉRUPTION SOLAIRE",
		Subtitle = "+20% Valeur des débris & +25% Luck Débris",
		BannerText = "☀️ ÉRUPTION SOLAIRE ! (+20% Valeur de broyage & +25% Luck Débris pendant 60s)",
		PillText = "☀️ ÉRUPTION (+20% VAL)",
		Duration = 60,
		ThemeColor = Color3.fromRGB(255, 110, 50),
		Gravity = 196.2,
		SpeedMultiplier = 1.0,
		LuckMultiplier = 1.25,
		ValueMultiplier = 1.20,
		PickupInterval = 14,
		MaxPickups = 4,
	},
} :: { CosmicEventDef }

function CosmicEventsConfig.GetEventById(eventId: string?): CosmicEventDef?
	if not eventId or eventId == "" then return nil end
	for _, ev in ipairs(CosmicEventsConfig.Events) do
		if ev.Id == eventId then
			return ev
		end
	end
	return nil
end

return CosmicEventsConfig
