--!strict
-- DailyStreakConfig.luau : Pilier 3 — Daily Streak 7J Renouvelable, Paliers Cumulatifs, Cosmétiques 3D & Condenseur Hors-Ligne

export type CrateKind = "Solar" | "Omega"
export type CosmeticSlot = "Trail" | "Aura" | "Title"

export type DailyRewardDef = {
	Day: number,
	Title: string,
	Icon: string,
	Badge: string,
	Description: string,
	PackCrystals: number?,
	QuantumShards: number?,
	AntimatterTokens: number?,
	LuckPotionSeconds: number?,
	SpeedPotionSeconds: number?,
	IonizedDuplicatesCount: number?,
	CrateKind: CrateKind?,
	CrateCount: number?,
	CosmeticId: string?,
	IsHighlight: boolean?,
}

export type WeeklyMilestoneDef = {
	Days: number,
	Key: string,
	Title: string,
	Icon: string,
	Description: string,
	CosmeticId: string,
	CrateKind: CrateKind?,
	CrateCount: number,
}

export type LoyaltyCosmeticDef = {
	Id: string,
	Slot: CosmeticSlot,
	Name: string,
	Icon: string,
	Description: string,
}

export type StreakEval = {
	TodayUtc: number,
	LastClaimDayUtc: number,
	DeltaDays: number,
	CanClaim: boolean,
	IsCycleReset: boolean,
	EffectiveStreakDay: number,
	NextClaimDay: number,
	SecondsUntilNextClaim: number,
	GraceRemainingSeconds: number,
}

export type OfflineRewardReport = {
	Eligible: boolean,
	ElapsedSeconds: number,
	ClampedSeconds: number,
	Credits: number,
	TotalGPM: number,
	Efficiency: number,
}

local DailyStreakConfig = {}

DailyStreakConfig.CYCLE_DAYS = 7
DailyStreakConfig.UTC_DAY_SECONDS = 86400
-- Fenêtre UTC 24h (delta == 1) + 48h de grâce depuis le dernier jour réclamé (delta == 2 autorisé, delta >= 3 reset)
DailyStreakConfig.GRACE_MAX_DELTA_DAYS = 2

DailyStreakConfig.OFFLINE_MIN_SECONDS = 900    -- 15 minutes
DailyStreakConfig.OFFLINE_MAX_SECONDS = 14400  -- 4 heures
DailyStreakConfig.OFFLINE_GPM_EFFICIENCY = 0.20 -- 20% du GPM effectif

local LoyaltyCosmetics: { [string]: LoyaltyCosmeticDef } = {
	CometTrail = {
		Id = "CometTrail",
		Slot = "Trail",
		Name = "☄️ Comète de Fidélité",
		Icon = "☄️",
		Description = "Traînée stellaire cyan et or projetée derrière votre avatar.",
	},
	EternalVoyagerTitle = {
		Id = "EternalVoyagerTitle",
		Slot = "Title",
		Name = "✨ VOYAGEUR ÉTERNEL ✨",
		Icon = "✨",
		Description = "Titre 3D doré flottant au-dessus de votre personnage.",
	},
	GoldenNebulaAura = {
		Id = "GoldenNebulaAura",
		Slot = "Aura",
		Name = "🌟 Aura Nébulaire Dorée",
		Icon = "🌟",
		Description = "Halo nébulaire doré et particules gravitationnelles.",
	},
	PrismaticEclipseTrail = {
		Id = "PrismaticEclipseTrail",
		Slot = "Trail",
		Name = "🌈 Éclipse Prismatique",
		Icon = "🌈",
		Description = "Traînée prismatique arc-en-ciel haute luminosité.",
	},
}

local OrderedCosmeticIds: { string } = {
	"CometTrail",
	"EternalVoyagerTitle",
	"GoldenNebulaAura",
	"PrismaticEclipseTrail",
}

-- ZÉRO Cash brut dans les récompenses Daily Streak !
local DailyRewards: { DailyRewardDef } = {
	{
		Day = 1,
		Title = "Énergie de Départ",
		Icon = "💎",
		Badge = "+25 💎",
		Description = "+25 💎 Cristaux",
		PackCrystals = 25,
	},
	{
		Day = 2,
		Title = "Duo Alchimique",
		Icon = "🧪",
		Badge = "LUCK+VIT 15m",
		Description = "Potions Luck x2 + Vitesse x2 (15 min)",
		LuckPotionSeconds = 900,
		SpeedPotionSeconds = 900,
	},
	{
		Day = 3,
		Title = "Coffre Solaire",
		Icon = "☀️",
		Badge = "PACK EXCLUSIF",
		Description = "1x Coffre Solaire de Fidélité (Rare/Mythique ×3, Mut ×3, ≥95% A+) + 15 ⚛️",
		CrateKind = "Solar",
		CrateCount = 1,
		AntimatterTokens = 15,
		IsHighlight = true,
	},
	{
		Day = 4,
		Title = "Réserve Quantique",
		Icon = "🔮",
		Badge = "+60 🔮",
		Description = "+60 🔮 Éclats Quantiques",
		QuantumShards = 60,
	},
	{
		Day = 5,
		Title = "Carburant de Forge",
		Icon = "⚡",
		Badge = "3x IONISÉS",
		Description = "3x Doublons Ionisés (Slot 1/2 Dimension actuelle, ⚡ Ionisé)",
		IonizedDuplicatesCount = 3,
	},
	{
		Day = 6,
		Title = "Antimatière Pure",
		Icon = "⚛️",
		Badge = "+30 ⚛️",
		Description = "+30 ⚛️ Jetons d'Antimatière",
		AntimatterTokens = 30,
	},
	{
		Day = 7,
		Title = "Jackpot Oméga",
		Icon = "👑",
		Badge = "OMÉGA + TRAIL",
		Description = "1x Coffre Oméga Hebdomadaire (Slot 3+, Myth/Apex ×5, Mut ×5, ≥100% S/Z) + Trail 3D ☄️ Comète de Fidélité",
		CrateKind = "Omega",
		CrateCount = 1,
		CosmeticId = "CometTrail",
		IsHighlight = true,
	},
}

