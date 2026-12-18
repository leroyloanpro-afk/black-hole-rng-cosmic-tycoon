--!strict
-- FriendsUIController.luau : Pilier 2 — Escadrille Co-Play & Invitation d'Amis Natifs
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SocialService = game:GetService("SocialService")

local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")

local CosmicConfig = ReplicatedStorage:WaitForChild("CosmicConfig")
local CoPlayConfig = require(CosmicConfig:WaitForChild("CoPlayConfig"))
local CosmicSoundService = require(script.Parent:WaitForChild("CosmicSoundService"))
local CosmicUIJuice = require(script.Parent:WaitForChild("CosmicUIJuice"))

local CosmicNetwork = ReplicatedStorage:WaitForChild("CosmicNetwork")
local dataSyncEvent = CosmicNetwork:WaitForChild("DataSyncEvent") :: RemoteEvent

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

local currentFriendCount = 0
local currentFriendNames: { string } = {}
local isModalOpen = false

local screenGui = PlayerGui:WaitForChild("CosmicHUD") :: ScreenGui

-- 1. Bouton HUD Rail Gauche 2x3 — Col 1, Row 2
local friendsHudBtn = Instance.new("TextButton")
friendsHudBtn.Name = "FriendsHUDButton"
friendsHudBtn.AnchorPoint = Vector2.new(0, 0)
friendsHudBtn.Size = UDim2.new(0, 78, 0, 78)
friendsHudBtn.Position = UDim2.new(0, 102, 0, 416)
friendsHudBtn.ZIndex = 5
friendsHudBtn.Parent = screenGui
local friendsHudLabel = CosmicUIJuice.StyleCandyTileButton(friendsHudBtn, "rbxassetid://103845677065397", "AMIS", "Mint", 40)

local friendsPctBadge = Instance.new("TextLabel")
friendsPctBadge.Name = "FriendsPctBadge"
friendsPctBadge.AnchorPoint = Vector2.new(1, 0)
friendsPctBadge.Size = UDim2.new(0, 0, 0, 18)
friendsPctBadge.AutomaticSize = Enum.AutomaticSize.X
friendsPctBadge.Position = UDim2.new(1, 4, 0, -5)
friendsPctBadge.BackgroundColor3 = Color3.fromRGB(16, 120, 85)
friendsPctBadge.Font = Enum.Font.Bangers
friendsPctBadge.Text = "+0%"
friendsPctBadge.TextColor3 = Color3.fromRGB(255, 255, 255)
friendsPctBadge.TextSize = 12
friendsPctBadge.Visible = false
friendsPctBadge.ZIndex = 8
friendsPctBadge.Parent = friendsHudBtn
applyComicStyle(friendsPctBadge, 8, 2)
do
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 5)
	pad.PaddingRight = UDim.new(0, 5)
	pad.Parent = friendsPctBadge
end

CosmicUIJuice.OnViewportChanged(function()
	local m = CosmicUIJuice.GetHudLayoutMetrics(screenGui)
	friendsHudBtn.Size = UDim2.new(0, m.TileSize, 0, m.TileSize)
	friendsHudBtn.Position = UDim2.new(0, m.LeftX + m.TileSize + m.TileGap, 0, m.LeftBaseY + (m.TileSize + m.TileGap) * 2)
end)

-- 2. Modale Compacte Escadrille Co-Play
local modalOverlay = Instance.new("Frame")
modalOverlay.Name = "FriendsModalOverlay"
modalOverlay.Size = UDim2.new(1, 0, 1, 0)
modalOverlay.BackgroundColor3 = Color3.fromRGB(6, 3, 14)
modalOverlay.BackgroundTransparency = 0.35
modalOverlay.Visible = false
modalOverlay.ZIndex = 260
modalOverlay.Parent = screenGui

local modal = Instance.new("Frame")
modal.Name = "FriendsModal"
modal.AnchorPoint = Vector2.new(0.5, 0.5)
modal.Size = UDim2.new(0.62, 0, 0.68, 0)
modal.Position = UDim2.new(0.5, 0, 0.5, 0)
modal.ZIndex = 262
modal.Parent = modalOverlay
CosmicUIJuice.StyleModalShell(modal, Color3.fromRGB(35, 220, 165), "Mint")

local sizeConstraint = Instance.new("UISizeConstraint")
sizeConstraint.MaxSize = Vector2.new(760, 520)
sizeConstraint.MinSize = Vector2.new(520, 380)
sizeConstraint.Parent = modal
CosmicUIJuice.OnViewportChanged(function()
	CosmicUIJuice.ClampModalSize(sizeConstraint, CosmicUIJuice.GetLogicalViewport(screenGui), 520, 380)
end)

