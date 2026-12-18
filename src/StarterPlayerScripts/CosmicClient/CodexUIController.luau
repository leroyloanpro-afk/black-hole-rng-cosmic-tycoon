--!strict
-- CodexUIController.luau : Interface épurée du Codex des Singularités (15 espèces/Dim + 6 pastilles de mutation + Claim All)
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local ProximityPromptService = game:GetService("ProximityPromptService")

local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")

local CosmicConfig = ReplicatedStorage:WaitForChild("CosmicConfig")
local CodexConfig = require(CosmicConfig:WaitForChild("CodexConfig"))
local BlackHolesConfig = require(CosmicConfig:WaitForChild("BlackHolesConfig"))
local CosmicSoundService = require(script.Parent:WaitForChild("CosmicSoundService"))
local CosmicUIJuice = require(script.Parent:WaitForChild("CosmicUIJuice"))

local CosmicNetwork = ReplicatedStorage:WaitForChild("CosmicNetwork")
local dataSyncEvent = CosmicNetwork:WaitForChild("DataSyncEvent") :: RemoteEvent
local claimCodexRewardFunction = CosmicNetwork:WaitForChild("ClaimCodexRewardFunction") :: RemoteFunction
local claimCodexMilestoneFunction = CosmicNetwork:WaitForChild("ClaimCodexMilestoneFunction") :: RemoteFunction
local claimAllCodexRewardsFunction = CosmicNetwork:WaitForChild("ClaimAllCodexRewardsFunction") :: RemoteFunction

local MUTATION_SHORT_LABELS: { [string]: string } = {
	Normal = "Std",
	Ionized = "⚡",
	ComicFoil = "✨",
	Glitch = "👾",
	Inked = "✒️",
	Antimatter = "🌌",
}

local function applyComicStyle(guiObj: GuiObject, cornerRadius: number, strokeThickness: number, strokeColor: Color3?)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, cornerRadius)
	corner.Parent = guiObj

	if strokeThickness > 0 then
		local stroke = Instance.new("UIStroke")
		stroke.Thickness = strokeThickness
		stroke.Color = strokeColor or Color3.fromRGB(0, 0, 0)
		stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		stroke.Parent = guiObj
	end
end

local function applyTextStroke(label: TextLabel | TextButton)
	label.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
	label.TextStrokeTransparency = 0.2
end

-- État local du joueur
local localCodex: { [string]: boolean } = {}
local claimedRewards: { [string]: boolean } = {}
local claimedMilestones: { [any]: boolean } = {}
local totalDiscovered = 0
local totalEntries = CodexConfig.GetTotalEntriesCount() -- 1365
local currentDimension = 1
local activeTab = "Dim1" -- "Dim1".."Dim15" ou "Apex"
local renderedTab: string? = nil
local userSelectedTab = false
local isClaiming = false
local codexDirty = true

-- 1. ScreenGui principal & Bouton HUD
local screenGui = PlayerGui:WaitForChild("CosmicHUD") :: ScreenGui

local codexHudBtn = Instance.new("TextButton")
codexHudBtn.Name = "CodexHUDButton"
codexHudBtn.AnchorPoint = Vector2.new(0, 0)
codexHudBtn.Size = UDim2.new(0, 78, 0, 78)
codexHudBtn.Position = UDim2.new(0, 14, 0, 328)
codexHudBtn.ZIndex = 5
codexHudBtn.Parent = screenGui
local codexHudLabel = CosmicUIJuice.StyleCandyTileButton(codexHudBtn, "rbxassetid://81065895367797", "CODEX", "Cyan", 40)

local codexCountBadge = Instance.new("TextLabel")
codexCountBadge.Name = "CodexCountBadge"
codexCountBadge.AnchorPoint = Vector2.new(1, 0)
codexCountBadge.Size = UDim2.new(0, 0, 0, 18)
codexCountBadge.AutomaticSize = Enum.AutomaticSize.X
codexCountBadge.Position = UDim2.new(1, 4, 0, -5)
codexCountBadge.BackgroundColor3 = Color3.fromRGB(20, 30, 72)
codexCountBadge.Font = Enum.Font.Bangers
codexCountBadge.Text = "0/" .. tostring(totalEntries)
codexCountBadge.TextColor3 = Color3.fromRGB(140, 245, 255)
codexCountBadge.TextSize = 15
codexCountBadge.ZIndex = 8
codexCountBadge.Parent = codexHudBtn
applyComicStyle(codexCountBadge, 8, 2)
do
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 5)
	pad.PaddingRight = UDim.new(0, 5)
	pad.Parent = codexCountBadge
end

CosmicUIJuice.OnViewportChanged(function()
	local m = CosmicUIJuice.GetHudLayoutMetrics(screenGui)
	codexHudBtn.Size = UDim2.new(0, m.TileSize, 0, m.TileSize)
	codexHudBtn.Position = UDim2.new(0, m.LeftX, 0, m.LeftBaseY + m.TileSize + m.TileGap)
end)

-- 2. Overlay & Fenêtre Modale
local codexOverlay = Instance.new("Frame")
codexOverlay.Name = "CodexModalOverlay"
codexOverlay.Size = UDim2.new(1, 0, 1, 0)
codexOverlay.Position = UDim2.new(0, 0, 0, 0)
codexOverlay.BackgroundColor3 = Color3.fromRGB(6, 3, 14)
codexOverlay.BackgroundTransparency = 0.35
codexOverlay.Visible = false
codexOverlay.ZIndex = 250
codexOverlay.Parent = screenGui

local modal = Instance.new("Frame")
modal.Name = "CodexModal"
modal.AnchorPoint = Vector2.new(0.5, 0.5)
modal.Size = UDim2.new(0.88, 0, 0.90, 0)
modal.Position = UDim2.new(0.5, 0, 0.5, 0)
modal.ZIndex = 252
modal.Parent = codexOverlay
CosmicUIJuice.StyleModalShell(modal, Color3.fromRGB(40, 200, 248), "CandyShell")

local sizeConstraint = Instance.new("UISizeConstraint")
sizeConstraint.MaxSize = Vector2.new(1280, 760)
sizeConstraint.MinSize = Vector2.new(700, 460)
sizeConstraint.Parent = modal
CosmicUIJuice.OnViewportChanged(function()
	CosmicUIJuice.ClampModalSize(sizeConstraint, CosmicUIJuice.GetLogicalViewport(screenGui), 700, 460)
end)

-- Header : Titre + Bouton Tout Réclamer + Fermer
local headerTitle = Instance.new("TextLabel")
headerTitle.Name = "HeaderTitle"
headerTitle.Size = UDim2.new(1, -290, 0, 36)
headerTitle.Position = UDim2.new(0, 16, 0, 8)
headerTitle.BackgroundTransparency = 1
headerTitle.Font = Enum.Font.Bangers
headerTitle.Text = "📖 CODEX DES SINGULARITÉS"
headerTitle.TextColor3 = Color3.fromRGB(255, 255, 255)
headerTitle.TextSize = 30
headerTitle.TextXAlignment = Enum.TextXAlignment.Left
headerTitle.ZIndex = 253
headerTitle.Parent = modal
applyTextStroke(headerTitle)
CosmicUIJuice.ApplyResponsiveText(headerTitle, 16, 30)

local isTouchCodex = CosmicUIJuice.IsTouchDevice()
local claimAllBtn = Instance.new("TextButton")
claimAllBtn.Name = "ClaimAllBtn"
claimAllBtn.Size = UDim2.new(0, 210, 0, isTouchCodex and 44 or 34)
claimAllBtn.Position = UDim2.new(1, -274, 0, 9)
claimAllBtn.Font = Enum.Font.Bangers
claimAllBtn.Text = "✅ TOUT RÉCLAMÉ"
claimAllBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
claimAllBtn.TextSize = 20
claimAllBtn.ZIndex = 255
claimAllBtn.Parent = modal
CosmicUIJuice.StyleCandyButton(claimAllBtn, "Slate", nil, nil, 10, 2.5)

