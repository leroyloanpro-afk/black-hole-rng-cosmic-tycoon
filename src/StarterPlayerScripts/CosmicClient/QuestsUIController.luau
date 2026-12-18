--!strict
-- QuestsUIController.luau : Interface du Système de Quêtes Narratives, Contrats Dynamiques et Lore (A.R.C.H.I.V.E.)
local ENABLE_QUESTS_SYSTEM = true
if not ENABLE_QUESTS_SYSTEM then
	return
end

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")

local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")

local CosmicConfig = ReplicatedStorage:WaitForChild("CosmicConfig")
local QuestsLoreConfig = require(CosmicConfig:WaitForChild("QuestsLoreConfig"))
local NumberFormatter = require(CosmicConfig:WaitForChild("NumberFormatter"))
local CosmicSoundService = require(script.Parent:WaitForChild("CosmicSoundService"))
local CosmicUIJuice = require(script.Parent:WaitForChild("CosmicUIJuice"))

local CosmicNetwork = ReplicatedStorage:WaitForChild("CosmicNetwork")
local dataSyncEvent = CosmicNetwork:WaitForChild("DataSyncEvent") :: RemoteEvent
local claimStoryQuestRewardFunction = CosmicNetwork:WaitForChild("ClaimStoryQuestRewardFunction") :: RemoteFunction
local claimContractRewardFunction = CosmicNetwork:WaitForChild("ClaimContractRewardFunction") :: RemoteFunction
local requestQuestDialogueFunction = CosmicNetwork:WaitForChild("RequestQuestDialogueFunction") :: RemoteFunction

local function applyComicStyle(guiObj: GuiObject, cornerRadius: number, strokeThickness: number, strokeColor: Color3?)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, cornerRadius)
	corner.Parent = guiObj

	local stroke = Instance.new("UIStroke")
	stroke.Thickness = strokeThickness
	stroke.Color = strokeColor or Color3.fromRGB(0, 0, 0)
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = guiObj
end

-- État local du joueur
local storyQuestId = 1
local storyQuestProgress = 0
local completedStoryQuests: { [string]: boolean } = {}
local activeContracts: { any } = {}
local unlockedLore: { [string]: boolean } = { ["1"] = true }
local currentDimension = 1
local playerDPS = 10 -- Pour estimer les récompenses en temps réel
local isModalOpen = false
local currentTab = "Quests" -- "Quests" ou "Lore"
local selectedLoreDim = 1
local updateUI: () -> ()

local screenGui = PlayerGui:WaitForChild("CosmicHUD") :: ScreenGui

-- 1. Bouton / Widget de suivi sur le HUD (Rail Gauche 2x3 — Col 1, Row 1)
local questsHudBtn = Instance.new("TextButton")
questsHudBtn.Name = "QuestsHUDButton"
questsHudBtn.AnchorPoint = Vector2.new(0, 0)
questsHudBtn.Size = UDim2.new(0, 78, 0, 78)
questsHudBtn.Position = UDim2.new(0, 102, 0, 328)
questsHudBtn.AutoButtonColor = false
questsHudBtn.Text = ""
questsHudBtn.ZIndex = 5
questsHudBtn.Visible = LocalPlayer:GetAttribute("IsInCinematic") ~= true
questsHudBtn.Parent = screenGui
local questsHudLabel = CosmicUIJuice.StyleCandyTileButton(questsHudBtn, "rbxassetid://91671073937419", "QUÊTES", "Pink", 38)

CosmicUIJuice.OnViewportChanged(function()
	local m = CosmicUIJuice.GetHudLayoutMetrics(screenGui)
	questsHudBtn.Size = UDim2.new(0, m.TileSize, 0, m.TileSize)
	questsHudBtn.Position = UDim2.new(0, m.LeftX + m.TileSize + m.TileGap, 0, m.LeftBaseY + m.TileSize + m.TileGap)
end)

LocalPlayer:GetAttributeChangedSignal("IsInCinematic"):Connect(function()
	questsHudBtn.Visible = LocalPlayer:GetAttribute("IsInCinematic") ~= true
end)

local questNotifBadge = Instance.new("TextLabel")
questNotifBadge.Name = "QuestNotifBadge"
questNotifBadge.Size = UDim2.new(0, 22, 0, 22)
questNotifBadge.Position = UDim2.new(1, -10, 0, -6)
questNotifBadge.BackgroundColor3 = Color3.fromRGB(255, 200, 0)
questNotifBadge.Font = Enum.Font.Bangers
questNotifBadge.Text = "!"
questNotifBadge.TextColor3 = Color3.fromRGB(255, 255, 255)
questNotifBadge.TextSize = 16
questNotifBadge.Visible = false
questNotifBadge.ZIndex = 8
questNotifBadge.Parent = questsHudBtn
applyComicStyle(questNotifBadge, 11, 2)

local hudQuestTitle = Instance.new("TextLabel")
hudQuestTitle.Visible = false
hudQuestTitle.Parent = questsHudBtn

local hudProgressBarBg = Instance.new("Frame")
hudProgressBarBg.Size = UDim2.new(1, -12, 0, 10)
hudProgressBarBg.Position = UDim2.new(0, 6, 1, -34)
hudProgressBarBg.BackgroundColor3 = Color3.fromRGB(50, 12, 35)
hudProgressBarBg.ZIndex = 7
hudProgressBarBg.Parent = questsHudBtn
applyComicStyle(hudProgressBarBg, 5, 1.5)

local hudProgressBarFill = Instance.new("Frame")
hudProgressBarFill.Size = UDim2.new(0, 0, 1, 0)
hudProgressBarFill.BackgroundColor3 = Color3.fromRGB(255, 220, 60)
hudProgressBarFill.BorderSizePixel = 0
hudProgressBarFill.ZIndex = 8
hudProgressBarFill.Parent = hudProgressBarBg
local hudFillCorner = Instance.new("UICorner")
hudFillCorner.CornerRadius = UDim.new(0, 5)
hudFillCorner.Parent = hudProgressBarFill

local hudProgressText = Instance.new("TextLabel")
hudProgressText.Size = UDim2.new(1, 0, 1, 0)
hudProgressText.BackgroundTransparency = 1
hudProgressText.Font = Enum.Font.Bangers
hudProgressText.Text = "0/0"
hudProgressText.TextColor3 = Color3.fromRGB(255, 255, 255)
hudProgressText.TextSize = 10
hudProgressText.ZIndex = 9
hudProgressText.Parent = hudProgressBarBg
CosmicUIJuice.ApplyResponsiveText(hudProgressText, 8, 11)

-- 2. Modal Overlay Plein Écran
local modalOverlay = Instance.new("Frame")
modalOverlay.Name = "QuestsModalOverlay"
modalOverlay.Size = UDim2.new(1, 0, 1, 0)
modalOverlay.Position = UDim2.new(0, 0, 0, 0)
modalOverlay.BackgroundColor3 = Color3.fromRGB(6, 3, 14)
modalOverlay.BackgroundTransparency = 0.35
modalOverlay.Visible = false
modalOverlay.ZIndex = 250
modalOverlay.Parent = screenGui

local modal = Instance.new("Frame")
modal.Name = "QuestsModal"
modal.AnchorPoint = Vector2.new(0.5, 0.5)
modal.Size = UDim2.new(0.88, 0, 0.88, 0)
modal.Position = UDim2.new(0.5, 0, 0.5, 0)
modal.ZIndex = 252
modal.Parent = modalOverlay
CosmicUIJuice.StyleModalShell(modal, Color3.fromRGB(245, 70, 165), "Pink")

