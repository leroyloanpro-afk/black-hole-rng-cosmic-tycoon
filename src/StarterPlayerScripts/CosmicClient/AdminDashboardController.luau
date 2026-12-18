--!strict
--[[
	AdminDashboardController.luau
	Tableau de Bord & Système de Monitoring Administrateur
	- Monitoring Serveur en direct (FPS, RAM, État DataStore, Statut des 5 Broyeurs)
	- Contrôles Économiques (Cash, Éclats, Niveaux de Rebirth, Dimensions, Mode Fever)
	- Spawner de Trous Noirs & Mutations en direct
	- Gestion & Maintenance DataStore (Sauvegarde forcée, Wipe Data)
	- Accessible via le bouton HUD "🛠️ ADMIN" ou la touche F4
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")

local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")

local adminActionFunction = script.Parent:WaitForChild("AdminActionFunction", 10) :: RemoteFunction
if not adminActionFunction then
	warn("[AdminDashboard] AdminActionFunction introuvable dans CosmicAdminContainer.")
	return
end
local NumberFormatter = require(ReplicatedStorage:WaitForChild("CosmicConfig"):WaitForChild("NumberFormatter"))
local BlackHolesConfig = require(ReplicatedStorage:WaitForChild("CosmicConfig"):WaitForChild("BlackHolesConfig"))
local cosmicClientFolder = LocalPlayer:WaitForChild("PlayerScripts", 10):WaitForChild("CosmicClient", 10)
local CosmicUIJuice = require(cosmicClientFolder:WaitForChild("CosmicUIJuice"))

local function applyComicStyle(guiObject: GuiObject, cornerRadius: number, strokeThickness: number, strokeColor: Color3?)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, cornerRadius)
	corner.Parent = guiObject

	local stroke = Instance.new("UIStroke")
	stroke.Thickness = strokeThickness
	stroke.Color = strokeColor or Color3.fromRGB(0, 0, 0)
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = guiObject
end

-- Vérification des droits admin
local isAllowed = false
local ok, initialData = pcall(function()
	return adminActionFunction:InvokeServer("GetMonitoringData")
end)
if ok and initialData and initialData.Success then
	isAllowed = true
end

if not isAllowed and not RunService:IsStudio() then
	return
end

-- 1. CRÉATION DU SCREEN GUI ADMIN
local screenGui = PlayerGui:WaitForChild("CosmicHUD", 10) :: ScreenGui?
if not screenGui then
	screenGui = Instance.new("ScreenGui")
	screenGui.Name = "CosmicAdminHUD"
	screenGui.ResetOnSpawn = false
	screenGui.IgnoreGuiInset = true
	screenGui.Parent = PlayerGui
	CosmicUIJuice.AttachResponsiveScale(screenGui, 900)
end

-- 2. BOUTON HUD "ADMIN" (Dégagé du thumbstick mobile sur téléphone/tablette)
local adminHudBtn = Instance.new("TextButton")
adminHudBtn.Name = "AdminHUDButton"
adminHudBtn.AnchorPoint = Vector2.new(0, 1)
adminHudBtn.Size = UDim2.new(0, 114, 0, 42)
adminHudBtn.Position = UDim2.new(0, 14, 1, -16)
adminHudBtn.BackgroundColor3 = Color3.fromRGB(240, 160, 20)
adminHudBtn.ZIndex = 5
adminHudBtn.Parent = screenGui
applyComicStyle(adminHudBtn, 10, 3, Color3.fromRGB(0, 0, 0))
CosmicUIJuice.SetHudButtonIcon(adminHudBtn, "rbxassetid://109572193076115", "ADMIN", 24)

CosmicUIJuice.OnViewportChanged(function()
	local m = CosmicUIJuice.GetHudLayoutMetrics(screenGui)
	if m.IsPhone or m.IsTablet then
		adminHudBtn.AnchorPoint = Vector2.new(0, 1)
		adminHudBtn.Size = UDim2.new(0, 114, 0, 48)
		adminHudBtn.Position = UDim2.new(0.5, 118, 1, m.IsPhone and -8 or -14)
	else
		adminHudBtn.AnchorPoint = Vector2.new(0, 1)
		adminHudBtn.Size = UDim2.new(0, 114, 0, 42)
		adminHudBtn.Position = UDim2.new(0, 14, 1, -16)
	end
end)

-- 3. FENÊTRE MODALE ADMIN DASHBOARD (ADAPTATIVE)
local modalOverlay = Instance.new("Frame")
modalOverlay.Name = "AdminModalOverlay"
modalOverlay.Size = UDim2.new(1, 0, 1, 0)
modalOverlay.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
modalOverlay.BackgroundTransparency = 0.55
modalOverlay.Visible = false
modalOverlay.ZIndex = 320
modalOverlay.Parent = screenGui

local mainWindow = Instance.new("Frame")
mainWindow.Name = "AdminMainWindow"
mainWindow.AnchorPoint = Vector2.new(0.5, 0.5)
mainWindow.Size = UDim2.new(0.86, 0, 0.86, 0)
mainWindow.Position = UDim2.new(0.5, 0, 0.5, 0)
mainWindow.BackgroundColor3 = Color3.fromRGB(18, 14, 28)
mainWindow.ZIndex = 321
mainWindow.Parent = modalOverlay
applyComicStyle(mainWindow, 14, 4, Color3.fromRGB(255, 170, 0))

local adminSizeConstraint = Instance.new("UISizeConstraint")
adminSizeConstraint.MinSize = Vector2.new(540, 380)
adminSizeConstraint.MaxSize = Vector2.new(800, 540)
adminSizeConstraint.Parent = mainWindow

-- Titre
local titleBar = Instance.new("Frame")
titleBar.Size = UDim2.new(1, 0, 0, 48)
titleBar.BackgroundColor3 = Color3.fromRGB(28, 20, 42)
titleBar.ZIndex = 322
titleBar.Parent = mainWindow
applyComicStyle(titleBar, 14, 0)

local titleLabel = Instance.new("TextLabel")
titleLabel.Size = UDim2.new(1, -60, 1, 0)
titleLabel.Position = UDim2.new(0, 16, 0, 0)
titleLabel.BackgroundTransparency = 1
titleLabel.Font = Enum.Font.Bangers
titleLabel.Text = "🛠️ DASHBOARD ADMIN & MONITORING SERVEUR"
titleLabel.TextColor3 = Color3.fromRGB(255, 200, 40)
titleLabel.TextSize = 28
titleLabel.TextXAlignment = Enum.TextXAlignment.Left
titleLabel.ZIndex = 323
titleLabel.Parent = titleBar

local closeBtn = Instance.new("TextButton")
closeBtn.Size = CosmicUIJuice.IsTouchDevice() and UDim2.new(0, 44, 0, 44) or UDim2.new(0, 36, 0, 36)
closeBtn.Position = CosmicUIJuice.IsTouchDevice() and UDim2.new(1, -48, 0, 2) or UDim2.new(1, -44, 0, 6)
closeBtn.BackgroundColor3 = Color3.fromRGB(230, 45, 65)
closeBtn.Font = Enum.Font.Bangers
closeBtn.Text = "✖"
closeBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
closeBtn.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
closeBtn.TextStrokeTransparency = 0.15
closeBtn.TextSize = 22
closeBtn.ZIndex = 323
closeBtn.Parent = titleBar
applyComicStyle(closeBtn, 8, 2)

-- Toast Notification en bas de fenêtre
local toastLabel = Instance.new("TextLabel")
toastLabel.Size = UDim2.new(1, -32, 0, 28)
toastLabel.Position = UDim2.new(0, 16, 1, -36)
toastLabel.BackgroundColor3 = Color3.fromRGB(25, 20, 38)
toastLabel.Font = Enum.Font.FredokaOne
toastLabel.Text = "Système Admin Prêt • Raccourci F4"
toastLabel.TextColor3 = Color3.fromRGB(0, 255, 170)
toastLabel.TextSize = 18
toastLabel.ZIndex = 325
toastLabel.Parent = mainWindow
applyComicStyle(toastLabel, 6, 1, Color3.fromRGB(50, 40, 70))

local function showToast(msg: string, isError: boolean?)
	toastLabel.Text = msg
	toastLabel.TextColor3 = isError and Color3.fromRGB(255, 80, 80) or Color3.fromRGB(0, 255, 170)
	task.delay(4, function()
		if toastLabel.Text == msg then
			toastLabel.Text = "Système Admin Prêt • Raccourci F4"
			toastLabel.TextColor3 = Color3.fromRGB(180, 170, 200)
		end
	end)
end

-- 4. BARRE D'ONGLETS
local tabContainer = Instance.new("Frame")
tabContainer.Size = UDim2.new(1, -32, 0, 38)
tabContainer.Position = UDim2.new(0, 16, 0, 56)
tabContainer.BackgroundTransparency = 1
tabContainer.ZIndex = 322
tabContainer.Parent = mainWindow

local tabButtons = {}
local tabPages: { [string]: any } = {}
local activeTab = "Monitoring"

local tabNames = {
	{ Id = "Monitoring", Name = "📊 MONITORING" },
	{ Id = "Economy", Name = "💰 ÉCONOMIE" },
	{ Id = "Spawner", Name = "🌌 SPAWNER BH" },
	{ Id = "Cloud", Name = "☁️ DATASTORE" },
	{ Id = "Simulator", Name = "📈 SIMULATEUR" },
}

local contentContainer = Instance.new("Frame")
contentContainer.Size = UDim2.new(1, -32, 1, -145)
contentContainer.Position = UDim2.new(0, 16, 0, 100)
contentContainer.BackgroundColor3 = Color3.fromRGB(14, 10, 22)
contentContainer.ZIndex = 322
contentContainer.Parent = mainWindow
applyComicStyle(contentContainer, 8, 2, Color3.fromRGB(40, 30, 60))

local function switchTab(tabId: string)
	activeTab = tabId
	for id, btn in pairs(tabButtons) do
		local isActive = (id == tabId)
		btn.BackgroundColor3 = isActive and Color3.fromRGB(255, 170, 0) or Color3.fromRGB(35, 25, 50)
		btn.TextColor3 = isActive and Color3.fromRGB(20, 10, 30) or Color3.fromRGB(200, 190, 220)
	end
	for id, page in pairs(tabPages) do
		page.Visible = (id == tabId)
	end
end

local tabLayout = Instance.new("UIListLayout")
tabLayout.FillDirection = Enum.FillDirection.Horizontal
tabLayout.Padding = UDim.new(0.012, 0)
tabLayout.SortOrder = Enum.SortOrder.LayoutOrder
tabLayout.Parent = tabContainer

for i, tDef in ipairs(tabNames) do
	local btn = Instance.new("TextButton")
	btn.LayoutOrder = i
	btn.Size = UDim2.new(0.19, 0, 1, 0)
	btn.BackgroundColor3 = Color3.fromRGB(35, 25, 50)
	btn.Font = Enum.Font.Bangers
	btn.Text = tDef.Name
	btn.TextColor3 = Color3.fromRGB(200, 190, 220)
	btn.TextScaled = true
	btn.ZIndex = 323
	btn.Parent = tabContainer
	local tc = Instance.new("UITextSizeConstraint")
	tc.MinTextSize = 12
	tc.MaxTextSize = 20
	tc.Parent = btn
	applyComicStyle(btn, 6, 2)

	btn.MouseButton1Click:Connect(function()
		switchTab(tDef.Id)
	end)
	tabButtons[tDef.Id] = btn

	local page: GuiObject
	if tDef.Id == "Economy" then
		local ecoScroll = Instance.new("ScrollingFrame")
		ecoScroll.BorderSizePixel = 0
		ecoScroll.ScrollBarThickness = 6
		ecoScroll.ScrollBarImageColor3 = Color3.fromRGB(255, 170, 0)
		ecoScroll.ScrollingDirection = Enum.ScrollingDirection.Y
		ecoScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
		ecoScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
		ecoScroll.ClipsDescendants = true
		page = ecoScroll
	else
		page = Instance.new("Frame")
	end
	page.Name = "Page_" .. tDef.Id
	page.Size = UDim2.new(1, 0, 1, 0)
	page.BackgroundTransparency = 1
	page.Visible = false
	page.ZIndex = 323
	page.Parent = contentContainer
	tabPages[tDef.Id] = page
end

--------------------------------------------------------------------------------
-- ONGLET 1 : MONITORING SERVEUR & BROYEURS
--------------------------------------------------------------------------------
local pageMon = tabPages["Monitoring"]

-- Grille 4 Métriques en haut
local metricFps = Instance.new("TextLabel")
metricFps.Size = UDim2.new(0.23, 0, 0, 56)
metricFps.Position = UDim2.new(0, 8, 0, 8)
metricFps.BackgroundColor3 = Color3.fromRGB(22, 16, 35)
metricFps.Font = Enum.Font.Bangers
metricFps.Text = "⚡ FPS\n-- FPS"
metricFps.TextColor3 = Color3.fromRGB(0, 255, 170)
metricFps.TextSize = 20
metricFps.ZIndex = 324
metricFps.Parent = pageMon
applyComicStyle(metricFps, 6, 1, Color3.fromRGB(40, 30, 60))

local metricMem = Instance.new("TextLabel")
metricMem.Size = UDim2.new(0.23, 0, 0, 56)
metricMem.Position = UDim2.new(0.25, 8, 0, 8)
metricMem.BackgroundColor3 = Color3.fromRGB(22, 16, 35)
metricMem.Font = Enum.Font.Bangers
metricMem.Text = "🧠 MÉMOIRE\n-- MB"
metricMem.TextColor3 = Color3.fromRGB(0, 220, 255)
metricMem.TextSize = 20
metricMem.ZIndex = 324
metricMem.Parent = pageMon
applyComicStyle(metricMem, 6, 1, Color3.fromRGB(40, 30, 60))

local metricPlayers = Instance.new("TextLabel")
metricPlayers.Size = UDim2.new(0.23, 0, 0, 56)
metricPlayers.Position = UDim2.new(0.50, 8, 0, 8)
metricPlayers.BackgroundColor3 = Color3.fromRGB(22, 16, 35)
metricPlayers.Font = Enum.Font.Bangers
metricPlayers.Text = "👥 JOUEURS\n-- / 50"
metricPlayers.TextColor3 = Color3.fromRGB(255, 215, 0)
metricPlayers.TextSize = 20
metricPlayers.ZIndex = 324
metricPlayers.Parent = pageMon
applyComicStyle(metricPlayers, 6, 1, Color3.fromRGB(40, 30, 60))

local metricDs = Instance.new("TextLabel")
metricDs.Size = UDim2.new(0.23, 0, 0, 56)
metricDs.Position = UDim2.new(0.75, 8, 0, 8)
metricDs.BackgroundColor3 = Color3.fromRGB(22, 16, 35)
metricDs.Font = Enum.Font.Bangers
metricDs.Text = "☁️ DATASTORE\nEn cours..."
metricDs.TextColor3 = Color3.fromRGB(200, 150, 255)
metricDs.TextSize = 18
metricDs.ZIndex = 324
metricDs.Parent = pageMon
applyComicStyle(metricDs, 6, 1, Color3.fromRGB(40, 30, 60))

-- Titre section broyeurs
local baysTitle = Instance.new("TextLabel")
baysTitle.Size = UDim2.new(1, -16, 0, 24)
baysTitle.Position = UDim2.new(0, 8, 0, 72)
baysTitle.BackgroundTransparency = 1
baysTitle.Font = Enum.Font.Bangers
baysTitle.Text = "🌀 STATUT EN DIRECT DES 5 BROYEURS & CADENCES :"
baysTitle.TextColor3 = Color3.fromRGB(255, 255, 255)
baysTitle.TextSize = 20
baysTitle.TextXAlignment = Enum.TextXAlignment.Left
baysTitle.ZIndex = 324
baysTitle.Parent = pageMon

-- Conteneur des 5 cartes de broyeurs
local baysScroll = Instance.new("ScrollingFrame")
baysScroll.Size = UDim2.new(1, -16, 1, -104)
baysScroll.Position = UDim2.new(0, 8, 0, 98)
baysScroll.BackgroundTransparency = 1
baysScroll.ScrollBarThickness = 4
baysScroll.ZIndex = 324
baysScroll.Parent = pageMon

local bayCards = {}
for b = 1, 8 do
	local bCard = Instance.new("Frame")
	bCard.Size = UDim2.new(1, -8, 0, 48)
	bCard.Position = UDim2.new(0, 0, 0, (b - 1) * 54)
	bCard.BackgroundColor3 = Color3.fromRGB(20, 15, 30)
	bCard.ZIndex = 325
	bCard.Parent = baysScroll
	applyComicStyle(bCard, 6, 1, Color3.fromRGB(50, 40, 75))

	local bSlot = Instance.new("TextLabel")
	bSlot.Size = UDim2.new(0, 80, 1, 0)
	bSlot.BackgroundTransparency = 1
	bSlot.Font = Enum.Font.Bangers
	bSlot.Text = (b >= 7) and ("VIP " .. b) or ("BAIE " .. b)
	bSlot.TextColor3 = (b >= 7) and Color3.fromRGB(255, 215, 0) or Color3.fromRGB(255, 170, 0)
	bSlot.TextSize = 20
	bSlot.ZIndex = 326
	bSlot.Parent = bCard

	local bName = Instance.new("TextLabel")
	bName.Size = UDim2.new(0, 220, 1, 0)
	bName.Position = UDim2.new(0, 85, 0, 0)
	bName.BackgroundTransparency = 1
	bName.Font = Enum.Font.FredokaOne
	bName.Text = "[CHARGEMENT...]"
	bName.TextColor3 = Color3.fromRGB(255, 255, 255)
	bName.TextSize = 18
	bName.TextXAlignment = Enum.TextXAlignment.Left
	bName.ZIndex = 326
	bName.Parent = bCard

	local bStats = Instance.new("TextLabel")
	bStats.Size = UDim2.new(1, -315, 1, 0)
	bStats.Position = UDim2.new(0, 310, 0, 0)
	bStats.BackgroundTransparency = 1
	bStats.Font = Enum.Font.FredokaOne
	bStats.Text = "Cadence : -- | Mult : --"
	bStats.TextColor3 = Color3.fromRGB(0, 255, 170)
	bStats.TextSize = 18
	bStats.TextXAlignment = Enum.TextXAlignment.Left
	bStats.ZIndex = 326
	bStats.Parent = bCard

	bayCards[b] = { Name = bName, Stats = bStats, Card = bCard }
end
baysScroll.CanvasSize = UDim2.new(0, 0, 0, 8 * 54)

local dsDesc = nil

local function refreshMonitoring()
	local ok, res = pcall(function()
		return adminActionFunction:InvokeServer("GetMonitoringData")
	end)
	if ok and res and res.Success and res.Data then
		local d = res.Data
		metricFps.Text = string.format("⚡ FPS\n%d FPS", d.ServerFPS or 60)
		metricMem.Text = string.format("🧠 MÉMOIRE\n%d MB", d.ServerMemoryMb or 0)
		metricPlayers.Text = string.format("👥 JOUEURS\n%d / 50", d.PlayersCount or 1)
		metricDs.Text = string.format("☁️ DATASTORE\n%s", d.IsDataStoreOperational and "Connecté (Cloud)" or "⚠️ Non Publié")
		metricDs.TextColor3 = d.IsDataStoreOperational and Color3.fromRGB(0, 255, 170) or Color3.fromRGB(255, 170, 0)

		if dsDesc then
			if d.IsDataStoreOperational then
				dsDesc.Text = "🟢 DATASTORE ACTIF (Roblox Cloud)\n• Nom du Store : CosmicPlayerData_v1\n• Clé Joueur : Player_" .. tostring(LocalPlayer.UserId) .. "\n• Auto-sauvegarde : Actif toutes les 60 secondes\n• Persistance : GARANTIE entre toutes vos sessions !"
				dsDesc.TextColor3 = Color3.fromRGB(0, 255, 170)
			else
				dsDesc.Text = "⚠️ LA PLACE N'EST PAS ENCORE PUBLIÉE SUR ROBLOX !\n• Roblox bloque le DataStore sur les fichiers locaux .rbxl non publiés.\n\n👉 POUR ACTIVER LA SAUVEGARDE RÉELLE :\n1. File ➔ 'Publish to Roblox' (choisir un nom et valider)\n2. Game Settings ➔ Security ➔ Cocher 'Enable Studio Access to API Services'"
				dsDesc.TextColor3 = Color3.fromRGB(255, 200, 60)
			end
		end

		if d.Bays then
			for _, bInfo in ipairs(d.Bays) do
				local c = bayCards[bInfo.Slot]
				if c then
					if bInfo.IsLocked then
						c.Name.Text = bInfo.Name
						c.Name.TextColor3 = Color3.fromRGB(255, 80, 80)
						c.Stats.Text = "Verrouillé • Requiert Dimension supérieure"
						c.Stats.TextColor3 = Color3.fromRGB(150, 100, 110)
					elseif bInfo.Name == "[VIDE]" then
						c.Name.Text = "[EMPLACEMENT VIDE]"
						c.Name.TextColor3 = Color3.fromRGB(150, 140, 170)
						c.Stats.Text = "Prêt à accueillir un trou noir"
						c.Stats.TextColor3 = Color3.fromRGB(130, 120, 150)
					else
						c.Name.Text = (bInfo.Badge and bInfo.Badge ~= "" and (bInfo.Badge .. " ") or "") .. bInfo.Name
						c.Name.TextColor3 = Color3.fromRGB(255, 230, 100)
						c.Stats.Text = string.format("⚡ Cadence : %.2fs  |  💰 Mult : x%.1f", bInfo.Speed, bInfo.Multiplier)
						c.Stats.TextColor3 = Color3.fromRGB(0, 255, 170)
					end
				end
			end
		end
	end
end

--------------------------------------------------------------------------------
-- ONGLET 2 : ÉCONOMIE & REBIRTH
--------------------------------------------------------------------------------
local pageEco = tabPages["Economy"]

local function createEcoBtn(parent: Instance, text: string, pos: UDim2, size: UDim2, color: Color3, callback: () -> ())
	local b = Instance.new("TextButton")
	b.Size = size
	b.Position = pos
	b.BackgroundColor3 = color
	b.Font = Enum.Font.Bangers
	b.Text = text
	b.TextColor3 = Color3.fromRGB(255, 255, 255)
	b.TextSize = 18
	b.ZIndex = 325
	b.Parent = parent
	applyComicStyle(b, 6, 2)
	b.MouseButton1Click:Connect(callback)
	return b
end

-- Section Cash
local secCash = Instance.new("TextLabel")
secCash.Size = UDim2.new(1, -16, 0, 20)
secCash.Position = UDim2.new(0, 12, 0, 8)
secCash.BackgroundTransparency = 1
secCash.Font = Enum.Font.Bangers
secCash.Text = "💵 MODIFICATEURS DE CASH :"
secCash.TextColor3 = Color3.fromRGB(0, 255, 170)
secCash.TextSize = 20
secCash.TextXAlignment = Enum.TextXAlignment.Left
secCash.ZIndex = 324
secCash.Parent = pageEco

createEcoBtn(pageEco, "+$100,000", UDim2.new(0, 12, 0, 32), UDim2.new(0, 125, 0, 34), Color3.fromRGB(0, 160, 100), function()
	local r = adminActionFunction:InvokeServer("AddCash", 100000)
	showToast(r and r.Message or "Cash ajouté")
end)
createEcoBtn(pageEco, "+$10,000,000", UDim2.new(0, 145, 0, 32), UDim2.new(0, 125, 0, 34), Color3.fromRGB(0, 180, 120), function()
	local r = adminActionFunction:InvokeServer("AddCash", 10000000)
	showToast(r and r.Message or "Cash ajouté")
end)
createEcoBtn(pageEco, "+$1,000,000,000", UDim2.new(0, 278, 0, 32), UDim2.new(0, 135, 0, 34), Color3.fromRGB(0, 200, 140), function()
	local r = adminActionFunction:InvokeServer("AddCash", 1000000000)
	showToast(r and r.Message or "Cash ajouté")
end)
createEcoBtn(pageEco, "MAX ($1.00No)", UDim2.new(0, 421, 0, 32), UDim2.new(0, 135, 0, 34), Color3.fromRGB(150, 50, 220), function()
	local r = adminActionFunction:InvokeServer("SetCash", 1e30)
	showToast(r and r.Message or "Cash max")
end)
createEcoBtn(pageEco, "RESET ($0)", UDim2.new(0, 564, 0, 32), UDim2.new(0, 125, 0, 34), Color3.fromRGB(180, 40, 50), function()
	local r = adminActionFunction:InvokeServer("SetCash", 0)
	showToast(r and r.Message or "Cash reset")
end)

-- Section Éclats Quantiques 💎
local secShards = Instance.new("TextLabel")
secShards.Size = UDim2.new(1, -16, 0, 20)
secShards.Position = UDim2.new(0, 12, 0, 76)
secShards.BackgroundTransparency = 1
secShards.Font = Enum.Font.Bangers
secShards.Text = "💎 ÉCLATS QUANTIQUES :"
secShards.TextColor3 = Color3.fromRGB(0, 220, 255)
secShards.TextSize = 20
secShards.TextXAlignment = Enum.TextXAlignment.Left
secShards.ZIndex = 324
secShards.Parent = pageEco

createEcoBtn(pageEco, "+100 💎", UDim2.new(0, 12, 0, 100), UDim2.new(0, 125, 0, 34), Color3.fromRGB(0, 130, 200), function()
	local r = adminActionFunction:InvokeServer("AddShards", 100)
	showToast(r and r.Message or "+100 💎")
end)
createEcoBtn(pageEco, "+1,000 💎", UDim2.new(0, 145, 0, 100), UDim2.new(0, 125, 0, 34), Color3.fromRGB(0, 160, 230), function()
	local r = adminActionFunction:InvokeServer("AddShards", 1000)
	showToast(r and r.Message or "+1000 💎")
end)
createEcoBtn(pageEco, "+50,000 💎 (MAX)", UDim2.new(0, 278, 0, 100), UDim2.new(0, 145, 0, 34), Color3.fromRGB(120, 40, 220), function()
	local r = adminActionFunction:InvokeServer("AddShards", 50000)
	showToast(r and r.Message or "+50K 💎")
end)
createEcoBtn(pageEco, "+100 ⚛️ TOKENS", UDim2.new(0, 431, 0, 100), UDim2.new(0, 130, 0, 34), Color3.fromRGB(220, 40, 150), function()
	local r = adminActionFunction:InvokeServer("AddAntimatterTokens", 100)
	showToast(r and r.Message or "+100 ⚛️ Tokens")
end)
createEcoBtn(pageEco, "+1,000 ⚛️ (MAX)", UDim2.new(0, 569, 0, 100), UDim2.new(0, 120, 0, 34), Color3.fromRGB(255, 20, 120), function()
	local r = adminActionFunction:InvokeServer("AddAntimatterTokens", 1000)
	showToast(r and r.Message or "+1000 ⚛️ Tokens")
end)

-- Section Rebirth & Slots
local secRebirth = Instance.new("TextLabel")
secRebirth.Size = UDim2.new(1, -16, 0, 20)
secRebirth.Position = UDim2.new(0, 12, 0, 144)
secRebirth.BackgroundTransparency = 1
secRebirth.Font = Enum.Font.Bangers
secRebirth.Text = "⭐ GESTION DES DIMENSIONS & DÉBLOCAGE DES SLOTS :"
secRebirth.TextColor3 = Color3.fromRGB(255, 200, 40)
secRebirth.TextSize = 20
secRebirth.TextXAlignment = Enum.TextXAlignment.Left
secRebirth.ZIndex = 324
secRebirth.Parent = pageEco

createEcoBtn(pageEco, "+1 DIMENSION", UDim2.new(0, 12, 0, 168), UDim2.new(0, 120, 0, 34), Color3.fromRGB(220, 140, 20), function()
	local r = adminActionFunction:InvokeServer("GetMonitoringData")
	local curD = r and r.Data and r.Data.Dimension or 1
	local res = adminActionFunction:InvokeServer("SetDimension", math.min(15, curD + 1))
	showToast(res and res.Message or "Dimension +1")
end)
createEcoBtn(pageEco, "D13 (6 SLOTS)", UDim2.new(0, 138, 0, 168), UDim2.new(0, 115, 0, 34), Color3.fromRGB(240, 90, 20), function()
	local res = adminActionFunction:InvokeServer("SetDimension", 13)
	showToast(res and res.Message or "Dimension 13 (6 slots)")
end)
createEcoBtn(pageEco, "TOGGLE VIP BAYS", UDim2.new(0, 259, 0, 168), UDim2.new(0, 130, 0, 34), Color3.fromRGB(180, 50, 255), function()
	local res = adminActionFunction:InvokeServer("ToggleVipBays")
	showToast(res and res.Message or "VIP Bays basculé")
end)
createEcoBtn(pageEco, "RESET DIM (NIV. 1)", UDim2.new(0, 395, 0, 168), UDim2.new(0, 155, 0, 34), Color3.fromRGB(160, 40, 40), function()
	local res = adminActionFunction:InvokeServer("SetDimension", 1)
	showToast(res and res.Message or "Dimension 1")
end)
createEcoBtn(pageEco, "⚡ FEVER 30s", UDim2.new(0, 556, 0, 168), UDim2.new(0, 133, 0, 34), Color3.fromRGB(255, 50, 120), function()
	local res = adminActionFunction:InvokeServer("TriggerFever", 30)
	showToast(res and res.Message or "Fever activé !")
end)

-- Section Dimensions (1 à 8)
local secDim = Instance.new("TextLabel")
secDim.Size = UDim2.new(1, -16, 0, 20)
secDim.Position = UDim2.new(0, 12, 0, 212)
secDim.BackgroundTransparency = 1
secDim.Font = Enum.Font.Bangers
secDim.Text = "🌌 TÉLÉPORTATION DIMENSIONNELLE (DIM 1 À 8) :"
secDim.TextColor3 = Color3.fromRGB(200, 130, 255)
secDim.TextSize = 20
secDim.TextXAlignment = Enum.TextXAlignment.Left
secDim.ZIndex = 324
secDim.Parent = pageEco

for dIdx = 1, 8 do
	local dBtn = createEcoBtn(pageEco, "DIM " .. dIdx, UDim2.new(0, 12 + (dIdx - 1) * 85, 0, 236), UDim2.new(0, 78, 0, 32), Color3.fromRGB(45, 30, 70), function()
		local res = adminActionFunction:InvokeServer("SetDimension", dIdx)
		showToast(res and res.Message or ("Dimension " .. dIdx))
	end)
end

for dIdx = 9, 15 do
	createEcoBtn(pageEco, "DIM " .. dIdx, UDim2.new(0, 12 + (dIdx - 9) * 97, 0, 274), UDim2.new(0, 90, 0, 30), Color3.fromRGB(65, 25, 95), function()
		local res = adminActionFunction:InvokeServer("SetDimension", dIdx)
		showToast(res and res.Message or ("Dimension " .. dIdx))
	end)
end

local secTest = Instance.new("TextLabel")
secTest.Size = UDim2.new(1, -16, 0, 20)
secTest.Position = UDim2.new(0, 12, 0, 312)
secTest.BackgroundTransparency = 1
secTest.Font = Enum.Font.Bangers
secTest.Text = "🧪 TEST ASSETS 3D, COSMÉTIQUES & VFX :"
secTest.TextColor3 = Color3.fromRGB(0, 255, 200)
secTest.TextSize = 20
secTest.TextXAlignment = Enum.TextXAlignment.Left
secTest.ZIndex = 324
secTest.Parent = pageEco

createEcoBtn(pageEco, "👑 TOUS COSMÉTIQUES", UDim2.new(0, 12, 0, 336), UDim2.new(0, 160, 0, 34), Color3.fromRGB(210, 140, 20), function()
	local res = adminActionFunction:InvokeServer("ToggleAllCosmetics")
	showToast(res and res.Message or "Cosmétiques basculés !")
end)
createEcoBtn(pageEco, "☄️ PLUIE MÉTÉORES", UDim2.new(0, 180, 0, 336), UDim2.new(0, 150, 0, 34), Color3.fromRGB(230, 80, 30), function()
	local res = adminActionFunction:InvokeServer("TriggerMeteorShower")
	showToast(res and res.Message or "Météorites lancées !")
end)
createEcoBtn(pageEco, "🛰️ SATELLITES (BROYEUR 10)", UDim2.new(0, 338, 0, 336), UDim2.new(0, 175, 0, 34), Color3.fromRGB(0, 160, 220), function()
	local res = adminActionFunction:InvokeServer("SetCrusherLevel10")
	showToast(res and res.Message or "Broyeur Niv. 10 !")
end)
createEcoBtn(pageEco, "☄️ FORCER CŒUR INSTABLE", UDim2.new(0, 521, 0, 336), UDim2.new(0, 168, 0, 34), Color3.fromRGB(255, 115, 30), function()
	local res = adminActionFunction:InvokeServer("SpawnUnstableCore")
	if res and res.Success then
		showToast(res.Message or "Cœur Instable invoqué !")
	else
		showToast("❌ " .. tostring(res and (res.Error or res.Message) or "Échec"), true)
	end
end)
createEcoBtn(pageEco, "👥 SIMULER AMIS (0→4)", UDim2.new(0, 12, 0, 376), UDim2.new(0, 195, 0, 34), Color3.fromRGB(20, 175, 95), function()
	local res = adminActionFunction:InvokeServer("CycleSimulatedFriends")
	if res and res.Success then
		showToast(res.Message or "Amis simulés mis à jour !")
	else
		showToast("❌ " .. tostring(res and (res.Error or res.Message) or "Échec"), true)
	end
end)
createEcoBtn(pageEco, "🔥 +1 JOUR STREAK", UDim2.new(0, 215, 0, 376), UDim2.new(0, 185, 0, 34), Color3.fromRGB(255, 130, 25), function()
	local res = adminActionFunction:InvokeServer("AdvanceDailyStreak")
	if res and res.Success then
		showToast(res.Message or "Jour Streak avancé !")
	else
		showToast("❌ " .. tostring(res and (res.Error or res.Message) or "Échec"), true)
	end
end)
createEcoBtn(pageEco, "💤 SIMULER HORS-LIGNE 4H", UDim2.new(0, 408, 0, 376), UDim2.new(0, 225, 0, 34), Color3.fromRGB(60, 150, 240), function()
	local res = adminActionFunction:InvokeServer("SimulateOffline4h")
	if res and res.Success then
		showToast(res.Message or "Hors-ligne 4h simulé !")
	else
		showToast("❌ " .. tostring(res and (res.Error or res.Message) or "Échec"), true)
	end
end)
createEcoBtn(pageEco, "🌌 PRÊT ASCENSION D15", UDim2.new(0, 12, 0, 418), UDim2.new(0, 220, 0, 34), Color3.fromRGB(165, 65, 245), function()
	local res = adminActionFunction:InvokeServer("PrepareAscensionReady")
	if res and res.Success then
		showToast(res.Message or "Prêt pour l'Ascension D15 !")
	else
		showToast("❌ " .. tostring(res and (res.Error or res.Message) or "Échec"), true)
	end
end)
createEcoBtn(pageEco, "🏆 PEUPLER LEADERBOARDS", UDim2.new(0, 240, 0, 418), UDim2.new(0, 220, 0, 34), Color3.fromRGB(235, 165, 20), function()
	local res = adminActionFunction:InvokeServer("SeedGlobalLeaderboards")
	if res and res.Success then
		showToast(res.Message or "Leaderboards peuplés !")
	else
		showToast("❌ " .. tostring(res and (res.Error or res.Message) or "Échec"), true)
	end
end)
createEcoBtn(pageEco, "🔥 STRESS TEST 6 STATIONS", UDim2.new(0, 468, 0, 418), UDim2.new(0, 225, 0, 34), Color3.fromRGB(220, 45, 85), function()
	local res = adminActionFunction:InvokeServer("ToggleStressTest6Stations")
	if res and res.Success then
		showToast(res.Message or "Stress Test basculé !")
	else
		showToast("❌ " .. tostring(res and (res.Error or res.Message) or "Échec"), true)
	end
end)

--------------------------------------------------------------------------------
-- ONGLET 3 : SPAWNER DE TROUS NOIRS & CODEX
--------------------------------------------------------------------------------
local pageSpawn = tabPages["Spawner"]

local selectedMutation = "Normal"
local mutButtons = {}

local mutTitle = Instance.new("TextLabel")
mutTitle.Size = UDim2.new(1, -16, 0, 20)
mutTitle.Position = UDim2.new(0, 12, 0, 8)
mutTitle.BackgroundTransparency = 1
mutTitle.Font = Enum.Font.Bangers
mutTitle.Text = "1. CHOIX DE LA MUTATION DU TROU NOIR :"
mutTitle.TextColor3 = Color3.fromRGB(255, 200, 50)
mutTitle.TextSize = 20
mutTitle.TextXAlignment = Enum.TextXAlignment.Left
mutTitle.ZIndex = 324
mutTitle.Parent = pageSpawn

local mutationsList = {
	{ Id = "Normal", Name = "Standard", Color = Color3.fromRGB(80, 80, 100) },
	{ Id = "Ionized", Name = "⚡ Ionisé (+5% Crit)", Color = Color3.fromRGB(0, 220, 255) },
	{ Id = "ComicFoil", Name = "✨ Foil (x2.5)", Color = Color3.fromRGB(220, 170, 20) },
	{ Id = "Glitch", Name = "👾 Glitched (x6)", Color = Color3.fromRGB(0, 200, 200) },
	{ Id = "Inked", Name = "✒️ Inked (x18)", Color = Color3.fromRGB(180, 40, 220) },
	{ Id = "Antimatter", Name = "🌌 Antimatière (x60)", Color = Color3.fromRGB(255, 50, 180) },
}

local function updateMutSelection(mutId: string)
	selectedMutation = mutId
	for id, btn in pairs(mutButtons) do
		local isSel = (id == mutId)
		btn.UIStroke.Color = isSel and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(0, 0, 0)
		btn.UIStroke.Thickness = isSel and 3 or 1
	end
end

for i, mDef in ipairs(mutationsList) do
	local mBtn = Instance.new("TextButton")
	mBtn.Size = UDim2.new(0, 110, 0, 32)
	mBtn.Position = UDim2.new(0, 12 + (i - 1) * 115, 0, 32)
	mBtn.BackgroundColor3 = mDef.Color
	mBtn.Font = Enum.Font.Bangers
	mBtn.Text = mDef.Name
	mBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	mBtn.TextSize = 18
	mBtn.ZIndex = 325
	mBtn.Parent = pageSpawn
	applyComicStyle(mBtn, 6, 1)

	mBtn.MouseButton1Click:Connect(function()
		updateMutSelection(mDef.Id)
	end)
	mutButtons[mDef.Id] = mBtn
end
updateMutSelection("Normal")

-- 2. Trous noirs à faire spawn
local autoEquipNewBh = true

local autoEquipBtn = Instance.new("TextButton")
autoEquipBtn.Size = UDim2.new(0, 310, 0, 28)
autoEquipBtn.Position = UDim2.new(0, 12, 0, 72)
autoEquipBtn.BackgroundColor3 = Color3.fromRGB(0, 150, 90)
autoEquipBtn.Font = Enum.Font.FredokaOne
autoEquipBtn.Text = "⚡ AUTO-ÉQUIPER SUR UN BROYEUR : OUI"
autoEquipBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
autoEquipBtn.TextSize = 16
autoEquipBtn.ZIndex = 325
autoEquipBtn.Parent = pageSpawn
applyComicStyle(autoEquipBtn, 5, 1)

autoEquipBtn.MouseButton1Click:Connect(function()
	autoEquipNewBh = not autoEquipNewBh
	autoEquipBtn.Text = autoEquipNewBh and "⚡ AUTO-ÉQUIPER SUR UN BROYEUR : OUI" or "⚡ AUTO-ÉQUIPER SUR UN BROYEUR : NON (INVENTAIRE SEUL)"
	autoEquipBtn.BackgroundColor3 = autoEquipNewBh and Color3.fromRGB(0, 150, 90) or Color3.fromRGB(80, 70, 90)
end)

local spawnAllBtn = Instance.new("TextButton")
spawnAllBtn.Size = UDim2.new(0, 345, 0, 28)
spawnAllBtn.Position = UDim2.new(0, 330, 0, 72)
spawnAllBtn.BackgroundColor3 = Color3.fromRGB(200, 80, 20)
spawnAllBtn.Font = Enum.Font.FredokaOne
spawnAllBtn.Text = "📦 DONNER 1 DE CHAQUE TIER (T1 À T24)"
spawnAllBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
spawnAllBtn.TextSize = 16
spawnAllBtn.ZIndex = 325
spawnAllBtn.Parent = pageSpawn
applyComicStyle(spawnAllBtn, 5, 1)

local blackHolesCatalog = {}
for _, bh in pairs(BlackHolesConfig.GetBlackHoles()) do
	table.insert(blackHolesCatalog, {
		Id = bh.Id,
		Tier = bh.Tier,
		Name = string.format("T%d: %s%s", bh.Tier, bh.Name, bh.IsApex and " [APEX]" or ""),
		IsApex = bh.IsApex or false,
	})
end
table.sort(blackHolesCatalog, function(a, b)
	if a.Tier == b.Tier then
		return a.IsApex and not b.IsApex
	end
	return a.Tier < b.Tier
end)

local spawnGrid = Instance.new("ScrollingFrame")
spawnGrid.Size = UDim2.new(1, -24, 0, 150)
spawnGrid.Position = UDim2.new(0, 12, 0, 108)
spawnGrid.BackgroundTransparency = 1
spawnGrid.BorderSizePixel = 0
spawnGrid.ScrollBarThickness = 6
spawnGrid.ScrollBarImageColor3 = Color3.fromRGB(255, 170, 0)
spawnGrid.ScrollingDirection = Enum.ScrollingDirection.Y
spawnGrid.AutomaticCanvasSize = Enum.AutomaticSize.Y
spawnGrid.CanvasSize = UDim2.new(0, 0, 0, 0)
spawnGrid.ZIndex = 324
spawnGrid.Parent = pageSpawn

local spawnGridLayout = Instance.new("UIGridLayout")
spawnGridLayout.CellSize = UDim2.new(0.32, 0, 0, CosmicUIJuice.IsTouchDevice() and 44 or 32)
spawnGridLayout.CellPadding = UDim2.new(0.015, 0, 0, 6)
spawnGridLayout.SortOrder = Enum.SortOrder.LayoutOrder
spawnGridLayout.Parent = spawnGrid

for i, bhDef in ipairs(blackHolesCatalog) do
	local sBtn = Instance.new("TextButton")
	sBtn.LayoutOrder = i
	sBtn.BackgroundColor3 = Color3.fromRGB(32, 22, 45)
	sBtn.Font = Enum.Font.FredokaOne
	sBtn.Text = "+ " .. bhDef.Name
	sBtn.TextColor3 = Color3.fromRGB(240, 230, 255)
	sBtn.TextSize = 16
	sBtn.TextTruncate = Enum.TextTruncate.AtEnd
	sBtn.ZIndex = 325
	sBtn.Parent = spawnGrid
	applyComicStyle(sBtn, 6, 1, Color3.fromRGB(70, 50, 95))

	sBtn.MouseButton1Click:Connect(function()
		local res = adminActionFunction:InvokeServer("SpawnBlackHole", {
			Id = bhDef.Id,
			Mutation = selectedMutation,
			AutoEquip = autoEquipNewBh
		})
		if res and res.Success then
			showToast(res.Message or "Trou noir obtenu !")
		else
			showToast("❌ " .. tostring(res and res.Error or "Échec de l'action"), true)
		end
	end)
end

spawnAllBtn.MouseButton1Click:Connect(function()
	local res = adminActionFunction:InvokeServer("SpawnAll", { Mutation = selectedMutation })
	if res and res.Success then
		showToast(res.Message or "Pack de 24 trous noirs ajouté !")
	else
		showToast("❌ " .. tostring(res and res.Error or "Échec de l'action"), true)
	end
end)

-- 3. Débloquer tout le Codex
local codexBtn = Instance.new("TextButton")
codexBtn.Size = UDim2.new(1, -24, 0, 38)
codexBtn.Position = UDim2.new(0, 12, 1, -48)
codexBtn.BackgroundColor3 = Color3.fromRGB(160, 50, 220)
codexBtn.Font = Enum.Font.Bangers
codexBtn.Text = "📖 DÉBLOQUER L'INTÉGRALITÉ DU CODEX (144 / 144 ANOMALIES)"
codexBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
codexBtn.TextSize = 20
codexBtn.ZIndex = 325
codexBtn.Parent = pageSpawn
applyComicStyle(codexBtn, 8, 2)

codexBtn.MouseButton1Click:Connect(function()
	local res = adminActionFunction:InvokeServer("UnlockAllCodex")
	showToast(res and res.Message or "Codex débloqué !")
end)

--------------------------------------------------------------------------------
-- ONGLET 4 : DATASTORE CLOUD
--------------------------------------------------------------------------------
local pageCloud = tabPages["Cloud"]

local dsCard = Instance.new("Frame")
dsCard.Size = UDim2.new(1, -24, 0, 120)
dsCard.Position = UDim2.new(0, 12, 0, 16)
dsCard.BackgroundColor3 = Color3.fromRGB(20, 15, 30)
dsCard.ZIndex = 324
dsCard.Parent = pageCloud
applyComicStyle(dsCard, 8, 2, Color3.fromRGB(60, 45, 85))

local dsTitle = Instance.new("TextLabel")
dsTitle.Size = UDim2.new(1, -20, 0, 26)
dsTitle.Position = UDim2.new(0, 10, 0, 8)
dsTitle.BackgroundTransparency = 1
dsTitle.Font = Enum.Font.Bangers
dsTitle.Text = "☁️ ÉTAT DU DATASTORE & PERSISTANCE"
dsTitle.TextColor3 = Color3.fromRGB(0, 220, 255)
dsTitle.TextSize = 22
dsTitle.TextXAlignment = Enum.TextXAlignment.Left
dsTitle.ZIndex = 325
dsTitle.Parent = dsCard

dsDesc = Instance.new("TextLabel")
dsDesc.Size = UDim2.new(1, -20, 0, 70)
dsDesc.Position = UDim2.new(0, 10, 0, 36)
dsDesc.BackgroundTransparency = 1
dsDesc.Font = Enum.Font.FredokaOne
dsDesc.Text = "• Nom du Store : CosmicPlayerData_v2\n• Clé Joueur : Player_" .. tostring(LocalPlayer.UserId) .. "\n• Cycle d'auto-sauvegarde : Actif toutes les 60 secondes\n• Diagnostic en cours..."
dsDesc.TextColor3 = Color3.fromRGB(200, 190, 220)
dsDesc.TextSize = 16
dsDesc.TextXAlignment = Enum.TextXAlignment.Left
dsDesc.TextYAlignment = Enum.TextYAlignment.Top
dsDesc.ZIndex = 325
dsDesc.Parent = dsCard

local forceSaveBtn = Instance.new("TextButton")
forceSaveBtn.Size = UDim2.new(1, -24, 0, 46)
forceSaveBtn.Position = UDim2.new(0, 12, 0, 155)
forceSaveBtn.BackgroundColor3 = Color3.fromRGB(0, 170, 110)
forceSaveBtn.Font = Enum.Font.Bangers
forceSaveBtn.Text = "☁️ FORCER LA SAUVEGARDE CLOUD MAINTENANT"
forceSaveBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
forceSaveBtn.TextSize = 22
forceSaveBtn.ZIndex = 325
forceSaveBtn.Parent = pageCloud
applyComicStyle(forceSaveBtn, 8, 3)

forceSaveBtn.MouseButton1Click:Connect(function()
	showToast("Sauvegarde Cloud en cours...")
	local res = adminActionFunction:InvokeServer("ForceSave")
	if res and res.Success then
		showToast(res.Message or "☁️ Sauvegarde Cloud réussie !")
	else
		showToast(res and res.Message or "❌ Échec de la sauvegarde", true)
	end
end)

local wipeBtn = Instance.new("TextButton")
wipeBtn.Size = UDim2.new(1, -24, 0, 46)
wipeBtn.Position = UDim2.new(0, 12, 0, 215)
wipeBtn.BackgroundColor3 = Color3.fromRGB(200, 40, 50)
wipeBtn.Font = Enum.Font.Bangers
wipeBtn.Text = "🗑️ RÉINITIALISER LE COMPTE (WIPE DATA - COMPTE À ZÉRO)"
wipeBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
wipeBtn.TextSize = 22
wipeBtn.ZIndex = 325
wipeBtn.Parent = pageCloud
applyComicStyle(wipeBtn, 8, 3)

wipeBtn.MouseButton1Click:Connect(function()
	local res = adminActionFunction:InvokeServer("WipeData")
	showToast(res and res.Message or "Profil réinitialisé !")
end)

--------------------------------------------------------------------------------
-- ONGLET 5 : SIMULATEUR DE PROGRESSION MONTE-CARLO (ADMIN UNIQUEMENT)
--------------------------------------------------------------------------------
local pageSim = tabPages["Simulator"]

local simTopBar = Instance.new("Frame")
simTopBar.Size = UDim2.new(1, -16, 0, 36)
simTopBar.Position = UDim2.new(0, 8, 0, 8)
simTopBar.BackgroundTransparency = 1
simTopBar.ZIndex = 324
simTopBar.Parent = pageSim

local simSummaryLabel = Instance.new("TextLabel")
simSummaryLabel.Size = UDim2.new(1, -16, 0, 26)
simSummaryLabel.Position = UDim2.new(0, 8, 0, 48)
simSummaryLabel.BackgroundColor3 = Color3.fromRGB(22, 16, 36)
simSummaryLabel.Font = Enum.Font.FredokaOne
simSummaryLabel.Text = "🔬 Cliquez sur un profil humain ci-dessus pour lancer la simulation Monte-Carlo (15 Dimensions, Quêtes, Cristaux, Forge, Codex)."
simSummaryLabel.TextColor3 = Color3.fromRGB(0, 240, 255)
simSummaryLabel.TextSize = 16
simSummaryLabel.ZIndex = 324
simSummaryLabel.Parent = pageSim
applyComicStyle(simSummaryLabel, 6, 1, Color3.fromRGB(50, 40, 80))

local simScroll = Instance.new("ScrollingFrame")
simScroll.Size = UDim2.new(1, -16, 1, -86)
simScroll.Position = UDim2.new(0, 8, 0, 80)
simScroll.BackgroundColor3 = Color3.fromRGB(18, 12, 28)
simScroll.BorderSizePixel = 0
simScroll.ScrollBarThickness = 6
simScroll.ZIndex = 324
simScroll.Parent = pageSim
applyComicStyle(simScroll, 8, 1, Color3.fromRGB(45, 35, 70))

local simListLayout = Instance.new("UIListLayout")
simListLayout.Padding = UDim.new(0, 4)
simListLayout.SortOrder = Enum.SortOrder.LayoutOrder
simListLayout.Parent = simScroll

local function fmtDuration(sec: number): string
	if sec < 60 then
		return string.format("%ds", sec)
	elseif sec < 3600 then
		return string.format("%dm%02ds", math.floor(sec / 60), sec % 60)
	else
		return string.format("%dh%02dm", math.floor(sec / 3600), math.floor((sec % 3600) / 60))
	end
end

local function renderSimResults(profileKey: string)
	showToast("⏳ Exécution de la simulation Monte-Carlo (" .. profileKey .. ")...")
	local okSim, res = pcall(function()
		return adminActionFunction:InvokeServer("RunSimulation", profileKey)
	end)
	if not okSim or not res or not res.Success or not res.Result then
		showToast("❌ Erreur lors de la simulation", true)
		return
	end

	for _, ch in ipairs(simScroll:GetChildren()) do
		if ch:IsA("GuiObject") then ch:Destroy() end
	end

	local sim = res.Result
	local comp = res.Compare

	if comp then
		simSummaryLabel.Text = string.format(
			"✅ FIDÉLITÉ 5/5 OK • Campagne D1->D15 : 🐢 Lent = %.2fh | 🧑‍🚀 Normal = %.2fh | ⚡ Rapide = %.2fh",
			comp.Slow.TotalHours, comp.Normal.TotalHours, comp.Fast.TotalHours
		)
	else
		simSummaryLabel.Text = string.format(
			"✅ FIDÉLITÉ 5/5 OK • %s %s : Total D1->D15 = %.2f heures (%s)",
			sim.Profile.Badge, sim.Profile.Name, sim.TotalHours, fmtDuration(sim.TotalSec)
		)
	end

	for idx, dimRep in ipairs(sim.Dimensions) do
		local row = Instance.new("Frame")
		row.LayoutOrder = idx
		row.Size = UDim2.new(1, -10, 0, 38)
		row.BackgroundColor3 = (idx % 2 == 0) and Color3.fromRGB(26, 20, 40) or Color3.fromRGB(20, 15, 32)
		row.ZIndex = 325
		row.Parent = simScroll
		applyComicStyle(row, 6, 1, Color3.fromRGB(50, 40, 75))

		local infoLbl = Instance.new("TextLabel")
		infoLbl.Size = UDim2.new(1, -125, 1, 0)
		infoLbl.Position = UDim2.new(0, 8, 0, 0)
		infoLbl.BackgroundTransparency = 1
		infoLbl.Font = Enum.Font.FredokaOne
		infoLbl.TextXAlignment = Enum.TextXAlignment.Left
		infoLbl.TextColor3 = Color3.fromRGB(235, 230, 250)
		infoLbl.TextSize = 16
		infoLbl.ZIndex = 326
		infoLbl.Parent = row

		if comp then
			local dSlow = comp.Slow.Dimensions[idx]
			local dNorm = comp.Normal.Dimensions[idx]
			local dFast = comp.Fast.Dimensions[idx]
			infoLbl.Text = string.format(
				"D%d %s | 🐢 %s (Σ%s) | 🧑‍🚀 %s (Σ%s) | ⚡ %s (Σ%s) | GPM: $%s",
				dimRep.DimId, dimRep.DimName,
				fmtDuration(dSlow.DurationSec), fmtDuration(dSlow.CumulativeSec),
				fmtDuration(dNorm.DurationSec), fmtDuration(dNorm.CumulativeSec),
				fmtDuration(dFast.DurationSec), fmtDuration(dFast.CumulativeSec),
				NumberFormatter.Format(dNorm.EndGPM)
			)
		else
			local totalInc = math.max(1, dimRep.IncomeCrusher + dimRep.IncomeQuests + dimRep.IncomeCodex + dimRep.IncomePlaytime + dimRep.IncomeCrystals + dimRep.IncomeScrap)
			local crushPct = math.round((dimRep.IncomeCrusher / totalInc) * 100)
			infoLbl.Text = string.format(
				"D%d (%s, Σ%s) • GPM:$%s • %d Baies • 📦%d ⬆️+%d 🔥%d ♻️%d • Codex:%d/%d • %d%%Broy/%d%%Ann",
				dimRep.DimId, fmtDuration(dimRep.DurationSec), fmtDuration(dimRep.CumulativeSec),
				NumberFormatter.Format(dimRep.EndGPM), dimRep.BaysAtEnd,
				dimRep.BoxesOpened, dimRep.UpgradesLevelsBought, dimRep.ForgesDone, dimRep.ItemsScrapped,
				dimRep.CodexTotalUnlocked, dimRep.CodexTotalRequired, crushPct, 100 - crushPct
			)
		end

		local tpBtn = Instance.new("TextButton")
		tpBtn.Size = UDim2.new(0, 108, 0, 28)
		tpBtn.Position = UDim2.new(1, -114, 0.5, -14)
		tpBtn.BackgroundColor3 = Color3.fromRGB(0, 200, 130)
		tpBtn.Font = Enum.Font.Bangers
		tpBtn.Text = string.format("⚡ TESTER D%d", dimRep.DimId)
		tpBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
		tpBtn.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
		tpBtn.TextStrokeTransparency = 0.2
		tpBtn.TextSize = 18
		tpBtn.ZIndex = 326
		tpBtn.Parent = row
		applyComicStyle(tpBtn, 6, 1)

		tpBtn.MouseButton1Click:Connect(function()
			local tpRes = adminActionFunction:InvokeServer("TeleportToSimSnapshot", dimRep.Snapshot)
			showToast(tpRes and tpRes.Message or ("Téléporté à D" .. tostring(dimRep.DimId)))
		end)
	end

	simScroll.CanvasSize = UDim2.new(0, 0, 0, #sim.Dimensions * 42 + 8)
	showToast(res.Message or "Simulation terminée !")
end

local simButtons = {
	{ Id = "Slow", Label = "🐢 LENT (35%)", Color = Color3.fromRGB(80, 150, 240) },
	{ Id = "Normal", Label = "🧑‍🚀 NORMAL (65%)", Color = Color3.fromRGB(0, 210, 140) },
	{ Id = "Fast", Label = "⚡ RAPIDE (95%)", Color = Color3.fromRGB(255, 180, 30) },
	{ Id = "All", Label = "📊 COMPARER LES 3", Color = Color3.fromRGB(180, 80, 255) },
}

for idx, bDef in ipairs(simButtons) do
	local b = Instance.new("TextButton")
	b.Size = UDim2.new(0.24, 0, 1, 0)
	b.Position = UDim2.new((idx - 1) * 0.253, 0, 0, 0)
	b.BackgroundColor3 = bDef.Color
	b.Font = Enum.Font.Bangers
	b.Text = bDef.Label
	b.TextColor3 = Color3.fromRGB(255, 255, 255)
	b.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
	b.TextStrokeTransparency = 0.2
	b.TextSize = 18
	b.ZIndex = 325
	b.Parent = simTopBar
	applyComicStyle(b, 6, 2)

	b.MouseButton1Click:Connect(function()
		renderSimResults(bDef.Id)
	end)
end

-- 5. OUVERTURE / FERMETURE
local isModalOpen = false
local function toggleModal()
	isModalOpen = not isModalOpen
	modalOverlay.Visible = isModalOpen
	if isModalOpen then
		switchTab(activeTab)
		refreshMonitoring()
	end
end

adminHudBtn.MouseButton1Click:Connect(toggleModal)
closeBtn.MouseButton1Click:Connect(toggleModal)

-- Touche de raccourci F4
UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if gameProcessed then return end
	if input.KeyCode == Enum.KeyCode.F4 then
		toggleModal()
	end
end)

-- Boucle de rafraîchissement continu quand l'onglet Monitoring est actif
task.spawn(function()
	while true do
		task.wait(1.5)
		if isModalOpen and activeTab == "Monitoring" then
			refreshMonitoring()
		end
	end
end)

print(">>> [ADMIN DASHBOARD & MONITORING] CONTROLLER READY (PRESS F4) <<<")
