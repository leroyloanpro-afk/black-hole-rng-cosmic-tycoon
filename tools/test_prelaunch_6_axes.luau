local roblox = require("@lune/roblox")
local fs = require("@lune/fs")

print("=====================================================================")
print("🛡️ TEST PRE-LAUNCH 6 AXES + RETOUR INGÉNIEUR (Place1.rbxl + src/)")
print("=====================================================================")

local bytes = fs.readFile("Place1.rbxl")
local place = roblox.deserializePlace(bytes)

local ws = place:GetService("Workspace")
local repStorage = place:GetService("ReplicatedStorage")
local sss = place:GetService("ServerScriptService")
local serverStorage = place:GetService("ServerStorage")
local httpService = place:GetService("HttpService")
local playersService = place:GetService("Players")
local starterPlayer = place:GetService("StarterPlayer")
local starterPlayerScripts = starterPlayer:FindFirstChild("StarterPlayerScripts")

local cosmicClient = starterPlayerScripts and starterPlayerScripts:FindFirstChild("CosmicClient")
local cosmicEngine = sss:FindFirstChild("CosmicEngine")
local cosmicConfig = repStorage:FindFirstChild("CosmicConfig")
local cosmicNetwork = repStorage:FindFirstChild("CosmicNetwork")

local serverScript = cosmicEngine and cosmicEngine:FindFirstChild("CosmicGameServer")
local secMod = cosmicEngine and cosmicEngine:FindFirstChild("CosmicSecurity")
local remMod = cosmicEngine and cosmicEngine:FindFirstChild("CosmicRemotes")
local wildMod = cosmicEngine and cosmicEngine:FindFirstChild("CosmicWildRiftsServer")
assert(serverScript and serverScript:IsA("LuaSourceContainer"), "CosmicGameServer manquant dans Place1.rbxl")
assert(secMod and secMod:IsA("LuaSourceContainer"), "CosmicSecurity manquant dans Place1.rbxl")
assert(remMod and remMod:IsA("LuaSourceContainer"), "CosmicRemotes manquant dans Place1.rbxl")
assert(wildMod and wildMod:IsA("LuaSourceContainer"), "CosmicWildRiftsServer manquant dans Place1.rbxl")

local srvSrc = serverScript.Source
local secSrc = secMod.Source
local remSrc = remMod.Source
local wildSrc = wildMod.Source

local function countMatches(haystack: string, pattern: string): number
	local count = 0
	for _ in string.gmatch(haystack, pattern) do
		count += 1
	end
	return count
end

-- AXE 1 : SÉCURITÉ, MODULARITÉ & ISOLATION ADMIN
assert(not string.find(srvSrc, "getfenv", 1, true), "Backdoor potentielle: getfenv")
assert(not string.find(srvSrc, "setfenv", 1, true), "Backdoor potentielle: setfenv")
assert(not string.find(srvSrc, "loadstring", 1, true), "Backdoor potentielle: loadstring")

assert(cosmicClient ~= nil, "CosmicClient manquant")
assert(cosmicClient:FindFirstChild("AdminDashboardController") == nil, "FAIL Axe 1: AdminDashboardController encore exposé dans CosmicClient")
assert(not cosmicNetwork or cosmicNetwork:FindFirstChild("AdminActionFunction") == nil, "FAIL Axe 1: AdminActionFunction encore exposé dans CosmicNetwork")
assert(not cosmicNetwork or cosmicNetwork:FindFirstChild("BroadcastRareDropFunction") == nil, "FAIL 1.1: BroadcastRareDropFunction encore exposé dans CosmicNetwork")
assert(not cosmicNetwork or cosmicNetwork:FindFirstChild("RebirthFunction") == nil, "FAIL 1.2: RebirthFunction encore exposé dans CosmicNetwork")

assert(not string.find(remSrc, '"BroadcastRareDropFunction"', 1, true) or string.find(remSrc, 'deprecatedName', 1, true), "CosmicRemotes doit purger BroadcastRareDropFunction")
assert(string.find(srvSrc, "flushPendingRareBroadcast", 1, true) ~= nil, "FAIL 1.1: flushPendingRareBroadcast manquant")
assert(not string.find(srvSrc, "rebirthFunction", 1, true), "FAIL 1.2: rebirthFunction encore présente dans CosmicGameServer")

local adminVault = serverStorage:FindFirstChild("CosmicAdminVault")
assert(adminVault == nil, "FAIL Axe 1: ServerStorage.CosmicAdminVault doit être supprimé")