local closeBtn = Instance.new("TextButton")
closeBtn.Name = "CloseBtn"
closeBtn.Size = isTouchCodex and UDim2.new(0, 44, 0, 44) or UDim2.new(0, 42, 0, 34)
closeBtn.Position = UDim2.new(1, -56, 0, 9)
closeBtn.Font = Enum.Font.Bangers
closeBtn.Text = "X"
closeBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
closeBtn.TextSize = 26
closeBtn.ZIndex = 255
closeBtn.Parent = modal
CosmicUIJuice.StyleCandyButton(closeBtn, "Red", nil, nil, 10, 2.8)

-- Barre de Progression Globale
local progressTrack = Instance.new("Frame")
progressTrack.Name = "ProgressTrack"
progressTrack.Size = UDim2.new(1, -32, 0, 22)
progressTrack.Position = UDim2.new(0, 16, 0, 48)
progressTrack.BackgroundColor3 = Color3.fromRGB(28, 20, 68)
progressTrack.ZIndex = 253
progressTrack.Parent = modal
applyComicStyle(progressTrack, 8, 2.2)

local progressFill = Instance.new("Frame")
progressFill.Name = "Fill"
progressFill.Size = UDim2.new(0, 0, 1, 0)
progressFill.BackgroundColor3 = Color3.fromRGB(0, 220, 175)
progressFill.BorderSizePixel = 0
progressFill.ZIndex = 254
progressFill.Parent = progressTrack
local pCorner = Instance.new("UICorner")
pCorner.CornerRadius = UDim.new(0, 5)
pCorner.Parent = progressFill

local progressLabel = Instance.new("TextLabel")
progressLabel.Name = "ProgressLabel"
progressLabel.Size = UDim2.new(1, 0, 1, 0)
progressLabel.BackgroundTransparency = 1
progressLabel.Font = Enum.Font.Bangers
progressLabel.Text = string.format("0 / %d DÉCOUVERTES (0%%) • 🍀 +0%% LUCK", totalEntries)
progressLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
progressLabel.TextSize = 17
progressLabel.ZIndex = 255
progressLabel.Parent = progressTrack
applyTextStroke(progressLabel)

-- Barre des 6 Paliers de Maîtrise (Milestones)
local milestoneBar = Instance.new("Frame")
milestoneBar.Name = "MilestoneBar"
milestoneBar.Size = UDim2.new(1, -32, 0, 52)
milestoneBar.Position = UDim2.new(0, 16, 0, 76)
milestoneBar.BackgroundTransparency = 1
milestoneBar.ZIndex = 253
milestoneBar.Parent = modal

-- Barre de Sélection des Dimensions (D1..D15 + 👑 APEX)
local dimTabBar = Instance.new("ScrollingFrame")
dimTabBar.Name = "DimTabBar"
dimTabBar.Size = UDim2.new(1, -32, 0, 34)
dimTabBar.Position = UDim2.new(0, 16, 0, 134)
dimTabBar.BackgroundTransparency = 1
dimTabBar.ScrollBarThickness = 2
dimTabBar.ScrollBarImageColor3 = Color3.fromRGB(255, 215, 0)
dimTabBar.ScrollingDirection = Enum.ScrollingDirection.X
dimTabBar.AutomaticCanvasSize = Enum.AutomaticSize.X
dimTabBar.CanvasSize = UDim2.new(0, 0, 0, 0)
dimTabBar.ZIndex = 253
dimTabBar.Parent = modal

local dimTabLayout = Instance.new("UIListLayout")
dimTabLayout.FillDirection = Enum.FillDirection.Horizontal
dimTabLayout.Padding = UDim.new(0, 6)
dimTabLayout.SortOrder = Enum.SortOrder.LayoutOrder
dimTabLayout.VerticalAlignment = Enum.VerticalAlignment.Center
dimTabLayout.Parent = dimTabBar

-- Bannière de Progression Dimensionnelle
local dimBanner = Instance.new("Frame")
dimBanner.Name = "DimensionProgressionBanner"
dimBanner.Size = UDim2.new(1, -32, 0, 32)
dimBanner.Position = UDim2.new(0, 16, 0, 174)
dimBanner.BackgroundColor3 = Color3.fromRGB(65, 80, 215)
dimBanner.ZIndex = 253
dimBanner.Parent = modal
applyComicStyle(dimBanner, 8, 2.2, Color3.fromRGB(0, 0, 0))

local dimTitle = Instance.new("TextLabel")
dimTitle.Name = "DimTitle"
dimTitle.Size = UDim2.new(0, 270, 1, 0)
dimTitle.Position = UDim2.new(0, 10, 0, 0)
dimTitle.BackgroundTransparency = 1
dimTitle.Font = Enum.Font.Bangers
dimTitle.Text = "🌌 DIMENSION 1 (T1-T3) : 0 / 90 (0%)"
dimTitle.TextColor3 = Color3.fromRGB(255, 255, 255)
dimTitle.TextSize = 18
dimTitle.TextXAlignment = Enum.TextXAlignment.Left
dimTitle.ZIndex = 254
dimTitle.Parent = dimBanner
applyTextStroke(dimTitle)

local dimTrack = Instance.new("Frame")
dimTrack.Name = "DimTrack"
dimTrack.Size = UDim2.new(1, -550, 0, 14)
dimTrack.Position = UDim2.new(0, 285, 0.5, -7)
dimTrack.BackgroundColor3 = Color3.fromRGB(38, 28, 105)
dimTrack.ZIndex = 254
dimTrack.Parent = dimBanner
applyComicStyle(dimTrack, 6, 1.5)

local dimFill = Instance.new("Frame")
dimFill.Name = "Fill"
dimFill.Size = UDim2.new(0, 0, 1, 0)
dimFill.BackgroundColor3 = Color3.fromRGB(255, 170, 0)
dimFill.BorderSizePixel = 0
dimFill.ZIndex = 255
dimFill.Parent = dimTrack
local dfCorner = Instance.new("UICorner")
dfCorner.CornerRadius = UDim.new(0, 4)
dfCorner.Parent = dimFill

local dimReqLabel = Instance.new("TextLabel")
dimReqLabel.Name = "DimReqLabel"
dimReqLabel.Size = UDim2.new(0, 250, 1, 0)
dimReqLabel.Position = UDim2.new(1, -260, 0, 0)
dimReqLabel.BackgroundTransparency = 1
dimReqLabel.Font = Enum.Font.Bangers
dimReqLabel.Text = "🔒 SEUIL : Base 0/3 • Total 0/5"
dimReqLabel.TextColor3 = Color3.fromRGB(255, 200, 80)
dimReqLabel.TextSize = 16
dimReqLabel.TextXAlignment = Enum.TextXAlignment.Right
dimReqLabel.ZIndex = 254
dimReqLabel.Parent = dimBanner
applyTextStroke(dimReqLabel)

-- Grille Défilante du Codex
local scroll = Instance.new("ScrollingFrame")
scroll.Name = "CodexScroll"
scroll.Size = UDim2.new(1, -32, 1, -218)
scroll.Position = UDim2.new(0, 16, 0, 210)
scroll.BackgroundTransparency = 1
scroll.ScrollBarThickness = 6
scroll.ScrollBarImageColor3 = Color3.fromRGB(255, 215, 0)
scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
scroll.CanvasSize = UDim2.new(0, 0, 0, 0)
scroll.ZIndex = 253
scroll.Parent = modal

