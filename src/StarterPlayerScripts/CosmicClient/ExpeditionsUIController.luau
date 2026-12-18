--!strict
-- ExpeditionsUIController.luau : Interface des Expéditions Spatiales & Chambres de Résonance
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ProximityPromptService = game:GetService("ProximityPromptService")
local TweenService = game:GetService("TweenService")

local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")

local CosmicConfig = ReplicatedStorage:WaitForChild("CosmicConfig")
local ExpeditionsConfig = require(CosmicConfig:WaitForChild("ExpeditionsConfig"))
local BlackHolesConfig = require(CosmicConfig:WaitForChild("BlackHolesConfig"))
local Mutations = require(CosmicConfig:WaitForChild("Mutations"))
local NumberFormatter = require(CosmicConfig:WaitForChild("NumberFormatter"))

local CosmicSoundService = require(script.Parent:WaitForChild("CosmicSoundService"))
local CosmicUIJuice = require(script.Parent:WaitForChild("CosmicUIJuice"))

local CosmicNetwork = ReplicatedStorage:WaitForChild("CosmicNetwork")
local dataSyncEvent = CosmicNetwork:WaitForChild("DataSyncEvent") :: RemoteEvent
local getPlayerDataFunction = CosmicNetwork:WaitForChild("GetPlayerDataFunction") :: RemoteFunction
local startExpeditionFunction = CosmicNetwork:WaitForChild("StartExpeditionFunction") :: RemoteFunction
local claimExpeditionFunction = CosmicNetwork:WaitForChild("ClaimExpeditionFunction") :: RemoteFunction
local cancelExpeditionFunction = CosmicNetwork:WaitForChild("CancelExpeditionFunction") :: RemoteFunction

local function applyComicStyle(guiObj: GuiObject, cornerRadius: number, strokeThickness: number)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, cornerRadius)
	corner.Parent = guiObj

	local stroke = Instance.new("UIStroke")
	stroke.Thickness = strokeThickness
	stroke.Color = Color3.fromRGB(0, 0, 0)
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = guiObj
end

local function formatTime(seconds: number): string
	local s = math.max(0, math.floor(seconds))
	local h = math.floor(s / 3600)
	local m = math.floor((s % 3600) / 60)
	local rem = s % 60
	if h > 0 then
		return string.format("%dh %02dm %02ds", h, m, rem)
	else
		return string.format("%02d:%02d", m, rem)
	end
end

-- État local
local currentData: any = {
	Dimension = 1,
	Rebirths = 0,
	HasVipBays = false,
	OwnedPasses = {},
	Inventory = {},
	EquippedUid = "",
	EquippedUids = {},
	ActiveExpeditions = {},
}
local selectedChamberId = 1
local selectedDurationId = "Short"
local selectedUids: { string } = {}
local isBusy = false

local screenGui = PlayerGui:WaitForChild("CosmicHUD") :: ScreenGui

-- 1. Bouton HUD Rail Gauche 2x3 — Col 0, Row 2
local expHudBtn = Instance.new("TextButton")
expHudBtn.Name = "ExpeditionsHUDButton"
expHudBtn.AnchorPoint = Vector2.new(0, 0)
expHudBtn.Size = UDim2.new(0, 78, 0, 78)
expHudBtn.Position = UDim2.new(0, 14, 0, 416)
expHudBtn.ZIndex = 5
expHudBtn.Parent = screenGui
local hudLabel = CosmicUIJuice.StyleCandyTileButton(expHudBtn, "rbxassetid://123585216599076", "EXPÉDITIONS", "Purple", 42)

CosmicUIJuice.OnViewportChanged(function()
	local m = CosmicUIJuice.GetHudLayoutMetrics(screenGui)
	expHudBtn.Size = UDim2.new(0, m.TileSize, 0, m.TileSize)
	expHudBtn.Position = UDim2.new(0, m.LeftX, 0, m.LeftBaseY + (m.TileSize + m.TileGap) * 2)
end)

-- 2. Overlay & Fenêtre Modale
local overlay = Instance.new("Frame")
overlay.Name = "ExpeditionsModalOverlay"
overlay.Size = UDim2.new(1, 0, 1, 0)
overlay.BackgroundColor3 = Color3.fromRGB(6, 3, 14)
overlay.BackgroundTransparency = 0.35
overlay.Visible = false
overlay.ZIndex = 250
overlay.Parent = screenGui

local modal = Instance.new("Frame")
modal.Name = "ExpeditionsModal"
modal.AnchorPoint = Vector2.new(0.5, 0.5)
modal.Size = UDim2.new(0.88, 0, 0.88, 0)
modal.Position = UDim2.new(0.5, 0, 0.5, 0)
modal.ZIndex = 252
modal.Parent = overlay
CosmicUIJuice.StyleModalShell(modal, Color3.fromRGB(40, 200, 248), "Violet")

local sizeConstraint = Instance.new("UISizeConstraint")
sizeConstraint.MaxSize = Vector2.new(1280, 760)
sizeConstraint.MinSize = Vector2.new(700, 460)
sizeConstraint.Parent = modal
CosmicUIJuice.OnViewportChanged(function()
	CosmicUIJuice.ClampModalSize(sizeConstraint, CosmicUIJuice.GetLogicalViewport(screenGui), 700, 460)
end)

local headerTitle = Instance.new("TextLabel")
headerTitle.Size = UDim2.new(1, -70, 0, 36)
headerTitle.Position = UDim2.new(0, 16, 0, 10)
headerTitle.BackgroundTransparency = 1
headerTitle.Font = Enum.Font.Bangers
headerTitle.Text = "🚀 EXPÉDITIONS SPATIALES & CHAMBRES DE RÉSONANCE"
headerTitle.TextColor3 = Color3.fromRGB(0, 235, 255)
headerTitle.TextSize = 32
headerTitle.TextXAlignment = Enum.TextXAlignment.Left
headerTitle.ZIndex = 253
headerTitle.Parent = modal
CosmicUIJuice.ApplyResponsiveText(headerTitle, 16, 32)

local closeBtn = Instance.new("TextButton")
closeBtn.Size = CosmicUIJuice.IsTouchDevice() and UDim2.new(0, 44, 0, 44) or UDim2.new(0, 42, 0, 36)
closeBtn.Position = UDim2.new(1, -54, 0, 10)
closeBtn.Font = Enum.Font.Bangers
closeBtn.Text = "X"
closeBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
closeBtn.TextSize = 28
closeBtn.ZIndex = 255
closeBtn.Parent = modal
CosmicUIJuice.StyleCandyButton(closeBtn, "Red", nil, nil, 10, 2.8)