local sizeConstraint = Instance.new("UISizeConstraint", modal)
sizeConstraint.MaxSize = Vector2.new(1280, 760)
sizeConstraint.MinSize = Vector2.new(700, 460)
CosmicUIJuice.OnViewportChanged(function()
	CosmicUIJuice.ClampModalSize(sizeConstraint, CosmicUIJuice.GetLogicalViewport(screenGui), 700, 460)
end)

-- Header : Titre + Bouton Fermer
local headerTitle = Instance.new("TextLabel")
headerTitle.Size = UDim2.new(1, -76, 0, 36)
headerTitle.Position = UDim2.new(0, 18, 0, 12)
headerTitle.BackgroundTransparency = 1
headerTitle.Font = Enum.Font.Bangers
headerTitle.Text = "🤖 A.R.C.H.I.V.E. // TRANSMISSIONS & SAVOIR"
headerTitle.TextColor3 = Color3.fromRGB(255, 255, 255)
headerTitle.TextSize = 32
headerTitle.TextXAlignment = Enum.TextXAlignment.Left
headerTitle.ZIndex = 253
headerTitle.Parent = modal
do
	local hStroke = Instance.new("UIStroke")
	hStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
	hStroke.Color = Color3.fromRGB(0, 0, 0)
	hStroke.Thickness = 2.4
	hStroke.Parent = headerTitle
end
CosmicUIJuice.ApplyResponsiveText(headerTitle, 16, 32)

local closeBtn = Instance.new("TextButton")
closeBtn.Size = CosmicUIJuice.IsTouchDevice() and UDim2.new(0, 44, 0, 44) or UDim2.new(0, 42, 0, 36)
closeBtn.Position = UDim2.new(1, -54, 0, 12)
closeBtn.Font = Enum.Font.Bangers
closeBtn.Text = "X"
closeBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
closeBtn.TextSize = 28
closeBtn.ZIndex = 254
closeBtn.Parent = modal
CosmicUIJuice.StyleCandyButton(closeBtn, "Red", nil, nil, 10, 2.8)

-- Onglets en haut
local tabContainer = Instance.new("Frame")
tabContainer.Size = UDim2.new(1, -36, 0, 38)
tabContainer.Position = UDim2.new(0, 18, 0, 50)
tabContainer.BackgroundTransparency = 1
tabContainer.ZIndex = 253
tabContainer.Parent = modal

local tabQuestsBtn = Instance.new("TextButton")
tabQuestsBtn.Size = UDim2.new(0.5, -6, 1, 0)
tabQuestsBtn.Position = UDim2.new(0, 0, 0, 0)
tabQuestsBtn.Font = Enum.Font.Bangers
tabQuestsBtn.Text = "🎯 QUÊTES & CONTRATS ACTIFS"
tabQuestsBtn.TextColor3 = Color3.fromRGB(255, 250, 150)
tabQuestsBtn.TextSize = 22
tabQuestsBtn.ZIndex = 254
tabQuestsBtn.Parent = tabContainer
CosmicUIJuice.StyleCandyButton(tabQuestsBtn, "Cyan", nil, nil, 10, 3.0)
CosmicUIJuice.ApplyResponsiveText(tabQuestsBtn, 12, 22)

local tabLoreBtn = Instance.new("TextButton")
tabLoreBtn.Size = UDim2.new(0.5, -6, 1, 0)
tabLoreBtn.Position = UDim2.new(0.5, 6, 0, 0)
tabLoreBtn.Font = Enum.Font.Bangers
tabLoreBtn.Text = "📖 ARCHIVES DU LORE (15 STRATES)"
tabLoreBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
tabLoreBtn.TextSize = 22
tabLoreBtn.ZIndex = 254
tabLoreBtn.Parent = tabContainer
CosmicUIJuice.StyleCandyButton(tabLoreBtn, "Violet", nil, nil, 10, 2.6)
CosmicUIJuice.ApplyResponsiveText(tabLoreBtn, 12, 22)

-- Conteneurs des Onglets
local questsTabContent = Instance.new("Frame")
questsTabContent.Size = UDim2.new(1, -36, 1, -100)
questsTabContent.Position = UDim2.new(0, 18, 0, 92)
questsTabContent.BackgroundTransparency = 1
questsTabContent.ZIndex = 253
questsTabContent.Parent = modal

local loreTabContent = Instance.new("Frame")
loreTabContent.Size = UDim2.new(1, -36, 1, -100)
loreTabContent.Position = UDim2.new(0, 18, 0, 92)
loreTabContent.BackgroundTransparency = 1
loreTabContent.Visible = false
loreTabContent.ZIndex = 253
loreTabContent.Parent = modal

--------------------------------------------------------------------------------
-- ONGLET 1 : QUÊTES NARRATIVES & CONTRATS
--------------------------------------------------------------------------------

-- 1.1 Carte Quête d'Histoire Active (Haut de l'onglet 1)
local storyQuestCard = CosmicUIJuice.CreateCandyBanner(questsTabContent, UDim2.new(1, 0, 0.48, 0), UDim2.new(0, 0, 0, 0), "DarkCandy", nil, nil, 14, 3.0)
storyQuestCard.ZIndex = 254

local function addLabelStroke(lbl: TextLabel, thick: number?)
	local s = Instance.new("UIStroke")
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
	s.Color = Color3.fromRGB(0, 0, 0)
	s.Thickness = thick or 2.0
	s.Parent = lbl
end

local storySpeaker = Instance.new("TextLabel")
storySpeaker.Size = UDim2.new(1, -20, 0, 24)
storySpeaker.Position = UDim2.new(0, 10, 0, 6)
storySpeaker.BackgroundTransparency = 1
storySpeaker.Font = Enum.Font.Bangers
storySpeaker.Text = "🤖 A.R.C.H.I.V.E. // JOURNAL D'ÉVEIL"
storySpeaker.TextColor3 = Color3.fromRGB(80, 235, 255)
storySpeaker.TextSize = 23
storySpeaker.TextXAlignment = Enum.TextXAlignment.Left
storySpeaker.ZIndex = 255
storySpeaker.Parent = storyQuestCard
addLabelStroke(storySpeaker, 2.2)

local storyDialogue = Instance.new("TextLabel")
storyDialogue.Size = UDim2.new(1, -20, 0, 44)
storyDialogue.Position = UDim2.new(0, 10, 0, 30)
storyDialogue.BackgroundTransparency = 1
storyDialogue.Font = Enum.Font.FredokaOne
storyDialogue.Text = "\"Initialisation...\""
storyDialogue.TextColor3 = Color3.fromRGB(240, 245, 255)
storyDialogue.TextSize = 18
storyDialogue.TextWrapped = true
storyDialogue.TextXAlignment = Enum.TextXAlignment.Left
storyDialogue.TextYAlignment = Enum.TextYAlignment.Top
storyDialogue.ZIndex = 255
storyDialogue.Parent = storyQuestCard
addLabelStroke(storyDialogue, 1.8)

local storyTitle = Instance.new("TextLabel")
storyTitle.Size = UDim2.new(0.68, 0, 0, 24)
storyTitle.Position = UDim2.new(0, 10, 0, 74)
storyTitle.BackgroundTransparency = 1
storyTitle.Font = Enum.Font.Bangers
storyTitle.Text = "Objectif : Chargement..."
storyTitle.TextColor3 = Color3.fromRGB(255, 225, 60)
storyTitle.TextSize = 22
storyTitle.TextXAlignment = Enum.TextXAlignment.Left
storyTitle.ZIndex = 255
storyTitle.Parent = storyQuestCard
addLabelStroke(storyTitle, 2.2)

-- Barre de progression Quête
local storyProgressBg = Instance.new("Frame")
storyProgressBg.Size = UDim2.new(0.68, 0, 0, 22)
storyProgressBg.Position = UDim2.new(0, 10, 0, 96)
storyProgressBg.BackgroundColor3 = Color3.fromRGB(38, 28, 58)
storyProgressBg.ZIndex = 255
storyProgressBg.Parent = storyQuestCard
applyComicStyle(storyProgressBg, 6, 1)