local headerTitle = Instance.new("TextLabel")
headerTitle.Size = UDim2.new(1, -80, 0, 36)
headerTitle.Position = UDim2.new(0, 18, 0, 12)
headerTitle.BackgroundTransparency = 1
headerTitle.Font = Enum.Font.Bangers
headerTitle.Text = "👥 ESCADRILLE CO-PLAY"
headerTitle.TextColor3 = Color3.fromRGB(60, 255, 170)
headerTitle.TextSize = 32
headerTitle.TextXAlignment = Enum.TextXAlignment.Left
headerTitle.ZIndex = 263
headerTitle.Parent = modal
CosmicUIJuice.ApplyResponsiveText(headerTitle, 16, 32)

local subTitle = Instance.new("TextLabel")
subTitle.Size = UDim2.new(1, -36, 0, 22)
subTitle.Position = UDim2.new(0, 18, 0, 48)
subTitle.BackgroundTransparency = 1
subTitle.Font = Enum.Font.FredokaOne
subTitle.Text = "Joue avec tes amis Roblox dans la même session pour cumuler jusqu'à +20% GPM, +32% Luck & +32% Cristaux !"
subTitle.TextColor3 = Color3.fromRGB(235, 245, 255)
subTitle.TextSize = 17
subTitle.TextXAlignment = Enum.TextXAlignment.Left
subTitle.ZIndex = 263
subTitle.Parent = modal
CosmicUIJuice.ApplyResponsiveText(subTitle, 13, 17)

local closeBtn = Instance.new("TextButton")
closeBtn.Size = CosmicUIJuice.IsTouchDevice() and UDim2.new(0, 44, 0, 44) or UDim2.new(0, 42, 0, 36)
closeBtn.Position = UDim2.new(1, -54, 0, 12)
closeBtn.Font = Enum.Font.Bangers
closeBtn.Text = "X"
closeBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
closeBtn.TextSize = 26
closeBtn.ZIndex = 265
closeBtn.Parent = modal
CosmicUIJuice.StyleCandyButton(closeBtn, "Red", nil, nil, 10, 2.8)

-- Grille des 4 paliers
local tiersContainer = Instance.new("Frame")
tiersContainer.Name = "TiersContainer"
tiersContainer.Size = UDim2.new(1, -36, 0, 134)
tiersContainer.Position = UDim2.new(0, 18, 0, 80)
tiersContainer.BackgroundTransparency = 1
tiersContainer.ZIndex = 263
tiersContainer.Parent = modal

local tiersGrid = Instance.new("UIGridLayout")
tiersGrid.CellSize = UDim2.new(0.235, 0, 1, 0)
tiersGrid.CellPadding = UDim2.new(0.02, 0, 0, 0)
tiersGrid.SortOrder = Enum.SortOrder.LayoutOrder
tiersGrid.Parent = tiersContainer

local tierCards: { [number]: { Frame: Frame, StatusLabel: TextLabel, Stroke: UIStroke? } } = {}

for tierIdx = 1, CoPlayConfig.MAX_FRIENDS do
	local card = CosmicUIJuice.CreateCandyBanner(tiersContainer, UDim2.new(0, 100, 0, 134), nil, "DarkCandy", nil, nil, 12, 2.8)
	card.Name = "TierCard_" .. tostring(tierIdx)
	card.LayoutOrder = tierIdx
	card.ZIndex = 264
	local cardStroke = card:FindFirstChild("CandyComicBorder") :: UIStroke?

	local titleLbl = Instance.new("TextLabel")
	titleLbl.Size = UDim2.new(1, -10, 0, 28)
	titleLbl.Position = UDim2.new(0, 5, 0, 8)
	titleLbl.BackgroundTransparency = 1
	titleLbl.Font = Enum.Font.Bangers
	titleLbl.Text = string.format("👥 %d %s", tierIdx, tierIdx == 1 and "AMI" or "AMIS")
	titleLbl.TextColor3 = Color3.fromRGB(255, 215, 0)
	titleLbl.TextSize = 20
	titleLbl.ZIndex = 265
	titleLbl.Parent = card
	CosmicUIJuice.ApplyResponsiveText(titleLbl, 12, 20)

	local gpmPct = math.round((CoPlayConfig.GetGpmMultiplier(tierIdx) - 1) * 100)
	local luckPct = math.round((CoPlayConfig.GetLuckMultiplier(tierIdx) - 1) * 100)
	local cryPct = math.round((CoPlayConfig.GetCrystalMultiplier(tierIdx) - 1) * 100)

	local bonusLbl = Instance.new("TextLabel")
	bonusLbl.Size = UDim2.new(1, -12, 0, 62)
	bonusLbl.Position = UDim2.new(0, 6, 0, 38)
	bonusLbl.BackgroundTransparency = 1
	bonusLbl.Font = Enum.Font.FredokaOne
	bonusLbl.Text = string.format("⚡ +%d%% GPM\n🍀 +%d%% Luck\n💎 +%d%% Cristaux", gpmPct, luckPct, cryPct)
	bonusLbl.TextColor3 = Color3.fromRGB(240, 248, 255)
	bonusLbl.TextSize = 17
	bonusLbl.ZIndex = 265
	bonusLbl.Parent = card
	CosmicUIJuice.ApplyResponsiveText(bonusLbl, 13, 17)

	local statusLbl = Instance.new("TextLabel")
	statusLbl.Size = UDim2.new(1, -12, 0, 22)
	statusLbl.Position = UDim2.new(0, 6, 1, -28)
	statusLbl.BackgroundColor3 = Color3.fromRGB(32, 22, 72)
	statusLbl.Font = Enum.Font.Bangers
	statusLbl.Text = "VERROUILLÉ"
	statusLbl.TextColor3 = Color3.fromRGB(235, 240, 255)
	statusLbl.TextSize = 16
	statusLbl.ZIndex = 265
	statusLbl.Parent = card
	applyComicStyle(statusLbl, 6, 1.5, Color3.fromRGB(0, 0, 0))
	CosmicUIJuice.ApplyResponsiveText(statusLbl, 12, 16)

	tierCards[tierIdx] = {
		Frame = card,
		StatusLabel = statusLbl,
		Stroke = cardStroke,
	}
