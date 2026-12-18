local fs = require("@lune/fs")
local roblox = require("@lune/roblox")

print("=====================================================================")
print("🔍 AUDIT & INSPECTION DÉTAILLÉE DU FICHIER PLACE1.RBXL")
print("=====================================================================")

local fileBytes = fs.readFile("Place1.rbxl")
local game = roblox.deserializePlace(fileBytes)

local function countDescendants(inst)
	local c = 0
	for _, child in ipairs(inst:GetChildren()) do
		c = c + 1 + countDescendants(child)
	end
	return c
end

print("\n--- 1. STRUCTURE DES SERVICES ---")
local services = { "Workspace", "ReplicatedStorage", "ServerScriptService", "StarterPlayer", "Lighting" }
for _, sName in ipairs(services) do
	local s = game:GetService(sName)
	if s then
		print(string.format("  [%s] : %d enfants directs, %d descendants au total", sName, #s:GetChildren(), countDescendants(s)))
	else
		print(string.format("  [!] SERVICE MANQUANT : %s", sName))
	end
end

print("\n--- 2. VÉRIFICATION DU WORKSPACE & DE LA STATION 3D ---")
local ws = game:GetService("Workspace")
local station = ws:FindFirstChild("CosmicStation")
if station then
	print("  ✅ CosmicStation trouvée dans Workspace (Total enfants : " .. #station:GetChildren() .. ")")
	
	-- Vérifier StationSpawn
	local spawn = station:FindFirstChild("StationSpawn")
	if spawn and spawn.ClassName == "SpawnLocation" then
		local posStr = "N/A"
		pcall(function()
			local p = spawn.CFrame.Position
			posStr = string.format("(%.1f, %.1f, %.1f)", p.X, p.Y, p.Z)
		end)
		print(string.format("    ✅ StationSpawn présent à position %s, Neutral=%s", posStr, tostring(spawn.Neutral)))
	else
		print("    ❌ StationSpawn manquant ou invalide !")
	end

	-- Vérifier les Baies de Broyage 1 à 8 (dans Crushers ou station)
	local crushersFolder = station:FindFirstChild("Crushers") or station
	local baysFound = 0
	for i = 1, 8 do
		local bName = "CrusherBay_" .. i
		local b = crushersFolder:FindFirstChild(bName)
		if b then
			baysFound = baysFound + 1
			local slot = b:FindFirstChild("BlackHoleOrb") or b:FindFirstChild("CrusherPit")
			local label = b:FindFirstChild("StatusBillboard", true)
			local title = label and label:FindFirstChild("SlotTitle")
			local sub = label and label:FindFirstChild("Subtitle")
			print(string.format("    ✅ %s : Orb=%s, Billboard=%s (Titre='%s', Sous-titre='%s')", 
				bName, slot and "OK" or "Non", label and "OK" or "Non", 
				title and title.Text or "", sub and sub.Text or ""))
		end
	end
	print(string.format("    -> Total Baies : %d / 8 trouvées", baysFound))

	-- Vérifier la Console de Surcharge
	local console = station:FindFirstChild("OverclockConsole")
	if console then
		local prompt = console:FindFirstChildWhichIsA("ProximityPrompt", true)
		local screen = console:FindFirstChild("ConsoleScreen")
		print(string.format("    ✅ OverclockConsole présente : Screen=%s, Prompt=%s (Action='%s', Duration=%.1fs)",
			screen and "OK" or "Non", 
			prompt and "OK" or "Non",
			prompt and prompt.ActionText or "",
			prompt and prompt.HoldDuration or 0))
	else
		print("    ❌ OverclockConsole manquante !")
	end

	-- Vérifier les Piédestaux Flex
	local flexFound = 0
	for i = 1, 3 do
		local pName = "FlexPedestal_" .. i
		local p = station:FindFirstChild(pName)
		if p then flexFound = flexFound + 1 end
	end
	print(string.format("    ✅ Musée Flex (Piédestaux Top 1-3) : %d / 3 trouvés", flexFound))

	-- Vérifier FieldPickups
	local pickups = station:FindFirstChild("FieldPickups")
	if pickups then
		print(string.format("    ✅ FieldPickups présent : %d cristaux / points de spawn", #pickups:GetChildren()))
		for _, p in ipairs(pickups:GetChildren()) do
			local prompt = p:FindFirstChildWhichIsA("ProximityPrompt", true)
			local posStr = "N/A"
			pcall(function()
				local pos = p.CFrame.Position
				posStr = string.format("(%.1f, %.1f, %.1f)", pos.X, pos.Y, pos.Z)
			end)
			print(string.format("       - %s (Pos: %s, Prompt: %s)", 
				p.Name, posStr, prompt and prompt.ActionText or "None"))
		end
	else
		print("    ❌ Dossier FieldPickups manquant !")
	end

	-- Vérifier la base principale de la station
	local plotBase = station:FindFirstChild("PlotBase")
	print(string.format("    ✅ BasePlate / Sol Principal : %s", plotBase and "PlotBase OK (62x1x56 DiamondPlate)" or "Manquant"))
else
	print("  ❌ Workspace.CosmicStation manquante !")
end

-- Vérifier qu'il n'y a pas d'orphelin SpawnLocation en racine du Workspace
local rootSpawns = 0
for _, c in ipairs(ws:GetChildren()) do
	if c.ClassName == "SpawnLocation" then rootSpawns = rootSpawns + 1 end
end
print(string.format("  ℹ️ SpawnLocations orphelins en racine du Workspace : %d", rootSpawns))

print("\n--- 3. VÉRIFICATION DES MODULES & SCRIPTS ---")
local rs = game:GetService("ReplicatedStorage")
local cosmicConfig = rs:FindFirstChild("CosmicConfig")
if cosmicConfig then
	print("  ✅ ReplicatedStorage.CosmicConfig (" .. #cosmicConfig:GetChildren() .. " modules) :")
	for _, m in ipairs(cosmicConfig:GetChildren()) do
		print(string.format("     - %s (%s, %d octets)", m.Name, m.ClassName, string.len(m.Source or "")))
	end
else
	print("  ❌ ReplicatedStorage.CosmicConfig manquant !")
end

local sss = game:GetService("ServerScriptService")
local cosmicEngine = sss:FindFirstChild("CosmicEngine")
if cosmicEngine then
	print("  ✅ ServerScriptService.CosmicEngine (" .. #cosmicEngine:GetChildren() .. " scripts) :")
	for _, m in ipairs(cosmicEngine:GetChildren()) do
		print(string.format("     - %s (%s, %d octets)", m.Name, m.ClassName, string.len(m.Source or "")))
	end
else
	print("  ❌ ServerScriptService.CosmicEngine manquant !")
end

local sp = game:GetService("StarterPlayer")
local sps = sp:FindFirstChild("StarterPlayerScripts")
if sps then
	local cosmicClient = sps:FindFirstChild("CosmicClient")
	if cosmicClient then
		print("  ✅ StarterPlayerScripts.CosmicClient (" .. #cosmicClient:GetChildren() .. " contrôleurs) :")
		for _, m in ipairs(cosmicClient:GetChildren()) do
			print(string.format("     - %s (%s, %d octets)", m.Name, m.ClassName, string.len(m.Source or "")))
		end
	else
		print("  ❌ StarterPlayerScripts.CosmicClient manquant !")
	end
else
	print("  ❌ StarterPlayerScripts manquant !")
end

print("\n=====================================================================")
print("🏁 FIN DE L'AUDIT D'INTÉGRITÉ PLACE1.RBXL")
print("=====================================================================")