local storyProgressFill = Instance.new("Frame")
storyProgressFill.Size = UDim2.new(0, 0, 1, 0)
storyProgressFill.BackgroundColor3 = Color3.fromRGB(0, 215, 255)
storyProgressFill.BorderSizePixel = 0
storyProgressFill.ZIndex = 256
storyProgressFill.Parent = storyProgressBg
local sFillCorner = Instance.new("UICorner")
sFillCorner.CornerRadius = UDim.new(0, 6)
sFillCorner.Parent = storyProgressFill

local storyProgressLabel = Instance.new("TextLabel")
storyProgressLabel.Size = UDim2.new(1, 0, 1, 0)
storyProgressLabel.BackgroundTransparency = 1
storyProgressLabel.Font = Enum.Font.Bangers
storyProgressLabel.Text = "0 / 0"
storyProgressLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
storyProgressLabel.TextSize = 20
storyProgressLabel.ZIndex = 257
storyProgressLabel.Parent = storyProgressBg
addLabelStroke(storyProgressLabel, 2.0)

-- Récompenses Quête d'Histoire (bas gauche)
local storyRewardsLabel = Instance.new("TextLabel")
storyRewardsLabel.Size = UDim2.new(0.66, 0, 0, 32)
storyRewardsLabel.Position = UDim2.new(0, 10, 1, -36)
storyRewardsLabel.BackgroundTransparency = 1
storyRewardsLabel.Font = Enum.Font.FredokaOne
storyRewardsLabel.Text = "Récompenses : +$0 Cash"
storyRewardsLabel.TextColor3 = Color3.fromRGB(130, 255, 165)
storyRewardsLabel.TextSize = 18
storyRewardsLabel.TextWrapped = true
storyRewardsLabel.TextXAlignment = Enum.TextXAlignment.Left
storyRewardsLabel.ZIndex = 255
storyRewardsLabel.Parent = storyQuestCard
addLabelStroke(storyRewardsLabel, 1.8)

-- Bouton de Réclamation Quête d'Histoire (Action XL primaire)
local storyClaimBtn = Instance.new("TextButton")
storyClaimBtn.Size = UDim2.new(0.28, 0, 0, 44)
storyClaimBtn.Position = UDim2.new(0.70, 0, 1, -86)
storyClaimBtn.Font = Enum.Font.Bangers
storyClaimBtn.Text = "⏳ EN COURS"
storyClaimBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
storyClaimBtn.TextSize = 20
storyClaimBtn.ZIndex = 256
storyClaimBtn.Parent = storyQuestCard
CosmicUIJuice.StyleCandyButton(storyClaimBtn, "Slate", nil, nil, 10, 2.5)

-- Bouton Rejouer la Transmission Cinématique (Outil secondaire compact)
local replayDialogueBtn = Instance.new("TextButton")
replayDialogueBtn.Size = UDim2.new(0.28, 0, 0, 28)
replayDialogueBtn.Position = UDim2.new(0.70, 0, 1, -36)
replayDialogueBtn.Font = Enum.Font.Bangers
replayDialogueBtn.Text = "🎬 TRANSMISSION"
replayDialogueBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
replayDialogueBtn.TextSize = 16
replayDialogueBtn.ZIndex = 256
replayDialogueBtn.Parent = storyQuestCard
CosmicUIJuice.StyleCandyButton(replayDialogueBtn, "Cyan", nil, nil, 8, 2.0)

replayDialogueBtn.MouseButton1Click:Connect(function()
	CosmicSoundService.PlayUIClick()
	if isModalOpen then
		isModalOpen = false
		modalOverlay.Visible = false
	end
	requestQuestDialogueFunction:InvokeServer()
end)

