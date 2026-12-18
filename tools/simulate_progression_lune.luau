-- tools/simulate_progression_lune.luau
-- Exécute le module officiel src/ReplicatedStorage/CosmicConfig/ProgressionSimulator.luau via Lune
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")

local loadedModules: { [string]: any } = {}
local configDir = "src/ReplicatedStorage/CosmicConfig"

local fakeCosmicConfig: any = {}
function fakeCosmicConfig:WaitForChild(name: string)
	return name
end
function fakeCosmicConfig:FindFirstChild(name: string)
	return name
end

local fakeReplicatedStorage: any = {}
function fakeReplicatedStorage:WaitForChild(name: string)
	if name == "CosmicConfig" then
		return fakeCosmicConfig
	end
	return name
end

local fakeRunService: any = {}
function fakeRunService:IsStudio()
	return true
end

local fakeGame: any = {}
function fakeGame:GetService(serviceName: string)
	if serviceName == "ReplicatedStorage" then
		return fakeReplicatedStorage
	elseif serviceName == "RunService" then
		return fakeRunService
	end
	return {}
end

local function loadCosmicModule(moduleName: string): any
	if loadedModules[moduleName] then
		return loadedModules[moduleName]
	end

	local filePath = configDir .. "/" .. moduleName .. ".luau"
	local src = fs.readFile(filePath)
	local bytecode = luau.compile(src)
	local fn = luau.load(bytecode, {
		debugName = moduleName,
		environment = setmetatable({
			game = fakeGame,
			script = { Parent = fakeCosmicConfig },
			Color3 = roblox.Color3,
			Vector3 = roblox.Vector3,
			UDim2 = roblox.UDim2,
			Enum = roblox.Enum,
			Random = Random,
			require = function(target: any)
				if typeof(target) == "string" then
					return loadCosmicModule(target)
				end
				error("Unknown require target: " .. tostring(target))
			end,
		}, { __index = _G }),
	})

	local res = fn()
	loadedModules[moduleName] = res
	return res
end

local NumberFormatter = loadCosmicModule("NumberFormatter")
local ProgressionSimulator = loadCosmicModule("ProgressionSimulator")

local function fmtTime(sec: number): string
	if sec < 60 then
		return string.format("%ds", sec)
	elseif sec < 3600 then
		return string.format("%dm %02ds", math.floor(sec / 60), sec % 60)
	else
		local h = math.floor(sec / 3600)
		local m = math.floor((sec % 3600) / 60)
		return string.format("%dh %02dm", h, m)
	end
end

print("=====================================================================================================")
print("🔬 PREUVE DE FIDÉLITÉ DU SIMULATEUR (EXÉCUTION DIRECTE DES MODULES LUAU DU JEU)")
print("=====================================================================================================")
local checks = ProgressionSimulator.VerifyFidelity()
for _, chk in ipairs(checks) do
	print(string.format("  %s %s -> %s", chk.Passed and "✅ [OK]" or "❌ [ERR]", chk.Name, chk.Detail))
end

local results = ProgressionSimulator.RunAllProfiles(424242, 1)

print("\n=======================================================================================================================================================")
print("📊 COMPARATIF COMPLET : F2P vs SERVICES PAYANTS & PREMIUM (DIMENSIONS 1 À 15)")
print("=======================================================================================================================================================")
print(string.format(
	"%-6s | %-22s | %-17s | %-17s | %-17s | %-17s | %-17s | %-17s",
	"DIM", "NOM DIMENSION",
	"🐢 F2P LENT", "🧑‍🚀 F2P NORMAL", "⚡ F2P RAPIDE",
	"🎁 STARTER 99R$", "🏭 BUNDLE AFK", "👑 FULL VIP"
))
print("-------------------------------------------------------------------------------------------------------------------------------------------------------")

for d = 1, 15 do
	local rSlow = results.Slow.Dimensions[d]
	local rNorm = results.Normal.Dimensions[d]
	local rFast = results.Fast.Dimensions[d]
	local rStart = results.StarterVIP.Dimensions[d]
	local rBundle = results.AFKBundle.Dimensions[d]
	local rWhale = results.WhaleVIP.Dimensions[d]
	print(string.format(
		"Dim %-2d | %-22s | %7s (Σ%6s) | %7s (Σ%6s) | %7s (Σ%6s) | %7s (Σ%6s) | %7s (Σ%6s) | %7s (Σ%6s)",
		d,
		string.sub(rNorm.DimName, 1, 22),
		fmtTime(rSlow.DurationSec), fmtTime(rSlow.CumulativeSec),
		fmtTime(rNorm.DurationSec), fmtTime(rNorm.CumulativeSec),
		fmtTime(rFast.DurationSec), fmtTime(rFast.CumulativeSec),
		fmtTime(rStart.DurationSec), fmtTime(rStart.CumulativeSec),
		fmtTime(rBundle.DurationSec), fmtTime(rBundle.CumulativeSec),
		fmtTime(rWhale.DurationSec), fmtTime(rWhale.CumulativeSec)
	))
end
print("-------------------------------------------------------------------------------------------------------------------------------------------------------")
print(string.format(
	"TOTAL  | Campagne D1 -> D15     | %.2f heures      | %.2f heures      | %.2f heures      | %.2f heures      | %.2f heures      | %.2f heures",
	results.Slow.TotalHours,
	results.Normal.TotalHours,
	results.Fast.TotalHours,
	results.StarterVIP.TotalHours,
	results.AFKBundle.TotalHours,
	results.WhaleVIP.TotalHours
))

print("\n=========================================================================================================================================")
print("🧑‍🚀 DÉTAIL COMPLET — PROFIL JOUEUR NORMAL (TOUS LES SYSTÈMES : BROYEUR, DRONES/MINAGE, EXPÉDITIONS, CŒUR INSTABLE)")
print("=========================================================================================================================================")
print(string.format("%-4s | %-8s | %-10s | %-6s | %-5s | %-5s | %-5s | %-5s | %-5s | %-34s",
	"DIM", "DURÉE", "GPM FIN", "BAIES", "DRONE", "BOXES", "MINE", "EXP", "CORE", "CRISTAUX (Sol/Mine/Exp/Core)"))
print("-----------------------------------------------------------------------------------------------------------------------------------------")

for _, r in ipairs(results.Normal.Dimensions) do
	local cPick = r.CrystalsFromPickups or 0
	local cMine = r.CrystalsFromMining or 0
	local cExp = r.CrystalsFromExpeditions or 0
	local cCore = r.CrystalsFromCore or 0
	local cTot = math.max(1, cPick + cMine + cExp + cCore)
	print(string.format(
		"D%-3d | %-8s | $%-9s | %-6d | MK-%-2d | %-5d | %-5d | %-5d | %-5d | %2d%% Sol / %2d%% Mine / %2d%% Exp / %2d%% Core",
		r.DimId,
		fmtTime(r.DurationSec),
		NumberFormatter.Format(r.EndGPM),
		r.BaysAtEnd,
		r.DroneTierAtEnd or 1,
		r.BoxesOpened,
		r.BreakablesDestroyed or 0,
		r.ExpeditionsCompleted or 0,
		r.CoresCompleted or 0,
		math.round((cPick / cTot) * 100),
		math.round((cMine / cTot) * 100),
		math.round((cExp / cTot) * 100),
		math.round((cCore / cTot) * 100)
	))
end
print("=========================================================================================================================================")
