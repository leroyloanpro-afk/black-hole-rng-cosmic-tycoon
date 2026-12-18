--!strict
-- PlaytimeUIController.luau : Interface des Récompenses de Temps de Jeu (AFK), Éclats Quantiques 💎 & Boutique de Boosts
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")

local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")

local CosmicConfig = ReplicatedStorage:WaitForChild("CosmicConfig")
local PlaytimeConfig = require(CosmicConfig:WaitForChild("PlaytimeConfig"))
local CosmicEventsConfig = require(CosmicConfig:WaitForChild("CosmicEventsConfig"))
local CoPlayConfig = require(CosmicConfig:WaitForChild("CoPlayConfig"))
local DailyStreakConfig = require(CosmicConfig:WaitForChild("DailyStreakConfig"))
local NumberFormatter = require(CosmicConfig:WaitForChild("NumberFormatter"))
local CosmicSoundService = require(script.Parent:WaitForChild("CosmicSoundService"))
local CosmicUIJuice = require(script.Parent:WaitForChild("CosmicUIJuice"))
local CaseOpeningService = require(script.Parent:WaitForChild("CaseOpeningService"))

local CosmicNetwork = ReplicatedStorage:WaitForChild("CosmicNetwork")
local dataSyncEvent = CosmicNetwork:WaitForChild("DataSyncEvent") :: RemoteEvent
local questCinematicEvent = CosmicNetwork:WaitForChild("QuestCinematicEvent") :: RemoteEvent
local claimPlaytimeRewardFunction = CosmicNetwork:WaitForChild("ClaimPlaytimeRewardFunction") :: RemoteFunction
local buyQuantumBoostFunction = CosmicNetwork:WaitForChild("BuyQuantumBoostFunction") :: RemoteFunction
local claimDailyStreakFunction = CosmicNetwork:WaitForChild("ClaimDailyStreakFunction") :: RemoteFunction
local claimWeeklyLoyaltyFunction = CosmicNetwork:WaitForChild("ClaimWeeklyLoyaltyFunction") :: RemoteFunction
local toggleLoyaltyCosmeticFunction = CosmicNetwork:WaitForChild("ToggleLoyaltyCosmeticFunction") :: RemoteFunction
local claimOfflineCondenserFunction = CosmicNetwork:WaitForChild("ClaimOfflineCondenserFunction") :: RemoteFunction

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

-- État local du joueur
local sessionStartTime = os.time()
local claimedPlaytime: { [any]: boolean } = {}
local quantumShards = 0
local activeBuffs: { [string]: any } = { LuckBoostEndTime = 0, SpeedBoostEndTime = 0, OverclockEndTime = 0, CosmicEventId = "", CosmicEventEndTime = 0 }
local streakDay = 0
local lastStreakClaimDayUtc = 0
local totalStreakDaysClaimed = 0
local claimedWeeklyLoyalty: { [any]: boolean } = {}
local unlockedLoyaltyCosmetics: { [string]: boolean } = {}
local equippedLoyaltyCosmetics: { [string]: boolean } = {}
local storyQuestId = 1
local pendingOfflineReport: any = nil
local isOfflineModalOpen = false
local isModalOpen = false
local currentTab = "Gifts" -- "Gifts", "Shop", "Streak"

local screenGui = PlayerGui:WaitForChild("CosmicHUD") :: ScreenGui

-- 1. Bouton d'accès rapide sur le HUD (Rail Gauche 2x3 — Col 1, Row 0)
local giftsHudBtn = Instance.new("TextButton")
giftsHudBtn.Name = "PlaytimeHUDButton"
giftsHudBtn.AnchorPoint = Vector2.new(0, 0)
giftsHudBtn.Size = UDim2.new(0, 78, 0, 78)
giftsHudBtn.Position = UDim2.new(0, 102, 0, 240)
giftsHudBtn.ZIndex = 5
giftsHudBtn.Parent = screenGui
local giftsHudLabel = CosmicUIJuice.StyleCandyTileButton(giftsHudBtn, "rbxassetid://96685546699925", "CADEAUX", "Orange", 40)

local streakHudBadge = Instance.new("TextLabel")
streakHudBadge.Name = "StreakNotifBadge"
streakHudBadge.Size = UDim2.new(0, 22, 0, 22)
streakHudBadge.Position = UDim2.new(1, -10, 0, -6)
streakHudBadge.BackgroundColor3 = Color3.fromRGB(255, 40, 80)
streakHudBadge.Font = Enum.Font.Bangers
streakHudBadge.Text = "!"
streakHudBadge.TextColor3 = Color3.fromRGB(255, 255, 255)
streakHudBadge.TextSize = 15
streakHudBadge.Visible = false
streakHudBadge.ZIndex = 8
streakHudBadge.Parent = giftsHudBtn
applyComicStyle(streakHudBadge, 11, 2)

-- 2. Affichage des Éclats Quantiques 💎 sur le HUD
local shardsPill = Instance.new("Frame")
shardsPill.Name = "QuantumShardsPill"
shardsPill.AnchorPoint = Vector2.new(0, 0)
shardsPill.Size = UDim2.new(0, 166, 0, 24)
shardsPill.Position = UDim2.new(0, 14, 0, 492)
shardsPill.BackgroundColor3 = Color3.fromRGB(22, 16, 48)
shardsPill.ZIndex = 5
shardsPill.Parent = screenGui
applyComicStyle(shardsPill, 10, 2.5)

local shardsStroke = shardsPill:FindFirstChildOfClass("UIStroke")
if shardsStroke then shardsStroke.Color = Color3.fromRGB(0, 0, 0) end

local shardsLabel = Instance.new("TextLabel")
shardsLabel.Size = UDim2.new(1, -8, 1, 0)
shardsLabel.Position = UDim2.new(0, 4, 0, 0)
shardsLabel.BackgroundTransparency = 1
shardsLabel.Font = Enum.Font.Bangers
shardsLabel.Text = "💎 0 ÉCLATS"
shardsLabel.TextColor3 = Color3.fromRGB(0, 245, 255)
shardsLabel.TextSize = 16
shardsLabel.ZIndex = 6
shardsLabel.Parent = shardsPill
CosmicUIJuice.ApplyResponsiveText(shardsLabel, 10, 16)

-- 3. Conteneur des Badges de Buffs Actifs (Haut-Droit SOUS CurrencyHUD, zéro chevauchement)
local buffsContainer = Instance.new("Frame")
buffsContainer.Name = "ActiveBuffsContainer"
buffsContainer.Size = UDim2.new(0, 246, 0, 90)
buffsContainer.Position = UDim2.new(1, -262, 0, 116)
buffsContainer.BackgroundTransparency = 1
buffsContainer.ZIndex = 5
buffsContainer.Parent = screenGui

local buffsLayout = Instance.new("UIListLayout")
buffsLayout.FillDirection = Enum.FillDirection.Horizontal
buffsLayout.Wraps = true
buffsLayout.HorizontalAlignment = Enum.HorizontalAlignment.Right
buffsLayout.VerticalAlignment = Enum.VerticalAlignment.Top
buffsLayout.Padding = UDim.new(0, 6)
buffsLayout.SortOrder = Enum.SortOrder.LayoutOrder
buffsLayout.Parent = buffsContainer

CosmicUIJuice.OnViewportChanged(function()
	local m = CosmicUIJuice.GetHudLayoutMetrics(screenGui)
	giftsHudBtn.Size = UDim2.new(0, m.TileSize, 0, m.TileSize)
	giftsHudBtn.Position = UDim2.new(0, m.LeftX + m.TileSize + m.TileGap, 0, m.LeftBaseY)
	shardsPill.Size = UDim2.new(0, m.GridWidth, 0, 24)
	shardsPill.Position = UDim2.new(0, m.LeftX, 0, m.LeftBaseY + m.GridHeight + 8)
	buffsContainer.Position = UDim2.new(1, -(246 + m.RightMargin), 0, m.TopEdgeY + 114)
end)

local luckBuffPill = Instance.new("TextLabel")
luckBuffPill.Name = "LuckBuffPill"
luckBuffPill.Size = UDim2.new(0, 112, 0, 24)
luckBuffPill.Position = UDim2.new(0, 0, 0, 0)
luckBuffPill.BackgroundColor3 = Color3.fromRGB(20, 140, 60)
luckBuffPill.Font = Enum.Font.FredokaOne
luckBuffPill.Text = "🍀 LUCK x2 (10:00)"
luckBuffPill.TextColor3 = Color3.fromRGB(255, 255, 255)
luckBuffPill.TextSize = 16
luckBuffPill.Visible = false
luckBuffPill.ZIndex = 6
luckBuffPill.Parent = buffsContainer
applyComicStyle(luckBuffPill, 6, 1.5)