-- 1.2 Section Contrats Dynamiques (Bas de l'onglet 1)
local contractsHeader = Instance.new("TextLabel")
contractsHeader.Size = UDim2.new(1, 0, 0, 24)
contractsHeader.Position = UDim2.new(0, 0, 0.50, 4)
contractsHeader.BackgroundTransparency = 1
contractsHeader.Font = Enum.Font.Bangers
contractsHeader.Text = "⚡ CONTRATS DYNAMIQUES DE DÉCONTAMINATION (3 SLOTS)"
contractsHeader.TextColor3 = Color3.fromRGB(255, 180, 0)
contractsHeader.TextSize = 20
contractsHeader.TextXAlignment = Enum.TextXAlignment.Left
contractsHeader.ZIndex = 254
contractsHeader.Parent = questsTabContent

local contractsContainer = Instance.new("ScrollingFrame")
contractsContainer.Size = UDim2.new(1, 0, 0.45, 0)
contractsContainer.Position = UDim2.new(0, 0, 0.55, 0)
contractsContainer.BackgroundTransparency = 1
contractsContainer.BorderSizePixel = 0
contractsContainer.ScrollBarThickness = 5
contractsContainer.ScrollBarImageColor3 = Color3.fromRGB(255, 180, 0)
contractsContainer.AutomaticCanvasSize = Enum.AutomaticSize.Y
contractsContainer.CanvasSize = UDim2.new(0, 0, 0, 0)
contractsContainer.ScrollingDirection = Enum.ScrollingDirection.Y
contractsContainer.ZIndex = 254
contractsContainer.Parent = questsTabContent

local useVerticalContracts = CosmicUIJuice.IsTouchDevice() or (CosmicUIJuice.GetLogicalViewport(screenGui).X < 1100)
local contractsLayout = Instance.new("UIListLayout")
contractsLayout.FillDirection = useVerticalContracts and Enum.FillDirection.Vertical or Enum.FillDirection.Horizontal
contractsLayout.HorizontalAlignment = useVerticalContracts and Enum.HorizontalAlignment.Left or Enum.HorizontalAlignment.Center
contractsLayout.VerticalAlignment = Enum.VerticalAlignment.Top
contractsLayout.Padding = UDim.new(0, 10)
contractsLayout.Parent = contractsContainer

local contractCards: { [number]: { Frame: Frame, Title: TextLabel, Desc: TextLabel, ProgressFill: Frame, ProgressText: TextLabel, Rewards: TextLabel, ClaimBtn: TextButton } } = {}

for slot = 1, 3 do
	local card = CosmicUIJuice.CreateCandyBanner(contractsContainer, useVerticalContracts and UDim2.new(1, -10, 0, 158) or UDim2.new(0.32, 0, 0, 164), nil, "DarkCandy", nil, nil, 12, 2.8)
	card.Name = "ContractCard_" .. slot
	card.ZIndex = 255

	local cTitle = Instance.new("TextLabel")
	cTitle.Size = UDim2.new(1, -12, 0, 24)
	cTitle.Position = UDim2.new(0, 6, 0, 6)
	cTitle.BackgroundTransparency = 1
	cTitle.Font = Enum.Font.Bangers
	cTitle.Text = "Contrat #" .. slot
	cTitle.TextColor3 = Color3.fromRGB(90, 235, 255)
	cTitle.TextSize = 22
	cTitle.TextTruncate = Enum.TextTruncate.AtEnd
	cTitle.ZIndex = 256
	cTitle.Parent = card
	addLabelStroke(cTitle, 2.0)

	local cDesc = Instance.new("TextLabel")
	cDesc.Size = UDim2.new(1, -12, 0, 34)
	cDesc.Position = UDim2.new(0, 6, 0, 30)
	cDesc.BackgroundTransparency = 1
	cDesc.Font = Enum.Font.FredokaOne
	cDesc.Text = "Chargement..."
	cDesc.TextColor3 = Color3.fromRGB(240, 245, 255)
	cDesc.TextSize = 17
	cDesc.TextWrapped = true
	cDesc.TextYAlignment = Enum.TextYAlignment.Top
	cDesc.ZIndex = 256
	cDesc.Parent = card
	addLabelStroke(cDesc, 1.6)

	local cProgBg = Instance.new("Frame")
	cProgBg.Size = UDim2.new(1, -12, 0, 20)
	cProgBg.Position = UDim2.new(0, 6, 0, 66)
	cProgBg.BackgroundColor3 = Color3.fromRGB(26, 18, 52)
	cProgBg.ZIndex = 256
	cProgBg.Parent = card
	applyComicStyle(cProgBg, 6, 1.5)

	local cProgFill = Instance.new("Frame")
	cProgFill.Size = UDim2.new(0, 0, 1, 0)
	cProgFill.BackgroundColor3 = Color3.fromRGB(0, 215, 255)
	cProgFill.BorderSizePixel = 0
	cProgFill.ZIndex = 257
	cProgFill.Parent = cProgBg
	local cFillCor = Instance.new("UICorner")
	cFillCor.CornerRadius = UDim.new(0, 6)
	cFillCor.Parent = cProgFill

	local cProgText = Instance.new("TextLabel")
	cProgText.Size = UDim2.new(1, 0, 1, 0)
	cProgText.BackgroundTransparency = 1
	cProgText.Font = Enum.Font.Bangers
	cProgText.Text = "0/0"
	cProgText.TextColor3 = Color3.fromRGB(255, 255, 255)
	cProgText.TextSize = 18
	addLabelStroke(cProgText, 1.8)
	cProgText.ZIndex = 258
	cProgText.Parent = cProgBg

	local cRewards = Instance.new("TextLabel")
	cRewards.Size = UDim2.new(1, -12, 0, 24)
	cRewards.Position = UDim2.new(0, 6, 0, 90)
	cRewards.BackgroundTransparency = 1
	cRewards.Font = Enum.Font.Bangers
	cRewards.Text = "+$0"
	cRewards.TextColor3 = Color3.fromRGB(140, 255, 165)
	cRewards.TextSize = 18
	cRewards.ZIndex = 256
	cRewards.Parent = card
	addLabelStroke(cRewards, 1.8)

	local cClaimBtn = Instance.new("TextButton")
	cClaimBtn.Size = UDim2.new(1, -12, 0, 34)
	cClaimBtn.Position = UDim2.new(0, 6, 1, -40)
	cClaimBtn.Font = Enum.Font.Bangers
	cClaimBtn.Text = "EN COURS"
	cClaimBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	cClaimBtn.TextSize = 20
	cClaimBtn.ZIndex = 257
	cClaimBtn.Parent = card
	CosmicUIJuice.StyleCandyButton(cClaimBtn, "Slate", nil, nil, 8, 2.2)

	contractCards[slot] = {
		Frame = card,
		Title = cTitle,
		Desc = cDesc,
		ProgressFill = cProgFill,
		ProgressText = cProgText,
		Rewards = cRewards,
		ClaimBtn = cClaimBtn,
	}

	cClaimBtn.MouseButton1Click:Connect(function()
		CosmicSoundService.PlayUIClick()
		local c = activeContracts[slot]
		if not c or (c.Progress or 0) < (c.Target or 10) then
			cClaimBtn.Text = "⏳ EN COURS"
			task.delay(1, function()
				if updateUI then updateUI() end
			end)
			return
		end

		cClaimBtn.Text = "⏳..."
		local success, msg = claimContractRewardFunction:InvokeServer(slot)
		if success then
			CosmicSoundService.PlayCashRegister()
			cClaimBtn.Text = "✅ VALIDÉ !"
		else
			cClaimBtn.Text = "❌ " .. tostring(msg or "Erreur")
			task.delay(1.5, function()
				if updateUI then updateUI() end
			end)
		end
	end)
end

--------------------------------------------------------------------------------
-- ONGLET 2 : ARCHIVES DU LORE (15 STRATES)
--------------------------------------------------------------------------------

local loreListScroll = Instance.new("ScrollingFrame")
loreListScroll.Size = UDim2.new(0.35, -6, 1, 0)
loreListScroll.Position = UDim2.new(0, 0, 0, 0)
loreListScroll.BackgroundColor3 = Color3.fromRGB(52, 42, 130)
loreListScroll.BackgroundTransparency = 0.2
loreListScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
loreListScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
loreListScroll.ScrollBarThickness = 6
loreListScroll.ScrollBarImageColor3 = Color3.fromRGB(0, 200, 255)
loreListScroll.ZIndex = 254
loreListScroll.Parent = loreTabContent
applyComicStyle(loreListScroll, 10, 2.2)

local loreListLayout = Instance.new("UIListLayout")
loreListLayout.FillDirection = Enum.FillDirection.Vertical
loreListLayout.SortOrder = Enum.SortOrder.LayoutOrder
loreListLayout.Padding = UDim.new(0, 6)
loreListLayout.Parent = loreListScroll

local loreDetailCard = Instance.new("Frame")
loreDetailCard.Size = UDim2.new(0.65, -6, 1, 0)
loreDetailCard.Position = UDim2.new(0.35, 6, 0, 0)
loreDetailCard.BackgroundColor3 = Color3.fromRGB(68, 52, 165)
loreDetailCard.ZIndex = 254
loreDetailCard.Parent = loreTabContent
applyComicStyle(loreDetailCard, 12, 2.5)

local loreDetailStroke = loreDetailCard:FindFirstChildOfClass("UIStroke")
if loreDetailStroke then loreDetailStroke.Color = Color3.fromRGB(0, 200, 255) end

local loreDetailTitle = Instance.new("TextLabel")
loreDetailTitle.Size = UDim2.new(1, -24, 0, 26)
loreDetailTitle.Position = UDim2.new(0, 12, 0, 10)
loreDetailTitle.BackgroundTransparency = 1
loreDetailTitle.Font = Enum.Font.Bangers
loreDetailTitle.Text = "Strate I : ..."
loreDetailTitle.TextColor3 = Color3.fromRGB(255, 255, 255)
loreDetailTitle.TextSize = 25
loreDetailTitle.TextXAlignment = Enum.TextXAlignment.Left
loreDetailTitle.ZIndex = 255
loreDetailTitle.Parent = loreDetailCard

local loreDetailSubtitle = Instance.new("TextLabel")
loreDetailSubtitle.Size = UDim2.new(1, -24, 0, 18)
loreDetailSubtitle.Position = UDim2.new(0, 12, 0, 36)
loreDetailSubtitle.BackgroundTransparency = 1
loreDetailSubtitle.Font = Enum.Font.SourceSansItalic
loreDetailSubtitle.Text = "« ... »"
loreDetailSubtitle.TextColor3 = Color3.fromRGB(0, 230, 255)
loreDetailSubtitle.TextSize = 18
loreDetailSubtitle.TextXAlignment = Enum.TextXAlignment.Left
loreDetailSubtitle.ZIndex = 255
loreDetailSubtitle.Parent = loreDetailCard

local loreDetailSpeaker = Instance.new("TextLabel")
loreDetailSpeaker.Size = UDim2.new(1, -24, 0, 16)
loreDetailSpeaker.Position = UDim2.new(0, 12, 0, 56)
loreDetailSpeaker.BackgroundTransparency = 1
loreDetailSpeaker.Font = Enum.Font.Bangers
loreDetailSpeaker.Text = "A.R.C.H.I.V.E. // ..."
loreDetailSpeaker.TextColor3 = Color3.fromRGB(255, 215, 0)
loreDetailSpeaker.TextSize = 16
loreDetailSpeaker.TextXAlignment = Enum.TextXAlignment.Left
loreDetailSpeaker.ZIndex = 255
loreDetailSpeaker.Parent = loreDetailCard

local loreDetailTextScroll = Instance.new("ScrollingFrame")
loreDetailTextScroll.Size = UDim2.new(1, -24, 1, -120)
loreDetailTextScroll.Position = UDim2.new(0, 12, 0, 78)
loreDetailTextScroll.BackgroundTransparency = 1
loreDetailTextScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
loreDetailTextScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
loreDetailTextScroll.ScrollBarThickness = 4
loreDetailTextScroll.ScrollBarImageColor3 = Color3.fromRGB(0, 200, 255)
loreDetailTextScroll.ZIndex = 255
loreDetailTextScroll.Parent = loreDetailCard

local loreDetailText = Instance.new("TextLabel")
loreDetailText.Size = UDim2.new(1, -8, 0, 0)
loreDetailText.AutomaticSize = Enum.AutomaticSize.Y
loreDetailText.BackgroundTransparency = 1
loreDetailText.Font = Enum.Font.SourceSans
loreDetailText.Text = "Contenu..."
loreDetailText.TextColor3 = Color3.fromRGB(230, 230, 245)
loreDetailText.TextSize = 18
loreDetailText.TextWrapped = true
loreDetailText.TextXAlignment = Enum.TextXAlignment.Left
loreDetailText.TextYAlignment = Enum.TextYAlignment.Top
loreDetailText.ZIndex = 256
loreDetailText.Parent = loreDetailTextScroll

local loreDetailStatus = Instance.new("TextLabel")
loreDetailStatus.Size = UDim2.new(1, -24, 0, 26)
loreDetailStatus.Position = UDim2.new(0, 12, 1, -34)
loreDetailStatus.BackgroundColor3 = Color3.fromRGB(15, 12, 24)
loreDetailStatus.Font = Enum.Font.Bangers
loreDetailStatus.Text = "✅ DÉCHIFFRÉ // ACCÈS AUTORISÉ"
loreDetailStatus.TextColor3 = Color3.fromRGB(0, 255, 160)
loreDetailStatus.TextSize = 18
loreDetailStatus.ZIndex = 255
loreDetailStatus.Parent = loreDetailCard
applyComicStyle(loreDetailStatus, 6, 1)

local loreButtons: { [number]: TextButton } = {}

-- Créer les 15 boutons de Strate dans le menu de gauche
for dimId = 1, 15 do
	local loreDef = QuestsLoreConfig.GetDimensionLore(dimId)
	local btn = Instance.new("TextButton")
	btn.Name = "LoreBtn_" .. dimId
	btn.Size = UDim2.new(1, -10, 0, 36)
	btn.Font = Enum.Font.Bangers
	btn.Text = string.format("🔒 Strate %d : Verrouillée", dimId)
	btn.TextColor3 = Color3.fromRGB(215, 220, 245)
	btn.TextSize = 16
	btn.TextXAlignment = Enum.TextXAlignment.Left
	btn.LayoutOrder = dimId
	btn.ZIndex = 255
	btn.Parent = loreListScroll
	CosmicUIJuice.StyleCandyButton(btn, "Slate", nil, nil, 8, 2)

	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 8)
	pad.Parent = btn

	btn.MouseButton1Click:Connect(function()
		CosmicSoundService.PlayUIClick()
		selectedLoreDim = dimId
		-- Mettre à jour l'affichage de droite
		local lDef = QuestsLoreConfig.GetDimensionLore(dimId)
		if not lDef then return end

		local isUnlocked = unlockedLore[tostring(dimId)] or currentDimension >= dimId
		loreDetailTitle.Text = string.format("Strate %d : %s", dimId, lDef.Title)
		loreDetailTitle.TextColor3 = isUnlocked and lDef.Color or Color3.fromRGB(160, 160, 170)
		loreDetailSubtitle.Text = string.format("« %s »", lDef.Subtitle)
		loreDetailSpeaker.Text = lDef.Speaker

		if isUnlocked then
			loreDetailText.Text = lDef.StoryText
			loreDetailText.TextColor3 = Color3.fromRGB(230, 230, 245)
			loreDetailStatus.Text = "✅ DÉCHIFFRÉ // ACCÈS AUTORISÉ"
			loreDetailStatus.TextColor3 = Color3.fromRGB(0, 255, 160)
			local s = loreDetailStatus:FindFirstChildOfClass("UIStroke")
			if s then s.Color = Color3.fromRGB(0, 255, 160) end
		else
			loreDetailText.Text = "⛔ [DONNÉES CHIFFRÉES PAR LE NOYAU QUANTIQUE]\n\nLes enregistrements sensoriels et historiques de cette strate dimensionnelle ne sont pas encore accessibles.\n\nProgression requise : " .. lDef.UnlockRequirement .. ".\n\nPoursuivez les opérations de concassage et de traversée des vortex pour débloquer les fragments mémoriels d'A.R.C.H.I.V.E."
			loreDetailText.TextColor3 = Color3.fromRGB(160, 120, 140)
			loreDetailStatus.Text = "🔒 CRYPTÉ // " .. lDef.UnlockRequirement
			loreDetailStatus.TextColor3 = Color3.fromRGB(255, 100, 100)
			local s = loreDetailStatus:FindFirstChildOfClass("UIStroke")
			if s then s.Color = Color3.fromRGB(255, 100, 100) end
		end
	end)

	loreButtons[dimId] = btn