local toastLbl = Instance.new("TextLabel")
toastLbl.Size = UDim2.new(0.6, 0, 0, 24)
toastLbl.Position = UDim2.new(0.2, 0, 1, -30)
toastLbl.BackgroundColor3 = Color3.fromRGB(12, 16, 32)
toastLbl.BackgroundTransparency = 0.15
toastLbl.Font = Enum.Font.FredokaOne
toastLbl.Text = ""
toastLbl.TextColor3 = Color3.fromRGB(0, 255, 170)
toastLbl.TextSize = 18
toastLbl.Visible = false
toastLbl.ZIndex = 265
toastLbl.Parent = modal
applyComicStyle(toastLbl, 8, 2)

local function showToast(msg: string, color: Color3?)
	toastLbl.Text = msg
	toastLbl.TextColor3 = color or Color3.fromRGB(0, 255, 170)
	toastLbl.Visible = true
	task.delay(3.0, function()
		if toastLbl.Text == msg then
			toastLbl.Visible = false
		end
	end)
end

-- 3. Barre des 4 Chambres
local chambersBar = Instance.new("Frame")
chambersBar.Size = UDim2.new(1, -32, 0, 62)
chambersBar.Position = UDim2.new(0, 16, 0, 48)
chambersBar.BackgroundTransparency = 1
chambersBar.ZIndex = 253
chambersBar.Parent = modal

local chamberButtons: { [number]: { Btn: TextButton, Title: TextLabel, Status: TextLabel, Stroke: UIStroke? } } = {}
for i, chDef in ipairs(ExpeditionsConfig.GetChambers()) do
	local btn = Instance.new("TextButton")
	btn.Size = UDim2.new(0.242, 0, 1, 0)
	btn.Position = UDim2.new((i - 1) * 0.252, 0, 0, 0)
	btn.Text = ""
	btn.ZIndex = 254
	btn.Parent = chambersBar
	CosmicUIJuice.StyleCandyButton(btn, "Indigo", nil, nil, 10, 2.5)

	local cTitle = Instance.new("TextLabel")
	cTitle.Size = UDim2.new(1, -12, 0, 22)
	cTitle.Position = UDim2.new(0, 6, 0, 6)
	cTitle.BackgroundTransparency = 1
	cTitle.Font = Enum.Font.Bangers
	cTitle.Text = chDef.Name
	cTitle.TextColor3 = chDef.AccentColor
	cTitle.TextSize = 18
	cTitle.TextTruncate = Enum.TextTruncate.AtEnd
	cTitle.ZIndex = 255
	cTitle.Parent = btn

	local cStatus = Instance.new("TextLabel")
	cStatus.Size = UDim2.new(1, -12, 0, 24)
	cStatus.Position = UDim2.new(0, 6, 0, 30)
	cStatus.BackgroundTransparency = 1
	cStatus.Font = Enum.Font.FredokaOne
	cStatus.Text = "Prête"
	cStatus.TextColor3 = Color3.fromRGB(200, 210, 235)
	cStatus.TextSize = 16
	cStatus.TextTruncate = Enum.TextTruncate.AtEnd
	cStatus.ZIndex = 255
	cStatus.Parent = btn

	chamberButtons[chDef.Id] = {
		Btn = btn,
		Title = cTitle,
		Status = cStatus,
		Stroke = btn:FindFirstChildOfClass("UIStroke"),
	}
end

-- 4. Corps principal (3 états : Locked / Active / Setup)
local bodyFrame = Instance.new("Frame")
bodyFrame.Size = UDim2.new(1, -32, 1, -124)
bodyFrame.Position = UDim2.new(0, 16, 0, 116)
bodyFrame.BackgroundColor3 = Color3.fromRGB(55, 45, 145)
bodyFrame.BackgroundTransparency = 0.15
bodyFrame.ZIndex = 253
bodyFrame.Parent = modal
applyComicStyle(bodyFrame, 12, 2.5)

-- 4A. État Verrouillé
local lockedView = Instance.new("Frame")
lockedView.Size = UDim2.new(1, 0, 1, 0)
lockedView.BackgroundTransparency = 1
lockedView.Visible = false
lockedView.ZIndex = 254
lockedView.Parent = bodyFrame

local lockedTitle = Instance.new("TextLabel")
lockedTitle.Size = UDim2.new(1, -40, 0, 40)
lockedTitle.Position = UDim2.new(0, 20, 0.35, -20)
lockedTitle.BackgroundTransparency = 1
lockedTitle.Font = Enum.Font.Bangers
lockedTitle.Text = "🔒 CHAMBRE VERROUILLÉE"
lockedTitle.TextColor3 = Color3.fromRGB(255, 110, 110)
lockedTitle.TextSize = 32
lockedTitle.ZIndex = 255
lockedTitle.Parent = lockedView

local lockedSub = Instance.new("TextLabel")
lockedSub.Size = UDim2.new(1, -40, 0, 34)
lockedSub.Position = UDim2.new(0, 20, 0.35, 28)
lockedSub.BackgroundTransparency = 1
lockedSub.Font = Enum.Font.FredokaOne
lockedSub.Text = ""
lockedSub.TextColor3 = Color3.fromRGB(220, 225, 245)
lockedSub.TextSize = 20
lockedSub.ZIndex = 255
lockedSub.Parent = lockedView

-- 4B. État Actif / Prêt à récolter
local activeView = Instance.new("Frame")
activeView.Size = UDim2.new(1, -24, 1, -24)
activeView.Position = UDim2.new(0, 12, 0, 12)
activeView.BackgroundTransparency = 1
activeView.Visible = false
activeView.ZIndex = 254
activeView.Parent = bodyFrame

local activeHeader = Instance.new("TextLabel")
activeHeader.Size = UDim2.new(1, 0, 0, 30)
activeHeader.BackgroundTransparency = 1
activeHeader.Font = Enum.Font.Bangers
activeHeader.Text = "🚀 EXPÉDITION EN COURS"
activeHeader.TextColor3 = Color3.fromRGB(0, 235, 255)
activeHeader.TextSize = 28
activeHeader.ZIndex = 255
activeHeader.Parent = activeView

local progressTrack = Instance.new("Frame")
progressTrack.Size = UDim2.new(1, 0, 0, 28)
progressTrack.Position = UDim2.new(0, 0, 0, 38)
progressTrack.BackgroundColor3 = Color3.fromRGB(45, 35, 115)
progressTrack.ZIndex = 255
progressTrack.Parent = activeView
applyComicStyle(progressTrack, 8, 2)