local speedBuffPill = Instance.new("TextLabel")
speedBuffPill.Name = "SpeedBuffPill"
speedBuffPill.Size = UDim2.new(0, 112, 0, 24)
speedBuffPill.Position = UDim2.new(0, 118, 0, 0)
speedBuffPill.BackgroundColor3 = Color3.fromRGB(200, 140, 0)
speedBuffPill.Font = Enum.Font.FredokaOne
speedBuffPill.Text = "⚡ VITESSE x2 (10:00)"
speedBuffPill.TextColor3 = Color3.fromRGB(255, 255, 255)
speedBuffPill.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
speedBuffPill.TextStrokeTransparency = 0.2
speedBuffPill.TextSize = 16
speedBuffPill.Visible = false
speedBuffPill.ZIndex = 6
speedBuffPill.Parent = buffsContainer
applyComicStyle(speedBuffPill, 6, 1.5)

local overclockBuffPill = Instance.new("TextLabel")
overclockBuffPill.Name = "OverclockBuffPill"
overclockBuffPill.Size = UDim2.new(0, 112, 0, 24)
overclockBuffPill.Position = UDim2.new(0, 236, 0, 0)
overclockBuffPill.BackgroundColor3 = Color3.fromRGB(240, 180, 0)
overclockBuffPill.Font = Enum.Font.FredokaOne
overclockBuffPill.Text = "⚡ SURCHARGE (25s)"
overclockBuffPill.TextColor3 = Color3.fromRGB(255, 255, 255)
overclockBuffPill.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
overclockBuffPill.TextStrokeTransparency = 0.2
overclockBuffPill.TextSize = 16
overclockBuffPill.Visible = false
overclockBuffPill.ZIndex = 6
overclockBuffPill.Parent = buffsContainer
applyComicStyle(overclockBuffPill, 6, 1.5)

local cosmicEventPill = Instance.new("TextLabel")
cosmicEventPill.Name = "CosmicEventPill"
cosmicEventPill.Size = UDim2.new(0, 126, 0, 24)
cosmicEventPill.Position = UDim2.new(0, 354, 0, 0)
cosmicEventPill.BackgroundColor3 = Color3.fromRGB(255, 165, 40)
cosmicEventPill.Font = Enum.Font.FredokaOne
cosmicEventPill.Text = "☄️ MÉTÉORES (60s)"
cosmicEventPill.TextColor3 = Color3.fromRGB(255, 255, 255)
cosmicEventPill.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
cosmicEventPill.TextStrokeTransparency = 0.2
cosmicEventPill.TextSize = 16
cosmicEventPill.Visible = false
cosmicEventPill.ZIndex = 6
cosmicEventPill.Parent = buffsContainer
applyComicStyle(cosmicEventPill, 6, 1.5)

local friendsBuffPill = Instance.new("TextLabel")
friendsBuffPill.Name = "FriendsBuffPill"
friendsBuffPill.Size = UDim2.new(0, 196, 0, 24)
friendsBuffPill.Position = UDim2.new(1, -196, 0, 28)
friendsBuffPill.BackgroundColor3 = Color3.fromRGB(20, 165, 95)
friendsBuffPill.Font = Enum.Font.FredokaOne
friendsBuffPill.Text = "👥 AMIS x1 (+5%⚡ +8%💎)"
friendsBuffPill.TextColor3 = Color3.fromRGB(255, 255, 255)
friendsBuffPill.TextSize = 15
friendsBuffPill.Visible = false
friendsBuffPill.ZIndex = 6
friendsBuffPill.Parent = buffsContainer
applyComicStyle(friendsBuffPill, 6, 1.5)

-- 4. Modale Principale des Cadeaux & Boosts
local modalOverlay = Instance.new("Frame")
modalOverlay.Name = "PlaytimeModalOverlay"
modalOverlay.Size = UDim2.new(1, 0, 1, 0)
modalOverlay.BackgroundColor3 = Color3.fromRGB(6, 3, 14)
modalOverlay.BackgroundTransparency = 0.35
modalOverlay.Visible = false
modalOverlay.ZIndex = 260
modalOverlay.Parent = screenGui

local modal = Instance.new("Frame")
modal.Name = "PlaytimeModal"
modal.AnchorPoint = Vector2.new(0.5, 0.5)
modal.Size = UDim2.new(0.80, 0, 0.85, 0)
modal.Position = UDim2.new(0.5, 0, 0.5, 0)
modal.ZIndex = 262
modal.Parent = modalOverlay
CosmicUIJuice.StyleModalShell(modal, Color3.fromRGB(255, 160, 25), "Indigo")

local sizeConstraint = Instance.new("UISizeConstraint", modal)
sizeConstraint.MaxSize = Vector2.new(1140, 700)
sizeConstraint.MinSize = Vector2.new(680, 440)
CosmicUIJuice.OnViewportChanged(function()
	CosmicUIJuice.ClampModalSize(sizeConstraint, CosmicUIJuice.GetLogicalViewport(screenGui), 680, 440)
end)

-- Header : Titre + Bouton Fermer
local headerTitle = Instance.new("TextLabel")
headerTitle.Size = UDim2.new(1, -76, 0, 36)
headerTitle.Position = UDim2.new(0, 16, 0, 12)
headerTitle.BackgroundTransparency = 1
headerTitle.Font = Enum.Font.Bangers
headerTitle.Text = "🎁 RÉCOMPENSES DE TEMPS DE JEU (AFK)"
headerTitle.TextColor3 = Color3.fromRGB(255, 215, 0)
headerTitle.TextSize = 32
headerTitle.TextXAlignment = Enum.TextXAlignment.Left
headerTitle.ZIndex = 263
headerTitle.Parent = modal
CosmicUIJuice.ApplyResponsiveText(headerTitle, 16, 32)

local closeBtn = Instance.new("TextButton")
closeBtn.Size = CosmicUIJuice.IsTouchDevice() and UDim2.new(0, 44, 0, 44) or UDim2.new(0, 42, 0, 36)
closeBtn.Position = UDim2.new(1, -54, 0, 12)
closeBtn.Font = Enum.Font.Bangers
closeBtn.Text = "X"
closeBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
closeBtn.TextSize = 28
closeBtn.ZIndex = 265
closeBtn.Parent = modal
CosmicUIJuice.StyleCandyButton(closeBtn, "Red", nil, nil, 10, 2.8)

local function updatePlaytimeCloseHighlight()
	local pending = LocalPlayer:GetAttribute("PendingQuestCinematic") == true
	if pending and isModalOpen then
		CosmicUIJuice.SetCandyButtonPalette(closeBtn, "Gold")
		closeBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	else
		CosmicUIJuice.SetCandyButtonPalette(closeBtn, "Red")
		closeBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	end
end

LocalPlayer:GetAttributeChangedSignal("PendingQuestCinematic"):Connect(updatePlaytimeCloseHighlight)

closeBtn.MouseButton1Click:Connect(function()
	CosmicSoundService.PlayUIClick()
	isModalOpen = false
	LocalPlayer:SetAttribute("IsPlaytimeOpen", false)
	CosmicUIJuice.AnimateModalClose(modalOverlay, modal)
	updatePlaytimeCloseHighlight()
end)

giftsHudBtn.MouseButton1Click:Connect(function()
	CosmicSoundService.PlayUIClick()
	isModalOpen = not isModalOpen
	LocalPlayer:SetAttribute("IsPlaytimeOpen", isModalOpen)
	if isModalOpen then
		CosmicUIJuice.AnimateModalOpen(modalOverlay, modal, 0.35)
	else
		CosmicUIJuice.AnimateModalClose(modalOverlay, modal)
	end
	updatePlaytimeCloseHighlight()
end)

-- Barre d'onglets (Cadeaux AFK vs Boutique Quantique vs Streak 7J)
local tabGiftsBtn = Instance.new("TextButton")
tabGiftsBtn.Size = UDim2.new(0.333, -14, 0, 38)
tabGiftsBtn.Position = UDim2.new(0, 16, 0, 50)
tabGiftsBtn.Font = Enum.Font.Bangers
tabGiftsBtn.Text = "🎁 CADEAUX AFK"
tabGiftsBtn.TextColor3 = Color3.fromRGB(255, 250, 150)
tabGiftsBtn.TextSize = 20
tabGiftsBtn.ZIndex = 264
tabGiftsBtn.Parent = modal
CosmicUIJuice.StyleCandyButton(tabGiftsBtn, "Gold", nil, nil, 10, 3.0)

local tabShopBtn = Instance.new("TextButton")
tabShopBtn.Size = UDim2.new(0.333, -14, 0, 38)
tabShopBtn.Position = UDim2.new(0.333, 6, 0, 50)
tabShopBtn.Font = Enum.Font.Bangers
tabShopBtn.Text = "🧪 BOOSTS 💎"
tabShopBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
tabShopBtn.TextSize = 20
tabShopBtn.ZIndex = 264
tabShopBtn.Parent = modal
CosmicUIJuice.StyleCandyButton(tabShopBtn, "Cyan", nil, nil, 10, 2.6)

local tabStreakBtn = Instance.new("TextButton")
tabStreakBtn.Size = UDim2.new(0.334, -14, 0, 38)
tabStreakBtn.Position = UDim2.new(0.666, -2, 0, 50)
tabStreakBtn.Font = Enum.Font.Bangers
tabStreakBtn.Text = "🔥 STREAK 7J"
tabStreakBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
tabStreakBtn.TextSize = 20
tabStreakBtn.ZIndex = 264
tabStreakBtn.Parent = modal
CosmicUIJuice.StyleCandyButton(tabStreakBtn, "Orange", nil, nil, 10, 2.6)