end

-- Liste des amis connectés
local friendsListTitle = Instance.new("TextLabel")
friendsListTitle.Size = UDim2.new(1, -36, 0, 24)
friendsListTitle.Position = UDim2.new(0, 18, 0, 226)
friendsListTitle.BackgroundTransparency = 1
friendsListTitle.Font = Enum.Font.Bangers
friendsListTitle.Text = "🛰️ AMIS CONNECTÉS DANS LA SESSION (0/4)"
friendsListTitle.TextColor3 = Color3.fromRGB(0, 240, 255)
friendsListTitle.TextSize = 20
friendsListTitle.TextXAlignment = Enum.TextXAlignment.Left
friendsListTitle.ZIndex = 263
friendsListTitle.Parent = modal
CosmicUIJuice.ApplyResponsiveText(friendsListTitle, 12, 20)

local friendsListBox = Instance.new("ScrollingFrame")
friendsListBox.Name = "ConnectedFriendsList"
friendsListBox.Size = UDim2.new(1, -36, 1, -326)
friendsListBox.Position = UDim2.new(0, 18, 0, 254)
friendsListBox.BackgroundColor3 = Color3.fromRGB(52, 42, 135)
friendsListBox.BackgroundTransparency = 0.2
friendsListBox.ScrollBarThickness = 5
friendsListBox.AutomaticCanvasSize = Enum.AutomaticSize.Y
friendsListBox.CanvasSize = UDim2.new(0, 0, 0, 0)
friendsListBox.ZIndex = 263
friendsListBox.Parent = modal
applyComicStyle(friendsListBox, 10, 2.5, Color3.fromRGB(0, 0, 0))

local listLayout = Instance.new("UIListLayout")
listLayout.Padding = UDim.new(0, 6)
listLayout.SortOrder = Enum.SortOrder.LayoutOrder
listLayout.Parent = friendsListBox

local listPad = Instance.new("UIPadding")
listPad.PaddingTop = UDim.new(0, 8)
listPad.PaddingBottom = UDim.new(0, 8)
listPad.PaddingLeft = UDim.new(0, 10)
listPad.PaddingRight = UDim.new(0, 10)
listPad.Parent = friendsListBox

-- Bouton Inviter des Amis (SocialService)
local inviteBtn = Instance.new("TextButton")
inviteBtn.Name = "InviteFriendsButton"
inviteBtn.Size = UDim2.new(1, -36, 0, 48)
inviteBtn.Position = UDim2.new(0, 18, 1, -62)
inviteBtn.Font = Enum.Font.Bangers
inviteBtn.Text = "📨 INVITER DES AMIS ROBLOX"
inviteBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
inviteBtn.TextSize = 24
inviteBtn.ZIndex = 265
inviteBtn.Parent = modal
CosmicUIJuice.StyleCandyButton(inviteBtn, "Buy", nil, nil, 10, 3)
CosmicUIJuice.ApplyResponsiveText(inviteBtn, 14, 24)