local progressFill = Instance.new("Frame")
progressFill.Size = UDim2.new(0, 0, 1, 0)
progressFill.BackgroundColor3 = Color3.fromRGB(0, 220, 170)
progressFill.ZIndex = 256
progressFill.Parent = progressTrack
local pfCorner = Instance.new("UICorner")
pfCorner.CornerRadius = UDim.new(0, 8)
pfCorner.Parent = progressFill

local progressLabel = Instance.new("TextLabel")
progressLabel.Size = UDim2.new(1, 0, 1, 0)
progressLabel.BackgroundTransparency = 1
progressLabel.Font = Enum.Font.Bangers
progressLabel.Text = "00:00"
progressLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
progressLabel.TextStrokeTransparency = 0.2
progressLabel.TextSize = 20
progressLabel.ZIndex = 257
progressLabel.Parent = progressTrack

local activeTeamRow = Instance.new("Frame")
activeTeamRow.Size = UDim2.new(1, 0, 0, 140)
activeTeamRow.Position = UDim2.new(0, 0, 0, 82)
activeTeamRow.BackgroundTransparency = 1
activeTeamRow.ZIndex = 255
activeTeamRow.Parent = activeView

local activeRewardsLbl = Instance.new("TextLabel")
activeRewardsLbl.Size = UDim2.new(1, 0, 0, 44)
activeRewardsLbl.Position = UDim2.new(0, 0, 0, 236)
activeRewardsLbl.BackgroundColor3 = Color3.fromRGB(68, 55, 165)
activeRewardsLbl.Font = Enum.Font.FredokaOne
activeRewardsLbl.Text = ""
activeRewardsLbl.TextColor3 = Color3.fromRGB(255, 225, 110)
activeRewardsLbl.TextSize = 20
activeRewardsLbl.ZIndex = 255
activeRewardsLbl.Parent = activeView
applyComicStyle(activeRewardsLbl, 8, 2)

local claimBtn = Instance.new("TextButton")
claimBtn.Size = UDim2.new(0.48, 0, 0, 48)
claimBtn.Position = UDim2.new(0.26, 0, 1, -56)
claimBtn.BackgroundColor3 = Color3.fromRGB(0, 240, 150)
claimBtn.Font = Enum.Font.Bangers
claimBtn.Text = "🎁 RÉCOLTER LES RÉCOMPENSES !"
claimBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
claimBtn.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
claimBtn.TextStrokeTransparency = 0.2
claimBtn.TextSize = 25
claimBtn.Visible = false
claimBtn.ZIndex = 256
claimBtn.Parent = activeView
applyComicStyle(claimBtn, 10, 2.5)

local cancelBtn = Instance.new("TextButton")
cancelBtn.Size = UDim2.new(0.36, 0, 0, 44)
cancelBtn.Position = UDim2.new(0.32, 0, 1, -54)
cancelBtn.BackgroundColor3 = Color3.fromRGB(220, 60, 75)
cancelBtn.Font = Enum.Font.Bangers
cancelBtn.Text = "✖ ANNULER L'EXPÉDITION"
cancelBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
cancelBtn.TextSize = 22
cancelBtn.Visible = false
cancelBtn.ZIndex = 256
cancelBtn.Parent = activeView
applyComicStyle(cancelBtn, 10, 2.5)

-- 4C. État Configuration (Idle)
local setupView = Instance.new("Frame")
setupView.Size = UDim2.new(1, -20, 1, -20)
setupView.Position = UDim2.new(0, 10, 0, 10)
setupView.BackgroundTransparency = 1
setupView.Visible = false
setupView.ZIndex = 254
setupView.Parent = bodyFrame

-- Colonne Gauche (Durée + Équipe sélectionnée + Aperçu Récompenses + Lancer)
local leftCol = Instance.new("ScrollingFrame")
leftCol.Size = UDim2.new(0.43, -6, 1, 0)
leftCol.BackgroundTransparency = 1
leftCol.BorderSizePixel = 0
leftCol.ScrollBarThickness = 4
leftCol.ScrollBarImageColor3 = Color3.fromRGB(0, 235, 255)
leftCol.AutomaticCanvasSize = Enum.AutomaticSize.Y
leftCol.CanvasSize = UDim2.new(0, 0, 0, 0)
leftCol.ScrollingDirection = Enum.ScrollingDirection.Y
leftCol.ZIndex = 255
leftCol.Parent = setupView

local durHeader = Instance.new("TextLabel")
durHeader.Size = UDim2.new(1, 0, 0, 20)
durHeader.BackgroundTransparency = 1
durHeader.Font = Enum.Font.Bangers
durHeader.Text = "1. DURÉE DE MISSION"
durHeader.TextColor3 = Color3.fromRGB(255, 215, 0)
durHeader.TextSize = 20
durHeader.TextXAlignment = Enum.TextXAlignment.Left
durHeader.ZIndex = 256
durHeader.Parent = leftCol

local durBar = Instance.new("Frame")
durBar.Size = UDim2.new(1, 0, 0, 56)
durBar.Position = UDim2.new(0, 0, 0, 22)
durBar.BackgroundTransparency = 1
durBar.ZIndex = 256
durBar.Parent = leftCol

local durationBtns: { [string]: { Btn: TextButton, Stroke: UIStroke? } } = {}
for idx, durDef in ipairs(ExpeditionsConfig.GetDurations()) do
	local dBtn = Instance.new("TextButton")
	dBtn.Size = UDim2.new(0.32, 0, 1, 0)
	dBtn.Position = UDim2.new((idx - 1) * 0.34, 0, 0, 0)
	dBtn.Font = Enum.Font.Bangers
	dBtn.Text = string.format("%s\n%s", durDef.Label, durDef.Name)
	dBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	dBtn.TextSize = 18
	dBtn.TextWrapped = true
	dBtn.ZIndex = 257
	dBtn.Parent = durBar
	CosmicUIJuice.StyleCandyButton(dBtn, "Indigo", nil, nil, 8, 2.2)
	durationBtns[durDef.Id] = { Btn = dBtn, Stroke = dBtn:FindFirstChildOfClass("UIStroke") }
end