local tabStreakBadge = Instance.new("TextLabel")
tabStreakBadge.Name = "TabStreakBadge"
tabStreakBadge.Size = UDim2.new(0, 22, 0, 22)
tabStreakBadge.Position = UDim2.new(1, -14, 0, -6)
tabStreakBadge.BackgroundColor3 = Color3.fromRGB(255, 45, 85)
tabStreakBadge.Font = Enum.Font.Bangers
tabStreakBadge.Text = "!"
tabStreakBadge.TextColor3 = Color3.fromRGB(255, 255, 255)
tabStreakBadge.TextSize = 15
tabStreakBadge.Visible = false
tabStreakBadge.ZIndex = 266
tabStreakBadge.Parent = tabStreakBtn
applyComicStyle(tabStreakBadge, 11, 1.5)

-- Conteneur 1 : Grille Scrollable des 7 Cadeaux AFK
local giftsFrame = Instance.new("ScrollingFrame")
giftsFrame.Name = "GiftsFrame"
giftsFrame.Size = UDim2.new(1, -32, 1, -96)
giftsFrame.Position = UDim2.new(0, 16, 0, 88)
giftsFrame.BackgroundTransparency = 1
giftsFrame.ScrollBarThickness = 6
giftsFrame.AutomaticCanvasSize = Enum.AutomaticSize.Y
giftsFrame.CanvasSize = UDim2.new(0, 0, 0, 0)
giftsFrame.ZIndex = 263
giftsFrame.Parent = modal

local giftsPad = Instance.new("UIPadding")
giftsPad.PaddingBottom = UDim.new(0, 12)
giftsPad.PaddingRight = UDim.new(0, 6)
giftsPad.Parent = giftsFrame

local giftsGrid = Instance.new("UIGridLayout")
giftsGrid.CellSize = UDim2.new(0.315, 0, 0, 142)
giftsGrid.CellPadding = UDim2.new(0.025, 0, 0, 10)
giftsGrid.Parent = giftsFrame

-- Conteneur 2 : Boutique Quantique
local shopFrame = Instance.new("Frame")
shopFrame.Name = "ShopFrame"
shopFrame.Size = UDim2.new(1, -32, 1, -96)
shopFrame.Position = UDim2.new(0, 16, 0, 88)
shopFrame.BackgroundTransparency = 1
shopFrame.Visible = false
shopFrame.ZIndex = 263
shopFrame.Parent = modal

local shopGrid = Instance.new("UIGridLayout")
shopGrid.CellSize = UDim2.new(0.315, 0, 0.90, 0)
shopGrid.CellPadding = UDim2.new(0.027, 0, 0, 0)
shopGrid.Parent = shopFrame

-- Conteneur 3 : Streak 7J, Paliers Cumulatifs & Cosmétiques 3D
local streakFrame = Instance.new("ScrollingFrame")
streakFrame.Name = "StreakFrame"
streakFrame.Size = UDim2.new(1, -32, 1, -96)
streakFrame.Position = UDim2.new(0, 16, 0, 88)
streakFrame.BackgroundTransparency = 1
streakFrame.ScrollBarThickness = 6
streakFrame.AutomaticCanvasSize = Enum.AutomaticSize.Y
streakFrame.CanvasSize = UDim2.new(0, 0, 0, 0)
streakFrame.Visible = false
streakFrame.ZIndex = 263
streakFrame.Parent = modal

local streakPad = Instance.new("UIPadding")
streakPad.PaddingTop = UDim.new(0, 6)
streakPad.PaddingBottom = UDim.new(0, 14)
streakPad.PaddingRight = UDim.new(0, 8)
streakPad.Parent = streakFrame

local streakList = Instance.new("UIListLayout")
streakList.Padding = UDim.new(0, 10)
streakList.SortOrder = Enum.SortOrder.LayoutOrder
streakList.Parent = streakFrame

local function switchTab(tab: string)
	currentTab = tab
	local gB = tabGiftsBtn:FindFirstChild("CandyComicBorder") :: UIStroke?
	local sB = tabShopBtn:FindFirstChild("CandyComicBorder") :: UIStroke?
	local stB = tabStreakBtn:FindFirstChild("CandyComicBorder") :: UIStroke?
	if gB then gB.Color = (tab == "Gifts") and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(0, 0, 0); gB.Thickness = (tab == "Gifts") and 3.4 or 2.6 end
	if sB then sB.Color = (tab == "Shop") and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(0, 0, 0); sB.Thickness = (tab == "Shop") and 3.4 or 2.6 end
	if stB then stB.Color = (tab == "Streak") and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(0, 0, 0); stB.Thickness = (tab == "Streak") and 3.4 or 2.6 end
	tabGiftsBtn.TextColor3 = (tab == "Gifts") and Color3.fromRGB(255, 250, 150) or Color3.fromRGB(255, 255, 255)
	tabShopBtn.TextColor3 = (tab == "Shop") and Color3.fromRGB(255, 250, 150) or Color3.fromRGB(255, 255, 255)
	tabStreakBtn.TextColor3 = (tab == "Streak") and Color3.fromRGB(255, 250, 150) or Color3.fromRGB(255, 255, 255)

	giftsFrame.Visible = (tab == "Gifts")
	shopFrame.Visible = (tab == "Shop")
	streakFrame.Visible = (tab == "Streak")
end

tabGiftsBtn.MouseButton1Click:Connect(function()
	CosmicSoundService.PlayUIClick()
	switchTab("Gifts")
end)

tabShopBtn.MouseButton1Click:Connect(function()
	CosmicSoundService.PlayUIClick()
	switchTab("Shop")
end)

tabStreakBtn.MouseButton1Click:Connect(function()
	CosmicSoundService.PlayUIClick()
	switchTab("Streak")
end)

-- Construction des cartes de cadeaux AFK
local giftCards: { [number]: { Card: Frame, Button: TextButton, SubLabel: TextLabel } } = {}

for idx, reward in ipairs(PlaytimeConfig.GetRewards()) do
	local giftPal = (idx % 3 == 1) and "Blue" or ((idx % 3 == 2) and "Violet" or "Cyan")
	local card = CosmicUIJuice.CreateCandyBanner(giftsFrame, UDim2.new(0, 100, 0, 140), nil, giftPal, nil, nil, 12, 2.8)
	card.Name = "GiftCard_" .. reward.Id
	card.ZIndex = 264

	local iconLbl = Instance.new("TextLabel")
	iconLbl.Size = UDim2.new(0, 36, 0, 36)
	iconLbl.Position = UDim2.new(0, 8, 0, 8)
	iconLbl.BackgroundTransparency = 1
	iconLbl.Font = Enum.Font.Bangers
	iconLbl.Text = reward.Icon
	iconLbl.TextSize = 32
	iconLbl.ZIndex = 265
	iconLbl.Parent = card

	local titleLbl = Instance.new("TextLabel")
	titleLbl.Size = UDim2.new(1, -50, 0, 18)
	titleLbl.Position = UDim2.new(0, 46, 0, 8)
	titleLbl.BackgroundTransparency = 1
	titleLbl.Font = Enum.Font.Bangers
	titleLbl.Text = reward.Title
	titleLbl.TextColor3 = Color3.fromRGB(255, 215, 0)
	titleLbl.TextSize = 18
	titleLbl.TextXAlignment = Enum.TextXAlignment.Left
	titleLbl.ZIndex = 265
	titleLbl.Parent = card

	local timeReqLbl = Instance.new("TextLabel")
	timeReqLbl.Size = UDim2.new(1, -50, 0, 14)
	timeReqLbl.Position = UDim2.new(0, 46, 0, 26)
	timeReqLbl.BackgroundTransparency = 1
	timeReqLbl.Font = Enum.Font.FredokaOne
	timeReqLbl.Text = "Requis : " .. tostring(reward.Minutes) .. " min"
	timeReqLbl.TextColor3 = Color3.fromRGB(170, 170, 190)
	timeReqLbl.TextSize = 16
	timeReqLbl.TextXAlignment = Enum.TextXAlignment.Left
	timeReqLbl.ZIndex = 265
	timeReqLbl.Parent = card

	local descLbl = Instance.new("TextLabel")
	descLbl.Size = UDim2.new(1, -16, 0, 44)
	descLbl.Position = UDim2.new(0, 8, 0, 46)
	descLbl.BackgroundColor3 = Color3.fromRGB(15, 8, 28)
	descLbl.Font = Enum.Font.FredokaOne
	descLbl.Text = reward.Description
	descLbl.TextColor3 = Color3.fromRGB(0, 255, 200)
	descLbl.TextSize = 16
	descLbl.TextWrapped = true
	descLbl.ZIndex = 265
	descLbl.Parent = card
	applyComicStyle(descLbl, 6, 1)

	local actionBtn = Instance.new("TextButton")
	actionBtn.Name = "ClaimButton"
	actionBtn.Size = UDim2.new(1, -16, 0, 34)
	actionBtn.Position = UDim2.new(0, 8, 1, -40)
	actionBtn.Font = Enum.Font.Bangers
	actionBtn.Text = "⏳ CHARGEMENT..."
	actionBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	actionBtn.TextSize = 18
	actionBtn.ZIndex = 266
	actionBtn.Parent = card
	CosmicUIJuice.StyleCandyButton(actionBtn, "Slate", nil, nil, 8, 2.2)

	actionBtn.MouseButton1Click:Connect(function()
		local elapsed = os.time() - sessionStartTime
		local isClaimed = (claimedPlaytime[reward.Id] == true) or (claimedPlaytime[tostring(reward.Id)] == true)
		if not isClaimed and elapsed >= reward.Seconds then
			CosmicSoundService.PlayUIClick()
			local success, cr, sh, am, bonus = claimPlaytimeRewardFunction:InvokeServer(reward.Id)
			if success then
				CosmicSoundService.PlayPurchaseSuccess()
				claimedPlaytime[reward.Id] = true
				claimedPlaytime[tostring(reward.Id)] = true
				CosmicUIJuice.SetCandyButtonPalette(actionBtn, "Owned")
				actionBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
				actionBtn.Text = "✅ RÉCLAMÉ"
				actionBtn.AutoButtonColor = false
			end
		end
	end)

	giftCards[reward.Id] = { Card = card, Button = actionBtn, SubLabel = timeReqLbl }