local scrollLayout = Instance.new("UIListLayout")
scrollLayout.Name = "ScrollLayout"
scrollLayout.Padding = UDim.new(0, 10)
scrollLayout.SortOrder = Enum.SortOrder.LayoutOrder
scrollLayout.Parent = scroll

-- Pop-up d'inspection de Lore
local detailPopup = Instance.new("Frame")
detailPopup.Name = "DetailPopup"
detailPopup.AnchorPoint = Vector2.new(0.5, 0.5)
detailPopup.Size = UDim2.new(0.84, 0, 0.80, 0)
detailPopup.Position = UDim2.new(0.5, 0, 0.5, 0)
detailPopup.Visible = false
detailPopup.ZIndex = 300
detailPopup.Parent = codexOverlay
CosmicUIJuice.StyleModalShell(detailPopup, Color3.fromRGB(40, 200, 248), "CandyShell")

local detailSizeC = Instance.new("UISizeConstraint")
detailSizeC.MinSize = Vector2.new(440, 350)
detailSizeC.MaxSize = Vector2.new(540, 395)
detailSizeC.Parent = detailPopup

local detailCloseBtn = Instance.new("TextButton")
detailCloseBtn.Size = UDim2.new(0, 34, 0, 32)
detailCloseBtn.Position = UDim2.new(1, -44, 0, 10)
detailCloseBtn.Font = Enum.Font.Bangers
detailCloseBtn.Text = "X"
detailCloseBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
detailCloseBtn.TextSize = 22
detailCloseBtn.ZIndex = 305
detailCloseBtn.Parent = detailPopup
CosmicUIJuice.StyleCandyButton(detailCloseBtn, "Red", nil, nil, 8, 2.5)

detailCloseBtn.MouseButton1Click:Connect(function()
	CosmicSoundService.PlayUIClick()
	detailPopup.Visible = false
end)

local detailIcon = Instance.new("ImageLabel")
detailIcon.Name = "DetailIcon"
detailIcon.Size = UDim2.new(0, 52, 0, 52)
detailIcon.Position = UDim2.new(0, 14, 0, 8)
detailIcon.BackgroundTransparency = 1
detailIcon.ScaleType = Enum.ScaleType.Fit
detailIcon.ZIndex = 303
detailIcon.Parent = detailPopup

local detailTitle = Instance.new("TextLabel")
detailTitle.Name = "DetailTitle"
detailTitle.Size = UDim2.new(1, -124, 0, 28)
detailTitle.Position = UDim2.new(0, 74, 0, 10)
detailTitle.BackgroundTransparency = 1
detailTitle.Font = Enum.Font.Bangers
detailTitle.Text = "SINGULARITÉ"
detailTitle.TextColor3 = Color3.fromRGB(255, 255, 255)
detailTitle.TextSize = 26
detailTitle.TextXAlignment = Enum.TextXAlignment.Left
detailTitle.TextTruncate = Enum.TextTruncate.AtEnd
detailTitle.ZIndex = 302
detailTitle.Parent = detailPopup
applyTextStroke(detailTitle)

local detailRarity = Instance.new("TextLabel")
detailRarity.Name = "DetailRarity"
detailRarity.Size = UDim2.new(1, -124, 0, 20)
detailRarity.Position = UDim2.new(0, 74, 0, 38)
detailRarity.BackgroundTransparency = 1
detailRarity.Font = Enum.Font.FredokaOne
detailRarity.Text = "Tier 1 • Commun"
detailRarity.TextColor3 = Color3.fromRGB(235, 240, 255)
detailRarity.TextSize = 18
detailRarity.TextXAlignment = Enum.TextXAlignment.Left
detailRarity.TextTruncate = Enum.TextTruncate.AtEnd
detailRarity.ZIndex = 302
detailRarity.Parent = detailPopup
applyTextStroke(detailRarity)

local detailLore = Instance.new("TextLabel")
detailLore.Name = "DetailLore"
detailLore.Size = UDim2.new(1, -32, 0, 78)
detailLore.Position = UDim2.new(0, 16, 0, 66)
detailLore.BackgroundColor3 = Color3.fromRGB(32, 22, 78)
detailLore.Font = Enum.Font.FredokaOne
detailLore.Text = "Description..."
detailLore.TextColor3 = Color3.fromRGB(255, 255, 255)
detailLore.TextSize = 18
detailLore.TextWrapped = true
detailLore.TextXAlignment = Enum.TextXAlignment.Left
detailLore.TextYAlignment = Enum.TextYAlignment.Top
detailLore.ZIndex = 302
detailLore.Parent = detailPopup
applyComicStyle(detailLore, 8, 2)
local dPad = Instance.new("UIPadding")
dPad.PaddingTop = UDim.new(0, 8)
dPad.PaddingBottom = UDim.new(0, 8)
dPad.PaddingLeft = UDim.new(0, 10)
dPad.PaddingRight = UDim.new(0, 10)
dPad.Parent = detailLore

local detailStats = Instance.new("TextLabel")
detailStats.Name = "DetailStats"
detailStats.Size = UDim2.new(1, -32, 0, 92)
detailStats.Position = UDim2.new(0, 16, 0, 152)
detailStats.BackgroundColor3 = Color3.fromRGB(36, 26, 88)
detailStats.Font = Enum.Font.FredokaOne
detailStats.Text = "Stats..."
detailStats.TextColor3 = Color3.fromRGB(130, 255, 225)
detailStats.TextSize = 19
detailStats.TextWrapped = true
detailStats.TextXAlignment = Enum.TextXAlignment.Left
detailStats.TextYAlignment = Enum.TextYAlignment.Top
detailStats.ZIndex = 302
detailStats.Parent = detailPopup
applyComicStyle(detailStats, 8, 2)
local sPad = Instance.new("UIPadding")
sPad.PaddingTop = UDim.new(0, 8)
sPad.PaddingLeft = UDim.new(0, 10)
sPad.PaddingRight = UDim.new(0, 10)
sPad.Parent = detailStats

local detailClaimBtn = Instance.new("TextButton")
detailClaimBtn.Name = "DetailClaimBtn"
detailClaimBtn.Size = UDim2.new(1, -32, 0, 40)
detailClaimBtn.Position = UDim2.new(0, 16, 0, 252)
detailClaimBtn.BackgroundColor3 = Color3.fromRGB(255, 170, 0)
detailClaimBtn.Font = Enum.Font.Bangers
detailClaimBtn.Text = "🎁 RÉCLAMER"
detailClaimBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
detailClaimBtn.TextSize = 22
detailClaimBtn.ZIndex = 305
detailClaimBtn.Parent = detailPopup
applyComicStyle(detailClaimBtn, 8, 3)
applyTextStroke(detailClaimBtn)

local detailScrap = Instance.new("TextLabel")
detailScrap.Name = "DetailScrap"
detailScrap.Size = UDim2.new(1, -32, 0, 24)
detailScrap.Position = UDim2.new(0, 16, 1, -32)
detailScrap.BackgroundTransparency = 1
detailScrap.Font = Enum.Font.Bangers
detailScrap.Text = "REVENTE FERRAILLE : +$0"
detailScrap.TextColor3 = Color3.fromRGB(255, 215, 0)
detailScrap.TextSize = 19
detailScrap.ZIndex = 302
detailScrap.Parent = detailPopup
applyTextStroke(detailScrap)

-- Références pour mises à jour in-place (zéro destruction au DataSyncEvent)
type MilestoneCardRef = {
	Btn: TextButton,
	TitleLabel: TextLabel,
	DescLabel: TextLabel,
	Milestone: CodexConfig.MilestoneReward,
}
local milestoneRefs: { [number]: MilestoneCardRef } = {}