local function refreshUI()
	local count = CoPlayConfig.ClampFriends(currentFriendCount)
	local gpmPct = math.round((CoPlayConfig.GetGpmMultiplier(count) - 1) * 100)

	if count >= 1 then
		CosmicUIJuice.SetCandyButtonPalette(friendsHudBtn, "Emerald")
		friendsHudLabel.Text = string.format("AMIS +%d%%", gpmPct)
		friendsPctBadge.Text = string.format("+%d%%", gpmPct)
		friendsPctBadge.Visible = true
	else
		CosmicUIJuice.SetCandyButtonPalette(friendsHudBtn, "Mint")
		friendsHudLabel.Text = "AMIS"
		friendsPctBadge.Visible = false
	end

	friendsListTitle.Text = string.format("🛰️ AMIS CONNECTÉS DANS LA SESSION (%d/%d)", count, CoPlayConfig.MAX_FRIENDS)

	for tierIdx, entry in pairs(tierCards) do
		local unlocked = (count >= tierIdx)
		if unlocked then
			CosmicUIJuice.SetCandyBannerPalette(entry.Frame, "Emerald")
			if entry.Stroke then
				entry.Stroke.Color = Color3.fromRGB(255, 235, 95)
			end
			entry.StatusLabel.BackgroundColor3 = Color3.fromRGB(25, 195, 105)
			entry.StatusLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
			entry.StatusLabel.Text = "✅ ACTIF"
		else
			CosmicUIJuice.SetCandyBannerPalette(entry.Frame, "Indigo")
			if entry.Stroke then
				entry.Stroke.Color = Color3.fromRGB(0, 0, 0)
			end
			entry.StatusLabel.BackgroundColor3 = Color3.fromRGB(58, 45, 130)
			entry.StatusLabel.TextColor3 = Color3.fromRGB(220, 225, 255)
			entry.StatusLabel.Text = "VERROUILLÉ"
		end
	end

	for _, child in ipairs(friendsListBox:GetChildren()) do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end

	if #currentFriendNames == 0 then
		local emptyLbl = Instance.new("TextLabel")
		emptyLbl.Size = UDim2.new(1, 0, 0, 36)
		emptyLbl.BackgroundTransparency = 1
		emptyLbl.Font = Enum.Font.FredokaOne
		emptyLbl.Text = "Aucun ami connecté dans cette session. Invite des amis pour activer le bonus Escadrille !"
		emptyLbl.TextColor3 = Color3.fromRGB(230, 240, 255)
		emptyLbl.TextSize = 15
		emptyLbl.TextWrapped = true
		emptyLbl.ZIndex = 264
		emptyLbl.Parent = friendsListBox
	else
		for idx, name in ipairs(currentFriendNames) do
			local row = Instance.new("TextLabel")
			row.LayoutOrder = idx
			row.Size = UDim2.new(1, 0, 0, 28)
			row.BackgroundColor3 = Color3.fromRGB(30, 175, 115)
			row.Font = Enum.Font.FredokaOne
			row.Text = string.format("  🟢 %s  —  Escadrille Active", tostring(name))
			row.TextColor3 = Color3.fromRGB(255, 255, 255)
			row.TextSize = 15
			row.TextXAlignment = Enum.TextXAlignment.Left
			row.ZIndex = 264
			row.Parent = friendsListBox
			applyComicStyle(row, 6, 1.5, Color3.fromRGB(0, 0, 0))
		end
	end
end

local function toggleModal(openState: boolean)
	isModalOpen = openState
	if isModalOpen then
		refreshUI()
		CosmicUIJuice.AnimateModalOpen(modalOverlay, modal, 0.35)
	else
		CosmicUIJuice.AnimateModalClose(modalOverlay, modal)
	end
end

friendsHudBtn.MouseButton1Click:Connect(function()
	CosmicSoundService.PlayUIClick()
	toggleModal(not isModalOpen)
end)

closeBtn.MouseButton1Click:Connect(function()
	CosmicSoundService.PlayUIClick()
	toggleModal(false)
end)

inviteBtn.MouseButton1Click:Connect(function()
	CosmicSoundService.PlayUIClick()
	local okCan, canSend = pcall(function()
		return SocialService:CanSendGameInviteAsync(LocalPlayer)
	end)
	if okCan and canSend then
		local inviteOptions = Instance.new("ExperienceInviteOptions")
		inviteOptions.PromptMessage = "Invite tes amis dans ton Escadrille Co-Play pour gagner jusqu'à +20% GPM et +32% Luck & Cristaux !"
		pcall(function()
			SocialService:PromptGameInvite(LocalPlayer, inviteOptions)
		end)
	else
		inviteBtn.Text = "⚠️ INVITATIONS INDISPONIBLES EN STUDIO"
		task.delay(2.5, function()
			inviteBtn.Text = "📨 INVITER DES AMIS ROBLOX"
		end)
	end
end)

dataSyncEvent.OnClientEvent:Connect(function(data: any)
	if not data or not data.ActiveBuffs then
		return
	end
	currentFriendCount = tonumber(data.ActiveBuffs.FriendCount) or 0
	if typeof(data.ActiveBuffs.FriendNames) == "table" then
		currentFriendNames = data.ActiveBuffs.FriendNames
	else
		currentFriendNames = {}
	end
	refreshUI()
end)

refreshUI()
return true
