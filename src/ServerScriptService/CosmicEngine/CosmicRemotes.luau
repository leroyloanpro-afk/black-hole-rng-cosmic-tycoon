--!strict
-- CosmicRemotes.luau : Création centralisée des RemoteEvents / RemoteFunctions et purge des remotes obsolètes
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CosmicNetwork = ReplicatedStorage:FindFirstChild("CosmicNetwork")
if not CosmicNetwork then
	CosmicNetwork = Instance.new("Folder")
	CosmicNetwork.Name = "CosmicNetwork"
	CosmicNetwork.Parent = ReplicatedStorage
end

-- Purge explicite des remotes supprimés ou privés
for _, deprecatedName in ipairs({ "BroadcastRareDropFunction", "RebirthFunction", "AdminActionFunction" }) do
	local oldInst = CosmicNetwork:FindFirstChild(deprecatedName)
	if oldInst then
		oldInst:Destroy()
	end
end

local function getOrCreateRemoteEvent(name: string): RemoteEvent
	local ev = CosmicNetwork:FindFirstChild(name) :: RemoteEvent?
	if not ev then
		ev = Instance.new("RemoteEvent")
		ev.Name = name
		ev.Parent = CosmicNetwork
	end
	return ev
end

local function getOrCreateRemoteFunction(name: string): RemoteFunction
	local rf = CosmicNetwork:FindFirstChild(name) :: RemoteFunction?
	if not rf then
		rf = Instance.new("RemoteFunction")
		rf.Name = name
		rf.Parent = CosmicNetwork
	end
	return rf
end

local eventNames = {
	"ItemDroppedEvent",
	"FeverStateChangedEvent",
	"DataSyncEvent",
	"GlobalAnnounceEvent",
	"WildRiftSpawnedEvent",
	"VisitShopEvent",
	"QuestCinematicEvent",
	"CinematicFinishedEvent",
	"CaseOpeningFinishedEvent",
	"FieldPickupCollectedEvent",
	"CosmicEventChangedEvent",
	"MeteorStrikeEvent",
	"BreakableHitEvent",
	"BreakableDestroyedEvent",
	"UnstableCoreStateEvent",
	"UnstableCoreVfxEvent",
	"ClientReadyEvent",
}

local functionNames = {
	"ResolveContainmentFunction",
	"OverloadBlackHoleFunction",
	"StartWildCaptureFunction",
	"FinishWildCaptureFunction",
	"BuyUpgradeFunction",
	"GetPlayerDataFunction",
	"BuyDimensionFunction",
	"RollBlackHoleFunction",
	"EquipBlackHoleFunction",
	"UnequipBlackHoleFunction",
	"EquipBestBlackHolesFunction",
	"DeleteBlackHoleFunction",
	"ScrapBlackHoleFunction",
	"ScrapBatchFunction",
	"ScrapDuplicatesFunction",
	"AscendFunction",
	"ClaimCodexRewardFunction",
	"ClaimAllCodexRewardsFunction",
	"ClaimCodexMilestoneFunction",
	"ClaimPlaytimeRewardFunction",
	"BuyQuantumBoostFunction",
	"ForgeMutationFunction",
	"ClaimStoryQuestRewardFunction",
	"ClaimContractRewardFunction",
	"RequestQuestDialogueFunction",
	"ActivateOverclockFunction",
	"RerollBlackHoleStatsFunction",
	"PromptMonetizationFunction",
	"StartInGameTrialFunction",
	"ToggleAutoCollectorFunction",
	"ClaimBattlePassRewardFunction",
	"ClaimForeverPackFunction",
	"GiftPassToPlayerFunction",
	"TeleportZoneFunction",
	"BuyOrEquipDroneFunction",
	"UpgradeDronesFunction",
	"StartExpeditionFunction",
	"ClaimExpeditionFunction",
	"CancelExpeditionFunction",
	"ClaimDailyStreakFunction",
	"ClaimWeeklyLoyaltyFunction",
	"ToggleLoyaltyCosmeticFunction",
	"ClaimOfflineCondenserFunction",
}

local Events: { [string]: RemoteEvent } = {}
for _, name in ipairs(eventNames) do
	Events[name] = getOrCreateRemoteEvent(name)
end

local Functions: { [string]: RemoteFunction } = {}
for _, name in ipairs(functionNames) do
	Functions[name] = getOrCreateRemoteFunction(name)
end

local CosmicRemotes = {
	Folder = CosmicNetwork,
	Events = Events,
	Functions = Functions,
}

function CosmicRemotes.GetEvent(name: string): RemoteEvent
	return Events[name] or getOrCreateRemoteEvent(name)
end

function CosmicRemotes.GetFunction(name: string): RemoteFunction
	return Functions[name] or getOrCreateRemoteFunction(name)
end

return CosmicRemotes