type DimTabRef = {
	Btn: TextButton,
	DimId: number?, -- nil pour Apex
}
local dimTabRefs: { [string]: DimTabRef } = {}

type PillRef = {
	Entry: CodexConfig.CodexEntry,
	Frame: Frame,
	Btn: TextButton,
}
type SpeciesCardRef = {
	Species: any,
	Card: Frame,
	Stroke: UIStroke?,
	Orb: ImageLabel,
	NameLabel: TextLabel,
	CountBadge: TextLabel,
	Pills: { PillRef },
}
type TierHeaderRef = {
	Tier: number,
	TotalCount: number,
	Badge: TextLabel,
}
type ApexCardRef = {
	Entry: CodexConfig.CodexEntry,
	Card: Frame,
	Stroke: UIStroke?,
	Orb: ImageLabel,
	NameLabel: TextLabel,
	StatusBadge: TextLabel,
}

local renderedSpeciesCards: { SpeciesCardRef } = {}
local renderedTierHeaders: { TierHeaderRef } = {}
local renderedApexCards: { ApexCardRef } = {}
local activeDetailEntry: CodexConfig.CodexEntry? = nil

-- Helpers de mise à jour d'état
local function getClaimableCount(): number
	local count = 0
	for key, unlocked in pairs(localCodex) do
		if unlocked == true and not claimedRewards[key] and CodexConfig.GetEntryByKey(key) ~= nil then
			count += 1
		end
	end
	return count
end

local function updateClaimAllButton()
	local n = getClaimableCount()
	if n > 0 then
		CosmicUIJuice.SetCandyButtonPalette(claimAllBtn, "Buy")
		claimAllBtn.Text = string.format("🎁 TOUT RÉCLAMER (%d)", n)
		claimAllBtn.AutoButtonColor = true
	else
		CosmicUIJuice.SetCandyButtonPalette(claimAllBtn, "Slate")
		claimAllBtn.Text = "✅ TOUT RÉCLAMÉ"
		claimAllBtn.AutoButtonColor = false
	end
end

local function updateMilestonesUI()
	local milestones = CodexConfig.GetMilestones()
	local mCount = #milestones
	local wScale = 1 / math.max(1, mCount)

	for i, m in ipairs(milestones) do
		local ref = milestoneRefs[m.Threshold]
		if not ref then
			local btn = Instance.new("TextButton")
			btn.Name = "Milestone_" .. m.Threshold
			btn.Size = UDim2.new(wScale, -6, 1, 0)
			btn.Position = UDim2.new((i - 1) * wScale, 3, 0, 0)
			btn.Text = ""
			btn.ZIndex = 254
			btn.Parent = milestoneBar
			CosmicUIJuice.StyleCandyButton(btn, "Slate", nil, nil, 8, 2.2)

			local titleLbl = Instance.new("TextLabel")
			titleLbl.Size = UDim2.new(1, -8, 0, 22)
			titleLbl.Position = UDim2.new(0, 4, 0, 2)
			titleLbl.BackgroundTransparency = 1
			titleLbl.Font = Enum.Font.Bangers
			titleLbl.TextColor3 = Color3.fromRGB(255, 255, 255)
			titleLbl.TextSize = 18
			titleLbl.TextTruncate = Enum.TextTruncate.AtEnd
			titleLbl.ZIndex = 255
			titleLbl.Parent = btn
			applyTextStroke(titleLbl)

			local descLbl = Instance.new("TextLabel")
			descLbl.Size = UDim2.new(1, -8, 0, 26)
			descLbl.Position = UDim2.new(0, 4, 0, 23)
			descLbl.BackgroundTransparency = 1
			descLbl.Font = Enum.Font.FredokaOne
			descLbl.Text = m.Description
			descLbl.TextColor3 = Color3.fromRGB(245, 248, 255)
			descLbl.TextSize = 15
			descLbl.TextWrapped = true
			descLbl.ZIndex = 255
			descLbl.Parent = btn
			applyTextStroke(descLbl)
			CosmicUIJuice.ApplyResponsiveText(descLbl, 13, 16)

			ref = {
				Btn = btn,
				TitleLabel = titleLbl,
				DescLabel = descLbl,
				Milestone = m,
			}
			milestoneRefs[m.Threshold] = ref

			btn.MouseButton1Click:Connect(function()
				if isClaiming then return end
				local isAlreadyClaimed = (claimedMilestones[m.Threshold] == true) or (claimedMilestones[tostring(m.Threshold)] == true)
				if isAlreadyClaimed or totalDiscovered < m.Threshold then return end

				CosmicSoundService.PlayUIClick()
				isClaiming = true
				local ok, success = pcall(function()
					return claimCodexMilestoneFunction:InvokeServer(m.Threshold)
				end)
				isClaiming = false

				if ok and success then
					CosmicSoundService.PlayPurchaseSuccess()
					claimedMilestones[m.Threshold] = true
					claimedMilestones[tostring(m.Threshold)] = true
					updateMilestonesUI()
				end
			end)
		end

		local isClaimed = (claimedMilestones[m.Threshold] == true) or (claimedMilestones[tostring(m.Threshold)] == true)
		if isClaimed then
			CosmicUIJuice.SetCandyButtonPalette(ref.Btn, "Owned")
			ref.TitleLabel.Text = "✅ " .. m.Badge
			ref.TitleLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
			ref.DescLabel.TextColor3 = Color3.fromRGB(235, 255, 240)
		elseif totalDiscovered >= m.Threshold then
			CosmicUIJuice.SetCandyButtonPalette(ref.Btn, "Gold")
			ref.TitleLabel.Text = "🎁 " .. m.Badge
			ref.TitleLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
			ref.DescLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
		else
			CosmicUIJuice.SetCandyButtonPalette(ref.Btn, "Slate")
			ref.TitleLabel.Text = "🔒 " .. m.Badge
			ref.TitleLabel.TextColor3 = Color3.fromRGB(215, 220, 245)
			ref.DescLabel.TextColor3 = Color3.fromRGB(195, 200, 230)
		end
	end
end

local function updateDimTabsUI()
	for tabId, ref in pairs(dimTabRefs) do
		local isActive = (tabId == activeTab)
		local stroke = ref.Btn:FindFirstChildOfClass("UIStroke")
		if ref.DimId then
			local status = CodexConfig.CheckDimensionUnlock(ref.DimId, localCodex)
			local isCurrent = (ref.DimId == currentDimension)
			local suffix = status.CanProgress and " ✅" or ""
			ref.Btn.Text = "D" .. tostring(ref.DimId) .. suffix

			if isActive then
				CosmicUIJuice.SetCandyButtonPalette(ref.Btn, "Gold")
				ref.Btn.TextColor3 = Color3.fromRGB(255, 255, 255)
				if stroke then stroke.Color = Color3.fromRGB(255, 255, 255) end
			elseif isCurrent then
				CosmicUIJuice.SetCandyButtonPalette(ref.Btn, "Cyan")
				ref.Btn.TextColor3 = Color3.fromRGB(255, 255, 255)
				if stroke then stroke.Color = Color3.fromRGB(255, 255, 255) end
			elseif status.CanProgress then
				CosmicUIJuice.SetCandyButtonPalette(ref.Btn, "Emerald")
				ref.Btn.TextColor3 = Color3.fromRGB(255, 255, 255)
				if stroke then stroke.Color = Color3.fromRGB(0, 0, 0) end
			else
				CosmicUIJuice.SetCandyButtonPalette(ref.Btn, "Indigo")
				ref.Btn.TextColor3 = Color3.fromRGB(235, 240, 255)
				if stroke then stroke.Color = Color3.fromRGB(0, 0, 0) end
			end
		else
			ref.Btn.Text = "👑 APEX"
			if isActive then
				CosmicUIJuice.SetCandyButtonPalette(ref.Btn, "Gold")
				ref.Btn.TextColor3 = Color3.fromRGB(255, 255, 255)
				if stroke then stroke.Color = Color3.fromRGB(255, 255, 255) end
			else
				CosmicUIJuice.SetCandyButtonPalette(ref.Btn, "Purple")
				ref.Btn.TextColor3 = Color3.fromRGB(255, 240, 175)
				if stroke then stroke.Color = Color3.fromRGB(0, 0, 0) end
			end
		end
	end