end

loreListScroll.CanvasSize = UDim2.new(0, 0, 0, 15 * 42)

--------------------------------------------------------------------------------
-- GESTION DES ONGLETS & OUVERTURE / FERMETURE MODAL
--------------------------------------------------------------------------------

local function setTab(tab: string)
	currentTab = tab
	local qBorder = tabQuestsBtn:FindFirstChild("CandyComicBorder") :: UIStroke?
	local lBorder = tabLoreBtn:FindFirstChild("CandyComicBorder") :: UIStroke?
	if tab == "Quests" then
		if qBorder then qBorder.Color = Color3.fromRGB(255, 255, 255); qBorder.Thickness = 3.2 end
		if lBorder then lBorder.Color = Color3.fromRGB(0, 0, 0); lBorder.Thickness = 2.4 end
		tabQuestsBtn.TextColor3 = Color3.fromRGB(255, 250, 150)
		tabLoreBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
		questsTabContent.Visible = true
		loreTabContent.Visible = false
	else
		if qBorder then qBorder.Color = Color3.fromRGB(0, 0, 0); qBorder.Thickness = 2.4 end
		if lBorder then lBorder.Color = Color3.fromRGB(255, 255, 255); lBorder.Thickness = 3.2 end
		tabQuestsBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
		tabLoreBtn.TextColor3 = Color3.fromRGB(255, 250, 150)
		questsTabContent.Visible = false
		loreTabContent.Visible = true
		-- Déclencher la mise à jour de la strate sélectionnée
		if loreButtons[selectedLoreDim] then
			-- Simuler le clic
			local lDef = QuestsLoreConfig.GetDimensionLore(selectedLoreDim)
			if lDef then
				local isUnlocked = unlockedLore[tostring(selectedLoreDim)] or currentDimension >= selectedLoreDim
				loreDetailTitle.Text = string.format("Strate %d : %s", selectedLoreDim, lDef.Title)
				loreDetailTitle.TextColor3 = isUnlocked and lDef.Color or Color3.fromRGB(160, 160, 170)
				loreDetailSubtitle.Text = string.format("« %s »", lDef.Subtitle)
				loreDetailSpeaker.Text = lDef.Speaker
				if isUnlocked then
					loreDetailText.Text = lDef.StoryText
					loreDetailText.TextColor3 = Color3.fromRGB(230, 230, 245)
					loreDetailStatus.Text = "✅ DÉCHIFFRÉ // ACCÈS AUTORISÉ"
					loreDetailStatus.TextColor3 = Color3.fromRGB(0, 255, 160)
				else
					loreDetailText.Text = "⛔ [DONNÉES CHIFFRÉES PAR LE NOYAU QUANTIQUE]\n\nProgression requise : " .. lDef.UnlockRequirement
					loreDetailText.TextColor3 = Color3.fromRGB(160, 120, 140)
					loreDetailStatus.Text = "🔒 CRYPTÉ // " .. lDef.UnlockRequirement
					loreDetailStatus.TextColor3 = Color3.fromRGB(255, 100, 100)
				end
			end
		end
	end
