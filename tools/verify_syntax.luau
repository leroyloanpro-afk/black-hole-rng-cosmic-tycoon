local fs = require("@lune/fs")

local files = {
	"src/ReplicatedStorage/CosmicConfig/BlackHolesConfig.luau",
	"src/ReplicatedStorage/CosmicConfig/UpgradesConfig.luau",
	"src/ReplicatedStorage/CosmicConfig/CodexConfig.luau",
	"src/ReplicatedStorage/CosmicConfig/PlaytimeConfig.luau",
	"src/ReplicatedStorage/CosmicConfig/QuestsLoreConfig.luau",
	"src/ReplicatedStorage/CosmicConfig/CosmicEventsConfig.luau",
	"src/ReplicatedStorage/CosmicConfig/MiningConfig.luau",
	"src/ReplicatedStorage/CosmicConfig/UnstableCoreConfig.luau",
	"src/ReplicatedStorage/CosmicConfig/ProgressionSimulator.luau",
	"src/ReplicatedStorage/CosmicConfig/ExpeditionsConfig.luau",
	"src/ReplicatedStorage/CosmicConfig/WildRiftConfig.luau",
	"src/ReplicatedStorage/CosmicConfig/CoPlayConfig.luau",
	"src/ReplicatedStorage/CosmicConfig/DailyStreakConfig.luau",
	"src/ReplicatedStorage/CosmicConfig/AscensionConfig.luau",
	"src/ReplicatedStorage/CosmicConfig/TrellisAssetMap.luau",
	"src/ReplicatedStorage/CosmicConfig/CosmicLocalizationData.luau",
	"src/ServerScriptService/CosmicEngine/CosmicSecurity.luau",
	"src/ServerScriptService/CosmicEngine/CosmicRemotes.luau",
	"src/ServerScriptService/CosmicEngine/CosmicWildRiftsServer.luau",
	"src/ServerScriptService/CosmicEngine/CosmicGameServer.luau",
	"src/StarterPlayerScripts/CosmicClient/CosmicUIJuice.luau",
	"src/StarterPlayerScripts/CosmicClient/ClientDropReceiver.luau",
	"src/StarterPlayerScripts/CosmicClient/DrawerUIController.luau",
	"src/StarterPlayerScripts/CosmicClient/ShopUIBuilder.luau",
	"src/StarterPlayerScripts/CosmicClient/CaseOpeningService.luau",
	"src/StarterPlayerScripts/CosmicClient/CodexUIController.luau",
	"src/StarterPlayerScripts/CosmicClient/PlaytimeUIController.luau",
	"src/StarterPlayerScripts/CosmicClient/QuestsUIController.luau",
	"src/StarterPlayerScripts/CosmicClient/CinematicDialogueController.luau",
	"src/StarterPlayerScripts/CosmicClient/BlackHoleVisualBuilder.luau",
	"src/StarterPlayerScripts/CosmicClient/FlexPedestalsController.luau",
	"src/StarterPlayerScripts/CosmicClient/ExpeditionsUIController.luau",
	"src/StarterPlayerScripts/CosmicClient/UnstableCoreClientController.luau",
	"src/StarterPlayerScripts/CosmicClient/WildRiftClientController.luau",
	"src/StarterPlayerScripts/CosmicClient/FriendsUIController.luau",
	"src/StarterPlayerScripts/CosmicClient/CosmicLocalizationInit.luau",
}

local hasError = false
for _, filePath in ipairs(files) do
	local content = fs.readFile(filePath)
	local func, err = loadstring(content, filePath)
	if not func then
		print("❌ SYNTAX ERROR in " .. filePath .. ": " .. tostring(err))
		hasError = true
	else
		print("✅ OK: " .. filePath)
	end
end

if not hasError then
	print("\n🎉 ALL 10 TARGET FILES HAVE ZERO SYNTAX ERRORS!")
else
	error("Syntax error detected!")
end