end

-- Construction des cartes de la Boutique Quantique
for _, boost in pairs(PlaytimeConfig.GetBoosts()) do
	local bCard = CosmicUIJuice.CreateCandyBanner(shopFrame, UDim2.new(0, 100, 0, 160), nil, "Violet", nil, nil, 12, 2.8)
	bCard.Name = "BoostCard_" .. boost.Id
	bCard.ZIndex = 264

	local bIcon = Instance.new("TextLabel")
	bIcon.Size = UDim2.new(1, 0, 0, 48)
	bIcon.Position = UDim2.new(0, 0, 0, 14)
	bIcon.BackgroundTransparency = 1
	bIcon.Font = Enum.Font.Bangers
	bIcon.Text = boost.Icon
	bIcon.TextSize = 41
	bIcon.ZIndex = 265
	bIcon.Parent = bCard

	local bName = Instance.new("TextLabel")
	bName.Size = UDim2.new(1, -16, 0, 22)
	bName.Position = UDim2.new(0, 8, 0, 66)
	bName.BackgroundTransparency = 1
	bName.Font = Enum.Font.Bangers
	bName.Text = boost.Name
	bName.TextColor3 = Color3.fromRGB(255, 215, 0)
	bName.TextSize = 18
	bName.ZIndex = 265
	bName.Parent = bCard

	local bDesc = Instance.new("TextLabel")
	bDesc.Size = UDim2.new(1, -20, 0, 80)
	bDesc.Position = UDim2.new(0, 10, 0, 94)
	bDesc.BackgroundColor3 = Color3.fromRGB(15, 7, 28)
	bDesc.Font = Enum.Font.FredokaOne
	bDesc.Text = boost.Description
	bDesc.TextColor3 = Color3.fromRGB(190, 190, 210)
	bDesc.TextSize = 16
	bDesc.TextWrapped = true
	bDesc.ZIndex = 265
	bDesc.Parent = bCard
	applyComicStyle(bDesc, 6, 1)

	local buyBtn = Instance.new("TextButton")
	buyBtn.Size = UDim2.new(1, -20, 0, 34)
	buyBtn.Position = UDim2.new(0, 10, 1, -44)
	buyBtn.BackgroundColor3 = Color3.fromRGB(0, 230, 200)
	buyBtn.Font = Enum.Font.Bangers
	buyBtn.Text = string.format("ACHETER : 🔮 %d", boost.CostShards)
	buyBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	buyBtn.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
	buyBtn.TextStrokeTransparency = 0.2
	buyBtn.TextSize = 18
	buyBtn.ZIndex = 266
	buyBtn.Parent = bCard
	applyComicStyle(buyBtn, 6, 2)

	buyBtn.MouseButton1Click:Connect(function()
		CosmicSoundService.PlayUIClick()
		local success, msg = buyQuantumBoostFunction:InvokeServer(boost.Id)
		if success then
			CosmicSoundService.PlayPurchaseSuccess()
		else
			CosmicSoundService.PlayPurchaseFailed()
		end
	end)
end

local isStreakBusy = false
local isCosmeticBusy = false
local isOfflineClaimBusy = false

-- Helper : lecture séquentielle des roulettes (1 ou 2 coffres en semaine 4) après fermeture de la modale (ZIndex 260 > 150)
local function playCrateQueue(res: any)
	local crates = {}
	if typeof(res) == "table" then
		if typeof(res.Crates) == "table" and #res.Crates > 0 then
			crates = res.Crates
		elseif res.BoxDef and res.WonItem then
			crates = { { BoxDef = res.BoxDef, WonItem = res.WonItem } }
		end
	end
	if #crates == 0 then
		return
	end

	local function runNext(idx: number)
		local entry = crates[idx]
		if not entry or not entry.BoxDef or not entry.WonItem then
			return
		end
		task.defer(function()
			CaseOpeningService.PlaySingleSpin(entry.BoxDef, entry.WonItem, function()
				if idx < #crates then
					task.delay(0.15, function()
						runNext(idx + 1)
					end)
				end
			end)
		end)
	end

	-- Fermer la modale Playtime pour que l'overlay CaseOpeningService (ZIndex 150) soit visible
	if isModalOpen then
		isModalOpen = false
		LocalPlayer:SetAttribute("IsPlaytimeOpen", false)
		updatePlaytimeCloseHighlight()
		local started = false
		local function startOnce()
			if started then return end
			started = true
			runNext(1)
		end
		CosmicUIJuice.AnimateModalClose(modalOverlay, modal, startOnce)
		task.delay(0.35, startOnce)
	else
		runNext(1)
	end
end

-- Construction de l'onglet Streak 7J (Cycle 7J, Paliers 7/14/21/28, Cosmétiques 3D)
local streakStatusBanner = CosmicUIJuice.CreateCandyBanner(streakFrame, UDim2.new(1, 0, 0, 56), nil, "Indigo", nil, nil, 10, 2.5)
streakStatusBanner.Name = "StreakStatusBanner"
streakStatusBanner.LayoutOrder = 1
streakStatusBanner.ZIndex = 264

local streakBannerStroke = streakStatusBanner:FindFirstChildOfClass("UIStroke")
if streakBannerStroke then streakBannerStroke.Color = Color3.fromRGB(255, 160, 40) end

local streakSummaryLbl = Instance.new("TextLabel")
streakSummaryLbl.Size = UDim2.new(1, -20, 0, 26)
streakSummaryLbl.Position = UDim2.new(0, 10, 0, 4)
streakSummaryLbl.BackgroundTransparency = 1
streakSummaryLbl.Font = Enum.Font.Bangers
streakSummaryLbl.Text = "🔥 CYCLE 7J : JOUR 0/7  •  🏆 TOTAL CUMULÉ : 0 JOURS"
streakSummaryLbl.TextColor3 = Color3.fromRGB(255, 215, 0)
streakSummaryLbl.TextSize = 22
streakSummaryLbl.TextXAlignment = Enum.TextXAlignment.Left
streakSummaryLbl.ZIndex = 265
streakSummaryLbl.Parent = streakStatusBanner

local streakTimerLbl = Instance.new("TextLabel")
streakTimerLbl.Size = UDim2.new(1, -20, 0, 20)
streakTimerLbl.Position = UDim2.new(0, 10, 0, 32)
streakTimerLbl.BackgroundTransparency = 1
streakTimerLbl.Font = Enum.Font.FredokaOne
streakTimerLbl.Text = "🎁 Récompense du jour prête ! (Fenêtre UTC 24h + 48h de grâce)"
streakTimerLbl.TextColor3 = Color3.fromRGB(0, 255, 190)
streakTimerLbl.TextSize = 15
streakTimerLbl.TextXAlignment = Enum.TextXAlignment.Left
streakTimerLbl.ZIndex = 265
streakTimerLbl.Parent = streakStatusBanner

local function makeSectionHeader(order: number, text: string, color: Color3): TextLabel
	local lbl = Instance.new("TextLabel")
	lbl.LayoutOrder = order
	lbl.Size = UDim2.new(1, 0, 0, 24)
	lbl.BackgroundTransparency = 1
	lbl.Font = Enum.Font.Bangers
	lbl.Text = text
	lbl.TextColor3 = color
	lbl.TextSize = 20
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	lbl.ZIndex = 264
	lbl.Parent = streakFrame
	return lbl
end

makeSectionHeader(2, "📅 CYCLE RENOUVELABLE 7 JOURS (J3 & J7 PACKS EXCLUSIFS) :", Color3.fromRGB(255, 200, 60))

local dailyGridHolder = Instance.new("Frame")
dailyGridHolder.LayoutOrder = 3
dailyGridHolder.Size = UDim2.new(1, 0, 0, 290)
dailyGridHolder.AutomaticSize = Enum.AutomaticSize.Y
dailyGridHolder.BackgroundTransparency = 1
dailyGridHolder.ZIndex = 264
dailyGridHolder.Parent = streakFrame