local WeeklyMilestones: { WeeklyMilestoneDef } = {
	{
		Days = 7,
		Key = "7",
		Title = "7 Jours Cumulés",
		Icon = "☄️",
		Description = "Trail 3D « ☄️ Comète de Fidélité »",
		CosmeticId = "CometTrail",
		CrateCount = 0,
	},
	{
		Days = 14,
		Key = "14",
		Title = "14 Jours Cumulés",
		Icon = "✨",
		Description = "Titre 3D « ✨ VOYAGEUR ÉTERNEL ✨ » + 1x Coffre Oméga Hebdomadaire",
		CosmeticId = "EternalVoyagerTitle",
		CrateKind = "Omega",
		CrateCount = 1,
	},
	{
		Days = 21,
		Key = "21",
		Title = "21 Jours Cumulés",
		Icon = "🌟",
		Description = "Aura 3D « 🌟 Aura Nébulaire Dorée » + 1x Coffre Oméga Hebdomadaire",
		CosmeticId = "GoldenNebulaAura",
		CrateKind = "Omega",
		CrateCount = 1,
	},
	{
		Days = 28,
		Key = "28",
		Title = "28 Jours Cumulés",
		Icon = "🌈",
		Description = "Trail 3D « 🌈 Éclipse Prismatique » + 2x Coffres Oméga Hebdomadaires",
		CosmeticId = "PrismaticEclipseTrail",
		CrateKind = "Omega",
		CrateCount = 2,
	},
}

function DailyStreakConfig.GetDailyRewards(): { DailyRewardDef }
	return DailyRewards
end

function DailyStreakConfig.GetDailyReward(day: number): DailyRewardDef?
	if day >= 1 and day <= #DailyRewards then
		return DailyRewards[day]
	end
	return nil
end

function DailyStreakConfig.GetWeeklyMilestones(): { WeeklyMilestoneDef }
	return WeeklyMilestones
end

function DailyStreakConfig.GetWeeklyMilestone(days: number): WeeklyMilestoneDef?
	for _, m in ipairs(WeeklyMilestones) do
		if m.Days == days then
			return m
		end
	end
	return nil
end

function DailyStreakConfig.GetLoyaltyCosmetics(): { [string]: LoyaltyCosmeticDef }
	return LoyaltyCosmetics
end

function DailyStreakConfig.GetOrderedCosmeticIds(): { string }
	return OrderedCosmeticIds
end

function DailyStreakConfig.GetLoyaltyCosmetic(id: string?): LoyaltyCosmeticDef?
	if not id then
		return nil
	end
	return LoyaltyCosmetics[id]
end

function DailyStreakConfig.GetUtcDayIndex(timestamp: number?): number
	local ts = math.floor(tonumber(timestamp) or os.time())
	return math.floor(ts / DailyStreakConfig.UTC_DAY_SECONDS)
end

