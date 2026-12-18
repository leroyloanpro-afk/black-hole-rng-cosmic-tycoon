--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local HttpService = game:GetService("HttpService")
local DataStoreService = game:GetService("DataStoreService")
local MarketplaceService = game:GetService("MarketplaceService")
local RunService = game:GetService("RunService")

local Security = require(script.Parent:WaitForChild("CosmicSecurity"))
local Remotes = require(script.Parent:WaitForChild("CosmicRemotes"))
local WildRiftsServer = require(script.Parent:WaitForChild("CosmicWildRiftsServer"))
local SESSION_LOCK_TTL = 180

local playerDataStoreService = nil
local isDataStoreOperational = false
local dataStoreStatusMessage = "Vérification en cours..."
local GlobalLB: { [string]: any } = {
	StoreNames = {
		Power = "CosmicGlobalLB_Power_v1",
		Codex = "CosmicGlobalLB_Codex_v1",
		Explorer = "CosmicGlobalLB_Explorer_v1",
	},
	Stores = {} :: { [string]: OrderedDataStore },
	UsernameCache = {} :: { [number]: string },
	PlayerPublished = {} :: { [Player]: { Power: number?, Codex: number?, Explorer: number?, LastPublishAt: number } },
	CloudCache = {
		Power = {} :: { { UserId: number, Name: string, Score: number } },
		Codex = {} :: { { UserId: number, Name: string, Score: number } },
		Explorer = {} :: { { UserId: number, Name: string, Score: number } },
	},
	SeededEntries = {
		Power = {} :: { { UserId: number, Name: string, Score: number, Universe: number? } },
		Codex = {} :: { { UserId: number, Name: string, Score: number, Universe: number? } },
		Explorer = {} :: { { UserId: number, Name: string, Score: number, Universe: number? } },
	},
	LastCloudFetchAt = 0,
}

local function initDataStore()
	local ok, dsOrErr = pcall(function()
		return DataStoreService:GetDataStore("CosmicPlayerData_v2")
	end)
	if ok and dsOrErr then
		playerDataStoreService = dsOrErr
		local testOk, testErr = pcall(function()
			return playerDataStoreService:GetAsync("__HealthCheck__")
		end)
		if testOk then
			isDataStoreOperational = true
			dataStoreStatusMessage = "🟢 Connecté au Cloud Roblox"
			for kind, storeName in pairs(GlobalLB.StoreNames) do
				local lbOk, lbStore = pcall(function()
					return DataStoreService:GetOrderedDataStore(storeName)
				end)
				if lbOk and lbStore then
					GlobalLB.Stores[kind] = lbStore
				end
			end
			if GlobalLB.RefreshFromCloud then
				task.spawn(GlobalLB.RefreshFromCloud)
			end
		else
			isDataStoreOperational = false
			local errStr = tostring(testErr)
			if string.find(errStr, "API Services") or string.find(errStr, "403") then
				dataStoreStatusMessage = "⚠️ API Désactivée (Game Settings > Security)"
			else
				dataStoreStatusMessage = "⚠️ Inaccessible (" .. string.sub(errStr, 1, 35) .. ")"
			end
		end
	else
		isDataStoreOperational = false
		local errStr = tostring(dsOrErr)
		if string.find(errStr, "publish this place") then
			dataStoreStatusMessage = "⚠️ Place non publiée (File > Publish to Roblox)"
		else
			dataStoreStatusMessage = "⚠️ Erreur (" .. string.sub(errStr, 1, 35) .. ")"
		end
	end
	print(">>> [DataStore] Statut Cloud : " .. dataStoreStatusMessage)
end

task.spawn(initDataStore)

local CosmicConfig = ReplicatedStorage:WaitForChild("CosmicConfig")
local NumberFormatter = require(CosmicConfig:WaitForChild("NumberFormatter"))
local RarityTiers = require(CosmicConfig:WaitForChild("RarityTiers"))
local Mutations = require(CosmicConfig:WaitForChild("Mutations"))
local UpgradesConfig = require(CosmicConfig:WaitForChild("UpgradesConfig"))
local DimensionsConfig = require(CosmicConfig:WaitForChild("DimensionsConfig"))
local BlackHolesConfig = require(CosmicConfig:WaitForChild("BlackHolesConfig"))
local CodexConfig = require(CosmicConfig:WaitForChild("CodexConfig"))
local PlaytimeConfig = require(CosmicConfig:WaitForChild("PlaytimeConfig"))
local MonetizationConfig = require(CosmicConfig:WaitForChild("MonetizationConfig"))
local QuestsLoreConfig = require(CosmicConfig:WaitForChild("QuestsLoreConfig"))
local CosmicEventsConfig = require(CosmicConfig:WaitForChild("CosmicEventsConfig"))
local MiningConfig = require(CosmicConfig:WaitForChild("MiningConfig"))
local UnstableCoreConfig = require(CosmicConfig:WaitForChild("UnstableCoreConfig"))
local ProgressionSimulator = require(CosmicConfig:WaitForChild("ProgressionSimulator"))
local ExpeditionsConfig = require(CosmicConfig:WaitForChild("ExpeditionsConfig"))
local WildRiftConfig = require(CosmicConfig:WaitForChild("WildRiftConfig"))
local AscensionConfig = require(CosmicConfig:WaitForChild("AscensionConfig"))

local Loyalty: { [string]: any } = {
	Config = require(CosmicConfig:WaitForChild("DailyStreakConfig")),
	PendingNotificationOptIn = {} :: { [Player]: boolean },
}

local activeCosmicEventId = ""
local activeCosmicEventEndTime = 0

local CosmicNetwork = Remotes.Folder

Loyalty.Remotes = {
	ClaimDailyStreak = Remotes.Functions.ClaimDailyStreakFunction,
	ClaimWeeklyLoyalty = Remotes.Functions.ClaimWeeklyLoyaltyFunction,
	ToggleLoyaltyCosmetic = Remotes.Functions.ToggleLoyaltyCosmeticFunction,
	ClaimOfflineCondenser = Remotes.Functions.ClaimOfflineCondenserFunction,
}

local serverSuperLuckEndTime = 0
local serverSuperLuckSponsor = ""
local serverCrystalStormEndTime = 0
local pendingGiftRecipient: { [Player]: { TargetId: number, TargetName: string?, PassKey: string, CreatedAt: number? } } = {}
local pendingProductContext: { [Player]: { [string]: any } } = {}

local ENABLE_QUESTS_SYSTEM = true
local activeQuestCinematicUntil: { [Player]: number } = {}
local playerIntroSent: { [Player]: boolean } = {}
local pendingCaseQuests: { [Player]: { Amount: number, BoxId: string, BoxDim: number, ExpireAt: number } } = {}
local radioCommCooldowns: { [Player]: { [string]: number } } = {}

local function sendRadioComm(player: Player, commKey: string, speaker: string, title: string, message: string, accentColor: Color3, cooldownSec: number?)
	if not player or player.Parent ~= Players then return end
	local untilTime = activeQuestCinematicUntil[player]
	if untilTime and os.clock() < untilTime then return end
	local now = os.clock()
	local pCooldowns = radioCommCooldowns[player]
	if not pCooldowns then
		pCooldowns = {}
		radioCommCooldowns[player] = pCooldowns
	end
	local cd = cooldownSec or 10
	if pCooldowns[commKey] and (now - pCooldowns[commKey]) < cd then
		return
	end
	pCooldowns[commKey] = now
	Remotes.Events.QuestCinematicEvent:FireClient(player, "RadioComm", {
		Speaker = speaker,
		Title = title,
		Message = message,
		AccentColor = accentColor,
	})
end

export type OwnedBlackHole = {
	Uid: string,
	Id: string,
	Mutation: string,
	Purity: number?,
	AnomalyRank: string?,
	HaloDore: boolean?,
	Stats: { MassBonus: number, SpeedBonus: number, LuckBonus: number, TraitId: string }?,
	Unstabilized: boolean?,
}

export type ActiveExpedition = {
	ChamberId: number,
	DurationId: string,
	StartTime: number,
	EndTime: number,
	BlackHoleUids: { string },
	DimensionAtStart: number,
}

export type PlayerData = {
	Credits: number,
	Rebirths: number,
	AntimatterTokens: number,
	QuantumShards: number,
	Dimension: number,
	Universe: number,
	Upgrades: { [string]: number },
	Inventory: { OwnedBlackHole },
	DiscoveredBlackHoles: { [string]: boolean },
	Codex: { [string]: boolean },
	ClaimedCodexRewards: { [string]: boolean },
	ClaimedMilestones: { [string]: boolean },
	SessionStartTime: number,
	ClaimedPlaytimeRewards: { [string]: boolean },
	ActiveBuffs: {
		LuckBoostEndTime: number,
		SpeedBoostEndTime: number,
		OverclockEndTime: number?,
		OverclockCooldownEndTime: number?,
		CosmicEventId: string?,
		CosmicEventEndTime: number?,
		ServerSuperLuckEndTime: number?,
		ServerSuperLuckSponsor: string?,
		FriendCount: number?,
		FriendNames: { string }?,
	},
	TopTrophies: { { Id: string, Mutation: string, Tier: number } },
	EquippedUid: string,
	EquippedUids: { string },
	MaxEquippedSlots: number,
	HasVipBays: boolean,
	PityCounters: { [string]: number },
	PityRare: { [string]: number }?,
	PityMythic: { [string]: number }?,
	TotalRolls: number,
	BestRollTier: number,
	FeverMeter: number,
	IsFeverActive: boolean,
	StoryQuestId: number,
	StoryQuestProgress: number,
	StoryQuestIntroSeen: boolean,
	CompletedStoryQuests: { [string]: boolean },
	ActiveContracts: { any },
	UnlockedLore: { [string]: boolean },
	PackCrystals: number?,
	AutoCollectorEnabled: boolean?,
	CrystalStormEndTime: number?,
	OwnedPasses: { [string]: boolean }?,
	BaySlotLevels: { [string]: number }?,
	ExtraUnlockedBays: number?,
	StarterPackBought: boolean?,
	BattlePassXP: number?,
	ClaimedBPFree: { [string]: boolean }?,
	ClaimedBPPremium: { [string]: boolean }?,
	ForeverPackIndex: number?,
	OwnedDroneTier: number?,
	EquippedDroneTier: number?,
	DroneUpgradeLevel: number?,
	LastRolledItemUID: string?,
	LastNearMissBhId: string?,
	ActiveExpeditions: { [string]: ActiveExpedition }?,
	StreakDay: number?,
	LastStreakClaimDayUtc: number?,
	TotalStreakDaysClaimed: number?,
	ClaimedWeeklyLoyalty: { [string]: boolean }?,
	UnlockedLoyaltyCosmetics: { [string]: boolean }?,
	EquippedLoyaltyCosmetics: { [string]: boolean }?,
	LastSeenTimestamp: number?,
	NotificationOptInShown: boolean?,
	PendingOfflineReport: any?,
	ProcessedReceipts: { [string]: boolean }?,
	UsedAFKTrial: boolean?,
	AFKTrialExpiresAt: number?,
}

local PlayerDataStore: { [Player]: PlayerData } = {}

-- Passes donnant des récompenses/stockages permanents : JAMAIS persistés ni accordés via Essai Gratuit
local PERMANENT_REWARD_PASSES: { [string]: boolean } = {
	BattlePassPremium = true,
	OmegaBays = true,
	ExtraSlots100 = true,
}

-- Passes actifs uniquement pour la session en cours (ex: Essai Gratuit ou vérification non confirmée achetée), jamais sauvegardés en DataStore
local SessionTrialPasses: { [Player]: { [string]: boolean } } = {}

local function hasEffectivePass(player: Player?, d: PlayerData?, passKey: string): boolean
	if d and d.OwnedPasses and d.OwnedPasses[passKey] == true then
		return true
	end
	if passKey == "OmegaBays" and d and d.HasVipBays == true then
		return true
	end
	if not PERMANENT_REWARD_PASSES[passKey] and player and SessionTrialPasses[player] and SessionTrialPasses[player][passKey] == true then
		return true
	end
	return false
end

-- Retourne (owns: boolean, isTrial: boolean, isConfirmedPurchased: boolean)
local function queryGamePassOwnership(player: Player, passId: number): (boolean, boolean, boolean)
	if passId <= 0 then
		return false, false, false
	end
	local okInfo, res1, res2 = pcall(function()
		return (MarketplaceService :: any):GetPassOwnershipAsync(player.UserId, passId)
	end)
	if okInfo then
		if type(res1) == "table" then
			local owns = (res1.IsOwned == true) or (res1.Owned == true)
			local isTrial = (res1.IsTrial == true)
			return owns, isTrial, (owns and not isTrial)
		elseif type(res1) == "boolean" then
			local owns = res1
			local isTrial = (res2 == true)
			return owns, isTrial, (owns and not isTrial)
		end
	end

	local ok, owns = pcall(function()
		return MarketplaceService:UserOwnsGamePassAsync(player.UserId, passId)
	end)
	if not ok then
		task.wait(0.2)
		ok, owns = pcall(function()
			return MarketplaceService:UserOwnsGamePassAsync(player.UserId, passId)
		end)
	end
	if ok and owns == true then
		return true, false, false
	end
	return false, false, false
end

local CoPlay = {
	Config = require(CosmicConfig:WaitForChild("CoPlayConfig")),
	FriendshipCache = {} :: { [string]: boolean },
	SimulatedCounts = {} :: { [Player]: number },
	CrystalRemainder = {} :: { [Player]: number },
}

function CoPlay.GetFriendshipKey(userIdA: number, userIdB: number): string
	if userIdA < userIdB then
		return tostring(userIdA) .. ":" .. tostring(userIdB)
	else
		return tostring(userIdB) .. ":" .. tostring(userIdA)
	end
end

function CoPlay.GetPlayerFriendInfo(player: Player): (number, { string })
	local names: { string } = {}
	local uid = player.UserId
	for _, other in ipairs(Players:GetPlayers()) do
		if other ~= player and other.Parent == Players then
			if CoPlay.FriendshipCache[CoPlay.GetFriendshipKey(uid, other.UserId)] == true then
				table.insert(names, other.DisplayName or other.Name)
			end
		end
	end
	local realCount = #names
	local simCount = CoPlay.SimulatedCounts[player] or 0
	local totalCount = CoPlay.Config.ClampFriends(realCount + simCount)
	for i = 1, (totalCount - realCount) do
		table.insert(names, "Pilote Simulé #" .. tostring(i))
	end
	return totalCount, names
end

function CoPlay.ApplyCrystalBonus(player: Player, baseCrystals: number): number
	if baseCrystals <= 0 then
		return 0
	end
	local d = PlayerDataStore[player]
	local friendCount = (d and d.ActiveBuffs and tonumber(d.ActiveBuffs.FriendCount)) or 0
	local mult = CoPlay.Config.GetCrystalMultiplier(friendCount)
	if mult <= 1.0 then
		return baseCrystals
	end
	local exactTotal = baseCrystals * mult + (CoPlay.CrystalRemainder[player] or 0)
	local awarded = math.floor(exactTotal + 1e-9)
	CoPlay.CrystalRemainder[player] = math.max(0, exactTotal - awarded)
	return awarded
end

local function getExpeditionLockedSet(data: PlayerData): { [string]: number }
	local locked: { [string]: number } = {}
	if not data or not data.ActiveExpeditions then
		return locked
	end
	for key, exp in pairs(data.ActiveExpeditions) do
		if typeof(exp) == "table" and typeof(exp.BlackHoleUids) == "table" then
			local chId = tonumber(exp.ChamberId) or tonumber(key) or 1
			for _, uid in ipairs(exp.BlackHoleUids) do
				if typeof(uid) == "string" and uid ~= "" then
					locked[uid] = chId
				end
			end
		end
	end
	return locked
end

local function getMaxEquippedSlots(data: PlayerData): number
	local dim = data.Dimension or 1
	local baseSlots = 1
	if dim >= 13 then
		baseSlots = 6
	elseif dim >= 10 then
		baseSlots = 5
	elseif dim >= 7 then
		baseSlots = 4
	elseif dim >= 5 then
		baseSlots = 3
	elseif dim >= 3 then
		baseSlots = 2
	end
	if data.ExtraUnlockedBays and data.ExtraUnlockedBays > 0 then
		baseSlots = math.min(6, baseSlots + data.ExtraUnlockedBays)
	end
	if data.HasVipBays or (data.OwnedPasses and data.OwnedPasses.OmegaBays) then
		baseSlots += 2
	end
	return math.min(8, baseSlots)
end

local function getPlayerStoreKey(player: Player): string
	return "Player_" .. tostring(player.UserId)
end

local function createProfile(player: Player): PlayerData
	local initialUid = HttpService:GenerateGUID(false)
	local data: PlayerData = {
		Credits = 200, -- Capital de départ confortable (1er coffre C1 + 1ère amélioration)
		PackCrystals = 20, -- 2 Packs C1 gratuits dès la seconde 1
		Rebirths = 0,
		AntimatterTokens = 0,
		QuantumShards = 0,
		Dimension = 1,
		Universe = 1,
		Upgrades = {
			PullFrequency = 0,
			CrystalCondenser = 0,
			AnomalyLuck = 0,
			FeverOvercharge = 0,
		},
		Inventory = {
			{ Uid = initialUid, Id = "T1_Fissure", Mutation = "Normal", Purity = 75.0, AnomalyRank = "C", HaloDore = false },
		},
		DiscoveredBlackHoles = {
			["T1_Fissure"] = true,
		},
		Codex = {
			["T1_Fissure:Normal"] = true,
		},
		ClaimedCodexRewards = {},
		ClaimedMilestones = {},
		SessionStartTime = os.time(),
		ClaimedPlaytimeRewards = {},
		ActiveBuffs = {
			LuckBoostEndTime = 0,
			SpeedBoostEndTime = 0,
			OverclockEndTime = 0,
			OverclockCooldownEndTime = 0,
		},
		TopTrophies = {},
		EquippedUid = initialUid,
		EquippedUids = { initialUid, "", "", "", "", "", "", "" },
		MaxEquippedSlots = 1,
		HasVipBays = false,
		PityCounters = {},
		PityRare = {},
		PityMythic = {},
		ProcessedReceipts = {},
		TotalRolls = 0,
		BestRollTier = 1,
		FeverMeter = 0,
		IsFeverActive = false,
		StoryQuestId = 1,
		StoryQuestProgress = 0,
		StoryQuestIntroSeen = false,
		CompletedStoryQuests = {},
		ActiveContracts = {
			{ Id = "Contract_Crush_Small", Progress = 0, Target = 12, ActionType = "CrushDebris", Claimed = false },
			{ Id = "Contract_Open_Boxes", Progress = 0, Target = 3, ActionType = "OpenBox", Claimed = false },
			{ Id = "Contract_Trigger_Fever", Progress = 0, Target = 1, ActionType = "TriggerFever", Claimed = false },
		},
		UnlockedLore = { ["1"] = true },
		AutoCollectorEnabled = false,
		CrystalStormEndTime = 0,
		OwnedPasses = {},
		BaySlotLevels = {},
		ExtraUnlockedBays = 0,
		StarterPackBought = false,
		BattlePassXP = 0,
		ClaimedBPFree = {},
		ClaimedBPPremium = {},
		ForeverPackIndex = 1,
		OwnedDroneTier = 1,
		EquippedDroneTier = 1,
		DroneUpgradeLevel = 0,
		ActiveExpeditions = {},
		StreakDay = 0,
		LastStreakClaimDayUtc = 0,
		TotalStreakDaysClaimed = 0,
		ClaimedWeeklyLoyalty = {},
		UnlockedLoyaltyCosmetics = {},
		EquippedLoyaltyCosmetics = {},
		LastSeenTimestamp = os.time(),
		NotificationOptInShown = false,
		PendingOfflineReport = nil,
		UsedAFKTrial = false,
		AFKTrialExpiresAt = 0,
		_ConsumedGiftNoticeIds = {},
	}
	PlayerDataStore[player] = data
	return data
end

-- Sérialisation propre sans données éphémères de session
local function serializePlayerData(data: PlayerData): any
	local cleanInventory = {}
	for _, item in ipairs(data.Inventory or {}) do
		if typeof(item) == "table" and item.Unstabilized ~= true then
			table.insert(cleanInventory, item)
		end
	end
	return {
		SchemaVersion = 2,
		Credits = data.Credits or 0,
		Rebirths = data.Rebirths or 0,
		AntimatterTokens = data.AntimatterTokens or 0,
		QuantumShards = data.QuantumShards or 0,
		Dimension = data.Dimension or 1,
		Universe = data.Universe or 1,
		TotalRolls = data.TotalRolls or 0,
		BestRollTier = data.BestRollTier or 1,
		HasVipBays = data.HasVipBays or false,
		PityCounters = data.PityCounters or {},
		PityRare = data.PityRare or {},
		PityMythic = data.PityMythic or {},
		ProcessedReceipts = data.ProcessedReceipts or {},
		Upgrades = {
			PullFrequency = math.clamp((data.Upgrades and (data.Upgrades.PullFrequency or data.Upgrades.SpawnSpeed)) or 0, 0, 45),
			CrystalCondenser = math.clamp((data.Upgrades and data.Upgrades.CrystalCondenser) or 0, 0, 45),
			AnomalyLuck = math.clamp((data.Upgrades and (data.Upgrades.AnomalyLuck or data.Upgrades.SpatialDistortion or data.Upgrades.Luck)) or 0, 0, 45),
			FeverOvercharge = math.clamp((data.Upgrades and (data.Upgrades.FeverOvercharge or data.Upgrades.EnergyOvercharge or data.Upgrades.FeverDuration)) or 0, 0, 30),
		},
		Inventory = cleanInventory,
		EquippedUids = data.EquippedUids or {},
		Codex = data.Codex or {},
		ClaimedCodexRewards = data.ClaimedCodexRewards or {},
		ClaimedMilestones = data.ClaimedMilestones or {},
		ClaimedPlaytimeRewards = data.ClaimedPlaytimeRewards or {},
		StoryQuestId = data.StoryQuestId or 1,
		StoryQuestProgress = data.StoryQuestProgress or 0,
		StoryQuestIntroSeen = data.StoryQuestIntroSeen or false,
		CompletedStoryQuests = data.CompletedStoryQuests or {},
		ActiveContracts = data.ActiveContracts or {},
		UnlockedLore = data.UnlockedLore or { ["1"] = true },
		PackCrystals = data.PackCrystals or 0,
		AutoCollectorEnabled = data.AutoCollectorEnabled or false,
		OwnedPasses = data.OwnedPasses or {},
		BaySlotLevels = data.BaySlotLevels or {},
		ExtraUnlockedBays = data.ExtraUnlockedBays or 0,
		StarterPackBought = data.StarterPackBought or false,
		BattlePassXP = data.BattlePassXP or 0,
		ClaimedBPFree = data.ClaimedBPFree or {},
		ClaimedBPPremium = data.ClaimedBPPremium or {},
		ForeverPackIndex = data.ForeverPackIndex or 1,
		OwnedDroneTier = data.OwnedDroneTier or 1,
		EquippedDroneTier = data.EquippedDroneTier or 1,
		DroneUpgradeLevel = data.DroneUpgradeLevel or 0,
		ActiveExpeditions = data.ActiveExpeditions or {},
		StreakDay = data.StreakDay or 0,
		LastStreakClaimDayUtc = data.LastStreakClaimDayUtc or 0,
		TotalStreakDaysClaimed = data.TotalStreakDaysClaimed or 0,
		ClaimedWeeklyLoyalty = data.ClaimedWeeklyLoyalty or {},
		UnlockedLoyaltyCosmetics = data.UnlockedLoyaltyCosmetics or {},
		EquippedLoyaltyCosmetics = data.EquippedLoyaltyCosmetics or {},
		LastSeenTimestamp = data.LastSeenTimestamp or os.time(),
		NotificationOptInShown = data.NotificationOptInShown or false,
		UsedAFKTrial = data.UsedAFKTrial == true,
		AFKTrialExpiresAt = data.AFKTrialExpiresAt or 0,
		PendingGiftTarget = data.PendingGiftTarget,
		PendingGiftNotices = data.PendingGiftNotices,
		SavedBoostRemainders = {
			Luck = math.max(0, math.floor(((data.ActiveBuffs and data.ActiveBuffs.LuckBoostEndTime) or 0) - os.time())),
			Speed = math.max(0, math.floor(((data.ActiveBuffs and data.ActiveBuffs.SpeedBoostEndTime) or 0) - os.time())),
			CrystalStorm = math.max(0, math.floor((data.CrystalStormEndTime or 0) - os.time())),
		},
	}
end

-- Sauvegarde Cloud d'un joueur (avec protection Anti-Wipe + Session Lock)
local function savePlayerData(player: Player, releaseLock: boolean?, skipLeaderboard: boolean?): (boolean, string)
	local data = PlayerDataStore[player]
	if not data then return false, "Profil joueur introuvable" end
	local loadState = Security.LoadState[player]
	if loadState == "Failed" or loadState == "Loading" then
		return false, "Sauvegarde bloquée (protection anti-wipe : chargement Cloud incomplet)"
	end
	data.LastSeenTimestamp = os.time()
	if not skipLeaderboard and not releaseLock and GlobalLB.Publish then
		task.spawn(GlobalLB.Publish, player, false)
	end
	if not isDataStoreOperational or not playerDataStoreService then
		return false, dataStoreStatusMessage
	end

	local key = getPlayerStoreKey(player)
	local myToken = Security.SessionToken[player]
	local myGen = Security.SessionGeneration[player] or 1
	local serialized = serializePlayerData(data)
	serialized._SessionGeneration = myGen
	if releaseLock then
		serialized._SessionLock = nil
	else
		serialized._SessionLock = { JobId = Security.JobId, Token = myToken, Generation = myGen, UpdatedAt = os.time() }
	end

	local success = false
	local attempts = 0
	local lastErr = ""
	local lockStolen = false
	local newlyMergedPasses: { string } = {}
	local newlyMergedNotices: { any } = {}
	while not success and attempts < 3 do
		attempts += 1
		lockStolen = false
		table.clear(newlyMergedPasses)
		table.clear(newlyMergedNotices)
		local ok, err = pcall(function()
			playerDataStoreService:UpdateAsync(key, function(oldData)
				if typeof(oldData) == "table" then
					local cloudGen = tonumber(oldData._SessionGeneration) or 0
					local cloudLock = oldData._SessionLock
					if cloudGen > myGen then
						lockStolen = true
						return nil
					end
					if typeof(cloudLock) == "table" then
						if (cloudLock.JobId ~= nil and cloudLock.JobId ~= Security.JobId)
							or (cloudLock.Token ~= nil and myToken ~= nil and cloudLock.Token ~= myToken) then
							lockStolen = true
							return nil
						end
					end
					if typeof(oldData.ProcessedReceipts) == "table" then
						serialized.ProcessedReceipts = serialized.ProcessedReceipts or {}
						for pid, val in pairs(oldData.ProcessedReceipts) do
							if val then
								serialized.ProcessedReceipts[pid] = true
							end
						end
					end
					if typeof(oldData.OwnedPasses) == "table" then
						serialized.OwnedPasses = serialized.OwnedPasses or {}
						for pk, owned in pairs(oldData.OwnedPasses) do
							if owned == true and not serialized.OwnedPasses[pk] then
								serialized.OwnedPasses[pk] = true
								table.insert(newlyMergedPasses, pk)
							end
						end
					end
				end

				local consumedIds = data._ConsumedGiftNoticeIds or {}
				local mergedNotices = {}
				local seenNoticeIds: { [string]: boolean } = {}
				for _, n in ipairs(serialized.PendingGiftNotices or {}) do
					if typeof(n) == "table" then
						local nid = tostring(n.Id or "")
						if nid == "" or not consumedIds[nid] then
							if nid ~= "" then seenNoticeIds[nid] = true end
							table.insert(mergedNotices, n)
						end
					end
				end
				if typeof(oldData) == "table" and typeof(oldData.PendingGiftNotices) == "table" then
					for _, oldN in ipairs(oldData.PendingGiftNotices) do
						if typeof(oldN) == "table" then
							local nid = tostring(oldN.Id or "")
							if not (nid ~= "" and (consumedIds[nid] or seenNoticeIds[nid])) then
								if nid ~= "" then seenNoticeIds[nid] = true end
								table.insert(mergedNotices, oldN)
								table.insert(newlyMergedNotices, oldN)
							end
						end
					end
				end
				serialized.PendingGiftNotices = if #mergedNotices > 0 then mergedNotices else nil
				return serialized
			end)
		end)
		if lockStolen then
			warn(string.format("[DataStore] Écriture annulée pour %s : _SessionLock détenu par un serveur plus récent.", player.Name))
			return false, "Session reprise par un autre serveur"
		end
		if ok then
			success = true
			isDataStoreOperational = true
			dataStoreStatusMessage = "🟢 Connecté au Cloud Roblox"
			if not releaseLock and player.Parent == Players and (#newlyMergedPasses > 0 or #newlyMergedNotices > 0) then
				local passesCopy = table.clone(newlyMergedPasses)
				local noticesCopy = table.clone(newlyMergedNotices)
				task.defer(function()
					if player.Parent ~= Players or PlayerDataStore[player] ~= data then
						return
					end
					data.OwnedPasses = data.OwnedPasses or {}
					for _, pk in ipairs(passesCopy) do
						data.OwnedPasses[pk] = true
					end
					data._ConsumedGiftNoticeIds = data._ConsumedGiftNoticeIds or {}
					for _, notice in ipairs(noticesCopy) do
						if notice.Id then
							data._ConsumedGiftNoticeIds[tostring(notice.Id)] = true
						end
						data.PackCrystals = (data.PackCrystals or 0) + (tonumber(notice.BonusCrystals) or 0)
						data.QuantumShards = (data.QuantumShards or 0) + (tonumber(notice.BonusShards) or 0)
						sendRadioComm(player, "LiveCrossServerGift_" .. tostring(notice.Id or ""), "A.R.C.H.I.V.E. // CADEAU", "Cadeau Reçu !", tostring(notice.Message or "Vous avez reçu un GamePass en cadeau !"), Color3.fromRGB(255, 200, 40), 1)
					end
					data.PendingGiftNotices = nil
					applyPlayerCosmetics3D(player)
					sync(player)
				end)
			end
		else
			lastErr = tostring(err)
			warn(string.format("[DataStore] Échec sauvegarde pour %s (tentative %d/3) : %s", player.Name, attempts, lastErr))
			if string.find(lastErr, "publish this place") then
				dataStoreStatusMessage = "⚠️ Place non publiée (File > Publish to Roblox)"
				return false, "Place non publiée sur Roblox (File > Publish to Roblox)"
			elseif string.find(lastErr, "API Services") or string.find(lastErr, "403") then
				dataStoreStatusMessage = "⚠️ API Désactivée (Game Settings > Security)"
				return false, "API Désactivée (Game Settings > Security)"
			end
			task.wait(0.5)
		end
	end

	return success, success and "Sauvegarde Cloud réussie" or lastErr
end

-- Chargement Cloud d'un joueur avec retry, Session Lock et protection anti-wipe
local function loadPlayerData(player: Player): PlayerData
	Security.LoadState[player] = "Loading"
	local key = getPlayerStoreKey(player)
	local savedData = nil
	local loadSucceeded = false

	if playerDataStoreService then
		for attempt = 1, 3 do
			local ok, result = pcall(function()
				return playerDataStoreService:GetAsync(key)
			end)
			if ok then
				loadSucceeded = true
				if typeof(result) == "table" then
					savedData = result
				end
				break
			else
				warn(string.format("[DataStore] Erreur chargement Cloud pour %s (tentative %d/3) : %s", player.Name, attempt, tostring(result)))
				if attempt < 3 then
					task.wait(0.4 * attempt)
				end
			end
		end

		if loadSucceeded and savedData and typeof(savedData._SessionLock) == "table" then
			local lockJob = savedData._SessionLock.JobId
			local lockTime = tonumber(savedData._SessionLock.UpdatedAt) or 0
			local lockAge = os.time() - lockTime
			if lockJob and lockJob ~= Security.JobId and lockAge < SESSION_LOCK_TTL then
				-- Attend jusqu'à 3.6s (3 x 1.2s) si le serveur précédent est en train de relâcher le verrou, puis vole le verrou
				for _ = 1, 3 do
					task.wait(1.2)
					local ok2, res2 = pcall(function()
						return playerDataStoreService:GetAsync(key)
					end)
					if ok2 and typeof(res2) == "table" then
						savedData = res2
						if typeof(savedData._SessionLock) ~= "table" or savedData._SessionLock.JobId == Security.JobId then
							break
						end
					end
				end
			end
		end

		if loadSucceeded and isDataStoreOperational then
			if savedData ~= nil then
				local myToken = Security.SessionToken[player]
				local claimOk, claimedData = pcall(function()
					return playerDataStoreService:UpdateAsync(key, function(oldData)
						if typeof(oldData) ~= "table" then
							return nil
						end
						local nextGen = (tonumber(oldData._SessionGeneration) or 0) + 1
						oldData._SessionGeneration = nextGen
						oldData._SessionLock = {
							JobId = Security.JobId,
							Token = myToken,
							Generation = nextGen,
							UpdatedAt = os.time(),
						}
						return oldData
					end)
				end)
				if claimOk and typeof(claimedData) == "table" then
					savedData = claimedData
					Security.SessionGeneration[player] = tonumber(claimedData._SessionGeneration) or 1
				else
					Security.SessionGeneration[player] = (tonumber(savedData._SessionGeneration) or 0) + 1
				end
			else
				Security.SessionGeneration[player] = 1
			end
		end
	else
		-- Pas de DataStoreService disponible (ex: place locale non publiée)
		loadSucceeded = true
		Security.SessionGeneration[player] = 1
	end

	if not loadSucceeded then
		Security.LoadState[player] = "Failed"
		warn("[DataStore] ANTI-WIPE ACTIVÉ pour " .. player.Name .. " : sauvegarde désactivée pour cette session.")
		return createProfile(player)
	end

	if savedData then
		print(">>> [DataStore] Profil Cloud chargé avec succès pour " .. player.Name)
		local initialUid = (savedData.EquippedUids and savedData.EquippedUids[1])
			or (savedData.Inventory and savedData.Inventory[1] and savedData.Inventory[1].Uid)
			or HttpService:GenerateGUID(false)

		local rawInventory = savedData.Inventory or {}
		local inventory = {}
		for _, invItem in ipairs(rawInventory) do
			if typeof(invItem) == "table" and invItem.Unstabilized ~= true then
				table.insert(inventory, invItem)
			end
		end
		if #inventory == 0 then
			table.insert(inventory, { Uid = initialUid, Id = "T1_Fissure", Mutation = "Normal" })
		end

		local data: PlayerData = {
			Credits = savedData.Credits or 250,
			Rebirths = savedData.Rebirths or 0,
			AntimatterTokens = savedData.AntimatterTokens or 0,
			QuantumShards = savedData.QuantumShards or 0,
			Dimension = savedData.Dimension or 1,
			Universe = savedData.Universe or 1,
			Upgrades = {
				PullFrequency = math.clamp((savedData.Upgrades and (savedData.Upgrades.PullFrequency or savedData.Upgrades.SpawnSpeed)) or 0, 0, 45),
				CrystalCondenser = math.clamp((savedData.Upgrades and savedData.Upgrades.CrystalCondenser) or 0, 0, 45),
				AnomalyLuck = math.clamp((savedData.Upgrades and (savedData.Upgrades.AnomalyLuck or savedData.Upgrades.SpatialDistortion or savedData.Upgrades.Luck)) or 0, 0, 45),
				FeverOvercharge = math.clamp((savedData.Upgrades and (savedData.Upgrades.FeverOvercharge or savedData.Upgrades.EnergyOvercharge or savedData.Upgrades.FeverDuration)) or 0, 0, 30),
			},
			Inventory = inventory,
			DiscoveredBlackHoles = {},
			Codex = savedData.Codex or {},
			ClaimedCodexRewards = savedData.ClaimedCodexRewards or {},
			ClaimedMilestones = savedData.ClaimedMilestones or {},
			SessionStartTime = os.time(),
			ClaimedPlaytimeRewards = savedData.ClaimedPlaytimeRewards or {},
			ActiveBuffs = {
				LuckBoostEndTime = (savedData.SavedBoostRemainders and (savedData.SavedBoostRemainders.Luck or 0) > 0) and (os.time() + savedData.SavedBoostRemainders.Luck) or 0,
				SpeedBoostEndTime = (savedData.SavedBoostRemainders and (savedData.SavedBoostRemainders.Speed or 0) > 0) and (os.time() + savedData.SavedBoostRemainders.Speed) or 0,
				OverclockEndTime = 0,
				OverclockCooldownEndTime = 0,
			},
			TopTrophies = {},
			EquippedUid = (savedData.EquippedUids and savedData.EquippedUids[1]) or initialUid,
			EquippedUids = savedData.EquippedUids or { initialUid, "", "", "", "", "", "", "" },
			MaxEquippedSlots = 2,
			HasVipBays = savedData.HasVipBays or false,
			PityCounters = savedData.PityCounters or {},
			PityRare = savedData.PityRare or {},
			PityMythic = savedData.PityMythic or {},
			ProcessedReceipts = savedData.ProcessedReceipts or {},
			TotalRolls = savedData.TotalRolls or 0,
			BestRollTier = savedData.BestRollTier or 1,
			FeverMeter = 0,
			IsFeverActive = false,
			StoryQuestId = savedData.StoryQuestId or 1,
			StoryQuestProgress = savedData.StoryQuestProgress or 0,
			StoryQuestIntroSeen = savedData.StoryQuestIntroSeen or false,
			CompletedStoryQuests = savedData.CompletedStoryQuests or {},
			ActiveContracts = savedData.ActiveContracts or {
				{ Id = "Contract_Crush_Small", Progress = 0, Target = 12, ActionType = "CrushDebris", Claimed = false },
				{ Id = "Contract_Open_Boxes", Progress = 0, Target = 3, ActionType = "OpenBox", Claimed = false },
				{ Id = "Contract_Trigger_Fever", Progress = 0, Target = 1, ActionType = "TriggerFever", Claimed = false },
			},
			UnlockedLore = savedData.UnlockedLore or { ["1"] = true },
			PackCrystals = savedData.PackCrystals or 20,
			AutoCollectorEnabled = savedData.AutoCollectorEnabled or false,
			CrystalStormEndTime = (savedData.SavedBoostRemainders and (savedData.SavedBoostRemainders.CrystalStorm or 0) > 0) and (os.time() + savedData.SavedBoostRemainders.CrystalStorm) or 0,
			OwnedPasses = savedData.OwnedPasses or {},
			BaySlotLevels = savedData.BaySlotLevels or {},
			ExtraUnlockedBays = savedData.ExtraUnlockedBays or 0,
			StarterPackBought = savedData.StarterPackBought or false,
			BattlePassXP = savedData.BattlePassXP or 0,
			ClaimedBPFree = savedData.ClaimedBPFree or {},
			ClaimedBPPremium = savedData.ClaimedBPPremium or {},
			ForeverPackIndex = savedData.ForeverPackIndex or 1,
			OwnedDroneTier = savedData.OwnedDroneTier or 1,
			EquippedDroneTier = savedData.EquippedDroneTier or 1,
			DroneUpgradeLevel = savedData.DroneUpgradeLevel or 0,
			ActiveExpeditions = savedData.ActiveExpeditions or {},
			StreakDay = savedData.StreakDay or 0,
			LastStreakClaimDayUtc = savedData.LastStreakClaimDayUtc or 0,
			TotalStreakDaysClaimed = savedData.TotalStreakDaysClaimed or 0,
			ClaimedWeeklyLoyalty = savedData.ClaimedWeeklyLoyalty or {},
			UnlockedLoyaltyCosmetics = savedData.UnlockedLoyaltyCosmetics or {},
			EquippedLoyaltyCosmetics = savedData.EquippedLoyaltyCosmetics or {},
			LastSeenTimestamp = (typeof(savedData.LastSeenTimestamp) == "number" and savedData.LastSeenTimestamp > 0) and savedData.LastSeenTimestamp or os.time(),
			NotificationOptInShown = savedData.NotificationOptInShown == true,
			PendingGiftTarget = savedData.PendingGiftTarget,
			PendingGiftNotices = savedData.PendingGiftNotices,
			PendingOfflineReport = nil,
			UsedAFKTrial = savedData.UsedAFKTrial == true,
			AFKTrialExpiresAt = (typeof(savedData.AFKTrialExpiresAt) == "number" and savedData.AFKTrialExpiresAt > 0) and savedData.AFKTrialExpiresAt or 0,
			_ConsumedGiftNoticeIds = {},
		}

		-- Nettoyage des expéditions si un UID n'existe plus dans l'inventaire
		if data.ActiveExpeditions then
			local invUids: { [string]: boolean } = {}
			for _, item in ipairs(data.Inventory) do
				invUids[item.Uid] = true
			end
			for key, exp in pairs(data.ActiveExpeditions) do
				if typeof(exp) ~= "table" or typeof(exp.BlackHoleUids) ~= "table" then
					data.ActiveExpeditions[key] = nil
				else
					local validUids: { string } = {}
					for _, u in ipairs(exp.BlackHoleUids) do
						if typeof(u) == "string" and invUids[u] then
							table.insert(validUids, u)
						end
					end
					if #validUids == 0 then
						data.ActiveExpeditions[key] = nil
					else
						exp.BlackHoleUids = validUids
					end
				end
			end
		end

		data.MaxEquippedSlots = getMaxEquippedSlots(data)
		if not data.EquippedUids then data.EquippedUids = {} end
		for s = 1, 8 do
			if data.EquippedUids[s] == nil then
				data.EquippedUids[s] = ""
			end
		end
		for s = data.MaxEquippedSlots + 1, 8 do
			data.EquippedUids[s] = ""
		end

		Security.LoadState[player] = "Loaded"
		PlayerDataStore[player] = data
		return data
	else
		Security.LoadState[player] = "NewProfile"
		print(">>> [DataStore] Nouveau joueur détecté (ou session locale) : initialisation de " .. player.Name)
		return createProfile(player)
	end
end


local function isFiniteNumber(v: unknown): boolean
	return typeof(v) == "number" and v == v and math.abs(v) ~= math.huge
end

local pendingRareBroadcast: { [Player]: { ItemName: string, TierId: number, Chance: string, HighlightColor: Color3, ExpiresAt: number } } = {}

local function buildSanitizedPlayerPayload(d: PlayerData, player: Player?): any
	local syncPayload = table.clone(d)
	local syncedInventory = {}
	for _, invItem in ipairs(d.Inventory or {}) do
		if invItem.Unstabilized ~= true then
			table.insert(syncedInventory, invItem)
		end
	end
	syncPayload.Inventory = syncedInventory
	local trialPasses = if player then SessionTrialPasses[player] else nil
	if trialPasses and next(trialPasses) ~= nil then
		local trialCopy = {}
		for k, v in pairs(trialPasses) do
			if v == true and not PERMANENT_REWARD_PASSES[k] then
				trialCopy[k] = true
			end
		end
		if next(trialCopy) ~= nil then
			syncPayload.TrialPasses = trialCopy
		end
	end
	syncPayload.UsedAFKTrial = d.UsedAFKTrial == true
	local afkTrialRem = 0
	if typeof(d.AFKTrialExpiresAt) == "number" and d.AFKTrialExpiresAt > os.time() then
		afkTrialRem = math.max(0, math.floor(d.AFKTrialExpiresAt - os.time()))
	end
	syncPayload.AFKTrialRemainingSec = afkTrialRem
	syncPayload.AFKTrialExpiresAt = if afkTrialRem > 0 then d.AFKTrialExpiresAt else 0
	return syncPayload
end

GlobalLB.SyncThrottle = {
	LastSyncAt = {} :: { [Player]: number },
	PendingSync = {} :: { [Player]: boolean },
	LastSlotVfxAt = {} :: { [Player]: { [number]: number } },
	PendingSlotVfxCash = {} :: { [Player]: { [number]: number } },
}

local function sync(player: Player)
	local d = PlayerDataStore[player]
	if d and player.Parent then
		GlobalLB.SyncThrottle.LastSyncAt[player] = os.clock()
		GlobalLB.SyncThrottle.PendingSync[player] = nil
		if not d.Codex then d.Codex = {} end
		if not d.DiscoveredBlackHoles then d.DiscoveredBlackHoles = {} end
		if not d.BestRollTier then d.BestRollTier = 1 end
		if not d.StoryQuestId then d.StoryQuestId = 1 end
		if not d.StoryQuestProgress then d.StoryQuestProgress = 0 end
		if d.StoryQuestIntroSeen == nil then d.StoryQuestIntroSeen = false end
		if not d.CompletedStoryQuests then d.CompletedStoryQuests = {} end
		if not d.ActiveContracts or #d.ActiveContracts == 0 then
			d.ActiveContracts = {
				{ Id = "Contract_Crush_Small", Progress = 0, Target = 12, ActionType = "CrushDebris", Claimed = false },
				{ Id = "Contract_Open_Boxes", Progress = 0, Target = 3, ActionType = "OpenBox", Claimed = false },
				{ Id = "Contract_Trigger_Fever", Progress = 0, Target = 1, ActionType = "TriggerFever", Claimed = false },
			}
		end
		if not d.UnlockedLore then d.UnlockedLore = { ["1"] = true } end
		if not d.ClaimedCodexRewards then d.ClaimedCodexRewards = {} end
		if not d.ClaimedMilestones then d.ClaimedMilestones = {} end
		if not d.QuantumShards then d.QuantumShards = 0 end
		if not d.AntimatterTokens then d.AntimatterTokens = 0 end
		if not d.PityCounters then d.PityCounters = {} end
		if d.HasVipBays == nil then d.HasVipBays = false end
		if d.PackCrystals == nil then d.PackCrystals = 20 end
		if (d.TotalRolls or 0) == 0 and (d.PackCrystals or 0) < 10 then
			d.PackCrystals = 10
		end
		if d.AutoCollectorEnabled == nil then d.AutoCollectorEnabled = false end
		if not d.CrystalStormEndTime then d.CrystalStormEndTime = 0 end
		if not d.OwnedPasses then d.OwnedPasses = {} end
		if not d.BaySlotLevels then d.BaySlotLevels = {} end
		if not d.ExtraUnlockedBays then d.ExtraUnlockedBays = 0 end
		if d.StarterPackBought == nil then d.StarterPackBought = false end
		if not d.BattlePassXP then d.BattlePassXP = 0 end
		if not d.ClaimedBPFree then d.ClaimedBPFree = {} end
		if not d.ClaimedBPPremium then d.ClaimedBPPremium = {} end
		if not d.ForeverPackIndex or d.ForeverPackIndex < 1 then d.ForeverPackIndex = 1 end
		if not d.SessionStartTime then d.SessionStartTime = os.time() end
		if not d.ClaimedPlaytimeRewards then d.ClaimedPlaytimeRewards = {} end
		if not d.ActiveExpeditions then d.ActiveExpeditions = {} end
		if d.StreakDay == nil then d.StreakDay = 0 end
		if d.LastStreakClaimDayUtc == nil then d.LastStreakClaimDayUtc = 0 end
		if d.TotalStreakDaysClaimed == nil then d.TotalStreakDaysClaimed = 0 end
		if not d.ClaimedWeeklyLoyalty then d.ClaimedWeeklyLoyalty = {} end
		if not d.UnlockedLoyaltyCosmetics then d.UnlockedLoyaltyCosmetics = {} end
		if not d.EquippedLoyaltyCosmetics then d.EquippedLoyaltyCosmetics = {} end
		if not d.LastSeenTimestamp or d.LastSeenTimestamp <= 0 then d.LastSeenTimestamp = os.time() end
		if d.NotificationOptInShown == nil then d.NotificationOptInShown = false end
		if not d.ActiveBuffs then
			d.ActiveBuffs = { LuckBoostEndTime = 0, SpeedBoostEndTime = 0, OverclockEndTime = 0, OverclockCooldownEndTime = 0, CosmicEventId = "", CosmicEventEndTime = 0, ServerSuperLuckEndTime = 0, ServerSuperLuckSponsor = "" }
		else
			if not d.ActiveBuffs.OverclockEndTime then d.ActiveBuffs.OverclockEndTime = 0 end
			if not d.ActiveBuffs.OverclockCooldownEndTime then d.ActiveBuffs.OverclockCooldownEndTime = 0 end
		end
		d.ActiveBuffs.CosmicEventId = (activeCosmicEventEndTime > os.time()) and activeCosmicEventId or ""
		d.ActiveBuffs.CosmicEventEndTime = activeCosmicEventEndTime
		d.ActiveBuffs.ServerSuperLuckEndTime = serverSuperLuckEndTime
		d.ActiveBuffs.ServerSuperLuckSponsor = serverSuperLuckSponsor
		local friendCount, friendNames = CoPlay.GetPlayerFriendInfo(player)
		d.ActiveBuffs.FriendCount = friendCount
		d.ActiveBuffs.FriendNames = friendNames
		if not d.TopTrophies then d.TopTrophies = {} end
		if not d.EquippedUids then
			d.EquippedUids = d.EquippedUid and { d.EquippedUid } or {}
		end
		d.MaxEquippedSlots = getMaxEquippedSlots(d)
		while #d.EquippedUids > d.MaxEquippedSlots do
			table.remove(d.EquippedUids)
		end
		local firstNonEmpty = ""
		for s = 1, d.MaxEquippedSlots do
			local u = d.EquippedUids[s]
			if u and u ~= "" then
				firstNonEmpty = u
				break
			end
		end
		d.EquippedUid = firstNonEmpty

		for _, invItem in ipairs(d.Inventory) do
			if invItem.Unstabilized ~= true then
				local k = invItem.Id .. ":" .. (invItem.Mutation or "Normal")
				d.Codex[k] = true
			end
		end

		local isOc = d.ActiveBuffs and d.ActiveBuffs.OverclockEndTime and (d.ActiveBuffs.OverclockEndTime > os.time())
		player:SetAttribute("IsFeverActive", d.IsFeverActive or false)
		player:SetAttribute("IsOverclockActive", not not isOc)
		d.PaidRandomRestricted = Security.IsPaidRandomRestricted(player)

		local syncPayload = buildSanitizedPlayerPayload(d, player)
		Remotes.Events.DataSyncEvent:FireClient(player, syncPayload)
	end
end

function GlobalLB.SyncThrottle.Schedule(player: Player)
	local now = os.clock()
	if now - (GlobalLB.SyncThrottle.LastSyncAt[player] or 0) >= 0.25 then
		sync(player)
		return
	end
	if GlobalLB.SyncThrottle.PendingSync[player] then return end
	GlobalLB.SyncThrottle.PendingSync[player] = true
	task.delay(0.25, function()
		if GlobalLB.SyncThrottle.PendingSync[player] and player.Parent and PlayerDataStore[player] then
			sync(player)
		end
	end)
end

local function isPlayerInQuestCinematic(player: Player): boolean
	local untilTime = activeQuestCinematicUntil[player]
	return untilTime ~= nil and os.clock() < untilTime
end

local function evaluateRetroactiveStoryQuest(player: Player?, d: PlayerData, fireTargetReached: boolean?)
	local qId = d.StoryQuestId or 1
	local qDef = QuestsLoreConfig.GetStoryQuest(qId)
	if not qDef then return end
	local oldProg = d.StoryQuestProgress or 0
	local newProg = oldProg

	if qDef.ActionType == "DiscoverDimensionTiers" then
		local targetDim = tonumber(qDef.TargetParam) or 1
		local unlockStatus = CodexConfig.CheckDimensionUnlock(targetDim, d.Codex or {})
		newProg = math.min(qDef.TargetCount, unlockStatus.BaseUnlocked)
	elseif qDef.ActionType == "ReachDimension" then
		local targetDim = tonumber(qDef.TargetParam) or qDef.TargetCount or 1
		if (d.Dimension or 1) >= targetDim then
			newProg = qDef.TargetCount
		end
	elseif qDef.ActionType == "BuyUpgrade" and qDef.TargetParam then
		local uDef = (UpgradesConfig :: any)[qDef.TargetParam]
		local maxLvl = (uDef and uDef.MaxLevel) or 45
		local curLvl = (d.Upgrades and d.Upgrades[qDef.TargetParam]) or 0
		if curLvl >= maxLvl then
			newProg = qDef.TargetCount
		end
	elseif qDef.ActionType == "UnlockDroneTier" then
		if (d.OwnedDroneTier or 1) >= qDef.TargetCount then
			newProg = qDef.TargetCount
		end
	elseif qDef.ActionType == "UpgradeDrones" then
		if (d.DroneUpgradeLevel or 0) >= (MiningConfig.MAX_DRONE_UPGRADE_LEVEL or 30) then
			newProg = qDef.TargetCount
		end
	elseif qDef.ActionType == "StartExpedition" then
		local allUnlockedBusy = true
		local anyUnlocked = false
		for chId = 1, 4 do
			local unlocked = ExpeditionsConfig.IsChamberUnlocked(chId, d)
			if unlocked then
				anyUnlocked = true
				if not (d.ActiveExpeditions and d.ActiveExpeditions[tostring(chId)]) then
					allUnlockedBusy = false
					break
				end
			end
		end
		if anyUnlocked and allUnlockedBusy then
			newProg = qDef.TargetCount
		end
	end

	if newProg > oldProg or (qDef.ActionType == "DiscoverDimensionTiers" and newProg ~= oldProg) then
		d.StoryQuestProgress = newProg
		if fireTargetReached and player and player.Parent and oldProg < qDef.TargetCount and newProg >= qDef.TargetCount then
			Remotes.Events.QuestCinematicEvent:FireClient(player, "TargetReached", qId)
		end
	end
end

local function progressQuests(player: Player, actionType: string, count: number?, param: string?)
	local d = PlayerDataStore[player]
	if not d then return end
	if isPlayerInQuestCinematic(player) then return end
	local addCount = count or 1

	-- 1. Quête d'Histoire (DiscoverDimensionTiers est calculée depuis d.Codex via evaluateRetroactiveStoryQuest, jamais incrémentée à l'aveugle)
	local qDef = QuestsLoreConfig.GetStoryQuest(d.StoryQuestId or 1)
	if qDef and qDef.ActionType == actionType and actionType ~= "DiscoverDimensionTiers" and (d.Dimension or 1) >= (qDef.DimensionRequired or 1) then
		local matchParam = (not qDef.TargetParam) or (qDef.TargetParam == param)
		if matchParam then
			local oldProg = d.StoryQuestProgress or 0
			d.StoryQuestProgress = math.min(qDef.TargetCount, oldProg + addCount)
			if oldProg < qDef.TargetCount and d.StoryQuestProgress >= qDef.TargetCount then
				Remotes.Events.QuestCinematicEvent:FireClient(player, "TargetReached", d.StoryQuestId)
			end
		end
	end
	evaluateRetroactiveStoryQuest(player, d, true)

	-- 2. Contrats Actifs
	if d.ActiveContracts then
		for _, c in ipairs(d.ActiveContracts) do
			if c and not c.Claimed and c.ActionType == actionType then
				c.Progress = math.min(c.Target, (c.Progress or 0) + addCount)
			end
		end
	end

	sync(player)
end

local function flushPendingCaseQuest(player: Player)
	local pending = pendingCaseQuests[player]
	if not pending then return end
	pendingCaseQuests[player] = nil

	local d = PlayerDataStore[player]
	if not d or not player.Parent then return end

	progressQuests(player, "OpenBox", pending.Amount, pending.BoxId)
	evaluateRetroactiveStoryQuest(player, d, true)
	sync(player)
end

export type EquippedEntry = {
	Uid: string,
	Def: BlackHolesConfig.BlackHoleDef,
	Mutation: Mutations.Mutation,
	Item: OwnedBlackHole,
}

-- RÉSOUDRE TOUS LES TROUS NOIRS ÉQUIPÉS (INDEXÉ PAR BAIE 1 À 8)
local function getEquippedBlackHoles(data: PlayerData): { [number]: EquippedEntry }
	local results: { [number]: EquippedEntry } = {}
	local maxSlots = getMaxEquippedSlots(data)
	local uids = data.EquippedUids or (data.EquippedUid and { data.EquippedUid } or {})
	local itemByUid: { [string]: OwnedBlackHole } = {}
	for _, item in ipairs(data.Inventory) do
		itemByUid[item.Uid] = item
	end

	for slotIdx = 1, maxSlots do
		local uid = uids[slotIdx]
		if uid and uid ~= "" then
			local item = itemByUid[uid]
			if item then
				local bh = BlackHolesConfig.GetBlackHoleById(item.Id)
				local mut = Mutations.GetMutationById(item.Mutation) or Mutations.GetMutationById("Normal")
				if bh and mut then
					results[slotIdx] = {
						Uid = uid,
						Def = bh,
						Mutation = mut,
						Item = item,
					}
				end
			end
		end
	end

	return results
end

-- RÉSOUDRE LE TROU NOIR ÉQUIPÉ PRINCIPAL
local function getEquippedBlackHole(data: PlayerData): (BlackHolesConfig.BlackHoleDef?, Mutations.Mutation?)
	local all = getEquippedBlackHoles(data)
	for slotIdx = 1, 8 do
		if all[slotIdx] then
			return all[slotIdx].Def, all[slotIdx].Mutation
		end
	end
	return nil, nil
end

-- CALCUL DU DÉBIT (CADENCE D'ÉJECTION)
local function getEffectiveSpeed(data: PlayerData): number
	local equipped = getEquippedBlackHoles(data)
	local bestInterval = 3.00

	for _, eq in pairs(equipped) do
		local baseInterval = eq.Def and eq.Def.SpawnInterval or 3.00
		local speedDiv = eq.Mutation and eq.Mutation.SpeedDivisor or 1.0
		local effectiveInt = math.max(0.05, baseInterval / speedDiv)
		if effectiveInt < bestInterval then
			bestInterval = effectiveInt
		end
	end

	local upgradeLvl = (data.Upgrades and (data.Upgrades.PullFrequency or data.Upgrades.SpawnSpeed)) or 0
	-- Bonus Jalon Codex 110/270 (+15% Cycle Frequency / Vitesse sur le diviseur asymptotique)
	local speedDivisorBonus = (data.ClaimedMilestones and (data.ClaimedMilestones["110"] or data.ClaimedMilestones[110])) and 0.15 or 0.0

	local milestoneMult = 1.12 ^ math.floor(upgradeLvl / 9)
	local finalSpeed = math.max(0.05, bestInterval / (((1.0 + (upgradeLvl * 0.07)) * milestoneMult) + speedDivisorBonus))

	-- Bonus Potion d'Hyper-Vitesse (-50% cooldown)
	if data.ActiveBuffs and (data.ActiveBuffs.SpeedBoostEndTime > os.time()) then
		finalSpeed = math.max(0.05, finalSpeed * 0.5)
	end
	-- Bonus Surcharge Manuelle (+25% vitesse = cycle divisé par 1.25)
	if data.ActiveBuffs and data.ActiveBuffs.OverclockEndTime and (data.ActiveBuffs.OverclockEndTime > os.time()) then
		finalSpeed = math.max(0.05, finalSpeed / 1.25)
	end
	-- Bonus Événement Cosmique Onde Zéro-G (+20% vitesse)
	if (activeCosmicEventEndTime > os.time()) and (activeCosmicEventId == "LowGravity") then
		finalSpeed = math.max(0.05, finalSpeed / 1.20)
	end

	if data.IsFeverActive then
		return math.max(0.05, finalSpeed / 2.8)
	end
	return finalSpeed
end

-- CALCUL DE LA LUCK DES OBJETS (ITEM LUCK)
local function getEffectiveLuck(data: PlayerData): number
	local equipped = getEquippedBlackHoles(data)
	local totalLuckMult = 0

	for _, eq in pairs(equipped) do
		local bhLuckMult = eq.Def and eq.Def.ItemLuckMultiplier or 1.0
		local mutValMult = eq.Mutation and eq.Mutation.ValueMultiplier or 1.0
		totalLuckMult += (bhLuckMult * mutValMult)
	end
	if totalLuckMult <= 0 then totalLuckMult = 1.0 end

	local upgradeLvl = (data.Upgrades and (data.Upgrades.AnomalyLuck or data.Upgrades.SpatialDistortion or data.Upgrades.Luck)) or 0
	local milestoneLuckMultTier = 1.12 ^ math.floor(upgradeLvl / 9)
	local baseLuck = (1 + (upgradeLvl * 0.06)) * milestoneLuckMultTier

	-- Bonus permanent conféré par le Codex des Singularités (+1% par entrée découverte)
	local codexCount = 0
	if data.Codex then
		for _ in pairs(data.Codex) do
			codexCount += 1
		end
	end
	local codexBonus = 1.0 + (codexCount * 0.01)

	-- Bonus Jalon Codex 65/270 (+15% Base Luck permanent)
	local milestoneLuckMult = (data.ClaimedMilestones and (data.ClaimedMilestones["65"] or data.ClaimedMilestones[65])) and 1.15 or 1.0

	local finalLuck = baseLuck * totalLuckMult * codexBonus * milestoneLuckMult

	-- Bonus Potion de Chance Cosmique (Luck x2)
	if data.ActiveBuffs and (data.ActiveBuffs.LuckBoostEndTime > os.time()) then
		finalLuck *= 2.0
	end
	-- Bonus Événement Cosmique Éruption Solaire (+25% Luck)
	if (activeCosmicEventEndTime > os.time()) and (activeCosmicEventId == "SolarFlare") then
		finalLuck *= 1.25
	end

	finalLuck *= AscensionConfig.GetUniverseMutationLuckMultiplier(data.Universe)
	local friendCount = (data.ActiveBuffs and tonumber(data.ActiveBuffs.FriendCount)) or 0
	finalLuck *= CoPlay.Config.GetLuckMultiplier(friendCount)
	return finalLuck
end

-- CALCUL DU MULTIPLICATEUR DU BROYEUR (VALEUR DES DÉBRIS)
local function getEffectiveCrusherMultiplier(data: PlayerData): number
	local equipped = getEquippedBlackHoles(data)
	local totalBhMult = 0

	for _, eq in pairs(equipped) do
		local bhValueMult = eq.Def and eq.Def.DropValueMultiplier or 1.0
		local mutValMult = eq.Mutation and eq.Mutation.ValueMultiplier or 1.0

		-- Mécanique de « Masse Critique » (Soft-Cap) : Gravité Résistante divisant par 10 l'efficacité par dimension antérieure
		local originBox = eq.Def and eq.Def.OriginBoxId or "C1_Scrap"
		local originDim = tonumber(string.match(originBox, "%d+")) or 1
		local resGravity = DimensionsConfig.GetResistantGravityMultiplier(data.Dimension or 1, originDim)

		totalBhMult += (bhValueMult * mutValMult * resGravity)
	end
	if totalBhMult <= 0 then totalBhMult = 1.0 end

	-- Bonus Jalon Codex 10/270 (+5%) et 30/270 (+10%) permanent Broyeur
	local milestoneCrusherMult = 1.0
	if data.ClaimedMilestones then
		if data.ClaimedMilestones["10"] or data.ClaimedMilestones[10] then
			milestoneCrusherMult += 0.05
		end
		if data.ClaimedMilestones["30"] or data.ClaimedMilestones[30] then
			milestoneCrusherMult += 0.10
		end
	end

	-- Bonus Piédestaux Flex (+5% par piédestal actif, jusqu'à +15%)
	local flexTrophyCount = (data.TopTrophies and #data.TopTrophies) or 0
	local flexMult = 1.0 + (math.clamp(flexTrophyCount, 0, 3) * 0.05)

	local friendCount = (data.ActiveBuffs and tonumber(data.ActiveBuffs.FriendCount)) or 0
	local friendGpmMult = CoPlay.Config.GetGpmMultiplier(friendCount)

	return totalBhMult * milestoneCrusherMult * flexMult * friendGpmMult
end

local function getPrestigeMultiplier(data: PlayerData): number
	local dimDef = DimensionsConfig.GetDimensionById(data.Dimension)
	local dimMult = dimDef and dimDef.ValueMultiplier or 1
	local universeMult = AscensionConfig.GetUniverseGpmMultiplier(data.Universe)
	-- Bonus Jalon Codex 240/270 (x1.50 final permanent Cash multiplier)
	local codexFinalCashMult = (data.ClaimedMilestones and (data.ClaimedMilestones["240"] or data.ClaimedMilestones[240])) and 1.50 or 1.0
	return dimMult * universeMult * codexFinalCashMult
end

-- CALCUL UNIFIÉ DU GPM TOTAL (GOLD PER MINUTE) ET DU CPS DU JOUEUR
local function calculatePlayerTotalGPM(data: PlayerData): (number, number)
	local equipped = getEquippedBlackHoles(data)
	local equippedGpmSum = 0

	local currentDim = data.Dimension or 1

	for slotIdx, eq in pairs(equipped) do
		local bh = eq.Def
		local mut = eq.Mutation
		local item = eq.Item
		if bh and mut and item then
			local originBox = bh.OriginBoxId or "C1_Scrap"
			local originDim = tonumber(string.match(originBox, "%d+")) or 1
			local dimDiff = math.max(0, currentDim - originDim)
			local resGravity = DimensionsConfig.GetResistantGravityMultiplier(currentDim, originDim)

			local _, effGPM = BlackHolesConfig.CalculateBlackHoleGPM(item, data)
			local slotLvl = (data.BaySlotLevels and (data.BaySlotLevels[tostring(slotIdx)] or data.BaySlotLevels[slotIdx])) or 0
			local slotMult = (slotLvl >= 2 and 2.0) or (slotLvl == 1 and 1.5) or 1.0
			equippedGpmSum += (effGPM * resGravity * slotMult)
		end
	end
	if data.HasVipBays or (data.OwnedPasses and data.OwnedPasses.OmegaBays) then
		equippedGpmSum *= 1.25
	end

	local dimDef = DimensionsConfig.GetDimensionById(data.Dimension or 1)
	local mDimension = (dimDef and dimDef.ValueMultiplier) or 1
	mDimension *= AscensionConfig.GetUniverseGpmMultiplier(data.Universe)

	local mCodex = 1.0
	if data.ClaimedMilestones then
		if data.ClaimedMilestones["10"] or data.ClaimedMilestones[10] then
			mCodex += 0.05
		end
		if data.ClaimedMilestones["30"] or data.ClaimedMilestones[30] then
			mCodex += 0.10
		end
		if data.ClaimedMilestones["240"] or data.ClaimedMilestones[240] then
			mCodex *= 1.50
		end
	end

	local flexTrophyCount = (data.TopTrophies and #data.TopTrophies) or 0
	local mPedestals = 1.0 + (math.clamp(flexTrophyCount, 0, 3) * 0.05)

	local mFever = data.IsFeverActive and 2.5 or 1.0

	local friendCount = (data.ActiveBuffs and tonumber(data.ActiveBuffs.FriendCount)) or 0
	local mFriends = CoPlay.Config.GetGpmMultiplier(friendCount)

	local totalGPM = math.floor(equippedGpmSum * mDimension * mCodex * mPedestals * mFever * mFriends)
	local cps = totalGPM / 60
	return totalGPM, cps
end

local function calculatePlayerCPS(data: PlayerData): number
	local _, cps = calculatePlayerTotalGPM(data)
	return math.max(1, math.floor(cps))
end

-- =========================================================================
-- PILIER 4 : 3 CLASSEMENTS GLOBAUX (OrderedDataStore + CACHE + FUSION TEMPS RÉEL)
-- =========================================================================
do
	local function countCodexEntries(codexMap: { [string]: boolean }?): number
		local c = 0
		if codexMap then
			for _, v in pairs(codexMap) do
				if v then
					c += 1
				end
			end
		end
		return c
	end

	local function resolvePlayerName(userId: number): string
		if userId <= 0 then
			return "Pilote #" .. tostring(userId)
		end
		local online = Players:GetPlayerByUserId(userId)
		if online then
			local dn = online.DisplayName or online.Name
			GlobalLB.UsernameCache[userId] = dn
			return dn
		end
		if GlobalLB.UsernameCache[userId] then
			return GlobalLB.UsernameCache[userId]
		end
		local ok, fetched = pcall(function()
			return Players:GetNameFromUserIdAsync(userId)
		end)
		if ok and typeof(fetched) == "string" and fetched ~= "" then
			GlobalLB.UsernameCache[userId] = fetched
			return fetched
		end
		return "Pilote #" .. tostring(userId)
	end

	GlobalLB.Publish = function(player: Player, force: boolean?, dataSnapshot: PlayerData?)
		local d = dataSnapshot or PlayerDataStore[player]
		if not d then return end
		if not isDataStoreOperational then return end
		if player.UserId <= 0 then return end

		local now = os.clock()
		local pub = GlobalLB.PlayerPublished[player]
		if not pub then
			pub = { Power = nil, Codex = nil, Explorer = nil, LastPublishAt = -90 }
			GlobalLB.PlayerPublished[player] = pub
		end
		if not force and (now - pub.LastPublishAt) < 90 then
			return
		end

		local gpm, _ = calculatePlayerTotalGPM(d)
		local codexCount = countCodexEntries(d.Codex)
		local universe = AscensionConfig.ClampUniverse(d.Universe)
		local totalRolls = math.max(0, math.floor(d.TotalRolls or 0))

		local scores = {
			Power = AscensionConfig.EncodePowerScore(gpm),
			Codex = AscensionConfig.EncodeCodexScore(codexCount, universe),
			Explorer = AscensionConfig.EncodeExplorerScore(universe, totalRolls),
		}

		local publishedAny = false
		for _, kind in ipairs({ "Power", "Codex", "Explorer" }) do
			local newScore = scores[kind]
			local prevScore = pub[kind]
			if prevScore == nil or newScore > prevScore then
				local store = GlobalLB.Stores[kind]
				if store then
					local setOk = pcall(function()
						store:SetAsync(tostring(player.UserId), newScore)
					end)
					if setOk then
						pub[kind] = newScore
						publishedAny = true
					end
				end
			end
		end
		if publishedAny or force then
			pub.LastPublishAt = now
		end
	end

	GlobalLB.RefreshFromCloud = function()
		if not isDataStoreOperational then return end
		GlobalLB.LastCloudFetchAt = os.clock()

		for _, kind in ipairs({ "Power", "Codex", "Explorer" }) do
			local store = GlobalLB.Stores[kind]
			if store then
				local ok, pages = pcall(function()
					return store:GetSortedAsync(false, 8)
				end)
				if ok and pages then
					local list: { { UserId: number, Name: string, Score: number } } = {}
					local pageOk, page = pcall(function()
						return pages:GetCurrentPage()
					end)
					if pageOk and typeof(page) == "table" then
						for _, entry in ipairs(page) do
							local uid = tonumber(entry.key) or 0
							local val = tonumber(entry.value) or 0
							if uid > 0 then
								table.insert(list, {
									UserId = uid,
									Name = resolvePlayerName(uid),
									Score = val,
								})
							end
						end
					end
					GlobalLB.CloudCache[kind] = list
				end
			end
		end
	end

	GlobalLB.Seed = function()
		local powerMock = {
			{ Name = "NovaPrime", Universe = 5, GPM = 8.5e18 },
			{ Name = "AetherKing", Universe = 4, GPM = 1.2e17 },
			{ Name = "ChronosX", Universe = 3, GPM = 4.6e15 },
			{ Name = "LyraVoid", Universe = 2, GPM = 9.2e13 },
			{ Name = "OrionStar", Universe = 2, GPM = 3.1e12 },
			{ Name = "VegaPulse", Universe = 1, GPM = 8.4e10 },
			{ Name = "SolarisFR", Universe = 1, GPM = 4.2e9 },
			{ Name = "QuasarKid", Universe = 1, GPM = 1.2e8 },
		}
		local codexMock = {
			{ Name = "ArchivisteZ", Universe = 5, Codex = 1340 },
			{ Name = "NovaPrime", Universe = 5, Codex = 1285 },
			{ Name = "ChronosX", Universe = 3, Codex = 1120 },
			{ Name = "LyraVoid", Universe = 2, Codex = 960 },
			{ Name = "AetherKing", Universe = 4, Codex = 845 },
			{ Name = "VegaPulse", Universe = 1, Codex = 610 },
			{ Name = "OrionStar", Universe = 2, Codex = 480 },
			{ Name = "SolarisFR", Universe = 1, Codex = 315 },
		}
		local explorerMock = {
			{ Name = "NovaPrime", Universe = 5, Rolls = 482000 },
			{ Name = "AetherKing", Universe = 4, Rolls = 391500 },
			{ Name = "ArchivisteZ", Universe = 4, Rolls = 215000 },
			{ Name = "ChronosX", Universe = 3, Rolls = 184200 },
			{ Name = "LyraVoid", Universe = 2, Rolls = 142000 },
			{ Name = "OrionStar", Universe = 2, Rolls = 98500 },
			{ Name = "VegaPulse", Universe = 1, Rolls = 65400 },
			{ Name = "QuasarKid", Universe = 1, Rolls = 28900 },
		}

		GlobalLB.SeededEntries.Power = {}
		for i, m in ipairs(powerMock) do
			table.insert(GlobalLB.SeededEntries.Power, {
				UserId = -100 - i,
				Name = m.Name,
				Score = AscensionConfig.EncodePowerScore(m.GPM),
				Universe = m.Universe,
			})
		end

		GlobalLB.SeededEntries.Codex = {}
		for i, m in ipairs(codexMock) do
			table.insert(GlobalLB.SeededEntries.Codex, {
				UserId = -200 - i,
				Name = m.Name,
				Score = AscensionConfig.EncodeCodexScore(m.Codex, m.Universe),
				Universe = m.Universe,
			})
		end

		GlobalLB.SeededEntries.Explorer = {}
		for i, m in ipairs(explorerMock) do
			table.insert(GlobalLB.SeededEntries.Explorer, {
				UserId = -300 - i,
				Name = m.Name,
				Score = AscensionConfig.EncodeExplorerScore(m.Universe, m.Rolls),
				Universe = m.Universe,
			})
		end
	end

	GlobalLB.UpdateBoards = function(plaza: Model)
		local totalCodexMax = CodexConfig.GetTotalEntriesCount()
		local isCloudMode = isDataStoreOperational

		local function buildMergedTop8(kind: string): { { Name: string, Score: number, Universe: number } }
			local byKey: { [string]: { Name: string, Score: number, Universe: number } } = {}

			local function upsert(key: string, name: string, score: number, universe: number, takeMax: boolean)
				local existing = byKey[key]
				if not existing then
					byKey[key] = { Name = name, Score = score, Universe = universe }
				elseif takeMax then
					if score > existing.Score then
						existing.Score = score
						existing.Name = name
						existing.Universe = math.max(existing.Universe or 1, universe)
					elseif universe > (existing.Universe or 1) then
						existing.Universe = universe
						existing.Name = name
					end
				else
					existing.Score = score
					existing.Name = name
					existing.Universe = universe
				end
			end

			for _, c in ipairs(GlobalLB.CloudCache[kind] or {}) do
				local key = "U_" .. tostring(c.UserId)
				upsert(key, c.Name, c.Score, 1, true)
			end

			for _, s in ipairs(GlobalLB.SeededEntries[kind] or {}) do
				local key = "S_" .. tostring(s.UserId)
				upsert(key, s.Name, s.Score, s.Universe or 1, true)
			end

			for _, p in ipairs(Players:GetPlayers()) do
				local d = PlayerDataStore[p]
				if d then
					local u = AscensionConfig.ClampUniverse(d.Universe)
					local pName = p.DisplayName or p.Name
					local score = 0
					if kind == "Power" then
						local gpm, _ = calculatePlayerTotalGPM(d)
						score = AscensionConfig.EncodePowerScore(gpm)
					elseif kind == "Codex" then
						score = AscensionConfig.EncodeCodexScore(countCodexEntries(d.Codex), u)
					else
						score = AscensionConfig.EncodeExplorerScore(u, d.TotalRolls or 0)
					end
					local key = (p.UserId > 0) and ("U_" .. tostring(p.UserId)) or ("L_" .. p.Name)
					upsert(key, pName, score, u, kind == "Power")
				end
			end

			local list = {}
			for _, v in pairs(byKey) do
				table.insert(list, v)
			end
			table.sort(list, function(a, b)
				if a.Score == b.Score then
					return a.Name < b.Name
				end
				return a.Score > b.Score
			end)
			local top8 = {}
			for i = 1, math.min(8, #list) do
				table.insert(top8, list[i])
			end
			return top8
		end

		local boardConfigs = {
			{ Kind = "Power", BoardName = "GlobalLeaderboard_Power" },
			{ Kind = "Codex", BoardName = "GlobalLeaderboard_Codex" },
			{ Kind = "Explorer", BoardName = "GlobalLeaderboard_Explorer" },
		}

		for _, cfg in ipairs(boardConfigs) do
			local board = plaza:FindFirstChild(cfg.BoardName)
			local sGui = board and board:FindFirstChild("BoardGui")
			local rowsLbl = sGui and sGui:FindFirstChild("RowsLabel", true) :: TextLabel?
			local statusLbl = sGui and sGui:FindFirstChild("StatusLabel", true) :: TextLabel?
			if statusLbl then
				local hasSeed = #(GlobalLB.SeededEntries[cfg.Kind] or {}) > 0
				if isCloudMode and not hasSeed then
					statusLbl.Text = "🌐 MONDIAL TOP 8 • CLOUD TEMPS RÉEL"
					statusLbl.TextColor3 = Color3.fromRGB(0, 255, 170)
				elseif hasSeed then
					statusLbl.Text = "🧪 TOP 8 MONDIAL (APERÇU STUDIO)"
					statusLbl.TextColor3 = Color3.fromRGB(255, 215, 0)
				else
					statusLbl.Text = "🏠 MODE HORS-LIGNE • FUSION LOCALE"
					statusLbl.TextColor3 = Color3.fromRGB(160, 210, 255)
				end
			end
			if rowsLbl then
				local top8 = buildMergedTop8(cfg.Kind)
				local lines = {}
				for i, entry in ipairs(top8) do
					local medal = (i == 1 and "🥇") or (i == 2 and "🥈") or (i == 3 and "🥉") or string.format("#%d", i)
					local cleanName = string.sub(entry.Name, 1, 14)
					if cfg.Kind == "Power" then
						local decodedGpm = AscensionConfig.DecodePowerScore(entry.Score)
						local uTag = ((entry.Universe or 1) >= 2) and string.format("[U-%s] ", AscensionConfig.FormatRoman(entry.Universe)) or ""
						table.insert(lines, string.format("%s %s%s • $%s/m", medal, uTag, cleanName, NumberFormatter.Format(decodedGpm)))
					elseif cfg.Kind == "Codex" then
						local cCount, u = AscensionConfig.DecodeCodexScore(entry.Score)
						local uTag = (u >= 2) and string.format("[U-%s] ", AscensionConfig.FormatRoman(u)) or ""
						table.insert(lines, string.format("%s %s%s • %d/%d", medal, uTag, cleanName, cCount, totalCodexMax))
					else
						local u, rolls = AscensionConfig.DecodeExplorerScore(entry.Score)
						table.insert(lines, string.format("%s [U-%s] %s • %s rolls", medal, AscensionConfig.FormatRoman(u), cleanName, NumberFormatter.Format(rolls)))
					end
				end
				rowsLbl.Text = (#lines > 0) and table.concat(lines, "\n") or "En attente de scores..."
			end
		end
	end
end

-- TROUVER LE COFFRE LE PLUS ÉLEVÉ DÉBLOQUÉ PAR LE JOUEUR
local function getPlayerHighestUnlockedBox(data: PlayerData): BlackHolesConfig.RollBoxDef
	local currentDim = data.Dimension or 1
	local dimDef = DimensionsConfig.GetDimensionById(currentDim)
	local targetBoxId = (dimDef and dimDef.BoxId) or "C1_Scrap"
	local box = BlackHolesConfig.GetRollBox(targetBoxId)
	if not box then
		box = BlackHolesConfig.GetRollBox("C1_Scrap")
	end
	return box or BlackHolesConfig.GetRollBoxes()["C1_Scrap"]
end

-- HANDLER ACTIVATION SURCHARGE MANUELLE (CONSOLE 3D - ÉTAPE 3)
local getPlayerStation: (Player) -> Model?
local function handleActivateOverclock(player: Player): (boolean, string)
	if not Security.IsSessionReady(player) or not Security.CheckRateLimit(player, "Overclock", 4, 1) then
		return false, "Action trop rapide ou profil en cours de chargement"
	end
	local d = PlayerDataStore[player]
	if not d then return false, "Profil introuvable" end

	local station = getPlayerStation(player)
	local consoleObj = station and station:FindFirstChild("OverclockConsole")
	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if consoleObj and hrp then
		local consolePart = consoleObj:FindFirstChild("OverclockCoil") or consoleObj:FindFirstChild("ConsoleBase") or (consoleObj:IsA("Model") and consoleObj.PrimaryPart)
		local consolePos = if consolePart and consolePart:IsA("BasePart")
			then consolePart.Position
			elseif consoleObj:IsA("Model") then consoleObj:GetPivot().Position
			elseif consoleObj:IsA("BasePart") then consoleObj.Position
			else nil
		if consolePos and (hrp.Position - consolePos).Magnitude > 32 then
			return false, "Approchez-vous de la Console Overclock !"
		end
	elseif not hrp then
		return false, "Personnage introuvable"
	end

	local now = os.time()
	if not d.ActiveBuffs then
		d.ActiveBuffs = { LuckBoostEndTime = 0, SpeedBoostEndTime = 0, OverclockEndTime = 0, OverclockCooldownEndTime = 0 }
	end

	local cd = d.ActiveBuffs.OverclockCooldownEndTime or 0
	if cd > now then
		local rem = cd - now
		return false, string.format("Bobines en refroidissement (%ds)", rem)
	end

	d.ActiveBuffs.OverclockEndTime = now + 25
	d.ActiveBuffs.OverclockCooldownEndTime = now + 45
	progressQuests(player, "TriggerOverclock", 1)
	sync(player)

	return true, "⚡ SURCHARGE ACTIVÉE (+25% Vitesse pendant 25s) !"
end

Remotes.Functions.ActivateOverclockFunction.OnServerInvoke = handleActivateOverclock

-- SYSTÈME MULTI-PLOTS HEXAGONAL (6 STATIONS À R=90) + PLAZA CENTRALE (R=52)
local PLOT_DEFS = {
	{ Index = 1, Name = "CosmicStation", Offset = Vector3.new(0, 0, -90), RotY = 0 },
	{ Index = 2, Name = "CosmicStation_2", Offset = Vector3.new(-77.94, 0, -45), RotY = math.rad(60) },
	{ Index = 3, Name = "CosmicStation_3", Offset = Vector3.new(-77.94, 0, 45), RotY = math.rad(120) },
	{ Index = 4, Name = "CosmicStation_4", Offset = Vector3.new(0, 0, 90), RotY = math.pi },
	{ Index = 5, Name = "CosmicStation_5", Offset = Vector3.new(77.94, 0, 45), RotY = math.rad(240) },
	{ Index = 6, Name = "CosmicStation_6", Offset = Vector3.new(77.94, 0, -45), RotY = math.rad(300) },
}
local PlotModels: { [number]: Model } = {}
local PlotOwners: { [number]: Player? } = {}
local PlayerPlotIndex: { [Player]: number } = {}

local crystalCollectorCallbacks: { [BasePart]: (Player, boolean?) -> () } = {}

-- BINDING DU RAMASSAGE D'UN CRISTAL (UTILISÉ POUR CEUX EN PLACE ET LES NOUVEAUX)
local function bindPickupEvents(crystal: BasePart)
	local pickupType = crystal:GetAttribute("PickupType") or "EnergyCrystal"
	local prompt = crystal:FindFirstChildOfClass("ProximityPrompt")

	local isCollected = false
	local function collect(player: Player, isAutoCollected: boolean?)
		if isCollected then return end
		if not isAutoCollected then
			local char = player.Character
			local hrp = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
			if not hrp or (hrp.Position - crystal.Position).Magnitude > 28 then
				return
			end
		end
		for plotIdx, plotStation in pairs(PlotModels) do
			if crystal:IsDescendantOf(plotStation) then
				if PlotOwners[plotIdx] ~= player then
					return
				end
				break
			end
		end
		isCollected = true
		crystalCollectorCallbacks[crystal] = nil

		local d = PlayerDataStore[player]
		if not d then
			crystal:Destroy()
			return
		end

		local _, cps = calculatePlayerTotalGPM(d)
		local cashGained = 0
		local feverGained = 0
		local shardsGained = 0
		local crystalsGained = 1

		if pickupType == "PrismaticCore" then
			cashGained = math.max(50, math.floor(cps * 22))
			feverGained = 18
			shardsGained = 3
			crystalsGained = 5
			d.QuantumShards = (d.QuantumShards or 0) + 3
		elseif pickupType == "GoldenFragment" then
			cashGained = math.max(20, math.floor(cps * 11))
			feverGained = 9
			shardsGained = 1
			crystalsGained = 2
			d.QuantumShards = (d.QuantumShards or 0) + 1
		else
			cashGained = math.max(8, math.floor(cps * 4.5))
			feverGained = 5
			crystalsGained = 1
		end

		local condLvl = (d.Upgrades and d.Upgrades.CrystalCondenser) or 0
		crystalsGained += math.floor(condLvl / 9)

		local nowSec = os.time()
		local hasIntensity = hasEffectivePass(player, d, "CrystalIntensityPass")
			or ((d.CrystalStormEndTime or 0) > nowSec)
			or (serverCrystalStormEndTime > nowSec)
			or (serverSuperLuckEndTime > nowSec)
		if hasIntensity then
			crystalsGained *= 2
		end
		if hasEffectivePass(player, d, "AuraEventHorizon") then
			crystalsGained += 1
		end
		if player.MembershipType == Enum.MembershipType.Premium then
			crystalsGained = math.ceil(crystalsGained * 1.25)
		end
		crystalsGained = CoPlay.ApplyCrystalBonus(player, crystalsGained)

		d.Credits += cashGained
		d.PackCrystals = (d.PackCrystals or 0) + crystalsGained
		d.BattlePassXP = (d.BattlePassXP or 0) + (pickupType == "PrismaticCore" and 12 or (pickupType == "GoldenFragment" and 5 or 2))

		-- Progression Fever
		if not d.IsFeverActive then
			d.FeverMeter = math.min(100, (d.FeverMeter or 0) + feverGained)
			if d.FeverMeter >= 100 then
				d.IsFeverActive = true
				progressQuests(player, "TriggerFever", 1)
				local feverLvl = (d.Upgrades and (d.Upgrades.FeverOvercharge or d.Upgrades.EnergyOvercharge or d.Upgrades.FeverDuration)) or 0
				local dur = UpgradesConfig.FeverOvercharge.GetEffect(feverLvl)
				Remotes.Events.FeverStateChangedEvent:FireClient(player, true, dur)
				task.delay(dur, function()
					if d then
						d.IsFeverActive = false
						d.FeverMeter = 0
						Remotes.Events.FeverStateChangedEvent:FireClient(player, false, 0)
						sync(player)
					end
				end)
			end
		end

		progressQuests(player, "CollectPickups", 1)
		sync(player)

		Remotes.Events.FieldPickupCollectedEvent:FireClient(player, {
			Position = crystal.Position,
			PickupType = pickupType,
			Cash = cashGained,
			Fever = feverGained,
			Shards = shardsGained,
			Crystals = crystalsGained,
			TotalCrystals = d.PackCrystals,
			AutoCollected = not not isAutoCollected,
		})

		crystal:Destroy()
	end

	crystalCollectorCallbacks[crystal] = collect
	crystal.Destroying:Connect(function()
		crystalCollectorCallbacks[crystal] = nil
	end)

	if prompt then
		prompt.Triggered:Connect(function(p)
			collect(p, false)
		end)
	end

	crystal.Touched:Connect(function(hit)
		local char = hit.Parent
		if char then
			local player = Players:GetPlayerFromCharacter(char)
			if player then
				collect(player)
			end
		end
	end)

	task.delay(60, function()
		if crystal and crystal.Parent then
			crystal:Destroy()
		end
	end)
end

local grantMonetizationProduct: (Player, string, any?) -> (boolean, string)

getPlayerStation = function(player: Player): Model?
	local idx = PlayerPlotIndex[player]
	if idx and PlotModels[idx] then
		return PlotModels[idx]
	end
	return nil
end

local function attachTrellisMesh(part: BasePart, meshName: string, scale: Vector3?, vertexColor: Vector3?, offset: Vector3?): SpecialMesh
	local existing = part:FindFirstChildOfClass("SpecialMesh")
	if existing then existing:Destroy() end
	local assetMap = require(CosmicConfig:WaitForChild("TrellisAssetMap")) :: any
	local effScale = scale or Vector3.new(1, 1, 1)
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.FileMesh
	mesh.MeshId = assetMap.Resolve(meshName .. ".mesh")
	mesh.TextureId = assetMap.Resolve(meshName .. "_tex.png")
	mesh.Scale = effScale
	if vertexColor then
		mesh.VertexColor = vertexColor
	end
	local finalOffset = (offset or Vector3.zero) + assetMap.GetCenterOffset(meshName .. ".mesh", effScale)
	if finalOffset ~= Vector3.zero then
		mesh.Offset = finalOffset
	end
	mesh.Parent = part
	return mesh
end

local function ensureOwnerSign(station: Model, baseCF: CFrame)
	local arch = station:FindFirstChild("OwnerArchMesh") :: BasePart?
	local archCF = baseCF * CFrame.new(0, 0.5, 29.5) * CFrame.Angles(0, math.pi, 0)
	if not arch then
		arch = Instance.new("Part")
		arch.Name = "OwnerArchMesh"
		arch.Size = Vector3.new(19.0, 14.6, 5.2)
		arch.Anchored = true
		arch.CanCollide = false
		arch.Parent = station
	end
	arch.CFrame = archCF
	attachTrellisMesh(arch, "owner_sign_arch_v2", Vector3.new(2.35, 2.25, 1.25))

	-- Colliders solides sur les piliers gauche/droite + linteau haut (couloir central libre)
	local archColliders = {
		{ Name = "OwnerArchCollider_Left", Size = Vector3.new(6.2, 12.8, 4.2), Offset = Vector3.new(-6.0, 6.4, 0) },
		{ Name = "OwnerArchCollider_Right", Size = Vector3.new(6.2, 12.8, 4.2), Offset = Vector3.new(6.0, 6.4, 0) },
		{ Name = "OwnerArchCollider_Top", Size = Vector3.new(18.8, 4.4, 4.2), Offset = Vector3.new(0, 12.4, 0) },
	}
	for _, ac in ipairs(archColliders) do
		local col = station:FindFirstChild(ac.Name) :: BasePart?
		if not col then
			col = Instance.new("Part")
			col.Name = ac.Name
			col.Anchored = true
			col.CanCollide = true
			col.CanQuery = false
			col.CanTouch = false
			col.Transparency = 1
			col.Parent = station
		end
		col.Size = ac.Size
		col.CFrame = archCF * CFrame.new(ac.Offset)
	end

	-- Écran intégré sur l'arche (face avant surplombante tournée vers le pont/Plaza)
	local screen = station:FindFirstChild("OwnerScreenPlate") :: BasePart?
	if not screen then
		screen = Instance.new("Part")
		screen.Name = "OwnerScreenPlate"
		screen.Anchored = true
		screen.CanCollide = false
		screen.Material = Enum.Material.SmoothPlastic
		screen.Color = Color3.fromRGB(16, 20, 28)
		screen.Parent = station

		local sGui = Instance.new("SurfaceGui")
		sGui.Name = "OwnerSurfaceGui"
		sGui.Face = Enum.NormalId.Front
		sGui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
		sGui.CanvasSize = Vector2.new(640, 220)
		sGui.LightInfluence = 0.1
		sGui.Parent = screen

		local sLbl = Instance.new("TextLabel")
		sLbl.Name = "SignText"
		sLbl.Size = UDim2.new(1, 0, 1, 0)
		sLbl.BackgroundColor3 = Color3.fromRGB(16, 20, 28)
		sLbl.Font = Enum.Font.Bangers
		sLbl.Text = "🛰️ STATION LIBRE"
		sLbl.TextColor3 = Color3.fromRGB(255, 215, 0)
		sLbl.TextScaled = true
		sLbl.TextWrapped = true
		sLbl.Parent = sGui
	end
	screen.Size = Vector3.new(9.8, 3.3, 0.16)
	screen.CFrame = archCF * CFrame.new(0, 12.15, -1.25)

	if station:FindFirstChild("OwnerSignPart") then return end
	local signPart = Instance.new("Part")
	signPart.Name = "OwnerSignPart"
	signPart.Size = Vector3.new(1, 1, 1)
	signPart.Transparency = 1
	signPart.CanCollide = false
	signPart.Anchored = true
	signPart.CFrame = baseCF * CFrame.new(0, 16.5, 29.5)
	signPart.Parent = station

	local bb = Instance.new("BillboardGui")
	bb.Name = "OwnerSignGui"
	bb.Size = UDim2.new(0, 300, 0, 44)
	bb.AlwaysOnTop = false
	bb.MaxDistance = 55
	bb.Adornee = signPart
	bb.Parent = signPart

	local lbl = Instance.new("TextLabel")
	lbl.Name = "SignText"
	lbl.Size = UDim2.new(1, 0, 1, 0)
	lbl.BackgroundColor3 = Color3.fromRGB(16, 10, 30)
	lbl.BackgroundTransparency = 0.25
	lbl.Font = Enum.Font.Bangers
	lbl.Text = "🛰️ STATION LIBRE"
	lbl.TextColor3 = Color3.fromRGB(255, 215, 0)
	lbl.TextSize = 18
	lbl.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
	lbl.TextStrokeTransparency = 0.2
	lbl.Parent = bb
	local corner = Instance.new("UICorner", lbl)
	corner.CornerRadius = UDim.new(0, 8)
end

local function updateOwnerSign(player: Player)
	local station = getPlayerStation(player)
	if not station then return end
	local signPart = station:FindFirstChild("OwnerSignPart")
	local bb = signPart and signPart:FindFirstChild("OwnerSignGui")
	local lbl = bb and bb:FindFirstChild("SignText") :: TextLabel?
	local screenPlate = station:FindFirstChild("OwnerScreenPlate")
	local sGui = screenPlate and screenPlate:FindFirstChild("OwnerSurfaceGui")
	local sLbl = sGui and sGui:FindFirstChild("SignText") :: TextLabel?
	local d = PlayerDataStore[player]
	if d then
		local gpm, _ = calculatePlayerTotalGPM(d)
		local vipTag = (d.HasVipBays or (d.OwnedPasses and d.OwnedPasses.OmegaBays)) and " [👑 VIP]" or ""
		local txt = string.format("👑 STATION DE %s%s • ⚡ $%s/m", string.upper(player.DisplayName), vipTag, NumberFormatter.Format(gpm))
		local col = Color3.fromRGB(0, 255, 190)
		if lbl then
			lbl.Text = txt
			lbl.TextColor3 = col
		end
		if sLbl then
			sLbl.Text = txt
			sLbl.TextColor3 = col
		end
	end
end

local function wireStationOverclock(station: Model)
	local consoleModel = station:FindFirstChild("OverclockConsole")
	local coil = consoleModel and consoleModel:FindFirstChild("OverclockCoil") :: BasePart?
	if coil then
		local prompt = coil:FindFirstChild("OverclockPrompt") :: ProximityPrompt?
		if not prompt then
			prompt = Instance.new("ProximityPrompt")
			prompt.Name = "OverclockPrompt"
			prompt.ObjectText = "Bobines Gravitationnelles"
			prompt.ActionText = "Surcharger (+25% Vitesse 25s)"
			prompt.RequiresLineOfSight = false
			prompt.Parent = coil
		end
		prompt.HoldDuration = 0
		prompt.MaxActivationDistance = 16
		prompt.ClickablePrompt = true
		if not prompt:GetAttribute("BoundOverclock") then
			prompt:SetAttribute("BoundOverclock", true)
			prompt.Triggered:Connect(function(player)
				handleActivateOverclock(player)
			end)
		end
	end
	for _, partName in ipairs({ "ConsoleBase", "ConsoleMeshVisual" }) do
		local basePart = consoleModel and consoleModel:FindFirstChild(partName) :: BasePart?
		if basePart then
			basePart.CanQuery = true
			local cd = basePart:FindFirstChild("OverclockClickDetector") :: ClickDetector?
			if not cd then
				cd = Instance.new("ClickDetector")
				cd.Name = "OverclockClickDetector"
				cd.Parent = basePart
			end
			cd.MaxActivationDistance = 18
			if not cd:GetAttribute("BoundOverclockClick") then
				cd:SetAttribute("BoundOverclockClick", true)
				cd.MouseClick:Connect(function(player)
					handleActivateOverclock(player)
				end)
			end
		end
	end
end

-- CRÉATION ET VÉRIFICATION DES 6 STATIONS 3D & PLAZA CENTRALE
local function ensureCosmicStation()
	-- Nettoyer les SpawnLocation orphelins à la racine de Workspace
	for _, child in ipairs(Workspace:GetChildren()) do
		if child:IsA("SpawnLocation") and child.Name ~= "StationSpawn" then
			child:Destroy()
		end
	end

	local station = Workspace:FindFirstChild("CosmicStation") :: Model?

	local p1Def = PLOT_DEFS[1]
	local p1CF = CFrame.new(p1Def.Offset) * CFrame.Angles(0, p1Def.RotY or 0, 0)

	if not station then
		station = Instance.new("Model")
		station.Name = "CosmicStation"

		local base = Instance.new("Part")
		base.Name = "PlotBase"
		base.Size = Vector3.new(92, 1, 64)
		base.CFrame = p1CF
		base.Anchored = true
		base.Material = Enum.Material.DiamondPlate
		base.Color = Color3.fromRGB(25, 25, 35)
		base.Parent = station

		local spawn = Instance.new("SpawnLocation")
		spawn.Name = "StationSpawn"
		spawn.Size = Vector3.new(8, 0.5, 8)
		spawn.Anchored = true
		spawn.CFrame = p1CF * CFrame.new(0, 0.55, 18)
		attachTrellisMesh(spawn, "station_spawn_pad", Vector3.new(6.5, 3.5, 6.5), nil, Vector3.new(0, -0.05, 0))
		spawn.Parent = station

		station.Parent = Workspace
	end

	-- Dossier FieldPickups
	local pickupsFolder = station:FindFirstChild("FieldPickups") :: Folder?
	if not pickupsFolder then
		pickupsFolder = Instance.new("Folder")
		pickupsFolder.Name = "FieldPickups"
		pickupsFolder.Parent = station
	else
		for _, child in ipairs(pickupsFolder:GetChildren()) do
			if child:IsA("BasePart") then
				bindPickupEvents(child)
			end
		end
	end

	-- Nettoyer un éventuel ancien dossier AnomalyRifts
	local oldRifts = station:FindFirstChild("AnomalyRifts")
	if oldRifts then
		oldRifts:Destroy()
	end

	-- Console de Surcharge Manuelle
	local consoleModel = station:FindFirstChild("OverclockConsole") :: Model?
	if not consoleModel then
		consoleModel = Instance.new("Model")
		consoleModel.Name = "OverclockConsole"

		local consoleBase = Instance.new("Part")
		consoleBase.Name = "ConsoleBase"
		consoleBase.Size = Vector3.new(5.2, 5.5, 3.8)
		consoleBase.CFrame = p1CF * CFrame.new(26, 0.5 + 2.75, 7) * CFrame.Angles(0, math.rad(-90), 0)
		consoleBase.Anchored = true
		consoleBase.CanCollide = true
		consoleBase.Transparency = 1
		consoleBase.Parent = consoleModel
		consoleModel.PrimaryPart = consoleBase

		local consoleMeshPart = Instance.new("Part")
		consoleMeshPart.Name = "ConsoleMeshVisual"
		consoleMeshPart.Size = Vector3.new(5.0, 5.5, 3.8)
		consoleMeshPart.CFrame = p1CF * CFrame.new(26, 0.5, 7) * CFrame.Angles(0, math.rad(-90), 0)
		consoleMeshPart.Anchored = true
		consoleMeshPart.CanCollide = false
		attachTrellisMesh(consoleMeshPart, "overclock_console", Vector3.new(1, 1, 1))
		consoleMeshPart.Parent = consoleModel

		local consoleScreen = Instance.new("Part")
		consoleScreen.Name = "ConsoleScreen"
		consoleScreen.Size = Vector3.new(4.6, 0.35, 2.4)
		consoleScreen.CFrame = p1CF * CFrame.new(26, 2.95, 7) * CFrame.Angles(0, math.rad(-90), 0) * CFrame.Angles(math.rad(22), 0, 0)
		consoleScreen.Anchored = true
		consoleScreen.CanCollide = false
		consoleScreen.Transparency = 1
		consoleScreen.Material = Enum.Material.Neon
		consoleScreen.Color = Color3.fromRGB(0, 220, 255)
		consoleScreen.Parent = consoleModel

		local consoleCoil = Instance.new("Part")
		consoleCoil.Name = "OverclockCoil"
		consoleCoil.Shape = Enum.PartType.Cylinder
		consoleCoil.Size = Vector3.new(2.2, 2.0, 2.0)
		consoleCoil.CFrame = p1CF * CFrame.new(26, 4.4, 7) * CFrame.Angles(0, 0, math.rad(90))
		consoleCoil.Anchored = true
		consoleCoil.CanCollide = false
		consoleCoil.Transparency = 1
		consoleCoil.Material = Enum.Material.Neon
		consoleCoil.Color = Color3.fromRGB(0, 240, 255)
		consoleCoil.Parent = consoleModel

		local coilLight = Instance.new("PointLight")
		coilLight.Name = "CoilLight"
		coilLight.Color = Color3.fromRGB(0, 230, 255)
		coilLight.Range = 16
		coilLight.Brightness = 2.5
		coilLight.Parent = consoleCoil

		local consoleBb = Instance.new("BillboardGui")
		consoleBb.Name = "ConsoleBillboard"
		consoleBb.Size = UDim2.new(0, 220, 0, 56)
		consoleBb.StudsOffset = Vector3.new(0, 2.8, 0)
		consoleBb.AlwaysOnTop = false
		consoleBb.MaxDistance = 36
		consoleBb.Parent = consoleModel

		local lblConsoleTitle = Instance.new("TextLabel")
		lblConsoleTitle.Name = "ConsoleTitle"
		lblConsoleTitle.Size = UDim2.new(1, 0, 0, 24)
		lblConsoleTitle.BackgroundTransparency = 1
		lblConsoleTitle.Font = Enum.Font.Bangers
		lblConsoleTitle.Text = "⚡ BOBINES DE SURCHARGE"
		lblConsoleTitle.TextColor3 = Color3.fromRGB(255, 215, 0)
		lblConsoleTitle.TextSize = 16
		lblConsoleTitle.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
		lblConsoleTitle.TextStrokeTransparency = 0.2
		lblConsoleTitle.Parent = consoleBb

		local lblConsoleSub = Instance.new("TextLabel")
		lblConsoleSub.Name = "ConsoleSubtitle"
		lblConsoleSub.Size = UDim2.new(1, 0, 0, 20)
		lblConsoleSub.Position = UDim2.new(0, 0, 0, 24)
		lblConsoleSub.BackgroundTransparency = 1
		lblConsoleSub.Font = Enum.Font.FredokaOne
		lblConsoleSub.Text = "[PRÊTE • +25% VITESSE 25s]"
		lblConsoleSub.TextColor3 = Color3.fromRGB(0, 240, 255)
		lblConsoleSub.TextSize = 12
		lblConsoleSub.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
		lblConsoleSub.TextStrokeTransparency = 0.3
		lblConsoleSub.Parent = consoleBb

		consoleModel.Parent = station
	end

	ensureOwnerSign(station, p1CF)
	station:SetAttribute("PlotIndex", 1)
	PlotModels[1] = station

	-- Cloner et décaler/pivoter pour les Plots 2 à 6
	for i = 2, 6 do
		local def = PLOT_DEFS[i]
		local plotCF = CFrame.new(def.Offset) * CFrame.Angles(0, def.RotY or 0, 0)
		local existing = Workspace:FindFirstChild(def.Name) :: Model?
		if not existing then
			local clone = station:Clone()
			clone.Name = def.Name
			local fp = clone:FindFirstChild("FieldPickups")
			if fp then
				fp:ClearAllChildren()
			end
			for _, desc in ipairs(clone:GetDescendants()) do
				if desc:IsA("BasePart") then
					local rel = p1CF:ToObjectSpace(desc.CFrame)
					desc.CFrame = plotCF * rel
				end
			end
			local sSpawn = clone:FindFirstChild("StationSpawn") :: SpawnLocation?
			if sSpawn then
				sSpawn.Enabled = false
			end
			clone.Parent = Workspace
			existing = clone
		end
		if existing then
			ensureOwnerSign(existing, plotCF)
			existing:SetAttribute("PlotIndex", i)
			PlotModels[i] = existing
			wireStationOverclock(existing)
		end
	end

	wireStationOverclock(station)

	-- Construire la Plaza Centrale centrée à (0, 0, 0) (Chambre AFK, Totem Serveur, Classement, Ponts)
	local plaza = Workspace:FindFirstChild("CentralPlaza") :: Model?
	if not plaza then
		plaza = Instance.new("Model")
		plaza.Name = "CentralPlaza"

		local plazaBase = Instance.new("Part")
		plazaBase.Name = "PlazaBase"
		plazaBase.Size = Vector3.new(74, 1, 56)
		plazaBase.CFrame = CFrame.new(0, 0, 0)
		plazaBase.Anchored = true
		plazaBase.Material = Enum.Material.SmoothPlastic
		plazaBase.Color = Color3.fromRGB(72, 62, 145)
		plazaBase.Parent = plaza

		-- Ponts néon reliant les 6 plots à la Plaza
		local bridges = Instance.new("Folder")
		bridges.Name = "Bridges"
		bridges.Parent = plaza

		local bridgeSpecs = {
			{ Size = Vector3.new(10, 0.8, 14), Pos = Vector3.new(0, 0.1, -34) },  -- Plot 1 -> Plaza
			{ Size = Vector3.new(10, 0.8, 14), Pos = Vector3.new(0, 0.1, 34) },   -- Plot 4 -> Plaza
			{ Size = Vector3.new(26, 0.8, 10), Pos = Vector3.new(-43, 0.1, -68) },-- Plot 2 <-> Plot 1
			{ Size = Vector3.new(26, 0.8, 10), Pos = Vector3.new(43, 0.1, -68) }, -- Plot 3 <-> Plot 1
			{ Size = Vector3.new(26, 0.8, 10), Pos = Vector3.new(-43, 0.1, 68) }, -- Plot 5 <-> Plot 4
			{ Size = Vector3.new(26, 0.8, 10), Pos = Vector3.new(43, 0.1, 68) },  -- Plot 6 <-> Plot 4
		}
		for _, bSpec in ipairs(bridgeSpecs) do
			local b = Instance.new("Part")
			b.Name = "NeonBridge"
			b.Size = bSpec.Size
			b.CFrame = CFrame.new(bSpec.Pos)
			b.Anchored = true
			b.Material = Enum.Material.Neon
			b.Color = Color3.fromRGB(0, 180, 255)
			b.Transparency = 0.25
			b.Parent = bridges
		end

		-- Chambre AFK Centrale
		local afkRing = Instance.new("Part")
		afkRing.Name = "AFKChamberRing"
		afkRing.Shape = Enum.PartType.Cylinder
		afkRing.Size = Vector3.new(0.4, 26, 26)
		afkRing.CFrame = CFrame.new(0, 0.6, 0) * CFrame.Angles(0, 0, math.rad(90))
		afkRing.Anchored = true
		afkRing.CanCollide = false
		afkRing.Material = Enum.Material.Neon
		afkRing.Color = Color3.fromRGB(0, 240, 255)
		afkRing.Transparency = 0.25
		afkRing.Parent = plaza

		local afkBb = Instance.new("BillboardGui")
		afkBb.Name = "AFKBillboard"
		afkBb.Size = UDim2.new(0, 280, 0, 56)
		afkBb.StudsOffset = Vector3.new(0, 5, 0)
		afkBb.AlwaysOnTop = false
		afkBb.MaxDistance = 50
		afkBb.Adornee = afkRing
		afkBb.Parent = afkRing

		local afkTitle = Instance.new("TextLabel")
		afkTitle.Size = UDim2.new(1, 0, 0, 26)
		afkTitle.BackgroundTransparency = 1
		afkTitle.Font = Enum.Font.Bangers
		afkTitle.Text = "🌙 CHAMBRE AFK COSMIQUE"
		afkTitle.TextColor3 = Color3.fromRGB(0, 255, 230)
		afkTitle.TextSize = 20
		afkTitle.TextStrokeTransparency = 0.2
		afkTitle.Parent = afkBb

		local afkSub = Instance.new("TextLabel")
		afkSub.Size = UDim2.new(1, 0, 0, 22)
		afkSub.Position = UDim2.new(0, 0, 0, 26)
		afkSub.BackgroundTransparency = 1
		afkSub.Font = Enum.Font.FredokaOne
		afkSub.Text = "+2 💎 & +12 XP / 10s (👑 Premium : +3 💎)"
		afkSub.TextColor3 = Color3.fromRGB(255, 220, 80)
		afkSub.TextSize = 13
		afkSub.TextStrokeTransparency = 0.25
		afkSub.Parent = afkBb

		-- Totem Cosmique Serveur (x2 Luck & Cristaux 10 min)
		local totem = Instance.new("Part")
		totem.Name = "ServerLuckTotem"
		totem.Size = Vector3.new(5.4, 10.0, 5.4)
		totem.CFrame = CFrame.new(-15, 5.5, -26)
		totem.Anchored = true
		totem.CanCollide = true
		totem.Material = Enum.Material.SmoothPlastic
		totem.Color = Color3.fromRGB(165, 130, 210)
		attachTrellisMesh(totem, "server_luck_totem", Vector3.new(0.85, 1.0, 0.85), nil, Vector3.new(0, -5.0, 0))
		totem.Parent = plaza

		local tBb = Instance.new("BillboardGui")
		tBb.Name = "TotemBillboard"
		tBb.Size = UDim2.new(0, 260, 0, 56)
		tBb.StudsOffset = Vector3.new(0, 6.5, 0)
		tBb.AlwaysOnTop = false
		tBb.MaxDistance = 45
		tBb.Adornee = totem
		tBb.Parent = totem

		local tLbl = Instance.new("TextLabel")
		tLbl.Name = "StatusLabel"
		tLbl.Size = UDim2.new(1, 0, 1, 0)
		tLbl.BackgroundTransparency = 1
		tLbl.Font = Enum.Font.Bangers
		tLbl.Text = "🗿 TOTEM SERVEUR\nx2 LUCK & CRISTAUX (10 MIN)"
		tLbl.TextColor3 = Color3.fromRGB(255, 215, 0)
		tLbl.TextSize = 16
		tLbl.TextStrokeTransparency = 0.2
		tLbl.Parent = tBb

		local tPrompt = Instance.new("ProximityPrompt")
		tPrompt.Name = "TotemPrompt"
		tPrompt.ObjectText = "🗿 Totem Serveur x2 Luck"
		tPrompt.ActionText = "Activer x2 Serveur 10m"
		tPrompt.HoldDuration = 0.2
		tPrompt.MaxActivationDistance = 14
		tPrompt.RequiresLineOfSight = false
		tPrompt.Parent = totem
		tPrompt.Triggered:Connect(function(p)
			if MonetizationConfig.IsStudioSandbox() then
				grantMonetizationProduct(p, "ServerSuperLuckTotem")
			else
				local prod = MonetizationConfig.GetProduct("ServerSuperLuckTotem")
				if prod then
					pcall(function() MarketplaceService:PromptProductPurchase(p, prod.Id) end)
				end
			end
		end)

		-- Tableau de Classement Serveur (Top 6 GPM)
		local sFrameCF = CFrame.lookAt(Vector3.new(42, 0.5, 0), Vector3.new(0, 0.5, 0))
		local boardMesh = Instance.new("Part")
		boardMesh.Name = "LeaderboardFrameMesh"
		boardMesh.Size = Vector3.new(15.2, 11.7, 4.1)
		boardMesh.CFrame = sFrameCF
		boardMesh.Anchored = true
		boardMesh.CanCollide = false
		attachTrellisMesh(boardMesh, "leaderboard_frame_v2", Vector3.new(1.18, 1.06, 1.0))
		boardMesh.Parent = plaza

		local boardCol = Instance.new("Part")
		boardCol.Name = "ServerLeaderboardBoard_Collider"
		boardCol.Size = Vector3.new(15.2, 11.6, 3.6)
		boardCol.CFrame = sFrameCF * CFrame.new(0, 5.8, 0)
		boardCol.Anchored = true
		boardCol.CanCollide = true
		boardCol.CanQuery = false
		boardCol.CanTouch = false
		boardCol.Transparency = 1
		boardCol.Parent = plaza

		local board = Instance.new("Part")
		board.Name = "ServerLeaderboardBoard"
		board.Size = Vector3.new(10.0, 5.8, 0.16)
		board.CFrame = sFrameCF * CFrame.new(0, 6.52, -0.58)
		board.Anchored = true
		board.CanCollide = false
		board.Transparency = 0.05
		board.Material = Enum.Material.SmoothPlastic
		board.Color = Color3.fromRGB(16, 10, 28)
		board.Parent = plaza

		-- Coffre Cosmique Landmark sur la Place Centrale
		local plazaChest = Instance.new("Part")
		plazaChest.Name = "CosmicLootChestLandmark"
		plazaChest.Size = Vector3.new(4.2, 4.0, 4.2)
		plazaChest.CFrame = CFrame.new(0, 2.5, -21)
		plazaChest.Anchored = true
		plazaChest.CanCollide = true
		attachTrellisMesh(plazaChest, "cosmic_loot_chest", Vector3.new(1.2, 1.2, 1.2), nil, Vector3.new(0, -2.0, 0))
		plazaChest.Parent = plaza
		local chestLight = Instance.new("PointLight")
		chestLight.Color = Color3.fromRGB(255, 200, 60)
		chestLight.Range = 14
		chestLight.Brightness = 2.0
		chestLight.Parent = plazaChest
		local chestBb = Instance.new("BillboardGui")
		chestBb.Size = UDim2.new(0, 200, 0, 36)
		chestBb.StudsOffset = Vector3.new(0, 3.4, 0)
		chestBb.MaxDistance = 45
		chestBb.Adornee = plazaChest
		chestBb.Parent = plazaChest
		local chestLbl = Instance.new("TextLabel")
		chestLbl.Size = UDim2.new(1, 0, 1, 0)
		chestLbl.BackgroundTransparency = 1
		chestLbl.Font = Enum.Font.Bangers
		chestLbl.Text = "📦 COFFRES & PACKS"
		chestLbl.TextColor3 = Color3.fromRGB(255, 215, 0)
		chestLbl.TextSize = 18
		chestLbl.TextStrokeTransparency = 0.2
		chestLbl.Parent = chestBb

		local sGui = Instance.new("SurfaceGui")
		sGui.Name = "BoardGui"
		sGui.Face = Enum.NormalId.Front
		sGui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
		sGui.LightInfluence = 0.1
		sGui.CanvasSize = Vector2.new(460, 340)
		sGui.Parent = board

		local bg = Instance.new("Frame", sGui)
		bg.Size = UDim2.new(1, 0, 1, 0)
		bg.BackgroundColor3 = Color3.fromRGB(16, 10, 28)

		local title = Instance.new("TextLabel", bg)
		title.Size = UDim2.new(1, 0, 0, 48)
		title.BackgroundColor3 = Color3.fromRGB(45, 22, 80)
		title.Font = Enum.Font.Bangers
		title.Text = "🏆 CLASSEMENT SERVEUR (OR/MIN)"
		title.TextColor3 = Color3.fromRGB(255, 215, 0)
		title.TextSize = 26

		local body = Instance.new("TextLabel", bg)
		body.Name = "RowsLabel"
		body.Size = UDim2.new(1, -24, 1, -56)
		body.Position = UDim2.new(0, 12, 0, 52)
		body.BackgroundTransparency = 1
		body.Font = Enum.Font.FredokaOne
		body.Text = "Chargement..."
		body.TextColor3 = Color3.fromRGB(235, 230, 255)
		body.TextSize = 20
		body.TextYAlignment = Enum.TextYAlignment.Top
		body.TextXAlignment = Enum.TextXAlignment.Left

		plaza.Parent = Workspace
	end

	-- Pilier 4 : S'assurer que les 3 panneaux panoramiques globaux existent sur la galerie Ouest de CentralPlaza
	if plaza then
		local globalBoardDefs = {
			{
				Name = "GlobalLeaderboard_Power",
				Pos = Vector3.new(-40, 6.8, -16),
				Title = "🏆 TOP PUISSANCE (GPM)",
				TitleColor = Color3.fromRGB(255, 215, 0),
				HeaderBg = Color3.fromRGB(60, 42, 10),
			},
			{
				Name = "GlobalLeaderboard_Codex",
				Pos = Vector3.new(-44, 6.8, 0),
				Title = "📖 TOP CODEX / 1365",
				TitleColor = Color3.fromRGB(0, 240, 255),
				HeaderBg = Color3.fromRGB(14, 48, 72),
			},
			{
				Name = "GlobalLeaderboard_Explorer",
				Pos = Vector3.new(-40, 6.8, 16),
				Title = "🌌 TOP EXPLORATEURS",
				TitleColor = Color3.fromRGB(210, 120, 255),
				HeaderBg = Color3.fromRGB(52, 20, 88),
			},
		}
		for _, gbDef in ipairs(globalBoardDefs) do
			if not plaza:FindFirstChild(gbDef.Name) then
				local frameCF = CFrame.lookAt(Vector3.new(gbDef.Pos.X, 0.5, gbDef.Pos.Z), Vector3.new(0, 0.5, 0))
				local gbMesh = Instance.new("Part")
				gbMesh.Name = gbDef.Name .. "_FrameMesh"
				gbMesh.Size = Vector3.new(14.0, 11.7, 4.1)
				gbMesh.CFrame = frameCF
				gbMesh.Anchored = true
				gbMesh.CanCollide = false
				attachTrellisMesh(gbMesh, "leaderboard_frame_v2", Vector3.new(1.08, 1.06, 1.0))
				gbMesh.Parent = plaza

				local gbCol = Instance.new("Part")
				gbCol.Name = gbDef.Name .. "_Collider"
				gbCol.Size = Vector3.new(14.0, 11.6, 2.0)
				gbCol.CFrame = frameCF * CFrame.new(0, 5.8, 0.55)
				gbCol.Anchored = true
				gbCol.CanCollide = true
				gbCol.CanQuery = false
				gbCol.CanTouch = false
				gbCol.Transparency = 1
				gbCol.Parent = plaza

				local gb = Instance.new("Part")
				gb.Name = gbDef.Name
				gb.Size = Vector3.new(9.2, 5.8, 0.16)
				gb.CFrame = frameCF * CFrame.new(0, 6.52, -0.58)
				gb.Anchored = true
				gb.CanCollide = false
				gb.Transparency = 0.05
				gb.Material = Enum.Material.SmoothPlastic
				gb.Color = Color3.fromRGB(14, 18, 26)
				gb.Parent = plaza

				local gbGui = Instance.new("SurfaceGui")
				gbGui.Name = "BoardGui"
				gbGui.Face = Enum.NormalId.Front
				gbGui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
				gbGui.LightInfluence = 0.1
				gbGui.CanvasSize = Vector2.new(440, 360)
				gbGui.Parent = gb

				local gbBg = Instance.new("Frame", gbGui)
				gbBg.Size = UDim2.new(1, 0, 1, 0)
				gbBg.BackgroundColor3 = Color3.fromRGB(14, 10, 26)

				local gbTitle = Instance.new("TextLabel", gbBg)
				gbTitle.Name = "TitleLabel"
				gbTitle.Size = UDim2.new(1, 0, 0, 50)
				gbTitle.BackgroundColor3 = gbDef.HeaderBg
				gbTitle.Font = Enum.Font.Bangers
				gbTitle.Text = gbDef.Title
				gbTitle.TextColor3 = gbDef.TitleColor
				gbTitle.TextSize = 26

				local gbStatus = Instance.new("TextLabel", gbBg)
				gbStatus.Name = "StatusLabel"
				gbStatus.Size = UDim2.new(1, -16, 0, 22)
				gbStatus.Position = UDim2.new(0, 8, 0, 52)
				gbStatus.BackgroundTransparency = 1
				gbStatus.Font = Enum.Font.FredokaOne
				gbStatus.Text = "🌐 CLASSEMENT MONDIAL (TOP 8)"
				gbStatus.TextColor3 = Color3.fromRGB(170, 220, 255)
				gbStatus.TextSize = 14

				local gbBody = Instance.new("TextLabel", gbBg)
				gbBody.Name = "RowsLabel"
				gbBody.Size = UDim2.new(1, -24, 1, -80)
				gbBody.Position = UDim2.new(0, 12, 0, 76)
				gbBody.BackgroundTransparency = 1
				gbBody.Font = Enum.Font.FredokaOne
				gbBody.Text = "Chargement..."
				gbBody.TextColor3 = Color3.fromRGB(235, 230, 255)
				gbBody.TextSize = 18
				gbBody.LineHeight = 1.24
				gbBody.TextTruncate = Enum.TextTruncate.AtEnd
				gbBody.TextYAlignment = Enum.TextYAlignment.Top
				gbBody.TextXAlignment = Enum.TextXAlignment.Left
			end
		end
	end

	-- Câbler le ProximityPrompt du Totem même si CentralPlaza est pré-bakée dans Place1.rbxl
	local totemObj = plaza and plaza:FindFirstChild("ServerLuckTotem")
	local tPromptExisting = totemObj and totemObj:FindFirstChild("TotemPrompt") :: ProximityPrompt?
	if tPromptExisting and not tPromptExisting:GetAttribute("BoundTotem") then
		tPromptExisting:SetAttribute("BoundTotem", true)
		tPromptExisting.ActionText = "Activer x2 Serveur 10m"
		tPromptExisting.Triggered:Connect(function(p)
			if MonetizationConfig.IsStudioSandbox() then
				grantMonetizationProduct(p, "ServerSuperLuckTotem")
			else
				local prod = MonetizationConfig.GetProduct("ServerSuperLuckTotem")
				if prod then
					pcall(function() MarketplaceService:PromptProductPurchase(p, prod.Id) end)
				end
			end
		end)
	end

	-- Garantir la persistance streaming des stations et de la Plaza sur mobile
	for _, stModel in pairs(PlotModels) do
		pcall(function()
			stModel.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
		end)
	end
	if plaza then
		if plaza:IsA("Model") then
			pcall(function()
				plaza.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
			end)
		else
			for _, child in ipairs(plaza:GetChildren()) do
				if child:IsA("Model") then
					pcall(function()
						child.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
					end)
				end
			end
		end
	end
end

local function assignPlotToPlayer(player: Player): number?
	local existingIdx = PlayerPlotIndex[player]
	if existingIdx and PlotModels[existingIdx] then
		return existingIdx
	end
	local chosenIdx: number? = nil
	for i = 1, 6 do
		if not PlotOwners[i] or not PlotOwners[i].Parent then
			chosenIdx = i
			break
		end
	end
	if not chosenIdx then
		warn("[MultiPlot] Toutes les 6 stations sont occupées, impossible d'assigner une station à " .. player.Name)
		return nil
	end
	PlotOwners[chosenIdx] = player
	PlayerPlotIndex[player] = chosenIdx
	local def = PLOT_DEFS[chosenIdx]
	player:SetAttribute("PlotIndex", chosenIdx)
	player:SetAttribute("PlotName", def.Name)
	player:SetAttribute("PlotOffset", def.Offset)

	local station = getPlayerStation(player)
	local spawnPart = station and station:FindFirstChild("StationSpawn") :: SpawnLocation?
	if spawnPart then
		player.RespawnLocation = spawnPart
	end
	return chosenIdx
end

local function releasePlotFromPlayer(player: Player)
	local idx = PlayerPlotIndex[player]
	if idx then
		if PlotOwners[idx] == player then
			PlotOwners[idx] = nil
		end
		PlayerPlotIndex[player] = nil
		local station = PlotModels[idx]
		if station then
			local signPart = station:FindFirstChild("OwnerSignPart")
			local bb = signPart and signPart:FindFirstChild("OwnerSignGui")
			local lbl = bb and bb:FindFirstChild("SignText") :: TextLabel?
			if lbl then
				lbl.Text = "🛰️ STATION LIBRE"
				lbl.TextColor3 = Color3.fromRGB(255, 215, 0)
			end
			local screenPlate = station:FindFirstChild("OwnerScreenPlate")
			local sGui = screenPlate and screenPlate:FindFirstChild("OwnerSurfaceGui")
			local sLbl = sGui and sGui:FindFirstChild("SignText") :: TextLabel?
			if sLbl then
				sLbl.Text = "🛰️ STATION LIBRE"
				sLbl.TextColor3 = Color3.fromRGB(255, 215, 0)
			end

			local pickupsFolder = station:FindFirstChild("FieldPickups")
			if pickupsFolder then
				for _, child in ipairs(pickupsFolder:GetChildren()) do
					if child:IsA("BasePart") then
						crystalCollectorCallbacks[child] = nil
					end
					child:Destroy()
				end
			end

			local crushersFolder = station:FindFirstChild("Crushers")
			if crushersFolder then
				for slotIdx = 1, 8 do
					local bay = crushersFolder:FindFirstChild("CrusherBay_" .. slotIdx)
					if bay then
						local bhOrb = bay:FindFirstChild("BlackHoleOrb") :: BasePart?
						if bhOrb then
							bhOrb:SetAttribute("BlackHoleId", "")
							bhOrb:SetAttribute("MutationId", "")
							bhOrb.Transparency = 1
							local mutLight = bhOrb:FindFirstChild("MutationLight") :: PointLight?
							if mutLight then mutLight.Enabled = false end
							local aura = bhOrb:FindFirstChild("MutationAura") :: ParticleEmitter?
							if aura then aura.Enabled = false end
						end
						local accDisk = bay:FindFirstChild("AccretionDisk") :: BasePart?
						if accDisk then accDisk.Transparency = 1 end
						local stream = bay:FindFirstChild("EnergyStream") :: BasePart?
						if stream then stream.Transparency = 1 end
						local forcefield = bay:FindFirstChild("Forcefield") :: BasePart?
						if forcefield then forcefield.Transparency = 1 end
						local beamTop = bay:FindFirstChild("BeamTop")
						local sbb = beamTop and beamTop:FindFirstChild("StatusBillboard")
						local lblOdds = sbb and sbb:FindFirstChild("OddsLabel") :: TextLabel?
						local lblTitle = sbb and sbb:FindFirstChild("SlotTitle") :: TextLabel?
						local lblSub = sbb and sbb:FindFirstChild("Subtitle") :: TextLabel?
						if lblOdds then lblOdds.Text = "" end
						if lblTitle then
							lblTitle.Text = string.format("SLOT %d : [LIBRE]", slotIdx)
							lblTitle.TextColor3 = Color3.fromRGB(160, 150, 180)
						end
						if lblSub then
							lblSub.Text = "Station disponible"
							lblSub.TextColor3 = Color3.fromRGB(120, 110, 140)
						end
					end
				end
			end

			for pIdx = 1, 3 do
				local ped = station:FindFirstChild("FlexPedestal_" .. pIdx)
				if ped then
					local orb = ped:FindFirstChild("TrophyOrb") :: BasePart?
					local acc = ped:FindFirstChild("TrophyAccretion") :: BasePart?
					local tbb = ped:FindFirstChild("TrophyBillboard") :: BillboardGui?
					if orb then
						orb:SetAttribute("BlackHoleId", "")
						orb:SetAttribute("MutationId", "")
						orb.Transparency = 0.85
					end
					if acc then
						acc.Transparency = 0.90
					end
					local tOdds = tbb and tbb:FindFirstChild("OddsLabel") :: TextLabel?
					local tTitle = tbb and (tbb:FindFirstChild("SlotTitle") or tbb:FindFirstChild("RankLabel")) :: TextLabel?
					local tInfo = tbb and (tbb:FindFirstChild("Subtitle") or tbb:FindFirstChild("InfoLabel")) :: TextLabel?
					if tOdds then tOdds.Text = "TOP " .. pIdx end
					if tTitle then tTitle.Text = "[EMPLACEMENT VIDE]" end
					if tInfo then tInfo.Text = "Station disponible" end
				end
			end

			local kiosk = station:FindFirstChild("StationCrateKiosk")
			if kiosk then
				local chaseOrb = kiosk:FindFirstChild("ChaseHologramOrb") :: BasePart?
				if chaseOrb then
					chaseOrb:SetAttribute("BlackHoleId", "")
					chaseOrb:SetAttribute("MutationId", "")
				end
				local cratePart = kiosk:FindFirstChild("ActiveDimensionCrate") :: BasePart?
				if cratePart then
					local quickPrompt = cratePart:FindFirstChild("QuickRollPrompt") :: ProximityPrompt?
					if quickPrompt then
						quickPrompt.ActionText = "Décrypter Caisse"
					end
					local cbb = cratePart:FindFirstChild("CrateBillboard")
					local clbl = cbb and cbb:FindFirstChild("CrateLabel") :: TextLabel?
					if clbl then
						clbl.Text = "📦 STATION LIBRE"
					end
				end
			end
		end
	end
end

ensureCosmicStation()

-- GESTION DES CRISTAUX DE PACKS, INTENSIFICATION & AUTO-RAMASSEUR 3D
local DEFAULT_MAX_PICKUPS = 5
local DEFAULT_PICKUP_INTERVAL = 4.5

local function getServerCrystalIntensityState(plotOwner: Player?): (boolean, number, number)
	local now = os.time()
	local anyStorm = (serverCrystalStormEndTime > now) or (serverSuperLuckEndTime > now)
	local maxPullLvl = 0
	local maxCondLvl = 0

	local targetList = if plotOwner then { plotOwner } else Players:GetPlayers()
	for _, p in ipairs(targetList) do
		local d = PlayerDataStore[p]
		if d then
			if hasEffectivePass(p, d, "CrystalIntensityPass") or ((d.CrystalStormEndTime or 0) > now) then
				anyStorm = true
			end
			local pLvl = (d.Upgrades and d.Upgrades.PullFrequency) or 0
			if pLvl > maxPullLvl then
				maxPullLvl = pLvl
			end
			local cLvl = (d.Upgrades and d.Upgrades.CrystalCondenser) or 0
			if cLvl > maxCondLvl then
				maxCondLvl = cLvl
			end
		end
	end
	return anyStorm, maxPullLvl, maxCondLvl
end

local lunarPickupsFolder = Workspace:FindFirstChild("LunarFieldPickups") :: Folder?
if not lunarPickupsFolder then
	lunarPickupsFolder = Instance.new("Folder")
	lunarPickupsFolder.Name = "LunarFieldPickups"
	lunarPickupsFolder.Parent = Workspace
end

local function createCrystalPickup(pickupType: string, spawnPos: Vector3, parentFolder: Folder)
	local isPrismatic = (pickupType == "PrismaticCore")
	local isGolden = (pickupType == "GoldenFragment")

	local crystal = Instance.new("Part")
	crystal.Name = "Pickup_" .. pickupType
	crystal.Size = isPrismatic and Vector3.new(2.2, 2.8, 2.2) or (isGolden and Vector3.new(1.8, 2.4, 1.8) or Vector3.new(1.5, 2.0, 1.5))
	crystal.Position = spawnPos
	crystal.Anchored = true
	crystal.CanCollide = false
	crystal.Material = Enum.Material.Neon
	crystal.Color = isPrismatic and Color3.fromRGB(220, 70, 255) or (isGolden and Color3.fromRGB(255, 205, 30) or Color3.fromRGB(0, 240, 255))
	local cScale = isPrismatic and Vector3.new(1.15, 1.2, 1.15) or (isGolden and Vector3.new(0.95, 1.0, 0.95) or Vector3.new(0.75, 0.85, 0.75))
	local cTint = isPrismatic and Vector3.new(1.5, 0.45, 1.8) or (isGolden and Vector3.new(1.8, 1.35, 0.25) or Vector3.new(1, 1, 1))
	attachTrellisMesh(crystal, "cosmic_crystal_pickup", cScale, cTint)
	crystal:SetAttribute("PickupType", pickupType)
	crystal:SetAttribute("SpawnTime", os.time())

	local light = Instance.new("PointLight")
	light.Color = crystal.Color
	light.Range = isPrismatic and 18 or (isGolden and 14 or 10)
	light.Brightness = isPrismatic and 3.0 or 2.0
	light.Parent = crystal

	if isPrismatic then
		local bb = Instance.new("BillboardGui")
		bb.Name = "PickupBillboard"
		bb.Size = UDim2.new(0, 96, 0, 26)
		bb.StudsOffset = Vector3.new(0, 2.2, 0)
		bb.AlwaysOnTop = false
		bb.MaxDistance = 20
		bb.Adornee = crystal
		bb.Parent = crystal

		local bbText = Instance.new("TextLabel")
		bbText.Size = UDim2.new(1, 0, 1, 0)
		bbText.BackgroundTransparency = 1
		bbText.Font = Enum.Font.Bangers
		bbText.Text = "💎 +5 • +3 🔮"
		bbText.TextColor3 = crystal.Color
		bbText.TextSize = 14
		bbText.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
		bbText.TextStrokeTransparency = 0.25
		bbText.Parent = bb
	end

	bindPickupEvents(crystal)
	crystal.Parent = parentFolder
end

-- ============================================================================
-- ☄️ SYSTÈME DE GÉODES & MÉTÉORES CASSABLES (LUNAR BREAKABLES - 7 RARETÉS)
-- ============================================================================
local syncMiningSquadron: ((Player) -> ())? = nil

local lunarBreakablesFolder = Workspace:FindFirstChild("LunarBreakables") :: Folder?
if not lunarBreakablesFolder then
	lunarBreakablesFolder = Instance.new("Folder")
	lunarBreakablesFolder.Name = "LunarBreakables"
	lunarBreakablesFolder.Parent = Workspace
end

type BreakableTierDef = MiningConfig.BreakableTierDef
local BREAKABLE_TIERS: { [string]: BreakableTierDef } = MiningConfig.GetBreakableTiers()

local activeBreakables: { [BasePart]: {
	Tier: BreakableTierDef,
	HP: number,
	MaxHP: number,
	Contributors: { [Player]: number },
	Destroyed: boolean,
} } = {}
local playerClickCooldowns: { [Player]: number } = {}
local lastMeteorDestroyedAt = 0

local function getEngineerLaserStats(player: Player): (number, Color3, number, MiningConfig.MiningDroneTierDef)
	local d = PlayerDataStore[player]
	if not d then
		local defaultTier = MiningConfig.GetDroneTier(0, 1)
		return math.floor(defaultTier.BaseDPS * MiningConfig.TICK_INTERVAL), defaultTier.BeamColor, defaultTier.DroneCount, defaultTier
	end

	local condenserLvl = (d.Upgrades and d.Upgrades.CrystalCondenser) or 0
	local dim = math.max(1, d.Dimension or 1)
	local rebirths = math.max(0, d.Rebirths or 0)
	local isOverclock = d.ActiveBuffs and d.ActiveBuffs.OverclockEndTime and (d.ActiveBuffs.OverclockEndTime > os.time())
	local isFever = (d.IsFeverActive == true)
	local droneUpg = d.DroneUpgradeLevel or 0
	local eqDroneTier = d.EquippedDroneTier or 1

	local autoDPS, _, tier = MiningConfig.CalculatePlayerDPS(condenserLvl, dim, rebirths, isOverclock, isFever, droneUpg, eqDroneTier)
	local perTickDmg = math.max(1, math.floor(autoDPS * MiningConfig.TICK_INTERVAL + 0.5))

	local beamColor = tier.BeamColor
	if isFever then
		beamColor = Color3.fromRGB(255, 195, 40)
	elseif isOverclock then
		beamColor = Color3.fromRGB(255, 110, 40)
	end

	return perTickDmg, beamColor, tier.DroneCount, tier
end

local function getCombinedServerDPS(): number
	local totalDPS = 0
	for _, p in ipairs(Players:GetPlayers()) do
		local d = PlayerDataStore[p]
		if d then
			local condenserLvl = (d.Upgrades and d.Upgrades.CrystalCondenser) or 0
			local dim = math.max(1, d.Dimension or 1)
			local rebirths = math.max(0, d.Rebirths or 0)
			local isOverclock = d.ActiveBuffs and d.ActiveBuffs.OverclockEndTime and (d.ActiveBuffs.OverclockEndTime > os.time())
			local isFever = (d.IsFeverActive == true)
			local autoDPS = MiningConfig.CalculatePlayerDPS(condenserLvl, dim, rebirths, isOverclock, isFever, d.DroneUpgradeLevel or 0, d.EquippedDroneTier or 1)
			totalDPS += autoDPS
		end
	end
	return math.max(50, totalDPS)
end

local function isValidBreakablePos(pos: Vector3): boolean
	-- Excentrer le spawn à R = 132..188 (loin des stations à R=90, des ponts et de CentralPlaza R=52)
	local distFromCenter = Vector2.new(pos.X, pos.Z).Magnitude
	if distFromCenter < 132 or distFromCenter > 188 then
		return false
	end
	-- Éviter les 6 ponts radiaux reliant CentralPlaza aux CosmicStations
	for i = 1, 6 do
		local theta = math.rad((i - 1) * 60)
		local dirX = -math.sin(theta)
		local dirZ = -math.cos(theta)
		local perpX = math.cos(theta)
		local perpZ = -math.sin(theta)
		local alongRadial = pos.X * dirX + pos.Z * dirZ
		local alongPerp = math.abs(pos.X * perpX + pos.Z * perpZ)
		if alongRadial >= 48 and alongRadial <= 66 and alongPerp < 12 then
			return false
		end
	end
	-- Éviter l'emprise des 6 CosmicStations (PlotBase 92x64 + marge)
	for _, plotDef in ipairs(PLOT_DEFS) do
		local dx = pos.X - plotDef.Offset.X
		local dz = pos.Z - plotDef.Offset.Z
		local rotY = -(plotDef.RotY or 0)
		local cosR = math.cos(rotY)
		local sinR = math.sin(rotY)
		local localX = dx * cosR - dz * sinR
		local localZ = dx * sinR + dz * cosR
		if math.abs(localX) < 50 and math.abs(localZ) < 38 then
			return false
		end
	end
	-- Éviter les autres breakables trop proches
	for part, state in pairs(activeBreakables) do
		if part and part.Parent and not state.Destroyed then
			if (part.Position - pos).Magnitude < 16 then
				return false
			end
		end
	end
	return true
end

local function findLunarBreakablePosition(groundY: number, radiusMin: number?, radiusMax: number?): Vector3
	local rMin = math.clamp(math.floor(radiusMin or 128), 128, 178)
	local rMax = math.clamp(math.floor(radiusMax or 178), rMin, 178)
	for _ = 1, 80 do
		local angle = math.random() * math.pi * 2
		local radius = math.random(rMin, rMax)
		local candidate = Vector3.new(math.cos(angle) * radius, groundY, math.sin(angle) * radius)
		if isValidBreakablePos(candidate) then
			return candidate
		end
	end
	-- Repli sûr entre deux stations (milieux à 30°, 90°, ...) avec jitter pour éviter l'empilement
	for _ = 1, 18 do
		local sector = math.random(0, 5)
		local jitterDeg = (math.random() - 0.5) * 16
		local fallbackAngle = math.rad(sector * 60 + 30 + jitterDeg)
		local fallbackR = math.random(rMin, rMax)
		local candidate = Vector3.new(-fallbackR * math.sin(fallbackAngle), groundY, -fallbackR * math.cos(fallbackAngle))
		if isValidBreakablePos(candidate) then
			return candidate
		end
	end
	local fallbackAngle = math.rad(math.random(0, 5) * 60 + 30 + (math.random() - 0.5) * 12)
	local fallbackR = math.random(rMin, rMax)
	return Vector3.new(-fallbackR * math.sin(fallbackAngle), groundY, -fallbackR * math.cos(fallbackAngle))
end

local function updateBreakableBillboard(part: BasePart, hp: number, maxHP: number)
	local bb = part:FindFirstChild("BreakableHPBillboard") :: BillboardGui?
	if not bb then return end
	local bg = bb:FindFirstChild("BarBg") :: Frame?
	local fill = bg and bg:FindFirstChild("BarFill") :: Frame?
	local hpLbl = bg and bg:FindFirstChild("HPText") :: TextLabel?
	local ratio = math.clamp(hp / math.max(1, maxHP), 0, 1)
	if fill then
		fill.Size = UDim2.new(ratio, 0, 1, 0)
	end
	if hpLbl then
		hpLbl.Text = string.format("%d / %d PV", math.max(0, math.ceil(hp)), maxHP)
	end
end

local function damageBreakable(part: BasePart, attacker: Player, isCrit: boolean)
	local state = activeBreakables[part]
	if not state or state.Destroyed or not part.Parent then return end

	local baseDmg, beamColor, droneCount, droneTier = getEngineerLaserStats(attacker)
	local finalDmg = isCrit and math.floor(baseDmg * MiningConfig.CRIT_MULT + 0.5) or baseDmg
	state.HP = math.max(0, state.HP - finalDmg)
	state.Contributors[attacker] = (state.Contributors[attacker] or 0) + finalDmg

	updateBreakableBillboard(part, state.HP, state.MaxHP)

	Remotes.Events.BreakableHitEvent:FireAllClients({
		Target = part,
		Damage = finalDmg,
		IsCrit = isCrit,
		Attacker = attacker,
		BeamColor = beamColor,
		DroneCount = droneCount,
		TierCode = droneTier.Code,
		HP = state.HP,
		MaxHP = state.MaxHP,
	})

	if state.HP <= 0 then
		state.Destroyed = true
		activeBreakables[part] = nil

		local tier = state.Tier
		if tier.Id == "CosmicOmegaMeteor" then
			lastMeteorDestroyedAt = os.clock()
		end

		local rawBurstCount = math.random(tier.CrystalsMin, tier.CrystalsMax)
		local attackerDim = (attacker and PlayerDataStore[attacker] and PlayerDataStore[attacker].Dimension) or 1
		local lateBurstMult = MiningConfig.GetLateCrystalMultiplier(attackerDim)
		local burstCount = math.max(1, math.round(rawBurstCount * lateBurstMult))
		local origin = part.Position

		-- Fontaine piñata de cristaux autour du point d'impact
		for i = 1, burstCount do
			local angle = (i / burstCount) * math.pi * 2 + (math.random() * 0.4)
			local dist = math.random(4, 13)
			local dropPos = Vector3.new(
				origin.X + math.cos(angle) * dist,
				0.65,
				origin.Z + math.sin(angle) * dist
			)
			local r = math.random()
			local pType = "EnergyCrystal"
			if r <= tier.PrismaticChance then
				pType = "PrismaticCore"
			elseif r <= (tier.PrismaticChance + tier.GoldenChance) then
				pType = "GoldenFragment"
			end
			createCrystalPickup(pType, dropPos, lunarPickupsFolder :: Folder)
		end

		-- Récompenses spéciales (Co-op Oméga ou Shards/Antimatter des raretés Légendaire+)
		if tier.IsCoop then
			for contributor, _ in pairs(state.Contributors) do
				if contributor and contributor.Parent == Players then
					local cd = PlayerDataStore[contributor]
					if cd then
						local _, cps = calculatePlayerTotalGPM(cd)
						local bonusCash = math.max(250, math.floor(cps * 45))
						cd.Credits += bonusCash
						cd.QuantumShards = (cd.QuantumShards or 0) + tier.QuantumShards
						cd.AntimatterTokens = (cd.AntimatterTokens or 0) + 1
						if tier.FeverBonus > 0 and not cd.IsFeverActive then
							cd.FeverMeter = math.min(100, (cd.FeverMeter or 0) + tier.FeverBonus)
						end
						sync(contributor)
					end
				end
			end
		else
			local ad = PlayerDataStore[attacker]
			if ad then
				local _, cps = calculatePlayerTotalGPM(ad)
				local bonusCash = math.max(25, math.floor(cps * 4.5))
				ad.Credits = (ad.Credits or 0) + bonusCash
				if tier.QuantumShards > 0 then
					ad.QuantumShards = (ad.QuantumShards or 0) + tier.QuantumShards
				end
				if tier.AntimatterTokenChance > 0 and math.random() <= tier.AntimatterTokenChance then
					ad.AntimatterTokens = (ad.AntimatterTokens or 0) + 1
				end
				sync(attacker)
			end
		end

		Remotes.Events.BreakableDestroyedEvent:FireAllClients({
			Position = origin,
			TierId = tier.Id,
			Color = tier.Color,
			CrystalCount = burstCount,
			Killer = attacker,
		})

		local rewardedPlayers: { [Player]: boolean } = {}
		if attacker and attacker.Parent == Players then
			rewardedPlayers[attacker] = true
			progressQuests(attacker, "MineBreakable", 1)
		end
		for contributor, _ in pairs(state.Contributors) do
			if contributor and contributor.Parent == Players and not rewardedPlayers[contributor] then
				rewardedPlayers[contributor] = true
				progressQuests(contributor, "MineBreakable", 1)
			end
		end

		part:Destroy()
	end
end

local function spawnLunarBreakable(tier: BreakableTierDef, forcedMaxHP: number?)
	if not lunarBreakablesFolder then return end
	local pos = findLunarBreakablePosition(tier.GroundY, tier.RadiusMin, tier.RadiusMax)
	local maxHP = forcedMaxHP or (tier.IsCoop and MiningConfig.ComputeCoopMeteorHP(getCombinedServerDPS()) or tier.MaxHP)

	local part = Instance.new("Part")
	part.Name = "Breakable_" .. tier.Id
	part.Size = tier.Size
	local centerY = tier.MeshOffset and (pos.Y + tier.Size.Y * 0.5) or pos.Y
	part.CFrame = CFrame.new(pos.X, centerY, pos.Z) * CFrame.Angles(0, math.rad(math.random(0, 359)), 0)
	part.Anchored = true
	part.CanCollide = true
	part.Material = Enum.Material.Rock
	part.Color = Color3.fromRGB(64, 68, 76):Lerp(tier.Color, 0.28)
	part:SetAttribute("BreakableTier", tier.Id)
	part:SetAttribute("BreakableRarity", tier.Rarity)
	attachTrellisMesh(part, tier.MeshName, tier.Scale, tier.VertexColor, tier.MeshOffset)

	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 232, 195):Lerp(tier.Color, 0.35)
	light.Range = tier.IsCoop and 24 or (tier.QuantumShards > 0 and 14 or 9)
	light.Brightness = tier.IsCoop and 1.15 or 0.45
	light.Parent = part

	if tier.IsCoop or (tier.QuantumShards or 0) > 0 then
		local brkHighlight = Instance.new("Highlight")
		brkHighlight.Name = "BreakableHighlight"
		brkHighlight.DepthMode = Enum.HighlightDepthMode.Occluded
		brkHighlight.FillColor = tier.Color
		brkHighlight.OutlineColor = tier.Color
		brkHighlight.FillTransparency = 0.90
		brkHighlight.OutlineTransparency = tier.IsCoop and 0.40 or 0.65
		brkHighlight.Adornee = part
		brkHighlight.Parent = part
	end

	-- Suppression des SkyBeacon sur les météorites communes (conservé discret uniquement sur l'Oméga Co-op)
	if tier.IsCoop == true then
		local pillarH = 26
		local pillarD = 1.4
		local skyBeacon = Instance.new("Part")
		skyBeacon.Name = "SkyBeacon"
		skyBeacon.Shape = Enum.PartType.Cylinder
		skyBeacon.Size = Vector3.new(pillarH, pillarD, pillarD)
		skyBeacon.CFrame = CFrame.new(pos + Vector3.new(0, pillarH * 0.5, 0)) * CFrame.Angles(0, 0, math.rad(90))
		skyBeacon.Anchored = true
		skyBeacon.CanCollide = false
		skyBeacon.CanQuery = false
		skyBeacon.CanTouch = false
		skyBeacon.Material = Enum.Material.Glass
		skyBeacon.Color = tier.Color
		skyBeacon.Transparency = 0.68
		skyBeacon.Parent = part
	end

	local bb = Instance.new("BillboardGui")
	bb.Name = "BreakableHPBillboard"
	bb.Size = UDim2.new(0, 200, 0, 52)
	bb.StudsOffset = Vector3.new(0, (tier.Size.Y * 0.6) + 2.6, 0)
	bb.AlwaysOnTop = (tier.IsCoop == true)
	bb.MaxDistance = tier.IsCoop and 150 or 95
	bb.Adornee = part
	bb.Parent = part

	local titleLbl = Instance.new("TextLabel")
	titleLbl.Name = "Title"
	titleLbl.Size = UDim2.new(1, 0, 0, 24)
	titleLbl.BackgroundTransparency = 1
	titleLbl.Font = Enum.Font.Bangers
	titleLbl.Text = string.format("[%s] %s", string.upper(tier.Rarity), tier.Label)
	titleLbl.TextColor3 = tier.Color
	titleLbl.TextSize = 15
	titleLbl.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
	titleLbl.TextStrokeTransparency = 0.15
	titleLbl.Parent = bb

	local barBg = Instance.new("Frame")
	barBg.Name = "BarBg"
	barBg.Size = UDim2.new(1, 0, 0, 20)
	barBg.Position = UDim2.new(0, 0, 0, 26)
	barBg.BackgroundColor3 = Color3.fromRGB(16, 14, 26)
	barBg.BorderSizePixel = 0
	barBg.Parent = bb
	local bgCorner = Instance.new("UICorner", barBg)
	bgCorner.CornerRadius = UDim.new(0, 6)
	local bgStroke = Instance.new("UIStroke", barBg)
	bgStroke.Color = tier.Color
	bgStroke.Thickness = 1.5

	local barFill = Instance.new("Frame")
	barFill.Name = "BarFill"
	barFill.Size = UDim2.new(1, 0, 1, 0)
	barFill.BackgroundColor3 = tier.Color
	barFill.BorderSizePixel = 0
	barFill.Parent = barBg
	local fillCorner = Instance.new("UICorner", barFill)
	fillCorner.CornerRadius = UDim.new(0, 6)

	local hpText = Instance.new("TextLabel")
	hpText.Name = "HPText"
	hpText.Size = UDim2.new(1, 0, 1, 0)
	hpText.BackgroundTransparency = 1
	hpText.Font = Enum.Font.Bangers
	hpText.Text = string.format("%d / %d PV", maxHP, maxHP)
	hpText.TextColor3 = Color3.fromRGB(255, 255, 255)
	hpText.TextSize = 11
	hpText.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
	hpText.TextStrokeTransparency = 0.2
	hpText.ZIndex = 2
	hpText.Parent = barBg

	local clickDet = Instance.new("ClickDetector")
	clickDet.MaxActivationDistance = 28
	clickDet.Parent = part
	clickDet.MouseClick:Connect(function(player: Player)
		local now = os.clock()
		if (playerClickCooldowns[player] or 0) > now then return end
		playerClickCooldowns[player] = now + 0.22
		damageBreakable(part, player, true)
	end)

	local prompt = Instance.new("ProximityPrompt")
	prompt.ObjectText = tier.Label
	prompt.ActionText = "⛏️ Forer (Surcharge!)"
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 16
	prompt.RequiresLineOfSight = false
	prompt.Parent = part
	prompt.Triggered:Connect(function(player: Player)
		local now = os.clock()
		if (playerClickCooldowns[player] or 0) > now then return end
		playerClickCooldowns[player] = now + 0.22
		damageBreakable(part, player, true)
	end)

	activeBreakables[part] = {
		Tier = tier,
		HP = maxHP,
		MaxHP = maxHP,
		Contributors = {},
		Destroyed = false,
	}
	part.Parent = lunarBreakablesFolder
end

-- Boucle de spawn & auto-attaque de proximité (< 22 studs, toutes les 0.45s)
task.spawn(function()
	task.wait(2)
	while true do
		-- 1. Maintenir la population des 7 raretés
		local counts: { [string]: number } = {}
		for part, state in pairs(activeBreakables) do
			if part and part.Parent and not state.Destroyed then
				counts[state.Tier.Id] = (counts[state.Tier.Id] or 0) + 1
			else
				activeBreakables[part] = nil
			end
		end

		for _, tier in pairs(BREAKABLE_TIERS) do
			local current = counts[tier.Id] or 0
			if current < tier.TargetCount then
				if tier.Id == "CosmicOmegaMeteor" then
					if (os.clock() - lastMeteorDestroyedAt) >= tier.RespawnDelay then
						spawnLunarBreakable(tier)
					end
				else
					spawnLunarBreakable(tier)
				end
			end
		end

		-- 2. Auto-forage de proximité (< 22 studs) par l'Escadron de Forage de l'Ingénieur
		for _, player in ipairs(Players:GetPlayers()) do
			local char = player.Character
			local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
			if root then
				local closestPart: BasePart? = nil
				local closestDist = 22
				for part, state in pairs(activeBreakables) do
					if part and part.Parent and not state.Destroyed then
						local d = (part.Position - root.Position).Magnitude
						if d <= closestDist then
							closestDist = d
							closestPart = part
						end
					end
				end
				if closestPart then
					local isCrit = math.random() < 0.12
					damageBreakable(closestPart, player, isCrit)
				end
			end
		end

		task.wait(MiningConfig.TICK_INTERVAL)
	end
end)

-- ============================================================================
-- ☄️ ÉVÉNEMENT CO-OP SERVEUR : CŒUR D'ASTÉROÏDE INSTABLE (UNSTABLE CORE)
-- ============================================================================
type UnstableCoreState = {
	Part: BasePart,
	Beacon: BasePart,
	WeakSpotPart: BasePart?,
	HP: number,
	MaxHP: number,
	Position: Vector3,
	StartTime: number,
	EndTime: number,
	Ended: boolean,
	Contributors: { [Player]: { ActiveShots: number, CritClicks: number, DodgedWaves: number, WeakSpots: number } },
	DodgeBuffUntil: { [Player]: number },
	EmpUntil: { [Player]: number },
}

local activeUnstableCore: UnstableCoreState? = nil

local function ensureCoreContributor(core: UnstableCoreState, player: Player)
	local c = core.Contributors[player]
	if not c then
		c = { ActiveShots = 0, CritClicks = 0, DodgedWaves = 0, WeakSpots = 0 }
		core.Contributors[player] = c
	end
	return c
end

local function broadcastCoreStateToPlayer(core: UnstableCoreState, player: Player)
	local now = os.clock()
	local stats = core.Contributors[player]
	local score = UnstableCoreConfig.ComputeEffortScore(stats)
	local rank = UnstableCoreConfig.GetRankForScore(score)
	local dodgeLeft = math.max(0, (core.DodgeBuffUntil[player] or 0) - now)
	local empLeft = math.max(0, (core.EmpUntil[player] or 0) - now)
	Remotes.Events.UnstableCoreStateEvent:FireClient(player, {
		Active = true,
		HP = core.HP,
		MaxHP = core.MaxHP,
		TimeLeft = math.max(0, core.EndTime - now),
		Duration = UnstableCoreConfig.EVENT_DURATION,
		Position = core.Position,
		Score = score,
		Rank = rank,
		DodgeBuffLeft = dodgeLeft,
		EmpLeft = empLeft,
	})
end

local function broadcastCoreStateAll(core: UnstableCoreState)
	for _, p in ipairs(Players:GetPlayers()) do
		broadcastCoreStateToPlayer(core, p)
	end
end

local function getGroundYAt(x: number, z: number, startY: number, fallbackY: number): number
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local excludes: { Instance } = {}
	if lunarBreakablesFolder then
		table.insert(excludes, lunarBreakablesFolder)
	end
	if lunarPickupsFolder then
		table.insert(excludes, lunarPickupsFolder)
	end
	params.FilterDescendantsInstances = excludes
	local hit = Workspace:Raycast(Vector3.new(x, startY, z), Vector3.new(0, -40, 0), params)
	return hit and hit.Position.Y or fallbackY
end

local function spawnCoreCrystals(origin: Vector3, count: number, minDist: number, maxDist: number)
	if not lunarPickupsFolder then return end
	for i = 1, count do
		local angle = (i / math.max(1, count)) * math.pi * 2 + math.random() * 0.45
		local dist = math.random(minDist, maxDist)
		local dropX = origin.X + math.cos(angle) * dist
		local dropZ = origin.Z + math.sin(angle) * dist
		local groundY = getGroundYAt(dropX, dropZ, origin.Y + 12, -0.60)
		local dropPos = Vector3.new(dropX, groundY + 1.25, dropZ)
		local r = math.random()
		local pType = "EnergyCrystal"
		if r <= 0.25 then
			pType = "PrismaticCore"
		elseif r <= 0.72 then
			pType = "GoldenFragment"
		end
		createCrystalPickup(pType, dropPos, lunarPickupsFolder :: Folder)
	end
end

local function finishUnstableCore(isVictory: boolean)
	local core = activeUnstableCore
	if not core or core.Ended then return end
	core.Ended = true
	activeUnstableCore = nil

	local origin = core.Position
	if core.WeakSpotPart and core.WeakSpotPart.Parent then
		core.WeakSpotPart:Destroy()
	end
	if core.Beacon and core.Beacon.Parent then
		core.Beacon:Destroy()
	end
	if core.Part and core.Part.Parent then
		core.Part:Destroy()
	end

	if isVictory then
		local burstCount = math.random(UnstableCoreConfig.PINATA_CRYSTALS_MIN, UnstableCoreConfig.PINATA_CRYSTALS_MAX)
		spawnCoreCrystals(origin, burstCount, 5, 18)
		Remotes.Events.UnstableCoreVfxEvent:FireAllClients({
			Type = "CoreExplosion",
			Origin = origin,
			CrystalCount = burstCount,
		})
		Remotes.Events.GlobalAnnounceEvent:FireAllClients("☄️ CŒUR D'ASTÉROÏDE INSTABLE EXTRAIT ! Pluie de cristaux & récompenses distribuées !")
	else
		Remotes.Events.GlobalAnnounceEvent:FireAllClients("☄️ Le Cœur d'Astéroïde Instable s'est désagrégé... Récompenses partielles distribuées !")
	end

	local notified: { [Player]: boolean } = {}
	for contributor, stats in pairs(core.Contributors) do
		if contributor and contributor.Parent == Players then
			notified[contributor] = true
			local score = UnstableCoreConfig.ComputeEffortScore(stats)
			local rank = UnstableCoreConfig.GetRankForScore(score)
			local rewards: UnstableCoreConfig.CoreRewards? = nil

			if rank ~= "None" then
				local cd = PlayerDataStore[contributor]
				if cd then
					local dim = math.max(1, cd.Dimension or 1)
					local packCost = MonetizationConfig.GetCrystalPackCost(dim)
					local _, cps = calculatePlayerTotalGPM(cd)
					rewards = UnstableCoreConfig.ComputeRewards(rank, packCost, cps, isVictory)
					if rewards then
						rewards.Crystals = CoPlay.ApplyCrystalBonus(contributor, rewards.Crystals)
						cd.PackCrystals = (cd.PackCrystals or 0) + rewards.Crystals
						cd.QuantumShards = (cd.QuantumShards or 0) + rewards.QuantumShards
						cd.AntimatterTokens = (cd.AntimatterTokens or 0) + rewards.AntimatterTokens
						cd.Credits = (cd.Credits or 0) + rewards.Cash
						if rewards.FeverBonus > 0 and not cd.IsFeverActive then
							cd.FeverMeter = math.min(100, (cd.FeverMeter or 0) + rewards.FeverBonus)
						end
						if isVictory then
							progressQuests(contributor, "MineBreakable", 2)
							sendRadioComm(contributor, "UnstableCore", "A.R.C.H.I.V.E. // SÉISME", "Cœur d'Astéroïde Extrait", string.format("Rang %s confirmé ! +%d 💎 Cristaux & +%d Éclats captés.", rank, rewards.Crystals, rewards.QuantumShards), Color3.fromRGB(255, 170, 0), 8)
						else
							sync(contributor)
							sendRadioComm(contributor, "UnstableCore", "A.R.C.H.I.V.E. // SÉISME", "Cœur Instable Désagrégé", string.format("Extraction partielle (Rang %s). +%d 💎 récupérés dans les cendres.", rank, rewards.Crystals), Color3.fromRGB(255, 110, 60), 8)
						end
					end
				end
			end

			Remotes.Events.UnstableCoreStateEvent:FireClient(contributor, {
				Active = false,
				Ended = true,
				Victory = isVictory,
				Rank = rank,
				Score = score,
				Rewards = rewards,
			})
		end
	end

	for _, p in ipairs(Players:GetPlayers()) do
		if not notified[p] then
			Remotes.Events.UnstableCoreStateEvent:FireClient(p, {
				Active = false,
				Ended = true,
				Victory = isVictory,
				Rank = "None",
				Score = 0,
			})
		end
	end
end

local function damageUnstableCore(player: Player, baseDamage: number, isCrit: boolean, sourceType: "AutoShot" | "CritClick" | "WeakSpot")
	local core = activeUnstableCore
	if not core or core.Ended or not core.Part.Parent then return end

	local now = os.clock()
	if sourceType == "AutoShot" and (core.EmpUntil[player] or 0) > now then
		return
	end

	local contrib = ensureCoreContributor(core, player)
	if sourceType == "AutoShot" then
		contrib.ActiveShots += 1
	elseif sourceType == "CritClick" then
		contrib.CritClicks += 1
	elseif sourceType == "WeakSpot" then
		contrib.WeakSpots += 1
	end

	local finalDmg = baseDamage
	if sourceType ~= "WeakSpot" and (core.DodgeBuffUntil[player] or 0) > now then
		finalDmg = math.floor(finalDmg * UnstableCoreConfig.PERFECT_DODGE_MULT + 0.5)
	end
	finalDmg = math.max(1, finalDmg)

	core.HP = math.max(0, core.HP - finalDmg)
	updateBreakableBillboard(core.Part, core.HP, core.MaxHP)

	local _, beamColor, droneCount, droneTier = getEngineerLaserStats(player)
	Remotes.Events.BreakableHitEvent:FireAllClients({
		Target = core.Part,
		Damage = finalDmg,
		IsCrit = isCrit,
		Attacker = player,
		BeamColor = (sourceType == "WeakSpot") and Color3.fromRGB(255, 50, 110) or beamColor,
		DroneCount = droneCount,
		TierCode = droneTier.Code,
		HP = core.HP,
		MaxHP = core.MaxHP,
	})

	if core.HP <= 0 then
		finishUnstableCore(true)
	end
end

local function spawnUnstableCore(isAdminTriggered: boolean?): (boolean, string)
	if activeUnstableCore and not activeUnstableCore.Ended then
		return false, "Un Cœur d'Astéroïde Instable est déjà actif !"
	end
	if not lunarBreakablesFolder then
		return false, "Dossier LunarBreakables introuvable."
	end

	local pos = findLunarBreakablePosition(UnstableCoreConfig.GROUND_Y, UnstableCoreConfig.SPAWN_RADIUS_MIN, UnstableCoreConfig.SPAWN_RADIUS_MAX)
	local lobbyDpsList: { number } = {}
	for _, p in ipairs(Players:GetPlayers()) do
		local pd = PlayerDataStore[p]
		if pd then
			local condLvl = (pd.Upgrades and pd.Upgrades.CrystalCondenser) or 0
			local dim = math.max(1, pd.Dimension or 1)
			local reb = math.max(0, pd.Rebirths or 0)
			local isOc = pd.ActiveBuffs and pd.ActiveBuffs.OverclockEndTime and (pd.ActiveBuffs.OverclockEndTime > os.time())
			local autoDPS = MiningConfig.CalculatePlayerDPS(condLvl, dim, reb, isOc, pd.IsFeverActive == true, pd.DroneUpgradeLevel or 0, pd.EquippedDroneTier or 1)
			table.insert(lobbyDpsList, autoDPS)
		end
	end
	local maxHP = UnstableCoreConfig.ComputeCoreHP(lobbyDpsList)

	local part = Instance.new("Part")
	part.Name = "UnstableAsteroidCore"
	part.Size = Vector3.new(14, 14, 14)
	part.Position = pos
	part.Anchored = true
	part.CanCollide = true
	part.Material = Enum.Material.SmoothPlastic
	part.Color = Color3.fromRGB(255, 110, 40)
	part:SetAttribute("IsUnstableCore", true)
	attachTrellisMesh(part, "event_cosmic_meteor", Vector3.new(5.4, 5.4, 5.4), Vector3.new(1.75, 0.75, 0.35))

	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 120, 40)
	light.Range = 45
	light.Brightness = 3.0
	light.Parent = part

	local beacon = Instance.new("Part")
	beacon.Name = "UnstableCoreBeacon"
	beacon.Size = Vector3.new(3.5, 260, 3.5)
	beacon.CFrame = CFrame.new(pos.X, pos.Y + 130, pos.Z)
	beacon.Anchored = true
	beacon.CanCollide = false
	beacon.CanQuery = false
	beacon.Material = Enum.Material.Neon
	beacon.Color = Color3.fromRGB(255, 125, 45)
	beacon.Transparency = 0.55
	beacon.Parent = lunarBreakablesFolder

	local bb = Instance.new("BillboardGui")
	bb.Name = "BreakableHPBillboard"
	bb.Size = UDim2.new(0, 260, 0, 62)
	bb.StudsOffset = Vector3.new(0, 9.5, 0)
	bb.AlwaysOnTop = false
	bb.MaxDistance = 160
	bb.Adornee = part
	bb.Parent = part

	local titleLbl = Instance.new("TextLabel")
	titleLbl.Name = "Title"
	titleLbl.Size = UDim2.new(1, 0, 0, 26)
	titleLbl.BackgroundTransparency = 1
	titleLbl.Font = Enum.Font.Bangers
	titleLbl.Text = "☄️ CŒUR D'ASTÉROÏDE INSTABLE [CO-OP]"
	titleLbl.TextColor3 = Color3.fromRGB(255, 165, 50)
	titleLbl.TextSize = 17
	titleLbl.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
	titleLbl.TextStrokeTransparency = 0.1
	titleLbl.Parent = bb

	local barBg = Instance.new("Frame")
	barBg.Name = "BarBg"
	barBg.Size = UDim2.new(1, 0, 0, 22)
	barBg.Position = UDim2.new(0, 0, 0, 28)
	barBg.BackgroundColor3 = Color3.fromRGB(16, 14, 26)
	barBg.BorderSizePixel = 0
	barBg.Parent = bb
	local bgCorner = Instance.new("UICorner", barBg)
	bgCorner.CornerRadius = UDim.new(0, 6)
	local bgStroke = Instance.new("UIStroke", barBg)
	bgStroke.Color = Color3.fromRGB(255, 130, 40)
	bgStroke.Thickness = 1.8

	local barFill = Instance.new("Frame")
	barFill.Name = "BarFill"
	barFill.Size = UDim2.new(1, 0, 1, 0)
	barFill.BackgroundColor3 = Color3.fromRGB(255, 120, 40)
	barFill.BorderSizePixel = 0
	barFill.Parent = barBg
	local fillCorner = Instance.new("UICorner", barFill)
	fillCorner.CornerRadius = UDim.new(0, 6)

	local hpText = Instance.new("TextLabel")
	hpText.Name = "HPText"
	hpText.Size = UDim2.new(1, 0, 1, 0)
	hpText.BackgroundTransparency = 1
	hpText.Font = Enum.Font.Bangers
	hpText.Text = string.format("%d / %d PV", maxHP, maxHP)
	hpText.TextColor3 = Color3.fromRGB(255, 255, 255)
	hpText.TextSize = 12
	hpText.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
	hpText.TextStrokeTransparency = 0.15
	hpText.ZIndex = 2
	hpText.Parent = barBg

	local now = os.clock()
	local core: UnstableCoreState = {
		Part = part,
		Beacon = beacon,
		WeakSpotPart = nil,
		HP = maxHP,
		MaxHP = maxHP,
		Position = pos,
		StartTime = now,
		EndTime = now + UnstableCoreConfig.EVENT_DURATION,
		Ended = false,
		Contributors = {},
		DodgeBuffUntil = {},
		EmpUntil = {},
	}
	activeUnstableCore = core

	local function handleCoreCritClick(player: Player)
		if activeUnstableCore ~= core or core.Ended then return end
		local tNow = os.clock()
		if (playerClickCooldowns[player] or 0) > tNow then return end
		playerClickCooldowns[player] = tNow + 0.22
		local baseDmg = getEngineerLaserStats(player)
		local critDmg = math.floor(baseDmg * MiningConfig.CRIT_MULT + 0.5)
		damageUnstableCore(player, critDmg, true, "CritClick")
	end

	local clickDet = Instance.new("ClickDetector")
	clickDet.MaxActivationDistance = 38
	clickDet.Parent = part
	clickDet.MouseClick:Connect(handleCoreCritClick)

	local prompt = Instance.new("ProximityPrompt")
	prompt.ObjectText = "☄️ Cœur d'Astéroïde Instable"
	prompt.ActionText = "⛏️ Surcharge Critique!"
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 20
	prompt.RequiresLineOfSight = false
	prompt.Parent = part
	prompt.Triggered:Connect(handleCoreCritClick)

	part.Parent = lunarBreakablesFolder

	broadcastCoreStateAll(core)
	Remotes.Events.GlobalAnnounceEvent:FireAllClients(
		isAdminTriggered
			and "☄️ ALERTE ADMIN : Un CŒUR D'ASTÉROÏDE INSTABLE vient d'impacter les cratères extérieurs ! (90s)"
			or "☄️ ÉVÉNEMENT CO-OP : Un CŒUR D'ASTÉROÏDE INSTABLE vient d'apparaître dans les cratères extérieurs ! (90s)"
	)

	-- 1. Boucle Auto-Forage (32 studs) + Timer 90s + Sync HUD
	task.spawn(function()
		while activeUnstableCore == core and not core.Ended do
			if os.clock() >= core.EndTime then
				finishUnstableCore(false)
				break
			end

			for _, player in ipairs(Players:GetPlayers()) do
				if activeUnstableCore ~= core or core.Ended then break end
				local char = player.Character
				local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
				if root then
					local dist = (root.Position - core.Position).Magnitude
					if dist <= UnstableCoreConfig.DRONE_RANGE then
						local baseDmg = getEngineerLaserStats(player)
						local isCrit = math.random() < 0.14
						local dmg = isCrit and math.floor(baseDmg * MiningConfig.CRIT_MULT + 0.5) or baseDmg
						damageUnstableCore(player, dmg, isCrit, "AutoShot")
					end
				end
			end

			if activeUnstableCore == core and not core.Ended then
				broadcastCoreStateAll(core)
			end
			task.wait(MiningConfig.TICK_INTERVAL)
		end
	end)

	-- 2. Boucle Ondes de Choc Sismiques (toutes les 6.5s : 1.2s télégraphe + expansion R=4..36)
	task.spawn(function()
		local waitBetween = math.max(1.0, UnstableCoreConfig.SHOCKWAVE_INTERVAL - UnstableCoreConfig.SHOCKWAVE_TELEGRAPH)
		while activeUnstableCore == core and not core.Ended do
			task.wait(waitBetween)
			if activeUnstableCore ~= core or core.Ended then break end

			Remotes.Events.UnstableCoreVfxEvent:FireAllClients({
				Type = "ShockwaveTelegraph",
				Origin = core.Position,
				RadiusMax = UnstableCoreConfig.SHOCKWAVE_RADIUS_MAX,
				TelegraphDuration = UnstableCoreConfig.SHOCKWAVE_TELEGRAPH,
			})

			task.wait(UnstableCoreConfig.SHOCKWAVE_TELEGRAPH)
			if activeUnstableCore ~= core or core.Ended then break end

			Remotes.Events.UnstableCoreVfxEvent:FireAllClients({
				Type = "ShockwaveExpand",
				Origin = core.Position,
				RadiusMin = UnstableCoreConfig.SHOCKWAVE_RADIUS_MIN,
				RadiusMax = UnstableCoreConfig.SHOCKWAVE_RADIUS_MAX,
			})

			local waveNow = os.clock()
			for _, player in ipairs(Players:GetPlayers()) do
				local char = player.Character
				local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
				local hum = char and char:FindFirstChildOfClass("Humanoid")
				if root and hum and hum.Health > 0 then
					local distXZ = Vector2.new(root.Position.X - core.Position.X, root.Position.Z - core.Position.Z).Magnitude
					if distXZ <= UnstableCoreConfig.SHOCKWAVE_RADIUS_MAX then
						local st = hum:GetState()
						local rayParams = RaycastParams.new()
						rayParams.FilterType = Enum.RaycastFilterType.Exclude
						local excludes: { Instance } = { char }
						if lunarBreakablesFolder then
							table.insert(excludes, lunarBreakablesFolder)
						end
						if lunarPickupsFolder then
							table.insert(excludes, lunarPickupsFolder)
						end
						rayParams.FilterDescendantsInstances = excludes
						local groundRay = Workspace:Raycast(root.Position, Vector3.new(0, -3.8, 0), rayParams)
						local isAirborne = (hum.FloorMaterial == Enum.Material.Air)
							or (st == Enum.HumanoidStateType.Jumping)
							or (st == Enum.HumanoidStateType.Freefall)
							or (groundRay == nil)
						local contrib = ensureCoreContributor(core, player)
						if isAirborne then
							contrib.DodgedWaves += 1
							core.DodgeBuffUntil[player] = waveNow + UnstableCoreConfig.PERFECT_DODGE_DURATION
							Remotes.Events.UnstableCoreVfxEvent:FireClient(player, {
								Type = "DodgeSuccess",
								Duration = UnstableCoreConfig.PERFECT_DODGE_DURATION,
							})
						else
							core.EmpUntil[player] = waveNow + UnstableCoreConfig.EMP_DURATION
							Remotes.Events.UnstableCoreVfxEvent:FireClient(player, {
								Type = "ShockwaveHit",
								Origin = core.Position,
								EmpDuration = UnstableCoreConfig.EMP_DURATION,
							})
						end
					end
				end
			end
		end
	end)

	-- 3. Boucle Points Faibles Thermiques (toutes les 10s, fenêtre de 5s)
	task.spawn(function()
		task.wait(5.0)
		while activeUnstableCore == core and not core.Ended do
			local angle = math.random() * math.pi * 2
			local wsPos = core.Position + Vector3.new(math.cos(angle) * 7.4, math.random(0, 3), math.sin(angle) * 7.4)

			local wsPart = Instance.new("Part")
			wsPart.Name = "ThermalWeakSpot"
			wsPart.Shape = Enum.PartType.Ball
			wsPart.Size = Vector3.new(3.4, 3.4, 3.4)
			wsPart.Position = wsPos
			wsPart.Anchored = true
			wsPart.CanCollide = false
			wsPart.Material = Enum.Material.Neon
			wsPart.Color = Color3.fromRGB(255, 40, 100)
			wsPart.Parent = lunarBreakablesFolder
			core.WeakSpotPart = wsPart

			local wsLight = Instance.new("PointLight")
			wsLight.Color = Color3.fromRGB(255, 50, 120)
			wsLight.Range = 18
			wsLight.Brightness = 2.6
			wsLight.Parent = wsPart

			local wsBb = Instance.new("BillboardGui")
			wsBb.Size = UDim2.new(0, 170, 0, 38)
			wsBb.StudsOffset = Vector3.new(0, 2.6, 0)
			wsBb.AlwaysOnTop = true
			wsBb.MaxDistance = 110
			wsBb.Adornee = wsPart
			wsBb.Parent = wsPart

			local wsLbl = Instance.new("TextLabel")
			wsLbl.Size = UDim2.new(1, 0, 1, 0)
			wsLbl.BackgroundTransparency = 1
			wsLbl.Font = Enum.Font.Bangers
			wsLbl.Text = "🎯 POINT FAIBLE (-5% PV)"
			wsLbl.TextColor3 = Color3.fromRGB(255, 80, 130)
			wsLbl.TextSize = 15
			wsLbl.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
			wsLbl.TextStrokeTransparency = 0.1
			wsLbl.Parent = wsBb

			local clicked = false
			local wsClick = Instance.new("ClickDetector")
			wsClick.MaxActivationDistance = 42
			wsClick.Parent = wsPart
			wsClick.MouseClick:Connect(function(player: Player)
				if clicked or activeUnstableCore ~= core or core.Ended then return end
				clicked = true
				if core.WeakSpotPart == wsPart then
					core.WeakSpotPart = nil
				end
				wsPart:Destroy()

				local fractureDmg = math.max(1, math.floor(core.MaxHP * UnstableCoreConfig.WEAKSPOT_HP_FRACTION + 0.5))
				spawnCoreCrystals(core.Position, UnstableCoreConfig.WEAKSPOT_CRYSTALS, 4, 11)
				Remotes.Events.UnstableCoreVfxEvent:FireAllClients({
					Type = "WeakSpotHit",
					Position = wsPos,
					Damage = fractureDmg,
					Attacker = player,
				})
				damageUnstableCore(player, fractureDmg, true, "WeakSpot")
			end)

			Remotes.Events.UnstableCoreVfxEvent:FireAllClients({
				Type = "WeakSpotSpawn",
				Part = wsPart,
				Position = wsPos,
				Duration = UnstableCoreConfig.WEAKSPOT_WINDOW,
			})

			task.wait(UnstableCoreConfig.WEAKSPOT_WINDOW)
			if not clicked and wsPart and wsPart.Parent then
				if core.WeakSpotPart == wsPart then
					core.WeakSpotPart = nil
				end
				wsPart:Destroy()
			end

			local rest = math.max(1.0, UnstableCoreConfig.WEAKSPOT_INTERVAL - UnstableCoreConfig.WEAKSPOT_WINDOW)
			task.wait(rest)
		end
	end)

	return true, string.format("☄️ Cœur d'Astéroïde Instable invoqué (%d PV, 90s) !", maxHP)
end

-- Planificateur automatique (1er spawn à 3 min, puis toutes les 10 min)
task.spawn(function()
	task.wait(UnstableCoreConfig.FIRST_SPAWN_DELAY)
	while true do
		if not activeUnstableCore then
			spawnUnstableCore(false)
		end
		task.wait(UnstableCoreConfig.SPAWN_INTERVAL)
	end
end)

local function rollPickupType(forcedTier: string?, hasIntensity: boolean): string
	if forcedTier then
		return forcedTier
	end
	local roll = math.random(1, 100)
	local prismaticThreshold = hasIntensity and 8 or 3
	local goldenThreshold = hasIntensity and 34 or 22
	if roll <= prismaticThreshold then
		return "PrismaticCore"
	elseif roll <= goldenThreshold then
		return "GoldenFragment"
	end
	return "EnergyCrystal"
end

local function spawnFieldPickup(forcedTier: string?, forceSkyDrop: boolean?, targetPlotIdx: number?)
	local plotIdx = targetPlotIdx or 1
	local plotDef = PLOT_DEFS[plotIdx] or PLOT_DEFS[1]
	local station = PlotModels[plotIdx] or Workspace:FindFirstChild(plotDef.Name)
	if not station then return end
	local pickupsFolder = station:FindFirstChild("FieldPickups") :: Folder?
	if not pickupsFolder then return end

	local ownerPlayer = PlotOwners[plotIdx]
	local isMeteorShower = (activeCosmicEventEndTime > os.time()) and (activeCosmicEventId == "MeteorShower")
	local hasIntensity, _, maxCondLvl = getServerCrystalIntensityState(ownerPlayer)
	local maxAllowed = (isMeteorShower or hasIntensity) and 18 or (DEFAULT_MAX_PICKUPS + math.floor(maxCondLvl / 4.5))

	local currentCount = #pickupsFolder:GetChildren()
	if not forcedTier and currentCount >= maxAllowed then return end

	local pickupType = rollPickupType(forcedTier, hasIntensity)
	local isPrismatic = (pickupType == "PrismaticCore")
	local isGolden = (pickupType == "GoldenFragment")

	local randX = math.random(-24, 24)
	local randZ = math.random(-3, 23)
	local plotCF = CFrame.new(plotDef.Offset) * CFrame.Angles(0, plotDef.RotY or 0, 0)
	local spawnPos = (plotCF * CFrame.new(randX, 1.8, randZ)).Position

	if isMeteorShower or forceSkyDrop or isPrismatic or isGolden then
		Remotes.Events.MeteorStrikeEvent:FireAllClients(spawnPos, isGolden or isPrismatic)
		if isMeteorShower or forceSkyDrop then
			task.wait(0.35)
		end
	end

	createCrystalPickup(pickupType, spawnPos, pickupsFolder)
end

local function getRandomLunarMapCrystalPosition(): Vector3?
	-- 25% sur la Plaza Centrale, 75% sur tout le plateau lunaire (en évitant les 6 stations)
	if math.random(1, 100) <= 25 then
		local angle = math.random() * math.pi * 2
		local r = math.random(9, 40)
		return Vector3.new(math.cos(angle) * r, 1.80, math.sin(angle) * r)
	end

	for _ = 1, 16 do
		local angle = math.random() * math.pi * 2
		local r = math.random(46, 138)
		local x = math.cos(angle) * r
		local z = math.sin(angle) * r
		local safe = true
		for _, pDef in ipairs(PLOT_DEFS) do
			local dx = x - pDef.Offset.X
			local dz = z - pDef.Offset.Z
			if (dx * dx + dz * dz) < (46 * 46) then
				safe = false
				break
			end
		end
		if safe then
			return Vector3.new(x, 0.70, z)
		end
	end
	return nil
end

local function spawnLunarMapPickup(forcedTier: string?, forceSkyDrop: boolean?)
	if not lunarPickupsFolder then return end
	local isMeteorShower = (activeCosmicEventEndTime > os.time()) and (activeCosmicEventId == "MeteorShower")
	local hasIntensity = getServerCrystalIntensityState(nil)
	local maxLunar = (isMeteorShower or hasIntensity) and 36 or 24
	if not forcedTier and #lunarPickupsFolder:GetChildren() >= maxLunar then
		return
	end

	local spawnPos = getRandomLunarMapCrystalPosition()
	if not spawnPos then return end

	local pickupType = rollPickupType(forcedTier, hasIntensity)
	local isPrismatic = (pickupType == "PrismaticCore")
	local isGolden = (pickupType == "GoldenFragment")

	if isMeteorShower or forceSkyDrop or isPrismatic or isGolden then
		Remotes.Events.MeteorStrikeEvent:FireAllClients(spawnPos, isGolden or isPrismatic)
		if isMeteorShower or forceSkyDrop then
			task.wait(0.35)
		end
	end

	createCrystalPickup(pickupType, spawnPos, lunarPickupsFolder)
end

-- Boucle de chute continue des Cristaux sur la map lunaire (Plaza + cratères)
task.spawn(function()
	task.wait(1.5)
	for _ = 1, 12 do
		pcall(spawnLunarMapPickup)
	end
	while true do
		local isMeteorShower = (activeCosmicEventEndTime > os.time()) and (activeCosmicEventId == "MeteorShower")
		local hasIntensity = getServerCrystalIntensityState(nil)
		task.spawn(spawnLunarMapPickup)
		task.wait((isMeteorShower or hasIntensity) and 1.0 or 2.2)
	end
end)

-- Boucle de chute continue des Cristaux par station occupée
task.spawn(function()
	task.wait(2)
	for _ = 1, 3 do
		task.spawn(spawnFieldPickup, nil, false, 1)
	end
	while true do
		local anySpawned = false
		for plotIdx, ownerPlayer in pairs(PlotOwners) do
			if ownerPlayer and ownerPlayer.Parent then
				anySpawned = true
				task.spawn(spawnFieldPickup, nil, false, plotIdx)
			end
		end
		if not anySpawned then
			pcall(spawnFieldPickup, nil, false, 1)
		end
		local isMeteorShower = (activeCosmicEventEndTime > os.time()) and (activeCosmicEventId == "MeteorShower")
		local hasIntensity, _, maxCondLvl = getServerCrystalIntensityState()
		local condMult = UpgradesConfig.CrystalCondenser.GetEffect(maxCondLvl)
		local baseWait = math.max(0.9, DEFAULT_PICKUP_INTERVAL / condMult)
		local waitTime = (isMeteorShower or hasIntensity) and 0.55 or baseWait
		task.wait(waitTime)
	end
end)

-- Boucle de l'AUTO-RAMASSEUR MAGNÉTIQUE (Strictement réservé aux détenteurs du Pass AutoCollectorPass activé)
task.spawn(function()
	while true do
		task.wait(0.42)
		for _, p in ipairs(Players:GetPlayers()) do
			local d = PlayerDataStore[p]
			if d and d.AutoCollectorEnabled and hasEffectivePass(p, d, "AutoCollectorPass") then
				local collectedOne = false
				local station = getPlayerStation(p)
				local pickupsFolder = station and station:FindFirstChild("FieldPickups")
				if pickupsFolder then
					for _, c in ipairs(pickupsFolder:GetChildren()) do
						if c:IsA("BasePart") and crystalCollectorCallbacks[c] then
							local cb = crystalCollectorCallbacks[c]
							if cb then
								pcall(cb, p, true)
								collectedOne = true
							end
							break
						end
					end
				end
				if not collectedOne and lunarPickupsFolder then
					local char = p.Character
					local hrp = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
					if hrp then
						for _, c in ipairs(lunarPickupsFolder:GetChildren()) do
							if c:IsA("BasePart") and crystalCollectorCallbacks[c] and (c.Position - hrp.Position).Magnitude <= 65 then
								local cb = crystalCollectorCallbacks[c]
								if cb then
									pcall(cb, p, true)
								end
								break
							end
						end
					end
				end
			end
		end
	end
end)

-- ROTATION DES ÉVÉNEMENTS COSMIQUES GLOBAUX (ÉTAPE 4)
local currentEventIndex = 0

local function syncAllPlayers()
	for _, p in ipairs(Players:GetPlayers()) do
		sync(p)
	end
end

local function triggerNextCosmicEvent()
	local events = CosmicEventsConfig.Events
	if #events == 0 then return end

	currentEventIndex = (currentEventIndex % #events) + 1
	local ev = events[currentEventIndex]
	if not ev then return end

	local now = os.time()
	activeCosmicEventId = ev.Id
	activeCosmicEventEndTime = now + ev.Duration

	-- Appliquer la gravité si événement Zéro-G
	Workspace.Gravity = ev.Gravity or 196.2

	-- Notifier tous les clients et synchroniser l'état GPM
	Remotes.Events.CosmicEventChangedEvent:FireAllClients({
		Action = "Started",
		EventId = ev.Id,
		EndTime = activeCosmicEventEndTime,
		BannerText = ev.BannerText,
		ThemeColor = ev.ThemeColor,
	})
	syncAllPlayers()

	-- Fin de l'événement après sa durée
	task.delay(ev.Duration, function()
		if activeCosmicEventId == ev.Id and os.time() >= activeCosmicEventEndTime - 1 then
			activeCosmicEventId = ""
			activeCosmicEventEndTime = 0
			Workspace.Gravity = 196.2
			Remotes.Events.CosmicEventChangedEvent:FireAllClients({
				Action = "Ended",
				EventId = "",
				EndTime = 0,
			})
			syncAllPlayers()
		end
	end)
end

task.spawn(function()
	task.wait(CosmicEventsConfig.FirstEventDelay or 45)
	while true do
		pcall(triggerNextCosmicEvent)
		task.wait(CosmicEventsConfig.RotationInterval or 300)
	end
end)

local CRATE_MESH_BY_DIM: { [number]: string } = {
	[1] = "crate_c1_scrap",
	[2] = "crate_c2_cyber",
	[3] = "crate_c3_solar",
	[4] = "crate_c4_toxic",
	[5] = "crate_c5_cryo",
	[6] = "crate_c6_eclipse",
	[7] = "crate_c7_blood",
	[8] = "crate_c8_neutron",
	[9] = "crate_c9_chrono",
	[10] = "crate_c10_quasar",
	[11] = "crate_c11_primordial",
	[12] = "crate_c12_abyss",
	[13] = "crate_c13_horizon",
	[14] = "crate_c14_multiverse",
	[15] = "crate_c15_omniverse",
}

local function applyRarityGradient(grad: UIGradient?, tier: number, isApex: boolean)
	if not grad then return end
	grad.Enabled = true
	if isApex or tier >= 35 then
		grad.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(0, 255, 255)),
			ColorSequenceKeypoint.new(0.5, Color3.fromRGB(255, 90, 255)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 220, 60)),
		})
	elseif tier >= 23 then
		grad.Color = ColorSequence.new(Color3.fromRGB(255, 70, 95), Color3.fromRGB(255, 190, 120))
	elseif tier >= 13 then
		grad.Color = ColorSequence.new(Color3.fromRGB(255, 215, 0), Color3.fromRGB(255, 130, 30))
	elseif tier >= 6 then
		grad.Color = ColorSequence.new(Color3.fromRGB(205, 110, 255), Color3.fromRGB(95, 200, 255))
	elseif tier >= 2 then
		grad.Color = ColorSequence.new(Color3.fromRGB(90, 230, 255), Color3.fromRGB(220, 250, 255))
	else
		grad.Color = ColorSequence.new(Color3.fromRGB(190, 205, 225), Color3.fromRGB(255, 255, 255))
	end
end

local function updatePlayerSignatureAura(player: Player)
	local d = PlayerDataStore[player]
	local char = player.Character
	if not d or not char then return end

	local bestItem: any = nil
	local bestDef: any = nil
	local bestOdds = 0
	local bestOddsStr = ""

	for _, item in ipairs(d.Inventory or {}) do
		if item.Unstabilized == true then continue end
		local oddsNum, oddsStr = BlackHolesConfig.GetExactDropOdds(item.Id, item.Mutation, item.RolledBoxId)
		if oddsNum > bestOdds then
			local def = BlackHolesConfig.GetBlackHoleById(item.Id)
			if def then
				bestOdds = oddsNum
				bestOddsStr = oddsStr
				bestItem = item
				bestDef = def
			end
		end
	end

	local head = char:FindFirstChild("Head") :: BasePart?
	if head then
		local hasEternalTitle = (d.UnlockedLoyaltyCosmetics and d.UnlockedLoyaltyCosmetics.EternalVoyagerTitle == true)
			and (d.EquippedLoyaltyCosmetics and d.EquippedLoyaltyCosmetics.EternalVoyagerTitle == true)
		local sigBb = head:FindFirstChild("SignatureTitleBillboard") :: BillboardGui?
		if not hasEternalTitle then
			if sigBb then
				sigBb:Destroy()
			end
		else
			if not sigBb then
				sigBb = Instance.new("BillboardGui")
				sigBb.Name = "SignatureTitleBillboard"
				sigBb.Size = UDim2.new(0, 260, 0, 24)
				sigBb.StudsOffset = Vector3.new(0, 2.8, 0)
				sigBb.AlwaysOnTop = false
				sigBb.MaxDistance = 70
				sigBb.Parent = head

				local loyaltyLbl = Instance.new("TextLabel")
				loyaltyLbl.Name = "LoyaltyTitleLabel"
				loyaltyLbl.Size = UDim2.new(1, 0, 1, 0)
				loyaltyLbl.BackgroundTransparency = 1
				loyaltyLbl.Font = Enum.Font.Bangers
				loyaltyLbl.Text = "✨ VOYAGEUR ÉTERNEL ✨"
				loyaltyLbl.TextColor3 = Color3.fromRGB(255, 225, 80)
				loyaltyLbl.TextSize = 15
				loyaltyLbl.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
				loyaltyLbl.TextStrokeTransparency = 0.15
				loyaltyLbl.Parent = sigBb

				local lGrad = Instance.new("UIGradient")
				lGrad.Name = "LoyaltyGradient"
				lGrad.Color = ColorSequence.new(Color3.fromRGB(255, 240, 130), Color3.fromRGB(255, 170, 20))
				lGrad.Parent = loyaltyLbl
			end
		end
	end

	local hrp = char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if hrp then
		local oldOrb = char:FindFirstChild("SignatureMiniOrb")
		if oldOrb then
			oldOrb:Destroy()
		end
		if bestDef and ((bestDef.Tier or 1) >= 7 or bestDef.IsApex == true) then
			local miniOrb = Instance.new("Part")
			miniOrb.Name = "SignatureMiniOrb"
			miniOrb.Shape = Enum.PartType.Ball
			miniOrb.Size = Vector3.new(1.3, 1.3, 1.3)
			miniOrb.Material = Enum.Material.Neon
			miniOrb.Color = bestDef.AccretionColor or Color3.fromRGB(255, 215, 0)
			miniOrb.CanCollide = false
			miniOrb.CanTouch = false
			miniOrb.CanQuery = false
			miniOrb.Massless = true
			miniOrb.CFrame = hrp.CFrame * CFrame.new(2.6, 1.6, -1.2)
			miniOrb.Parent = char

			local weld = Instance.new("WeldConstraint")
			weld.Part0 = hrp
			weld.Part1 = miniOrb
			weld.Parent = miniOrb

			local pl = Instance.new("PointLight")
			pl.Color = miniOrb.Color
			pl.Range = 10
			pl.Brightness = 2.0
			pl.Parent = miniOrb
		end
	end
end

local function updateStationCrateVisual(player: Player)
	local station = getPlayerStation(player)
	if not station then return end
	local d = PlayerDataStore[player]
	if not d then return end
	local kiosk = station:FindFirstChild("StationCrateKiosk")
	local cratePart = kiosk and kiosk:FindFirstChild("ActiveDimensionCrate") :: BasePart?
	if not cratePart then return end
	local dimIdx = math.clamp(d.Dimension or 1, 1, 15)
	local meshName = CRATE_MESH_BY_DIM[dimIdx] or "crate_c1_scrap"
	attachTrellisMesh(cratePart, meshName, Vector3.new(0.85, 0.85, 0.85))

	local orderedBoxes = BlackHolesConfig.GetOrderedBoxKeys()
	local boxId = orderedBoxes[dimIdx] or "C1_Scrap"
	local boxDef = BlackHolesConfig.GetRollBox(boxId)
	local apexId = (boxDef and boxDef.ApexId) or ("Apex_B" .. dimIdx)
	local apexDef = BlackHolesConfig.GetBlackHoleById(apexId)
	local apexName = (apexDef and apexDef.Name) or ("Anomalie Apex D" .. dimIdx)
	local _, apexOddsStr = BlackHolesConfig.GetExactDropOdds(apexId, nil, boxId)

	local chaseOrb = kiosk and kiosk:FindFirstChild("ChaseHologramOrb") :: BasePart?
	if chaseOrb and apexDef then
		chaseOrb:SetAttribute("BlackHoleId", apexDef.Id)
		chaseOrb:SetAttribute("MutationId", "Normal")
		chaseOrb:SetAttribute("Tier", apexDef.Tier or 60)
		chaseOrb:SetAttribute("IsApex", true)
		chaseOrb:SetAttribute("IsHologramPreview", true)
		chaseOrb:SetAttribute("Purity", 125.0)
		chaseOrb:SetAttribute("AnomalyRank", "Z")
		chaseOrb:SetAttribute("Scale", 0.36)
	end

	local quickPrompt = cratePart:FindFirstChild("QuickRollPrompt") :: ProximityPrompt?
	if quickPrompt then
		quickPrompt.ActionText = string.format("Décrypter Caisse D%d", dimIdx)
	end

	local bb = cratePart:FindFirstChild("CrateBillboard")
	local lbl = bb and bb:FindFirstChild("CrateLabel") :: TextLabel?
	if lbl then
		local rarePity = (d.PityRare and d.PityRare[boxId]) or 0
		local mythicPity = (d.PityMythic and d.PityMythic[boxId]) or (d.PityCounters and d.PityCounters[boxId]) or 0
		local rareThresh = (boxDef and boxDef.PityRareThreshold) or 30
		local mythicThresh = (boxDef and boxDef.PityMythicThreshold) or 250
		lbl.Text = string.format(
			"🔥 JACKPOT D%d : %s (%s)\n🎯 PITY MYTHIQUE : %d / %d  •  RARE : %d / %d",
			dimIdx, string.upper(apexName), apexOddsStr, mythicPity, mythicThresh, rarePity, rareThresh
		)
	end
end

-- MISE À JOUR VISUELLE DES 8 BROYEURS 3D
local function updateSingularityVisual(player: Player)
	local station = getPlayerStation(player)
	if not station then return end
	local d = PlayerDataStore[player]
	if not d then return end
	updateOwnerSign(player)
	updateStationCrateVisual(player)

	local crushersFolder = station:FindFirstChild("Crushers")
	if not crushersFolder then return end

	local maxSlots = getMaxEquippedSlots(d)
	local equipped = getEquippedBlackHoles(d)

	for slotIdx = 1, 8 do
		local bay = crushersFolder:FindFirstChild("CrusherBay_" .. slotIdx)
		if not bay then continue end

		local bhOrb = bay:FindFirstChild("BlackHoleOrb") :: BasePart?
		local accDisk = bay:FindFirstChild("AccretionDisk") :: BasePart?
		local stream = bay:FindFirstChild("EnergyStream") :: BasePart?
		local forcefield = bay:FindFirstChild("Forcefield") :: BasePart?
		local vipChains = bay:FindFirstChild("VipChains") :: BasePart?
		local pit = bay:FindFirstChild("CrusherPit") :: BasePart?
		local pLeft = bay:FindFirstChild("PillarLeft") :: BasePart?
		local pRight = bay:FindFirstChild("PillarRight") :: BasePart?
		local beamTop = bay:FindFirstChild("BeamTop")
		local bb = beamTop and beamTop:FindFirstChild("StatusBillboard")
		local lblOdds = bb and bb:FindFirstChild("OddsLabel") :: TextLabel?
		local lblTitle = bb and bb:FindFirstChild("SlotTitle") :: TextLabel?
		local lblSub = bb and bb:FindFirstChild("Subtitle") :: TextLabel?

		if slotIdx <= maxSlots then
			-- Slot débloqué
			if vipChains then vipChains.Transparency = 1 end
			local eq = equipped[slotIdx]
			if eq then
				-- Un trou noir est équipé dans ce broyeur !
				local bh = eq.Def
				local mut = eq.Mutation
				local mult = bh.DropValueMultiplier * mut.ValueMultiplier
				local effSpeed = math.max(0.05, bh.SpawnInterval / (mut.SpeedDivisor or 1.0))
				local tier = bh.Tier or 1
				local tierScale = math.clamp(1.0 + (tier - 1) * 0.018, 1.0, 1.65)
				local tierTheme = BlackHolesConfig.GetTierVisualTheme(tier, bh.IsApex)
				local mutStyle = Mutations.GetThemedStyle(mut.Id)

				if bhOrb then
					local itemPurity = (eq.Item and eq.Item.Purity) or 100.0
					local itemRank = (eq.Item and eq.Item.AnomalyRank) or "B"
					bhOrb:SetAttribute("BlackHoleId", bh.Id)
					bhOrb:SetAttribute("MutationId", mut.Id)
					bhOrb:SetAttribute("Tier", tier)
					bhOrb:SetAttribute("IsApex", bh.IsApex or false)
					bhOrb:SetAttribute("Purity", itemPurity)
					bhOrb:SetAttribute("AnomalyRank", itemRank)
					bhOrb:SetAttribute("Scale", bh.Scale)
					bhOrb.Transparency = 0
					bhOrb.Size = Vector3.new(3.6 * bh.Scale * tierScale, 3.6 * bh.Scale * tierScale, 3.6 * bh.Scale * tierScale)

					-- Gestion de la lumière 3D de Singularité
					local mutLight = bhOrb:FindFirstChild("MutationLight") :: PointLight?
					if not mutLight then
						mutLight = Instance.new("PointLight")
						mutLight.Name = "MutationLight"
						mutLight.Parent = bhOrb
					end
					mutLight.Enabled = true

					-- Gestion de l'aura de particules thématique
					local aura = bhOrb:FindFirstChild("MutationAura") :: ParticleEmitter?
					if not aura then
						aura = Instance.new("ParticleEmitter")
						aura.Name = "MutationAura"
						aura.Texture = "rbxassetid://105733877552604"
						aura.Parent = bhOrb
					end

					if mut.Id == "Ionized" then
						bhOrb.Color = Color3.fromRGB(28, 46, 72)
						bhOrb.Material = Enum.Material.Glass
						mutLight.Color = Color3.fromRGB(110, 210, 240)
						mutLight.Brightness = 0.95 + (tier * 0.02)
						mutLight.Range = 14 + (tier * 0.2)

						aura.Enabled = true
						aura.Rate = 12
						aura.Speed = NumberRange.new(1.5, 4)
						aura.SpreadAngle = Vector2.new(180, 180)
						aura.Color = ColorSequence.new(Color3.fromRGB(110, 210, 240), Color3.fromRGB(60, 140, 200))
						aura.Size = NumberSequence.new(0.28, 0)
						aura.Lifetime = NumberRange.new(0.4, 0.75)
					elseif mut.Id == "ComicFoil" then
						bhOrb.Color = Color3.fromRGB(225, 190, 95)
						bhOrb.Material = Enum.Material.Foil
						mutLight.Color = Color3.fromRGB(245, 210, 120)
						mutLight.Brightness = 1.05 + (tier * 0.02)
						mutLight.Range = 14 + (tier * 0.2)

						aura.Enabled = true
						aura.Rate = 14
						aura.Speed = NumberRange.new(1, 3.5)
						aura.SpreadAngle = Vector2.new(180, 180)
						aura.Color = ColorSequence.new(Color3.fromRGB(245, 210, 120), Color3.fromRGB(255, 235, 175))
						aura.Size = NumberSequence.new(0.32, 0)
						aura.Lifetime = NumberRange.new(0.5, 0.85)
					elseif mut.Id == "Glitch" or mut.Id == "Glitched" then
						bhOrb.Color = Color3.fromRGB(24, 48, 38)
						bhOrb.Material = Enum.Material.SmoothPlastic
						mutLight.Color = Color3.fromRGB(95, 215, 165)
						mutLight.Brightness = 1.0 + (tier * 0.02)
						mutLight.Range = 15 + (tier * 0.2)

						aura.Enabled = true
						aura.Rate = 16
						aura.Speed = NumberRange.new(2, 5)
						aura.SpreadAngle = Vector2.new(180, 180)
						aura.Color = ColorSequence.new(Color3.fromRGB(95, 215, 165), Color3.fromRGB(185, 110, 165))
						aura.Size = NumberSequence.new(0.28, 0)
						aura.Lifetime = NumberRange.new(0.3, 0.6)
					elseif mut.Id == "Inked" then
						bhOrb.Color = Color3.fromRGB(14, 14, 18)
						bhOrb.Material = Enum.Material.SmoothPlastic
						mutLight.Color = Color3.fromRGB(220, 225, 240)
						mutLight.Brightness = 0.85
						mutLight.Range = 12 + (tier * 0.15)

						aura.Enabled = true
						aura.Rate = 12
						aura.Speed = NumberRange.new(1, 2.5)
						aura.SpreadAngle = Vector2.new(180, 180)
						aura.Color = ColorSequence.new(Color3.fromRGB(20, 20, 26))
						aura.Size = NumberSequence.new(0.4, 0.9)
						aura.Transparency = NumberSequence.new(0.35, 1)
						aura.Lifetime = NumberRange.new(0.5, 0.9)
					elseif mut.Id == "Antimatter" then
						bhOrb.Color = Color3.fromRGB(36, 18, 48)
						bhOrb.Material = Enum.Material.Glass
						mutLight.Color = Color3.fromRGB(190, 120, 230)
						mutLight.Brightness = 1.25 + (tier * 0.025)
						mutLight.Range = 16 + (tier * 0.25)

						aura.Enabled = true
						aura.Rate = 18
						aura.Speed = NumberRange.new(1.5, 4.5)
						aura.SpreadAngle = Vector2.new(180, 180)
						aura.Color = ColorSequence.new(Color3.fromRGB(190, 120, 230), Color3.fromRGB(225, 150, 210))
						aura.Size = NumberSequence.new(0.45, 0)
						aura.Lifetime = NumberRange.new(0.5, 0.85)
					else -- Normal : aura sobre & maîtrisée selon le grade/tier
						bhOrb.Color = bh.VisualColor
						bhOrb.Material = Enum.Material.SmoothPlastic
						mutLight.Color = Color3.fromRGB(235, 225, 205):Lerp(bh.AccretionColor, 0.5)
						mutLight.Brightness = 0.75 + (tier * 0.02) + (bh.IsApex and 0.45 or 0)
						mutLight.Range = 12 + (tier * 0.22)
						if tier >= 4 or bh.IsApex then
							aura.Enabled = true
							aura.Rate = math.clamp(4 + tier * 0.6 + (bh.IsApex and 8 or 0), 4, 24)
							aura.Speed = NumberRange.new(1.2, 3.2 + tier * 0.03)
							aura.SpreadAngle = Vector2.new(180, 180)
							aura.Color = ColorSequence.new(bh.AccretionColor, bh.VisualColor)
							aura.Size = NumberSequence.new(0.2 + tier * 0.006, 0)
							aura.Lifetime = NumberRange.new(0.4, 0.75)
						else
							aura.Enabled = false
						end
					end
				end

				if accDisk then
					accDisk.Transparency = 1
					accDisk.Color = (mut.Id ~= "Normal" and mutStyle.PrimaryColor) or bh.AccretionColor
					accDisk.Size = Vector3.new(0.25, 7.8 * bh.Scale * tierScale, 7.8 * bh.Scale * tierScale)
				end

				if stream then
					stream.Transparency = 0.35
					stream.Color = (mut.Id ~= "Normal" and mutStyle.PrimaryColor) or bh.AccretionColor
				end

				local slotLvl = (d.BaySlotLevels and (d.BaySlotLevels[tostring(slotIdx)] or d.BaySlotLevels[slotIdx])) or 0
				local slotMult = (slotLvl >= 2 and 2.0) or (slotLvl == 1 and 1.5) or 1.0
				local slotBadge = (slotLvl >= 2 and " ★★QUANTUM x2.0") or (slotLvl == 1 and " ★OR x1.5") or ""

				if pit then
					pit.Color = (slotLvl >= 2 and Color3.fromRGB(200, 60, 255)) or (slotLvl == 1 and Color3.fromRGB(255, 200, 30)) or (mut.Id ~= "Normal" and mutStyle.SecondaryColor) or bh.AccretionColor
				end

				if pLeft and pRight then
					local pCol = (slotLvl >= 2 and Color3.fromRGB(190, 50, 255)) or (slotLvl == 1 and Color3.fromRGB(255, 195, 20)) or (mut.Id ~= "Normal" and mutStyle.CardBackgroundColor) or bh.VisualColor
					pLeft.Color = pCol
					pRight.Color = pCol
				end

				if forcefield then
					forcefield.Transparency = 1
				end

				local itemRef = eq.Item or { Id = bh.Id, Mutation = mut.Id, Purity = 100, AnomalyRank = "B" }
				local itemPurity = itemRef.Purity or 100.0
				local itemRank = itemRef.AnomalyRank or "B"
				local _, exactOddsStr = BlackHolesConfig.GetExactDropOdds(bh.Id, mut.Id, itemRef.RolledBoxId)
				local solarMass, sizePrefix = BlackHolesConfig.GetSolarMassAndPrefix(bh.Id, itemPurity, itemRank)

				if lblOdds then
					lblOdds.Text = string.format("★ %s • %s ★", string.upper(bh.RarityName or "COMMUN"), exactOddsStr)
					lblOdds.TextColor3 = Color3.fromRGB(255, 255, 255)
					applyRarityGradient(lblOdds:FindFirstChild("RarityGradient") :: UIGradient?, tier, bh.IsApex == true)
				end

				if lblTitle then
					local mutPrefix = (mut.Id ~= "Normal" and ("[" .. string.upper(mutStyle.Name) .. "] ") or "")
					lblTitle.Text = string.format("%s%s %s [%s]", mutPrefix, sizePrefix, bh.Name, itemRank)
					lblTitle.TextColor3 = Color3.fromRGB(255, 255, 255)
					applyRarityGradient(lblTitle:FindFirstChild("GradeGradient") :: UIGradient?, tier, bh.IsApex == true)
				end

				if lblSub then
					local baseGPM, _ = BlackHolesConfig.CalculateBlackHoleGPM(itemRef, d)
					local massStr = (solarMass >= 100) and tostring(math.floor(solarMass)) or string.format("%.1f", solarMass)
					lblSub.Text = string.format("💰 +%s/min • ⏱️ %.2fs • 🪐 %s M☉", NumberFormatter.Format(baseGPM * slotMult), effSpeed, massStr)
					lblSub.TextColor3 = tierTheme.MultiplierColor
				end
			else
				-- Débloqué mais VIDE
				if lblOdds then
					lblOdds.Text = ""
				end
				if bhOrb then
					bhOrb:SetAttribute("BlackHoleId", "")
					bhOrb:SetAttribute("MutationId", "")
					bhOrb.Transparency = 0.95
					local mutLight = bhOrb:FindFirstChild("MutationLight") :: PointLight?
					if mutLight then mutLight.Enabled = false end
					local aura = bhOrb:FindFirstChild("MutationAura") :: ParticleEmitter?
					if aura then aura.Enabled = false end
				end
				if accDisk then accDisk.Transparency = 1 end
				if stream then stream.Transparency = 0.9 end
				if pit then pit.Color = Color3.fromRGB(50, 40, 70) end
				if pLeft and pRight then
					pLeft.Color = Color3.fromRGB(60, 50, 80)
					pRight.Color = Color3.fromRGB(60, 50, 80)
				end
				if forcefield then forcefield.Transparency = 1 end

				if lblTitle then
					lblTitle.Text = string.format("SLOT %d : [VIDE]", slotIdx)
					lblTitle.TextColor3 = Color3.fromRGB(160, 150, 180)
					local grad = lblTitle:FindFirstChild("GradeGradient") :: UIGradient?
					if grad then grad.Enabled = false end
				end
				if lblSub then
					lblSub.Text = "Équipez un trou noir !"
					lblSub.TextColor3 = Color3.fromRGB(120, 110, 140)
				end
			end
		else
			-- Slot VERROUILLÉ
			if bhOrb then
				bhOrb:SetAttribute("BlackHoleId", "")
				bhOrb:SetAttribute("MutationId", "")
				bhOrb.Transparency = 1
				local mutLight = bhOrb:FindFirstChild("MutationLight") :: PointLight?
				if mutLight then mutLight.Enabled = false end
				local aura = bhOrb:FindFirstChild("MutationAura") :: ParticleEmitter?
				if aura then aura.Enabled = false end
			end
			if accDisk then accDisk.Transparency = 1 end
			if stream then stream.Transparency = 1 end
			if pit then pit.Color = Color3.fromRGB(30, 20, 30) end
			if pLeft and pRight then
				pLeft.Color = Color3.fromRGB(40, 25, 45)
				pRight.Color = Color3.fromRGB(40, 25, 45)
			end

			if slotIdx >= 7 then
				if forcefield then
					forcefield.Transparency = 0.82
					forcefield.Color = Color3.fromRGB(180, 50, 255)
				end
				if vipChains then
					vipChains.Transparency = 1
				end
			else
				if forcefield then
					forcefield.Transparency = 0.6
					forcefield.Color = Color3.fromRGB(255, 50, 60)
				end
				if vipChains then vipChains.Transparency = 1 end
			end

			local reqText = "VERROUILLÉ"
			if slotIdx == 2 then reqText = "🔒 DIM 3"
			elseif slotIdx == 3 then reqText = "🔒 DIM 5"
			elseif slotIdx == 4 then reqText = "🔒 DIM 7"
			elseif slotIdx == 5 then reqText = "🔒 DIM 10"
			elseif slotIdx == 6 then reqText = "🔒 DIM 13"
			elseif slotIdx == 7 or slotIdx == 8 then
				reqText = "💎 VIP ROBUX"
			end

			if lblTitle then
				lblTitle.Text = string.format("SLOT %d : VERROUILLÉ", slotIdx)
				local grad = lblTitle:FindFirstChild("GradeGradient") :: UIGradient?
				if grad then grad.Enabled = false end
				lblTitle.TextColor3 = (slotIdx >= 7) and Color3.fromRGB(220, 100, 255) or Color3.fromRGB(255, 80, 80)
			end
			if lblSub then
				lblSub.Text = reqText
				lblSub.TextColor3 = (slotIdx >= 7) and Color3.fromRGB(255, 215, 0) or Color3.fromRGB(255, 170, 0)
			end
		end
	end
end

-- MISE À JOUR DES 3 PIÉDESTAUX DU MUSÉE "FLEX"
local function updateFlexPedestals(player: Player)
	local station = getPlayerStation(player)
	if not station then return end
	local d = PlayerDataStore[player]
	if not d then return end

	local candidates = {}
	local seenKeys = {}

	for _, item in ipairs(d.Inventory) do
		if item.Unstabilized == true then continue end
		local key = item.Id .. ":" .. (item.Mutation or "Normal")
		if not seenKeys[key] then
			seenKeys[key] = true
			local bh = BlackHolesConfig.GetBlackHoleById(item.Id)
			local mut = Mutations.GetMutationById(item.Mutation) or Mutations.GetMutationById("Normal")
			if bh and mut then
				local tier = bh.Tier
				local mutVal = mut.ValueMultiplier or 1.0
				local score = tier * 1000 + (mutVal * 10)
				table.insert(candidates, {
					Id = item.Id,
					Mutation = item.Mutation or "Normal",
					Purity = item.Purity or 100.0,
					AnomalyRank = item.AnomalyRank or "B",
					Tier = tier,
					Score = score,
					Def = bh,
					MutDef = mut,
					Item = item,
				})
			end
		end
	end

	table.sort(candidates, function(a, b)
		return a.Score > b.Score
	end)

	d.TopTrophies = {}
	for i = 1, math.min(3, #candidates) do
		table.insert(d.TopTrophies, {
			Id = candidates[i].Id,
			Mutation = candidates[i].Mutation,
			Tier = candidates[i].Tier,
		})
	end

	local rankIcons = { "🥇", "🥈", "🥉" }
	for i = 1, 3 do
		local ped = station:FindFirstChild("FlexPedestal_" .. i)
		if ped then
			local orb = ped:FindFirstChild("TrophyOrb") :: BasePart?
			local acc = ped:FindFirstChild("TrophyAccretion") :: BasePart?
			local bb = ped:FindFirstChild("TrophyBillboard") :: BillboardGui?
			local lblOdds = bb and bb:FindFirstChild("OddsLabel") :: TextLabel?
			local lblTitle = bb and (bb:FindFirstChild("SlotTitle") or bb:FindFirstChild("RankLabel")) :: TextLabel?
			local lblInfo = bb and (bb:FindFirstChild("Subtitle") or bb:FindFirstChild("InfoLabel")) :: TextLabel?

			local trophy = candidates[i]
			if trophy and orb and acc then
				local tPurity = trophy.Purity or 100.0
				local tRank = trophy.AnomalyRank or "B"
				orb:SetAttribute("BlackHoleId", trophy.Def.Id)
				orb:SetAttribute("MutationId", trophy.Mutation)
				orb:SetAttribute("Tier", trophy.Def.Tier)
				orb:SetAttribute("IsApex", trophy.Def.IsApex or false)
				orb:SetAttribute("Purity", tPurity)
				orb:SetAttribute("AnomalyRank", tRank)
				orb:SetAttribute("Scale", trophy.Def.Scale)
				orb.Color = trophy.Def.VisualColor
				orb.Transparency = 0.05
				acc.Color = trophy.Def.AccretionColor
				acc.Transparency = 0.10

				local _, exactOddsStr = BlackHolesConfig.GetExactDropOdds(trophy.Def.Id, trophy.Mutation, trophy.Item and trophy.Item.RolledBoxId)
				local solarMass, sizePrefix = BlackHolesConfig.GetSolarMassAndPrefix(trophy.Def.Id, tPurity, tRank)
				local mutName = (trophy.MutDef and trophy.MutDef.Id ~= "Normal") and ("[" .. string.upper(trophy.MutDef.Name) .. "] ") or ""
				local baseGPM, _ = BlackHolesConfig.CalculateBlackHoleGPM(trophy.Item or { Id = trophy.Def.Id, Mutation = trophy.Mutation, Purity = tPurity }, d)
				local effSpeed = math.max(0.05, (trophy.Def.SpawnInterval or 1.0) / ((trophy.MutDef and trophy.MutDef.SpeedDivisor) or 1.0))
				local massStr = (solarMass >= 100) and tostring(math.floor(solarMass)) or string.format("%.1f", solarMass)

				if lblOdds then
					lblOdds.Text = string.format("★ %s • %s ★", string.upper(trophy.Def.RarityName or "COMMUN"), exactOddsStr)
					lblOdds.TextColor3 = Color3.fromRGB(255, 255, 255)
					applyRarityGradient(lblOdds:FindFirstChild("RarityGradient") :: UIGradient?, trophy.Tier, trophy.Def.IsApex == true)
				end
				if lblTitle then
					lblTitle.Text = string.format("%s %s%s %s [%s]", rankIcons[i] or "🏆", mutName, sizePrefix, trophy.Def.Name, tRank)
					lblTitle.TextColor3 = trophy.Def.RarityColor
				end
				if lblInfo then
					lblInfo.Text = string.format("💰 +%s/min • ⏱️ %.2fs • 🪐 %s M☉", NumberFormatter.Format(baseGPM), effSpeed, massStr)
					lblInfo.TextColor3 = Color3.fromRGB(220, 235, 255)
				end
			elseif orb and acc then
				orb:SetAttribute("BlackHoleId", "")
				orb:SetAttribute("MutationId", "")
				orb.Transparency = 0.85
				acc.Transparency = 0.90
				if lblOdds then lblOdds.Text = (rankIcons[i] or "") .. " TOP " .. i end
				if lblTitle then lblTitle.Text = "[EMPLACEMENT VIDE]" end
				if lblInfo then
					lblInfo.Text = "Obtenez des Singularités !"
					lblInfo.TextColor3 = Color3.fromRGB(150, 140, 170)
				end
			end
		end
	end
end

-- HANDLER D'ACHAT D'UPGRADE BROYEUR
Remotes.Functions.BuyUpgradeFunction.OnServerInvoke = function(player: Player, upgradeId: unknown, isBuyMax: unknown)
	if not Security.IsSessionReady(player) or not Security.CheckRateLimit(player, "BuyUpgrade", 12, 5) then
		return false, "Action trop rapide ou profil en chargement"
	end
	local d = PlayerDataStore[player]
	if not d or typeof(upgradeId) ~= "string" then return false, "Invalid request" end
	local def = UpgradesConfig[upgradeId]
	if not def then return false, "Upgrade not found" end

	if isBuyMax == true then
		local count = 0
		while true do
			local lvl = d.Upgrades[upgradeId] or 0
			if lvl >= def.MaxLevel then break end
			local cost = def.GetCost(lvl)
			if d.Credits < cost then break end
			d.Credits -= cost
			d.Upgrades[upgradeId] = lvl + 1
			count += 1
		end
		if count > 0 then
			if upgradeId == "CrystalCondenser" and syncMiningSquadron then
				syncMiningSquadron(player)
			end
			progressQuests(player, "BuyUpgrade", count, upgradeId)
			sync(player)
			return true, "Bought " .. count
		end
		return false, "Not enough Credits"
	else
		local lvl = d.Upgrades[upgradeId] or 0
		if lvl >= def.MaxLevel then return false, "Max level reached" end
		local cost = def.GetCost(lvl)
		if d.Credits < cost then return false, "Not enough Credits" end
		d.Credits -= cost
		d.Upgrades[upgradeId] = lvl + 1
		if upgradeId == "CrystalCondenser" and syncMiningSquadron then
			syncMiningSquadron(player)
		end
		progressQuests(player, "BuyUpgrade", 1, upgradeId)
		sync(player)
		return true, "Purchased 1 level"
	end
end

local pendingContainment: { [Player]: { Uids: { string }, ExpiresAt: number } } = {}

local function resolvePendingContainmentAsLoss(player: Player, shouldSync: boolean?, expectedPending: any?)
	local pending = pendingContainment[player]
	if expectedPending ~= nil and pending ~= expectedPending then
		return nil
	end
	local d = PlayerDataStore[player]
	if not d then
		pendingContainment[player] = nil
		return nil
	end

	local pendingSet: { [string]: boolean } = {}
	if pending and pending.Uids then
		for _, pUid in ipairs(pending.Uids) do
			pendingSet[pUid] = true
		end
	end
	pendingContainment[player] = nil

	local lostUids: { string } = {}
	for i = #(d.Inventory or {}), 1, -1 do
		local it = d.Inventory[i]
		if pendingSet[it.Uid] or it.Unstabilized == true then
			table.insert(lostUids, it.Uid)
			table.remove(d.Inventory, i)
		end
	end

	if #lostUids == 0 then
		return nil
	end

	local lostSet: { [string]: boolean } = {}
	for _, lUid in ipairs(lostUids) do
		lostSet[lUid] = true
	end

	if d.EquippedUids then
		for s = #d.EquippedUids, 1, -1 do
			if lostSet[d.EquippedUids[s]] then
				table.remove(d.EquippedUids, s)
			end
		end
	end
	if d.EquippedUid and lostSet[d.EquippedUid] then
		d.EquippedUid = (d.EquippedUids and d.EquippedUids[1]) or ""
	end

	local lostCount = #lostUids
	local consolationShards = 3 * lostCount
	local consolationCrystals = 2 * lostCount
	d.QuantumShards = (d.QuantumShards or 0) + consolationShards
	d.PackCrystals = (d.PackCrystals or 0) + consolationCrystals

	if shouldSync then
		updateFlexPedestals(player)
		updateSingularityVisual(player)
		updatePlayerSignatureAura(player)
		sync(player)
	end

	return {
		Success = true,
		Stabilized = false,
		Lost = true,
		LostUids = lostUids,
		ConsolationShards = consolationShards,
		ConsolationCrystals = consolationCrystals,
	}
end

-- HANDLER ROLL D'UN TROU NOIR (RNG CORES - 1x, 5x, 10x)
Remotes.Functions.RollBlackHoleFunction.OnServerInvoke = function(player: Player, boxId: unknown, amountRaw: unknown, isTurboRaw: unknown)
	if not Security.IsSessionReady(player) or not Security.CheckRateLimit(player, "Roll", 12, 4) then
		return { Success = false, Error = "Trop de requêtes : patientez un instant." }
	end
	local d = PlayerDataStore[player]
	if not d or typeof(boxId) ~= "string" then return { Success = false, Error = "Profil ou identifiant de boîte invalide" } end
	if amountRaw ~= nil and not isFiniteNumber(amountRaw) then
		return { Success = false, Error = "Quantité invalide" }
	end
	local box = BlackHolesConfig.GetRollBox(boxId)
	if not box then return { Success = false, Error = "Boîte introuvable : " .. tostring(boxId) } end

	local passes = d.OwnedPasses or {}
	local maxAllowedAmount = hasEffectivePass(player, d, "MultiOpen10x") and 10 or (hasEffectivePass(player, d, "MultiOpen5x") and 5 or 1)
	local amount = 1
	if typeof(amountRaw) == "number" then
		amount = math.clamp(math.floor(amountRaw), 1, 50)
	end
	if amount > maxAllowedAmount then
		return {
			Success = false,
			NeedsPass = true,
			Error = string.format("Multi-Roll %dx verrouillé : requiert le Pass Ouverture %dx !", amount, amount > 5 and 10 or 5),
		}
	end
	local isTurbo = (isTurboRaw == true) and hasEffectivePass(player, d, "FastAutoRoll")
	local maxInv = (passes.ExtraSlots100 == true) and 350 or 200
	if #d.Inventory + amount > maxInv then
		return {
			Success = false,
			NeedsPass = true,
			Error = string.format("Inventaire plein (%d/%d) : recyclez vos doublons ou prenez +150 Slots Vault !", #d.Inventory, maxInv),
		}
	end

	if pendingContainment[player] then
		resolvePendingContainmentAsLoss(player, true)
	end

	local boxDim = tonumber(string.match(box.Id, "%d+")) or 1
	if boxDim > (d.Dimension or 1) then
		return { Success = false, Error = string.format("Cette boîte requiert la Dimension %d (actuellement Dimension %d) !", boxDim, d.Dimension or 1) }
	end

	local crystalCost = MonetizationConfig.GetCrystalPackCost(boxDim) * amount
	if (d.PackCrystals or 0) < crystalCost then
		return { Success = false, Error = string.format("Cristaux insuffisants (%d 💎 requis, solde : %d 💎) ! Récoltez les cristaux qui tombent sur l'île !", crystalCost, d.PackCrystals or 0) }
	end

	d.PackCrystals = (d.PackCrystals or 0) - crystalCost
	d.BattlePassXP = (d.BattlePassXP or 0) + (10 * amount)

	local results = {}
	local bestRollInBatch = nil
	local newlyDiscoveredInBatch: { [string]: boolean } = {}
	local batchContainmentUids: { string } = {}

	if not d.PityRare then d.PityRare = {} end
	if not d.PityMythic then d.PityMythic = {} end
	if not d.PityCounters then d.PityCounters = {} end
	local boxKey = box.Id
	local currentPityRare = d.PityRare[boxKey] or 0
	local currentPityMythic = d.PityMythic[boxKey] or d.PityCounters[boxKey] or 0

	for _ = 1, amount do
		currentPityRare += 1
		currentPityMythic += 1

		local chosenSlot = 1
		local chosenTier: number? = nil
		local chosenApexId: string? = nil

		-- 1. Pity Déterministe Mythique / Clé (Slot 4 garanti à 250 tirages)
		if currentPityMythic >= (box.PityMythicThreshold or 250) then
			chosenSlot = 4
			chosenTier = box.TargetMythicTier
			currentPityMythic = 0
		-- 2. Pity Déterministe Rare (Slot 3 garanti à 30 tirages)
		elseif currentPityRare >= (box.PityRareThreshold or 30) then
			chosenSlot = 3
			chosenTier = box.TargetRareTier
			currentPityRare = 0
		else
			-- Tirage normal basé sur les probabilités pures du coffre (sans altération artificielle par la Luck)
			local totalWeight = 0
			for _, p in ipairs(box.Probabilities) do
				totalWeight += p.Weight
			end

			local roll = math.random() * totalWeight
			local cum = 0
			for _, p in ipairs(box.Probabilities) do
				cum += p.Weight
				if roll <= cum then
					chosenSlot = p.SlotIndex
					chosenTier = p.TierId
					chosenApexId = p.ApexId
					break
				end
			end
		end

		-- Reset des compteurs si obtention naturelle
		if chosenSlot == 4 or (chosenTier and chosenTier >= (box.TargetMythicTier or 400)) then
			currentPityMythic = 0
		end
		if chosenSlot == 3 then
			currentPityRare = 0
		end
		-- Slot 5 (Anomalie Apex) : JAMAIS DE PITY (Jackpot Pur, aucun reset ni seuil)

		local bhDef = nil
		if chosenApexId then
			bhDef = BlackHolesConfig.GetBlackHoleById(chosenApexId)
		elseif chosenTier then
			bhDef = BlackHolesConfig.GetRandomBlackHoleByTier(chosenTier)
		end
		if not bhDef then bhDef = BlackHolesConfig.GetRandomBlackHoleByTier(1) end
		assert(bhDef, "Black hole def must exist")

		-- Tirage des Tranches de Pureté & Rangs d'Anomalie (Section 3 du PDF) :
		-- Rang C (60%), B (28%), A (9.5%), S (2.3%), Z (0.2% - Halo Doré)
		-- Jalon Codex 175/270 : Plancher de pureté relevé à 85.0%
		local hasSuperLuck = hasEffectivePass(player, d, "SuperLuckPass") or (serverSuperLuckEndTime > os.time())
		local minPurityFloor = ((d.ClaimedMilestones and (d.ClaimedMilestones["175"] or d.ClaimedMilestones[175])) or hasSuperLuck) and 85.0 or 80.0
		local anomaly = BlackHolesConfig.RollAnomalyPurityAndRank(minPurityFloor)

		local friendCount = (d.ActiveBuffs and tonumber(d.ActiveBuffs.FriendCount)) or 0
		local universeLuckMult = AscensionConfig.GetUniverseMutationLuckMultiplier(d.Universe)
		local friendLuckMult = CoPlay.Config.GetLuckMultiplier(friendCount) * universeLuckMult
		local mutation = BlackHolesConfig.RollMutation(friendLuckMult)
		if hasSuperLuck then
			local mut2 = BlackHolesConfig.RollMutation(friendLuckMult)
			if mut2 and (mut2.ValueMultiplier or 1) > (mutation.ValueMultiplier or 1) then
				mutation = mut2
			end
		end
		local uid = HttpService:GenerateGUID(false)
		d.LastRolledItemUID = uid
		if box.TargetMythicTier then
			local nearBh = BlackHolesConfig.GetRandomBlackHoleByTier(box.TargetMythicTier)
			if nearBh then
				d.LastNearMissBhId = nearBh.Id
			end
		end

		if not d.DiscoveredBlackHoles then d.DiscoveredBlackHoles = {} end
		if not d.Codex then d.Codex = {} end
		if not d.BestRollTier then d.BestRollTier = 1 end
		if not d.StoryQuestId then d.StoryQuestId = 1 end
		if not d.StoryQuestProgress then d.StoryQuestProgress = 0 end
		if d.StoryQuestIntroSeen == nil then d.StoryQuestIntroSeen = false end
		if not d.CompletedStoryQuests then d.CompletedStoryQuests = {} end
		if not d.ActiveContracts or #d.ActiveContracts == 0 then
			d.ActiveContracts = {
				{ Id = "Contract_Crush_Small", Progress = 0, Target = 12, ActionType = "CrushDebris", Claimed = false },
				{ Id = "Contract_Open_Boxes", Progress = 0, Target = 3, ActionType = "OpenBox", Claimed = false },
				{ Id = "Contract_Trigger_Fever", Progress = 0, Target = 1, ActionType = "TriggerFever", Claimed = false },
			}
		end
		if not d.UnlockedLore then d.UnlockedLore = { ["1"] = true } end

		local scrapVal = BlackHolesConfig.GetScrapValue(bhDef.Id, mutation.Id)

		local probWeight = 72
		local slotIndex = 1
		for _, p in ipairs(box.Probabilities) do
			if (p.ApexId and p.ApexId == bhDef.Id) or (p.TierId and p.TierId == bhDef.Tier) then
				probWeight = p.Weight
				slotIndex = p.SlotIndex or 1
				break
			end
		end

		local requiresContainment = (not isTurbo) and ((slotIndex >= 3) or (bhDef.IsApex == true))
		if requiresContainment then
			table.insert(batchContainmentUids, uid)
		end

		local isNew = not d.DiscoveredBlackHoles[bhDef.Id]
		if isNew and not requiresContainment then
			newlyDiscoveredInBatch[bhDef.Id] = true
		end

		local codexKey = bhDef.Id .. ":" .. mutation.Id
		local isCodexNew = not d.Codex[codexKey]
		if isCodexNew and not requiresContainment then
			d.Codex[codexKey] = true
		end

		local chanceNum = 1
		local chanceStr = ""
		if probWeight >= 50 then
			-- Slot 1 (Commun 72%) : affiche 72% (1 in 1.4) au lieu de l'arrondi trompeur 1 in 1
			chanceNum = 1
			chanceStr = string.format("%.0f%% (1 in 1.4)", probWeight)
		elseif probWeight >= 10 then
			-- Slot 2 (Inhabituel 23%) : affiche 23% (1 in 4.3)
			local ratio = math.floor((100 / probWeight) * 10 + 0.5) / 10
			chanceNum = math.floor(100 / probWeight + 0.5)
			chanceStr = string.format("%.0f%% (1 in %.1f)", probWeight, ratio)
		elseif probWeight >= 1 then
			-- Slot 3 (Rare 4.8%) : 1 in 21
			chanceNum = math.floor(100 / probWeight + 0.5)
			chanceStr = string.format("1 in %d", chanceNum)
		else
			-- Slot 4 (Mythique 0.195% -> 1 in 513) & Slot 5 (Apex -> 1 in 20K..10M)
			chanceNum = math.floor(100 / probWeight + 0.5)
			chanceStr = string.format("1 in %s", NumberFormatter.Format(chanceNum))
		end

		-- Application de la Pureté Gravitationnelle (80% à 120%) sur la valeur Cash
		local effectiveDropMult = math.max(1, math.floor(bhDef.DropValueMultiplier * (anomaly.Purity / 100)))
		local exactOddsNum, exactOddsStr = BlackHolesConfig.GetExactDropOdds(bhDef.Id, mutation.Id, box.Id)
		local solarMass, sizePrefix, quirkLabel = BlackHolesConfig.GetSolarMassAndPrefix(bhDef.Id, anomaly.Purity, anomaly.Rank)

		local instStats = BlackHolesConfig.RollInstanceStats(false)
		local itemData = {
			Uid = uid,
			Id = bhDef.Id,
			RolledBoxId = box.Id,
			Name = bhDef.Name,
			Tier = bhDef.Tier,
			SlotIndex = slotIndex,
			RarityName = bhDef.RarityName,
			RarityColor = bhDef.RarityColor,
			SpawnInterval = bhDef.SpawnInterval,
			ItemLuckMultiplier = bhDef.ItemLuckMultiplier,
			DropValueMultiplier = effectiveDropMult,
			BaseDropValueMultiplier = bhDef.DropValueMultiplier,
			OrbsPerDrop = bhDef.OrbsPerDrop or 1,
			ScrapValue = scrapVal,
			IsNew = isNew,
			IsCodexNew = isCodexNew,
			CodexKey = codexKey,
			Mutation = mutation.Id,
			MutationId = mutation.Id,
			MutationName = mutation.Name,
			MutationBadge = mutation.Badge,
			MutationMultiplier = mutation.ValueMultiplier,
			Chance = exactOddsStr,
			ChanceNum = exactOddsNum,
			ExactOddsStr = exactOddsStr,
			ExactOddsNum = exactOddsNum,
			SolarMass = solarMass,
			SizePrefix = sizePrefix,
			QuirkLabel = quirkLabel,
			RequiresContainment = requiresContainment,
			Purity = anomaly.Purity,
			AnomalyRank = anomaly.Rank,
			AnomalyRankName = anomaly.RankName,
			HaloDore = anomaly.HaloDore,
			IsApex = bhDef.IsApex or false,
			Stats = instStats,
		}

		table.insert(d.Inventory, {
			Uid = uid,
			Id = bhDef.Id,
			RolledBoxId = box.Id,
			Mutation = mutation.Id,
			Purity = anomaly.Purity,
			AnomalyRank = anomaly.Rank,
			HaloDore = anomaly.HaloDore,
			Stats = instStats,
			Unstabilized = if requiresContainment then true else nil,
		})

		table.insert(results, itemData)

		if not bestRollInBatch or bhDef.Tier > bestRollInBatch.Tier then
			bestRollInBatch = itemData
		end

		d.BestRollTier = d.BestRollTier or 1
		if not requiresContainment and bhDef.Tier > d.BestRollTier then
			d.BestRollTier = bhDef.Tier
		end
	end

	d.PityRare[boxKey] = currentPityRare
	d.PityMythic[boxKey] = currentPityMythic
	d.PityCounters[boxKey] = currentPityMythic -- Rétrocompatibilité

	if #batchContainmentUids > 0 then
		local newPending = {
			Uids = batchContainmentUids,
			CreatedAt = os.clock(),
			MinWinDuration = 1.15,
			ExpiresAt = os.clock() + 45,
		}
		pendingContainment[player] = newPending
		task.delay(46, function()
			if pendingContainment[player] == newPending and PlayerDataStore[player] then
				resolvePendingContainmentAsLoss(player, true, newPending)
			end
		end)
	end

	for id, _ in pairs(newlyDiscoveredInBatch) do
		d.DiscoveredBlackHoles[id] = true
	end

	updateFlexPedestals(player)
	updateStationCrateVisual(player)
	updatePlayerSignatureAura(player)

	local hasApexPull = false
	local hasMythicPull = false
	local pullHighlightName = ""
	for _, res in ipairs(results) do
		if res.IsApex then
			hasApexPull = true
			pullHighlightName = res.Name
			break
		elseif (res.SlotIndex or 1) >= 4 then
			hasMythicPull = true
			pullHighlightName = res.Name
		end
	end
	if hasApexPull then
		sendRadioComm(player, "ApexPull", "A.R.C.H.I.V.E. // ALERTE APEX", "Anomalie Apex Capturée !", string.format("Distorsion majeure : [%s] stabilisée dans votre inventaire !", pullHighlightName), Color3.fromRGB(255, 215, 0), 5)
	elseif hasMythicPull then
		sendRadioComm(player, "MythicPull", "A.R.C.H.I.V.E. // SINGULARITÉ", "Singularité Mythique !", string.format("Signal rare détecté : [%s] extraite du coffre.", pullHighlightName), Color3.fromRGB(255, 70, 200), 6)
	end

	-- Différer la progression de quête et le sync complet jusqu'à la fin de l'animation de roulette client (fallback 8s)
	if pendingCaseQuests[player] then
		flushPendingCaseQuest(player)
	end

	local pendingBatch = {
		Amount = amount,
		BoxId = box.Id,
		BoxDim = box.Dimension or 1,
		ExpireAt = os.clock() + 10,
	}
	pendingCaseQuests[player] = pendingBatch
	task.delay(8, function()
		if pendingCaseQuests[player] == pendingBatch then
			flushPendingCaseQuest(player)
		end
	end)

	if bestRollInBatch then
		local isGlobalRare = bestRollInBatch.IsApex == true
			or (tonumber(bestRollInBatch.SlotIndex) or 0) >= 4
			or (tonumber(bestRollInBatch.ChanceNum) or 0) >= 400
			or bestRollInBatch.HaloDore == true
			or bestRollInBatch.MutationId == "Glitch"
			or bestRollInBatch.MutationId == "Inked"
			or bestRollInBatch.MutationId == "Antimatter"
		if isGlobalRare then
			local rareEntry = {
				PlayerName = player.DisplayName,
				ItemName = tostring(bestRollInBatch.Name or "Singularité"),
				TierId = tonumber(bestRollInBatch.Tier) or 1,
				Chance = tostring(bestRollInBatch.Chance or "Rare"),
				HighlightColor = typeof(bestRollInBatch.RarityColor) == "Color3" and bestRollInBatch.RarityColor or Color3.fromRGB(255, 215, 0),
				ExpiresAt = os.clock() + 20,
			}
			pendingRareBroadcast[player] = rareEntry
			local fallbackDelay = if isTurbo then 3.0 else 9.0
			task.delay(fallbackDelay, function()
				if pendingRareBroadcast[player] == rareEntry and player.Parent == Players then
					pendingRareBroadcast[player] = nil
					Remotes.Events.GlobalAnnounceEvent:FireAllClients({
						PlayerName = rareEntry.PlayerName,
						ItemName = rareEntry.ItemName,
						TierId = rareEntry.TierId,
						Chance = rareEntry.Chance,
						HighlightColor = rareEntry.HighlightColor,
					})
				end
			end)
		end
	end

	local firstItem = results[1]
	return {
		Success = true,
		Amount = amount,
		Items = results,
		BestItem = bestRollInBatch,
		-- Rétro-compatibilité pour le roll 1x
		Uid = firstItem.Uid,
		Id = firstItem.Id,
		Name = firstItem.Name,
		Tier = firstItem.Tier,
		RarityName = firstItem.RarityName,
		RarityColor = firstItem.RarityColor,
		MutationId = firstItem.MutationId,
		MutationName = firstItem.MutationName,
		MutationBadge = firstItem.MutationBadge,
		Chance = firstItem.Chance,
		Purity = firstItem.Purity,
		AnomalyRank = firstItem.AnomalyRank,
		AnomalyRankName = firstItem.AnomalyRankName,
		HaloDore = firstItem.HaloDore,
		IsApex = firstItem.IsApex,
		PityRare = currentPityRare,
		PityMythic = currentPityMythic,
	}
end

local function flushPendingRareBroadcast(player: Player)
	local pending = pendingRareBroadcast[player]
	if not pending then
		return
	end
	pendingRareBroadcast[player] = nil
	if os.clock() > pending.ExpiresAt or player.Parent ~= Players then
		return
	end
	Remotes.Events.GlobalAnnounceEvent:FireAllClients({
		PlayerName = player.DisplayName,
		ItemName = pending.ItemName,
		TierId = pending.TierId,
		Chance = pending.Chance,
		HighlightColor = pending.HighlightColor,
	})
end

-- HANDLER ÉQUIPEMENT D'UN TROU NOIR
Remotes.Functions.EquipBlackHoleFunction.OnServerInvoke = function(player: Player, uid: unknown, targetSlot: unknown)
	if not Security.IsSessionReady(player) or not Security.CheckRateLimit(player, "InventoryAction", 12, 5) then
		return false, "Action trop rapide ou profil en chargement"
	end
	local d = PlayerDataStore[player]
	if not d or typeof(uid) ~= "string" then return false, "Invalid request" end
	if targetSlot ~= nil and not isFiniteNumber(targetSlot) then
		return false, "Invalid slot"
	end

	local foundItem = nil
	for _, item in ipairs(d.Inventory) do
		if item.Uid == uid then
			foundItem = item
			break
		end
	end
	if not foundItem then return false, "Item introuvable dans l'inventaire" end
	if foundItem.Unstabilized == true then
		return false, "Trou noir instable : terminez d'abord le confinement gravitationnel !"
	end

	local expLocked = getExpeditionLockedSet(d)
	if expLocked[uid] then
		return false, "Ce trou noir est actuellement en expédition !"
	end

	if not d.EquippedUids then d.EquippedUids = {} end
	local maxSlots = getMaxEquippedSlots(d)
	d.MaxEquippedSlots = maxSlots

	-- Remplir les slots 1..8 pour garantir un tableau dense sans trous
	for s = 1, 8 do
		if d.EquippedUids[s] == nil then
			d.EquippedUids[s] = ""
		end
	end

	-- Vérifier si déjà équipé (autoriser le déplacement/échange si targetSlot valide est fourni)
	local alreadySlot: number? = nil
	for s = 1, 8 do
		if d.EquippedUids[s] == uid then
			alreadySlot = s
			break
		end
	end

	if typeof(targetSlot) == "number" and targetSlot >= 1 and targetSlot <= maxSlots then
		if alreadySlot then
			if alreadySlot == targetSlot then
				progressQuests(player, "EquipBlackHole", 1)
				return false, "Ce trou noir est déjà sur cette baie !"
			end
			local prevTargetUid = d.EquippedUids[targetSlot] or ""
			d.EquippedUids[targetSlot] = uid
			d.EquippedUids[alreadySlot] = prevTargetUid
		else
			d.EquippedUids[targetSlot] = uid
		end
	else
		if alreadySlot then
			progressQuests(player, "EquipBlackHole", 1)
			return false, "Ce trou noir est déjà équipé !"
		end
		local inserted = false
		for s = 1, maxSlots do
			if not d.EquippedUids[s] or d.EquippedUids[s] == "" then
				d.EquippedUids[s] = uid
				inserted = true
				break
			end
		end
		if not inserted then
			return false, string.format("Tous les emplacements sont occupés (%d/%d) !", maxSlots, maxSlots)
		end
	end

	local firstEquipped = ""
	for s = 1, maxSlots do
		if d.EquippedUids[s] and d.EquippedUids[s] ~= "" then
			firstEquipped = d.EquippedUids[s]
			break
		end
	end
	d.EquippedUid = firstEquipped ~= "" and firstEquipped or uid
	updateSingularityVisual(player)
	updatePlayerSignatureAura(player)
	progressQuests(player, "EquipBlackHole", 1)
	sync(player)
	return true, "Trou noir équipé avec succès !"
end

-- HANDLER DÉSÉQUIPEMENT D'UN TROU NOIR
Remotes.Functions.UnequipBlackHoleFunction.OnServerInvoke = function(player: Player, uid: unknown)
	if not Security.IsSessionReady(player) or not Security.CheckRateLimit(player, "InventoryAction", 12, 5) then
		return false, "Action trop rapide ou profil en chargement"
	end
	local d = PlayerDataStore[player]
	if not d or typeof(uid) ~= "string" or uid == "" then return false, "Invalid request" end

	if not d.EquippedUids then d.EquippedUids = {} end
	local maxSlots = getMaxEquippedSlots(d)
	d.MaxEquippedSlots = maxSlots

	-- Remplir les slots 1..8 pour garantir un tableau dense
	for s = 1, 8 do
		if d.EquippedUids[s] == nil then
			d.EquippedUids[s] = ""
		end
	end

	local foundSlot = nil
	for s = 1, 8 do
		if d.EquippedUids[s] == uid then
			foundSlot = s
			break
		end
	end

	if not foundSlot then
		return false, "Ce trou noir n'est pas équipé"
	end

	d.EquippedUids[foundSlot] = ""
	local remainingUids: { string } = {}
	for s = 1, maxSlots do
		local u = d.EquippedUids[s]
		if u and u ~= "" then
			table.insert(remainingUids, u)
		end
	end
	d.EquippedUid = remainingUids[1] or ""
	updateSingularityVisual(player)
	sync(player)
	return true, "Trou noir déséquipé"
end

-- HANDLER ÉQUIPER LES MEILLEURS TROUS NOIRS AUTOMATIQUEMENT
Remotes.Functions.EquipBestBlackHolesFunction.OnServerInvoke = function(player: Player)
	if not Security.IsSessionReady(player) or not Security.CheckRateLimit(player, "InventoryAction", 12, 5) then
		return false, "Action trop rapide ou profil en chargement"
	end
	local d = PlayerDataStore[player]
	if not d then return false, "No profile" end

	local maxSlots = getMaxEquippedSlots(d)
	d.MaxEquippedSlots = maxSlots

	-- Trier tout l'inventaire par vrai GPM effectif dans la dimension actuelle, hors expéditions
	local expLocked = getExpeditionLockedSet(d)
	local playerDim = d.Dimension or 1
	local ranked = {}
	for _, item in ipairs(d.Inventory) do
		if expLocked[item.Uid] or item.Unstabilized == true then continue end
		local bh = BlackHolesConfig.GetBlackHoleById(item.Id)
		local originDim = 1
		if bh then
			if bh.OriginBoxId then
				originDim = tonumber(string.match(bh.OriginBoxId, "%d+")) or 1
			else
				originDim = math.clamp(math.ceil((bh.Tier or 1) / 3), 1, 15)
			end
		end
		local _, effGpm = BlackHolesConfig.CalculateBlackHoleGPM(item, d)
		local resGravity = DimensionsConfig.GetResistantGravityMultiplier(playerDim, originDim)
		local score = effGpm * resGravity
		table.insert(ranked, { Uid = item.Uid, Score = score })
	end

	table.sort(ranked, function(a, b)
		return a.Score > b.Score
	end)

	local newEquipped: { string } = {}
	for i = 1, math.min(maxSlots, #ranked) do
		table.insert(newEquipped, ranked[i].Uid)
	end

	d.EquippedUids = newEquipped
	d.EquippedUid = d.EquippedUids[1] or ""
	updateSingularityVisual(player)
	updatePlayerSignatureAura(player)
	progressQuests(player, "EquipBlackHole", 1)
	sync(player)
	return true, string.format("%d meilleurs trous noirs équipés !", #newEquipped)
end

-- HANDLER RECYCLAGE / VENTE D'UN TROU NOIR INDIVIDUEL
local function handleScrap(player: Player, uid: unknown)
	if not Security.IsSessionReady(player) or not Security.CheckRateLimit(player, "InventoryAction", 12, 5) then
		return false, "Action trop rapide ou profil en chargement"
	end
	local d = PlayerDataStore[player]
	if not d or typeof(uid) ~= "string" then return false, "Invalid request" end

	if (d.EquippedUids and table.find(d.EquippedUids, uid)) or d.EquippedUid == uid then
		return false, "Impossible de recycler un trou noir actuellement équipé !"
	end

	local expLocked = getExpeditionLockedSet(d)
	if expLocked[uid] then
		return false, "Impossible de recycler un trou noir actuellement en expédition !"
	end

	local pullLvl = (d.Upgrades and (d.Upgrades.PullFrequency or d.Upgrades.SpawnSpeed)) or 0
	local scrapBonusMult = 1.0 + (0.05 * math.floor(pullLvl / 10))
	local _, cps = calculatePlayerTotalGPM(d)

	for i, item in ipairs(d.Inventory) do
		if item.Uid == uid then
			if item.Unstabilized == true then
				return false, "Impossible de recycler un trou noir non stabilisé !"
			end
			local rawScrap = math.floor(BlackHolesConfig.GetScrapValue(item.Id, item.Mutation) * scrapBonusMult)
			local scrapVal = math.max(rawScrap, math.floor(cps * 1.25))
			table.remove(d.Inventory, i)
			d.Credits += scrapVal
			sync(player)
			return true, scrapVal
		end
	end
	return false, "Item not found"
end

Remotes.Functions.ScrapBlackHoleFunction.OnServerInvoke = handleScrap
Remotes.Functions.DeleteBlackHoleFunction.OnServerInvoke = handleScrap

-- HANDLER RECYCLAGE EN LOT (BATCH)
Remotes.Functions.ScrapBatchFunction.OnServerInvoke = function(player: Player, uids: unknown)
	if not Security.IsSessionReady(player) or not Security.CheckRateLimit(player, "InventoryAction", 12, 5) then
		return false, "Action trop rapide ou profil en chargement"
	end
	local d = PlayerDataStore[player]
	if not d or typeof(uids) ~= "table" then return false, "Invalid request" end

	local equippedSet: { [string]: boolean } = {}
	if d.EquippedUids then
		for _, eq in ipairs(d.EquippedUids) do equippedSet[eq] = true end
	end
	if d.EquippedUid then equippedSet[d.EquippedUid] = true end

	local expLocked = getExpeditionLockedSet(d)
	local uidSet: { [string]: boolean } = {}
	for _, u in ipairs(uids :: { any }) do
		if typeof(u) == "string" and not equippedSet[u] and not expLocked[u] then
			uidSet[u] = true
		end
	end

	local totalGains = 0
	local scrappedCount = 0
	local remaining = {}

	local pullLvl = (d.Upgrades and (d.Upgrades.PullFrequency or d.Upgrades.SpawnSpeed)) or 0
	local scrapBonusMult = 1.0 + (0.05 * math.floor(pullLvl / 10))
	local _, cps = calculatePlayerTotalGPM(d)

	for _, item in ipairs(d.Inventory) do
		if uidSet[item.Uid] and not item.Unstabilized then
			local rawScrap = math.floor(BlackHolesConfig.GetScrapValue(item.Id, item.Mutation) * scrapBonusMult)
			local scrapVal = math.max(rawScrap, math.floor(cps * 1.25))
			totalGains += scrapVal
			scrappedCount += 1
		else
			table.insert(remaining, item)
		end
	end

	d.Inventory = remaining
	d.Credits += totalGains
	sync(player)
	return true, totalGains, scrappedCount
end

-- HANDLER RECYCLAGE RAPIDE DES DOUBLONS (TRI PAR PURETÉ, GARDE 1 EXEMPLAIRE PAR ESPÈCE/MUTATION)
Remotes.Functions.ScrapDuplicatesFunction.OnServerInvoke = function(player: Player)
	if not Security.IsSessionReady(player) or not Security.CheckRateLimit(player, "InventoryAction", 12, 5) then
		return false, "Action trop rapide ou profil en chargement"
	end
	local d = PlayerDataStore[player]
	if not d then return false, "No profile" end

	local equippedSet: { [string]: boolean } = {}
	if d.EquippedUids then
		for _, eq in ipairs(d.EquippedUids) do equippedSet[eq] = true end
	end
	if d.EquippedUid then equippedSet[d.EquippedUid] = true end

	local keptCounts: { [string]: number } = {}
	local toKeep = {}
	local scrappedUids: { string } = {}
	local totalGains = 0
	local scrappedCount = 0

	local pullLvl = (d.Upgrades and (d.Upgrades.PullFrequency or d.Upgrades.SpawnSpeed)) or 0
	local scrapBonusMult = 1.0 + (0.05 * math.floor(pullLvl / 10))
	local _, cps = calculatePlayerTotalGPM(d)

	-- 1. Garder en priorité absolue TOUS les items équipés ou en expédition et les comptabiliser dans keptCounts
	local expLocked = getExpeditionLockedSet(d)
	local unequipped = {}
	for _, item in ipairs(d.Inventory) do
		if equippedSet[item.Uid] or expLocked[item.Uid] or item.Unstabilized == true then
			table.insert(toKeep, item)
			local mutId = item.Mutation or "Normal"
			local key = item.Id .. "_" .. mutId
			keptCounts[key] = (keptCounts[key] or 0) + 1
		else
			table.insert(unequipped, item)
		end
	end

	-- 2. Trier les non-équipés par Pureté décroissante pour toujours garder le meilleur exemplaire
	table.sort(unequipped, function(a, b)
		return (a.Purity or 70) > (b.Purity or 70)
	end)

	local maxKeep = 1
	for _, item in ipairs(unequipped) do
		local mutId = item.Mutation or "Normal"
		local key = item.Id .. "_" .. mutId
		local curCount = keptCounts[key] or 0
		if curCount < maxKeep then
			keptCounts[key] = curCount + 1
			table.insert(toKeep, item)
		else
			local rawScrap = math.floor(BlackHolesConfig.GetScrapValue(item.Id, mutId) * scrapBonusMult)
			local scrapVal = math.max(rawScrap, math.floor(cps * 1.25))
			totalGains += scrapVal
			scrappedCount += 1
			table.insert(scrappedUids, item.Uid)
		end
	end

	d.Inventory = toKeep
	d.Credits += totalGains
	sync(player)
	return true, totalGains, scrappedCount, scrappedUids
end

-- HANDLER FORGE À MUTATIONS (FUSION 5 VERS 1 — SACRIFICE LES 5 PLUS FAIBLES EN PURETÉ)
Remotes.Functions.ForgeMutationFunction.OnServerInvoke = function(player: Player, targetBhId: unknown, targetMutation: unknown)
	if not Security.IsSessionReady(player) or not Security.CheckRateLimit(player, "Forge", 8, 3) then
		return false, "Action trop rapide ou profil en chargement"
	end
	local d = PlayerDataStore[player]
	if not d or typeof(targetBhId) ~= "string" or typeof(targetMutation) ~= "string" then
		return false, "Requête invalide"
	end

	local nextMut = Mutations.GetNextMutation(targetMutation)
	if not nextMut then
		return false, "Cette mutation est déjà au rang ultime !"
	end

	local equippedSet: { [string]: boolean } = {}
	if d.EquippedUids then
		for _, eq in ipairs(d.EquippedUids) do equippedSet[eq] = true end
	end
	if d.EquippedUid then equippedSet[d.EquippedUid] = true end

	-- Collecter tous les doublons non équipés et hors expédition, puis trier par Pureté croissante pour sacrifier les 5 plus faibles
	local expLocked = getExpeditionLockedSet(d)
	local candidates: { { Index: number, Purity: number, Stats: any } } = {}
	for i, item in ipairs(d.Inventory) do
		if item.Id == targetBhId and item.Mutation == targetMutation and not equippedSet[item.Uid] and not expLocked[item.Uid] and not item.Unstabilized then
			table.insert(candidates, { Index = i, Purity = item.Purity or 70.0, Stats = item.Stats })
		end
	end

	if #candidates < 5 then
		return false, string.format("Il vous faut 5 exemplaires non équipés (actuellement : %d/5)", #candidates)
	end

	table.sort(candidates, function(a, b)
		return a.Purity < b.Purity
	end)

	local matchingIndices: { number } = {}
	local maxInputPurity = 70.0
	local bestStats = { MassBonus = 1.0, SpeedBonus = 1.0, LuckBonus = 1.0 }
	for k = 1, 5 do
		local c = candidates[k]
		table.insert(matchingIndices, c.Index)
		if c.Purity > maxInputPurity then
			maxInputPurity = c.Purity
		end
		if c.Stats then
			bestStats.MassBonus = math.max(bestStats.MassBonus, c.Stats.MassBonus or 1.0)
			bestStats.SpeedBonus = math.max(bestStats.SpeedBonus, c.Stats.SpeedBonus or 1.0)
			bestStats.LuckBonus = math.max(bestStats.LuckBonus, c.Stats.LuckBonus or 1.0)
		end
	end
	table.sort(matchingIndices)

	local bhDef = BlackHolesConfig.GetBlackHoleById(targetBhId)
	local baseScrapCost = (bhDef and bhDef.ScrapValue or 12) * 3
	-- Jalon Codex 30 (-10%) + Jetons d'Antimatière (-1% par tranche de 10 jetons, cap -40%)
	local codexDiscount = (d.ClaimedMilestones and (d.ClaimedMilestones["30"] or d.ClaimedMilestones[30])) and 0.90 or 1.0
	local tokenDiscount = math.max(0.60, 1.0 - (math.floor((d.AntimatterTokens or 0) / 10) * 0.01))
	local scrapCost = math.floor(baseScrapCost * codexDiscount * tokenDiscount)
	if d.Credits < scrapCost then
		return false, string.format("Crédits insuffisants pour financer le coût en Scrap de la Forge ($%s requis)", NumberFormatter.Format(scrapCost))
	end

	d.Credits -= scrapCost

	-- Retirer les 5 doublons (en partant de la fin pour ne pas décaler les indices)
	for idx = 5, 1, -1 do
		table.remove(d.Inventory, matchingIndices[idx])
	end

	-- Créer le trou noir avec la mutation supérieure, Pureté >= 95% et Stats forgées améliorées
	local newUid = HttpService:GenerateGUID(false)
	local guaranteedFloor = math.max(95.0, maxInputPurity + 3.0)
	local anomaly = BlackHolesConfig.RollAnomalyPurityAndRank(guaranteedFloor)
	local forgedStats = BlackHolesConfig.RollInstanceStats(true, bestStats)

	local newItem = {
		Uid = newUid,
		Id = targetBhId,
		Mutation = nextMut,
		Purity = anomaly.Purity,
		AnomalyRank = anomaly.Rank,
		HaloDore = anomaly.HaloDore,
		Stats = forgedStats,
	}
	table.insert(d.Inventory, newItem)

	local codexKey = targetBhId .. ":" .. nextMut
	d.Codex[codexKey] = true
	d.DiscoveredBlackHoles[targetBhId] = true

	local mutDef = Mutations.GetMutationById(nextMut)

	progressQuests(player, "ForgeMutation", 1)
	sync(player)
	return true, string.format("🔥 FORGE RÉUSSIE ! %s [%s] (Rang %s, %.1f%%)", bhDef and bhDef.Name or targetBhId, mutDef and mutDef.Name or nextMut, anomaly.Rank, anomaly.Purity)
end

-- HANDLER REROLL DES SOUS-STATS & TRAIT PASSIF (COÛT : 10 JETONS D'ANTIMATIÈRE)
Remotes.Functions.RerollBlackHoleStatsFunction.OnServerInvoke = function(player: Player, targetUid: unknown)
	if not Security.IsSessionReady(player) or not Security.CheckRateLimit(player, "RerollStats", 8, 3) then
		return false, "Action trop rapide ou profil en chargement"
	end
	local d = PlayerDataStore[player]
	if not d or typeof(targetUid) ~= "string" then return false, "Requête invalide" end

	local cost = 10
	if (d.AntimatterTokens or 0) < cost then
		return false, string.format("Il faut %d Jetons d'Antimatière pour relancer les stats", cost)
	end

	for _, item in ipairs(d.Inventory) do
		if item.Uid == targetUid then
			if item.Unstabilized == true then
				return false, "Impossible de relancer les stats d'un trou noir non stabilisé !"
			end
			d.AntimatterTokens -= cost
			item.Stats = BlackHolesConfig.RollInstanceStats(false)
			updateSingularityVisual(player)
			progressQuests(player, "RerollStats", 1)
			local traitDef = BlackHolesConfig.GetQuantumTrait(item.Stats.TraitId)
			return true, string.format("🎲 Stats relancées ! Trait : %s", traitDef and traitDef.Badge or item.Stats.TraitId)
		end
	end
	return false, "Trou noir introuvable"
end

-- =========================================================================
-- EXPÉDITIONS SPATIALES & CHAMBRES DE RÉSONANCE
-- =========================================================================
Remotes.Functions.StartExpeditionFunction.OnServerInvoke = function(player: Player, chamberId: unknown, durationId: unknown, uids: unknown)
	if not Security.IsSessionReady(player) or not Security.CheckRateLimit(player, "Expedition", 8, 3) then
		return false, "Action trop rapide ou profil en chargement"
	end
	local d = PlayerDataStore[player]
	if not d or not isFiniteNumber(chamberId) or typeof(durationId) ~= "string" or typeof(uids) ~= "table" then
		return false, "Requête d'expédition invalide"
	end

	local cId = math.floor(chamberId)
	local chamberDef = ExpeditionsConfig.GetChamberById(cId)
	if not chamberDef then
		return false, "Chambre de résonance inconnue"
	end

	local unlocked, lockReason = ExpeditionsConfig.IsChamberUnlocked(cId, d)
	if not unlocked then
		return false, lockReason
	end

	if not d.ActiveExpeditions then
		d.ActiveExpeditions = {}
	end
	local cKey = tostring(cId)
	if d.ActiveExpeditions[cKey] ~= nil then
		return false, "Cette chambre est déjà en cours d'expédition !"
	end

	local durDef = ExpeditionsConfig.GetDurationById(durationId)
	if not durDef then
		return false, "Durée d'expédition invalide"
	end

	local equippedSet: { [string]: boolean } = {}
	if d.EquippedUids then
		for _, eq in ipairs(d.EquippedUids) do
			if typeof(eq) == "string" and eq ~= "" then
				equippedSet[eq] = true
			end
		end
	end
	if d.EquippedUid and d.EquippedUid ~= "" then
		equippedSet[d.EquippedUid] = true
	end

	local expLocked = getExpeditionLockedSet(d)
	local invByUid: { [string]: OwnedBlackHole } = {}
	for _, item in ipairs(d.Inventory) do
		invByUid[item.Uid] = item
	end

	local validatedUids: { string } = {}
	local seen: { [string]: boolean } = {}
	for _, rawUid in ipairs(uids :: { any }) do
		if typeof(rawUid) ~= "string" or rawUid == "" then
			return false, "UID de trou noir invalide"
		end
		if seen[rawUid] then
			return false, "Doublon détecté dans la sélection"
		end
		seen[rawUid] = true
		if not invByUid[rawUid] then
			return false, "Un trou noir sélectionné est introuvable dans l'inventaire"
		end
		if invByUid[rawUid].Unstabilized == true then
			return false, "Impossible d'envoyer un trou noir non stabilisé en expédition !"
		end
		if equippedSet[rawUid] then
			return false, "Impossible d'envoyer un trou noir équipé en expédition !"
		end
		if expLocked[rawUid] then
			return false, "Un trou noir sélectionné est déjà dans une autre chambre !"
		end
		table.insert(validatedUids, rawUid)
	end

	if #validatedUids == 0 or #validatedUids > chamberDef.MaxSlots then
		return false, string.format("Sélectionnez entre 1 et %d trous noirs de réserve", chamberDef.MaxSlots)
	end

	local now = os.time()
	d.ActiveExpeditions[cKey] = {
		ChamberId = cId,
		DurationId = durDef.Id,
		StartTime = now,
		EndTime = now + durDef.DurationSeconds,
		BlackHoleUids = validatedUids,
		DimensionAtStart = d.Dimension or 1,
	}

	progressQuests(player, "StartExpedition", 1)
	sync(player)
	return true, string.format("🚀 Expédition lancée (%s • %s) !", chamberDef.Name, durDef.Label)
end

Remotes.Functions.ClaimExpeditionFunction.OnServerInvoke = function(player: Player, chamberId: unknown)
	if not Security.IsSessionReady(player) or not Security.CheckRateLimit(player, "Expedition", 8, 3) then
		return false, "Action trop rapide ou profil en chargement"
	end
	local d = PlayerDataStore[player]
	if not d or not isFiniteNumber(chamberId) then
		return false, "Requête invalide"
	end

	local cId = math.floor(chamberId)
	local cKey = tostring(cId)
	local exp = d.ActiveExpeditions and d.ActiveExpeditions[cKey]
	if not exp then
		return false, "Aucune expédition active dans cette chambre"
	end

	local now = os.time()
	if now < (exp.EndTime or 0) then
		return false, string.format("Expédition encore en cours (%ds restantes)", math.max(1, exp.EndTime - now))
	end

	local invByUid: { [string]: OwnedBlackHole } = {}
	for _, item in ipairs(d.Inventory) do
		invByUid[item.Uid] = item
	end

	local items: { OwnedBlackHole } = {}
	for _, uid in ipairs(exp.BlackHoleUids or {}) do
		if invByUid[uid] then
			table.insert(items, invByUid[uid])
		end
	end

	local effectiveDim = math.max(d.Dimension or 1, exp.DimensionAtStart or 1)
	local rewards = ExpeditionsConfig.RollExpeditionRewards(effectiveDim, exp.DurationId, items)

	local _, cps = calculatePlayerTotalGPM(d)
	local cashReward = math.floor(cps * (rewards.CashSeconds or 0))
	rewards.Cash = cashReward

	d.PackCrystals = (d.PackCrystals or 0) + rewards.PackCrystals
	d.Credits = (d.Credits or 0) + cashReward
	d.QuantumShards = (d.QuantumShards or 0) + rewards.QuantumShards
	d.AntimatterTokens = (d.AntimatterTokens or 0) + rewards.AntimatterTokens
	d.ActiveExpeditions[cKey] = nil

	sync(player)
	if rewards.BonusTag == "JACKPOT" then
		sendRadioComm(player, "ExpeditionJackpot", "SONDE // JACKPOT", "Transmission Critique !", string.format("Butin x1.75 (+%d 💎, +1 ⚛️ Antimatière) ramené de la Strate %d !", rewards.PackCrystals, effectiveDim), Color3.fromRGB(0, 255, 180), 8)
	end
	return true, rewards
end

Remotes.Functions.CancelExpeditionFunction.OnServerInvoke = function(player: Player, chamberId: unknown)
	if not Security.IsSessionReady(player) or not Security.CheckRateLimit(player, "Expedition", 8, 3) then
		return false, "Action trop rapide ou profil en chargement"
	end
	local d = PlayerDataStore[player]
	if not d or not isFiniteNumber(chamberId) then
		return false, "Requête invalide"
	end

	local cId = math.floor(chamberId)
	local cKey = tostring(cId)
	if not d.ActiveExpeditions or not d.ActiveExpeditions[cKey] then
		return false, "Aucune expédition active dans cette chambre"
	end

	d.ActiveExpeditions[cKey] = nil
	sync(player)
	return true, "Expédition annulée. Trous Noirs libérés en réserve."
end

-- HANDLER DE CONSULTATION DU SHOP R$ (VALIDATION QUÊTE NEUTRE)
Remotes.Events.VisitShopEvent.OnServerEvent:Connect(function(player: Player)
	if not Security.IsSessionReady(player) or not Security.CheckRateLimit(player, "VisitShop", 4, 1) then
		return
	end
	progressQuests(player, "VisitShop", 1)
end)

-- Système de Rebirth retiré : les Baies se débloquent désormais via les Dimensions !

-- HANDLER ACHAT DE DIMENSION (Condition Codex 75%)
Remotes.Functions.BuyDimensionFunction.OnServerInvoke = function(player: Player, targetDimId: unknown)
	if not Security.IsSessionReady(player) or not Security.CheckRateLimit(player, "Progression", 6, 2) then
		return false, "Action trop rapide ou profil en chargement"
	end
	local d = PlayerDataStore[player]
	if not d or not isFiniteNumber(targetDimId) then return false, "Invalid argument" end
	if targetDimId ~= d.Dimension + 1 then return false, "Vous devez débloquer les dimensions dans l'ordre" end
	local dimDef = DimensionsConfig.GetDimensionById(targetDimId)
	if not dimDef then return false, "Dimension inconnue" end

	-- Vérifier la condition Two-Tier 75% du Codex de la dimension actuelle (sans soft-lock hardcore RNG)
	local unlockStatus = CodexConfig.CheckDimensionUnlock(d.Dimension, d.Codex or {})
	if not unlockStatus.CanProgress then
		return false, unlockStatus.Reason or "Conditions du Codex non remplies pour progresser"
	end

	if d.Credits < dimDef.Cost then
		return false, "Crédits insuffisants pour briser la barrière dimensionnelle"
	end

	d.Credits -= dimDef.Cost
	d.Dimension = targetDimId
	local oldSlots = d.MaxEquippedSlots or 1
	d.MaxEquippedSlots = getMaxEquippedSlots(d)
	if d.MaxEquippedSlots > oldSlots then
		updateSingularityVisual(player)
		sendRadioComm(player, "BayUnlock", "A.R.C.H.I.V.E.", string.format("Baie #%d Débloquée !", d.MaxEquippedSlots), string.format("La Dimension %d a activé la Baie #%d de votre station.", targetDimId, d.MaxEquippedSlots), Color3.fromRGB(0, 255, 170), 5)
	end
	if not d.UnlockedLore then d.UnlockedLore = {} end
	d.UnlockedLore[tostring(targetDimId)] = true
	if not (d :: any).SeenDimensionCinematics then (d :: any).SeenDimensionCinematics = {} end
	local seenCinematics = (d :: any).SeenDimensionCinematics
	local isFirstUnlock = not seenCinematics[tostring(targetDimId)]
	seenCinematics[tostring(targetDimId)] = true
	progressQuests(player, "ReachDimension", 1, tostring(targetDimId))
	
	-- Déclenchement de la cinématique narrative de franchissement lors du premier déblocage
	local hasUnlockCinematic = isFirstUnlock and QuestsLoreConfig.GetDimensionUnlockCinematic(targetDimId) ~= nil
	local shouldPromptOptIn = (targetDimId == 3 and not d.NotificationOptInShown)
	if shouldPromptOptIn then
		d.NotificationOptInShown = true
	end

	if hasUnlockCinematic then
		task.delay(0.6, function()
			if player.Parent then
				if shouldPromptOptIn then
					Loyalty.PendingNotificationOptIn[player] = true
				end
				Remotes.Events.QuestCinematicEvent:FireClient(player, "DimensionUnlocked", targetDimId)
			end
		end)
		if shouldPromptOptIn then
			task.delay(45, function()
				if Loyalty.PendingNotificationOptIn[player] and player.Parent then
					Loyalty.PendingNotificationOptIn[player] = nil
					Remotes.Events.QuestCinematicEvent:FireClient(player, "PromptNotificationOptIn", targetDimId)
				end
			end)
		end
	elseif shouldPromptOptIn then
		task.delay(0.8, function()
			if player.Parent then
				Remotes.Events.QuestCinematicEvent:FireClient(player, "PromptNotificationOptIn", targetDimId)
			end
		end)
	end

	updateStationCrateVisual(player)
	if syncMiningSquadron then
		syncMiningSquadron(player)
	end
	sync(player)
	return true, "Vous avez pénétré dans : " .. dimDef.Name
end

-- HANDLER ASCENSION (UNIVERS II+ — VERROUILLÉ JUSQU'À LA DIMENSION 15 + CODEX D15 75% + $25.0 Qa)
Remotes.Functions.AscendFunction.OnServerInvoke = function(player: Player)
	if not Security.IsSessionReady(player) or not Security.CheckRateLimit(player, "Progression", 4, 1) then
		return false, "Action trop rapide ou profil en chargement"
	end
	local d = PlayerDataStore[player]
	if not d then return false, "Profil introuvable" end

	if (d.Dimension or 1) < AscensionConfig.REQUIRED_DIMENSION then
		return false, string.format("Vous devez atteindre la Dimension %d avant d'Ascensionner !", AscensionConfig.REQUIRED_DIMENSION)
	end

	local codexStatus = CodexConfig.CheckDimensionUnlock(AscensionConfig.REQUIRED_DIMENSION, d.Codex or {})
	if not codexStatus.CanProgress then
		return false, codexStatus.Reason or "Complétez d'abord 75% du Codex de la Dimension 15 !"
	end

	if (d.Credits or 0) < AscensionConfig.ASCENSION_CREDITS_COST then
		return false, string.format("Coût d'Ascension insuffisant ($%s requis) !", NumberFormatter.Format(AscensionConfig.ASCENSION_CREDITS_COST))
	end

	-- Résoudre proprement tout confinement en attente avant réinitialisation d'inventaire
	if pendingContainment[player] then
		pendingContainment[player] = nil
	end

	local nextUniverse = AscensionConfig.ClampUniverse(d.Universe) + 1
	d.Universe = nextUniverse
	d.Dimension = 1
	d.Credits = 200
	d.AntimatterTokens = (d.AntimatterTokens or 0) + AscensionConfig.ANTIMATTER_REWARD
	d.PackCrystals = math.max(d.PackCrystals or 0, AscensionConfig.MIN_STARTING_CRYSTALS)
	d.ActiveExpeditions = {}
	d.Upgrades = {
		PullFrequency = 0,
		CrystalCondenser = 0,
		AnomalyLuck = 0,
		FeverOvercharge = 0,
	}
	d.PityCounters = {}
	d.PityRare = {}
	d.PityMythic = {}
	d.FeverMeter = 0
	d.IsFeverActive = false
	d.PendingOfflineReport = nil

	local starterUid = HttpService:GenerateGUID(false)
	d.Inventory = {
		{
			Uid = starterUid,
			Id = "T1_Fissure",
			Mutation = "Normal",
			Purity = 100.0,
			AnomalyRank = "A",
			HaloDore = false,
		},
	}
	d.EquippedUid = starterUid
	d.EquippedUids = { starterUid, "", "", "", "", "", "", "" }
	d.MaxEquippedSlots = getMaxEquippedSlots(d)
	d.BestRollTier = 1
	d.LastRolledItemUID = starterUid
	d.LastNearMissBhId = nil
	if not d.DiscoveredBlackHoles then d.DiscoveredBlackHoles = {} end
	d.DiscoveredBlackHoles["T1_Fissure"] = true
	if not d.Codex then d.Codex = {} end
	d.Codex["T1_Fissure:Normal"] = true

	local roman = AscensionConfig.FormatRoman(nextUniverse)
	local gpmMult = AscensionConfig.GetUniverseGpmMultiplier(nextUniverse)
	local luckMult = AscensionConfig.GetUniverseMutationLuckMultiplier(nextUniverse)

	updateSingularityVisual(player)
	updateFlexPedestals(player)
	updateStationCrateVisual(player)
	updatePlayerSignatureAura(player)
	if syncMiningSquadron then
		syncMiningSquadron(player)
	end
	evaluateRetroactiveStoryQuest(player, d, true)
	sync(player)
	savePlayerData(player)
	if GlobalLB.Publish then
		task.spawn(GlobalLB.Publish, player, true)
	end

	Remotes.Events.GlobalAnnounceEvent:FireAllClients({
		PlayerName = player.DisplayName,
		ShowToAll = true,
		Text = string.format("🌌 ASCENSION MULTIVERSELLE ! %s ENTRE EN UNIVERS %s (×%.0f GPM) !", string.upper(player.DisplayName), roman, gpmMult),
		TierName = "UNIVERS " .. roman,
		TierColor = { 215, 110, 255 },
	})
	sendRadioComm(
		player,
		"Ascension_" .. tostring(nextUniverse),
		"A.R.C.H.I.V.E. // MULTIVERS",
		"Ascension Univers " .. roman,
		string.format("Transfert accompli ! Bonus permanents : ×%.0f GPM & ×%.2f Luck Mutations (+%d ⚛️).", gpmMult, luckMult, AscensionConfig.ANTIMATTER_REWARD),
		Color3.fromRGB(215, 110, 255),
		1
	)

	return true, string.format("⚡ ASCENSION UNIVERS %s RÉUSSIE ! +%d ⚛️ Jetons d'Antimatière !", roman, AscensionConfig.ANTIMATTER_REWARD)
end

Remotes.Functions.GetPlayerDataFunction.OnServerInvoke = function(player: Player)
	if not Security.CheckRateLimit(player, "GetPlayerData", 10, 3) then
		return nil
	end
	local d = PlayerDataStore[player]
	if not d then return nil end
	d.PaidRandomRestricted = Security.IsPaidRandomRestricted(player)
	return buildSanitizedPlayerPayload(d, player)
end

do
	local function grantCodexEntryReward(d: any, cps: number, entryKey: string): (boolean, number, number, string?)
		if not d.Codex or not d.Codex[entryKey] then
			return false, 0, 0, nil
		end
		if not d.ClaimedCodexRewards then
			d.ClaimedCodexRewards = {}
		end
		if d.ClaimedCodexRewards[entryKey] then
			return false, 0, 0, nil
		end

		local entry = CodexConfig.GetEntryByKey(entryKey)
		if not entry and CodexConfig.GetEntry then
			entry = CodexConfig.GetEntry(entryKey)
		end
		if not entry then
			return false, 0, 0, nil
		end

		d.ClaimedCodexRewards[entryKey] = true
		local rawCodexCash = (entry.RewardCredits or 0) + (entry.RewardScrap or 0)
		local codexCash = math.max(rawCodexCash, math.floor(cps * (entry.IsApex and 45 or 9)))
		local shards = entry.RewardQuantumShards or 0
		d.Credits = (d.Credits or 0) + codexCash
		if shards > 0 then
			d.QuantumShards = (d.QuantumShards or 0) + shards
		end

		return true, codexCash, shards, entry.Name
	end

	-- HANDLER RÉCLAMATION D'UNE RÉCOMPENSE DE DÉCOUVERTE DU CODEX
	Remotes.Functions.ClaimCodexRewardFunction.OnServerInvoke = function(player: Player, entryKey: unknown)
		if not Security.IsSessionReady(player) or not Security.CheckRateLimit(player, "CodexClaim", 12, 4) then
			return false, "Action trop rapide ou profil en chargement"
		end
		local d = PlayerDataStore[player]
		if not d or typeof(entryKey) ~= "string" then return false, "Invalid argument" end
		if not d.Codex or not d.Codex[entryKey] then
			return false, "Cette anomalie n'a pas encore été découverte !"
		end
		if not d.ClaimedCodexRewards then d.ClaimedCodexRewards = {} end
		if d.ClaimedCodexRewards[entryKey] then
			return false, "Récompense déjà réclamée"
		end

		local _, cps = calculatePlayerTotalGPM(d)
		local ok, codexCash, shards, entryName = grantCodexEntryReward(d, cps, entryKey)
		if not ok then
			return false, "Entrée introuvable"
		end

		sync(player)

		return true, codexCash, shards, entryName, 0
	end

	-- HANDLER RÉCLAMATION GROUPÉE DE TOUTES LES RÉCOMPENSES DU CODEX
	Remotes.Functions.ClaimAllCodexRewardsFunction.OnServerInvoke = function(player: Player)
		if not Security.IsSessionReady(player) or not Security.CheckRateLimit(player, "CodexClaim", 6, 2) then
			return { Success = false, ClaimedCount = 0, TotalCash = 0, TotalShards = 0 }
		end
		local d = PlayerDataStore[player]
		if not d then
			return { Success = false, ClaimedCount = 0, TotalCash = 0, TotalShards = 0 }
		end
		if not d.Codex then
			return { Success = true, ClaimedCount = 0, TotalCash = 0, TotalShards = 0 }
		end
		if not d.ClaimedCodexRewards then
			d.ClaimedCodexRewards = {}
		end

		local _, cps = calculatePlayerTotalGPM(d)
		local count = 0
		local totalCash = 0
		local totalShards = 0

		for entryKey, unlocked in pairs(d.Codex) do
			if unlocked == true and typeof(entryKey) == "string" then
				local ok, cash, shards = grantCodexEntryReward(d, cps, entryKey)
				if ok then
					count += 1
					totalCash += cash
					totalShards += shards
				end
			end
		end

		if count > 0 then
			sync(player)
		end

		return {
			Success = true,
			ClaimedCount = count,
			TotalCash = totalCash,
			TotalShards = totalShards,
		}
	end
end

-- HANDLER RÉCLAMATION D'UN JALON DU CODEX (MILESTONE)
Remotes.Functions.ClaimCodexMilestoneFunction.OnServerInvoke = function(player: Player, threshold: unknown)
	if not Security.IsSessionReady(player) or not Security.CheckRateLimit(player, "CodexClaim", 8, 3) then
		return false, "Action trop rapide ou profil en chargement"
	end
	local d = PlayerDataStore[player]
	if not d or not isFiniteNumber(threshold) then return false, "Invalid argument" end

	local count = 0
	if d.Codex then
		for _ in pairs(d.Codex) do count += 1 end
	end
	if count < threshold then
		return false, "Jalon non atteint (" .. count .. "/" .. threshold .. ")"
	end

	if not d.ClaimedMilestones then d.ClaimedMilestones = {} end
	local strKey = tostring(threshold)
	if d.ClaimedMilestones[strKey] or d.ClaimedMilestones[threshold] then
		return false, "Jalon déjà réclamé"
	end

	local targetMilestone = nil
	for _, m in ipairs(CodexConfig.GetMilestones()) do
		if m.Threshold == threshold then
			targetMilestone = m
			break
		end
	end
	if not targetMilestone then return false, "Jalon introuvable" end

	d.ClaimedMilestones[strKey] = true
	d.ClaimedMilestones[threshold] = true
	if (targetMilestone.QuantumShards or 0) > 0 then
		d.QuantumShards = (d.QuantumShards or 0) + targetMilestone.QuantumShards
	end
	if (targetMilestone.FreeInventorySlots or 0) > 0 then
		d.MaxEquippedSlots = getMaxEquippedSlots(d)
	end
	sync(player)

	return true, 0, targetMilestone.QuantumShards or 0, targetMilestone.Title
end

-- HANDLER RÉCLAMATION CADEAU DE TEMPS DE JEU (AFK)
Remotes.Functions.ClaimPlaytimeRewardFunction.OnServerInvoke = function(player: Player, rewardId: unknown)
	if not Security.IsSessionReady(player) or not Security.CheckRateLimit(player, "ClaimReward", 8, 3) then
		return false, "Action trop rapide ou profil en chargement"
	end
	local d = PlayerDataStore[player]
	if not d or not isFiniteNumber(rewardId) then return false, "Invalid argument" end

	local reward = PlaytimeConfig.GetRewardById(rewardId)
	if not reward then return false, "Cadeau introuvable" end

	if not d.SessionStartTime then d.SessionStartTime = os.time() end
	local elapsed = os.time() - d.SessionStartTime
	if elapsed < reward.Seconds then
		return false, "Temps de jeu requis non atteint"
	end

	if not d.ClaimedPlaytimeRewards then d.ClaimedPlaytimeRewards = {} end
	local strKey = tostring(rewardId)
	if d.ClaimedPlaytimeRewards[strKey] or d.ClaimedPlaytimeRewards[rewardId] then
		return false, "Cadeau déjà réclamé"
	end

	d.ClaimedPlaytimeRewards[strKey] = true
	d.ClaimedPlaytimeRewards[rewardId] = true

	-- Calcul dynamique du Cash basé sur le CPS du joueur
	local cps = calculatePlayerCPS(d)
	local cashAwarded = math.max(reward.MinCashFloor or 0, math.floor(cps * (reward.CpsMultiplier or 0)))
	d.Credits += cashAwarded

	-- Calcul de la Ferraille (Scrap)
	local scrapAwarded = reward.Scrap or 0
	local highestBox = getPlayerHighestUnlockedBox(d)
	if reward.HasForgeScrapCost then
		local bhTarget = BlackHolesConfig.GetBlackHoleByTier(highestBox.TargetRareTier or 3)
		local baseScrap = bhTarget and bhTarget.ScrapValue or 30
		local forgeCost = baseScrap * 8
		scrapAwarded += forgeCost
	end
	if scrapAwarded > 0 then
		d.Credits += scrapAwarded -- Crédits/Ferraille
	end

	-- Éclats Quantiques (🔮) & Cristaux de Pack (💎)
	local shardsAwarded = reward.QuantumShards or 0
	d.QuantumShards = (d.QuantumShards or 0) + shardsAwarded
	local packCrystalsAwarded = 3 + ((reward.Id or 1) * 2)
	d.PackCrystals = (d.PackCrystals or 0) + packCrystalsAwarded
	d.BattlePassXP = (d.BattlePassXP or 0) + 15

	-- Récompenses Bonus indexées sur le plus haut coffre débloqué (sans skip de progression)
	local bonusSummary = nil
	if reward.BonusType == "Pity" then
		if not d.PityRare then d.PityRare = {} end
		d.PityRare[highestBox.Id] = (d.PityRare[highestBox.Id] or 0) + (reward.BonusParam or 5)
		bonusSummary = string.format("+%d Pity sur %s", reward.BonusParam or 5, highestBox.Name)
	elseif reward.BonusType == "Fever" then
		d.FeverMeter = 100
		d.IsFeverActive = true
		Remotes.Events.FeverStateChangedEvent:FireClient(player, true, reward.BonusParam or 10)
		task.delay(reward.BonusParam or 10, function()
			if d.IsFeverActive then
				d.IsFeverActive = false
				d.FeverMeter = 0
				Remotes.Events.FeverStateChangedEvent:FireClient(player, false, 0)
				sync(player)
			end
		end)
		bonusSummary = "Fever Overdrive (10s) Actif !"
	elseif reward.BonusType == "RankA" then
		-- 1x tirage garanti Rang A+ sur le coffre max débloqué
		local targetTier = highestBox.TargetRareTier or 3
		local bhDef = BlackHolesConfig.GetBlackHoleByTier(targetTier) or BlackHolesConfig.GetBlackHoleByTier(1)
		if bhDef then
			local anomaly = BlackHolesConfig.RollAnomalyPurityAndRank(105.0) -- Force Rang A minimum (105.0%+)
			local mut = BlackHolesConfig.RollMutation()
			local uid = HttpService:GenerateGUID(false)
			local effectiveDrop = math.max(1, math.floor(bhDef.DropValueMultiplier * (anomaly.Purity / 100)))
			local instStats = BlackHolesConfig.RollInstanceStats(false)
			table.insert(d.Inventory, {
				Uid = uid,
				Id = bhDef.Id,
				Mutation = mut.Id,
				Purity = anomaly.Purity,
				AnomalyRank = anomaly.Rank,
				HaloDore = anomaly.HaloDore,
				Stats = instStats,
			})
			d.DiscoveredBlackHoles[bhDef.Id] = true
			if not d.Codex then d.Codex = {} end
		if not d.DiscoveredBlackHoles then d.DiscoveredBlackHoles = {} end
		if not d.BestRollTier then d.BestRollTier = 1 end
		if not d.StoryQuestId then d.StoryQuestId = 1 end
		if not d.StoryQuestProgress then d.StoryQuestProgress = 0 end
		if d.StoryQuestIntroSeen == nil then d.StoryQuestIntroSeen = false end
		if not d.CompletedStoryQuests then d.CompletedStoryQuests = {} end
		if not d.ActiveContracts or #d.ActiveContracts == 0 then
			d.ActiveContracts = {
				{ Id = "Contract_Crush_Small", Progress = 0, Target = 12, ActionType = "CrushDebris", Claimed = false },
				{ Id = "Contract_Open_Boxes", Progress = 0, Target = 3, ActionType = "OpenBox", Claimed = false },
				{ Id = "Contract_Trigger_Fever", Progress = 0, Target = 1, ActionType = "TriggerFever", Claimed = false },
			}
		end
		if not d.UnlockedLore then d.UnlockedLore = { ["1"] = true } end
			d.Codex[bhDef.Id .. ":" .. mut.Id] = true
			bonusSummary = string.format("1x %s [%s] (Rang %s %.1f%%) obtenu !", bhDef.Name, mut.Name, anomaly.Rank, anomaly.Purity)
		end
	elseif reward.BonusType == "LuckPotion" then
		if not d.ActiveBuffs then
			d.ActiveBuffs = { LuckBoostEndTime = 0, SpeedBoostEndTime = 0 }
		end
		local dur = reward.BonusParam or 300
		local now = os.time()
		d.ActiveBuffs.LuckBoostEndTime = math.max(d.ActiveBuffs.LuckBoostEndTime, now) + dur
		bonusSummary = "Potion de Chance Cosmique activée (5 min) !"
	elseif reward.BonusType == "RareOrHigher" then
		-- 1x tirage garanti Slot 3 (Rare) ou supérieur sur le coffre max débloqué
		-- On tire parmi les slots >= 3 du coffre max (Slot 3: Rare, Slot 4: Mythique/Clé, Slot 5: Apex si applicable)
		local highSlots = {}
		local highWeight = 0
		for _, p in ipairs(highestBox.Probabilities) do
			if p.SlotIndex >= 3 then
				table.insert(highSlots, p)
				highWeight += p.Weight
			end
		end

		local chosenDef = nil
		if #highSlots > 0 and highWeight > 0 then
			local roll = math.random() * highWeight
			local cum = 0
			for _, p in ipairs(highSlots) do
				cum += p.Weight
				if roll <= cum then
					if p.ApexId then
						chosenDef = BlackHolesConfig.GetBlackHoleById(p.ApexId)
					elseif p.TierId then
						chosenDef = BlackHolesConfig.GetRandomBlackHoleByTier(p.TierId)
					end
					break
				end
			end
		end

		if not chosenDef then
			local targetTier = highestBox.TargetRareTier or 3
			chosenDef = BlackHolesConfig.GetRandomBlackHoleByTier(targetTier) or BlackHolesConfig.GetRandomBlackHoleByTier(1)
		end

		local bhDef = chosenDef
		if bhDef then
			local minPurityFloor = (d.ClaimedMilestones and (d.ClaimedMilestones["175"] or d.ClaimedMilestones[175])) and 85.0 or 80.0
			local anomaly = BlackHolesConfig.RollAnomalyPurityAndRank(minPurityFloor)
			local mut = BlackHolesConfig.RollMutation()
			local uid = HttpService:GenerateGUID(false)
			local instStats = BlackHolesConfig.RollInstanceStats(false)
			table.insert(d.Inventory, {
				Uid = uid,
				Id = bhDef.Id,
				Mutation = mut.Id,
				Purity = anomaly.Purity,
				AnomalyRank = anomaly.Rank,
				HaloDore = anomaly.HaloDore,
				Stats = instStats,
			})
			d.DiscoveredBlackHoles[bhDef.Id] = true
			if not d.Codex then d.Codex = {} end
		if not d.DiscoveredBlackHoles then d.DiscoveredBlackHoles = {} end
		if not d.BestRollTier then d.BestRollTier = 1 end
		if not d.StoryQuestId then d.StoryQuestId = 1 end
		if not d.StoryQuestProgress then d.StoryQuestProgress = 0 end
		if d.StoryQuestIntroSeen == nil then d.StoryQuestIntroSeen = false end
		if not d.CompletedStoryQuests then d.CompletedStoryQuests = {} end
		if not d.ActiveContracts or #d.ActiveContracts == 0 then
			d.ActiveContracts = {
				{ Id = "Contract_Crush_Small", Progress = 0, Target = 12, ActionType = "CrushDebris", Claimed = false },
				{ Id = "Contract_Open_Boxes", Progress = 0, Target = 3, ActionType = "OpenBox", Claimed = false },
				{ Id = "Contract_Trigger_Fever", Progress = 0, Target = 1, ActionType = "TriggerFever", Claimed = false },
			}
		end
		if not d.UnlockedLore then d.UnlockedLore = { ["1"] = true } end
			d.Codex[bhDef.Id .. ":" .. mut.Id] = true
			bonusSummary = string.format("1x %s [%s] (Slot 3+ Garanti) obtenu !", bhDef.Name, mut.Name)
		end
	end

	-- Cycle Playtime infini : si les 7 cadeaux du cycle ont été réclamés, on relance un nouveau cycle
	local claimedInCycle = 0
	for _, ptDef in ipairs(PlaytimeConfig.GetRewards()) do
		if d.ClaimedPlaytimeRewards[tostring(ptDef.Id)] or d.ClaimedPlaytimeRewards[ptDef.Id] then
			claimedInCycle += 1
		end
	end
	if claimedInCycle >= #PlaytimeConfig.GetRewards() then
		d.ClaimedPlaytimeRewards = {}
		d.SessionStartTime = os.time()
		bonusSummary = (bonusSummary or reward.Title) .. " (Nouveau cycle Playtime !)"
	end

	sync(player)
	return true, cashAwarded, shardsAwarded, scrapAwarded, bonusSummary or reward.Title
end

-- HANDLER ACHAT BOOST QUANTIQUE
Remotes.Functions.BuyQuantumBoostFunction.OnServerInvoke = function(player: Player, boostId: unknown)
	if not Security.IsSessionReady(player) or not Security.CheckRateLimit(player, "QuantumBoost", 8, 3) then
		return false, "Action trop rapide ou profil en chargement"
	end
	local d = PlayerDataStore[player]
	if not d or typeof(boostId) ~= "string" then return false, "Invalid argument" end

	local boost = PlaytimeConfig.GetBoost(boostId)
	if not boost then return false, "Boost introuvable" end

	if not d.QuantumShards then d.QuantumShards = 0 end
	if d.QuantumShards < boost.CostShards then
		return false, "Éclats Quantiques insuffisants"
	end

	if not d.ActiveBuffs then
		d.ActiveBuffs = { LuckBoostEndTime = 0, SpeedBoostEndTime = 0 }
	end

	local now = os.time()
	if boost.Id == "InstantFever" then
		if d.IsFeverActive then
			return false, "Mode Fever déjà actif !"
		end
		local cdEnd = ((d.ActiveBuffs :: any).InstantFeverCooldownEndTime :: number?) or 0
		if cdEnd > now then
			return false, string.format("Recharge Surcharge Fever (%ds)", cdEnd - now)
		end
	end

	d.QuantumShards -= boost.CostShards

	if boost.Id == "LuckPotion" then
		d.ActiveBuffs.LuckBoostEndTime = math.max(d.ActiveBuffs.LuckBoostEndTime, now) + boost.DurationSeconds
	elseif boost.Id == "SpeedPotion" then
		d.ActiveBuffs.SpeedBoostEndTime = math.max(d.ActiveBuffs.SpeedBoostEndTime, now) + boost.DurationSeconds
	elseif boost.Id == "InstantFever" then
		local feverLvl = (d.Upgrades and (d.Upgrades.FeverOvercharge or d.Upgrades.EnergyOvercharge or d.Upgrades.FeverDuration)) or 0
		local dur = UpgradesConfig.FeverOvercharge.GetEffect(feverLvl);
		(d.ActiveBuffs :: any).InstantFeverCooldownEndTime = now + math.ceil(dur) + 75
		d.FeverMeter = 100
		d.IsFeverActive = true
		progressQuests(player, "TriggerFever", 1)
		Remotes.Events.FeverStateChangedEvent:FireClient(player, true, dur)
		task.delay(dur, function()
			if d and PlayerDataStore[player] == d and d.IsFeverActive then
				d.IsFeverActive = false
				d.FeverMeter = 0
				Remotes.Events.FeverStateChangedEvent:FireClient(player, false, 0)
				sync(player)
			end
		end)
	end

	sync(player)
	return true, boost.Name, d.QuantumShards
end

local applyPlayerCosmetics3D: ((Player) -> ())? = nil

-- PILIER 3 : COFFRES EXCLUSIFS DE FIDÉLITÉ (SOLAIRE J3 & OMÉGA J7/HEBDO)
function Loyalty.UnlockCosmetic(d: PlayerData, cosmeticId: string)
	if not d.UnlockedLoyaltyCosmetics then d.UnlockedLoyaltyCosmetics = {} end
	if not d.EquippedLoyaltyCosmetics then d.EquippedLoyaltyCosmetics = {} end
	d.UnlockedLoyaltyCosmetics[cosmeticId] = true
	local cDef = Loyalty.Config.GetLoyaltyCosmetic(cosmeticId)
	if cDef and cDef.Slot == "Trail" then
		for otherId, otherDef in pairs(Loyalty.Config.GetLoyaltyCosmetics()) do
			if otherDef.Slot == "Trail" and otherId ~= cosmeticId then
				d.EquippedLoyaltyCosmetics[otherId] = false
			end
		end
	end
	d.EquippedLoyaltyCosmetics[cosmeticId] = true
end

function Loyalty.rollExclusiveLoyaltyCrate(player: Player, crateKind: string)
	local d = PlayerDataStore[player]
	if not d then return nil end

	local box = getPlayerHighestUnlockedBox(d)
	local meta = Loyalty.Config.GetCrateMeta(crateKind)
	local modifiedProbs = Loyalty.Config.BuildCrateProbabilities(box.Probabilities, crateKind)

	local totalWeight = 0
	for _, p in ipairs(modifiedProbs) do
		totalWeight += (p.Weight or 0)
	end

	local chosenSlot = modifiedProbs[1] and modifiedProbs[1].SlotIndex or 3
	local chosenTier: number? = modifiedProbs[1] and modifiedProbs[1].TierId or box.TargetRareTier
	local chosenApexId: string? = modifiedProbs[1] and modifiedProbs[1].ApexId or nil

	if totalWeight > 0 then
		local r = math.random() * totalWeight
		local cum = 0
		for _, p in ipairs(modifiedProbs) do
			cum += (p.Weight or 0)
			if r <= cum then
				chosenSlot = p.SlotIndex or chosenSlot
				chosenTier = p.TierId
				chosenApexId = p.ApexId
				break
			end
		end
	end

	local bhDef = nil
	if chosenApexId then
		bhDef = BlackHolesConfig.GetBlackHoleById(chosenApexId)
	elseif chosenTier then
		bhDef = BlackHolesConfig.GetRandomBlackHoleByTier(chosenTier)
	end
	if not bhDef then
		bhDef = BlackHolesConfig.GetRandomBlackHoleByTier(box.TargetRareTier or 1) or BlackHolesConfig.GetRandomBlackHoleByTier(1)
	end
	assert(bhDef, "Black hole def must exist for loyalty crate")

	local friendCount = (d.ActiveBuffs and tonumber(d.ActiveBuffs.FriendCount)) or 0
	local universeLuckMult = AscensionConfig.GetUniverseMutationLuckMultiplier(d.Universe)
	local friendLuckMult = CoPlay.Config.GetLuckMultiplier(friendCount) * universeLuckMult
	local mutation = BlackHolesConfig.RollMutation(meta.MutationLuckMult * friendLuckMult)
	local anomaly = BlackHolesConfig.RollAnomalyPurityAndRank(meta.MinPurityFloor)
	local instStats = BlackHolesConfig.RollInstanceStats(false)
	local uid = HttpService:GenerateGUID(false)

	if not d.DiscoveredBlackHoles then d.DiscoveredBlackHoles = {} end
	if not d.Codex then d.Codex = {} end

	local isNew = not d.DiscoveredBlackHoles[bhDef.Id]
	local codexKey = bhDef.Id .. ":" .. mutation.Id
	local isCodexNew = not d.Codex[codexKey]

	d.DiscoveredBlackHoles[bhDef.Id] = true
	d.Codex[codexKey] = true
	d.BestRollTier = math.max(d.BestRollTier or 1, bhDef.Tier or 1)

	table.insert(d.Inventory, {
		Uid = uid,
		Id = bhDef.Id,
		RolledBoxId = box.Id,
		Mutation = mutation.Id,
		Purity = anomaly.Purity,
		AnomalyRank = anomaly.Rank,
		HaloDore = anomaly.HaloDore,
		Stats = instStats,
	})

	local scrapVal = BlackHolesConfig.GetScrapValue(bhDef.Id, mutation.Id)
	local effectiveDropMult = math.max(1, math.floor(bhDef.DropValueMultiplier * (anomaly.Purity / 100)))
	local exactOddsNum, exactOddsStr = BlackHolesConfig.GetExactDropOdds(bhDef.Id, mutation.Id, box.Id)
	local solarMass, sizePrefix, quirkLabel = BlackHolesConfig.GetSolarMassAndPrefix(bhDef.Id, anomaly.Purity, anomaly.Rank)

	local wonItem = {
		Uid = uid,
		Id = bhDef.Id,
		RolledBoxId = box.Id,
		Name = bhDef.Name,
		Tier = bhDef.Tier,
		SlotIndex = chosenSlot,
		RarityName = bhDef.RarityName,
		RarityColor = bhDef.RarityColor,
		SpawnInterval = bhDef.SpawnInterval,
		ItemLuckMultiplier = bhDef.ItemLuckMultiplier,
		DropValueMultiplier = effectiveDropMult,
		BaseDropValueMultiplier = bhDef.DropValueMultiplier,
		OrbsPerDrop = bhDef.OrbsPerDrop or 1,
		ScrapValue = scrapVal,
		IsNew = isNew,
		IsCodexNew = isCodexNew,
		CodexKey = codexKey,
		Mutation = mutation.Id,
		MutationId = mutation.Id,
		MutationName = mutation.Name,
		MutationBadge = mutation.Badge,
		MutationMultiplier = mutation.ValueMultiplier,
		Chance = exactOddsStr,
		ChanceNum = exactOddsNum,
		ExactOddsStr = exactOddsStr,
		ExactOddsNum = exactOddsNum,
		SolarMass = solarMass,
		SizePrefix = sizePrefix,
		QuirkLabel = quirkLabel,
		RequiresContainment = false,
		Purity = anomaly.Purity,
		AnomalyRank = anomaly.Rank,
		AnomalyRankName = anomaly.RankName,
		HaloDore = anomaly.HaloDore,
		IsApex = bhDef.IsApex or false,
		Stats = instStats,
	}

	local boxDefOut = {
		Id = box.Id,
		Name = string.format("%s (D%d)", meta.DisplayPrefix, d.Dimension or 1),
		Cost = box.Cost,
		Color = meta.Color,
		Description = box.Description,
		Probabilities = modifiedProbs,
		PityRareThreshold = box.PityRareThreshold,
		PityMythicThreshold = box.PityMythicThreshold,
		TargetRareTier = box.TargetRareTier,
		TargetMythicTier = box.TargetMythicTier,
		ApexId = box.ApexId,
		ApexWeight = box.ApexWeight,
	}

	updateFlexPedestals(player)
	updateStationCrateVisual(player)
	updatePlayerSignatureAura(player)
	evaluateRetroactiveStoryQuest(player, d, true)
	sync(player)

	return {
		BoxDef = boxDefOut,
		WonItem = wonItem,
	}
end

Loyalty.Remotes.ClaimDailyStreak.OnServerInvoke = function(player: Player)
	if not Security.IsSessionReady(player) or not Security.CheckRateLimit(player, "Loyalty", 6, 2) then
		return { Success = false, Error = "Action trop rapide ou profil en chargement" }
	end
	local d = PlayerDataStore[player]
	if not d then return { Success = false, Error = "Profil introuvable" } end

	local now = os.time()
	local eval = Loyalty.Config.EvaluateStreakState(d.StreakDay, d.LastStreakClaimDayUtc, now)
	if not eval.CanClaim then
		return {
			Success = false,
			Error = "Récompense déjà réclamée aujourd'hui !",
			NextClaimIn = eval.SecondsUntilNextClaim,
		}
	end

	local claimDay = eval.NextClaimDay
	local reward = Loyalty.Config.GetDailyReward(claimDay)
	if not reward then
		return { Success = false, Error = "Récompense journalière introuvable" }
	end

	d.StreakDay = claimDay
	d.LastStreakClaimDayUtc = eval.TodayUtc
	d.TotalStreakDaysClaimed = (d.TotalStreakDaysClaimed or 0) + 1

	local cratesList = {}
	local cosmeticUnlocked = nil

	if reward.PackCrystals and reward.PackCrystals > 0 then
		d.PackCrystals = (d.PackCrystals or 0) + reward.PackCrystals
	end
	if reward.QuantumShards and reward.QuantumShards > 0 then
		d.QuantumShards = (d.QuantumShards or 0) + reward.QuantumShards
	end
	if reward.AntimatterTokens and reward.AntimatterTokens > 0 then
		d.AntimatterTokens = (d.AntimatterTokens or 0) + reward.AntimatterTokens
	end
	if (reward.LuckPotionSeconds or 0) > 0 or (reward.SpeedPotionSeconds or 0) > 0 then
		if not d.ActiveBuffs then
			d.ActiveBuffs = { LuckBoostEndTime = 0, SpeedBoostEndTime = 0, OverclockEndTime = 0, OverclockCooldownEndTime = 0 }
		end
		if (reward.LuckPotionSeconds or 0) > 0 then
			d.ActiveBuffs.LuckBoostEndTime = math.max(d.ActiveBuffs.LuckBoostEndTime or 0, now) + (reward.LuckPotionSeconds :: number)
		end
		if (reward.SpeedPotionSeconds or 0) > 0 then
			d.ActiveBuffs.SpeedBoostEndTime = math.max(d.ActiveBuffs.SpeedBoostEndTime or 0, now) + (reward.SpeedPotionSeconds :: number)
		end
	end

	if (reward.IonizedDuplicatesCount or 0) > 0 then
		local dimBox = getPlayerHighestUnlockedBox(d)
		local slot12Tiers = {}
		for _, p in ipairs(dimBox.Probabilities) do
			if (p.SlotIndex == 1 or p.SlotIndex == 2) and p.TierId then
				table.insert(slot12Tiers, p.TierId)
			end
		end
		local chosenTier = slot12Tiers[math.random(1, math.max(1, #slot12Tiers))] or 1
		local speciesDef = BlackHolesConfig.GetRandomBlackHoleByTier(chosenTier) or BlackHolesConfig.GetBlackHoleByTier(1)
		if speciesDef then
			if not d.DiscoveredBlackHoles then d.DiscoveredBlackHoles = {} end
			if not d.Codex then d.Codex = {} end
			d.DiscoveredBlackHoles[speciesDef.Id] = true
			d.Codex[speciesDef.Id .. ":Ionized"] = true
			for _ = 1, (reward.IonizedDuplicatesCount :: number) do
				local anomaly = BlackHolesConfig.RollAnomalyPurityAndRank(80.0)
				local instStats = BlackHolesConfig.RollInstanceStats(false)
				table.insert(d.Inventory, {
					Uid = HttpService:GenerateGUID(false),
					Id = speciesDef.Id,
					RolledBoxId = dimBox.Id,
					Mutation = "Ionized",
					Purity = anomaly.Purity,
					AnomalyRank = anomaly.Rank,
					HaloDore = anomaly.HaloDore,
					Stats = instStats,
				})
			end
			d.BestRollTier = math.max(d.BestRollTier or 1, speciesDef.Tier or 1)
			evaluateRetroactiveStoryQuest(player, d, true)
		end
	end

	if reward.CosmeticId then
		Loyalty.UnlockCosmetic(d, reward.CosmeticId)
		cosmeticUnlocked = reward.CosmeticId
		if applyPlayerCosmetics3D then
			applyPlayerCosmetics3D(player)
		end
		updatePlayerSignatureAura(player)
	end

	if reward.CrateKind and (reward.CrateCount or 0) > 0 then
		for _ = 1, (reward.CrateCount :: number) do
			local rolled = Loyalty.rollExclusiveLoyaltyCrate(player, reward.CrateKind)
			if rolled then
				table.insert(cratesList, rolled)
			end
		end
	end

	sync(player)
	return {
		Success = true,
		ClaimedDay = claimDay,
		TotalStreakDaysClaimed = d.TotalStreakDaysClaimed,
		CosmeticUnlocked = cosmeticUnlocked,
		Crates = cratesList,
		BoxDef = cratesList[1] and cratesList[1].BoxDef or nil,
		WonItem = cratesList[1] and cratesList[1].WonItem or nil,
		Message = string.format("🔥 Jour %d réclamé : %s !", claimDay, reward.Description),
	}
end

Loyalty.Remotes.ClaimWeeklyLoyalty.OnServerInvoke = function(player: Player, milestoneDaysRaw: unknown)
	if not Security.IsSessionReady(player) or not Security.CheckRateLimit(player, "Loyalty", 6, 2) then
		return { Success = false, Error = "Action trop rapide ou profil en chargement" }
	end
	local d = PlayerDataStore[player]
	if not d or not isFiniteNumber(milestoneDaysRaw) then
		return { Success = false, Error = "Requête invalide" }
	end

	local milestone = Loyalty.Config.GetWeeklyMilestone(math.floor(milestoneDaysRaw))
	if not milestone then
		return { Success = false, Error = "Palier hebdomadaire inconnu" }
	end

	local totalClaimed = d.TotalStreakDaysClaimed or 0
	if totalClaimed < milestone.Days then
		return { Success = false, Error = string.format("Requiert %d jours cumulés (%d/%d)", milestone.Days, totalClaimed, milestone.Days) }
	end

	if not d.ClaimedWeeklyLoyalty then d.ClaimedWeeklyLoyalty = {} end
	if d.ClaimedWeeklyLoyalty[milestone.Key] or d.ClaimedWeeklyLoyalty[milestone.Days] then
		return { Success = false, Error = "Palier déjà réclamé !" }
	end

	d.ClaimedWeeklyLoyalty[milestone.Key] = true
	Loyalty.UnlockCosmetic(d, milestone.CosmeticId)

	local cratesList = {}
	if milestone.CrateKind and milestone.CrateCount > 0 then
		for _ = 1, milestone.CrateCount do
			local rolled = Loyalty.rollExclusiveLoyaltyCrate(player, milestone.CrateKind)
			if rolled then
				table.insert(cratesList, rolled)
			end
		end
	end

	if applyPlayerCosmetics3D then
		applyPlayerCosmetics3D(player)
	end
	updatePlayerSignatureAura(player)
	sync(player)

	return {
		Success = true,
		MilestoneDays = milestone.Days,
		CosmeticUnlocked = milestone.CosmeticId,
		Crates = cratesList,
		BoxDef = cratesList[1] and cratesList[1].BoxDef or nil,
		WonItem = cratesList[1] and cratesList[1].WonItem or nil,
		Message = string.format("🏆 Palier %s débloqué : %s !", milestone.Title, milestone.Description),
	}
end

Loyalty.Remotes.ToggleLoyaltyCosmetic.OnServerInvoke = function(player: Player, cosmeticIdRaw: unknown)
	if not Security.IsSessionReady(player) or not Security.CheckRateLimit(player, "Loyalty", 8, 3) then
		return { Success = false, Error = "Action trop rapide ou profil en chargement" }
	end
	local d = PlayerDataStore[player]
	if not d or typeof(cosmeticIdRaw) ~= "string" then
		return { Success = false, Error = "Requête invalide" }
	end
	local cDef = Loyalty.Config.GetLoyaltyCosmetic(cosmeticIdRaw)
	if not cDef then
		return { Success = false, Error = "Cosmétique introuvable" }
	end
	if not d.UnlockedLoyaltyCosmetics or d.UnlockedLoyaltyCosmetics[cosmeticIdRaw] ~= true then
		return { Success = false, Error = "Cosmétique non débloqué" }
	end

	if not d.EquippedLoyaltyCosmetics then d.EquippedLoyaltyCosmetics = {} end
	local newState = not (d.EquippedLoyaltyCosmetics[cosmeticIdRaw] == true)
	if newState and cDef.Slot == "Trail" then
		for otherId, otherDef in pairs(Loyalty.Config.GetLoyaltyCosmetics()) do
			if otherDef.Slot == "Trail" and otherId ~= cosmeticIdRaw then
				d.EquippedLoyaltyCosmetics[otherId] = false
			end
		end
	end
	d.EquippedLoyaltyCosmetics[cosmeticIdRaw] = newState

	if applyPlayerCosmetics3D then
		applyPlayerCosmetics3D(player)
	end
	updatePlayerSignatureAura(player)
	sync(player)

	return {
		Success = true,
		CosmeticId = cosmeticIdRaw,
		Equipped = newState,
		Message = string.format("%s %s !", cDef.Name, newState and "équipé" or "retiré"),
	}
end

Loyalty.Remotes.ClaimOfflineCondenser.OnServerInvoke = function(player: Player)
	if not Security.IsSessionReady(player) or not Security.CheckRateLimit(player, "Loyalty", 6, 2) then
		return { Success = false, Error = "Action trop rapide ou profil en chargement" }
	end
	local d = PlayerDataStore[player]
	if not d then
		return { Success = false, Error = "Profil introuvable" }
	end
	local report = d.PendingOfflineReport
	if not report or report.Eligible ~= true or (tonumber(report.Credits) or 0) <= 0 then
		return { Success = false, Error = "Aucune production hors-ligne à récupérer" }
	end

	local creditsAwarded = math.floor(report.Credits)
	d.Credits = (d.Credits or 0) + creditsAwarded
	d.PendingOfflineReport = nil
	d.LastSeenTimestamp = os.time()
	sync(player)

	return {
		Success = true,
		Credits = creditsAwarded,
		Message = string.format("⚡ Condenseur Hors-Ligne collecté : +$%s !", NumberFormatter.Format(creditsAwarded)),
	}
end

-- CALCUL DE LA VITESSE D'ÉJECTION POUR UN SLOT SPÉCIFIQUE
local function getSlotSpeed(data: PlayerData, slotIdx: number): number
	local uid = data.EquippedUids and data.EquippedUids[slotIdx]
	local baseInterval = 3.00
	local speedDivisor = 1.0

	if uid then
		for _, it in ipairs(data.Inventory) do
			if it.Uid == uid then
				local bh = BlackHolesConfig.GetBlackHoleById(it.Id)
				local mut = Mutations.GetMutationById(it.Mutation) or Mutations.GetMutationById("Normal")
				if bh then
					local role = BlackHolesConfig.GetSpeciesRole(bh)
					baseInterval = bh.SpawnInterval * role.CadenceMod
				end
				local speedStat = (it.Stats and it.Stats.SpeedBonus) or 1.0
				if mut then speedDivisor = mut.SpeedDivisor * speedStat end
				break
			end
		end
	end

	local upgradeLvl = (data.Upgrades and (data.Upgrades.PullFrequency or data.Upgrades.SpawnSpeed)) or 0
	-- Bonus Jalon Codex 110/270 (+15% Cycle Frequency / Vitesse sur le diviseur asymptotique)
	local speedDivisorBonus = (data.ClaimedMilestones and (data.ClaimedMilestones["110"] or data.ClaimedMilestones[110])) and 0.15 or 0.0

	local milestoneMult = 1.12 ^ math.floor(upgradeLvl / 9)
	local finalSpeed = math.max(0.05, baseInterval / (speedDivisor * (((1 + (upgradeLvl * 0.07)) * milestoneMult) + speedDivisorBonus)))
	if data.ActiveBuffs and (data.ActiveBuffs.SpeedBoostEndTime > os.time()) then
		finalSpeed = math.max(0.05, finalSpeed * 0.5)
	end
	-- Bonus Surcharge Manuelle (+25% vitesse = cycle divisé par 1.25)
	if data.ActiveBuffs and data.ActiveBuffs.OverclockEndTime and (data.ActiveBuffs.OverclockEndTime > os.time()) then
		finalSpeed = math.max(0.05, finalSpeed / 1.25)
	end
	-- Bonus Événement Cosmique Onde Zéro-G (+20% vitesse)
	if (activeCosmicEventEndTime > os.time()) and (activeCosmicEventId == "LowGravity") then
		finalSpeed = math.max(0.05, finalSpeed / 1.20)
	end
	if data.IsFeverActive then
		return math.max(0.05, finalSpeed / 2.8)
	end
	return finalSpeed
end

-- LOGIQUE D'ÉJECTION ET D'ÉCRASEMENT DES DÉBRIS POUR UN SLOT SPÉCIFIQUE
local function doRollForSlot(player: Player, slotIdx: number)
	local d = PlayerDataStore[player]
	if not d then return end

	local uid = d.EquippedUids and d.EquippedUids[slotIdx]
	if not uid then return end

	local item = nil
	for _, it in ipairs(d.Inventory) do
		if it.Uid == uid then
			item = it
			break
		end
	end
	if not item then return end

	local bh = BlackHolesConfig.GetBlackHoleById(item.Id)
	local mut = Mutations.GetMutationById(item.Mutation) or Mutations.GetMutationById("Normal")
	if not bh or not mut then return end

	local role = BlackHolesConfig.GetSpeciesRole(bh)
	local stats = item.Stats or {}
	local massStat = stats.MassBonus or 1.0
	local luckStat = stats.LuckBonus or 1.0
	local traitId = stats.TraitId or ""

	local isSolarFlare = (activeCosmicEventEndTime > os.time()) and (activeCosmicEventId == "SolarFlare")

	-- Distorsion Spatiale / Luck Débris (Rôle + SubStat + Upgrades + Jalon Codex 65)
	local upgradeLvl = (d.Upgrades and (d.Upgrades.AnomalyLuck or d.Upgrades.SpatialDistortion or d.Upgrades.Luck)) or 0
	local milestoneLuckMultTier = 1.12 ^ math.floor(upgradeLvl / 9)
	local upgradeLuckBonus = (1 + (upgradeLvl * 0.06)) * milestoneLuckMultTier
	local codexLuckBonus = (d.ClaimedMilestones and (d.ClaimedMilestones["65"] or d.ClaimedMilestones[65])) and 1.15 or 1.0
	local speciesLuckMult = (bh.ItemLuckMultiplier and math.min(2.0, 1.0 + (bh.ItemLuckMultiplier - 1.0) * 0.15) or 1.0) * role.LuckMod * luckStat
	local friendCount = (d.ActiveBuffs and tonumber(d.ActiveBuffs.FriendCount)) or 0
	local friendLuckMult = CoPlay.Config.GetLuckMultiplier(friendCount)
	local friendGpmMult = CoPlay.Config.GetGpmMultiplier(friendCount)
	local universeLuckMult = AscensionConfig.GetUniverseMutationLuckMultiplier(d.Universe)

	local totalDropLuck = upgradeLuckBonus * codexLuckBonus * speciesLuckMult * friendLuckMult * universeLuckMult
	if d.ActiveBuffs and (d.ActiveBuffs.LuckBoostEndTime > os.time()) then
		totalDropLuck *= 2.0
	end
	if isSolarFlare then
		totalDropLuck *= 1.25
	end

	-- Tirage RNG du débris aspiré par le trou noir
	local droppedTier = RarityTiers.RollTier(totalDropLuck)

	-- Bonus Jalon Codex 10/270 (+5%) et 30/270 (+10%) permanent Broyeur
	local milestoneCrusherMult = 1.0
	if d.ClaimedMilestones then
		if d.ClaimedMilestones["10"] or d.ClaimedMilestones[10] then
			milestoneCrusherMult += 0.05
		end
		if d.ClaimedMilestones["30"] or d.ClaimedMilestones[30] then
			milestoneCrusherMult += 0.10
		end
	end
	local prestigeMult = getPrestigeMultiplier(d)
	local originBox = bh.OriginBoxId or "C1_Scrap"
	local originDim = tonumber(string.match(originBox, "%d+")) or 1
	local resGravity = DimensionsConfig.GetResistantGravityMultiplier(d.Dimension or 1, originDim)
	local purityMult = (item.Purity and (item.Purity / 100)) or 1.0

	-- Chance critique : Mutation + Rôle inné + Trait Noyau Critique
	local totalCritChance = (mut.CritChance or 0.0) + role.InnateCrit + (traitId == "CritCore" and 0.12 or 0.0)
	local isCrit = math.random() < math.min(0.8, totalCritChance)
	local critMultiplier = isCrit and 1.5 or 1.0

	-- Multi-orbes simultanés : 1 à 10 (+20% chance d'orbe bonus avec Trait DoublePull)
	local orbCount = math.clamp(bh.OrbsPerDrop or 1, 1, 10)
	if traitId == "DoublePull" and math.random() < 0.20 then
		orbCount += 1
	end

	-- Orbe corrompu en dimension > 1 (5% de base, 10% avec Trait Extracteur d'Éclats)
	local corruptChance = (traitId == "ShardExtractor") and 0.10 or 0.05
	local isCorrupted = (d.Dimension > 1) and (math.random() < corruptChance)
	local corruptedCashMult = isCorrupted and 5.0 or 1.0
	if isCorrupted and math.random() < 0.25 then
		d.QuantumShards = (d.QuantumShards or 0) + ((traitId == "ShardExtractor") and 2 or 1)
	end

	-- Trait Résonance de Baie (+5% GPM par baie active)
	local activeBayCount = math.max(1, getMaxEquippedSlots(d))
	local bayResonanceMult = (traitId == "BayResonance") and (1.0 + 0.05 * activeBayCount) or 1.0

	-- CALCUL PROBABILISTE DU GPM : Valeur intrinsèque * Rôle * MassBonus * Débris * Trait
	local baseOrbVal = ((bh.IsApex == true and (bh.DropValueMultiplier or 1)) or BlackHolesConfig.BaseOrbValue(bh.Tier or 1)) * role.MassMod * massStat
	local flexTrophyCount = (d.TopTrophies and #d.TopTrophies) or 0
	local mPedestals = 1.0 + (math.clamp(flexTrophyCount, 0, 3) * 0.05)
	local feverMult = d.IsFeverActive and 2.5 or 1.0
	local eventValueMult = isSolarFlare and 1.20 or 1.0

	local singleOrbValue = math.max(1, math.round(baseOrbVal * droppedTier.ValueMultiplier * purityMult * (mut.ValueMultiplier or 1.0) * resGravity * prestigeMult * milestoneCrusherMult * mPedestals * feverMult * critMultiplier * corruptedCashMult * eventValueMult * bayResonanceMult * friendGpmMult))
	local totalGains = singleOrbValue * orbCount

	local pullLvl = (d.Upgrades and (d.Upgrades.PullFrequency or d.Upgrades.SpawnSpeed)) or 0
	local debrisStage = math.clamp(math.floor(pullLvl / 10), 0, 5)
	local baseShake = isCrit and (droppedTier.ScreenShakeIntensity * 1.5) or droppedTier.ScreenShakeIntensity
	local finalShake = d.IsFeverActive and (baseShake * 1.25) or baseShake

	local vfxNow = os.clock()
	local pVfxTimes = GlobalLB.SyncThrottle.LastSlotVfxAt[player]
	if not pVfxTimes then
		pVfxTimes = {}
		GlobalLB.SyncThrottle.LastSlotVfxAt[player] = pVfxTimes
	end
	local pVfxCash = GlobalLB.SyncThrottle.PendingSlotVfxCash[player]
	if not pVfxCash then
		pVfxCash = {}
		GlobalLB.SyncThrottle.PendingSlotVfxCash[player] = pVfxCash
	end
	local lastVfx = pVfxTimes[slotIdx] or 0
	if (vfxNow - lastVfx >= 0.12) or isCrit or (droppedTier.Id >= 4) then
		local displayGain = totalGains + (pVfxCash[slotIdx] or 0)
		pVfxCash[slotIdx] = 0
		pVfxTimes[slotIdx] = vfxNow
		Remotes.Events.ItemDroppedEvent:FireClient(player, {
			SlotIdx = slotIdx,
			TierId = droppedTier.Id,
			TierName = droppedTier.Name,
			ItemName = string.format("%s (%s)", droppedTier.ExampleItem, bh.Name),
			MutationId = mut.Id,
			MutationName = mut.Name,
			FinalValue = displayGain,
			OrbsCount = orbCount,
			IsCrit = isCrit,
			IsCorrupted = isCorrupted,
			DebrisStage = debrisStage,
			HighlightColor = isCorrupted and Color3.fromRGB(180, 0, 255) or droppedTier.HighlightColor,
			ShakeIntensity = finalShake,
			AnnounceGlobal = droppedTier.AnnounceGlobal or (bh.IsApex == true),
		})
	else
		pVfxCash[slotIdx] = (pVfxCash[slotIdx] or 0) + totalGains
	end

	-- Synchronisation exacte avec l'impact visuel dans le broyeur (fallTime = 0.85s dans ClientDropReceiver)
	task.delay(0.85, function()
		if not player.Parent or PlayerDataStore[player] ~= d then return end

		d.TotalRolls += orbCount
		d.Credits += totalGains
		progressQuests(player, "CrushDebris", orbCount)

		if not d.IsFeverActive then
			local activeBays = 0
			if d.EquippedUids then
				for _, eqUid in ipairs(d.EquippedUids) do
					if eqUid and eqUid ~= "" then
						activeBays += 1
					end
				end
			end
			activeBays = math.max(1, activeBays)
			-- Normalisation multi-baies & PullFrequency : burst ~50-60s mais punchy (x2.5 Cash, /2.8 cadence)
			local traitFeverBonus = (traitId == "Overcharger") and 1.25 or 1.0
			local pullSpeedNorm = math.sqrt(1 + pullLvl * 0.15)
			local feverGain = (0.55 / (activeBays * pullSpeedNorm)) * role.FeverChargeMod * traitFeverBonus
			d.FeverMeter = math.min(100, (d.FeverMeter or 0) + feverGain)
			if d.FeverMeter >= 100 then
				d.IsFeverActive = true
				progressQuests(player, "TriggerFever", 1)
				local feverLvl = (d.Upgrades and (d.Upgrades.FeverOvercharge or d.Upgrades.EnergyOvercharge or d.Upgrades.FeverDuration)) or 0
				local dur = UpgradesConfig.FeverOvercharge.GetEffect(feverLvl)
				Remotes.Events.FeverStateChangedEvent:FireClient(player, true, dur)
				task.delay(dur, function()
					if d and PlayerDataStore[player] == d then
						d.IsFeverActive = false
						d.FeverMeter = 0
						Remotes.Events.FeverStateChangedEvent:FireClient(player, false, 0)
						sync(player)
					end
				end)
			end
		end

		GlobalLB.SyncThrottle.Schedule(player)

		if droppedTier.Id >= 6 then
			Remotes.Events.GlobalAnnounceEvent:FireAllClients({
				PlayerName = player.DisplayName,
				ItemName = droppedTier.ExampleItem,
				TierId = droppedTier.Id,
				TierName = droppedTier.Name,
				MutationName = mut.Name,
				MutationId = mut.Id,
				Chance = droppedTier.PercentageStr,
				HighlightColor = droppedTier.HighlightColor,
			})
		end
	end)
end

local function startDropper(player: Player)
	task.spawn(function()
		local nextDropTimes: { [number]: number } = {}
		local lastTickTime = os.clock()
		local accumulatedTime = 0.0

		while player.Parent and PlayerDataStore[player] do
			local d = PlayerDataStore[player]
			if not d then break end

			local maxSlots = getMaxEquippedSlots(d)
			local now = os.clock()
			local dt = now - lastTickTime
			lastTickTime = now
			accumulatedTime += dt

			-- Boucle de tick 1-seconde (CPS passif supprimé : les crédits sont générés à 100% par doRollForSlot)
			if accumulatedTime >= 1.0 then
				local ticks = math.floor(accumulatedTime)
				accumulatedTime -= ticks
			end

			for slotIdx = 1, maxSlots do
				local uid = d.EquippedUids and d.EquippedUids[slotIdx]
				if uid and uid ~= "" then
					if not nextDropTimes[slotIdx] or nextDropTimes[slotIdx] <= now then
						doRollForSlot(player, slotIdx)
						local spd = getSlotSpeed(d, slotIdx)
						nextDropTimes[slotIdx] = now + spd
					end
				else
					nextDropTimes[slotIdx] = nil
				end
			end

			task.wait(0.05)
		end
	end)
end

-- APPLICATION DES COSMÉTIQUES 3D, DRONE AIMANT & VITESSE DE MARCHE
applyPlayerCosmetics3D = function(player: Player)
	local d = PlayerDataStore[player]
	if not d then return end
	local char = player.Character
	if not char then return end
	local hrp = char:FindFirstChild("HumanoidRootPart") :: BasePart?
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not hrp then return end

	local passes = d.OwnedPasses or {}
	local hasTrail = hasEffectivePass(player, d, "TrailTachyon")
	local hasAura = hasEffectivePass(player, d, "AuraEventHorizon")
	local hasCollector = hasEffectivePass(player, d, "AutoCollectorPass")

	-- 1. Vitesse de course & Trail Tachyon
	if hum then
		hum.WalkSpeed = hasTrail and 24 or 16
	end
	if hasTrail and not hrp:FindFirstChild("TachyonSparkEmitter") then
		local p = Instance.new("ParticleEmitter")
		p.Name = "TachyonSparkEmitter"
		p.Texture = "rbxassetid://129539430821199"
		p.Rate = 28
		p.Lifetime = NumberRange.new(0.35, 0.65)
		p.Speed = NumberRange.new(2, 5)
		p.Color = ColorSequence.new(Color3.fromRGB(0, 255, 240), Color3.fromRGB(255, 215, 0))
		p.Size = NumberSequence.new(0.55, 0)
		p.LightEmission = 0.9
		p.Parent = hrp
	end
	if hasTrail and not char:FindFirstChild("CosmicTachyonWings") then
		local wings = Instance.new("Part")
		wings.Name = "CosmicTachyonWings"
		wings.Size = Vector3.new(3.2, 0.8, 1.4)
		wings.Material = Enum.Material.SmoothPlastic
		wings.Color = Color3.new(1, 1, 1)
		wings.CanCollide = false
		wings.Massless = true
		wings.CFrame = hrp.CFrame * CFrame.new(0, 0.45, 0.85)
		attachTrellisMesh(wings, "cosmetic_tachyon_wings", Vector3.new(0.85, 0.85, 0.85))
		wings.Parent = char
		local w = Instance.new("WeldConstraint")
		w.Part0 = hrp
		w.Part1 = wings
		w.Parent = wings
	end

	-- 2. Aura Horizon des Événements + Halo 3D
	if hasAura and not hrp:FindFirstChild("HorizonAuraEmitter") then
		local aura = Instance.new("ParticleEmitter")
		aura.Name = "HorizonAuraEmitter"
		aura.Texture = "rbxassetid://121271604807834"
		aura.Rate = 30
		aura.Lifetime = NumberRange.new(0.6, 1.1)
		aura.Speed = NumberRange.new(1, 4)
		aura.SpreadAngle = Vector2.new(180, 180)
		aura.Color = ColorSequence.new(Color3.fromRGB(190, 50, 255), Color3.fromRGB(255, 200, 30))
		aura.Size = NumberSequence.new(0.85, 0)
		aura.LightEmission = 1
		aura.Parent = hrp
	end
	if hasAura and not char:FindFirstChild("CosmicHorizonHalo") then
		local halo = Instance.new("Part")
		halo.Name = "CosmicHorizonHalo"
		halo.Size = Vector3.new(0.7, 2.2, 2.6)
		halo.Material = Enum.Material.SmoothPlastic
		halo.Color = Color3.new(1, 1, 1)
		halo.CanCollide = false
		halo.Massless = true
		halo.CFrame = hrp.CFrame * CFrame.new(0, 1.2, 0.95)
		attachTrellisMesh(halo, "cosmetic_horizon_halo", Vector3.new(0.85, 0.85, 0.85))
		halo.Parent = char
		local w = Instance.new("WeldConstraint")
		w.Part0 = hrp
		w.Part1 = halo
		w.Parent = halo
	end

	-- 2b. Couronne VIP 3D (si VIP / OmegaBays)
	local isVip = d.HasVipBays or passes.OmegaBays
	local head = char:FindFirstChild("Head") :: BasePart?
	if isVip and head and not char:FindFirstChild("CosmicVipCrown") then
		local crown = Instance.new("Part")
		crown.Name = "CosmicVipCrown"
		crown.Size = Vector3.new(1.5, 1.0, 1.5)
		crown.Material = Enum.Material.SmoothPlastic
		crown.Color = Color3.new(1, 1, 1)
		crown.CanCollide = false
		crown.Massless = true
		crown.CFrame = head.CFrame * CFrame.new(0, 0.85, 0)
		attachTrellisMesh(crown, "cosmetic_vip_crown", Vector3.new(0.72, 0.72, 0.72))
		crown.Parent = char
		local w = Instance.new("WeldConstraint")
		w.Part0 = head
		w.Part1 = crown
		w.Parent = crown
	end

	-- 3. Drone Auto-Ramasseur 3D (Skin Oméga pour VIP)
	local existingDrone = char:FindFirstChild("CosmicCollectorDrone")
	if d.AutoCollectorEnabled and hasCollector and not existingDrone then
		local drone = Instance.new("Part")
		drone.Name = "CosmicCollectorDrone"
		drone.Shape = Enum.PartType.Ball
		drone.Size = Vector3.new(1.8, 1.4, 1.8)
		drone.Material = Enum.Material.SmoothPlastic
		drone.Color = Color3.fromRGB(255, 255, 255)
		drone.CanCollide = false
		drone.Massless = true
		drone.CFrame = hrp.CFrame * CFrame.new(2.6, 2.4, 1.2)
		attachTrellisMesh(drone, isVip and "cosmetic_omega_drone" or "autocollector_drone", Vector3.new(0.85, 0.85, 0.85))
		drone.Parent = char

		local weld = Instance.new("WeldConstraint")
		weld.Part0 = hrp
		weld.Part1 = drone
		weld.Parent = drone

		local bb = Instance.new("BillboardGui")
		bb.Size = UDim2.new(0, 120, 0, 24)
		bb.StudsOffset = Vector3.new(0, 1.5, 0)
		bb.AlwaysOnTop = false
		bb.Parent = drone
		local lbl = Instance.new("TextLabel")
		lbl.Size = UDim2.new(1, 0, 1, 0)
		lbl.BackgroundTransparency = 1
		lbl.Font = Enum.Font.Bangers
		lbl.Text = "🤖 DRONE AIMANT"
		lbl.TextColor3 = Color3.fromRGB(0, 255, 240)
		lbl.TextSize = 12
		lbl.TextStrokeTransparency = 0.2
		lbl.Parent = bb
	elseif existingDrone and not (d.AutoCollectorEnabled and hasCollector) then
		existingDrone:Destroy()
	end

	-- 4. Escadron de Drones Foreurs Laser (MK-I..MK-VIII, 1..4 drones en formation)
	if syncMiningSquadron then
		syncMiningSquadron(player)
	end

	-- 5. Cosmétiques 3D de Fidélité (Pilier 3 : Comète de Fidélité, Éclipse Prismatique, Aura Nébulaire Dorée)
	local unlockedLoyalty = d.UnlockedLoyaltyCosmetics or {}
	local equippedLoyalty = d.EquippedLoyaltyCosmetics or {}

	local function ensureTrailAttachments()
		local a0 = hrp:FindFirstChild("LoyaltyTrailAttach0") :: Attachment?
		if not a0 then
			a0 = Instance.new("Attachment")
			a0.Name = "LoyaltyTrailAttach0"
			a0.Position = Vector3.new(0, 1.2, 0.3)
			a0.Parent = hrp
		end
		local a1 = hrp:FindFirstChild("LoyaltyTrailAttach1") :: Attachment?
		if not a1 then
			a1 = Instance.new("Attachment")
			a1.Name = "LoyaltyTrailAttach1"
			a1.Position = Vector3.new(0, -1.2, 0.3)
			a1.Parent = hrp
		end
		return a0, a1
	end

	-- 5a. Trail « ☄️ Comète de Fidélité »
	local useComet = (unlockedLoyalty.CometTrail == true) and (equippedLoyalty.CometTrail == true)
	local oldCometTrail = hrp:FindFirstChild("LoyaltyCometTrail")
	local oldCometSparks = hrp:FindFirstChild("LoyaltyCometSparks")
	if useComet then
		local a0, a1 = ensureTrailAttachments()
		if not oldCometTrail then
			local tr = Instance.new("Trail")
			tr.Name = "LoyaltyCometTrail"
			tr.Attachment0 = a0
			tr.Attachment1 = a1
			tr.Lifetime = 0.75
			tr.MinLength = 0.1
			tr.LightEmission = 0.9
			tr.Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, Color3.fromRGB(0, 240, 255)),
				ColorSequenceKeypoint.new(0.5, Color3.fromRGB(120, 220, 255)),
				ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 215, 70)),
			})
			tr.WidthScale = NumberSequence.new(1.0, 0.0)
			tr.Transparency = NumberSequence.new(0.1, 1.0)
			tr.Parent = hrp
		end
		if not oldCometSparks then
			local sp = Instance.new("ParticleEmitter")
			sp.Name = "LoyaltyCometSparks"
			sp.Texture = "rbxassetid://129539430821199"
			sp.Rate = 20
			sp.Lifetime = NumberRange.new(0.35, 0.7)
			sp.Speed = NumberRange.new(1, 3)
			sp.Color = ColorSequence.new(Color3.fromRGB(0, 240, 255), Color3.fromRGB(255, 220, 80))
			sp.Size = NumberSequence.new(0.45, 0)
			sp.LightEmission = 0.9
			sp.Parent = hrp
		end
	else
		if oldCometTrail then oldCometTrail:Destroy() end
		if oldCometSparks then oldCometSparks:Destroy() end
	end

	-- 5b. Trail « 🌈 Éclipse Prismatique »
	local usePrismatic = (unlockedLoyalty.PrismaticEclipseTrail == true) and (equippedLoyalty.PrismaticEclipseTrail == true)
	local oldPrismaticTrail = hrp:FindFirstChild("LoyaltyPrismaticTrail")
	local oldPrismaticSparks = hrp:FindFirstChild("LoyaltyPrismaticSparks")
	if usePrismatic then
		local a0, a1 = ensureTrailAttachments()
		if not oldPrismaticTrail then
			local tr = Instance.new("Trail")
			tr.Name = "LoyaltyPrismaticTrail"
			tr.Attachment0 = a0
			tr.Attachment1 = a1
			tr.Lifetime = 0.9
			tr.MinLength = 0.1
			tr.LightEmission = 1.0
			tr.Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0.0, Color3.fromRGB(255, 60, 180)),
				ColorSequenceKeypoint.new(0.33, Color3.fromRGB(255, 215, 60)),
				ColorSequenceKeypoint.new(0.66, Color3.fromRGB(0, 255, 200)),
				ColorSequenceKeypoint.new(1.0, Color3.fromRGB(160, 80, 255)),
			})
			tr.WidthScale = NumberSequence.new(1.2, 0.0)
			tr.Transparency = NumberSequence.new(0.05, 1.0)
			tr.Parent = hrp
		end
		if not oldPrismaticSparks then
			local sp = Instance.new("ParticleEmitter")
			sp.Name = "LoyaltyPrismaticSparks"
			sp.Texture = "rbxassetid://105733877552604"
			sp.Rate = 24
			sp.Lifetime = NumberRange.new(0.4, 0.8)
			sp.Speed = NumberRange.new(1, 4)
			sp.Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0.0, Color3.fromRGB(255, 80, 200)),
				ColorSequenceKeypoint.new(0.5, Color3.fromRGB(0, 255, 230)),
				ColorSequenceKeypoint.new(1.0, Color3.fromRGB(255, 220, 60)),
			})
			sp.Size = NumberSequence.new(0.5, 0)
			sp.LightEmission = 1.0
			sp.Parent = hrp
		end
	else
		if oldPrismaticTrail then oldPrismaticTrail:Destroy() end
		if oldPrismaticSparks then oldPrismaticSparks:Destroy() end
	end

	-- 5c. Aura « 🌟 Aura Nébulaire Dorée »
	local useGoldenAura = (unlockedLoyalty.GoldenNebulaAura == true) and (equippedLoyalty.GoldenNebulaAura == true)
	local oldNebulaEmitter = hrp:FindFirstChild("LoyaltyGoldenNebulaEmitter")
	local oldNebulaLight = hrp:FindFirstChild("LoyaltyGoldenNebulaLight")
	if useGoldenAura then
		if not oldNebulaEmitter then
			local aura = Instance.new("ParticleEmitter")
			aura.Name = "LoyaltyGoldenNebulaEmitter"
			aura.Texture = "rbxassetid://121271604807834"
			aura.Rate = 24
			aura.Lifetime = NumberRange.new(0.65, 1.15)
			aura.Speed = NumberRange.new(1, 3.5)
			aura.SpreadAngle = Vector2.new(180, 180)
			aura.Color = ColorSequence.new(Color3.fromRGB(255, 235, 110), Color3.fromRGB(255, 160, 20))
			aura.Size = NumberSequence.new(0.9, 0)
			aura.LightEmission = 1.0
			aura.Parent = hrp
		end
		if not oldNebulaLight then
			local pl = Instance.new("PointLight")
			pl.Name = "LoyaltyGoldenNebulaLight"
			pl.Color = Color3.fromRGB(255, 205, 60)
			pl.Range = 12
			pl.Brightness = 1.6
			pl.Parent = hrp
		end
	else
		if oldNebulaEmitter then oldNebulaEmitter:Destroy() end
		if oldNebulaLight then oldNebulaLight:Destroy() end
	end
end

Remotes.Functions.BuyOrEquipDroneFunction.OnServerInvoke = function(player: Player, targetTierNum: unknown)
	if not Security.IsSessionReady(player) or not Security.CheckRateLimit(player, "DroneAction", 6, 3) then
		return { Success = false, Error = "Action trop rapide ou profil en cours de chargement" }
	end
	local d = PlayerDataStore[player]
	if not d or typeof(targetTierNum) ~= "number" or not isFiniteNumber(targetTierNum) then
		return { Success = false, Error = "Requête invalide" }
	end
	local tNum = math.clamp(math.floor(targetTierNum), 1, #MiningConfig.GetDroneTiers())
	local tierDef = MiningConfig.GetDroneTierByNumber(tNum)
	local ownedTier = d.OwnedDroneTier or 1

	if tNum <= ownedTier then
		d.EquippedDroneTier = tNum
		if syncMiningSquadron then syncMiningSquadron(player) end
		sync(player)
		return { Success = true, Message = string.format("🤖 %s (%s) équipé !", tierDef.Code, tierDef.Name) }
	end

	local cond = (d.Upgrades and d.Upgrades.CrystalCondenser) or 0
	local dim = d.Dimension or 1
	if cond < tierDef.UnlockCondenser and dim < tierDef.UnlockDimension then
		return {
			Success = false,
			Error = string.format("Requiert Condenseur Niv. %d ou Dim %d", tierDef.UnlockCondenser, tierDef.UnlockDimension),
		}
	end

	if (d.Credits or 0) < tierDef.Cost then
		return { Success = false, Error = "Fonds insuffisants !" }
	end

	d.Credits -= tierDef.Cost
	d.OwnedDroneTier = math.max(ownedTier, tNum)
	d.EquippedDroneTier = tNum
	if syncMiningSquadron then syncMiningSquadron(player) end
	progressQuests(player, "UnlockDroneTier", 1)
	sync(player)
	return { Success = true, Message = string.format("🤖 %s (%s) acheté et déployé !", tierDef.Code, tierDef.Name) }
end

Remotes.Functions.UpgradeDronesFunction.OnServerInvoke = function(player: Player)
	if not Security.IsSessionReady(player) or not Security.CheckRateLimit(player, "DroneAction", 6, 3) then
		return { Success = false, Error = "Action trop rapide ou profil en chargement" }
	end
	local d = PlayerDataStore[player]
	if not d then
		return { Success = false, Error = "Profil introuvable" }
	end
	local curLvl = d.DroneUpgradeLevel or 0
	if curLvl >= MiningConfig.MAX_DRONE_UPGRADE_LEVEL then
		return { Success = false, Error = "Niveau maximum atteint !" }
	end
	local cost = MiningConfig.GetDroneUpgradeCost(curLvl)
	if (d.Credits or 0) < cost then
		return { Success = false, Error = "Fonds insuffisants !" }
	end

	d.Credits -= cost
	d.DroneUpgradeLevel = curLvl + 1
	progressQuests(player, "UpgradeDrones", 1)
	sync(player)
	return { Success = true, Message = string.format("⬆️ Escadron amélioré au Niv. %d (+%d%% DPS) !", d.DroneUpgradeLevel, d.DroneUpgradeLevel * 8) }
end

local SQUADRON_FORMATIONS: { [number]: { Vector3 } } = {
	[1] = {
		Vector3.new(-2.6, 2.3, 1.0),
	},
	[2] = {
		Vector3.new(-2.8, 2.4, 1.0),
		Vector3.new(3.3, 2.8, 1.6),
	},
	[3] = {
		Vector3.new(-2.9, 2.4, 1.0),
		Vector3.new(3.3, 2.8, 1.6),
		Vector3.new(0.0, 3.7, 1.9),
	},
	[4] = {
		Vector3.new(-2.9, 2.4, 0.9),
		Vector3.new(3.3, 2.8, 1.4),
		Vector3.new(-1.8, 3.7, 2.0),
		Vector3.new(1.8, 3.7, 2.0),
	},
}

syncMiningSquadron = function(player: Player)
	local d = PlayerDataStore[player]
	if not d then return end
	local char = player.Character
	if not char then return end
	local hrp = char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not hrp then return end

	local condenserLvl = (d.Upgrades and d.Upgrades.CrystalCondenser) or 0
	local dim = math.max(1, d.Dimension or 1)
	local eqTier = d.EquippedDroneTier or 1
	local tier = MiningConfig.GetDroneTier(condenserLvl, dim, eqTier)

	local curTier = char:GetAttribute("MiningSquadronTier")
	local curCount = char:GetAttribute("MiningSquadronCount")
	local allPresent = true
	for i = 1, tier.DroneCount do
		if not char:FindFirstChild("EngineerMiningDrone_" .. i) then
			allPresent = false
			break
		end
	end
	if allPresent and curTier == tier.Tier and curCount == tier.DroneCount then
		return
	end

	-- Nettoyer l'ancien drone unique ou l'ancien escadron
	local legacyDrone = char:FindFirstChild("EngineerMiningDrone")
	if legacyDrone then legacyDrone:Destroy() end
	for i = 1, MiningConfig.MAX_DRONES do
		local oldD = char:FindFirstChild("EngineerMiningDrone_" .. i)
		if oldD then oldD:Destroy() end
	end

	local offsets = SQUADRON_FORMATIONS[tier.DroneCount] or SQUADRON_FORMATIONS[1]
	for i = 1, tier.DroneCount do
		local offset = offsets[i] or Vector3.new(-2.6, 2.3, 1.0)
		local miningDrone = Instance.new("Part")
		miningDrone.Name = "EngineerMiningDrone_" .. i
		miningDrone.Shape = Enum.PartType.Block
		miningDrone.Size = Vector3.new(1.35, 0.95, 1.45)
		miningDrone.Material = Enum.Material.Metal
		miningDrone.Color = Color3.fromRGB(68, 74, 86):Lerp(tier.Color, 0.25)
		miningDrone.CanCollide = false
		miningDrone.Massless = true
		miningDrone.CFrame = hrp.CFrame * CFrame.new(offset)
		local assetMap = require(CosmicConfig:WaitForChild("TrellisAssetMap")) :: any
		local droneCenterY = assetMap.GetCenterOffsetY(tier.MeshName .. ".mesh", tier.MeshScale.Y)
		local droneOffset = if droneCenterY ~= 0 then Vector3.new(0, -droneCenterY, 0) else nil
		attachTrellisMesh(miningDrone, tier.MeshName, tier.MeshScale, tier.VertexColor, droneOffset)
		miningDrone.Parent = char

		-- Détails Sci-Fi du petit robot casseur (visière, propulseurs latéraux, foreuse frontale)
		local function addDroneSubPart(name: string, size: Vector3, localOffset: Vector3, color: Color3, mat: Enum.Material, shape: Enum.PartType?)
			local sub = Instance.new("Part")
			sub.Name = name
			if shape then sub.Shape = shape end
			sub.Size = size
			sub.Material = mat
			sub.Color = color
			sub.CanCollide = false
			sub.CanQuery = false
			sub.CanTouch = false
			sub.Massless = true
			sub.CFrame = miningDrone.CFrame * CFrame.new(localOffset)
			sub.Parent = miningDrone
			local w = Instance.new("WeldConstraint")
			w.Part0 = miningDrone
			w.Part1 = sub
			w.Parent = sub
		end

		addDroneSubPart("DroneVisor", Vector3.new(0.88, 0.22, 0.14), Vector3.new(0, 0.14, -0.72), tier.Color, Enum.Material.Glass)
		addDroneSubPart("DronePodLeft", Vector3.new(0.32, 0.52, 0.85), Vector3.new(-0.82, 0.02, 0.08), Color3.fromRGB(48, 52, 62), Enum.Material.Metal)
		addDroneSubPart("DronePodRight", Vector3.new(0.32, 0.52, 0.85), Vector3.new(0.82, 0.02, 0.08), Color3.fromRGB(48, 52, 62), Enum.Material.Metal)
		addDroneSubPart("DroneLaserNose", Vector3.new(0.28, 0.28, 0.55), Vector3.new(0, -0.26, -0.68), Color3.fromRGB(185, 165, 115), Enum.Material.Metal, Enum.PartType.Cylinder)

		local mLight = Instance.new("PointLight")
		mLight.Color = Color3.fromRGB(255, 225, 180):Lerp(tier.Color, 0.4)
		mLight.Range = 6
		mLight.Brightness = 0.55
		mLight.Parent = miningDrone

		if i == 1 then
			local bb = Instance.new("BillboardGui")
			bb.Size = UDim2.new(0, 110, 0, 22)
			bb.StudsOffset = Vector3.new(0, 1.4, 0)
			bb.AlwaysOnTop = false
			bb.MaxDistance = 45
			bb.Parent = miningDrone
			local lbl = Instance.new("TextLabel")
			lbl.Size = UDim2.new(1, 0, 1, 0)
			lbl.BackgroundTransparency = 1
			lbl.Font = Enum.Font.Bangers
			lbl.Text = string.format("⛏️ %s (%d/4)", tier.Code, tier.DroneCount)
			lbl.TextColor3 = tier.Color
			lbl.TextSize = 12
			lbl.TextStrokeTransparency = 0.2
			lbl.Parent = bb
		end

		local mWeld = Instance.new("WeldConstraint")
		mWeld.Part0 = hrp
		mWeld.Part1 = miningDrone
		mWeld.Parent = miningDrone
	end

	char:SetAttribute("MiningSquadronTier", tier.Tier)
	char:SetAttribute("MiningSquadronCount", tier.DroneCount)
end

local function upgradeFirstAvailableBaySlot(player: Player, d: PlayerData, targetParam: any?): (string, number)
	if not d.BaySlotLevels then d.BaySlotLevels = {} end
	local maxSlots = d.MaxEquippedSlots or 1
	local targetSlot: string? = nil
	if typeof(targetParam) == "string" and tonumber(targetParam) ~= nil then
		local slotIdx = tonumber(targetParam) :: number
		if slotIdx >= 1 and slotIdx <= maxSlots and (d.BaySlotLevels[targetParam] or 0) < 2 then
			targetSlot = targetParam
		end
	end
	if not targetSlot then
		for s = 1, maxSlots do
			local key = tostring(s)
			if (d.BaySlotLevels[key] or 0) < 2 then
				targetSlot = key
				break
			end
		end
	end
	if not targetSlot then
		return "0", -1
	end
	local curLvl = d.BaySlotLevels[targetSlot] or 0
	local newLvl = math.min(2, curLvl + 1)
	d.BaySlotLevels[targetSlot] = newLvl
	updateSingularityVisual(player)
	return targetSlot, newLvl
end

local function grantForeverStepReward(player: Player, d: PlayerData, step: MonetizationConfig.ForeverPackStep): string
	if step.RewardType == "Crystals" then
		d.PackCrystals = (d.PackCrystals or 0) + step.Amount
		return string.format("♾️ Palier #%d récupéré : +%d 💎 Cristaux !", step.Step, step.Amount)
	elseif step.RewardType == "Shards" then
		d.QuantumShards = (d.QuantumShards or 0) + step.Amount
		return string.format("♾️ Palier #%d récupéré : +%d 🔮 Éclats !", step.Step, step.Amount)
	elseif step.RewardType == "RareRoll" or step.RewardType == "MythicRoll" then
		local curDim = math.clamp(d.Dimension or 1, 1, 15)
		local isMythic = (step.RewardType == "MythicRoll")
		local targetTier = isMythic and (curDim * 3) or math.max(1, curDim * 3 - 1)
		local bhDef = BlackHolesConfig.GetRandomBlackHoleByTier(targetTier)
		if bhDef then
			local uid = HttpService:GenerateGUID(false)
			local mut = BlackHolesConfig.RollMutation()
			local isZ = isMythic and (math.random(1, 100) <= 35)
			local rank = isZ and "Z" or (isMythic and "S" or "A")
			local purity = isZ and 118.5 or (isMythic and 107.0 or 98.5)
			table.insert(d.Inventory, {
				Uid = uid,
				Id = bhDef.Id,
				Mutation = mut.Id,
				Purity = purity,
				AnomalyRank = rank,
				HaloDore = isZ,
				Stats = BlackHolesConfig.RollInstanceStats(isMythic),
			})
			d.DiscoveredBlackHoles[bhDef.Id] = true
			d.Codex[bhDef.Id .. ":" .. mut.Id] = true
			d.LastRolledItemUID = uid
			evaluateRetroactiveStoryQuest(player, d, true)
			updateFlexPedestals(player)
			return string.format("♾️ Palier #%d : %s [%s • Rang %s] obtenu !", step.Step, bhDef.Name, mut.Name, rank)
		end
	elseif step.RewardType == "SlotUpgrade" then
		local targetSlot, newLvl = upgradeFirstAvailableBaySlot(player, d, nil)
		local bonusMsg = ""
		if step.ProductKey == "ForeverPackTier4" then
			d.PackCrystals = (d.PackCrystals or 0) + 150
			bonusMsg = " & +150 💎 Cristaux"
		end
		return string.format("♾️ Palier #%d : Baie #%s surchargée (%s)%s !", step.Step, targetSlot, newLvl >= 2 and "★★QUANTUM" or "★OR", bonusMsg)
	end
	return "♾️ Palier Forever Pack récupéré !"
end

-- ATTRIBUTION UNIFIÉE D'UN PRODUIT ROBUX / DOPAMINE TRIGGER (SANDBOX & PRODUCTION)
grantMonetizationProduct = function(player: Player, productKey: string, extraParam: any?): (boolean, string)
	local d = PlayerDataStore[player]
	if not d then return false, "Profil introuvable" end
	if not d.OwnedPasses then d.OwnedPasses = {} end
	if not d.BaySlotLevels then d.BaySlotLevels = {} end

	local prod = MonetizationConfig.GetProduct(productKey)
	if not prod then
		return false, "Produit inconnu : " .. tostring(productKey)
	end

	local msg = "✅ " .. prod.Name .. " activé !"

	if prod.Type == "GamePass" then
		if productKey == "AFKFactoryBundle" then
			local alreadyOwnedCount = 0
			for _, subKey in ipairs({ "AutoCollectorPass", "FastAutoRoll", "CrystalIntensityPass" }) do
				if d.OwnedPasses[subKey] then
					alreadyOwnedCount += 1
				end
			end
			d.OwnedPasses[productKey] = true
			d.OwnedPasses.AutoCollectorPass = true
			d.OwnedPasses.FastAutoRoll = true
			d.OwnedPasses.CrystalIntensityPass = true
			d.AutoCollectorEnabled = true
			d.AFKTrialExpiresAt = 0
			if SessionTrialPasses[player] then
				SessionTrialPasses[player].AFKFactoryBundle = nil
				SessionTrialPasses[player].AutoCollectorPass = nil
				SessionTrialPasses[player].FastAutoRoll = nil
				SessionTrialPasses[player].CrystalIntensityPass = nil
			end
			if alreadyOwnedCount > 0 then
				local bonusCrystals = alreadyOwnedCount * 150
				local bonusShards = alreadyOwnedCount * 100
				d.PackCrystals = (d.PackCrystals or 0) + bonusCrystals
				d.QuantumShards = (d.QuantumShards or 0) + bonusShards
				msg = string.format("🏭 Bundle Usine AFK activé (+%d 💎 & +%d 🔮 compensation pass déjà possédés) !", bonusCrystals, bonusShards)
			else
				msg = "🏭 Bundle Usine AFK activé : Auto-Ramasseur + Auto-Roll Turbo + Cristaux x2 !"
			end
		else
			d.OwnedPasses[productKey] = true
			if SessionTrialPasses[player] then
				SessionTrialPasses[player][productKey] = nil
			end
			if d.OwnedPasses.AutoCollectorPass and d.OwnedPasses.FastAutoRoll and d.OwnedPasses.CrystalIntensityPass then
				d.AFKTrialExpiresAt = 0
				if SessionTrialPasses[player] then
					SessionTrialPasses[player].AFKFactoryBundle = nil
				end
			end
			if productKey == "OmegaBays" then
				d.HasVipBays = true
				d.MaxEquippedSlots = getMaxEquippedSlots(d)
				updateSingularityVisual(player)
			elseif productKey == "AutoCollectorPass" then
				d.AutoCollectorEnabled = true
			end
		end
		applyPlayerCosmetics3D(player)
		sync(player)
		savePlayerData(player)
		return true, msg
	end

	-- DevProducts & Dopamine Triggers
	if productKey == "StarterPackVoid" then
		if d.StarterPackBought then
			return false, "Starter Pack déjà acheté !"
		end
		d.StarterPackBought = true
		local hadTrail = (d.OwnedPasses.TrailTachyon == true)
		d.PackCrystals = (d.PackCrystals or 0) + 50 + (hadTrail and 100 or 0)
		d.OwnedPasses.TrailTachyon = true
		d.BaySlotLevels["1"] = math.max(1, d.BaySlotLevels["1"] or 0)
		-- Donner 1 Trou Noir Mythique Rang S de la Dimension actuelle
		local curDim = d.Dimension or 1
		local mythicTier = math.clamp(curDim * 3, 1, 45)
		local bhDef = BlackHolesConfig.GetRandomBlackHoleByTier(mythicTier)
		if bhDef then
			local uid = HttpService:GenerateGUID(false)
			table.insert(d.Inventory, {
				Uid = uid,
				Id = bhDef.Id,
				Mutation = "ComicFoil",
				Purity = 108.5,
				AnomalyRank = "S",
				HaloDore = false,
				Stats = BlackHolesConfig.RollInstanceStats(true),
			})
			d.DiscoveredBlackHoles[bhDef.Id] = true
			d.Codex[bhDef.Id .. ":ComicFoil"] = true
			d.LastRolledItemUID = uid
			evaluateRetroactiveStoryQuest(player, d, true)
			updateFlexPedestals(player)
		end
		applyPlayerCosmetics3D(player)
		updateSingularityVisual(player)
		msg = hadTrail
			and "🎁 Starter Pack reçu : +150 💎 Cristaux (incl. compensation Trail), Baie #1 ★Or x1.5 & 1 Mythique Rang S !"
			or "🎁 Starter Pack reçu : +50 💎 Cristaux, Baie #1 ★Or x1.5, Trail Vitesse & 1 Mythique Rang S !"

	elseif productKey == "UnlockNextBay" then
		local hasVip = d.HasVipBays or (d.OwnedPasses and d.OwnedPasses.OmegaBays)
		local maxPossible = hasVip and 8 or 6
		if (d.MaxEquippedSlots or getMaxEquippedSlots(d)) >= maxPossible then
			return false, string.format("Tous vos slots déblocables (%d/%d) sont déjà ouverts !", maxPossible, maxPossible)
		end
		d.ExtraUnlockedBays = (d.ExtraUnlockedBays or 0) + 1
		d.MaxEquippedSlots = getMaxEquippedSlots(d)
		updateSingularityVisual(player)
		msg = string.format("🔓 Nouveau Slot de Baie déverrouillé (%d/8 actifs) !", d.MaxEquippedSlots)

	elseif productKey == "UpgradeBaySlotGold" then
		local targetSlot, newLvl = upgradeFirstAvailableBaySlot(player, d, extraParam)
		if newLvl < 0 then
			return false, "Toutes vos baies actives sont déjà niveau ★★QUANTUM !"
		end
		msg = string.format("⬆️ Baie #%s surchargée en %s !", targetSlot, newLvl >= 2 and "★★QUANTUM (x2.0 GPM)" or "★OR SOLAIRE (x1.5 GPM)")

	elseif productKey == "NearMissSecondChance" then
		local nearId = (typeof(extraParam) == "string" and extraParam ~= "" and extraParam) or d.LastNearMissBhId
		local curDim = d.Dimension or 1
		local fallbackTier = math.clamp(curDim * 3, 1, 45)
		local bhDef = (nearId and BlackHolesConfig.GetBlackHoleById(nearId)) or BlackHolesConfig.GetRandomBlackHoleByTier(fallbackTier)
		if bhDef then
			local uid = HttpService:GenerateGUID(false)
			local mut = BlackHolesConfig.RollMutation()
			table.insert(d.Inventory, {
				Uid = uid,
				Id = bhDef.Id,
				Mutation = mut.Id,
				Purity = 102.0,
				AnomalyRank = "S",
				HaloDore = false,
				Stats = BlackHolesConfig.RollInstanceStats(true),
			})
			d.DiscoveredBlackHoles[bhDef.Id] = true
			d.Codex[bhDef.Id .. ":" .. mut.Id] = true
			d.LastRolledItemUID = uid
			evaluateRetroactiveStoryQuest(player, d, true)
			updateFlexPedestals(player)
			msg = string.format("⏪ SECONDE CHANCE RÉUSSIE : %s [Rang S] capturé dans votre Vault !", bhDef.Name)
		end

	elseif productKey == "RerollRankSZ" then
		local targetUid = (typeof(extraParam) == "string" and extraParam ~= "" and extraParam) or d.LastRolledItemUID or d.EquippedUid
		local found: OwnedBlackHole? = nil
		for _, it in ipairs(d.Inventory) do
			if it.Uid == targetUid then
				found = it
				break
			end
		end
		if not found and #d.Inventory > 0 then
			found = d.Inventory[#d.Inventory]
		end
		if found then
			local isZ = (math.random(1, 100) <= 45)
			found.Purity = isZ and (math.random(1160, 1250) / 10) or (math.random(1020, 1145) / 10)
			found.AnomalyRank = isZ and "Z" or "S"
			found.HaloDore = isZ
			found.Stats = BlackHolesConfig.RollInstanceStats(true)
			updateSingularityVisual(player)
			msg = string.format("🎲 SURCHARGE PURETÉ : %s propulsé au RANG %s (%.1f%% Pureté) !", found.Id, found.AnomalyRank, found.Purity)
		end

	elseif productKey == "InstantAntimatter" then
		local targetUid = (typeof(extraParam) == "string" and extraParam ~= "" and extraParam) or d.LastRolledItemUID or d.EquippedUid
		local found: OwnedBlackHole? = nil
		for _, it in ipairs(d.Inventory) do
			if it.Uid == targetUid then
				found = it
				break
			end
		end
		if not found and #d.Inventory > 0 then
			found = d.Inventory[#d.Inventory]
		end
		if found then
			found.Mutation = "Antimatter"
			d.Codex[found.Id .. ":Antimatter"] = true
			updateSingularityVisual(player)
			msg = string.format("✨ TRANSMUTATION ANTIMATIÈRE : %s est maintenant [🌌 ANTIMATIÈRE x2.50 GPM] !", found.Id)
		end

	elseif productKey == "FinishCrystalGauge" then
		d.PackCrystals = (d.PackCrystals or 0) + 30
		msg = "💎 +30 Cristaux de Pack ajoutés (3 Packs prêts à ouvrir) !"

	elseif productKey == "CrystalStormBoost" then
		local now = os.time()
		d.CrystalStormEndTime = math.max(d.CrystalStormEndTime or 0, now) + 300
		serverCrystalStormEndTime = math.max(serverCrystalStormEndTime, now) + 300
		local buyerPlot = PlayerPlotIndex[player] or 1
		local omegaTier = MiningConfig.GetBreakableTier("CosmicOmegaMeteor")
		if omegaTier then
			spawnLunarBreakable(omegaTier)
		end
		task.spawn(function()
			for i = 1, 14 do
				local t = (i % 3 == 0) and "PrismaticCore" or "GoldenFragment"
				pcall(spawnFieldPickup, t, true, buyerPlot)
				task.wait(0.15)
			end
		end)
		Remotes.Events.GlobalAnnounceEvent:FireAllClients({
			PlayerName = player.DisplayName,
			ShowToAll = true,
			Text = string.format("☄️ %s A DÉCLENCHÉ UNE PLUIE DE CRISTAUX DORÉS (5 MIN x2 INTENSITÉ) !", string.upper(player.DisplayName)),
			TierName = "PLUIE COSMIQUE",
			TierColor = { 255, 200, 30 },
		})
		msg = "☄️ Pluie de 14 Cristaux Dorés/Prismatiques lancée + 5 min d'Intensité x2 !"

	elseif productKey == "SkipPity10" then
		if not d.PityRare then d.PityRare = {} end
		if not d.PityMythic then d.PityMythic = {} end
		for _, boxDef in pairs(BlackHolesConfig.GetRollBoxes()) do
			d.PityRare[boxDef.Id] = (d.PityRare[boxDef.Id] or 0) + 25
			d.PityMythic[boxDef.Id] = (d.PityMythic[boxDef.Id] or 0) + 25
		end
		msg = "⏩ +25 Pity ajoutés sur tous les coffres !"

	elseif productKey == "ForceAnomaly" then
		if not d.PityMythic then d.PityMythic = {} end
		for _, boxDef in pairs(BlackHolesConfig.GetRollBoxes()) do
			d.PityMythic[boxDef.Id] = boxDef.PityMythicThreshold
		end
		msg = "💥 Jauge Pity Mythique à 100% (250/250) ! Votre prochain pack est 100% MYTHIQUE !"

	elseif productKey == "SummonApexDirect" then
		local curDim = math.clamp(d.Dimension or 1, 1, 15)
		local isApex = (extraParam == "GuaranteedApex") or (math.random(1, 100) <= 15)
		if isApex then
			local apexId = string.format("Apex_B%d", curDim)
			local bhDef = BlackHolesConfig.GetBlackHoleById(apexId)
			if bhDef then
				local uid = HttpService:GenerateGUID(false)
				table.insert(d.Inventory, {
					Uid = uid,
					Id = bhDef.Id,
					Mutation = "Antimatter",
					Purity = 120.0,
					AnomalyRank = "Z",
					HaloDore = true,
					Stats = BlackHolesConfig.RollInstanceStats(true),
				})
				d.DiscoveredBlackHoles[bhDef.Id] = true
				d.Codex[bhDef.Id .. ":Antimatter"] = true
				d.LastRolledItemUID = uid
				Remotes.Events.GlobalAnnounceEvent:FireAllClients({
					PlayerName = player.DisplayName,
					ShowToAll = true,
					Text = string.format("🌌 JACKPOT APEX ! %s A TIRÉ L'ANOMALIE [%s] (RANG Z) !", string.upper(player.DisplayName), bhDef.Name),
					TierName = "ANOMALIE APEX",
					TierColor = { 255, 50, 120 },
				})
				msg = string.format("🌌 JACKPOT 15% : ANOMALIE APEX [%s] (Rang Z + Antimatière) obtenue !", bhDef.Name)
			end
		else
			local bhDef = BlackHolesConfig.GetRandomBlackHoleByTier(math.clamp(curDim * 3, 1, 45))
			if bhDef then
				local uid = HttpService:GenerateGUID(false)
				local mut = BlackHolesConfig.RollMutation()
				local isZ = (math.random(1, 100) <= 35)
				local rank = isZ and "Z" or "S"
				local purity = isZ and 118.0 or 107.0
				table.insert(d.Inventory, {
					Uid = uid,
					Id = bhDef.Id,
					Mutation = mut.Id,
					Purity = purity,
					AnomalyRank = rank,
					HaloDore = isZ,
					Stats = BlackHolesConfig.RollInstanceStats(true),
				})
				d.DiscoveredBlackHoles[bhDef.Id] = true
				d.Codex[bhDef.Id .. ":" .. mut.Id] = true
				d.LastRolledItemUID = uid
				updateFlexPedestals(player)
				msg = string.format("🌌 Capsule Faille : MYTHIQUE [%s] %s (Rang %s • %.1f%%) obtenu !", mut.Name, bhDef.Name, rank, purity)
			end
		end

	elseif productKey == "ServerSuperLuckTotem" then
		local now = os.time()
		serverSuperLuckEndTime = math.max(serverSuperLuckEndTime, now) + 600
		serverCrystalStormEndTime = math.max(serverCrystalStormEndTime, now) + 600
		serverSuperLuckSponsor = player.DisplayName
		for _, p in ipairs(Players:GetPlayers()) do
			local pd = PlayerDataStore[p]
			if pd and pd.ActiveBuffs then
				pd.ActiveBuffs.ServerSuperLuckEndTime = serverSuperLuckEndTime
				pd.ActiveBuffs.ServerSuperLuckSponsor = serverSuperLuckSponsor
				sync(p)
			end
		end
		Remotes.Events.GlobalAnnounceEvent:FireAllClients({
			PlayerName = player.DisplayName,
			ShowToAll = true,
			Text = string.format("🗿 %s A ACTIVÉ LE TOTEM SERVEUR : x2 LUCK & x2 CRISTAUX POUR TOUS (10 MIN) !", string.upper(player.DisplayName)),
			TierName = "TOTEM SERVEUR",
			TierColor = { 255, 200, 40 },
		})
		msg = "🗿 Totem Serveur x2 Luck & Cristaux activé pour TOUS les joueurs (10 min) !"

	elseif productKey == "LimitedEclipsePack" then
		d.PackCrystals = (d.PackCrystals or 0) + 60
		local curDim = math.clamp(d.Dimension or 1, 1, 15)
		local isMythic = (math.random(1, 100) <= 35)
		local targetTier = isMythic and (curDim * 3) or math.max(1, curDim * 3 - 1)
		local bhDef = BlackHolesConfig.GetRandomBlackHoleByTier(targetTier)
		local eliteMuts = { "Glitch", "Inked", "Antimatter" }
		local mutId = eliteMuts[math.random(1, #eliteMuts)]
		if bhDef then
			local uid = HttpService:GenerateGUID(false)
			local isZ = (math.random(1, 100) <= 30)
			local purity = isZ and 119.0 or 107.5
			local rank = isZ and "Z" or "S"
			table.insert(d.Inventory, {
				Uid = uid,
				Id = bhDef.Id,
				Mutation = mutId,
				Purity = purity,
				AnomalyRank = rank,
				HaloDore = isZ,
				Stats = BlackHolesConfig.RollInstanceStats(true),
			})
			d.DiscoveredBlackHoles[bhDef.Id] = true
			d.Codex[bhDef.Id .. ":" .. mutId] = true
			d.LastRolledItemUID = uid
			updateFlexPedestals(player)
			msg = string.format("⏳ Pack 48h Éclipse : +60 💎 & %s [%s • Rang %s] obtenu !", bhDef.Name, mutId, rank)
		else
			msg = "⏳ Pack 48h Éclipse : +60 💎 Cristaux ajoutés !"
		end

	elseif productKey == "ForeverPackTier1" or productKey == "ForeverPackTier2" or productKey == "ForeverPackTier3" or productKey == "ForeverPackTier4" then
		local curIdx = d.ForeverPackIndex or 1
		local step = MonetizationConfig.GetForeverPackStep(curIdx)
		if not step.IsFree and step.ProductKey == productKey then
			msg = grantForeverStepReward(player, d, step)
			d.ForeverPackIndex = curIdx + 1
		else
			local fallbackCrystals = (productKey == "ForeverPackTier4" and 250) or (productKey == "ForeverPackTier3" and 160) or (productKey == "ForeverPackTier2" and 90) or 45
			d.PackCrystals = (d.PackCrystals or 0) + fallbackCrystals
			msg = string.format("♾️ Pack Forever : +%d 💎 Cristaux ajoutés !", fallbackCrystals)
		end

	elseif productKey == "SkipBattlePassTier" then
		local curXp = d.BattlePassXP or 0
		local curTier, _, nextReq = MonetizationConfig.GetBattlePassTierFromXP(curXp)
		local maxXp = MonetizationConfig.GetBattlePassMaxXP()
		if curXp >= maxXp then
			return false, "Vous êtes déjà au Palier 30/30 du Passe de Combat !"
		end
		d.BattlePassXP = math.max(curXp + 1, nextReq)
		msg = string.format("⏭️ Palier #%d du Passe de Combat débloqué !", math.min(30, curTier + 1))

	elseif productKey == "CelestialGuaranteedRoll" then
		local curDim = math.clamp(d.Dimension or 1, 1, 15)
		local rRoll = math.random(1, 100)
		local targetBh = nil
		if rRoll <= 2 then
			targetBh = BlackHolesConfig.GetBlackHoleById(string.format("Apex_B%d", curDim))
		elseif rRoll <= 20 then
			targetBh = BlackHolesConfig.GetRandomBlackHoleByTier(curDim * 3)
		else
			targetBh = BlackHolesConfig.GetRandomBlackHoleByTier(math.max(1, curDim * 3 - 1))
		end
		if targetBh then
			local uid = HttpService:GenerateGUID(false)
			local mut = BlackHolesConfig.RollMutation()
			local isZ = (math.random(1, 100) <= 25)
			local purity = isZ and 118.0 or 106.0
			local rank = isZ and "Z" or "S"
			table.insert(d.Inventory, {
				Uid = uid,
				Id = targetBh.Id,
				Mutation = mut.Id,
				Purity = purity,
				AnomalyRank = rank,
				HaloDore = isZ,
				Stats = BlackHolesConfig.RollInstanceStats(true),
			})
			d.DiscoveredBlackHoles[targetBh.Id] = true
			d.Codex[targetBh.Id .. ":" .. mut.Id] = true
			d.LastRolledItemUID = uid
			updateFlexPedestals(player)
			msg = string.format("🌌 TIRAGE CÉLESTE : [%s] %s (Rang %s) obtenu !", mut.Name, targetBh.Name, rank)
		end
	end

	evaluateRetroactiveStoryQuest(player, d, true)
	sync(player)
	savePlayerData(player)
	return true, msg
end

local function ensureGamePassOwnedOnServer(player: Player, productKey: string, allowTrial: boolean?): boolean
	local d = PlayerDataStore[player]
	if not d then return false end
	local prod = MonetizationConfig.GetProduct(productKey)
	if not prod or prod.Type ~= "GamePass" then return false end
	if not d.OwnedPasses then d.OwnedPasses = {} end

	if d.OwnedPasses[productKey] == true or (productKey == "OmegaBays" and d.HasVipBays == true) then
		return true
	end
	if prod.Id <= 0 then
		return false
	end

	local owns, isTrial, isConfirmedPurchased = queryGamePassOwnership(player, prod.Id)
	local inGameAfkTrialActive = (typeof(d.AFKTrialExpiresAt) == "number" and d.AFKTrialExpiresAt > os.time())
		and (productKey == "AFKFactoryBundle" or productKey == "AutoCollectorPass" or productKey == "FastAutoRoll" or productKey == "CrystalIntensityPass")
	if not owns then
		if inGameAfkTrialActive then
			return allowTrial == true
		end
		if SessionTrialPasses[player] and SessionTrialPasses[player][productKey] then
			SessionTrialPasses[player][productKey] = nil
			if productKey == "AFKFactoryBundle" then
				SessionTrialPasses[player].AutoCollectorPass = nil
				SessionTrialPasses[player].FastAutoRoll = nil
				SessionTrialPasses[player].CrystalIntensityPass = nil
			end
			if not hasEffectivePass(player, d, "AutoCollectorPass") then
				d.AutoCollectorEnabled = false
			end
			applyPlayerCosmetics3D(player)
			sync(player)
		end
		return false
	end

	-- Garde anti-exploit Essai Gratuit : les passes à récompense/stockage permanent ne sont JAMAIS accordés sur un essai ou un UserOwnsGamePassAsync non confirmé acheté
	if PERMANENT_REWARD_PASSES[productKey] then
		if isTrial or not isConfirmedPurchased then
			warn(string.format("[Monetization] Essai gratuit / propriété non confirmée bloqué pour pass permanent %s (%s)", productKey, player.Name))
			return false
		end
	end

	if isConfirmedPurchased then
		local changed = (d.OwnedPasses[productKey] ~= true)
		d.OwnedPasses[productKey] = true
		if SessionTrialPasses[player] then
			SessionTrialPasses[player][productKey] = nil
		end
		if productKey == "OmegaBays" then
			if not d.HasVipBays then changed = true end
			d.HasVipBays = true
		elseif productKey == "AFKFactoryBundle" then
			d.OwnedPasses.AutoCollectorPass = true
			d.OwnedPasses.FastAutoRoll = true
			d.OwnedPasses.CrystalIntensityPass = true
			d.AFKTrialExpiresAt = 0
			if SessionTrialPasses[player] then
				SessionTrialPasses[player].AutoCollectorPass = nil
				SessionTrialPasses[player].FastAutoRoll = nil
				SessionTrialPasses[player].CrystalIntensityPass = nil
			end
		end
		d.MaxEquippedSlots = getMaxEquippedSlots(d)
		if changed then
			updateSingularityVisual(player)
			applyPlayerCosmetics3D(player)
			sync(player)
			task.spawn(savePlayerData, player)
		end
		return true
	end

	-- Pass de session uniquement (Essai Gratuit ou fallback UserOwnsGamePassAsync) : actif en mémoire pour la session, JAMAIS sauvegardé en DataStore
	SessionTrialPasses[player] = SessionTrialPasses[player] or {}
	local trialChanged = (SessionTrialPasses[player][productKey] ~= true)
	SessionTrialPasses[player][productKey] = true
	if productKey == "AFKFactoryBundle" then
		SessionTrialPasses[player].AutoCollectorPass = true
		SessionTrialPasses[player].FastAutoRoll = true
		SessionTrialPasses[player].CrystalIntensityPass = true
	end
	if trialChanged then
		updateSingularityVisual(player)
		applyPlayerCosmetics3D(player)
		sync(player)
	end
	return allowTrial == true
end

Remotes.Functions.PromptMonetizationFunction.OnServerInvoke = function(player: Player, productKey: unknown, extraParam: unknown)
	if not Security.IsSessionReady(player) or not Security.CheckRateLimit(player, "Monetization", 8, 2) then
		return { Success = false, Error = "Action trop rapide ou profil en chargement" }
	end
	if typeof(productKey) ~= "string" then
		return { Success = false, Error = "Clé produit invalide" }
	end
	local prod = MonetizationConfig.GetProduct(productKey)
	if not prod then
		return { Success = false, Error = "Produit introuvable : " .. tostring(productKey) }
	end
	if prod.IsPaidRandom and Security.WaitAndIsPaidRandomRestricted(player, 2.0) then
		return { Success = false, Error = "Achats aléatoires restreints dans votre région (PolicyService)." }
	end

	if prod.Type == "GamePass" and not MonetizationConfig.IsStudioSandbox() then
		if ensureGamePassOwnedOnServer(player, productKey) then
			return { Success = true, Granted = true, AlreadyOwned = true, Message = "✅ Pass " .. prod.Name .. " déjà possédé et activé !" }
		end
	end

	-- Pré-validation serveur pour éviter d'ouvrir un prompt Robux sur un produit unique ou déjà au maximum
	do
		local d = PlayerDataStore[player]
		if d then
			if productKey == "StarterPackVoid" and d.StarterPackBought then
				return { Success = false, Error = "🎁 Starter Pack déjà acheté sur ce compte !" }
			elseif productKey == "UnlockNextBay" then
				local hasVip = d.HasVipBays or (d.OwnedPasses and d.OwnedPasses.OmegaBays)
				local maxPossible = hasVip and 8 or 6
				if (d.MaxEquippedSlots or getMaxEquippedSlots(d)) >= maxPossible then
					return { Success = false, Error = string.format("🔓 Tous vos slots déblocables (%d/%d) sont déjà ouverts !", maxPossible, maxPossible) }
				end
			elseif productKey == "UpgradeBaySlotGold" then
				local maxSlots = d.MaxEquippedSlots or getMaxEquippedSlots(d)
				local hasUpgradable = false
				local levels = d.BaySlotLevels or {}
				for s = 1, maxSlots do
					if (levels[tostring(s)] or 0) < 2 then
						hasUpgradable = true
						break
					end
				end
				if not hasUpgradable then
					return { Success = false, Error = "⬆️ Toutes vos baies actives sont déjà niveau ★★QUANTUM !" }
				end
			elseif productKey == "ForceAnomaly" then
				local pityMythic = d.PityMythic or {}
				local allMaxed = true
				for _, boxDef in pairs(BlackHolesConfig.GetRollBoxes()) do
					if (pityMythic[boxDef.Id] or 0) < boxDef.PityMythicThreshold then
						allMaxed = false
						break
					end
				end
				if allMaxed then
					return { Success = false, Error = "💥 Votre jauge Pity Mythique est déjà à 100% !" }
				end
			elseif productKey == "SkipBattlePassTier" and (d.BattlePassXP or 0) >= MonetizationConfig.GetBattlePassMaxXP() then
				return { Success = false, Error = "👑 Vous êtes déjà au Palier 30/30 du Passe de Combat !" }
			end
		end
	end

	if MonetizationConfig.IsStudioSandbox() then
		local ok, msg = grantMonetizationProduct(player, productKey, extraParam)
		return { Success = ok, Granted = ok, Message = msg, Error = not ok and msg or nil }
	else
		if typeof(extraParam) == "string" and extraParam ~= "" then
			pendingProductContext[player] = pendingProductContext[player] or {}
			pendingProductContext[player][productKey] = extraParam
		end
		if prod.Type == "GamePass" then
			pcall(function()
				MarketplaceService:PromptGamePassPurchase(player, prod.Id)
			end)
		else
			pcall(function()
				MarketplaceService:PromptProductPurchase(player, prod.Id)
			end)
		end
		return { Success = true, Prompted = true, Granted = false, Message = "🛒 Fenêtre d'achat Roblox ouverte pour " .. prod.Name }
	end
end

Remotes.Functions.StartInGameTrialFunction.OnServerInvoke = function(player: Player)
	if not Security.IsSessionReady(player) or not Security.CheckRateLimit(player, "StartTrial", 5, 3) then
		return { Success = false, Error = "Action trop rapide ou profil en chargement" }
	end
	local d = PlayerDataStore[player]
	if not d then
		return { Success = false, Error = "Profil introuvable" }
	end
	if not d.OwnedPasses then
		d.OwnedPasses = {}
	end
	local ownsAllSub = (d.OwnedPasses.AutoCollectorPass == true)
		and (d.OwnedPasses.FastAutoRoll == true)
		and (d.OwnedPasses.CrystalIntensityPass == true)
	if d.OwnedPasses.AFKFactoryBundle == true or ownsAllSub then
		return { Success = false, Error = "✅ Vous possédez déjà l'Usine AFK complète !" }
	end
	local now = os.time()
	if typeof(d.AFKTrialExpiresAt) == "number" and d.AFKTrialExpiresAt > now then
		return {
			Success = false,
			AlreadyActive = true,
			RemainingSec = math.max(0, math.floor(d.AFKTrialExpiresAt - now)),
			Error = "⏳ Votre essai gratuit de 5 minutes est déjà actif !",
		}
	end
	if d.UsedAFKTrial == true then
		return { Success = false, AlreadyUsed = true, Error = "🎁 Vous avez déjà utilisé votre essai gratuit de 5 minutes !" }
	end

	local durationSec = 300
	d.UsedAFKTrial = true
	d.AFKTrialExpiresAt = now + durationSec
	SessionTrialPasses[player] = SessionTrialPasses[player] or {}
	SessionTrialPasses[player].AFKFactoryBundle = true
	SessionTrialPasses[player].AutoCollectorPass = true
	SessionTrialPasses[player].FastAutoRoll = true
	SessionTrialPasses[player].CrystalIntensityPass = true
	d.AutoCollectorEnabled = true
	updateSingularityVisual(player)
	applyPlayerCosmetics3D(player)
	sync(player)
	task.spawn(savePlayerData, player)
	return {
		Success = true,
		RemainingSec = durationSec,
		Message = "🎁 Essai Gratuit (5 MIN) activé ! Profitez de l'Usine AFK complète !",
	}
end

Remotes.Functions.ToggleAutoCollectorFunction.OnServerInvoke = function(player: Player)
	if not Security.IsSessionReady(player) or not Security.CheckRateLimit(player, "ToggleAuto", 8, 3) then
		return { Success = false, Error = "Action trop rapide ou profil en chargement" }
	end
	local d = PlayerDataStore[player]
	if not d then return { Success = false, Error = "Profil introuvable" } end
	if not d.OwnedPasses then d.OwnedPasses = {} end

	local inGameAfkTrialActive = typeof(d.AFKTrialExpiresAt) == "number" and d.AFKTrialExpiresAt > os.time()
	if not d.OwnedPasses.AutoCollectorPass and not inGameAfkTrialActive then
		if SessionTrialPasses[player] and (SessionTrialPasses[player].AutoCollectorPass or SessionTrialPasses[player].AFKFactoryBundle) then
			if SessionTrialPasses[player].AFKFactoryBundle then
				ensureGamePassOwnedOnServer(player, "AFKFactoryBundle", true)
			else
				ensureGamePassOwnedOnServer(player, "AutoCollectorPass", true)
			end
		end
	end

	if not hasEffectivePass(player, d, "AutoCollectorPass") then
		if MonetizationConfig.IsStudioSandbox() then
			d.OwnedPasses.AutoCollectorPass = true
			d.AutoCollectorEnabled = true
			applyPlayerCosmetics3D(player)
			sync(player)
			return { Success = true, Enabled = true, Message = "🤖 Pass Auto-Ramasseur débloqué & Drone Aimant activé !" }
		elseif ensureGamePassOwnedOnServer(player, "AutoCollectorPass", true) or ensureGamePassOwnedOnServer(player, "AFKFactoryBundle", true) then
			d.AutoCollectorEnabled = true
			applyPlayerCosmetics3D(player)
			sync(player)
			return { Success = true, Enabled = true, Message = "🤖 Auto-Ramasseur Magnétique : ACTIVÉ !" }
		else
			local prod = MonetizationConfig.GetProduct("AutoCollectorPass")
			if prod then
				pcall(function() MarketplaceService:PromptGamePassPurchase(player, prod.Id) end)
			end
			return { Success = false, NeedsPass = true, Error = "Requiert le Pass 🤖 Auto-Ramasseur" }
		end
	end

	d.AutoCollectorEnabled = not d.AutoCollectorEnabled
	applyPlayerCosmetics3D(player)
	sync(player)
	return {
		Success = true,
		Enabled = d.AutoCollectorEnabled,
		Message = d.AutoCollectorEnabled and "🤖 Auto-Ramasseur Magnétique : ACTIVÉ !" or "🤖 Auto-Ramasseur Magnétique : PAUSE",
	}
end

local function applyBattlePassTierReward(player: Player, d: PlayerData, tDef: any, isPremium: boolean): boolean
	local key = tostring(tDef.Tier)
	if isPremium then
		if d.ClaimedBPPremium[key] then
			return false
		end
		d.ClaimedBPPremium[key] = true
		if tDef.PremiumType == "Crystals" then
			d.PackCrystals = (d.PackCrystals or 0) + tDef.PremiumAmount
		elseif tDef.PremiumType == "Shards" then
			d.QuantumShards = (d.QuantumShards or 0) + tDef.PremiumAmount
		elseif tDef.PremiumType == "CosmeticTrail" then
			d.OwnedPasses.TrailTachyon = true
			applyPlayerCosmetics3D(player)
		elseif tDef.PremiumType == "CosmeticAura" then
			d.OwnedPasses.AuraEventHorizon = true
			applyPlayerCosmetics3D(player)
		elseif tDef.PremiumType == "SlotUpgrade" then
			grantMonetizationProduct(player, "UpgradeBaySlotGold")
		elseif tDef.PremiumType == "AntimatterToken" then
			grantMonetizationProduct(player, "InstantAntimatter")
		elseif tDef.PremiumType == "ApexPack" then
			grantMonetizationProduct(player, "SummonApexDirect", "GuaranteedApex")
		end
		return true
	else
		if d.ClaimedBPFree[key] then
			return false
		end
		d.ClaimedBPFree[key] = true
		if tDef.FreeType == "Crystals" then
			d.PackCrystals = (d.PackCrystals or 0) + tDef.FreeAmount
		elseif tDef.FreeType == "Shards" then
			d.QuantumShards = (d.QuantumShards or 0) + tDef.FreeAmount
		end
		return true
	end
end

Remotes.Functions.ClaimBattlePassRewardFunction.OnServerInvoke = function(player: Player, tierRaw: unknown, isPremiumRaw: unknown)
	if not Security.IsSessionReady(player) or not Security.CheckRateLimit(player, "ClaimReward", 8, 3) then
		return { Success = false, Error = "Action trop rapide ou profil en chargement" }
	end
	local d = PlayerDataStore[player]
	if not d then
		return { Success = false, Error = "Profil introuvable" }
	end
	if not d.ClaimedBPFree then d.ClaimedBPFree = {} end
	if not d.ClaimedBPPremium then d.ClaimedBPPremium = {} end
	if not d.OwnedPasses then d.OwnedPasses = {} end
	if not d.BaySlotLevels then d.BaySlotLevels = {} end

	local tiers = MonetizationConfig.GetBattlePassTiers()
	local xp = d.BattlePassXP or 0

	if tierRaw == "All" then
		local claimedCount = 0
		local hasPremium = (d.OwnedPasses.BattlePassPremium == true)
		for _, tDef in ipairs(tiers) do
			if xp < tDef.XPRequired then
				break
			end
			if applyBattlePassTierReward(player, d, tDef, false) then
				claimedCount += 1
			end
			if hasPremium and applyBattlePassTierReward(player, d, tDef, true) then
				claimedCount += 1
			end
		end
		if claimedCount == 0 then
			return { Success = false, Error = "Aucune récompense disponible à récupérer !" }
		end
		sync(player)
		task.spawn(savePlayerData, player)
		return { Success = true, Count = claimedCount, Message = string.format("🎁 %d récompense(s) du Passe récupérée(s) !", claimedCount) }
	end

	if not isFiniteNumber(tierRaw) then
		return { Success = false, Error = "Paramètres invalides" }
	end
	local tier = math.clamp(math.floor(tierRaw), 1, 30)
	local isPremium = (isPremiumRaw == true)
	local tDef = tiers[tier]
	if not tDef then return { Success = false, Error = "Palier introuvable" } end

	if xp < tDef.XPRequired then
		return { Success = false, Error = string.format("XP insuffisante (%d / %d XP requis)", xp, tDef.XPRequired) }
	end

	if isPremium then
		if d.OwnedPasses.BattlePassPremium ~= true then
			return { Success = false, NeedsPass = true, Error = "Débloquez le 👑 Passe Premium pour récupérer cette récompense !" }
		end
		if not applyBattlePassTierReward(player, d, tDef, true) then
			return { Success = false, Error = "Récompense Premium déjà récupérée" }
		end
		sync(player)
		return { Success = true, Message = "👑 Récompense Premium Palier " .. tier .. " récupérée : " .. tDef.PremiumLabel }
	else
		if not applyBattlePassTierReward(player, d, tDef, false) then
			return { Success = false, Error = "Récompense déjà récupérée" }
		end
		sync(player)
		return { Success = true, Message = "🎁 Récompense Gratuite Palier " .. tier .. " récupérée : " .. tDef.FreeLabel }
	end
end

-- VÉRIFICATION ET ATTRIBUTION DES GAMEPASSES
local function checkGamePasses(player: Player)
	local d = PlayerDataStore[player]
	if not d then return end
	if not d.OwnedPasses then d.OwnedPasses = {} end

	local products = MonetizationConfig.GetProducts()
	for key, prod in pairs(products) do
		if prod.Type == "GamePass" then
			local hasPermanentPass = (d.OwnedPasses[key] == true)
			if key == "OmegaBays" and d.HasVipBays then
				hasPermanentPass = true
			end
			if not MonetizationConfig.IsStudioSandbox() and not hasPermanentPass and prod.Id > 0 then
				local owns, isTrial, isConfirmedPurchased = queryGamePassOwnership(player, prod.Id)
				if owns then
					if PERMANENT_REWARD_PASSES[key] then
						if isConfirmedPurchased and not isTrial then
							d.OwnedPasses[key] = true
							if key == "OmegaBays" then
								d.HasVipBays = true
							end
						elseif isTrial then
							warn(string.format("[Monetization] checkGamePasses: Essai gratuit bloqué pour pass permanent %s (%s)", key, player.Name))
						end
					elseif isConfirmedPurchased and not isTrial then
						d.OwnedPasses[key] = true
						if key == "AFKFactoryBundle" then
							d.OwnedPasses.AutoCollectorPass = true
							d.OwnedPasses.FastAutoRoll = true
							d.OwnedPasses.CrystalIntensityPass = true
						end
					else
						SessionTrialPasses[player] = SessionTrialPasses[player] or {}
						SessionTrialPasses[player][key] = true
						if key == "AFKFactoryBundle" then
							SessionTrialPasses[player].AutoCollectorPass = true
							SessionTrialPasses[player].FastAutoRoll = true
							SessionTrialPasses[player].CrystalIntensityPass = true
						end
					end
				end
			elseif hasPermanentPass then
				d.OwnedPasses[key] = true
				if key == "OmegaBays" then
					d.HasVipBays = true
				elseif key == "AFKFactoryBundle" then
					d.OwnedPasses.AutoCollectorPass = true
					d.OwnedPasses.FastAutoRoll = true
					d.OwnedPasses.CrystalIntensityPass = true
				end
			end
		end
	end

	d.MaxEquippedSlots = getMaxEquippedSlots(d)

	-- Restauration ou expiration de l'Essai Gratuit in-game (5 min) de l'Usine AFK à la connexion
	if typeof(d.AFKTrialExpiresAt) == "number" and d.AFKTrialExpiresAt > 0 then
		local ownsAllSub = (d.OwnedPasses.AutoCollectorPass == true)
			and (d.OwnedPasses.FastAutoRoll == true)
			and (d.OwnedPasses.CrystalIntensityPass == true)
		if d.OwnedPasses.AFKFactoryBundle == true or ownsAllSub then
			d.AFKTrialExpiresAt = 0
		elseif d.AFKTrialExpiresAt > os.time() then
			SessionTrialPasses[player] = SessionTrialPasses[player] or {}
			SessionTrialPasses[player].AFKFactoryBundle = true
			SessionTrialPasses[player].AutoCollectorPass = true
			SessionTrialPasses[player].FastAutoRoll = true
			SessionTrialPasses[player].CrystalIntensityPass = true
		else
			d.AFKTrialExpiresAt = 0
			if SessionTrialPasses[player] then
				SessionTrialPasses[player].AFKFactoryBundle = nil
				SessionTrialPasses[player].AutoCollectorPass = nil
				SessionTrialPasses[player].FastAutoRoll = nil
				SessionTrialPasses[player].CrystalIntensityPass = nil
			end
			if not hasEffectivePass(player, d, "AutoCollectorPass") then
				d.AutoCollectorEnabled = false
			end
			task.spawn(savePlayerData, player)
		end
	end

	updateSingularityVisual(player)
	applyPlayerCosmetics3D(player)
	sync(player)
end

-- FOREVER PACK INFINI, CADEAUX GAMEPASS & TÉLÉPORTATION MULTI-ZONE
Remotes.Functions.ClaimForeverPackFunction.OnServerInvoke = function(player: Player)
	if not Security.IsSessionReady(player) or not Security.CheckRateLimit(player, "ForeverPack", 8, 2) then
		return { Success = false, Error = "Action trop rapide ou profil en chargement" }
	end
	local d = PlayerDataStore[player]
	if not d then return { Success = false, Error = "Profil introuvable" } end
	local curIdx = math.max(1, d.ForeverPackIndex or 1)
	local step = MonetizationConfig.GetForeverPackStep(curIdx)
	if step.IsFree then
		local msg = grantForeverStepReward(player, d, step)
		d.ForeverPackIndex = curIdx + 1
		sync(player)
		savePlayerData(player)
		return { Success = true, Message = msg, NewIndex = d.ForeverPackIndex }
	end

	if not step.ProductKey then
		return { Success = false, Error = "Palier invalide" }
	end
	local stepProd = MonetizationConfig.GetProduct(step.ProductKey)
	if stepProd and stepProd.IsPaidRandom and Security.WaitAndIsPaidRandomRestricted(player, 2.0) then
		return { Success = false, Error = "Achats aléatoires restreints dans votre région (PolicyService)." }
	end
	if MonetizationConfig.IsStudioSandbox() then
		local ok, msg = grantMonetizationProduct(player, step.ProductKey)
		return { Success = ok, Message = msg, Error = not ok and msg or nil, NewIndex = d.ForeverPackIndex }
	else
		local prod = MonetizationConfig.GetProduct(step.ProductKey)
		if prod then
			pcall(function() MarketplaceService:PromptProductPurchase(player, prod.Id) end)
		end
		return { Success = false, Prompted = true, Message = "Paiement Robux ouvert pour " .. step.Label }
	end
end

Remotes.Functions.GiftPassToPlayerFunction.OnServerInvoke = function(player: Player, targetUserIdRaw: unknown, passKeyRaw: unknown)
	if not Security.IsSessionReady(player) or not Security.CheckRateLimit(player, "GiftPass", 4, 1) then
		return { Success = false, Error = "Action trop rapide ou profil en chargement" }
	end
	if not isFiniteNumber(targetUserIdRaw) or typeof(passKeyRaw) ~= "string" then
		return { Success = false, Error = "Paramètres cadeau invalides" }
	end
	local prod = MonetizationConfig.GetProduct(passKeyRaw)
	if not prod or prod.Type ~= "GamePass" then
		return { Success = false, Error = "Ce produit n'est pas un GamePass éligible au cadeau !" }
	end
	local targetPlayer = Players:GetPlayerByUserId(targetUserIdRaw)
	local targetData = targetPlayer and PlayerDataStore[targetPlayer]
	if not targetPlayer or not targetData or not Security.IsSessionReady(targetPlayer) then
		return { Success = false, Error = "Joueur destinataire hors-ligne ou non prêt !" }
	end
	if targetPlayer == player and not MonetizationConfig.IsStudioSandbox() then
		return { Success = false, Error = "Sélectionnez un autre joueur pour lui offrir un cadeau !" }
	end
	if (targetData.OwnedPasses and targetData.OwnedPasses[passKeyRaw] == true) or (passKeyRaw == "OmegaBays" and targetData.HasVipBays == true) then
		return { Success = false, Error = targetPlayer.DisplayName .. " possède déjà " .. prod.Name .. " !" }
	end
	if not MonetizationConfig.IsStudioSandbox() and prod.Id > 0 then
		local owns, isTrial, isConfirmedPurchased = queryGamePassOwnership(targetPlayer, prod.Id)
		if owns and isConfirmedPurchased and not isTrial then
			ensureGamePassOwnedOnServer(targetPlayer, passKeyRaw)
			return { Success = false, Error = targetPlayer.DisplayName .. " possède déjà " .. prod.Name .. " !" }
		end
	end

	if MonetizationConfig.IsStudioSandbox() then
		local ok, _ = grantMonetizationProduct(targetPlayer, passKeyRaw)
		if ok then
			Remotes.Events.GlobalAnnounceEvent:FireAllClients({
				PlayerName = player.DisplayName,
				ShowToAll = true,
				Text = string.format("🎁 %s VIENT D'OFFRIR [%s] À %s !", string.upper(player.DisplayName), prod.Name, string.upper(targetPlayer.DisplayName)),
				TierName = "CADEAU SERVEUR",
				TierColor = { 255, 190, 50 },
			})
			return { Success = true, Message = string.format("🎁 Cadeau livré à %s : %s !", targetPlayer.DisplayName, prod.Name) }
		end
		return { Success = false, Error = "Échec de livraison du cadeau" }
	else
		local giftProdId = prod.GiftProductId
		if not giftProdId then
			return { Success = false, Error = "Produit cadeau non configuré pour " .. prod.Name }
		end
		-- Contrôle anti-arbitrage régional (Roblox GetUsersPriceLevelsAsync) :
		-- Fail-closed si senderLevel < targetLevel (bloqué avant PromptProductPurchase),
		-- Fail-open avec warn() si l'API est indisponible (Studio/offline/erreur réseau) ou réponse incomplète.
		local priceOk, priceLevels = pcall(function()
			return (MarketplaceService :: any):GetUsersPriceLevelsAsync({ player.UserId, targetPlayer.UserId })
		end)
		if priceOk and typeof(priceLevels) == "table" then
			local levelByUserId: { [number]: number } = {}
			for _, entry in ipairs(priceLevels) do
				if typeof(entry) == "table" and typeof(entry.UserId) == "number" and typeof(entry.PriceLevel) == "number" then
					levelByUserId[entry.UserId] = entry.PriceLevel
				end
			end
			local senderLevel = levelByUserId[player.UserId]
			local targetLevel = levelByUserId[targetPlayer.UserId]
			if typeof(senderLevel) == "number" and typeof(targetLevel) == "number" then
				if senderLevel < targetLevel then
					return { Success = false, Error = "Cadeau indisponible : différence de tarification régionale avec ce joueur." }
				end
			else
				warn(string.format("[Monetization] GetUsersPriceLevelsAsync incomplet (%s=%s, %s=%s)", player.Name, tostring(senderLevel), targetPlayer.Name, tostring(targetLevel)))
			end
		else
			warn(string.format("[Monetization] GetUsersPriceLevelsAsync indisponible (%s -> %s): %s", player.Name, targetPlayer.Name, tostring(priceLevels)))
		end
		if not player.Parent or not PlayerDataStore[player] then
			return { Success = false, Error = "Session expirée" }
		end
		if not targetPlayer.Parent or not PlayerDataStore[targetPlayer] or not Security.IsSessionReady(targetPlayer) then
			return { Success = false, Error = "Joueur destinataire hors-ligne ou non prêt !" }
		end
		local buyerData = PlayerDataStore[player]
		local giftIntent = {
			TargetId = targetUserIdRaw,
			TargetName = targetPlayer.DisplayName,
			PassKey = passKeyRaw,
			CreatedAt = os.time(),
		}
		pendingGiftRecipient[player] = giftIntent
		if buyerData then
			buyerData.PendingGiftTarget = giftIntent
		end
		pcall(function() MarketplaceService:PromptProductPurchase(player, giftProdId) end)
		return { Success = true, Prompted = true, Message = string.format("Fenêtre cadeau ouverte pour offrir %s à %s...", prod.Name, targetPlayer.DisplayName) }
	end
end

Remotes.Functions.TeleportZoneFunction.OnServerInvoke = function(player: Player, zoneRaw: unknown)
	if not Security.IsSessionReady(player) or not Security.CheckRateLimit(player, "TeleportZone", 6, 2) then
		return { Success = false, Error = "Action trop rapide ou profil en chargement" }
	end
	if typeof(zoneRaw) ~= "string" then
		return { Success = false, Error = "Zone invalide" }
	end
	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not hrp then
		return { Success = false, Error = "Personnage non prêt" }
	end
	if zoneRaw == "Plaza" then
		local plaza = Workspace:FindFirstChild("CentralPlaza")
		local ring = plaza and plaza:FindFirstChild("AFKChamberRing") :: BasePart?
		local dest = ring and (ring.Position + Vector3.new(0, 4.5, 16)) or Vector3.new(0, 5, 16)
		hrp.CFrame = CFrame.new(dest, ring and ring.Position or Vector3.new(0, 2, 0))
		return { Success = true, Message = "🏛️ Téléporté vers la Place Centrale & Chambre AFK !" }
	else
		local station = getPlayerStation(player)
		local spawnPart = station and station:FindFirstChild("StationSpawn") :: SpawnLocation?
		local dest = spawnPart and (spawnPart.Position + Vector3.new(0, 4, 0)) or Vector3.new(0, 5, -50)
		hrp.CFrame = CFrame.new(dest)
		return { Success = true, Message = "🛰️ Téléporté vers votre Station !" }
	end
end

local function onPlayerAdded(player: Player)
	Security.InitPlayer(player)
	local assignedIdx = assignPlotToPlayer(player)
	if not assignedIdx then
		Security.CleanupPlayer(player)
		player:Kick("Serveur complet (6/6 stations occupées). Rejoignez un autre serveur !")
		return
	end
	local loadedData = loadPlayerData(player)

	if loadedData and typeof(loadedData.PendingGiftNotices) == "table" and #loadedData.PendingGiftNotices > 0 then
		local notices = loadedData.PendingGiftNotices
		loadedData.PendingGiftNotices = nil
		loadedData._ConsumedGiftNoticeIds = loadedData._ConsumedGiftNoticeIds or {}
		for _, notice in ipairs(notices) do
			if notice.Id then
				loadedData._ConsumedGiftNoticeIds[tostring(notice.Id)] = true
			end
			loadedData.PackCrystals = (loadedData.PackCrystals or 0) + (tonumber(notice.BonusCrystals) or 0)
			loadedData.QuantumShards = (loadedData.QuantumShards or 0) + (tonumber(notice.BonusShards) or 0)
		end
		task.delay(2.5, function()
			if player.Parent == Players then
				for _, notice in ipairs(notices) do
					sendRadioComm(player, "OfflineGift_" .. tostring(notice.Id or notice.PassKey or ""), "A.R.C.H.I.V.E. // CADEAU", "Cadeau Reçu Hors-Ligne !", tostring(notice.Message or "Un joueur vous a offert un GamePass !"), Color3.fromRGB(255, 200, 40), 1)
				end
				sync(player)
			end
		end)
	end

	task.spawn(function()
		Security.ResolvePolicyAsync(player, function(p)
			if p.Parent == Players then
				sync(p)
			end
		end)
		if player.Parent == Players then
			sync(player)
		end
	end)

	task.spawn(function()
		while player.Parent == Players do
			task.wait(2)
			local char = player.Character
			local hrp = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
			if hrp and hrp.Position.Y < -35 then
				local station = getPlayerStation(player)
				local spawnPart = station and station:FindFirstChild("StationSpawn") :: SpawnLocation?
				if spawnPart then
					hrp.CFrame = CFrame.new(spawnPart.Position + Vector3.new(0, 4, 0))
				else
					hrp.CFrame = CFrame.new(0, 8, 0)
				end
			end
		end
	end)

	if loadedData then
		local now = os.time()
		local lastSeen = loadedData.LastSeenTimestamp or now
		local elapsed = math.max(0, now - lastSeen)
		local totalGPM, _ = calculatePlayerTotalGPM(loadedData)
		local offlineReport = Loyalty.Config.CalculateOfflineReward(totalGPM, elapsed)
		if offlineReport.Eligible and offlineReport.Credits > 0 then
			loadedData.PendingOfflineReport = offlineReport
		else
			loadedData.PendingOfflineReport = nil
		end
		loadedData.LastSeenTimestamp = now
	end

	task.spawn(function()
		local anyNewFriend = false
		local joinedFriends: { Player } = {}
		for _, other in ipairs(Players:GetPlayers()) do
			if other ~= player and other.Parent == Players then
				local key = CoPlay.GetFriendshipKey(player.UserId, other.UserId)
				if CoPlay.FriendshipCache[key] == nil then
					local ok, isFriend = pcall(player.IsFriendsWith, player, other.UserId)
					if ok then
						CoPlay.FriendshipCache[key] = (isFriend == true)
					end
				end
				if CoPlay.FriendshipCache[key] == true then
					anyNewFriend = true
					table.insert(joinedFriends, other)
				end
			end
		end
		if anyNewFriend and player.Parent == Players then
			sync(player)
			for _, other in ipairs(joinedFriends) do
				if other.Parent == Players then
					sync(other)
					sendRadioComm(player, "CoPlayFriendJoin_" .. tostring(other.UserId), "ESCADRILLE // CO-PLAY", "Allié Détecté !", string.format("%s est dans ta session ! Bonus Escadrille Co-Play actif.", other.DisplayName or other.Name), Color3.fromRGB(0, 255, 160), 7)
					sendRadioComm(other, "CoPlayFriendJoin_" .. tostring(player.UserId), "ESCADRILLE // CO-PLAY", "Allié Détecté !", string.format("%s vient de rejoindre ! Bonus Escadrille Co-Play actif.", player.DisplayName or player.Name), Color3.fromRGB(0, 255, 160), 7)
				end
			end
		end
	end)
	player.CharacterAdded:Connect(function(char)
		task.delay(0.15, function()
			if char and char.Parent then
				local station = getPlayerStation(player)
				local spawnPart = station and station:FindFirstChild("StationSpawn") :: SpawnLocation?
				local hrp = char:FindFirstChild("HumanoidRootPart") :: BasePart?
				if spawnPart and hrp and (hrp.Position - spawnPart.Position).Magnitude > 42 then
					hrp.CFrame = CFrame.new(spawnPart.Position + Vector3.new(0, 3.5, 0))
				end
			end
			applyPlayerCosmetics3D(player)
			updatePlayerSignatureAura(player)
			if syncMiningSquadron then syncMiningSquadron(player) end
		end)
	end)
	task.delay(0.5, function()
		if player.Character then
			local station = getPlayerStation(player)
			local spawnPart = station and station:FindFirstChild("StationSpawn") :: SpawnLocation?
			local hrp = player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
			if spawnPart and hrp and (hrp.Position - spawnPart.Position).Magnitude > 42 then
				hrp.CFrame = CFrame.new(spawnPart.Position + Vector3.new(0, 3.5, 0))
			end
		end
		local jd = PlayerDataStore[player]
		if ENABLE_QUESTS_SYSTEM and jd then
			evaluateRetroactiveStoryQuest(player, jd, false)
		end
		sync(player)
		updateSingularityVisual(player)
		updateFlexPedestals(player)
	updateStationCrateVisual(player)
	updatePlayerSignatureAura(player)
		checkGamePasses(player)
	end)

	local loadedData = PlayerDataStore[player]
	activeQuestCinematicUntil[player] = nil
	if loadedData and (loadedData.Dimension or 1) == 1 and (loadedData.StoryQuestId or 1) <= 3 then
		local pIdx = PlayerPlotIndex[player]
		if pIdx then
			for _ = 1, 3 do
				pcall(spawnFieldPickup, "EnergyCrystal", true, pIdx)
			end
			pcall(spawnFieldPickup, "GoldenFragment", true, pIdx)
		end
	end

	task.delay(7.0, function()
		if player.Parent and ENABLE_QUESTS_SYSTEM and not playerIntroSent[player] then
			local d = PlayerDataStore[player]
			if d then
				playerIntroSent[player] = true
				local isFirstBoot = ((not d.StoryQuestIntroSeen) or RunService:IsStudio())
					and ((d.StoryQuestId or 1) == 1)
					and ((d.Dimension or 1) == 1)
				activeQuestCinematicUntil[player] = nil
				d.StoryQuestIntroSeen = true
				Remotes.Events.QuestCinematicEvent:FireClient(player, "ColdBoot", {
					FirstBoot = isFirstBoot,
					Dimension = d.Dimension or 1,
					StoryQuestId = d.StoryQuestId or 1,
				})
			end
		end
	end)

	startDropper(player)
end

local function onPlayerRemoving(player: Player)
	if pendingContainment[player] then
		resolvePendingContainmentAsLoss(player, false)
	end
	local leavingData = PlayerDataStore[player]
	local leavingSnapshot = if leavingData then table.clone(leavingData) else nil
	if leavingData then
		leavingData.LastSeenTimestamp = os.time()
	end
	-- Sauvegarde critique prioritaire avant toute publication OrderedDataStore
	savePlayerData(player, true, true)
	if leavingSnapshot and GlobalLB.Publish then
		task.spawn(function()
			pcall(GlobalLB.Publish, player, true, leavingSnapshot)
		end)
	end
	Security.CleanupPlayer(player)
	WildRiftsServer.CleanupPlayer(player)
	SessionTrialPasses[player] = nil
	pendingRareBroadcast[player] = nil
	GlobalLB.SyncThrottle.LastSyncAt[player] = nil
	GlobalLB.SyncThrottle.PendingSync[player] = nil
	GlobalLB.SyncThrottle.LastSlotVfxAt[player] = nil
	GlobalLB.SyncThrottle.PendingSlotVfxCash[player] = nil
	GlobalLB.PlayerPublished[player] = nil
	Loyalty.PendingNotificationOptIn[player] = nil
	releasePlotFromPlayer(player)
	CoPlay.SimulatedCounts[player] = nil
	CoPlay.CrystalRemainder[player] = nil
	for _, other in ipairs(Players:GetPlayers()) do
		if other ~= player then
			local key = CoPlay.GetFriendshipKey(player.UserId, other.UserId)
			local wasFriend = CoPlay.FriendshipCache[key] == true
			CoPlay.FriendshipCache[key] = nil
			if wasFriend and other.Parent == Players and PlayerDataStore[other] then
				task.defer(sync, other)
			end
		end
	end
	pendingGiftRecipient[player] = nil
	pendingProductContext[player] = nil
	PlayerDataStore[player] = nil
	activeQuestCinematicUntil[player] = nil
	playerIntroSent[player] = nil
	pendingCaseQuests[player] = nil
	radioCommCooldowns[player] = nil
	playerClickCooldowns[player] = nil
	for _, state in pairs(activeBreakables) do
		if state.Contributors then
			state.Contributors[player] = nil
		end
	end
end

-- BOUCLE PLACE CENTRALE : CLASSEMENT SERVEUR TOP 6 & TOTEM (TOUTES LES 3s)
task.spawn(function()
	while true do
		task.wait(3)
		local plaza = Workspace:FindFirstChild("CentralPlaza")
		if plaza then
			-- 1. Mise à jour du Tableau de Classement Top 6 GPM
			local board = plaza:FindFirstChild("ServerLeaderboardBoard")
			local sGui = board and board:FindFirstChild("BoardGui")
			local rowsLbl = sGui and sGui:FindFirstChild("RowsLabel", true) :: TextLabel?
			if rowsLbl then
				local entries = {}
				for _, p in ipairs(Players:GetPlayers()) do
					local d = PlayerDataStore[p]
					if d then
						local gpm, _ = calculatePlayerTotalGPM(d)
						table.insert(entries, { Name = p.DisplayName, GPM = gpm, Dim = d.Dimension or 1, Plot = PlayerPlotIndex[p] or 1 })
					end
				end
				table.sort(entries, function(a, b) return a.GPM > b.GPM end)
				local lines = {}
				for i = 1, math.min(6, #entries) do
					local e = entries[i]
					local medal = (i == 1 and "🥇") or (i == 2 and "🥈") or (i == 3 and "🥉") or ("#" .. i)
					table.insert(lines, string.format("%s %s (Plot %d)\n   ⚡ $%s/m • Dim %d", medal, e.Name, e.Plot, NumberFormatter.Format(e.GPM), e.Dim))
				end
				rowsLbl.Text = (#lines > 0) and table.concat(lines, "\n") or "En attente de joueurs..."
			end

			-- 1b. Mise à jour des 3 Panneaux Globaux (Power / Codex / Explorer) avec fusion temps réel
			if GlobalLB.UpdateBoards then
				GlobalLB.UpdateBoards(plaza)
			end

			-- 2. Mise à jour du Totem Serveur x2 Luck
			local totem = plaza:FindFirstChild("ServerLuckTotem")
			local tBb = totem and totem:FindFirstChild("TotemBillboard")
			local statusLbl = tBb and tBb:FindFirstChild("StatusLabel") :: TextLabel?
			if statusLbl then
				local rem = serverSuperLuckEndTime - os.time()
				if rem > 0 then
					local mins = math.floor(rem / 60)
					local secs = rem % 60
					statusLbl.Text = string.format("🗿 TOTEM x2 ACTIF : %02d:%02d\nSponsor : %s", mins, secs, serverSuperLuckSponsor ~= "" and serverSuperLuckSponsor or "VIP")
					statusLbl.TextColor3 = Color3.fromRGB(0, 255, 160)
				else
					statusLbl.Text = "🗿 TOTEM SERVEUR\nx2 LUCK & CRISTAUX (10 MIN)"
					statusLbl.TextColor3 = Color3.fromRGB(255, 215, 0)
				end
			end
		end
	end
end)

-- BOUCLE D'EXPIRATION ESSAI GRATUIT (5s pour essai in-game 5 min, 30s pour poll Roblox) : révoque en temps réel les Essais Gratuits expirés ou promeut en achat confirmé
task.spawn(function()
	local lastRobloxPollAt = 0
	while true do
		task.wait(5)
		local now = os.time()

		-- 1. Vérification rapide (5s) de l'Essai Gratuit in-game AFKFactoryBundle (actif même en Studio)
		for _, player in ipairs(Players:GetPlayers()) do
			local d = PlayerDataStore[player]
			if d and typeof(d.AFKTrialExpiresAt) == "number" and d.AFKTrialExpiresAt > 0 then
				local ownsAllSub = d.OwnedPasses
					and d.OwnedPasses.AutoCollectorPass == true
					and d.OwnedPasses.FastAutoRoll == true
					and d.OwnedPasses.CrystalIntensityPass == true
				if d.OwnedPasses and (d.OwnedPasses.AFKFactoryBundle == true or ownsAllSub) then
					d.AFKTrialExpiresAt = 0
					if SessionTrialPasses[player] then
						SessionTrialPasses[player].AFKFactoryBundle = nil
						SessionTrialPasses[player].AutoCollectorPass = nil
						SessionTrialPasses[player].FastAutoRoll = nil
						SessionTrialPasses[player].CrystalIntensityPass = nil
					end
					sync(player)
				elseif now >= d.AFKTrialExpiresAt then
					d.AFKTrialExpiresAt = 0
					if SessionTrialPasses[player] then
						SessionTrialPasses[player].AFKFactoryBundle = nil
						SessionTrialPasses[player].AutoCollectorPass = nil
						SessionTrialPasses[player].FastAutoRoll = nil
						SessionTrialPasses[player].CrystalIntensityPass = nil
					end
					if not hasEffectivePass(player, d, "AutoCollectorPass") then
						d.AutoCollectorEnabled = false
					end
					applyPlayerCosmetics3D(player)
					sync(player)
					task.spawn(savePlayerData, player)
				else
					SessionTrialPasses[player] = SessionTrialPasses[player] or {}
					local t = SessionTrialPasses[player]
					if not (t.AFKFactoryBundle and t.AutoCollectorPass and t.FastAutoRoll and t.CrystalIntensityPass) then
						t.AFKFactoryBundle = true
						t.AutoCollectorPass = true
						t.FastAutoRoll = true
						t.CrystalIntensityPass = true
						applyPlayerCosmetics3D(player)
						sync(player)
					end
				end
			end
		end

		if MonetizationConfig.IsStudioSandbox() then
			continue
		end
		if (now - lastRobloxPollAt) < 30 then
			continue
		end
		lastRobloxPollAt = now

		for player, trials in pairs(SessionTrialPasses) do
			if player.Parent == Players and PlayerDataStore[player] and next(trials) ~= nil then
				local d = PlayerDataStore[player]
				local inGameAfkTrialActive = (typeof(d.AFKTrialExpiresAt) == "number" and d.AFKTrialExpiresAt > now)
				local bundleStillValid = inGameAfkTrialActive
				if trials.AFKFactoryBundle == true and not inGameAfkTrialActive then
					local bProd = MonetizationConfig.GetProduct("AFKFactoryBundle")
					if bProd and bProd.Id > 0 then
						local owns, isTrial, isConfirmedPurchased = queryGamePassOwnership(player, bProd.Id)
						if owns then
							if isConfirmedPurchased and not isTrial then
								ensureGamePassOwnedOnServer(player, "AFKFactoryBundle", false)
							end
							bundleStillValid = true
						else
							trials.AFKFactoryBundle = nil
							trials.AutoCollectorPass = nil
							trials.FastAutoRoll = nil
							trials.CrystalIntensityPass = nil
							if not hasEffectivePass(player, d, "AutoCollectorPass") then
								d.AutoCollectorEnabled = false
							end
							applyPlayerCosmetics3D(player)
							sync(player)
						end
					end
				end
				for passKey, active in pairs(table.clone(trials)) do
					if active == true and passKey ~= "AFKFactoryBundle" then
						if bundleStillValid and (passKey == "AutoCollectorPass" or passKey == "FastAutoRoll" or passKey == "CrystalIntensityPass") then
							continue
						end
						local prod = MonetizationConfig.GetProduct(passKey)
						if prod and prod.Type == "GamePass" and prod.Id > 0 then
							local owns, isTrial, isConfirmedPurchased = queryGamePassOwnership(player, prod.Id)
							if not owns then
								trials[passKey] = nil
								if passKey == "AutoCollectorPass" and not hasEffectivePass(player, d, "AutoCollectorPass") then
									d.AutoCollectorEnabled = false
								end
								applyPlayerCosmetics3D(player)
								sync(player)
							elseif isConfirmedPurchased and not isTrial then
								ensureGamePassOwnedOnServer(player, passKey, false)
							end
						end
					end
				end
			end
		end
	end
end)

-- BOUCLE CHAMBRE AFK CENTRALE : +2/+3 CRISTAUX & +12/+15 XP TOUTES LES 10s
task.spawn(function()
	while true do
		task.wait(10)
		local plaza = Workspace:FindFirstChild("CentralPlaza")
		local ring = plaza and plaza:FindFirstChild("AFKChamberRing") :: BasePart?
		if ring then
			for _, p in ipairs(Players:GetPlayers()) do
				local d = PlayerDataStore[p]
				local char = p.Character
				local hrp = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
				if d and hrp then
					local flatDist = Vector2.new(hrp.Position.X - ring.Position.X, hrp.Position.Z - ring.Position.Z).Magnitude
					if flatDist <= 13.0 then
						local isRobloxPremium = (p.MembershipType == Enum.MembershipType.Premium)
						local cryGain = CoPlay.ApplyCrystalBonus(p, isRobloxPremium and 3 or 2)
						local xpGain = isRobloxPremium and 5 or 4
						d.PackCrystals = (d.PackCrystals or 0) + cryGain
						d.BattlePassXP = (d.BattlePassXP or 0) + xpGain
						sync(p)
					end
				end
			end
		end
	end
end)

-- BOUCLE D'AUTO-SAUVEGARDE EN ARRIÈRE-PLAN (TOUTES LES 60 SECONDES)
task.spawn(function()
	while true do
		task.wait(60)
		for _, p in ipairs(Players:GetPlayers()) do
			local pd = PlayerDataStore[p]
			if p.Parent and pd then
				pd.LastSeenTimestamp = os.time()
				task.spawn(savePlayerData, p)
			end
		end
	end
end)

-- BOUCLES LEADERBOARDS GLOBAUX : PUBLICATION THROTTLÉE 90s & REFRESH CLOUD 60s
task.spawn(function()
	while true do
		task.wait(90)
		for _, p in ipairs(Players:GetPlayers()) do
			if p.Parent and PlayerDataStore[p] and GlobalLB.Publish then
				task.spawn(GlobalLB.Publish, p, false)
			end
		end
	end
end)

task.spawn(function()
	while true do
		task.wait(60)
		if GlobalLB.RefreshFromCloud then
			pcall(GlobalLB.RefreshFromCloud)
		end
	end
end)

-- FLUSH FINAL À LA FERMETURE DU SERVEUR
game:BindToClose(function()
	print(">>> [DataStore] Fermeture du serveur : Sauvegarde prioritaire CosmicPlayerData_v2...")
	local active = Players:GetPlayers()
	local criticalSavesRemaining = #active
	local lbSnapshots: { { Player: Player, Data: PlayerData } } = {}

	for _, p in ipairs(active) do
		local pd = PlayerDataStore[p]
		if pd then
			table.insert(lbSnapshots, { Player = p, Data = table.clone(pd) })
		end
		task.spawn(function()
			pcall(savePlayerData, p, true, true)
			criticalSavesRemaining -= 1
		end)
	end

	local maxCriticalWait = RunService:IsStudio() and 3.5 or 22
	local startWait = os.clock()
	while criticalSavesRemaining > 0 and (os.clock() - startWait < maxCriticalWait) do
		task.wait(0.05)
	end

	-- Publication secondaire non bloquante sur GlobalLB (ne peut jamais retarder CosmicPlayerData_v2)
	if GlobalLB.Publish and #lbSnapshots > 0 then
		local lbRemaining = #lbSnapshots
		for _, snap in ipairs(lbSnapshots) do
			task.spawn(function()
				pcall(GlobalLB.Publish, snap.Player, true, snap.Data)
				lbRemaining -= 1
			end)
		end
		local lbWait = os.clock()
		local maxLbWait = RunService:IsStudio() and 0.5 or 2.0
		while lbRemaining > 0 and (os.clock() - lbWait < maxLbWait) do
			task.wait(0.05)
		end
	end
	print(">>> [DataStore] Toutes les sauvegardes Cloud prioritaires terminées.")
end)

-- GESTION DES TRANSACTIONS ROBUX (GAMEPASSES & DEVPRODUCTS)
MarketplaceService.ProcessReceipt = function(receiptInfo: { PlayerId: number, ProductId: number, PurchaseId: string })
	local player = Players:GetPlayerByUserId(receiptInfo.PlayerId)
	if not player then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end

	local waitStart = os.clock()
	while Security.LoadState[player] == "Loading" and (os.clock() - waitStart < 8) do
		task.wait(0.1)
	end
	if not Security.IsSessionReady(player) then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end

	local d = PlayerDataStore[player]
	if not d then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end

	local purchaseId = tostring(receiptInfo.PurchaseId or "")
	if purchaseId ~= "" then
		d.ProcessedReceipts = d.ProcessedReceipts or {}
		if d.ProcessedReceipts[purchaseId] then
			return Enum.ProductPurchaseDecision.PurchaseGranted
		end
	end

	local giftPass = MonetizationConfig.GetPassByGiftProductId(receiptInfo.ProductId)
	if giftPass then
		local intent = pendingGiftRecipient[player] or d.PendingGiftTarget
		local targetId = intent and intent.PassKey == giftPass.Key and tonumber(intent.TargetId) or nil
		local targetPlayer = targetId and Players:GetPlayerByUserId(targetId) or nil
		local deliveredOk = false

		if targetPlayer and PlayerDataStore[targetPlayer] then
			local tData = PlayerDataStore[targetPlayer]
			if tData.OwnedPasses and tData.OwnedPasses[giftPass.Key] then
				local compCrystals = math.max(150, giftPass.PriceRobux * 2)
				tData.PackCrystals = (tData.PackCrystals or 0) + compCrystals
				tData.QuantumShards = (tData.QuantumShards or 0) + 100
				sync(targetPlayer)
				deliveredOk = true
			else
				deliveredOk = select(1, pcall(grantMonetizationProduct, targetPlayer, giftPass.Key)) == true
			end
			if deliveredOk then
				savePlayerData(targetPlayer)
				Remotes.Events.GlobalAnnounceEvent:FireAllClients({
					PlayerName = player.DisplayName,
					ShowToAll = true,
					Text = string.format("🎁 %s VIENT D'OFFRIR [%s] À %s !", string.upper(player.DisplayName), giftPass.Name, string.upper(targetPlayer.DisplayName)),
					TierName = "CADEAU SERVEUR",
					TierColor = { 255, 190, 50 },
				})
			end
		elseif targetId and targetId ~= player.UserId and isDataStoreOperational and playerDataStoreService then
			-- Cas 2 : le destinataire a quitté le serveur avant ProcessReceipt -> livraison atomique dans son DataStore Cloud (fusionnée même s'il s'est reconnecté sur un Serveur B)
			local targetKey = "Player_" .. tostring(targetId)
			local giftNoticeId = (purchaseId ~= "" and ("gift_" .. purchaseId)) or HttpService:GenerateGUID(false)
			local updOk = pcall(function()
				playerDataStoreService:UpdateAsync(targetKey, function(oldData)
					local tbl = if typeof(oldData) == "table" then oldData else {}
					tbl.OwnedPasses = tbl.OwnedPasses or {}
					tbl.PendingGiftNotices = tbl.PendingGiftNotices or {}
					if tbl.OwnedPasses[giftPass.Key] then
						local compCrystals = math.max(150, giftPass.PriceRobux * 2)
						table.insert(tbl.PendingGiftNotices, {
							Id = giftNoticeId,
							PassKey = giftPass.Key,
							BonusCrystals = compCrystals,
							BonusShards = 100,
							Message = string.format("🎁 %s vous a offert %s (déjà possédé -> +%d 💎 & +100 🔮) !", player.DisplayName, giftPass.Name, compCrystals),
						})
					else
						tbl.OwnedPasses[giftPass.Key] = true
						if giftPass.Key == "AFKFactoryBundle" then
							tbl.OwnedPasses.AutoCollectorPass = true
							tbl.OwnedPasses.FastAutoRoll = true
							tbl.OwnedPasses.CrystalIntensityPass = true
						end
						table.insert(tbl.PendingGiftNotices, {
							Id = giftNoticeId,
							PassKey = giftPass.Key,
							BonusCrystals = 0,
							BonusShards = 0,
							Message = string.format("🎁 %s vous a offert [%s] !", player.DisplayName, giftPass.Name),
						})
					end
					return tbl
				end)
			end)
			deliveredOk = updOk
		else
			-- Cas 3 : aucune cible valide -> crédit sur l'acheteur pour qu'aucun Robux ne soit perdu
			if d.OwnedPasses and d.OwnedPasses[giftPass.Key] then
				local compCrystals = math.max(150, giftPass.PriceRobux * 2)
				d.PackCrystals = (d.PackCrystals or 0) + compCrystals
				d.QuantumShards = (d.QuantumShards or 0) + 100
				deliveredOk = true
			else
				deliveredOk = select(1, pcall(grantMonetizationProduct, player, giftPass.Key)) == true
			end
		end

		if not deliveredOk then
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end
		pendingGiftRecipient[player] = nil
	pendingProductContext[player] = nil
		d.PendingGiftTarget = nil
		if purchaseId ~= "" then
			d.ProcessedReceipts[purchaseId] = true
		end
		local savedGiftOk = savePlayerData(player)
		if not savedGiftOk and isDataStoreOperational then
			if purchaseId ~= "" then
				d.ProcessedReceipts[purchaseId] = nil
			end
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end
		sync(player)
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end

	local prod = MonetizationConfig.GetProductById(receiptInfo.ProductId)
	if not prod then
		warn("[Monetization] ProcessReceipt: produit inconnu ProductId=" .. tostring(receiptInfo.ProductId))
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end

	local invBackup = if d.Inventory then table.clone(d.Inventory) else {}
	local eqBackup = if d.EquippedUids then table.clone(d.EquippedUids) else {}
	local passesBackup = if d.OwnedPasses then table.clone(d.OwnedPasses) else {}
	local snapCredits = d.Credits
	local snapCrystals = d.PackCrystals
	local snapShards = d.QuantumShards
	local snapAntimatter = d.AntimatterTokens
	local snapStarter = d.StarterPackBought
	local snapForever = d.ForeverPackIndex
	local snapExtraBays = d.ExtraUnlockedBays

	local ctxParam = pendingProductContext[player] and pendingProductContext[player][prod.Key] or nil
	if pendingProductContext[player] then
		pendingProductContext[player][prod.Key] = nil
	end

	local ok, granted = pcall(grantMonetizationProduct, player, prod.Key, ctxParam)
	if not ok then
		warn("[Monetization] ProcessReceipt: erreur grantMonetizationProduct pour " .. tostring(prod.Key) .. " : " .. tostring(granted))
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	if not granted then
		-- Filet de sécurité : si un reçu réel arrive sur un produit unique/déjà au max, créditer une compensation en Cristaux
		local compCrystals = math.max(20, (prod.PriceRobux or 50) * 2)
		d.PackCrystals = (d.PackCrystals or 0) + compCrystals
		sync(player)
		warn(string.format("[Monetization] ProcessReceipt: %s déjà max/acquis, compensation +%d 💎 appliquée.", tostring(prod.Key), compCrystals))
	end

	if purchaseId ~= "" then
		d.ProcessedReceipts[purchaseId] = true
	end
	local savedOk, saveErr = savePlayerData(player)
	if not savedOk and isDataStoreOperational then
		warn("[Monetization] ProcessReceipt: échec savePlayerData (" .. tostring(saveErr) .. "), rollback mémoire pour retry.")
		if purchaseId ~= "" then
			d.ProcessedReceipts[purchaseId] = nil
		end
		d.Inventory = invBackup
		d.EquippedUids = eqBackup
		d.OwnedPasses = passesBackup
		d.Credits = snapCredits
		d.PackCrystals = snapCrystals
		d.QuantumShards = snapShards
		d.AntimatterTokens = snapAntimatter
		d.StarterPackBought = snapStarter
		d.ForeverPackIndex = snapForever
		d.ExtraUnlockedBays = snapExtraBays
		sync(player)
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	return Enum.ProductPurchaseDecision.PurchaseGranted
end

MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, wasPurchased)
	if not wasPurchased then
		return
	end
	local prod = MonetizationConfig.GetProductById(passId)
	if prod and prod.Type == "GamePass" then
		if not MonetizationConfig.IsStudioSandbox() then
			local owns, isTrial, _ = queryGamePassOwnership(player, passId)
			if not owns or isTrial then
				warn(string.format("[Monetization] PromptGamePassPurchaseFinished: propriété non confirmée ou essai gratuit pour %s (passId=%s, owns=%s, isTrial=%s)", player.Name, tostring(passId), tostring(owns), tostring(isTrial)))
				return
			end
		end
		if SessionTrialPasses[player] then
			SessionTrialPasses[player][prod.Key] = nil
		end
		grantMonetizationProduct(player, prod.Key)
	end
end)

Players.PlayerAdded:Connect(onPlayerAdded)
Players.PlayerRemoving:Connect(onPlayerRemoving)

for _, p in Players:GetPlayers() do
	task.spawn(onPlayerAdded, p)
end

print(">>> [COSMIC SCRAPYARD ENGINE] BLACK HOLE RNG CORE ACTIVE (DATASTORE PERSISTENCE ON) <<<")


-- HANDLER RÉCLAMATION QUÊTE D'HISTOIRE (A.R.C.H.I.V.E.)
Remotes.Functions.ClaimStoryQuestRewardFunction.OnServerInvoke = function(player: Player)
	if not Security.IsSessionReady(player) or not Security.CheckRateLimit(player, "ClaimQuest", 8, 3) then
		return false, "Action trop rapide ou profil en chargement"
	end
	local d = PlayerDataStore[player]
	if not d then return false, "Profil introuvable" end

	local qId = d.StoryQuestId or 1
	local qDef = QuestsLoreConfig.GetStoryQuest(qId)
	if not qDef then
		return false, "Toutes les quêtes d'histoire sont terminées !"
	end

	evaluateRetroactiveStoryQuest(player, d, false)

	if (d.StoryQuestProgress or 0) < qDef.TargetCount then
		return false, string.format("Objectif non complété (%d/%d)", d.StoryQuestProgress or 0, qDef.TargetCount)
	end

	local _, cps = calculatePlayerTotalGPM(d)
	local cashReward = math.max(qDef.RewardMinCash, math.floor(cps * qDef.RewardCashSeconds * 1.35))
	d.Credits = (d.Credits or 0) + cashReward
	d.PackCrystals = (d.PackCrystals or 0) + 8
	d.BattlePassXP = (d.BattlePassXP or 0) + 60

	if qDef.RewardFeverPercent > 0 then
		d.FeverMeter = math.min(100, (d.FeverMeter or 0) + qDef.RewardFeverPercent)
	end
	if qDef.RewardQuantumShards > 0 then
		d.QuantumShards = (d.QuantumShards or 0) + qDef.RewardQuantumShards
	end
	if qDef.RewardAntimatterTokens and qDef.RewardAntimatterTokens > 0 then
		d.AntimatterTokens = (d.AntimatterTokens or 0) + qDef.RewardAntimatterTokens
	end
	if qDef.UnlocksLoreDimension then
		if not d.UnlockedLore then d.UnlockedLore = {} end
		d.UnlockedLore[tostring(qDef.UnlocksLoreDimension)] = true
	end

	if not d.CompletedStoryQuests then d.CompletedStoryQuests = {} end
	d.CompletedStoryQuests[tostring(qId)] = true

	d.StoryQuestId = qId + 1
	d.StoryQuestProgress = 0
	d.StoryQuestIntroSeen = true

	evaluateRetroactiveStoryQuest(player, d, false)

	sync(player)

	Remotes.Events.QuestCinematicEvent:FireClient(player, "QuestClaimed", {
		CompletedQuestId = qId,
		NextQuestId = d.StoryQuestId,
		Cash = cashReward,
		Fever = qDef.RewardFeverPercent,
		Shards = qDef.RewardQuantumShards,
	})

	activeQuestCinematicUntil[player] = nil
	task.delay(1.2, function()
		if player.Parent then
			local curD = PlayerDataStore[player]
			local nextQ = curD and QuestsLoreConfig.GetStoryQuest(curD.StoryQuestId)
			if nextQ then
				local nextText = (nextQ.CinematicScene and nextQ.CinematicScene[1] and nextQ.CinematicScene[1].Text) or nextQ.Dialogue
				sendRadioComm(
					player,
					"NextQuest_" .. tostring(nextQ.Id),
					nextQ.Speaker or "A.R.C.H.I.V.E.",
					"📜 " .. nextQ.Title,
					nextText,
					Color3.fromRGB(0, 230, 255),
					0
				)
			end
		end
	end)

	return true, string.format("🎉 Quête accomplie : %s ! (+$%s Cash)", qDef.Title, NumberFormatter.Format(cashReward))
end

-- HANDLER INTERACTION ROBOT / DIALOGUE CINÉMATIQUE
Remotes.Functions.RequestQuestDialogueFunction.OnServerInvoke = function(player: Player)
	if not ENABLE_QUESTS_SYSTEM then return false end
	if not Security.IsSessionReady(player) or not Security.CheckRateLimit(player, "QuestDialogue", 4, 1) then
		return false
	end
	local d = PlayerDataStore[player]
	if not d then return false end
	activeQuestCinematicUntil[player] = os.clock() + 25
	Remotes.Events.QuestCinematicEvent:FireClient(player, "PlayIntro", d.StoryQuestId or 1)
	return true
end

Remotes.Events.ClientReadyEvent.OnServerEvent:Connect(function(player: Player)
	if not Security.IsSessionReady(player) or not Security.CheckRateLimit(player, "ClientReady", 4, 2) then
		return
	end
	if playerIntroSent[player] or not ENABLE_QUESTS_SYSTEM then
		return
	end
	local d = PlayerDataStore[player]
	if not d then return end
	playerIntroSent[player] = true
	local isFirstBoot = ((not d.StoryQuestIntroSeen) or RunService:IsStudio())
		and ((d.StoryQuestId or 1) == 1)
		and ((d.Dimension or 1) == 1)
	activeQuestCinematicUntil[player] = nil
	d.StoryQuestIntroSeen = true
	Remotes.Events.QuestCinematicEvent:FireClient(player, "ColdBoot", {
		FirstBoot = isFirstBoot,
		Dimension = d.Dimension or 1,
		StoryQuestId = d.StoryQuestId or 1,
	})
end)

Remotes.Events.CinematicFinishedEvent.OnServerEvent:Connect(function(player: Player)
	if not Security.IsSessionReady(player) or not Security.CheckRateLimit(player, "CinematicFinished", 6, 2) then
		return
	end
	if not activeQuestCinematicUntil[player] and not Loyalty.PendingNotificationOptIn[player] then
		return
	end
	activeQuestCinematicUntil[player] = nil
	local d = PlayerDataStore[player]
	if d then
		evaluateRetroactiveStoryQuest(player, d, true)
		sync(player)
	end
	if Loyalty.PendingNotificationOptIn[player] and player.Parent then
		Loyalty.PendingNotificationOptIn[player] = nil
		task.delay(0.4, function()
			if player.Parent then
				Remotes.Events.QuestCinematicEvent:FireClient(player, "PromptNotificationOptIn", 3)
			end
		end)
	end
end)

Remotes.Events.CaseOpeningFinishedEvent.OnServerEvent:Connect(function(player: Player)
	if not Security.IsSessionReady(player) or not Security.CheckRateLimit(player, "CaseOpeningFinished", 10, 4) then
		return
	end
	flushPendingCaseQuest(player)
	flushPendingRareBroadcast(player)
end)

-- HANDLER RÉCLAMATION CONTRAT DYNAMIQUE
Remotes.Functions.ClaimContractRewardFunction.OnServerInvoke = function(player: Player, contractSlotIdx: unknown)
	if not Security.IsSessionReady(player) or not Security.CheckRateLimit(player, "ClaimQuest", 8, 3) then
		return false, "Action trop rapide ou profil en chargement"
	end
	local d = PlayerDataStore[player]
	if not d or not isFiniteNumber(contractSlotIdx) then return false, "Requête invalide" end
	if not d.ActiveContracts or not d.ActiveContracts[contractSlotIdx] then
		return false, "Contrat introuvable"
	end

	local c = d.ActiveContracts[contractSlotIdx]
	if (c.Progress or 0) < c.Target then
		return false, string.format("Contrat non terminé (%d/%d)", c.Progress or 0, c.Target)
	end

	local pool = QuestsLoreConfig.GetContractsPool()
	local cDef = nil
	for _, def in ipairs(pool) do
		if def.Id == c.Id then cDef = def; break end
	end
	local minCash = cDef and cDef.RewardMinCash or 40
	local cashSec = cDef and cDef.RewardCashSeconds or 15
	local feverPct = cDef and cDef.RewardFeverPercent or 15
	local shards = cDef and cDef.RewardQuantumShards or 1

	local activeBays = math.max(1, getMaxEquippedSlots(d))
	local _, cps = calculatePlayerTotalGPM(d)
	local cashReward = math.max(minCash, math.floor(cps * cashSec * (1 + (activeBays - 1) * 0.15)))
	d.Credits = (d.Credits or 0) + cashReward
	d.PackCrystals = (d.PackCrystals or 0) + 3
	if feverPct > 0 then
		d.FeverMeter = math.min(100, (d.FeverMeter or 0) + feverPct)
	end
	if shards > 0 then
		d.QuantumShards = (d.QuantumShards or 0) + shards
	end

	local excludeIds = {}
	for _, existing in ipairs(d.ActiveContracts) do
		table.insert(excludeIds, existing.Id)
	end
	local newContractDef = QuestsLoreConfig.GetRandomContract(excludeIds)
	local scaledTarget = newContractDef.BaseTarget
	if newContractDef.ActionType == "CrushDebris" then
		scaledTarget = newContractDef.BaseTarget * activeBays
	elseif newContractDef.ActionType == "OpenBox" then
		scaledTarget = newContractDef.BaseTarget + math.floor((activeBays - 1) / 2)
	end
	d.ActiveContracts[contractSlotIdx] = {
		Id = newContractDef.Id,
		Progress = 0,
		Target = scaledTarget,
		ActionType = newContractDef.ActionType,
		Claimed = false,
	}

	sync(player)
	return true, string.format("Contrat validé ! (+$%s Cash)", NumberFormatter.Format(cashReward))
end

--------------------------------------------------------------------------------
-- PILLAR 4 : GRAVITY CONTAINMENT RESOLUTION & 50/50 OVERLOAD GAMBLE
--------------------------------------------------------------------------------
local function computeRankFromPurity(purity: number): (string, boolean)
	if purity >= 115.0 then
		return "Z", true
	elseif purity >= 105.0 then
		return "S", false
	elseif purity >= 95.0 then
		return "A", false
	elseif purity >= 85.0 then
		return "B", false
	else
		return "C", false
	end
end

Remotes.Functions.ResolveContainmentFunction.OnServerInvoke = function(player: Player, uid: unknown, won: unknown)
	if not Security.IsSessionReady(player) or not Security.CheckRateLimit(player, "Containment", 6, 2) then
		return { Success = false, Error = "Action trop rapide ou profil en chargement" }
	end
	local d = PlayerDataStore[player]
	if not d or typeof(uid) ~= "string" or typeof(won) ~= "boolean" then
		return { Success = false, Error = "Requête invalide" }
	end

	local pending = pendingContainment[player]
	local pendingUids = pending and pending.Uids or {}
	local uidMatched = false
	for _, pUid in ipairs(pendingUids) do
		if pUid == uid then
			uidMatched = true
			break
		end
	end
	if not pending or not uidMatched then
		return { Success = false, Error = "Confinement expiré ou invalide" }
	end

	local elapsed = os.clock() - (pending.CreatedAt or 0)
	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	local validArenaPos = hrp ~= nil and hrp.Position.Magnitude <= 260
	if os.clock() > pending.ExpiresAt or not won or (won and (elapsed < (pending.MinWinDuration or 1.15) or not validArenaPos)) then
		local lossRes = resolvePendingContainmentAsLoss(player, true, pending)
		if lossRes then
			return lossRes
		end
		return { Success = false, Error = "Confinement expiré ou invalide" }
	end
	pendingContainment[player] = nil

	local pendingSet: { [string]: boolean } = {}
	for _, pUid in ipairs(pendingUids) do
		pendingSet[pUid] = true
	end

	if won then
		local updatedItems: { [string]: any } = {}
		local primaryRes: any = nil
		local stabilizedCount = 0

		for _, it in ipairs(d.Inventory or {}) do
			if pendingSet[it.Uid] then
				stabilizedCount += 1
				it.Unstabilized = nil
				d.DiscoveredBlackHoles = d.DiscoveredBlackHoles or {}
				d.DiscoveredBlackHoles[it.Id] = true
				local bhDefStab = BlackHolesConfig.GetBlackHoleById(it.Id)
				if bhDefStab and bhDefStab.Tier and bhDefStab.Tier > (d.BestRollTier or 1) then
					d.BestRollTier = bhDefStab.Tier
				end
				local baseCodexKey = it.Id .. ":" .. (it.Mutation or "Normal")
				d.Codex = d.Codex or {}
				if not d.Codex[baseCodexKey] then
					d.Codex[baseCodexKey] = true
					local boxDim = tonumber(string.match(tostring(it.RolledBoxId or ""), "%d+")) or (d.Dimension or 1)
					progressQuests(player, "DiscoverDimensionTiers", 1, tostring(boxDim))
				end
				local newPurity = math.clamp(math.round((math.max(102.0, (it.Purity or 100.0) + 12.0)) * 10) / 10, 102.0, 125.0)
				local newRank, halo = computeRankFromPurity(newPurity)
				it.Purity = newPurity
				it.AnomalyRank = newRank
				it.HaloDore = halo

				if (it.Mutation or "Normal") == "Normal" and math.random() < 0.20 then
					local bonusMuts = { "Ionized", "ComicFoil", "Glitch", "Inked" }
					local upgradeMut = bonusMuts[math.random(1, #bonusMuts)]
					it.Mutation = upgradeMut
					d.Codex = d.Codex or {}
					d.Codex[it.Id .. ":" .. upgradeMut] = true
				end

				local mutDef = Mutations.GetMutationById(it.Mutation) or Mutations.GetMutationById("Normal")
				local solarMass, sizePrefix, quirkLabel = BlackHolesConfig.GetSolarMassAndPrefix(it.Id, newPurity, newRank)
				local exactOddsNum, exactOddsStr = BlackHolesConfig.GetExactDropOdds(it.Id, it.Mutation, it.RolledBoxId)
				local info = {
					Purity = newPurity,
					AnomalyRank = newRank,
					HaloDore = halo,
					Mutation = it.Mutation,
					MutationId = it.Mutation,
					MutationName = mutDef and mutDef.Name or "Normal",
					MutationBadge = mutDef and mutDef.Badge or "",
					MutationMultiplier = mutDef and mutDef.ValueMultiplier or 1.0,
					SolarMass = solarMass,
					SizePrefix = sizePrefix,
					QuirkLabel = quirkLabel,
					Chance = exactOddsStr,
					ChanceNum = exactOddsNum,
					ExactOddsStr = exactOddsStr,
					ExactOddsNum = exactOddsNum,
				}
				updatedItems[it.Uid] = info
				if it.Uid == uid or not primaryRes then
					primaryRes = info
				end
			end
		end

		if stabilizedCount == 0 then
			return { Success = false, Error = "Objet introuvable" }
		end

		local bonusCrystals = 2 * stabilizedCount
		d.PackCrystals = (d.PackCrystals or 0) + bonusCrystals

		updateFlexPedestals(player)
		updateSingularityVisual(player)
		updatePlayerSignatureAura(player)
		sync(player)

		return {
			Success = true,
			Stabilized = true,
			UpdatedItems = updatedItems,
			Purity = primaryRes and primaryRes.Purity or 105.0,
			AnomalyRank = primaryRes and primaryRes.AnomalyRank or "S",
			HaloDore = primaryRes and primaryRes.HaloDore or false,
			SolarMass = primaryRes and primaryRes.SolarMass,
			SizePrefix = primaryRes and primaryRes.SizePrefix,
			QuirkLabel = primaryRes and primaryRes.QuirkLabel,
			BonusCrystals = bonusCrystals,
		}
	else
		local lostUids: { string } = {}
		for i = #(d.Inventory or {}), 1, -1 do
			local it = d.Inventory[i]
			if pendingSet[it.Uid] then
				table.insert(lostUids, it.Uid)
				table.remove(d.Inventory, i)
			end
		end

		if d.EquippedUids then
			for s = #d.EquippedUids, 1, -1 do
				if pendingSet[d.EquippedUids[s]] then
					table.remove(d.EquippedUids, s)
				end
			end
		end
		if d.EquippedUid and pendingSet[d.EquippedUid] then
			d.EquippedUid = (d.EquippedUids and d.EquippedUids[1]) or ""
		end

		local lostCount = math.max(1, #lostUids)
		local consolationShards = 3 * lostCount
		local consolationCrystals = 2 * lostCount
		d.QuantumShards = (d.QuantumShards or 0) + consolationShards
		d.PackCrystals = (d.PackCrystals or 0) + consolationCrystals

		updateFlexPedestals(player)
		updateSingularityVisual(player)
		updatePlayerSignatureAura(player)
		sync(player)

		return {
			Success = true,
			Stabilized = false,
			Lost = true,
			LostUids = lostUids,
			ConsolationShards = consolationShards,
			ConsolationCrystals = consolationCrystals,
			BonusCrystals = consolationCrystals,
		}
	end
end

Remotes.Functions.OverloadBlackHoleFunction.OnServerInvoke = function(player: Player, targetUid: unknown)
	if not Security.IsSessionReady(player) or not Security.CheckRateLimit(player, "Overload", 6, 2) then
		return { Success = false, Error = "Action trop rapide ou profil en chargement" }
	end
	local d = PlayerDataStore[player]
	if not d or typeof(targetUid) ~= "string" then
		return { Success = false, Error = "Requête invalide" }
	end

	local expLocked = getExpeditionLockedSet(d)
	if expLocked[targetUid] then
		return { Success = false, Error = "Singularité verrouillée en expédition !" }
	end

	local targetIdx: number? = nil
	local targetItem: any = nil
	for i, it in ipairs(d.Inventory or {}) do
		if it.Uid == targetUid then
			targetIdx = i
			targetItem = it
			break
		end
	end
	if not targetItem or not targetIdx then
		return { Success = false, Error = "Singularité introuvable" }
	end
	if targetItem.Unstabilized == true then
		return { Success = false, Error = "Impossible de surcharger un trou noir non stabilisé !" }
	end
	if targetItem.Overloaded == true then
		return { Success = false, Error = "Déjà surchargée !" }
	end

	local won = math.random() < 0.5
	if won then
		targetItem.Overloaded = true
		local newPurity = math.min(125.0, math.round(((targetItem.Purity or 100.0) + 20.0) * 10) / 10)
		local newRank, halo = computeRankFromPurity(newPurity)
		targetItem.Purity = newPurity
		targetItem.AnomalyRank = newRank
		targetItem.HaloDore = halo

		if (targetItem.Mutation or "Normal") == "Normal" then
			local upgradeMut = if math.random() < 0.5 then "Ionized" else "ComicFoil"
			targetItem.Mutation = upgradeMut
			d.Codex = d.Codex or {}
			d.Codex[targetItem.Id .. ":" .. upgradeMut] = true
		end

		local mutDef = Mutations.GetMutationById(targetItem.Mutation) or Mutations.GetMutationById("Normal")
		local solarMass, sizePrefix, quirkLabel = BlackHolesConfig.GetSolarMassAndPrefix(targetItem.Id, newPurity, newRank)
		local exactOddsNum, exactOddsStr = BlackHolesConfig.GetExactDropOdds(targetItem.Id, targetItem.Mutation, targetItem.RolledBoxId)

		updateFlexPedestals(player)
		updateSingularityVisual(player)
		updatePlayerSignatureAura(player)
		sync(player)

		return {
			Success = true,
			Won = true,
			Uid = targetItem.Uid,
			Purity = newPurity,
			AnomalyRank = newRank,
			HaloDore = halo,
			Mutation = targetItem.Mutation,
			MutationId = targetItem.Mutation,
			MutationName = mutDef and mutDef.Name or "Normal",
			MutationBadge = mutDef and mutDef.Badge or "",
			SolarMass = solarMass,
			SizePrefix = sizePrefix,
			QuirkLabel = quirkLabel,
			Chance = exactOddsStr,
			ChanceNum = exactOddsNum,
			Message = "⚡ SURCHARGE 50/50 RÉUSSIE ! Puissance & Pureté survoltées !",
		}
	else
		local scrapVal = BlackHolesConfig.GetScrapValue(targetItem.Id, targetItem.Mutation) * 2
		table.remove(d.Inventory, targetIdx)
		if d.EquippedUids then
			for s = #d.EquippedUids, 1, -1 do
				if d.EquippedUids[s] == targetUid then
					table.remove(d.EquippedUids, s)
				end
			end
		end
		if d.EquippedUid == targetUid then
			d.EquippedUid = (d.EquippedUids and d.EquippedUids[1]) or ""
		end

		d.Credits = (d.Credits or 0) + scrapVal
		d.PackCrystals = (d.PackCrystals or 0) + 1

		updateFlexPedestals(player)
		updateSingularityVisual(player)
		updatePlayerSignatureAura(player)
		sync(player)

		return {
			Success = true,
			Won = false,
			Uid = targetUid,
			ConsolationCash = scrapVal,
			ConsolationCrystals = 1,
			Message = string.format("💥 EFFONDREMENT ! Vaporisée en +$%s & +1 💎 !", NumberFormatter.Format(scrapVal)),
		}
	end
end

--------------------------------------------------------------------------------
-- PILLAR 5 : WILD ROGUE SINGULARITIES (FAILLES SAUVAGES) -> MODULE DÉDIÉ
--------------------------------------------------------------------------------
WildRiftsServer.Init({
	PlayerDataStore = PlayerDataStore,
	Security = Security,
	Remotes = Remotes,
	BlackHolesConfig = BlackHolesConfig,
	WildRiftConfig = WildRiftConfig,
	ComputeRankFromPurity = computeRankFromPurity,
	OnItemCaptured = function(player: Player, d: PlayerData)
		updateFlexPedestals(player)
		updatePlayerSignatureAura(player)
		evaluateRetroactiveStoryQuest(player, d, true)
		sync(player)
	end,
	SyncPlayer = sync,
})