local dailyGrid = Instance.new("UIGridLayout")
dailyGrid.CellSize = UDim2.new(0.238, 0, 0, 140)
dailyGrid.CellPadding = UDim2.new(0.015, 0, 0, 10)
dailyGrid.SortOrder = Enum.SortOrder.LayoutOrder
dailyGrid.Parent = dailyGridHolder

local dailyCards: { [number]: { Card: Frame, Button: TextButton, Badge: TextLabel } } = {}
for _, dDef in ipairs(DailyStreakConfig.GetDailyRewards()) do
	local card = CosmicUIJuice.CreateCandyBanner(dailyGridHolder, UDim2.new(0, 100, 0, 136), nil, dDef.IsHighlight and "Purple" or "DarkCandy", nil, nil, 10, dDef.IsHighlight and 3 or 2.2)
	card.Name = "StreakDay_" .. dDef.Day
	card.LayoutOrder = dDef.Day
	card.ZIndex = 264

	local cStroke = card:FindFirstChildOfClass("UIStroke")
	if cStroke and dDef.IsHighlight then
		cStroke.Color = (dDef.Day == 7) and Color3.fromRGB(255, 80, 220) or Color3.fromRGB(255, 200, 40)
	end

	local dayLbl = Instance.new("TextLabel")
	dayLbl.Size = UDim2.new(0.55, 0, 0, 22)
	dayLbl.Position = UDim2.new(0, 8, 0, 6)
	dayLbl.BackgroundTransparency = 1
	dayLbl.Font = Enum.Font.Bangers
	dayLbl.Text = string.format("%s JOUR %d", dDef.Icon, dDef.Day)
	dayLbl.TextColor3 = dDef.IsHighlight and Color3.fromRGB(255, 225, 80) or Color3.fromRGB(255, 255, 255)
	dayLbl.TextSize = 18
	dayLbl.TextXAlignment = Enum.TextXAlignment.Left
	dayLbl.ZIndex = 265
	dayLbl.Parent = card

	local badgeLbl = Instance.new("TextLabel")
	badgeLbl.Size = UDim2.new(0.45, -10, 0, 18)
	badgeLbl.Position = UDim2.new(0.55, 2, 0, 8)
	badgeLbl.BackgroundColor3 = dDef.IsHighlight and Color3.fromRGB(255, 175, 20) or Color3.fromRGB(36, 24, 64)
	badgeLbl.Font = Enum.Font.Bangers
	badgeLbl.Text = dDef.Badge
	badgeLbl.TextColor3 = dDef.IsHighlight and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(0, 240, 255)
	badgeLbl.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
	badgeLbl.TextStrokeTransparency = 0.2
	badgeLbl.TextSize = 15
	badgeLbl.ZIndex = 265
	badgeLbl.Parent = card
	applyComicStyle(badgeLbl, 5, 1)
	CosmicUIJuice.ApplyResponsiveText(badgeLbl, 12, 15)

	local descLbl = Instance.new("TextLabel")
	descLbl.Size = UDim2.new(1, -14, 0, 62)
	descLbl.Position = UDim2.new(0, 7, 0, 32)
	descLbl.BackgroundColor3 = Color3.fromRGB(28, 20, 68)
	descLbl.BackgroundTransparency = 0.15
	descLbl.Font = Enum.Font.FredokaOne
	descLbl.Text = dDef.Description
	descLbl.TextColor3 = Color3.fromRGB(255, 255, 255)
	descLbl.TextSize = 16
	descLbl.TextWrapped = true
	descLbl.ZIndex = 265
	descLbl.Parent = card
	applyComicStyle(descLbl, 6, 1)
	CosmicUIJuice.ApplyResponsiveText(descLbl, 12, 16)

	local claimBtn = Instance.new("TextButton")
	claimBtn.Name = "ClaimDayBtn"
	claimBtn.Size = UDim2.new(1, -14, 0, 32)
	claimBtn.Position = UDim2.new(0, 7, 1, -38)
	claimBtn.Font = Enum.Font.Bangers
	claimBtn.Text = "🔒 JOUR " .. dDef.Day
	claimBtn.TextColor3 = Color3.fromRGB(220, 225, 245)
	claimBtn.TextSize = 17
	claimBtn.ZIndex = 266
	claimBtn.Parent = card
	CosmicUIJuice.StyleCandyButton(claimBtn, "Slate", nil, nil, 8, 2)

	claimBtn.MouseButton1Click:Connect(function()
		if isStreakBusy then return end
		local eval = DailyStreakConfig.EvaluateStreakState(streakDay, lastStreakClaimDayUtc, os.time())
		if eval.CanClaim and eval.NextClaimDay == dDef.Day then
			isStreakBusy = true
			CosmicSoundService.PlayUIClick()
			local okCall, res = pcall(function()
				return claimDailyStreakFunction:InvokeServer()
			end)
			isStreakBusy = false
			if okCall and res and res.Success then
				CosmicSoundService.PlayPurchaseSuccess()
				playCrateQueue(res)
			else
				CosmicSoundService.PlayPurchaseFailed()
			end
		end
	end)

	dailyCards[dDef.Day] = { Card = card, Button = claimBtn, Badge = badgeLbl }
end

makeSectionHeader(4, "🏆 PALIERS CUMULATIFS HEBDOMADAIRES (CONSERVÉS MÊME EN CAS DE RESET) :", Color3.fromRGB(0, 255, 200))

local weeklyGridHolder = Instance.new("Frame")
weeklyGridHolder.LayoutOrder = 5
weeklyGridHolder.Size = UDim2.new(1, 0, 0, 150)
weeklyGridHolder.AutomaticSize = Enum.AutomaticSize.Y
weeklyGridHolder.BackgroundTransparency = 1
weeklyGridHolder.ZIndex = 264
weeklyGridHolder.Parent = streakFrame

local weeklyGrid = Instance.new("UIGridLayout")
weeklyGrid.CellSize = UDim2.new(0.238, 0, 0, 146)
weeklyGrid.CellPadding = UDim2.new(0.015, 0, 0, 10)
weeklyGrid.SortOrder = Enum.SortOrder.LayoutOrder
weeklyGrid.Parent = weeklyGridHolder

local weeklyCards: { [number]: { Card: Frame, Button: TextButton, ProgressLbl: TextLabel } } = {}
for idx, mDef in ipairs(DailyStreakConfig.GetWeeklyMilestones()) do
	local card = CosmicUIJuice.CreateCandyBanner(weeklyGridHolder, UDim2.new(0, 100, 0, 144), nil, "DarkCandy", nil, nil, 10, 2.2)
	card.Name = "WeeklyMilestone_" .. mDef.Days
	card.LayoutOrder = idx
	card.ZIndex = 264

	local mTitle = Instance.new("TextLabel")
	mTitle.Size = UDim2.new(1, -14, 0, 22)
	mTitle.Position = UDim2.new(0, 7, 0, 6)
	mTitle.BackgroundTransparency = 1
	mTitle.Font = Enum.Font.Bangers
	mTitle.Text = string.format("%s %s", mDef.Icon, mDef.Title)
	mTitle.TextColor3 = Color3.fromRGB(255, 215, 0)
	mTitle.TextSize = 18
	mTitle.TextXAlignment = Enum.TextXAlignment.Left
	mTitle.ZIndex = 265
	mTitle.Parent = card

	local mProg = Instance.new("TextLabel")
	mProg.Size = UDim2.new(1, -14, 0, 16)
	mProg.Position = UDim2.new(0, 7, 0, 28)
	mProg.BackgroundTransparency = 1
	mProg.Font = Enum.Font.FredokaOne
	mProg.Text = string.format("Progression : 0 / %d Jours", mDef.Days)
	mProg.TextColor3 = Color3.fromRGB(0, 235, 255)
	mProg.TextSize = 15
	mProg.TextXAlignment = Enum.TextXAlignment.Left
	mProg.ZIndex = 265
	mProg.Parent = card
	CosmicUIJuice.ApplyResponsiveText(mProg, 11, 15)

	local mDesc = Instance.new("TextLabel")
	mDesc.Size = UDim2.new(1, -14, 0, 52)
	mDesc.Position = UDim2.new(0, 7, 0, 46)
	mDesc.BackgroundColor3 = Color3.fromRGB(48, 38, 125)
	mDesc.BackgroundTransparency = 0.25
	mDesc.Font = Enum.Font.FredokaOne
	mDesc.Text = mDef.Description
	mDesc.TextColor3 = Color3.fromRGB(255, 255, 255)
	mDesc.TextSize = 15
	mDesc.TextWrapped = true
	mDesc.ZIndex = 265
	mDesc.Parent = card
	applyComicStyle(mDesc, 6, 1)
	CosmicUIJuice.ApplyResponsiveText(mDesc, 11, 15)

	local mBtn = Instance.new("TextButton")
	mBtn.Size = UDim2.new(1, -14, 0, 32)
	mBtn.Position = UDim2.new(0, 7, 1, -38)
	mBtn.Font = Enum.Font.Bangers
	mBtn.Text = string.format("🔒 0 / %dJ", mDef.Days)
	mBtn.TextColor3 = Color3.fromRGB(220, 225, 245)
	mBtn.TextSize = 17
	mBtn.ZIndex = 266
	mBtn.Parent = card
	CosmicUIJuice.StyleCandyButton(mBtn, "Slate", nil, nil, 8, 2)

	mBtn.MouseButton1Click:Connect(function()
		if isStreakBusy then return end
		local isClaimed = (claimedWeeklyLoyalty[mDef.Key] == true) or (claimedWeeklyLoyalty[mDef.Days] == true)
		if not isClaimed and totalStreakDaysClaimed >= mDef.Days then
			isStreakBusy = true
			CosmicSoundService.PlayUIClick()
			local okCall, res = pcall(function()
				return claimWeeklyLoyaltyFunction:InvokeServer(mDef.Days)
			end)
			isStreakBusy = false
			if okCall and res and res.Success then
				CosmicSoundService.PlayPurchaseSuccess()
				playCrateQueue(res)
			else
				CosmicSoundService.PlayPurchaseFailed()
			end
		end
	end)

	weeklyCards[mDef.Days] = { Card = card, Button = mBtn, ProgressLbl = mProg }