end

tabQuestsBtn.MouseButton1Click:Connect(function()
	CosmicSoundService.PlayUIClick()
	setTab("Quests")
end)

tabLoreBtn.MouseButton1Click:Connect(function()
	CosmicSoundService.PlayUIClick()
	setTab("Lore")
end)

local function openModal()
	isModalOpen = true
	CosmicUIJuice.AnimateModalOpen(modalOverlay, modal, 0.35)
	CosmicSoundService.PlayUIClick()
end

local function closeModal()
	isModalOpen = false
	CosmicUIJuice.AnimateModalClose(modalOverlay, modal)
	CosmicSoundService.PlayUIClick()
end

local function updateQuestsCloseHighlight()
	local pending = LocalPlayer:GetAttribute("PendingQuestCinematic") == true
	if pending and isModalOpen then
		closeBtn.BackgroundColor3 = Color3.fromRGB(255, 215, 0)
		closeBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
		closeBtn.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
		closeBtn.TextStrokeTransparency = 0.2
	else
		closeBtn.BackgroundColor3 = Color3.fromRGB(255, 50, 80)
		closeBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	end
end

LocalPlayer:GetAttributeChangedSignal("PendingQuestCinematic"):Connect(updateQuestsCloseHighlight)

local function syncCinematicHudVisibility()
	local inCine = LocalPlayer:GetAttribute("IsInCinematic") == true
	questsHudBtn.Visible = not inCine
	if inCine and isModalOpen then
		closeModal()
		LocalPlayer:SetAttribute("IsQuestsMenuOpen", false)
		updateQuestsCloseHighlight()
	elseif not inCine and updateUI then
		updateUI()
	end
end

LocalPlayer:GetAttributeChangedSignal("IsInCinematic"):Connect(syncCinematicHudVisibility)
syncCinematicHudVisibility()

questsHudBtn.MouseButton1Click:Connect(function()
	local qDef = QuestsLoreConfig.GetStoryQuest(storyQuestId)
	local isCompleted = qDef and storyQuestProgress >= qDef.TargetCount

	-- Si la quête est prête à être réclamée, un clic direct sur le HUD réclame la récompense !
	if isCompleted then
		CosmicSoundService.PlayUIClick()
		hudProgressText.Text = "⏳ RÉCLAMATION..."
		local success, msg = claimStoryQuestRewardFunction:InvokeServer()
		if success then
			CosmicSoundService.PlayBassDrop()
			hudProgressText.Text = "✅ RÉCLAMÉ !"
			if isModalOpen then
				closeModal()
				LocalPlayer:SetAttribute("IsQuestsMenuOpen", false)
				updateQuestsCloseHighlight()
			end
		else
			hudProgressText.Text = "❌ " .. tostring(msg or "Erreur")
			task.delay(1.5, function()
				if updateUI then updateUI() end
			end)
		end
		return
	end

	if isModalOpen then
		closeModal()
	else
		openModal()
	end
	LocalPlayer:SetAttribute("IsQuestsMenuOpen", isModalOpen)
	updateQuestsCloseHighlight()
end)

closeBtn.MouseButton1Click:Connect(function()
	closeModal()
	LocalPlayer:SetAttribute("IsQuestsMenuOpen", false)
	updateQuestsCloseHighlight()
end)

storyClaimBtn.MouseButton1Click:Connect(function()
	local qDef = QuestsLoreConfig.GetStoryQuest(storyQuestId)
	if not qDef or storyQuestProgress < qDef.TargetCount then
		CosmicSoundService.PlayUIClick()
		storyClaimBtn.Text = "⏳ OBJECTIF EN COURS"
		task.delay(1.5, function()
			if updateUI then updateUI() end
		end)
		return
	end

	CosmicSoundService.PlayUIClick()
	storyClaimBtn.Text = "⏳ RÉCLAMATION..."
	local success, msg = claimStoryQuestRewardFunction:InvokeServer()
	if success then
		CosmicSoundService.PlayBassDrop()
		storyClaimBtn.Text = "✅ RÉCLAMÉ !"
		task.delay(0.4, function()
			closeModal()
			LocalPlayer:SetAttribute("IsQuestsMenuOpen", false)
			updateQuestsCloseHighlight()
		end)
	else
		storyClaimBtn.Text = "❌ " .. tostring(msg or "Erreur")
		task.delay(2, function()
			if updateUI then updateUI() end
		end)
	end
end)

--------------------------------------------------------------------------------
-- RAFRAÎCHISSEMENT GLOBAL DE L'INTERFACE
--------------------------------------------------------------------------------