function DailyStreakConfig.EvaluateStreakState(streakDay: number?, lastClaimDayUtc: number?, nowTimestamp: number?): StreakEval
	local now = math.floor(tonumber(nowTimestamp) or os.time())
	local todayUtc = DailyStreakConfig.GetUtcDayIndex(now)
	local lastDay = math.floor(tonumber(lastClaimDayUtc) or 0)
	local curDay = math.clamp(math.floor(tonumber(streakDay) or 0), 0, DailyStreakConfig.CYCLE_DAYS)

	if lastDay <= 0 then
		return {
			TodayUtc = todayUtc,
			LastClaimDayUtc = 0,
			DeltaDays = 0,
			CanClaim = true,
			IsCycleReset = false,
			EffectiveStreakDay = 0,
			NextClaimDay = 1,
			SecondsUntilNextClaim = 0,
			GraceRemainingSeconds = 0,
		}
	end

	local delta = todayUtc - lastDay
	if delta <= 0 then
		local nextResetTs = (lastDay + 1) * DailyStreakConfig.UTC_DAY_SECONDS
		local graceEndTs = (lastDay + DailyStreakConfig.GRACE_MAX_DELTA_DAYS + 1) * DailyStreakConfig.UTC_DAY_SECONDS
		return {
			TodayUtc = todayUtc,
			LastClaimDayUtc = lastDay,
			DeltaDays = delta,
			CanClaim = false,
			IsCycleReset = false,
			EffectiveStreakDay = curDay,
			NextClaimDay = (curDay % DailyStreakConfig.CYCLE_DAYS) + 1,
			SecondsUntilNextClaim = math.max(0, nextResetTs - now),
			GraceRemainingSeconds = math.max(0, graceEndTs - now),
		}
	elseif delta <= DailyStreakConfig.GRACE_MAX_DELTA_DAYS then
		local graceEndTs = (lastDay + DailyStreakConfig.GRACE_MAX_DELTA_DAYS + 1) * DailyStreakConfig.UTC_DAY_SECONDS
		local isRenewingAfterCycle = (curDay >= DailyStreakConfig.CYCLE_DAYS)
		return {
			TodayUtc = todayUtc,
			LastClaimDayUtc = lastDay,
			DeltaDays = delta,
			CanClaim = true,
			IsCycleReset = false,
			EffectiveStreakDay = isRenewingAfterCycle and 0 or curDay,
			NextClaimDay = (curDay % DailyStreakConfig.CYCLE_DAYS) + 1,
			SecondsUntilNextClaim = 0,
			GraceRemainingSeconds = math.max(0, graceEndTs - now),
		}
	else
		return {
			TodayUtc = todayUtc,
			LastClaimDayUtc = lastDay,
			DeltaDays = delta,
			CanClaim = true,
			IsCycleReset = true,
			EffectiveStreakDay = 0,
			NextClaimDay = 1,
			SecondsUntilNextClaim = 0,
			GraceRemainingSeconds = 0,
		}
	end
end

function DailyStreakConfig.CalculateOfflineReward(totalGPM: number, elapsedSeconds: number): OfflineRewardReport
	local gpm = math.max(0, tonumber(totalGPM) or 0)
	local elapsed = math.max(0, math.floor(tonumber(elapsedSeconds) or 0))
	if gpm <= 0 or elapsed < DailyStreakConfig.OFFLINE_MIN_SECONDS then
		return {
			Eligible = false,
			ElapsedSeconds = elapsed,
			ClampedSeconds = 0,
			Credits = 0,
			TotalGPM = gpm,
			Efficiency = DailyStreakConfig.OFFLINE_GPM_EFFICIENCY,
		}
	end

	local clamped = math.clamp(elapsed, 0, DailyStreakConfig.OFFLINE_MAX_SECONDS)
	local credits = math.floor(gpm * DailyStreakConfig.OFFLINE_GPM_EFFICIENCY * (clamped / 60))
	return {
		Eligible = credits > 0,
		ElapsedSeconds = elapsed,
		ClampedSeconds = clamped,
		Credits = credits,
		TotalGPM = gpm,
		Efficiency = DailyStreakConfig.OFFLINE_GPM_EFFICIENCY,
	}
end

function DailyStreakConfig.GetCrateMeta(crateKind: CrateKind)
	if crateKind == "Omega" then
		return {
			Kind = "Omega",
			DisplayPrefix = "👑 Coffre Oméga Hebdomadaire",
			Color = Color3.fromRGB(255, 70, 220),
			MinSlotIndex = 3,
			RareWeightMult = 1.0,
			MythicWeightMult = 5.0,
			ApexWeightMult = 5.0,
			MutationLuckMult = 5.0,
			MinPurityFloor = 105.1, -- >= 100%, garantit Rang S (>=105) ou Z (>=115) dans BlackHolesConfig
		}
	else
		return {
			Kind = "Solar",
			DisplayPrefix = "☀️ Coffre Solaire de Fidélité",
			Color = Color3.fromRGB(255, 195, 35),
			MinSlotIndex = 1,
			RareWeightMult = 3.0,
			MythicWeightMult = 3.0,
			ApexWeightMult = 1.0,
			MutationLuckMult = 3.0,
			MinPurityFloor = 95.1, -- >= 95%, garantit Rang A+ (A/S/Z) dans BlackHolesConfig
		}
	end
end

function DailyStreakConfig.BuildCrateProbabilities(baseProbabilities: { any }, crateKind: CrateKind): { any }
	local meta = DailyStreakConfig.GetCrateMeta(crateKind)
	local modified = {}
	for _, p in ipairs(baseProbabilities) do
		local slot = p.SlotIndex or 1
		if slot >= meta.MinSlotIndex then
			local mult = 1.0
			if slot == 3 then
				mult = meta.RareWeightMult
			elseif slot == 4 then
				mult = meta.MythicWeightMult
			elseif slot >= 5 then
				mult = meta.ApexWeightMult
			end
			table.insert(modified, {
				SlotIndex = slot,
				TierId = p.TierId,
				ApexId = p.ApexId,
				Weight = (p.Weight or 1) * mult,
				Name = p.Name,
			})
		end
	end
	if #modified == 0 then
		for _, p in ipairs(baseProbabilities) do
			table.insert(modified, p)
		end
	end
	return modified
end

return table.freeze(DailyStreakConfig)