end

makeSectionHeader(6, "✨ COSMÉTIQUES 3D DE FIDÉLITÉ (ÉQUIPER / RETIRER) :", Color3.fromRGB(255, 130, 230))

local cosmeticsGridHolder = Instance.new("Frame")
cosmeticsGridHolder.LayoutOrder = 7
cosmeticsGridHolder.Size = UDim2.new(1, 0, 0, 130)
cosmeticsGridHolder.AutomaticSize = Enum.AutomaticSize.Y
cosmeticsGridHolder.BackgroundTransparency = 1
cosmeticsGridHolder.ZIndex = 264
cosmeticsGridHolder.Parent = streakFrame

local cosmeticsGrid = Instance.new("UIGridLayout")
cosmeticsGrid.CellSize = UDim2.new(0.238, 0, 0, 128)
cosmeticsGrid.CellPadding = UDim2.new(0.015, 0, 0, 10)
cosmeticsGrid.SortOrder = Enum.SortOrder.LayoutOrder
cosmeticsGrid.Parent = cosmeticsGridHolder

local cosmeticCards: { [string]: { Card: Frame, Button: TextButton } } = {}
for idx, cId in ipairs(DailyStreakConfig.GetOrderedCosmeticIds()) do
	local cDef = DailyStreakConfig.GetLoyaltyCosmetic(cId)
	if cDef then
		local card = CosmicUIJuice.CreateCandyBanner(cosmeticsGridHolder, UDim2.new(0, 100, 0, 128), nil, "DarkCandy", nil, nil, 10, 2.2)
		card.Name = "CosmeticCard_" .. cId
		card.LayoutOrder = idx
		card.ZIndex = 264

		local cName = Instance.new("TextLabel")
		cName.Size = UDim2.new(1, -14, 0, 22)
		cName.Position = UDim2.new(0, 7, 0, 6)
		cName.BackgroundTransparency = 1
		cName.Font = Enum.Font.Bangers
		cName.Text = cDef.Name
		cName.TextColor3 = Color3.fromRGB(255, 220, 90)
		cName.TextSize = 16
		cName.TextScaled = true
		cName.TextXAlignment = Enum.TextXAlignment.Left
		cName.ZIndex = 265
		cName.Parent = card

		local cDesc = Instance.new("TextLabel")
		cDesc.Size = UDim2.new(1, -14, 0, 48)
		cDesc.Position = UDim2.new(0, 7, 0, 30)
		cDesc.BackgroundColor3 = Color3.fromRGB(48, 38, 125)
		cDesc.BackgroundTransparency = 0.25
		cDesc.Font = Enum.Font.FredokaOne
		cDesc.Text = cDef.Description
		cDesc.TextColor3 = Color3.fromRGB(255, 255, 255)
		cDesc.TextSize = 15
		cDesc.TextWrapped = true
		cDesc.ZIndex = 265
		cDesc.Parent = card
		applyComicStyle(cDesc, 6, 1)
		CosmicUIJuice.ApplyResponsiveText(cDesc, 11, 15)

		local cBtn = Instance.new("TextButton")
		cBtn.Size = UDim2.new(1, -14, 0, 32)
		cBtn.Position = UDim2.new(0, 7, 1, -38)
		cBtn.Font = Enum.Font.Bangers
		cBtn.Text = "🔒 VERROUILLÉ"
		cBtn.TextColor3 = Color3.fromRGB(220, 225, 245)
		cBtn.TextSize = 16
		cBtn.ZIndex = 266
		cBtn.Parent = card
		CosmicUIJuice.StyleCandyButton(cBtn, "Slate", nil, nil, 8, 2)

		cBtn.MouseButton1Click:Connect(function()
			if isCosmeticBusy then return end
			if unlockedLoyaltyCosmetics[cId] == true then
				isCosmeticBusy = true
				CosmicSoundService.PlayUIClick()
				local okCall, res = pcall(function()
					return toggleLoyaltyCosmeticFunction:InvokeServer(cId)
				end)
				isCosmeticBusy = false
				if okCall and res and res.Success then
					CosmicSoundService.PlayPurchaseSuccess()
				else
					CosmicSoundService.PlayPurchaseFailed()
				end
			end
		end)

		cosmeticCards[cId] = { Card = card, Button = cBtn }
	end
end

-- Modale Retour « ⚡ CONDENSEUR HORS-LIGNE » (Apparaît si StoryQuestId > 3 et hors cinématique)
local offlineOverlay = Instance.new("Frame")
offlineOverlay.Name = "OfflineCondenserOverlay"
offlineOverlay.Size = UDim2.new(1, 0, 1, 0)
offlineOverlay.BackgroundColor3 = Color3.fromRGB(6, 3, 14)
offlineOverlay.BackgroundTransparency = 0.35
offlineOverlay.Visible = false
offlineOverlay.ZIndex = 270
offlineOverlay.Parent = screenGui

local offlineModal = Instance.new("Frame")
offlineModal.Name = "OfflineCondenserModal"
offlineModal.AnchorPoint = Vector2.new(0.5, 0.5)
offlineModal.Size = UDim2.new(0, 520, 0, 320)
offlineModal.Position = UDim2.new(0.5, 0, 0.5, 0)
offlineModal.BackgroundColor3 = Color3.fromRGB(16, 14, 34)
offlineModal.ZIndex = 272
offlineModal.Parent = offlineOverlay
applyComicStyle(offlineModal, 14, 4)
CosmicUIJuice.StyleModalShell(offlineModal, Color3.fromRGB(0, 220, 255))

local offlineTitle = Instance.new("TextLabel")
offlineTitle.Size = UDim2.new(1, -32, 0, 42)
offlineTitle.Position = UDim2.new(0, 16, 0, 12)
offlineTitle.BackgroundTransparency = 1
offlineTitle.Font = Enum.Font.Bangers
offlineTitle.Text = "⚡ CONDENSEUR HORS-LIGNE"
offlineTitle.TextColor3 = Color3.fromRGB(0, 245, 255)
offlineTitle.TextSize = 34
offlineTitle.ZIndex = 273
offlineTitle.Parent = offlineModal

local offlineSub = Instance.new("TextLabel")
offlineSub.Size = UDim2.new(1, -32, 0, 40)
offlineSub.Position = UDim2.new(0, 16, 0, 56)
offlineSub.BackgroundTransparency = 1
offlineSub.Font = Enum.Font.FredokaOne
offlineSub.Text = "Votre station a condensé l'énergie gravitationnelle pendant votre absence !"
offlineSub.TextColor3 = Color3.fromRGB(215, 230, 250)
offlineSub.TextSize = 16
offlineSub.TextWrapped = true
offlineSub.ZIndex = 273
offlineSub.Parent = offlineModal

local offlineInfoCard = Instance.new("Frame")
offlineInfoCard.Size = UDim2.new(1, -36, 0, 120)
offlineInfoCard.Position = UDim2.new(0, 18, 0, 106)
offlineInfoCard.BackgroundColor3 = Color3.fromRGB(58, 45, 145)
offlineInfoCard.ZIndex = 273
offlineInfoCard.Parent = offlineModal
applyComicStyle(offlineInfoCard, 10, 2.2)

local offlineStatsLbl = Instance.new("TextLabel")
offlineStatsLbl.Size = UDim2.new(1, -20, 0, 48)
offlineStatsLbl.Position = UDim2.new(0, 10, 0, 8)
offlineStatsLbl.BackgroundTransparency = 1
offlineStatsLbl.Font = Enum.Font.FredokaOne
offlineStatsLbl.Text = "Durée condensée : 0h 00m (Efficacité 20% • Cap 4h)"
offlineStatsLbl.TextColor3 = Color3.fromRGB(180, 220, 255)
offlineStatsLbl.TextSize = 16
offlineStatsLbl.TextWrapped = true
offlineStatsLbl.ZIndex = 274
offlineStatsLbl.Parent = offlineInfoCard