updateUI = function()
	local qDef = QuestsLoreConfig.GetStoryQuest(storyQuestId)
	if qDef then
		-- HUD Widget
		hudQuestTitle.Text = string.format("%d. %s", qDef.Id, qDef.Title)
		local currentProg = math.min(qDef.TargetCount, storyQuestProgress)
		local ratio = math.clamp(currentProg / math.max(1, qDef.TargetCount), 0, 1)
		CosmicUIJuice.TweenProgressFill(hudProgressBarFill, ratio)
		hudProgressText.Text = string.format("%d / %d", currentProg, qDef.TargetCount)

		if currentProg >= qDef.TargetCount then
			hudProgressBarFill.BackgroundColor3 = Color3.fromRGB(120, 255, 75)
			hudProgressText.Text = "🎁 PRÊT !"
			questNotifBadge.Visible = true
		else
			hudProgressBarFill.BackgroundColor3 = Color3.fromRGB(255, 220, 60)
			questNotifBadge.Visible = false
		end

		-- Modal Quête d'Histoire
		storySpeaker.Text = qDef.Speaker
		storyDialogue.Text = string.format("\"%s\"", qDef.Dialogue)
		storyTitle.Text = string.format("Activité : %s (%s)", qDef.Title, qDef.RewardDescription)
		storyProgressFill.Size = UDim2.new(ratio, 0, 1, 0)
		storyProgressLabel.Text = string.format("%d / %d", currentProg, qDef.TargetCount)

		local cashReward = math.max(qDef.RewardMinCash, math.floor(playerDPS * qDef.RewardCashSeconds))
		local rewardsStr = string.format("Récompenses : +$%s Cash (≈%ds GPM)", NumberFormatter.Format(cashReward), qDef.RewardCashSeconds)
		if qDef.RewardFeverPercent > 0 then
			rewardsStr ..= string.format(" • +%d%% Fever", qDef.RewardFeverPercent)
		end
		if qDef.RewardQuantumShards > 0 then
			rewardsStr ..= string.format(" • 💎 +%d Éclats", qDef.RewardQuantumShards)
		end
		if qDef.RewardAntimatterTokens and qDef.RewardAntimatterTokens > 0 then
			rewardsStr ..= string.format(" • ⚛️ +%d Antimatière", qDef.RewardAntimatterTokens)
		end
		if qDef.UnlocksLoreDimension then
			rewardsStr ..= string.format(" • 📖 Débloque Lore Strate %d", qDef.UnlocksLoreDimension)
		end
		storyRewardsLabel.Text = rewardsStr

		if currentProg >= qDef.TargetCount then
			CosmicUIJuice.SetCandyButtonPalette(storyClaimBtn, "Buy")
			storyClaimBtn.Text = "🎁 RÉCLAMER !"
			storyClaimBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
		else
			CosmicUIJuice.SetCandyButtonPalette(storyClaimBtn, "Slate")
			storyClaimBtn.Text = string.format("⏳ EN COURS (%d/%d)", currentProg, qDef.TargetCount)
			storyClaimBtn.TextColor3 = Color3.fromRGB(220, 220, 240)
		end
	else
		-- Toutes quêtes terminées
		hudQuestTitle.Text = "🎉 Toutes quêtes terminées !"
		hudProgressBarFill.Size = UDim2.new(1, 0, 1, 0)
		hudProgressBarFill.BackgroundColor3 = Color3.fromRGB(255, 215, 0)
		hudProgressText.Text = "MAX"
		questNotifBadge.Visible = false
		storySpeaker.Text = "🤖 A.R.C.H.I.V.E. // TRANSMISSION CLÔTURÉE"
		storyDialogue.Text = "\"Toutes les anomalies primaires ont été analysées, Opérateur. Continuez d'exploiter les contrats dynamiques.\""
		storyTitle.Text = "Maîtrise Complète de l'Histoire"
		storyProgressFill.Size = UDim2.new(1, 0, 1, 0)
		storyProgressLabel.Text = "TERMINÉ"
		storyRewardsLabel.Text = "Archives narratives complétées à 100%."
		CosmicUIJuice.SetCandyButtonPalette(storyClaimBtn, "Owned")
		storyClaimBtn.Text = "ACCOMPLI"
		storyClaimBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	end

	-- Contrats dynamiques
	local pool = QuestsLoreConfig.GetContractsPool()
	for slot = 1, 3 do
		local cardUI = contractCards[slot]
		local c = activeContracts[slot]
		if cardUI and c then
			local cDef = nil
			for _, def in ipairs(pool) do
				if def.Id == c.Id then cDef = def; break end
			end

			local target = c.Target or (cDef and cDef.BaseTarget) or 10
			local prog = math.min(target, c.Progress or 0)
			local ratio = math.clamp(prog / math.max(1, target), 0, 1)

			cardUI.Title.Text = cDef and cDef.Title or ("Contrat #" .. slot)
			cardUI.Desc.Text = cDef and cDef.Description or "Objectif..."
			cardUI.ProgressFill.Size = UDim2.new(ratio, 0, 1, 0)
			cardUI.ProgressText.Text = string.format("%d / %d", prog, target)

			local minCash = cDef and cDef.RewardMinCash or 40
			local sec = cDef and cDef.RewardCashSeconds or 15
			local fever = cDef and cDef.RewardFeverPercent or 15
			local shards = cDef and cDef.RewardQuantumShards or 1
			local cash = math.max(minCash, math.floor(playerDPS * sec))
			cardUI.Rewards.Text = string.format("+$%s • +%d%% Fever • 💎 %d", NumberFormatter.Format(cash), fever, shards)

			if prog >= target then
				cardUI.ProgressFill.BackgroundColor3 = Color3.fromRGB(125, 255, 110)
				CosmicUIJuice.SetCandyButtonPalette(cardUI.ClaimBtn, "Buy")
				cardUI.ClaimBtn.Text = "🎉 RÉCLAMER !"
				cardUI.ClaimBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
			else
				cardUI.ProgressFill.BackgroundColor3 = Color3.fromRGB(0, 225, 255)
				CosmicUIJuice.SetCandyButtonPalette(cardUI.ClaimBtn, "Slate")
				cardUI.ClaimBtn.Text = "EN COURS"
				cardUI.ClaimBtn.TextColor3 = Color3.fromRGB(220, 220, 240)
			end
		end
	end

	-- Boutons de Lore (15 Strates)
	for dimId = 1, 15 do
		local btn = loreButtons[dimId]
		local lDef = QuestsLoreConfig.GetDimensionLore(dimId)
		if btn and lDef then
			local isUnlocked = unlockedLore[tostring(dimId)] or currentDimension >= dimId
			if isUnlocked then
				CosmicUIJuice.SetCandyButtonPalette(btn, "Indigo")
				btn.Text = string.format("🔓 Strate %d : %s", dimId, lDef.Title)
				btn.TextColor3 = Color3.fromRGB(255, 255, 255)
				local bStroke = btn:FindFirstChildOfClass("UIStroke")
				if bStroke then bStroke.Color = lDef.Color end
			else
				CosmicUIJuice.SetCandyButtonPalette(btn, "Slate")
				btn.Text = string.format("🔒 Strate %d : Verrouillée", dimId)
				btn.TextColor3 = Color3.fromRGB(205, 210, 235)
				local bStroke = btn:FindFirstChildOfClass("UIStroke")
				if bStroke then bStroke.Color = Color3.fromRGB(0, 0, 0) end
			end
		end
	end
end

-- Réception des données serveur
dataSyncEvent.OnClientEvent:Connect(function(data: any)
	if not data then return end
	if data.StoryQuestId ~= nil then
		storyQuestId = data.StoryQuestId
	end
	if data.StoryQuestProgress ~= nil then
		storyQuestProgress = data.StoryQuestProgress
	end
	if data.CompletedStoryQuests ~= nil then
		completedStoryQuests = data.CompletedStoryQuests
	end
	if data.ActiveContracts ~= nil then
		activeContracts = data.ActiveContracts
	end
	if data.UnlockedLore ~= nil then
		unlockedLore = data.UnlockedLore
	end
	if data.Dimension ~= nil then
		currentDimension = data.Dimension
	elseif data.CurrentDimension ~= nil then
		currentDimension = data.CurrentDimension
	end
	if data.TotalDPS ~= nil and data.TotalDPS > 0 then
		playerDPS = data.TotalDPS
	end

	updateUI()
end)

-- Initialisation de l'affichage
updateUI()