end

local function updateDimensionBanner()
	if activeTab == "Apex" then
		local apexEntries = CodexConfig.GetApexEntries()
		local apexTotal = #apexEntries
		local apexUnlocked = 0
		for _, entry in ipairs(apexEntries) do
			if localCodex[entry.Key] == true then
				apexUnlocked += 1
			end
		end
		local pct = apexTotal > 0 and math.floor((apexUnlocked / apexTotal) * 100) or 0
		dimTitle.Text = string.format("👑 ANOMALIES APEX : %d / %d (%d%%)", apexUnlocked, apexTotal, pct)
		dimFill.Size = UDim2.new(apexTotal > 0 and math.clamp(apexUnlocked / apexTotal, 0, 1) or 0, 0, 1, 0)
		dimFill.BackgroundColor3 = Color3.fromRGB(255, 195, 45)
		dimReqLabel.Text = "✨ Raretés Ultimes (Slot 5)"
		dimReqLabel.TextColor3 = Color3.fromRGB(255, 215, 100)
		return
	end

	local dimNum = tonumber(string.sub(activeTab, 4)) or currentDimension
	local dimPct, dimUnlocked, dimTotal = CodexConfig.GetDimensionCompletion(dimNum, localCodex)
	local unlockStatus = CodexConfig.CheckDimensionUnlock(dimNum, localCodex)
	local unlockOk = unlockStatus.CanProgress

	local startT = (dimNum - 1) * 3 + 1
	local endT = dimNum * 3
	dimTitle.Text = string.format("🌌 DIMENSION %d (T%d-T%d) : %d / %d (%d%%)", dimNum, startT, endT, dimUnlocked, dimTotal, dimPct)

	local fillRatio = dimTotal > 0 and math.clamp(dimUnlocked / dimTotal, 0, 1) or 0
	dimFill.Size = UDim2.new(fillRatio, 0, 1, 0)
	dimFill.BackgroundColor3 = unlockOk and Color3.fromRGB(0, 255, 170) or Color3.fromRGB(255, 170, 0)

	if unlockOk then
		dimReqLabel.Text = string.format("✅ DÉBLOQUÉ (Base %d/%d • Total %d/%d)", unlockStatus.BaseUnlocked, unlockStatus.BaseRequired, unlockStatus.TotalUnlocked, unlockStatus.FlexibleRequired)
		dimReqLabel.TextColor3 = Color3.fromRGB(0, 255, 170)
	else
		dimReqLabel.Text = string.format("🔒 REQUIS : Base %d/%d • Total %d/%d", unlockStatus.BaseUnlocked, unlockStatus.BaseRequired, unlockStatus.TotalUnlocked, unlockStatus.FlexibleRequired)
		dimReqLabel.TextColor3 = Color3.fromRGB(255, 190, 60)
	end
end

local function updateDetailClaimBtn()
	if not activeDetailEntry then return end
	local key = activeDetailEntry.Key
	local isUnlocked = (localCodex[key] == true)

	if not isUnlocked then
		detailClaimBtn.Visible = false
	else
		detailClaimBtn.Visible = true
		if claimedRewards[key] then
			detailClaimBtn.BackgroundColor3 = Color3.fromRGB(70, 75, 95)
			detailClaimBtn.TextColor3 = Color3.fromRGB(200, 205, 220)
			detailClaimBtn.Text = "✅ RÉCOMPENSE DÉJÀ RÉCLAMÉE"
			detailClaimBtn.AutoButtonColor = false
		else
			detailClaimBtn.BackgroundColor3 = Color3.fromRGB(255, 170, 0)
			detailClaimBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
			detailClaimBtn.Text = "🎁 RÉCLAMER : " .. activeDetailEntry.RewardLabel
			detailClaimBtn.AutoButtonColor = true
		end
	end
end

local function showDetail(entry: CodexConfig.CodexEntry)
	local isUnlocked = (localCodex[entry.Key] == true)
	activeDetailEntry = entry
	detailIcon.Image = CosmicUIJuice.GetBlackHoleIcon(entry.BlackHoleId)
	detailIcon.ImageColor3 = isUnlocked and Color3.new(1, 1, 1) or Color3.fromRGB(10, 10, 15)
	detailIcon.ImageTransparency = isUnlocked and 0 or 0.25
	detailTitle.Text = isUnlocked and entry.Name or "??? [VERROUILLÉ]"
	detailTitle.TextColor3 = isUnlocked and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(165, 165, 185)

	local _, exactOddsStr = BlackHolesConfig.GetExactDropOdds(entry.BlackHoleId, entry.MutationId)
	detailRarity.Text = string.format("Tier %d • %s • %s • %s", entry.Tier, entry.RarityName, entry.MutationName, exactOddsStr)
	detailRarity.TextColor3 = isUnlocked and entry.RarityColor or Color3.fromRGB(160, 160, 185)

	if isUnlocked then
		detailLore.Text = "« " .. entry.Lore .. " »"
		detailStats.Text = string.format(
			"⚡ Cadence : %.2fs   🍀 Luck : x%.1f   💥 Broyeur : x%.1f\n🎁 Récompense : %s",
			entry.BaseSpawnInterval,
			entry.BaseLuckMultiplier,
			entry.BaseDropMultiplier,
			entry.RewardLabel
		)
		detailScrap.Text = "REVENTE FERRAILLE : +$" .. tostring(entry.ScrapValue)
	else
		detailLore.Text = "« Données encryptées. Cette singularité n'a pas encore été stabilisée par votre extracteur. »"
		detailStats.Text = "INDICE DE DÉCOUVERTE :\n" .. entry.UnlockHint
		detailScrap.Text = "VALEUR INCONNUE"
	end

	updateDetailClaimBtn()
	detailPopup.Visible = true
end