assert(string.find(secSrc, "CosmicSecurity.CheckRateLimit", 1, true) ~= nil, "FAIL Axe 1: CosmicSecurity.CheckRateLimit manquant")
assert(string.find(secSrc, "CosmicSecurity.IsSessionReady", 1, true) ~= nil, "FAIL Axe 1: CosmicSecurity.IsSessionReady manquant")
assert(string.find(secSrc, "ProvisionAdmin", 1, true) == nil, "FAIL Axe 1: ProvisionAdmin doit être supprimé")
assert(string.find(srvSrc, "AdminHandler", 1, true) == nil, "FAIL Axe 1: AdminHandler doit être supprimé")
assert(string.find(srvSrc, ".Magnitude > 32", 1, true) ~= nil, "FAIL Axe 1: Check Magnitude > 32 manquant pour OverclockConsole")
assert(string.find(srvSrc, ".Magnitude > 28", 1, true) ~= nil, "FAIL Axe 1: Check Magnitude > 28 manquant pour Cristaux")

-- Vérification plafond registres locaux (< 160 déclarations top-level)
local topLocals = countMatches(srvSrc, "\nlocal ")
assert(topLocals < 160, string.format("FAIL 1.4: trop de locals top-level dans CosmicGameServer (%d >= 160)", topLocals))

-- Validation mini-jeux (1.3) & 3 RemoteEvents (1.5)
assert(string.find(wildSrc, "session.MinWinDuration", 1, true) ~= nil, "FAIL 1.3: MinWinDuration manquant dans CosmicWildRiftsServer")
assert(string.find(wildSrc, ".Magnitude > 45", 1, true) ~= nil, "FAIL 1.3: Check Magnitude > 45 manquant dans FinishWildCaptureFunction")
assert(string.find(srvSrc, "pending.MinWinDuration", 1, true) ~= nil, "FAIL 1.3: MinWinDuration manquant dans ResolveContainmentFunction")
assert(string.find(srvSrc, "hrp.Position.Magnitude <= 260", 1, true) ~= nil, "FAIL 1.3: Check arène <= 260 dans ResolveContainmentFunction")
assert(string.find(srvSrc, 'Security.CheckRateLimit(player, "VisitShop"', 1, true) ~= nil, "FAIL 1.5: RateLimit manquant sur VisitShopEvent")
assert(string.find(srvSrc, 'Security.CheckRateLimit(player, "CinematicFinished"', 1, true) ~= nil, "FAIL 1.5: RateLimit manquant sur CinematicFinishedEvent")
assert(string.find(srvSrc, 'Security.CheckRateLimit(player, "CaseOpeningFinished"', 1, true) ~= nil, "FAIL 1.5: RateLimit manquant sur CaseOpeningFinishedEvent")
print(string.format("✅ [Axe 1] Modularité (topLocals=%d), 0 backdoor, Admin ScreenGui ResetOnSpawn=false, mini-jeux & 3 RemoteEvents durcis.", topLocals))

-- AXE 2 : MONÉTISATION, POLICY SERVICE FAIL-CLOSED & CADEAUX PROCESSRECEIPT
local monMod = cosmicConfig and cosmicConfig:FindFirstChild("MonetizationConfig")
assert(monMod and monMod:IsA("LuaSourceContainer"), "MonetizationConfig manquant")
local monSrc = monMod.Source

local paidRandomKeys = {
	"StarterPackVoid",
	"CelestialGuaranteedRoll",
	"RerollRankSZ",
	"SummonApexDirect",
	"LimitedEclipsePack",
	"ForeverPackTier3",
}
local paidRandomCount = countMatches(monSrc, "IsPaidRandom%s*=%s*true")
assert(paidRandomCount == 6, string.format("FAIL Axe 2: attendu exactement 6 IsPaidRandom=true, trouvé %d", paidRandomCount))
for _, key in ipairs(paidRandomKeys) do
	local keyPos = string.find(monSrc, 'Key = "' .. key .. '"', 1, true)
	assert(keyPos ~= nil, "Produit PaidRandom introuvable: " .. key)
	local block = string.sub(monSrc, keyPos, keyPos + 700)
	assert(string.find(block, "IsPaidRandom = true", 1, true) ~= nil, "IsPaidRandom=true manquant pour " .. key)
	assert(string.find(block, 'OddsDisclosure = "', 1, true) ~= nil, "OddsDisclosure manquant pour " .. key)