local slotsHeader = Instance.new("TextLabel")
slotsHeader.Size = UDim2.new(1, 0, 0, 20)
slotsHeader.Position = UDim2.new(0, 0, 0, 86)
slotsHeader.BackgroundTransparency = 1
slotsHeader.Font = Enum.Font.Bangers
slotsHeader.Text = "2. ÉQUIPAGE DE RÉSONANCE (0/3)"
slotsHeader.TextColor3 = Color3.fromRGB(0, 235, 255)
slotsHeader.TextSize = 20
slotsHeader.TextXAlignment = Enum.TextXAlignment.Left
slotsHeader.ZIndex = 256
slotsHeader.Parent = leftCol

local slotsRow = Instance.new("Frame")
slotsRow.Size = UDim2.new(1, 0, 0, 74)
slotsRow.Position = UDim2.new(0, 0, 0, 108)
slotsRow.BackgroundTransparency = 1
slotsRow.ZIndex = 256
slotsRow.Parent = leftCol

local isTouchExp = CosmicUIJuice.IsTouchDevice()
local autoSelectBtn = Instance.new("TextButton")
autoSelectBtn.Size = UDim2.new(1, -4, 0, isTouchExp and 44 or 34)
autoSelectBtn.Position = UDim2.new(0, 0, 0, 188)
autoSelectBtn.Font = Enum.Font.Bangers
autoSelectBtn.Text = "⭐ AUTO-SÉLECTIONNER LES 3 MEILLEURS"
autoSelectBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
autoSelectBtn.TextSize = 18
autoSelectBtn.ZIndex = 257
autoSelectBtn.Parent = leftCol
CosmicUIJuice.StyleCandyButton(autoSelectBtn, "Gold", nil, nil, 8, 2.5)

local previewY = isTouchExp and 240 or 230
local previewBox = Instance.new("TextLabel")
previewBox.Size = UDim2.new(1, -4, 0, 74)
previewBox.Position = UDim2.new(0, 0, 0, previewY)
previewBox.BackgroundColor3 = Color3.fromRGB(68, 55, 165)
previewBox.Font = Enum.Font.FredokaOne
previewBox.Text = "Sélectionnez 1 à 3 Trous Noirs de réserve"
previewBox.TextColor3 = Color3.fromRGB(255, 255, 255)
previewBox.TextSize = 16
previewBox.TextWrapped = true
previewBox.ZIndex = 256
previewBox.Parent = leftCol
applyComicStyle(previewBox, 8, 2)

local launchBtn = Instance.new("TextButton")
launchBtn.Size = UDim2.new(1, -4, 0, 48)
launchBtn.Position = UDim2.new(0, 0, 0, previewY + 82)
launchBtn.Font = Enum.Font.Bangers
launchBtn.Text = "🚀 LANCER L'EXPÉDITION"
launchBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
launchBtn.TextSize = 25
launchBtn.ZIndex = 257
launchBtn.Parent = leftCol
CosmicUIJuice.StyleCandyButton(launchBtn, "Buy", nil, nil, 10, 2.8)

-- Colonne Droite (Sélecteur manuel de réserve)
local rightCol = Instance.new("Frame")
rightCol.Size = UDim2.new(0.57, -6, 1, 0)
rightCol.Position = UDim2.new(0.43, 6, 0, 0)
rightCol.BackgroundTransparency = 1
rightCol.ZIndex = 255
rightCol.Parent = setupView

local reserveHeader = Instance.new("TextLabel")
reserveHeader.Size = UDim2.new(1, 0, 0, 20)
reserveHeader.BackgroundTransparency = 1
reserveHeader.Font = Enum.Font.Bangers
reserveHeader.Text = "3. RÉSERVE DISPONIBLE (HORS BAIES & EXPÉDITIONS)"
reserveHeader.TextColor3 = Color3.fromRGB(185, 205, 255)
reserveHeader.TextSize = 20
reserveHeader.TextXAlignment = Enum.TextXAlignment.Left
reserveHeader.ZIndex = 256
reserveHeader.Parent = rightCol

local reserveScroll = Instance.new("ScrollingFrame")
reserveScroll.Size = UDim2.new(1, 0, 1, -24)
reserveScroll.Position = UDim2.new(0, 0, 0, 24)
reserveScroll.BackgroundColor3 = Color3.fromRGB(48, 38, 128)
reserveScroll.ScrollBarThickness = 6
reserveScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
reserveScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
reserveScroll.ZIndex = 256
reserveScroll.Parent = rightCol
applyComicStyle(reserveScroll, 8, 2)

local rPad = Instance.new("UIPadding")
rPad.PaddingTop = UDim.new(0, 6)
rPad.PaddingLeft = UDim.new(0, 6)
rPad.PaddingRight = UDim.new(0, 6)
rPad.PaddingBottom = UDim.new(0, 6)
rPad.Parent = reserveScroll

local rGrid = Instance.new("UIGridLayout")
rGrid.CellSize = UDim2.new(0, 98, 0, 96)
rGrid.CellPadding = UDim2.new(0, 6, 0, 6)
rGrid.SortOrder = Enum.SortOrder.LayoutOrder
rGrid.Parent = reserveScroll

-- Helpers d'état
local function getEquippedSet(): { [string]: boolean }
	local set: { [string]: boolean } = {}
	if currentData.EquippedUids then
		for _, u in pairs(currentData.EquippedUids) do
			if typeof(u) == "string" and u ~= "" then
				set[u] = true
			end
		end
	end
	if typeof(currentData.EquippedUid) == "string" and currentData.EquippedUid ~= "" then
		set[currentData.EquippedUid] = true
	end
	return set
end

local function getExpeditionSet(): { [string]: number }
	local set: { [string]: number } = {}
	if currentData.ActiveExpeditions then
		for key, exp in pairs(currentData.ActiveExpeditions) do
			if typeof(exp) == "table" and typeof(exp.BlackHoleUids) == "table" then
				local chId = tonumber(exp.ChamberId) or tonumber(key) or 1
				for _, u in ipairs(exp.BlackHoleUids) do
					if typeof(u) == "string" and u ~= "" then
						set[u] = chId
					end
				end
			end
		end
	end
	return set
end

local function getAvailableReserve(): { any }
	local eqSet = getEquippedSet()
	local expSet = getExpeditionSet()
	local list = {}
	for _, item in ipairs(currentData.Inventory or {}) do
		if not eqSet[item.Uid] and not expSet[item.Uid] then
			table.insert(list, item)
		end
	end
	table.sort(list, function(a, b)
		local sA = ExpeditionsConfig.CalculateItemResonanceScore(a)
		local sB = ExpeditionsConfig.CalculateItemResonanceScore(b)
		if sA ~= sB then
			return sA > sB
		end
		return tostring(a.Uid) < tostring(b.Uid)
	end)
	return list