-- Mise à jour in-place des cartes visibles sans détruire ni reset le scroll
local function updateVisibleCardsInPlace()
	updateDimensionBanner()
	updateDimTabsUI()
	updateClaimAllButton()

	for _, thRef in ipairs(renderedTierHeaders) do
		local _, tierUnlocked, tierTotal = CodexConfig.GetTierCompletion(thRef.Tier, localCodex)
		thRef.Badge.Text = string.format("%d / %d", tierUnlocked, tierTotal)
	end

	for _, spRef in ipairs(renderedSpeciesCards) do
		local unlockedCount = 0
		local hasClaimable = false
		for _, pRef in ipairs(spRef.Pills) do
			local unlocked = (localCodex[pRef.Entry.Key] == true)
			local claimed = (claimedRewards[pRef.Entry.Key] == true)
			if unlocked then
				unlockedCount += 1
				if claimed then
					pRef.Frame.BackgroundColor3 = Color3.fromRGB(40, 155, 85)
					pRef.Btn.TextColor3 = Color3.fromRGB(255, 255, 255)
				else
					hasClaimable = true
					pRef.Frame.BackgroundColor3 = Color3.fromRGB(255, 175, 0)
					pRef.Btn.TextColor3 = Color3.fromRGB(255, 255, 255)
				end
			else
				pRef.Frame.BackgroundColor3 = Color3.fromRGB(68, 56, 155)
				pRef.Btn.TextColor3 = Color3.fromRGB(220, 225, 255)
			end
		end

		local anyUnlocked = unlockedCount > 0
		spRef.CountBadge.Text = string.format("%d/6", unlockedCount)
		spRef.CountBadge.TextColor3 = (unlockedCount == 6) and Color3.fromRGB(110, 255, 165) or Color3.fromRGB(255, 255, 255)
		spRef.Orb.ImageColor3 = anyUnlocked and Color3.new(1, 1, 1) or Color3.fromRGB(12, 12, 20)
		spRef.Orb.ImageTransparency = anyUnlocked and 0 or 0.3
		spRef.NameLabel.Text = anyUnlocked and spRef.Species.Name or "???"
		spRef.NameLabel.TextColor3 = anyUnlocked and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(200, 210, 245)
		spRef.Card.BackgroundColor3 = anyUnlocked and Color3.fromRGB(72, 58, 175) or Color3.fromRGB(52, 42, 125)
		if spRef.Stroke then
			spRef.Stroke.Color = hasClaimable and Color3.fromRGB(255, 215, 0) or (anyUnlocked and spRef.Species.RarityColor or Color3.fromRGB(0, 0, 0))
		end
	end

	for _, apRef in ipairs(renderedApexCards) do
		local unlocked = (localCodex[apRef.Entry.Key] == true)
		local claimed = (claimedRewards[apRef.Entry.Key] == true)
		apRef.Orb.ImageColor3 = unlocked and Color3.new(1, 1, 1) or Color3.fromRGB(12, 12, 20)
		apRef.Orb.ImageTransparency = unlocked and 0 or 0.3
		apRef.NameLabel.Text = unlocked and apRef.Entry.Name or "???"
		apRef.NameLabel.TextColor3 = unlocked and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(200, 210, 245)
		apRef.Card.BackgroundColor3 = unlocked and Color3.fromRGB(88, 52, 185) or Color3.fromRGB(52, 42, 125)
		if unlocked then
			if claimed then
				apRef.StatusBadge.Text = "✅ RÉCLAMÉ"
				apRef.StatusBadge.TextColor3 = Color3.fromRGB(110, 255, 165)
			else
				apRef.StatusBadge.Text = "🎁 À RÉCLAMER"
				apRef.StatusBadge.TextColor3 = Color3.fromRGB(255, 215, 0)
			end
		else
			apRef.StatusBadge.Text = "🔒 VERROUILLÉ"
			apRef.StatusBadge.TextColor3 = Color3.fromRGB(150, 145, 175)
		end
		if apRef.Stroke then
			apRef.Stroke.Color = (unlocked and not claimed) and Color3.fromRGB(255, 200, 0) or (unlocked and apRef.Entry.RarityColor or Color3.fromRGB(60, 40, 85))
		end
	end
end

local function clearGrid()
	for _, child in ipairs(scroll:GetChildren()) do
		if child:IsA("GuiObject") and child.Name ~= "ScrollLayout" then
			child:Destroy()
		end
	end
	table.clear(renderedSpeciesCards)
	table.clear(renderedTierHeaders)
	table.clear(renderedApexCards)
end