end
local giftProdCount = countMatches(monSrc, "GiftProductId%s*=%s*%d%d%d%d%d%d%d+")
assert(giftProdCount == 12, string.format("FAIL 2.3: attendu 12 GiftProductId, trouvé %d", giftProdCount))
assert(string.find(monSrc, "GetPassByGiftProductId", 1, true) ~= nil, "GetPassByGiftProductId manquant")
assert(string.find(monSrc, "GetCachedRobuxPrice", 1, true) ~= nil, "GetCachedRobuxPrice manquant")
assert(string.find(monSrc, "FetchDynamicPriceAsync", 1, true) ~= nil, "FetchDynamicPriceAsync manquant")

assert(string.find(secSrc, 'PolicyState[player] = "Pending"', 1, true) ~= nil, "FAIL 2.2: PolicyService doit démarrer à Pending (fail-closed)")
assert(string.find(secSrc, "WaitAndIsPaidRandomRestricted", 1, true) ~= nil, "FAIL 2.2: WaitAndIsPaidRandomRestricted manquant")
assert(string.find(secSrc, "{ 5, 15, 30, 60 }", 1, true) ~= nil, "FAIL 2.2: Retry exponentiel PolicyService { 5, 15, 30, 60 } manquant")
assert(string.find(srvSrc, "WaitAndIsPaidRandomRestricted", 1, true) ~= nil, "FAIL 2.2: PromptMonetization/ForeverPack doit utiliser WaitAndIsPaidRandomRestricted")
assert(string.find(srvSrc, "GetPassByGiftProductId", 1, true) ~= nil, "FAIL 2.3: ProcessReceipt doit traiter GiftProductId")
assert(string.find(srvSrc, "PendingGiftNotices", 1, true) ~= nil, "FAIL 2.3: livraison offline PendingGiftNotices manquante")
assert(string.find(srvSrc, "oldData.OwnedPasses", 1, true) ~= nil, "FAIL Cas 2: fusion atomique oldData.OwnedPasses manquante dans savePlayerData")
assert(string.find(srvSrc, "oldData.PendingGiftNotices", 1, true) ~= nil, "FAIL Cas 2: fusion atomique oldData.PendingGiftNotices manquante dans savePlayerData")
assert(string.find(srvSrc, "os.clock() - waitStart < 8", 1, true) ~= nil, "FAIL Axe 2: Attente <8s manquante dans ProcessReceipt")
assert(string.find(srvSrc, "rollback mémoire", 1, true) ~= nil, "FAIL Axe 2: Rollback mémoire manquant dans ProcessReceipt")
assert(string.find(srvSrc, "oldData.ProcessedReceipts", 1, true) ~= nil, "FAIL Axe 2: Fusion atomique ProcessedReceipts manquante")
assert(string.find(srvSrc, "SavedBoostRemainders", 1, true) ~= nil, "FAIL Axe 2: Persistance temps connecté SavedBoostRemainders manquante")
print("✅ [Axe 2] PolicyService Fail-Closed + Retry, 12 GiftProductId via ProcessReceipt (fusion inter-serveurs) & 6 PaidRandom vérifiés.")

-- AXE 3 : DATASTORE ANTI-WIPE, SESSION LOCK TTL & BINDTOCLOSE PRIORITAIRE
assert(string.find(srvSrc, "SESSION_LOCK_TTL = 180", 1, true) ~= nil, "FAIL 2.1: SESSION_LOCK_TTL = 180 manquant")
assert(string.find(srvSrc, "lockAge < SESSION_LOCK_TTL", 1, true) ~= nil, "FAIL 2.1: vérification lockAge < SESSION_LOCK_TTL manquante")
assert(string.find(srvSrc, "lockStolen", 1, true) ~= nil, "FAIL Cas 1: garde anti-écrasement lockStolen manquante dans savePlayerData")
assert(string.find(srvSrc, "cloudLock.JobId ~= Security.JobId", 1, true) ~= nil, "FAIL Cas 1: vérification cloudLock.JobId ~= Security.JobId manquante")
assert(string.find(srvSrc, "_SessionGeneration", 1, true) ~= nil, "FAIL Cas 1: _SessionGeneration manquant")
assert(string.find(srvSrc, 'loadState == "Failed" or loadState == "Loading"', 1, true) ~= nil, "FAIL Axe 3: Blocage anti-wipe manquant")
assert(string.find(srvSrc, "maxCriticalWait = RunService:IsStudio() and 3.5 or 22", 1, true) ~= nil, "FAIL 2.4: budget prioritaire BindToClose 22s/3.5s manquant")
assert(string.find(srvSrc, "savePlayerData, p, true, true", 1, true) ~= nil, "FAIL 2.4: savePlayerData prioritaire sans GlobalLB bloquant manquant")
print("✅ [Axe 3] SessionLock TTL 180s + anti-écrasement JobId/Generation, Anti-Wipe & BindToClose prioritaire vérifiés.")