-- ============================================================================
-- 🧭 GUIDAGE GPS 3D POUR LES ÉLÉMENTS INTERACTIFS DES QUÊTES (RECHARGE, MÉTÉORITES, CRISTAUX, BAIES)
-- ============================================================================
do
	local Workspace = game:GetService("Workspace")
	local cam = Workspace.CurrentCamera

	local questWorldHighlight = Instance.new("Highlight")
	questWorldHighlight.Name = "QuestObjectiveHighlight"
	questWorldHighlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
	questWorldHighlight.Enabled = false
	questWorldHighlight.Parent = PlayerGui

	local questWorldAnchor = Instance.new("Part")
	questWorldAnchor.Name = "QuestObjectiveGPSAnchor"
	questWorldAnchor.Size = Vector3.new(0.2, 0.2, 0.2)
	questWorldAnchor.Transparency = 1
	questWorldAnchor.Anchored = true
	questWorldAnchor.CanCollide = false
	questWorldAnchor.CanQuery = false
	questWorldAnchor.CanTouch = false
	questWorldAnchor.Parent = cam or Workspace

	local targetAtt = Instance.new("Attachment")
	targetAtt.Name = "QuestTargetAtt"
	targetAtt.Parent = questWorldAnchor

	local questWorldBillboard = Instance.new("BillboardGui")
	questWorldBillboard.Name = "QuestObjectiveGPSBillboard"
	questWorldBillboard.Size = UDim2.new(0, 290, 0, 54)
	questWorldBillboard.AlwaysOnTop = true
	questWorldBillboard.MaxDistance = 500
	questWorldBillboard.Enabled = false
	questWorldBillboard.Adornee = questWorldAnchor
	questWorldBillboard.Parent = PlayerGui

	local gpsPill = Instance.new("Frame")
	gpsPill.Size = UDim2.new(1, 0, 1, 0)
	gpsPill.BackgroundColor3 = Color3.fromRGB(16, 18, 34)
	gpsPill.BackgroundTransparency = 0.08
	gpsPill.Parent = questWorldBillboard
	applyComicStyle(gpsPill, 12, 3)

	local gpsStroke = Instance.new("UIStroke")
	gpsStroke.Thickness = 2
	gpsStroke.Color = Color3.fromRGB(0, 245, 255)
	gpsStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	gpsStroke.Parent = gpsPill

	local gpsLbl = Instance.new("TextLabel")
	gpsLbl.Size = UDim2.new(1, -14, 1, -8)
	gpsLbl.Position = UDim2.new(0, 7, 0, 4)
	gpsLbl.BackgroundTransparency = 1
	gpsLbl.Font = Enum.Font.Bangers
	gpsLbl.Text = "👇 OBJECTIF"
	gpsLbl.TextColor3 = Color3.fromRGB(255, 235, 110)
	gpsLbl.TextSize = 20
	gpsLbl.TextScaled = true
	gpsLbl.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
	gpsLbl.TextStrokeTransparency = 0.15
	gpsLbl.Parent = gpsPill
	local gpsTxtLimit = Instance.new("UITextSizeConstraint")
	gpsTxtLimit.MaxTextSize = 21
	gpsTxtLimit.MinTextSize = 12
	gpsTxtLimit.Parent = gpsLbl

	local questGuideBeam = Instance.new("Beam")
	questGuideBeam.Name = "QuestObjectiveGPSBeam"
	questGuideBeam.FaceCamera = true
	questGuideBeam.Width0 = 0.45
	questGuideBeam.Width1 = 0.80
	questGuideBeam.LightEmission = 1
	questGuideBeam.LightInfluence = 0
	questGuideBeam.Transparency = NumberSequence.new(0.18)
	questGuideBeam.Attachment1 = targetAtt
	questGuideBeam.Enabled = false
	questGuideBeam.Parent = questWorldAnchor

	local function getInstanceCenter(inst: Instance): (Vector3, number)
		if inst:IsA("BasePart") then
			return inst.Position, (inst.Size.Y * 0.5) + 3.2
		elseif inst:IsA("Model") then
			local cf, sz = inst:GetBoundingBox()
			return cf.Position, (sz.Y * 0.5) + 3.4
		end
		return Vector3.zero, 4.0
	end

	local function findNearestChildPart(folder: Instance?, refPos: Vector3, requireBreakableAttr: boolean): BasePart?
		if not folder then return nil end
		local best: BasePart? = nil
		local bestDist = math.huge
		for _, ch in ipairs(folder:GetChildren()) do
			if ch:IsA("BasePart") and ch.Name ~= "SkyBeacon" and ch.Name ~= "ThermalWeakSpot" then
				if (not requireBreakableAttr) or (ch:GetAttribute("BreakableTier") ~= nil) then
					local d = (ch.Position - refPos).Magnitude
					if d < bestDist then
						bestDist = d
						best = ch
					end
				end
			end
		end
		return best
	end

	local function resolveActiveWorldObjective(hrpPos: Vector3): (Instance?, string, Color3)
		local qDef = QuestsLoreConfig.GetStoryQuest(storyQuestId)
		if not qDef or storyQuestProgress >= qDef.TargetCount then
			return nil, "", Color3.new(1, 1, 1)
		end
		if LocalPlayer:GetAttribute("IsInCinematic") == true or LocalPlayer:GetAttribute("IsDrawerOpen") == true or isModalOpen then
			return nil, "", Color3.new(1, 1, 1)
		end

		local plotName = (LocalPlayer:GetAttribute("PlotName") :: string?) or "CosmicStation"
		local station = Workspace:FindFirstChild(plotName) or Workspace:FindFirstChild("CosmicStation")
		local act = qDef.ActionType

		local isTouchPrompt = CosmicUIJuice.IsTouchDevice()
		if act == "TriggerOverclock" then
			return station and station:FindFirstChild("OverclockConsole"), isTouchPrompt and "⚡ RECHARGE SURCHARGE [TOUCHER]" or "⚡ RECHARGE SURCHARGE [E]", Color3.fromRGB(0, 245, 255)
		elseif act == "MineBreakable" then
			local brk = findNearestChildPart(Workspace:FindFirstChild("LunarBreakables"), hrpPos, true)
			return brk, isTouchPrompt and "☄️ MÉTÉORITE / GÉODE (FORER [TOUCHER])" or "☄️ MÉTÉORITE / GÉODE (FORER [CLIC / E])", Color3.fromRGB(255, 185, 40)
		elseif act == "CollectPickups" then
			local pk = findNearestChildPart(station and station:FindFirstChild("FieldPickups"), hrpPos, false)
			return pk, "💎 CRISTAL À RAMASSER", Color3.fromRGB(0, 255, 190)
		elseif act == "TriggerFever" then
			local pk = findNearestChildPart(station and station:FindFirstChild("FieldPickups"), hrpPos, false)
			if pk then
				return pk, isTouchPrompt and "🔥 CHARGEZ OVERCHARGE (CRISTAUX / [TOUCHER])" or "🔥 CHARGEZ OVERCHARGE (CRISTAUX / [E])", Color3.fromRGB(255, 170, 0)
			end
			return station and station:FindFirstChild("OverclockConsole"), isTouchPrompt and "🔥 RECHARGE SURCHARGE [TOUCHER]" or "🔥 RECHARGE SURCHARGE [E]", Color3.fromRGB(255, 170, 0)
		elseif act == "CrushDebris" then
			local crushers = station and station:FindFirstChild("Crushers")
			return crushers and crushers:FindFirstChild("CrusherBay_1"), "🕳️ BAIE DE BROYAGE #1", Color3.fromRGB(190, 110, 255)
		end

		return nil, "", Color3.new(1, 1, 1)
	end

	RunService.RenderStepped:Connect(function()
		local char = LocalPlayer.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not hrp then
			questWorldHighlight.Enabled = false
			questWorldBillboard.Enabled = false
			questGuideBeam.Enabled = false
			return
		end

		local targetInst, label, accent = resolveActiveWorldObjective(hrp.Position)
		if not targetInst or not targetInst.Parent then
			questWorldHighlight.Enabled = false
			questWorldBillboard.Enabled = false
			questGuideBeam.Enabled = false
			return
		end

		local pAtt = hrp:FindFirstChild("QuestPlayerGPSAtt") :: Attachment?
		if not pAtt then
			pAtt = Instance.new("Attachment")
			pAtt.Name = "QuestPlayerGPSAtt"
			pAtt.Parent = hrp
		end

		local t = os.clock()
		local pulse = 0.5 + 0.5 * math.sin(t * 5.0)
		local centerPos, topOffset = getInstanceCenter(targetInst)
		local distM = math.max(1, math.floor((centerPos - hrp.Position).Magnitude / 3.57 + 0.5))

		questWorldAnchor.Position = centerPos + Vector3.new(0, topOffset + math.sin(t * 4.2) * 0.55, 0)
		questWorldHighlight.Adornee = targetInst
		questWorldHighlight.FillColor = accent
		questWorldHighlight.OutlineColor = Color3.new(1, 1, 1)
		questWorldHighlight.FillTransparency = 0.62 + pulse * 0.20
		questWorldHighlight.OutlineTransparency = 0.05 + pulse * 0.25
		questWorldHighlight.Enabled = true

		gpsStroke.Color = accent
		gpsLbl.Text = string.format("👇 %s • %dm", label, distM)
		gpsLbl.TextColor3 = Color3.fromRGB(255, 240, 140):Lerp(accent, 0.35)
		questWorldBillboard.Enabled = true

		questGuideBeam.Attachment0 = pAtt
		questGuideBeam.Color = ColorSequence.new(Color3.fromRGB(0, 245, 255), accent)
		questGuideBeam.Enabled = true
	end)
end