end

local function getItemsByUids(uids: { string }): { any }
	local byUid: { [string]: any } = {}
	for _, item in ipairs(currentData.Inventory or {}) do
		byUid[item.Uid] = item
	end
	local out = {}
	for _, u in ipairs(uids) do
		if byUid[u] then
			table.insert(out, byUid[u])
		end
	end
	return out
end

local renderModal: () -> ()

local hudPulseScale = Instance.new("UIScale")
hudPulseScale.Scale = 1
hudPulseScale.Parent = expHudBtn

local pulseTween: Tween? = nil
local isPulsingReady = false

local function setHudPulse(active: boolean)
	if active == isPulsingReady then
		return
	end
	isPulsingReady = active
	if pulseTween then
		pulseTween:Cancel()
		pulseTween = nil
	end
	if active then
		hudPulseScale.Scale = 1
		local tween = TweenService:Create(
			hudPulseScale,
			TweenInfo.new(0.55, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
			{ Scale = 1.06 }
		)
		pulseTween = tween
		tween:Play()
	else
		hudPulseScale.Scale = 1
	end
end

local function updateHudButton()
	local curDim = tonumber(currentData.Dimension) or 1
	local curQuest = tonumber(currentData.StoryQuestId) or 1
	local hasAnyExp = currentData.ActiveExpeditions and next(currentData.ActiveExpeditions) ~= nil
	expHudBtn.Visible = (curDim >= 2) or (curQuest >= 12) or (hasAnyExp == true)
	local now = os.time()
	local anyReady = false
	local nearestRem: number? = nil
	if currentData.ActiveExpeditions then
		for _, exp in pairs(currentData.ActiveExpeditions) do
			if typeof(exp) == "table" and exp.EndTime then
				local rem = exp.EndTime - now
				if rem <= 0 then
					anyReady = true
				else
					if not nearestRem or rem < nearestRem then
						nearestRem = rem
					end
				end
			end
		end
	end

	if anyReady then
		CosmicUIJuice.SetCandyButtonPalette(expHudBtn, "Green")
		hudLabel.Text = "🎁 RÉCOLTER !"
		hudLabel.TextColor3 = Color3.fromRGB(255, 255, 160)
		setHudPulse(true)
	elseif nearestRem then
		CosmicUIJuice.SetCandyButtonPalette(expHudBtn, "Cyan")
		hudLabel.Text = "EXP • " .. formatTime(nearestRem)
		hudLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
		setHudPulse(false)
	else
		CosmicUIJuice.SetCandyButtonPalette(expHudBtn, "Purple")
		hudLabel.Text = "EXPÉDITIONS"
		hudLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
		setHudPulse(false)
	end
end

local function renderSetupPreviewAndSlots()
	-- Durées
	for _, durDef in ipairs(ExpeditionsConfig.GetDurations()) do
		local entry = durationBtns[durDef.Id]
		if entry then
			local isSel = (durDef.Id == selectedDurationId)
			CosmicUIJuice.SetCandyButtonPalette(entry.Btn, isSel and "Cyan" or "Indigo")
			if entry.Stroke then
				entry.Stroke.Color = isSel and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(0, 0, 0)
				entry.Stroke.Thickness = isSel and 3 or 2.2
			end
		end
	end

	-- Slots
	for _, c in ipairs(slotsRow:GetChildren()) do
		if c:IsA("GuiObject") then c:Destroy() end
	end
	local items = getItemsByUids(selectedUids)
	slotsHeader.Text = string.format("2. ÉQUIPAGE DE RÉSONANCE (%d/3)", #items)

	for s = 1, 3 do
		local slotFrame = Instance.new("Frame")
		slotFrame.Size = UDim2.new(0.32, 0, 1, 0)
		slotFrame.Position = UDim2.new((s - 1) * 0.34, 0, 0, 0)
		slotFrame.BackgroundColor3 = Color3.fromRGB(72, 58, 175)
		slotFrame.ZIndex = 257
		slotFrame.Parent = slotsRow
		applyComicStyle(slotFrame, 8, 2)

		local item = items[s]
		if item then
			local bhDef = BlackHolesConfig.GetBlackHoleById(item.Id)
			local iconGlow = Instance.new("Frame")
			iconGlow.Size = UDim2.new(0, 48, 0, 48)
			iconGlow.Position = UDim2.new(0.5, -24, 0, 6)
			iconGlow.BackgroundColor3 = (bhDef and (bhDef.AccretionColor or bhDef.RarityColor)) or Color3.fromRGB(160, 200, 255)
			iconGlow.BackgroundTransparency = 0.62
			iconGlow.ZIndex = 257
			iconGlow.Parent = slotFrame
			Instance.new("UICorner", iconGlow).CornerRadius = UDim.new(1, 0)

			local icon = Instance.new("ImageLabel")
			icon.Size = UDim2.new(0, 48, 0, 48)
			icon.Position = UDim2.new(0.5, -24, 0, 6)
			icon.BackgroundTransparency = 1
			icon.ScaleType = Enum.ScaleType.Fit
			icon.Image = CosmicUIJuice.GetBlackHoleIcon(item.Id)
			icon.ZIndex = 258
			icon.Parent = slotFrame

			local lbl = Instance.new("TextLabel")
			lbl.Size = UDim2.new(1, -6, 0, 22)
			lbl.Position = UDim2.new(0, 3, 1, -24)
			lbl.BackgroundTransparency = 1
			lbl.Font = Enum.Font.FredokaOne
			lbl.Text = bhDef and bhDef.Name or item.Id
			lbl.TextColor3 = bhDef and bhDef.RarityColor or Color3.fromRGB(255, 255, 255)
			lbl.TextSize = 18
			lbl.TextTruncate = Enum.TextTruncate.AtEnd
			lbl.ZIndex = 258
			lbl.Parent = slotFrame
		else
			local emptyLbl = Instance.new("TextLabel")
			emptyLbl.Size = UDim2.new(1, 0, 1, 0)
			emptyLbl.BackgroundTransparency = 1
			emptyLbl.Font = Enum.Font.Bangers
			emptyLbl.Text = "+"
			emptyLbl.TextColor3 = Color3.fromRGB(110, 120, 160)
			emptyLbl.TextSize = 28
			emptyLbl.ZIndex = 258
			emptyLbl.Parent = slotFrame
		end
	end

	-- Aperçu récompenses
	if #items > 0 then
		local rw = ExpeditionsConfig.CalculateRewards(currentData.Dimension or 1, selectedDurationId, items)
		local surPct, jackPct = ExpeditionsConfig.CalculateBonusOdds(items)
		local parts = { string.format("+%s 💎 Cristaux", NumberFormatter.Format(rw.PackCrystals)) }
		if rw.QuantumShards > 0 then
			table.insert(parts, string.format("+%s ✨ Éclats", NumberFormatter.Format(rw.QuantumShards)))
		end
		if rw.AntimatterTokens > 0 then
			table.insert(parts, string.format("+%s ⚛️ Jetons", NumberFormatter.Format(rw.AntimatterTokens)))
		end
		previewBox.Text = string.format(
			"Résonance : %.2f (Garantis) • %s\n🎲 Proba RNG : %.0f%% Surcharge (×1.35) • %.0f%% Jackpot (×1.75)",
			rw.ResonanceScore,
			table.concat(parts, " • "),
			surPct,
			jackPct
		)
		previewBox.TextColor3 = Color3.fromRGB(140, 255, 200)
		launchBtn.BackgroundColor3 = Color3.fromRGB(0, 240, 155)
		launchBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
		launchBtn.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
		launchBtn.TextStrokeTransparency = 0.2
	else
		previewBox.Text = "Sélectionnez 1 à 3 Trous Noirs de réserve à droite\nou cliquez sur ⭐ AUTO-SÉLECTIONNER"
		previewBox.TextColor3 = Color3.fromRGB(185, 195, 225)
		launchBtn.BackgroundColor3 = Color3.fromRGB(55, 60, 90)
		launchBtn.TextColor3 = Color3.fromRGB(165, 170, 195)
	end
end

renderModal = function()
	local now = os.time()
	local activeExps = currentData.ActiveExpeditions or {}

	-- Mettre à jour les 4 boutons de Chambres
	for _, chDef in ipairs(ExpeditionsConfig.GetChambers()) do
		local cb = chamberButtons[chDef.Id]
		if cb then
			local isSel = (chDef.Id == selectedChamberId)
			local unlocked, _ = ExpeditionsConfig.IsChamberUnlocked(chDef.Id, currentData)
			local exp = activeExps[tostring(chDef.Id)]

			CosmicUIJuice.SetCandyButtonPalette(cb.Btn, isSel and "Cyan" or "Indigo")
			if cb.Stroke then
				cb.Stroke.Color = isSel and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(0, 0, 0)
				cb.Stroke.Thickness = isSel and 3.5 or 2.5
			end

			if not unlocked then
				cb.Status.Text = "🔒 " .. chDef.UnlockText
				cb.Status.TextColor3 = Color3.fromRGB(255, 115, 115)
			elseif exp then
				local rem = (exp.EndTime or 0) - now
				if rem <= 0 then
					cb.Status.Text = "🎁 RÉCOLTER !"
					cb.Status.TextColor3 = Color3.fromRGB(110, 255, 160)
				else
					cb.Status.Text = "⏱️ " .. formatTime(rem)
					cb.Status.TextColor3 = Color3.fromRGB(0, 235, 255)
				end
			else
				cb.Status.Text = "✅ Prête (0/3)"
				cb.Status.TextColor3 = Color3.fromRGB(190, 210, 240)
			end
		end
	end

	local unlocked, lockReason = ExpeditionsConfig.IsChamberUnlocked(selectedChamberId, currentData)
	local activeExp = activeExps[tostring(selectedChamberId)]

	lockedView.Visible = not unlocked
	activeView.Visible = unlocked and (activeExp ~= nil)
	setupView.Visible = unlocked and (activeExp == nil)

	if not unlocked then
		lockedSub.Text = lockReason
		return
	end

	if activeExp then
		local durDef = ExpeditionsConfig.GetDurationById(activeExp.DurationId)
		local totalDur = durDef and durDef.DurationSeconds or math.max(1, (activeExp.EndTime or 0) - (activeExp.StartTime or 0))
		local rem = math.max(0, (activeExp.EndTime or 0) - now)
		local ratio = math.clamp(1 - (rem / math.max(1, totalDur)), 0, 1)
		local isReady = (rem <= 0)

		activeHeader.Text = isReady and "🎁 EXPÉDITION TERMINÉE — PRÊTE À RÉCOLTER !" or ("🚀 EXPÉDITION EN COURS • " .. (durDef and durDef.Name or ""))
		activeHeader.TextColor3 = isReady and Color3.fromRGB(110, 255, 160) or Color3.fromRGB(0, 235, 255)
		progressFill.Size = UDim2.new(ratio, 0, 1, 0)
		progressFill.BackgroundColor3 = isReady and Color3.fromRGB(0, 245, 150) or Color3.fromRGB(0, 195, 255)
		progressLabel.Text = isReady and "100% — TERMINÉ !" or (formatTime(rem) .. " restantes")

		for _, c in ipairs(activeTeamRow:GetChildren()) do
			if c:IsA("GuiObject") then c:Destroy() end
		end
		local teamItems = getItemsByUids(activeExp.BlackHoleUids or {})
		for idx, item in ipairs(teamItems) do
			local bhDef = BlackHolesConfig.GetBlackHoleById(item.Id)
			local card = Instance.new("Frame")
			card.Size = UDim2.new(0.32, 0, 1, 0)
			card.Position = UDim2.new((idx - 1) * 0.34, 0, 0, 0)
			card.BackgroundColor3 = Color3.fromRGB(72, 58, 175)
			card.ZIndex = 256
			card.Parent = activeTeamRow
			applyComicStyle(card, 10, 2.2)

			local iconGlow = Instance.new("Frame")
			iconGlow.Size = UDim2.new(0, 72, 0, 72)
			iconGlow.Position = UDim2.new(0.5, -36, 0, 8)
			iconGlow.BackgroundColor3 = (bhDef and (bhDef.AccretionColor or bhDef.RarityColor)) or Color3.fromRGB(160, 200, 255)
			iconGlow.BackgroundTransparency = 0.62
			iconGlow.ZIndex = 256
			iconGlow.Parent = card
			Instance.new("UICorner", iconGlow).CornerRadius = UDim.new(1, 0)

			local icon = Instance.new("ImageLabel")
			icon.Size = UDim2.new(0, 72, 0, 72)
			icon.Position = UDim2.new(0.5, -36, 0, 8)
			icon.BackgroundTransparency = 1
			icon.ScaleType = Enum.ScaleType.Fit
			icon.Image = CosmicUIJuice.GetBlackHoleIcon(item.Id)
			icon.ZIndex = 257
			icon.Parent = card

			local nLbl = Instance.new("TextLabel")
			nLbl.Size = UDim2.new(1, -8, 0, 24)
			nLbl.Position = UDim2.new(0, 4, 0, 86)
			nLbl.BackgroundTransparency = 1
			nLbl.Font = Enum.Font.Bangers
			nLbl.Text = bhDef and bhDef.Name or item.Id
			nLbl.TextColor3 = bhDef and bhDef.RarityColor or Color3.fromRGB(255, 255, 255)
			nLbl.TextSize = 20
			nLbl.TextTruncate = Enum.TextTruncate.AtEnd
			nLbl.ZIndex = 257
			nLbl.Parent = card

			local pLbl = Instance.new("TextLabel")
			pLbl.Size = UDim2.new(1, -8, 0, 20)
			pLbl.Position = UDim2.new(0, 4, 0, 112)
			pLbl.BackgroundTransparency = 1
			pLbl.Font = Enum.Font.FredokaOne
			pLbl.Text = string.format("%s • %.0f%%", item.Mutation or "Normal", item.Purity or 75)
			pLbl.TextColor3 = Color3.fromRGB(200, 210, 240)
			pLbl.TextSize = 18
			pLbl.ZIndex = 257
			pLbl.Parent = card
		end

		local effDim = math.max(currentData.Dimension or 1, activeExp.DimensionAtStart or 1)
		local rw = ExpeditionsConfig.CalculateRewards(effDim, activeExp.DurationId, teamItems)
		local parts = { string.format("+%s 💎 Cristaux", NumberFormatter.Format(rw.PackCrystals)) }
		if rw.QuantumShards > 0 then
			table.insert(parts, string.format("+%s ✨ Éclats", NumberFormatter.Format(rw.QuantumShards)))
		end
		if rw.AntimatterTokens > 0 then
			table.insert(parts, string.format("+%s ⚛️ Jetons", NumberFormatter.Format(rw.AntimatterTokens)))
		end
		activeRewardsLbl.Text = "Récompenses estimées : " .. table.concat(parts, "  •  ")

		claimBtn.Visible = isReady
		cancelBtn.Visible = not isReady
		return
	end

	-- État Setup (Idle) : nettoyer sélection invalide
	local avail = getAvailableReserve()
	local availSet: { [string]: boolean } = {}
	for _, it in ipairs(avail) do
		availSet[it.Uid] = true
	end
	local cleanSel: { string } = {}
	for _, u in ipairs(selectedUids) do
		if availSet[u] and #cleanSel < 3 then
			table.insert(cleanSel, u)
		end
	end
	selectedUids = cleanSel

	for _, c in ipairs(reserveScroll:GetChildren()) do
		if c:IsA("GuiObject") then c:Destroy() end
	end

	for orderIdx, item in ipairs(avail) do
		local bhDef = BlackHolesConfig.GetBlackHoleById(item.Id)
		if not bhDef then continue end
		local mutDef = Mutations.GetMutationById(item.Mutation or "Normal")
		local isPicked = table.find(selectedUids, item.Uid) ~= nil

		local tile = Instance.new("TextButton")
		tile.LayoutOrder = orderIdx
		tile.BackgroundColor3 = isPicked and Color3.fromRGB(35, 165, 145) or Color3.fromRGB(68, 54, 165)
		tile.Text = ""
		tile.ZIndex = 257
		tile.Parent = reserveScroll
		applyComicStyle(tile, 8, isPicked and 3 or 1.8)

		local st = tile:FindFirstChildOfClass("UIStroke")
		if st then
			st.Color = isPicked and Color3.fromRGB(0, 255, 180) or bhDef.RarityColor
		end

		local tLbl = Instance.new("TextLabel")
		tLbl.Size = UDim2.new(0, 32, 0, 14)
		tLbl.Position = UDim2.new(0, 4, 0, 4)
		tLbl.BackgroundColor3 = Color3.fromRGB(42, 34, 105)
		tLbl.Font = Enum.Font.Bangers
		tLbl.Text = bhDef.IsApex and "APEX" or ("T" .. tostring(bhDef.Tier))
		tLbl.TextColor3 = bhDef.RarityColor
		tLbl.TextSize = 14
		tLbl.ZIndex = 258
		tLbl.Parent = tile
		applyComicStyle(tLbl, 4, 1)

		if mutDef and mutDef.Badge ~= "" then
			local mLbl = Instance.new("TextLabel")
			mLbl.Size = UDim2.new(0, 22, 0, 14)
			mLbl.Position = UDim2.new(1, -26, 0, 4)
			mLbl.BackgroundTransparency = 1
			mLbl.Font = Enum.Font.FredokaOne
			mLbl.Text = mutDef.Badge
			mLbl.TextSize = 16
			mLbl.ZIndex = 258
			mLbl.Parent = tile
		end

		local imgGlow = Instance.new("Frame")
		imgGlow.Size = UDim2.new(0, 52, 0, 52)
		imgGlow.Position = UDim2.new(0.5, -26, 0, 18)
		imgGlow.BackgroundColor3 = bhDef.AccretionColor or bhDef.RarityColor
		imgGlow.BackgroundTransparency = 0.62
		imgGlow.ZIndex = 257
		imgGlow.Parent = tile
		Instance.new("UICorner", imgGlow).CornerRadius = UDim.new(1, 0)

		local img = Instance.new("ImageLabel")
		img.Size = UDim2.new(0, 52, 0, 52)
		img.Position = UDim2.new(0.5, -26, 0, 18)
		img.BackgroundTransparency = 1
		img.ScaleType = Enum.ScaleType.Fit
		img.Image = CosmicUIJuice.GetBlackHoleIcon(item.Id)
		img.ZIndex = 258
		img.Parent = tile

		local sLbl = Instance.new("TextLabel")
		sLbl.Size = UDim2.new(1, -6, 0, 20)
		sLbl.Position = UDim2.new(0, 3, 1, -22)
		sLbl.BackgroundTransparency = 1
		sLbl.Font = Enum.Font.FredokaOne
		sLbl.Text = string.format("%.1f%%", item.Purity or 75)
		sLbl.TextColor3 = isPicked and Color3.fromRGB(0, 255, 190) or Color3.fromRGB(220, 225, 245)
		sLbl.TextSize = 18
		sLbl.ZIndex = 258
		sLbl.Parent = tile

		tile.MouseButton1Click:Connect(function()
			CosmicSoundService.PlayUIClick()
			local foundIdx = table.find(selectedUids, item.Uid)
			if foundIdx then
				table.remove(selectedUids, foundIdx)
			elseif #selectedUids < 3 then
				table.insert(selectedUids, item.Uid)
			else
				showToast("⚠️ Maximum 3 Trous Noirs par chambre !", Color3.fromRGB(255, 190, 60))
			end
			renderModal()
		end)
	end

	renderSetupPreviewAndSlots()
end

-- Interactions
for chId, cb in pairs(chamberButtons) do
	cb.Btn.MouseButton1Click:Connect(function()
		CosmicSoundService.PlayUIClick()
		selectedChamberId = chId
		renderModal()
	end)
end

for durId, entry in pairs(durationBtns) do
	entry.Btn.MouseButton1Click:Connect(function()
		CosmicSoundService.PlayUIClick()
		selectedDurationId = durId
		renderSetupPreviewAndSlots()
	end)
end

autoSelectBtn.MouseButton1Click:Connect(function()
	CosmicSoundService.PlayUIClick()
	local avail = getAvailableReserve()
	selectedUids = {}
	for i = 1, math.min(3, #avail) do
		table.insert(selectedUids, avail[i].Uid)
	end
	if #selectedUids == 0 then
		showToast("⚠️ Aucun Trou Noir disponible en réserve !", Color3.fromRGB(255, 140, 80))
	end
	renderModal()
end)

launchBtn.MouseButton1Click:Connect(function()
	if isBusy or #selectedUids == 0 then return end
	isBusy = true
	CosmicSoundService.PlayUIClick()
	local callOk, ok, msg = pcall(function()
		return startExpeditionFunction:InvokeServer(selectedChamberId, selectedDurationId, selectedUids)
	end)
	isBusy = false
	if callOk and ok then
		CosmicSoundService.PlayPurchaseSuccess()
		selectedUids = {}
		showToast(tostring(msg or "🚀 Expédition lancée !"), Color3.fromRGB(0, 255, 175))
		renderModal()
		updateHudButton()
	else
		CosmicSoundService.PlayUIError()
		showToast("❌ " .. tostring((callOk and msg) or "Erreur réseau"), Color3.fromRGB(255, 100, 100))
	end
end)

claimBtn.MouseButton1Click:Connect(function()
	if isBusy then return end
	isBusy = true
	CosmicSoundService.PlayUIClick()
	local callOk, ok, res = pcall(function()
		return claimExpeditionFunction:InvokeServer(selectedChamberId)
	end)
	isBusy = false
	if callOk and ok and typeof(res) == "table" then
		local prefix = "🎁 "
		local toastColor = Color3.fromRGB(110, 255, 160)
		if res.BonusTag == "JACKPOT" then
			CosmicSoundService.PlayBassDrop()
			prefix = "💥 JACKPOT ANOMALIE (×1.75) ! "
			toastColor = Color3.fromRGB(255, 215, 0)
		elseif res.BonusTag == "SURCHARGE" then
			CosmicSoundService.PlayPurchaseSuccess()
			prefix = "✨ SURCHARGE COSMIQUE (×1.35) ! "
			toastColor = Color3.fromRGB(170, 120, 255)
		else
			CosmicSoundService.PlayPurchaseSuccess()
		end
		local msg = string.format("%s+%s 💎", prefix, NumberFormatter.Format(res.PackCrystals or 0))
		if (res.QuantumShards or 0) > 0 then
			msg ..= string.format(" • +%s ✨", NumberFormatter.Format(res.QuantumShards))
		end
		if (res.AntimatterTokens or 0) > 0 then
			msg ..= string.format(" • +%s ⚛️", NumberFormatter.Format(res.AntimatterTokens))
		end
		showToast(msg, toastColor)
		renderModal()
		updateHudButton()
	else
		CosmicSoundService.PlayUIError()
		showToast("❌ " .. tostring((callOk and res) or "Erreur réseau"), Color3.fromRGB(255, 100, 100))
	end
end)

cancelBtn.MouseButton1Click:Connect(function()
	if isBusy then return end
	isBusy = true
	CosmicSoundService.PlayUIClick()
	local callOk, ok, msg = pcall(function()
		return cancelExpeditionFunction:InvokeServer(selectedChamberId)
	end)
	isBusy = false
	if callOk and ok then
		showToast(tostring(msg or "Expédition annulée"), Color3.fromRGB(255, 200, 90))
		renderModal()
		updateHudButton()
	else
		CosmicSoundService.PlayUIError()
		showToast("❌ " .. tostring((callOk and msg) or "Erreur réseau"), Color3.fromRGB(255, 100, 100))
	end
end)

local function openExpeditionsModal()
	CosmicSoundService.PlayUIClick()
	CosmicUIJuice.AnimateModalOpen(overlay, modal, 0.35)
	renderModal()
end

closeBtn.MouseButton1Click:Connect(function()
	CosmicSoundService.PlayUIClick()
	CosmicUIJuice.AnimateModalClose(overlay, modal)
end)

expHudBtn.MouseButton1Click:Connect(function()
	if overlay.Visible then
		CosmicSoundService.PlayUIClick()
		CosmicUIJuice.AnimateModalClose(overlay, modal)
	else
		openExpeditionsModal()
	end
end)

ProximityPromptService.PromptTriggered:Connect(function(prompt: ProximityPrompt, playerWhoTriggered: Player)
	if playerWhoTriggered ~= LocalPlayer then return end
	if prompt:GetAttribute("OpenModal") == "Expeditions" then
		openExpeditionsModal()
	end
end)

dataSyncEvent.OnClientEvent:Connect(function(newData: any)
	if typeof(newData) == "table" then
		currentData = newData
		updateHudButton()
		if overlay.Visible then
			renderModal()
		end
	end
end)

task.spawn(function()
	local ok, initial = pcall(function()
		return getPlayerDataFunction:InvokeServer()
	end)
	if ok and typeof(initial) == "table" then
		currentData = initial
		updateHudButton()
	end
end)

-- Boucle 1s pour mettre à jour les comptes à rebours en direct (HUD + Modale ouverte)
task.spawn(function()
	while true do
		task.wait(1)
		updateHudButton()
		if overlay.Visible and currentData.ActiveExpeditions and currentData.ActiveExpeditions[tostring(selectedChamberId)] then
			renderModal()
		end
	end
end)