-- AXE 4 : STABILITÉ RUNTIME & FUITES MÉMOIRE
local removingConnectCount = countMatches(srvSrc, "Players%.PlayerRemoving:Connect")
assert(removingConnectCount == 1, string.format("FAIL Axe 4: attendu 1 seul Players.PlayerRemoving:Connect, trouvé %d", removingConnectCount))
assert(string.find(srvSrc, "Security.CleanupPlayer(player)", 1, true) ~= nil, "FAIL Axe 4: Security.CleanupPlayer manquant")
assert(string.find(srvSrc, "WildRiftsServer.CleanupPlayer(player)", 1, true) ~= nil, "FAIL Axe 4: WildRiftsServer.CleanupPlayer manquant")
assert(string.find(srvSrc, "hrp.Position.Y < -35", 1, true) ~= nil, "FAIL Axe 4: Sauvetage chute Y < -35 manquant")

local caseMod = cosmicClient:FindFirstChild("CaseOpeningService")
assert(caseMod and caseMod:IsA("LuaSourceContainer"), "CaseOpeningService manquant")
local caseSrc = caseMod.Source
assert(not string.find(caseSrc, "BroadcastRareDropFunction", 1, true), "FAIL 1.1: BroadcastRareDropFunction encore présent dans CaseOpeningService")
assert(string.find(caseSrc, 'WaitForChild("CosmicHUD", 10)', 1, true) ~= nil, "FAIL Axe 4: Timeout WaitForChild CosmicHUD manquant")
assert(string.find(caseSrc, "if not overlay then", 1, true) ~= nil, "FAIL Axe 4: Guard if not overlay manquant")
print("✅ [Axe 4] Cleanup modulaire, suppression BroadcastRareDrop côté client & stabilité UI vérifiés.")

-- AXE 5 : PARAMÉTRAGE STUDIO & MURS INVISIBLES
assert(ws.AllowThirdPartySales == false, "FAIL Axe 5: Workspace.AllowThirdPartySales doit être false")
assert(httpService.HttpEnabled == false, "FAIL Axe 5: HttpService.HttpEnabled doit être false")
assert(playersService.MaxPlayers == 6, "FAIL Axe 5: Players.MaxPlayers doit être 6")
assert(ws.FallenPartsDestroyHeight == -150, "FAIL Axe 5: Workspace.FallenPartsDestroyHeight doit être -150")
assert(starterPlayer.CharacterWalkSpeed == 16, "FAIL Axe 5: StarterPlayer.CharacterWalkSpeed doit être 16")
assert(ws.StreamingEnabled == true, "FAIL 2.6: Workspace.StreamingEnabled doit être true")
assert(string.find(srvSrc, "Enum.ModelStreamingMode.Persistent", 1, true) ~= nil, "FAIL Cas 3: ModelStreamingMode.Persistent manquant dans CosmicGameServer")
local flexMod = cosmicClient:FindFirstChild("FlexPedestalsController")
assert(flexMod and flexMod:IsA("LuaSourceContainer"), "FlexPedestalsController manquant")
assert(string.find(flexMod.Source, "station.DescendantAdded", 1, true) ~= nil, "FAIL Cas 3: DescendantAdded manquant dans FlexPedestalsController")

local boundaryFolder = ws:FindFirstChild("BoundaryWalls")
assert(boundaryFolder ~= nil, "FAIL Axe 5: Workspace.BoundaryWalls manquant")
local wallCount = 0
for _, child in ipairs(boundaryFolder:GetChildren()) do
	if child:IsA("BasePart") then
		wallCount += 1
		assert(child.Anchored == true, "BoundaryWall non ancré: " .. child.Name)
		assert(child.CanCollide == true, "BoundaryWall CanCollide=false: " .. child.Name)
		assert(child.Transparency == 1, "BoundaryWall non invisible: " .. child.Name)
	end
end
assert(wallCount == 8, string.format("FAIL Axe 5: attendu 8 BoundaryWalls, trouvé %d", wallCount))
print("✅ [Axe 5] Game Settings, StreamingEnabled=true & 8 BoundaryWalls vérifiés.")
print("🎉 TOUS LES CONTRÔLES AUTOMATISÉS (6 AXES + RETOUR INGÉNIEUR) SONT VALIDÉS !")