local offlineGainLbl = Instance.new("TextLabel")
offlineGainLbl.Size = UDim2.new(1, -20, 0, 52)
offlineGainLbl.Position = UDim2.new(0, 10, 0, 60)
offlineGainLbl.BackgroundTransparency = 1
offlineGainLbl.Font = Enum.Font.Bangers
offlineGainLbl.Text = "+$0"
offlineGainLbl.TextColor3 = Color3.fromRGB(0, 255, 160)
offlineGainLbl.TextSize = 42
offlineGainLbl.ZIndex = 274
offlineGainLbl.Parent = offlineInfoCard

local offlineClaimBtn = Instance.new("TextButton")
offlineClaimBtn.Name = "ClaimOfflineButton"
offlineClaimBtn.Size = UDim2.new(1, -36, 0, 48)
offlineClaimBtn.Position = UDim2.new(0, 18, 1, -66)
offlineClaimBtn.BackgroundColor3 = Color3.fromRGB(0, 235, 150)
offlineClaimBtn.Font = Enum.Font.Bangers
offlineClaimBtn.Text = "⚡ RÉCUPÉRER !"
offlineClaimBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
offlineClaimBtn.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
offlineClaimBtn.TextStrokeTransparency = 0.2
offlineClaimBtn.TextSize = 26
offlineClaimBtn.ZIndex = 275
offlineClaimBtn.Parent = offlineModal
applyComicStyle(offlineClaimBtn, 10, 3)

offlineClaimBtn.MouseButton1Click:Connect(function()
	if isOfflineClaimBusy then return end
	isOfflineClaimBusy = true
	CosmicSoundService.PlayUIClick()
	local okCall, res = pcall(function()
		return claimOfflineCondenserFunction:InvokeServer()
	end)
	isOfflineClaimBusy = false
	if okCall and res and res.Success then
		CosmicSoundService.PlayPurchaseSuccess()
		pendingOfflineReport = nil
		isOfflineModalOpen = false
		CosmicUIJuice.AnimateModalClose(offlineOverlay, offlineModal)
	else
		CosmicSoundService.PlayPurchaseFailed()
	end
end)

local function tryShowOfflineModal()
	if isOfflineModalOpen then return end
	if not pendingOfflineReport or pendingOfflineReport.Eligible ~= true or (tonumber(pendingOfflineReport.Credits) or 0) <= 0 then
		return
	end
	if storyQuestId <= 3 then
		return
	end
	if LocalPlayer:GetAttribute("IsInCinematic") == true then
		return
	end
	isOfflineModalOpen = true
	local cSec = tonumber(pendingOfflineReport.ClampedSeconds) or 0
	local eSec = tonumber(pendingOfflineReport.ElapsedSeconds) or cSec
	local hrs = math.floor(cSec / 3600)
	local mins = math.floor((cSec % 3600) / 60)
	local rawHrs = math.floor(eSec / 3600)
	local rawMins = math.floor((eSec % 3600) / 60)
	offlineStatsLbl.Text = string.format(
		"Absence : %dh %02dm • Condensé : %dh %02dm (20%% de $%s/min • Cap 4h)",
		rawHrs, rawMins, hrs, mins, NumberFormatter.Format(tonumber(pendingOfflineReport.TotalGPM) or 0)
	)
	local gainStr = NumberFormatter.Format(tonumber(pendingOfflineReport.Credits) or 0)
	offlineGainLbl.Text = "+$" .. gainStr
	offlineClaimBtn.Text = "⚡ RÉCUPÉRER +$" .. gainStr .. " !"
	CosmicUIJuice.AnimateModalOpen(offlineOverlay, offlineModal, 0.40)
end

LocalPlayer:GetAttributeChangedSignal("IsInCinematic"):Connect(function()
	if LocalPlayer:GetAttribute("IsInCinematic") ~= true then
		task.delay(0.35, tryShowOfflineModal)
	end
end)