local function renderGrid()
	local savedCanvasPos = scroll.CanvasPosition
	local sameTab = (renderedTab == activeTab)
	if sameTab and (#renderedSpeciesCards > 0 or #renderedApexCards > 0) then
		updateVisibleCardsInPlace()
		scroll.CanvasPosition = savedCanvasPos
		return
	end

	clearGrid()
	renderedTab = activeTab
	if not sameTab then
		savedCanvasPos = Vector2.new(0, 0)
	end

	if activeTab == "Apex" then
		local apexSection = Instance.new("Frame")
		apexSection.Name = "ApexSection"
		apexSection.Size = UDim2.new(1, 0, 0, 0)
		apexSection.AutomaticSize = Enum.AutomaticSize.Y
		apexSection.BackgroundTransparency = 1
		apexSection.LayoutOrder = 1
		apexSection.Parent = scroll

		local grid = Instance.new("Frame")
		grid.Name = "CardsGrid"
		grid.Size = UDim2.new(1, 0, 0, 0)
		grid.AutomaticSize = Enum.AutomaticSize.Y
		grid.BackgroundTransparency = 1
		grid.Parent = apexSection

		local use3Cols = CosmicUIJuice.IsTouchDevice() or (CosmicUIJuice.GetLogicalViewport(screenGui).X < 1150)
		local gLayout = Instance.new("UIGridLayout")
		gLayout.CellSize = use3Cols and UDim2.new(0.32, 0, 0, 128) or UDim2.new(0.192, 0, 0, 118)
		gLayout.CellPadding = use3Cols and UDim2.new(0.015, 0, 0, 8) or UDim2.new(0.01, 0, 0, 8)
		gLayout.SortOrder = Enum.SortOrder.LayoutOrder
		gLayout.Parent = grid

		local apexEntries = CodexConfig.GetApexEntries()
		for idx, entry in ipairs(apexEntries) do
			local card = Instance.new("Frame")
			card.Name = "ApexCard_" .. entry.BlackHoleId
			card.BackgroundColor3 = Color3.fromRGB(30, 22, 74)
			card.LayoutOrder = idx
			card.ZIndex = 254
			card.Parent = grid
			applyComicStyle(card, 8, 2.2, entry.RarityColor)

			local orb = Instance.new("ImageLabel")
			orb.Size = UDim2.new(0, 48, 0, 48)
			orb.Position = UDim2.new(0.5, -24, 0, 6)
			orb.BackgroundTransparency = 1
			orb.ScaleType = Enum.ScaleType.Fit
			orb.Image = CosmicUIJuice.GetBlackHoleIcon(entry.BlackHoleId)
			orb.ZIndex = 255
			orb.Parent = card

			local nameLbl = Instance.new("TextLabel")
			nameLbl.Size = UDim2.new(1, -10, 0, 22)
			nameLbl.Position = UDim2.new(0, 5, 0, 58)
			nameLbl.BackgroundTransparency = 1
			nameLbl.Font = Enum.Font.Bangers
			nameLbl.Text = entry.Name
			nameLbl.TextColor3 = Color3.fromRGB(255, 255, 255)
			nameLbl.TextSize = 19
			nameLbl.TextTruncate = Enum.TextTruncate.AtEnd
			nameLbl.ZIndex = 255
			nameLbl.Parent = card
			applyTextStroke(nameLbl)

			local statusLbl = Instance.new("TextLabel")
			statusLbl.Size = UDim2.new(1, -10, 0, 20)
			statusLbl.Position = UDim2.new(0, 5, 1, -26)
			statusLbl.BackgroundTransparency = 1
			statusLbl.Font = Enum.Font.Bangers
			statusLbl.Text = "🔒 VERROUILLÉ"
			statusLbl.TextColor3 = Color3.fromRGB(255, 255, 255)
			statusLbl.TextSize = 17
			statusLbl.ZIndex = 255
			statusLbl.Parent = card
			applyTextStroke(statusLbl)

			card.InputBegan:Connect(function(input: InputObject)
				if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
					CosmicSoundService.PlayUIClick()
					showDetail(entry)
				end
			end)

			table.insert(renderedApexCards, {
				Entry = entry,
				Card = card,
				Stroke = card:FindFirstChildOfClass("UIStroke"),
				Orb = orb,
				NameLabel = nameLbl,
				StatusBadge = statusLbl,
			})
		end
	else
		local dimNum = tonumber(string.sub(activeTab, 4)) or currentDimension
		local tierGroups = CodexConfig.GetDimensionSpeciesGroups(dimNum)

		for _, tg in ipairs(tierGroups) do
			local tierSection = Instance.new("Frame")
			tierSection.Name = "TierSection_" .. tg.Tier
			tierSection.Size = UDim2.new(1, 0, 0, 0)
			tierSection.AutomaticSize = Enum.AutomaticSize.Y
			tierSection.BackgroundTransparency = 1
			tierSection.LayoutOrder = tg.Tier
			tierSection.Parent = scroll

			local tHeader = Instance.new("Frame")
			tHeader.Name = "TierHeader"
			tHeader.Size = UDim2.new(1, 0, 0, 28)
			tHeader.BackgroundColor3 = Color3.fromRGB(40, 30, 96)
			tHeader.ZIndex = 254
			tHeader.Parent = tierSection
			applyComicStyle(tHeader, 6, 1.8, Color3.fromRGB(0, 0, 0))

			local tTitle = Instance.new("TextLabel")
			tTitle.Size = UDim2.new(0.7, 0, 1, 0)
			tTitle.Position = UDim2.new(0, 10, 0, 0)
			tTitle.BackgroundTransparency = 1
			tTitle.Font = Enum.Font.Bangers
			tTitle.Text = string.format("TIER %d • %s", tg.Tier, tg.RarityName)
			tTitle.TextColor3 = tg.RarityColor
			tTitle.TextSize = 18
			tTitle.TextXAlignment = Enum.TextXAlignment.Left
			tTitle.ZIndex = 255
			tTitle.Parent = tHeader
			applyTextStroke(tTitle)

			local tBadge = Instance.new("TextLabel")
			tBadge.Size = UDim2.new(0, 100, 1, 0)
			tBadge.Position = UDim2.new(1, -110, 0, 0)
			tBadge.BackgroundTransparency = 1
			tBadge.Font = Enum.Font.Bangers
			tBadge.Text = "0 / 30"
			tBadge.TextColor3 = Color3.fromRGB(255, 255, 255)
			tBadge.TextSize = 17
			tBadge.TextXAlignment = Enum.TextXAlignment.Right
			tBadge.ZIndex = 255
			tBadge.Parent = tHeader
			applyTextStroke(tBadge)

			table.insert(renderedTierHeaders, {
				Tier = tg.Tier,
				TotalCount = #tg.Species * 6,
				Badge = tBadge,
			})

			local cardsGrid = Instance.new("Frame")
			cardsGrid.Name = "CardsGrid"
			cardsGrid.Size = UDim2.new(1, 0, 0, 0)
			cardsGrid.Position = UDim2.new(0, 0, 0, 30)
			cardsGrid.AutomaticSize = Enum.AutomaticSize.Y
			cardsGrid.BackgroundTransparency = 1
			cardsGrid.Parent = tierSection

			local use3ColsCard = CosmicUIJuice.IsTouchDevice() or (CosmicUIJuice.GetLogicalViewport(screenGui).X < 1150)
			local cLayout = Instance.new("UIGridLayout")
			cLayout.CellSize = use3ColsCard and UDim2.new(0.32, 0, 0, 134) or UDim2.new(0.192, 0, 0, 126)
			cLayout.CellPadding = use3ColsCard and UDim2.new(0.015, 0, 0, 8) or UDim2.new(0.01, 0, 0, 8)
			cLayout.SortOrder = Enum.SortOrder.LayoutOrder
			cLayout.Parent = cardsGrid

			for spIdx, species in ipairs(tg.Species) do
				local card = Instance.new("Frame")
				card.Name = "SpeciesCard_" .. species.BlackHoleId
				card.BackgroundColor3 = Color3.fromRGB(30, 22, 74)
				card.LayoutOrder = spIdx
				card.ZIndex = 254
				card.Parent = cardsGrid
				applyComicStyle(card, 8, 2.2, species.RarityColor)

				local orb = Instance.new("ImageLabel")
				orb.Size = UDim2.new(0, 50, 0, 50)
				orb.Position = UDim2.new(0, 8, 0, 6)
				orb.BackgroundTransparency = 1
				orb.ScaleType = Enum.ScaleType.Fit
				orb.Image = CosmicUIJuice.GetBlackHoleIcon(species.BlackHoleId)
				orb.ZIndex = 255
				orb.Parent = card

				local countBadge = Instance.new("TextLabel")
				countBadge.Size = UDim2.new(0, 44, 0, 22)
				countBadge.Position = UDim2.new(1, -50, 0, 8)
				countBadge.BackgroundTransparency = 1
				countBadge.Font = Enum.Font.Bangers
				countBadge.Text = "0/6"
				countBadge.TextColor3 = Color3.fromRGB(255, 255, 255)
				countBadge.TextSize = 19
				countBadge.TextXAlignment = Enum.TextXAlignment.Right
				countBadge.ZIndex = 255
				countBadge.Parent = card
				applyTextStroke(countBadge)

				local nameLbl = Instance.new("TextLabel")
				nameLbl.Size = UDim2.new(1, -12, 0, 22)
				nameLbl.Position = UDim2.new(0, 6, 0, 62)
				nameLbl.BackgroundTransparency = 1
				nameLbl.Font = Enum.Font.Bangers
				nameLbl.Text = species.Name
				nameLbl.TextColor3 = Color3.fromRGB(255, 255, 255)
				nameLbl.TextSize = 19
				nameLbl.TextXAlignment = Enum.TextXAlignment.Left
				nameLbl.TextTruncate = Enum.TextTruncate.AtEnd
				nameLbl.ZIndex = 255
				nameLbl.Parent = card
				applyTextStroke(nameLbl)

				local pills: { PillRef } = {}
				local numEntries = #species.Entries
				for pIdx, mutEntry in ipairs(species.Entries) do
					local pillFrame = Instance.new("Frame")
					pillFrame.Name = "Pill_" .. mutEntry.MutationId
					pillFrame.Size = UDim2.new(1 / math.max(1, numEntries), -4, 0, 24)
					pillFrame.Position = UDim2.new((pIdx - 1) / math.max(1, numEntries), 2, 1, -30)
					pillFrame.BackgroundColor3 = Color3.fromRGB(32, 20, 48)
					pillFrame.ZIndex = 255
					pillFrame.Parent = card
					applyComicStyle(pillFrame, 5, 0)

					local pillBtn = Instance.new("TextButton")
					pillBtn.Size = UDim2.new(1, 0, 1, 0)
					pillBtn.BackgroundTransparency = 1
					pillBtn.Font = Enum.Font.Bangers
					pillBtn.Text = MUTATION_SHORT_LABELS[mutEntry.MutationId] or mutEntry.MutationId
					pillBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
					pillBtn.TextSize = 16
					pillBtn.AutoButtonColor = false
					pillBtn.ZIndex = 256
					pillBtn.Parent = pillFrame
					applyTextStroke(pillBtn)
					CosmicUIJuice.ApplyResponsiveText(pillBtn, 12, 16)

					pillBtn.MouseButton1Click:Connect(function()
						CosmicSoundService.PlayUIClick()
						showDetail(mutEntry)
					end)

					table.insert(pills, {
						Entry = mutEntry,
						Frame = pillFrame,
						Btn = pillBtn,
					})
				end

				card.InputBegan:Connect(function(input: InputObject)
					if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
						local targetEntry = species.Entries[1]
						for _, e in ipairs(species.Entries) do
							if localCodex[e.Key] == true and not claimedRewards[e.Key] then
								targetEntry = e
								break
							end
						end
						if targetEntry then
							CosmicSoundService.PlayUIClick()
							showDetail(targetEntry)
						end
					end
				end)

				table.insert(renderedSpeciesCards, {
					Species = species,
					Card = card,
					Stroke = card:FindFirstChildOfClass("UIStroke"),
					Orb = orb,
					NameLabel = nameLbl,
					CountBadge = countBadge,
					Pills = pills,
				})
			end
		end
	end

	updateVisibleCardsInPlace()
	scroll.CanvasPosition = savedCanvasPos
end

-- Construire les onglets D1..D15 + 👑 APEX
local function selectTab(tabId: string, byUser: boolean)
	if byUser then
		userSelectedTab = true
	end
	activeTab = tabId
	renderGrid()
end

for d = 1, 15 do
	local tabId = "Dim" .. tostring(d)
	local btn = Instance.new("TextButton")
	btn.Name = "Tab_" .. tabId
	btn.Size = UDim2.new(0, 62, 0, 28)
	btn.Font = Enum.Font.Bangers
	btn.Text = "D" .. tostring(d)
	btn.TextColor3 = Color3.fromRGB(255, 255, 255)
	btn.TextSize = 17
	btn.LayoutOrder = d
	btn.ZIndex = 254
	btn.Parent = dimTabBar
	CosmicUIJuice.StyleCandyButton(btn, "Indigo", nil, nil, 8, 2.2)

	dimTabRefs[tabId] = { Btn = btn, DimId = d }
	btn.MouseButton1Click:Connect(function()
		CosmicSoundService.PlayUIClick()
		selectTab(tabId, true)
	end)
end

local apexBtn = Instance.new("TextButton")
apexBtn.Name = "Tab_Apex"
apexBtn.Size = UDim2.new(0, 88, 0, 28)
apexBtn.Font = Enum.Font.Bangers
apexBtn.Text = "👑 APEX"
apexBtn.TextColor3 = Color3.fromRGB(255, 235, 160)
apexBtn.TextSize = 17
apexBtn.LayoutOrder = 16
apexBtn.ZIndex = 254
apexBtn.Parent = dimTabBar
CosmicUIJuice.StyleCandyButton(apexBtn, "Purple", nil, nil, 8, 2.2)

dimTabRefs["Apex"] = { Btn = apexBtn, DimId = nil }
apexBtn.MouseButton1Click:Connect(function()
	CosmicSoundService.PlayUIClick()
	selectTab("Apex", true)
end)

-- Boutons d'action (Claim single, Claim All, Close, Open)
detailClaimBtn.MouseButton1Click:Connect(function()
	if isClaiming or not activeDetailEntry then return end
	local key = activeDetailEntry.Key
	if localCodex[key] == true and not claimedRewards[key] then
		CosmicSoundService.PlayUIClick()
		isClaiming = true
		local ok, success = pcall(function()
			return claimCodexRewardFunction:InvokeServer(key)
		end)
		isClaiming = false

		if ok and success then
			CosmicSoundService.PlayPurchaseSuccess()
			claimedRewards[key] = true
			updateDetailClaimBtn()
			updateVisibleCardsInPlace()
		end
	end
end)

claimAllBtn.MouseButton1Click:Connect(function()
	if isClaiming or getClaimableCount() <= 0 then return end
	CosmicSoundService.PlayUIClick()
	isClaiming = true
	local ok, result = pcall(function()
		return claimAllCodexRewardsFunction:InvokeServer()
	end)
	isClaiming = false

	if ok and result and result.Success then
		CosmicSoundService.PlayPurchaseSuccess()
		for key, unlocked in pairs(localCodex) do
			if unlocked == true then
				claimedRewards[key] = true
			end
		end
		updateDetailClaimBtn()
		updateVisibleCardsInPlace()
	end
end)

local function updateCodexCloseHighlight()
	local pending = LocalPlayer:GetAttribute("PendingQuestCinematic") == true
	if pending and codexOverlay.Visible then
		closeBtn.BackgroundColor3 = Color3.fromRGB(255, 215, 0)
		closeBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	else
		closeBtn.BackgroundColor3 = Color3.fromRGB(255, 50, 80)
		closeBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	end
end

LocalPlayer:GetAttributeChangedSignal("PendingQuestCinematic"):Connect(updateCodexCloseHighlight)

local function openCodex()
	LocalPlayer:SetAttribute("IsCodexOpen", true)
	if not userSelectedTab then
		activeTab = "Dim" .. tostring(math.clamp(currentDimension, 1, 15))
	end
	CosmicUIJuice.AnimateModalOpen(codexOverlay, modal, 0.35)
	updateCodexCloseHighlight()
	if codexDirty or renderedTab ~= activeTab then
		codexDirty = false
		updateMilestonesUI()
		updateDetailClaimBtn()
		renderGrid()
	else
		updateVisibleCardsInPlace()
	end
end

closeBtn.MouseButton1Click:Connect(function()
	CosmicSoundService.PlayUIClick()
	LocalPlayer:SetAttribute("IsCodexOpen", false)
	CosmicUIJuice.AnimateModalClose(codexOverlay, modal)
	updateCodexCloseHighlight()
end)

codexHudBtn.MouseButton1Click:Connect(function()
	CosmicSoundService.PlayUIClick()
	if not codexOverlay.Visible then
		openCodex()
	else
		LocalPlayer:SetAttribute("IsCodexOpen", false)
		CosmicUIJuice.AnimateModalClose(codexOverlay, modal)
		updateCodexCloseHighlight()
	end
end)

ProximityPromptService.PromptTriggered:Connect(function(prompt: ProximityPrompt, playerWhoTriggered: Player)
	if playerWhoTriggered ~= LocalPlayer then return end
	if prompt:GetAttribute("OpenModal") == "Codex" then
		CosmicSoundService.PlayUIClick()
		openCodex()
	end
end)

-- Synchronisation des données reçues du serveur
dataSyncEvent.OnClientEvent:Connect(function(data: any)
	if not data then return end
	if data.CurrentDimension then
		currentDimension = math.clamp(data.CurrentDimension, 1, 15)
		if not userSelectedTab then
			activeTab = "Dim" .. tostring(currentDimension)
		end
	end
	if data.Codex then
		localCodex = data.Codex
	end
	if data.ClaimedCodexRewards then
		claimedRewards = data.ClaimedCodexRewards
	end
	if data.ClaimedMilestones then
		claimedMilestones = data.ClaimedMilestones
	end

	totalDiscovered = 0
	for key, unlocked in pairs(localCodex) do
		if unlocked == true and CodexConfig.GetEntryByKey(key) ~= nil then
			totalDiscovered += 1
		end
	end

	local pct = totalEntries > 0 and math.floor((totalDiscovered / totalEntries) * 100) or 0
	local bonus = totalDiscovered

	codexHudLabel.Text = "CODEX"
	codexCountBadge.Text = string.format("%d/%d", totalDiscovered, totalEntries)
	progressLabel.Text = string.format("%d / %d DÉCOUVERTES (%d%%) • 🍀 +%d%% LUCK", totalDiscovered, totalEntries, pct, bonus)
	TweenService:Create(progressFill, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = UDim2.new(totalEntries > 0 and math.clamp(totalDiscovered / totalEntries, 0, 1) or 0, 0, 1, 0)
	}):Play()

	if codexOverlay.Visible then
		codexDirty = false
		updateMilestonesUI()
		updateDetailClaimBtn()
		renderGrid()
	else
		codexDirty = true
		updateClaimAllButton()
	end
end)

updateMilestonesUI()
updateClaimAllButton()
updateDimTabsUI()
renderGrid()
return true