-- Boucle de mise à jour du timer (chaque seconde)
local lastUpdate = 0
RunService.Heartbeat:Connect(function()
	local now = os.time()
	if now == lastUpdate then return end
	lastUpdate = now

	local elapsed = now - sessionStartTime
	local nextRewardTime = 0
	local claimableCount = 0

	for _, reward in ipairs(PlaytimeConfig.GetRewards()) do
		local isClaimed = (claimedPlaytime[reward.Id] == true) or (claimedPlaytime[tostring(reward.Id)] == true)
		local cardData = giftCards[reward.Id]

		if cardData then
			local cBorder = cardData.Card:FindFirstChild("CandyComicBorder") :: UIStroke?
			if isClaimed then
				CosmicUIJuice.SetCandyButtonPalette(cardData.Button, "Owned")
				cardData.Button.TextColor3 = Color3.fromRGB(255, 255, 255)
				cardData.Button.Text = "✅ RÉCLAMÉ"
				cardData.Button.AutoButtonColor = false
				if cBorder then cBorder.Color = Color3.fromRGB(0, 0, 0); cBorder.Thickness = 2.6 end
			elseif elapsed >= reward.Seconds then
				claimableCount += 1
				CosmicUIJuice.SetCandyButtonPalette(cardData.Button, "Buy")
				cardData.Button.TextColor3 = Color3.fromRGB(255, 255, 255)
				cardData.Button.Text = "🎁 RÉCLAMER !"
				cardData.Button.AutoButtonColor = true
				if cBorder then cBorder.Color = Color3.fromRGB(255, 230, 70); cBorder.Thickness = 3.5 end
			else
				local remaining = reward.Seconds - elapsed
				local mins = math.floor(remaining / 60)
				local secs = remaining % 60
				CosmicUIJuice.SetCandyButtonPalette(cardData.Button, "Slate")
				cardData.Button.TextColor3 = Color3.fromRGB(220, 220, 240)
				cardData.Button.Text = string.format("⏳ %02d:%02d", mins, secs)
				cardData.Button.AutoButtonColor = false
				if cBorder then cBorder.Color = Color3.fromRGB(0, 0, 0); cBorder.Thickness = 2.6 end

				if nextRewardTime == 0 then
					nextRewardTime = remaining
				end
			end
		end
	end

	-- Mise à jour de l'état Streak 7J & Paliers Hebdomadaires
	local sEval = DailyStreakConfig.EvaluateStreakState(streakDay, lastStreakClaimDayUtc, now)
	local streakClaimableCount = sEval.CanClaim and 1 or 0
	streakSummaryLbl.Text = string.format(
		"🔥 CYCLE 7J : JOUR %d/7  •  🏆 TOTAL FIDÉLITÉ : %d JOURS",
		sEval.EffectiveStreakDay, totalStreakDaysClaimed
	)
	if sEval.CanClaim then
		streakTimerLbl.Text = string.format("🎁 JOUR %d RÉCLAMABLE MAINTENANT !%s", sEval.NextClaimDay, sEval.IsCycleReset and " (Cycle réinitialisé — Total cumulé conservé !)" or "")
		streakTimerLbl.TextColor3 = Color3.fromRGB(0, 255, 170)
	else
		local rem = sEval.SecondsUntilNextClaim
		local hh = math.floor(rem / 3600)
		local mm = math.floor((rem % 3600) / 60)
		local ss = rem % 60
		streakTimerLbl.Text = string.format("⏳ Prochain jour (J%d) dans %02d:%02d:%02d  •  Fenêtre UTC 24h + 48h grâce", sEval.NextClaimDay, hh, mm, ss)
		streakTimerLbl.TextColor3 = Color3.fromRGB(200, 210, 235)
	end

	for dayIdx, dCard in pairs(dailyCards) do
		if sEval.CanClaim and dayIdx == sEval.NextClaimDay then
			CosmicUIJuice.SetCandyButtonPalette(dCard.Button, "Buy")
			dCard.Button.TextColor3 = Color3.fromRGB(255, 255, 255)
			dCard.Button.Text = "🎁 RÉCLAMER !"
			dCard.Button.AutoButtonColor = true
		elseif dayIdx <= sEval.EffectiveStreakDay then
			CosmicUIJuice.SetCandyButtonPalette(dCard.Button, "Owned")
			dCard.Button.TextColor3 = Color3.fromRGB(255, 255, 255)
			dCard.Button.Text = "✅ RÉCLAMÉ"
			dCard.Button.AutoButtonColor = false
		elseif not sEval.CanClaim and dayIdx == sEval.NextClaimDay then
			local rem = sEval.SecondsUntilNextClaim
			local hh = math.floor(rem / 3600)
			local mm = math.floor((rem % 3600) / 60)
			CosmicUIJuice.SetCandyButtonPalette(dCard.Button, "Indigo")
			dCard.Button.TextColor3 = Color3.fromRGB(255, 225, 110)
			dCard.Button.Text = string.format("⏳ %02dh%02dm", hh, mm)
			dCard.Button.AutoButtonColor = false
		else
			CosmicUIJuice.SetCandyButtonPalette(dCard.Button, "Slate")
			dCard.Button.TextColor3 = Color3.fromRGB(220, 225, 245)
			dCard.Button.Text = "🔒 JOUR " .. dayIdx
			dCard.Button.AutoButtonColor = false
		end
	end

	for daysReq, wCard in pairs(weeklyCards) do
		local isClaimed = (claimedWeeklyLoyalty[tostring(daysReq)] == true) or (claimedWeeklyLoyalty[daysReq] == true)
		local prog = math.min(totalStreakDaysClaimed, daysReq)
		wCard.ProgressLbl.Text = string.format("Progression : %d / %d Jours", prog, daysReq)
		if isClaimed then
			CosmicUIJuice.SetCandyButtonPalette(wCard.Button, "Owned")
			wCard.Button.TextColor3 = Color3.fromRGB(255, 255, 255)
			wCard.Button.Text = "✅ RÉCLAMÉ"
			wCard.Button.AutoButtonColor = false
		elseif totalStreakDaysClaimed >= daysReq then
			streakClaimableCount += 1
			CosmicUIJuice.SetCandyButtonPalette(wCard.Button, "Buy")
			wCard.Button.TextColor3 = Color3.fromRGB(255, 255, 255)
			wCard.Button.Text = "🎁 RÉCLAMER !"
			wCard.Button.AutoButtonColor = true
		else
			CosmicUIJuice.SetCandyButtonPalette(wCard.Button, "Slate")
			wCard.Button.TextColor3 = Color3.fromRGB(220, 225, 245)
			wCard.Button.Text = string.format("🔒 %d / %dJ", prog, daysReq)
			wCard.Button.AutoButtonColor = false
		end
	end

	for cId, cCard in pairs(cosmeticCards) do
		local isUnlocked = unlockedLoyaltyCosmetics[cId] == true
		local isEquipped = isUnlocked and (equippedLoyaltyCosmetics[cId] == true)
		if not isUnlocked then
			CosmicUIJuice.SetCandyButtonPalette(cCard.Button, "Slate")
			cCard.Button.TextColor3 = Color3.fromRGB(220, 225, 245)
			cCard.Button.Text = "🔒 VERROUILLÉ"
			cCard.Button.AutoButtonColor = false
		elseif isEquipped then
			CosmicUIJuice.SetCandyButtonPalette(cCard.Button, "Owned")
			cCard.Button.TextColor3 = Color3.fromRGB(255, 255, 255)
			cCard.Button.Text = "✅ ÉQUIPÉ"
			cCard.Button.AutoButtonColor = true
		else
			CosmicUIJuice.SetCandyButtonPalette(cCard.Button, "Gold")
			cCard.Button.TextColor3 = Color3.fromRGB(255, 255, 255)
			cCard.Button.Text = "✨ ÉQUIPER"
			cCard.Button.AutoButtonColor = true
		end
	end

	-- Badges de notification sur l'onglet Streak & le bouton HUD Playtime
	if streakClaimableCount > 0 then
		streakHudBadge.Text = tostring(streakClaimableCount)
		streakHudBadge.Visible = true
		tabStreakBadge.Text = tostring(streakClaimableCount)
		tabStreakBadge.Visible = true
	else
		streakHudBadge.Visible = false
		tabStreakBadge.Visible = false
	end

	-- Mettre à jour le bouton HUD
	local totalReady = claimableCount + streakClaimableCount
	if claimableCount > 0 then
		giftsHudBtn.BackgroundColor3 = Color3.fromRGB(255, 215, 0)
		giftsHudLabel.Text = string.format("PRÊT (%d)", totalReady)
	elseif streakClaimableCount > 0 then
		giftsHudBtn.BackgroundColor3 = Color3.fromRGB(255, 165, 30)
		giftsHudLabel.Text = "🔥 STREAK!"
	elseif nextRewardTime > 0 then
		local nMins = math.floor(nextRewardTime / 60)
		local nSecs = nextRewardTime % 60
		giftsHudBtn.BackgroundColor3 = Color3.fromRGB(255, 140, 0)
		giftsHudLabel.Text = string.format("%02d:%02d", nMins, nSecs)
	else
		giftsHudBtn.BackgroundColor3 = Color3.fromRGB(60, 140, 80)
		giftsHudLabel.Text = "COMPLET"
	end

	-- Mettre à jour les pilules de buffs actifs
	if activeBuffs.LuckBoostEndTime > now then
		local remLuck = activeBuffs.LuckBoostEndTime - now
		luckBuffPill.Text = string.format("🍀 LUCK x2 (%02d:%02d)", math.floor(remLuck / 60), remLuck % 60)
		luckBuffPill.Visible = true
	else
		luckBuffPill.Visible = false
	end

	if activeBuffs.SpeedBoostEndTime > now then
		local remSpeed = activeBuffs.SpeedBoostEndTime - now
		speedBuffPill.Text = string.format("⚡ VITESSE x2 (%02d:%02d)", math.floor(remSpeed / 60), remSpeed % 60)
		speedBuffPill.Visible = true
	else
		speedBuffPill.Visible = false
	end

	if activeBuffs.OverclockEndTime and (activeBuffs.OverclockEndTime > now) then
		local remOverclock = activeBuffs.OverclockEndTime - now
		overclockBuffPill.Text = string.format("⚡ SURCHARGE (%02ds)", remOverclock)
		overclockBuffPill.Visible = true
	else
		overclockBuffPill.Visible = false
	end

	local evEndTime = tonumber(activeBuffs.CosmicEventEndTime) or 0
	local evId = tostring(activeBuffs.CosmicEventId or "")
	if evEndTime > now and evId ~= "" then
		local remEv = evEndTime - now
		local evDef = CosmicEventsConfig.GetEventById(evId)
		local pillLabel = (evDef and evDef.PillText) or "🌌 ÉVÉNEMENT"
		cosmicEventPill.Text = string.format("%s (%02ds)", pillLabel, remEv)
		if evDef and evDef.ThemeColor then
			cosmicEventPill.BackgroundColor3 = evDef.ThemeColor
		end
		cosmicEventPill.Visible = true
	else
		cosmicEventPill.Visible = false
	end

	local friendCount = CoPlayConfig.ClampFriends(tonumber(activeBuffs.FriendCount))
	if friendCount >= 1 then
		local gpmPct = math.round((CoPlayConfig.GetGpmMultiplier(friendCount) - 1) * 100)
		local cryPct = math.round((CoPlayConfig.GetCrystalMultiplier(friendCount) - 1) * 100)
		friendsBuffPill.Text = string.format("👥 AMIS x%d (+%d%%⚡ +%d%%💎)", friendCount, gpmPct, cryPct)
		friendsBuffPill.Visible = true
	else
		friendsBuffPill.Visible = false
	end
end)

-- Synchronisation des données reçues du serveur
dataSyncEvent.OnClientEvent:Connect(function(data: any)
	if not data then return end
	if data.SessionStartTime then
		sessionStartTime = data.SessionStartTime
	end
	if data.ClaimedPlaytimeRewards then
		claimedPlaytime = data.ClaimedPlaytimeRewards
	end
	if data.QuantumShards ~= nil then
		quantumShards = data.QuantumShards
		shardsLabel.Text = string.format("💎 %s ÉCLATS", tostring(quantumShards))
	end
	if data.ActiveBuffs then
		activeBuffs = data.ActiveBuffs
	end
	if data.StreakDay ~= nil then
		streakDay = tonumber(data.StreakDay) or 0
	end
	if data.LastStreakClaimDayUtc ~= nil then
		lastStreakClaimDayUtc = tonumber(data.LastStreakClaimDayUtc) or 0
	end
	if data.TotalStreakDaysClaimed ~= nil then
		totalStreakDaysClaimed = tonumber(data.TotalStreakDaysClaimed) or 0
	end
	if data.ClaimedWeeklyLoyalty then
		claimedWeeklyLoyalty = data.ClaimedWeeklyLoyalty
	end
	if data.UnlockedLoyaltyCosmetics then
		unlockedLoyaltyCosmetics = data.UnlockedLoyaltyCosmetics
	end
	if data.EquippedLoyaltyCosmetics then
		equippedLoyaltyCosmetics = data.EquippedLoyaltyCosmetics
	end
	if data.StoryQuestId ~= nil then
		storyQuestId = tonumber(data.StoryQuestId) or 1
	end
	pendingOfflineReport = data.PendingOfflineReport
	tryShowOfflineModal()
end)

-- Pilier 3 : Demande native de Notification Opt-In après le 1er déblocage de la Dimension 3
questCinematicEvent.OnClientEvent:Connect(function(action: string)
	if action ~= "PromptNotificationOptIn" then return end
	task.spawn(function()
		local waitUntil = os.clock() + 45
		while LocalPlayer:GetAttribute("IsInCinematic") == true and os.clock() < waitUntil do
			task.wait(0.25)
		end
		if LocalPlayer:GetAttribute("IsInCinematic") == true then return end
		local okSvc, notifSvc = pcall(function()
			return game:GetService("ExperienceNotificationService")
		end)
		if not okSvc or not notifSvc then return end
		local okCan, canPrompt = pcall(function()
			return (notifSvc :: any):CanPromptOptInAsync()
		end)
		if okCan and canPrompt then
			pcall(function()
				(notifSvc :: any):PromptOptIn()
			end)
		end
	end)
end)

return true
