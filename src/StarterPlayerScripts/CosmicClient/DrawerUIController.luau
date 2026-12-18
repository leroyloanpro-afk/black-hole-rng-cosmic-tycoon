--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local StarterGui = game:GetService("StarterGui")

-- Masquer les CoreGuis secondaires (Chat, PlayerList, Backpack, Emotes) par défaut pour épurer le haut-gauche
task.spawn(function()
	pcall(function()
		StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.All, false)
	end)
end)

local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")

local CosmicSoundService = require(script.Parent:WaitForChild("CosmicSoundService"))
local CosmicUIJuice = require(script.Parent:WaitForChild("CosmicUIJuice"))
local CaseOpeningService = require(script.Parent:WaitForChild("CaseOpeningService"))
local BlackHoleVisualBuilder = require(script.Parent:WaitForChild("BlackHoleVisualBuilder"))
local ShopUIBuilder = require(script.Parent:WaitForChild("ShopUIBuilder"))

local CosmicConfig = ReplicatedStorage:WaitForChild("CosmicConfig")
local UpgradesConfig = require(CosmicConfig:WaitForChild("UpgradesConfig"))
local DimensionsConfig = require(CosmicConfig:WaitForChild("DimensionsConfig"))
local BlackHolesConfig = require(CosmicConfig:WaitForChild("BlackHolesConfig"))
local MutationsModule = require(CosmicConfig:WaitForChild("Mutations"))
local CodexConfig = require(CosmicConfig:WaitForChild("CodexConfig"))
local CoPlayConfig = require(CosmicConfig:WaitForChild("CoPlayConfig"))
local NumberFormatter = require(CosmicConfig:WaitForChild("NumberFormatter"))
local QuestsLoreConfig = require(CosmicConfig:WaitForChild("QuestsLoreConfig"))
local MonetizationConfig = require(CosmicConfig:WaitForChild("MonetizationConfig"))
local MiningConfig = require(CosmicConfig:WaitForChild("MiningConfig"))
local AscensionConfig = require(CosmicConfig:WaitForChild("AscensionConfig"))

local CosmicNetwork = ReplicatedStorage:WaitForChild("CosmicNetwork")
local buyUpgradeFunction = CosmicNetwork:WaitForChild("BuyUpgradeFunction") :: RemoteFunction
local visitShopEvent = CosmicNetwork:WaitForChild("VisitShopEvent") :: RemoteEvent
local buyDimensionFunction = CosmicNetwork:WaitForChild("BuyDimensionFunction") :: RemoteFunction
local rollBlackHoleFunction = CosmicNetwork:WaitForChild("RollBlackHoleFunction") :: RemoteFunction
local equipBlackHoleFunction = CosmicNetwork:WaitForChild("EquipBlackHoleFunction") :: RemoteFunction
local unequipBlackHoleFunction = CosmicNetwork:WaitForChild("UnequipBlackHoleFunction") :: RemoteFunction
local equipBestBlackHolesFunction = CosmicNetwork:WaitForChild("EquipBestBlackHolesFunction") :: RemoteFunction
local deleteBlackHoleFunction = CosmicNetwork:WaitForChild("DeleteBlackHoleFunction") :: RemoteFunction
local scrapDuplicatesFunction = CosmicNetwork:WaitForChild("ScrapDuplicatesFunction") :: RemoteFunction
local forgeMutationFunction = CosmicNetwork:WaitForChild("ForgeMutationFunction") :: RemoteFunction
local rerollBlackHoleStatsFunction = CosmicNetwork:WaitForChild("RerollBlackHoleStatsFunction") :: RemoteFunction
local ascendFunction = CosmicNetwork:WaitForChild("AscendFunction") :: RemoteFunction
local promptMonetizationFunction = CosmicNetwork:WaitForChild("PromptMonetizationFunction") :: RemoteFunction
local startInGameTrialFunction = CosmicNetwork:WaitForChild("StartInGameTrialFunction") :: RemoteFunction
local toggleAutoCollectorFunction = CosmicNetwork:WaitForChild("ToggleAutoCollectorFunction") :: RemoteFunction
local claimBattlePassRewardFunction = CosmicNetwork:WaitForChild("ClaimBattlePassRewardFunction") :: RemoteFunction
local claimForeverPackFunction = CosmicNetwork:WaitForChild("ClaimForeverPackFunction") :: RemoteFunction
local giftPassToPlayerFunction = CosmicNetwork:WaitForChild("GiftPassToPlayerFunction") :: RemoteFunction
local teleportZoneFunction = CosmicNetwork:WaitForChild("TeleportZoneFunction") :: RemoteFunction

local dataSyncEvent = CosmicNetwork:WaitForChild("DataSyncEvent") :: RemoteEvent
local feverEvent = CosmicNetwork:WaitForChild("FeverStateChangedEvent") :: RemoteEvent
local globalAnnounceEvent = CosmicNetwork:WaitForChild("GlobalAnnounceEvent") :: RemoteEvent
local caseOpeningFinishedEvent = CosmicNetwork:WaitForChild("CaseOpeningFinishedEvent") :: RemoteEvent
local cosmicEventChangedEvent = CosmicNetwork:WaitForChild("CosmicEventChangedEvent", 10) :: RemoteEvent?

-- État local
local currentData = {
	Credits = 0,
	Rebirths = 0,
	AntimatterTokens = 0,
	Dimension = 1,
	Universe = 1,
	Inventory = {} :: { { Uid: string, Id: string, Mutation: string } },
	EquippedUid = "",
	EquippedUids = {} :: { string },
	MaxEquippedSlots = 2,
	PityCounters = {} :: { [string]: number },
	PackCrystals = 20,
	AutoCollectorEnabled = false,
	OwnedPasses = {} :: { [string]: boolean },
	TrialPasses = {} :: { [string]: boolean },
	UsedAFKTrial = false,
	AFKTrialRemainingSec = 0,
	AFKTrialEndClock = 0,
	BaySlotLevels = {} :: { [string]: number },
	ActiveExpeditions = {} :: { [string]: any },
	BattlePassXP = 0,
	ForeverPackIndex = 1,
	OwnedDroneTier = 1,
	EquippedDroneTier = 1,
	DroneUpgradeLevel = 0,
	ActiveBuffs = { ServerSuperLuckEndTime = 0, ServerSuperLuckSponsor = "" },
	ClaimedBPFree = {} :: { [string]: boolean },
	ClaimedBPPremium = {} :: { [string]: boolean },
	StarterPackBought = false,
	Upgrades = {
		PullFrequency = 0,
		CrystalCondenser = 0,
		AnomalyLuck = 0,
		FeverOvercharge = 0,
	},
}
local isDrawerOpen = false
local isBuyMax = false
local isRolling = false
local rollWatchdogSeq = 0
local isAutoRolling = false
local isTurboMode = false
local currentTab = "Upgrades" -- "Upgrades", "Dimensions", "BlackHoles", "Forge", "Shop"
local refreshUI: () -> ()
local refreshShopPage: (() -> ())? = nil
local setDrawerOpen: ((boolean) -> ())? = nil
local updateTutorialHighlight: () -> ()
local clearTutorialHighlight: () -> ()

-- 1. SCREEN GUI PRINCIPAL (Nettoyage préventif des anciens HUD)
for _, oldGui in ipairs(PlayerGui:GetChildren()) do
	if oldGui.Name == "CosmicHUD" or oldGui.Name == "ComicHUD" or oldGui.Name == "ScrapyardHUD" then
		oldGui:Destroy()
	end
end

local screenGui = Instance.new("ScreenGui")
screenGui.Name = "CosmicHUD"
screenGui.ResetOnSpawn = false
screenGui.IgnoreGuiInset = true
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screenGui.DisplayOrder = 10
screenGui.Parent = PlayerGui
CosmicUIJuice.AttachResponsiveScale(screenGui, 900)
CosmicUIJuice.AutoJuiceButtons(screenGui)

do
	local function syncHudWithCinematic()
		local inCine = LocalPlayer:GetAttribute("IsInCinematic") == true
		screenGui.Enabled = not inCine
	end
	LocalPlayer:GetAttributeChangedSignal("IsInCinematic"):Connect(syncHudWithCinematic)
	syncHudWithCinematic()
end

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

-- 1b. BANNIÈRE DE NOTIFICATION TOAST (FEEDBACK UTILISATEUR & ERREURS)
local drawerToastFrame = Instance.new("Frame")
drawerToastFrame.Name = "DrawerToastNotification"
drawerToastFrame.AnchorPoint = Vector2.new(0.5, 0)
drawerToastFrame.Position = UDim2.new(0.5, 0, 0, 108)
drawerToastFrame.Size = UDim2.new(0, 480, 0, 42)
drawerToastFrame.BackgroundColor3 = Color3.fromRGB(68, 52, 165)
drawerToastFrame.Visible = false
drawerToastFrame.ZIndex = 500
drawerToastFrame.Parent = screenGui
applyComicStyle(drawerToastFrame, 10, 2.5)

local drawerToastLabel = Instance.new("TextLabel")
drawerToastLabel.Size = UDim2.new(1, -24, 1, 0)
drawerToastLabel.Position = UDim2.new(0, 12, 0, 0)
drawerToastLabel.BackgroundTransparency = 1
drawerToastLabel.Font = Enum.Font.FredokaOne
drawerToastLabel.TextSize = 20
drawerToastLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
drawerToastLabel.TextWrapped = true
drawerToastLabel.ZIndex = 501
drawerToastLabel.Parent = drawerToastFrame

local toastSeq = 0
local function showDrawerToast(message: string, color: Color3?)
	toastSeq += 1
	local curSeq = toastSeq
	drawerToastLabel.Text = message
	drawerToastLabel.TextColor3 = color or Color3.fromRGB(255, 255, 255)
	local stroke = drawerToastFrame:FindFirstChildOfClass("UIStroke")
	if stroke then
		stroke.Color = color or Color3.fromRGB(0, 200, 255)
	end
	drawerToastFrame.Visible = true
	task.delay(4, function()
		if toastSeq == curSeq then
			drawerToastFrame.Visible = false
		end
	end)
end
local showToast = showDrawerToast
local showGlobalBanner: (string, Color3) -> ()

-- 2. HUD DEVISES (HAUT DROITE — 2 PILULES GLOSSY CANDY)
local currencyContainer = Instance.new("Frame")
currencyContainer.Name = "CurrencyHUD"
currencyContainer.Size = UDim2.new(0, 246, 0, 174)
currencyContainer.Position = UDim2.new(1, -262, 0, 8)
currencyContainer.BackgroundTransparency = 1
currencyContainer.Parent = screenGui

local creditsLabel: TextLabel
local gpmLabel: TextLabel
local antimatterLabel: TextLabel
local crystalHudLabel: TextLabel
local dimBadge: TextLabel

do
	local cashPill = CosmicUIJuice.CreateCandyBanner(currencyContainer, UDim2.new(1, 0, 0, 46), UDim2.new(0, 0, 0, 0), "Green", nil, nil, 16, 3.2)
	cashPill.Name = "CashCandyPill"
	cashPill.ZIndex = 8

	local cashIcon = Instance.new("ImageLabel")
	cashIcon.Name = "CashIcon"
	cashIcon.Size = UDim2.new(0, 36, 0, 36)
	cashIcon.Position = UDim2.new(0, 8, 0.5, -18)
	cashIcon.BackgroundTransparency = 1
	cashIcon.ScaleType = Enum.ScaleType.Fit
	cashIcon.Image = "rbxassetid://128523844477459"
	cashIcon.ZIndex = 10
	cashIcon.Parent = cashPill

	creditsLabel = Instance.new("TextLabel")
	creditsLabel.Size = UDim2.new(1, -54, 1, -4)
	creditsLabel.Position = UDim2.new(0, 46, 0, 2)
	creditsLabel.BackgroundTransparency = 1
	creditsLabel.Font = Enum.Font.Bangers
	creditsLabel.Text = "$0"
	creditsLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
	creditsLabel.TextSize = 28
	creditsLabel.TextXAlignment = Enum.TextXAlignment.Right
	creditsLabel.ZIndex = 10
	creditsLabel.Parent = cashPill
	local cStroke = Instance.new("UIStroke")
	cStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
	cStroke.Color = Color3.fromRGB(0, 0, 0)
	cStroke.Thickness = 2.4
	cStroke.Parent = creditsLabel
	CosmicUIJuice.ApplyResponsiveText(creditsLabel, 14, 28)

	local gpmPill = CosmicUIJuice.CreateCandyBanner(currencyContainer, UDim2.new(0, 152, 0, 22), UDim2.new(1, 0, 0, 48), "Gold", nil, nil, 11, 2.2)
	gpmPill.Name = "GpmCandyBadge"
	gpmPill.AnchorPoint = Vector2.new(1, 0)
	gpmPill.ZIndex = 12

	gpmLabel = Instance.new("TextLabel")
	gpmLabel.Name = "GpmBadge"
	gpmLabel.Size = UDim2.new(1, -10, 1, 0)
	gpmLabel.Position = UDim2.new(0, 5, 0, 0)
	gpmLabel.BackgroundTransparency = 1
	gpmLabel.Font = Enum.Font.Bangers
	gpmLabel.Text = "+$0/min"
	gpmLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
	gpmLabel.TextSize = 15
	gpmLabel.TextXAlignment = Enum.TextXAlignment.Center
	gpmLabel.ZIndex = 14
	gpmLabel.Parent = gpmPill
	local gStroke = Instance.new("UIStroke")
	gStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
	gStroke.Color = Color3.fromRGB(0, 0, 0)
	gStroke.Thickness = 1.8
	gStroke.Parent = gpmLabel
	CosmicUIJuice.ApplyResponsiveText(gpmLabel, 10, 15)

	local antiPill = CosmicUIJuice.CreateCandyBanner(currencyContainer, UDim2.new(1, 0, 0, 42), UDim2.new(0, 0, 0, 74), "Antimatter", nil, nil, 16, 3.2)
	antiPill.Name = "AntimatterCandyPill"
	antiPill.ZIndex = 8

	local antiIcon = Instance.new("ImageLabel")
	antiIcon.Name = "AntimatterIcon"
	antiIcon.Size = UDim2.new(0, 34, 0, 34)
	antiIcon.Position = UDim2.new(0, 8, 0.5, -17)
	antiIcon.BackgroundTransparency = 1
	antiIcon.ScaleType = Enum.ScaleType.Fit
	antiIcon.Image = "rbxassetid://91513400139194"
	antiIcon.ZIndex = 10
	antiIcon.Parent = antiPill

	antimatterLabel = Instance.new("TextLabel")
	antimatterLabel.Size = UDim2.new(1, -54, 1, -4)
	antimatterLabel.Position = UDim2.new(0, 46, 0, 2)
	antimatterLabel.BackgroundTransparency = 1
	antimatterLabel.Font = Enum.Font.Bangers
	antimatterLabel.Text = "0"
	antimatterLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
	antimatterLabel.TextSize = 26
	antimatterLabel.TextXAlignment = Enum.TextXAlignment.Right
	antimatterLabel.ZIndex = 10
	antimatterLabel.Parent = antiPill
	local aStroke = Instance.new("UIStroke")
	aStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
	aStroke.Color = Color3.fromRGB(0, 0, 0)
	aStroke.Thickness = 2.4
	aStroke.Parent = antimatterLabel
	CosmicUIJuice.ApplyResponsiveText(antimatterLabel, 13, 26)

	local crystalPill = CosmicUIJuice.CreateCandyBanner(currencyContainer, UDim2.new(1, 0, 0, 42), UDim2.new(0, 0, 0, 122), "Cyan", nil, nil, 16, 3.2)
	crystalPill.Name = "CrystalCandyPill"
	crystalPill.ZIndex = 8

	local gemIcon = Instance.new("ImageLabel")
	gemIcon.Name = "CrystalGemIcon"
	gemIcon.Size = UDim2.new(0, 34, 0, 34)
	gemIcon.Position = UDim2.new(0, 8, 0.5, -17)
	gemIcon.BackgroundTransparency = 1
	gemIcon.ScaleType = Enum.ScaleType.Fit
	gemIcon.Image = "rbxassetid://135429198612063"
	gemIcon.ZIndex = 10
	gemIcon.Parent = crystalPill

	crystalHudLabel = Instance.new("TextLabel")
	crystalHudLabel.Size = UDim2.new(1, -54, 1, -4)
	crystalHudLabel.Position = UDim2.new(0, 46, 0, 2)
	crystalHudLabel.BackgroundTransparency = 1
	crystalHudLabel.Font = Enum.Font.Bangers
	crystalHudLabel.Text = "20"
	crystalHudLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
	crystalHudLabel.TextSize = 26
	crystalHudLabel.TextXAlignment = Enum.TextXAlignment.Right
	crystalHudLabel.ZIndex = 10
	crystalHudLabel.Parent = crystalPill
	local crStroke = Instance.new("UIStroke")
	crStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
	crStroke.Color = Color3.fromRGB(0, 0, 0)
	crStroke.Thickness = 2.4
	crStroke.Parent = crystalHudLabel
	CosmicUIJuice.ApplyResponsiveText(crystalHudLabel, 13, 26)

	dimBadge = Instance.new("TextLabel")
	dimBadge.Name = "DimensionBadge"
	dimBadge.Size = UDim2.new(1, 0, 0, 16)
	dimBadge.Position = UDim2.new(0, 0, 0, 166)
	dimBadge.BackgroundTransparency = 1
	dimBadge.Font = Enum.Font.FredokaOne
	dimBadge.Text = "DIM 1: FAILLE DE FERRAILLE"
	dimBadge.TextColor3 = Color3.fromRGB(255, 215, 0)
	dimBadge.TextSize = 14
	dimBadge.Visible = false
	dimBadge.Parent = currencyContainer
end

-- 3. JAUGE OVERCHARGE / FEVER (HAUT CENTRE SOUS CRISTAUX — GLOSSY CANDY ORANGE/OR)
local feverContainer, feverShine = CosmicUIJuice.CreateCandyBanner(screenGui, UDim2.new(0, 340, 0, 26), UDim2.new(0.5, -170, 0, 88), "DarkCandy", nil, nil, 13, 3.0)
feverContainer.Name = "FeverHUD"
feverContainer.ZIndex = 8
feverShine.ZIndex = 10

local feverFill = Instance.new("Frame")
feverFill.Name = "Fill"
feverFill.Size = UDim2.new(0, 0, 1, 0)
feverFill.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
feverFill.BorderSizePixel = 0
feverFill.ZIndex = 9
feverFill.Parent = feverContainer
do
	local fillCorner = Instance.new("UICorner")
	fillCorner.CornerRadius = UDim.new(0, 11)
	fillCorner.Parent = feverFill

	local fGrad = Instance.new("UIGradient")
	fGrad.Name = "FeverGradient"
	fGrad.Rotation = 90
	local pOrange = CosmicUIJuice.CANDY_PALETTES.Orange
	fGrad.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, pOrange.Top),
		ColorSequenceKeypoint.new(0.5, pOrange.Mid),
		ColorSequenceKeypoint.new(1, pOrange.Bot),
	})
	fGrad.Parent = feverFill

	local feverIcon = Instance.new("ImageLabel")
	feverIcon.Name = "FeverFlameIcon"
	feverIcon.Size = UDim2.new(0, 34, 0, 34)
	feverIcon.Position = UDim2.new(0, -14, 0.5, -17)
	feverIcon.BackgroundTransparency = 1
	feverIcon.ScaleType = Enum.ScaleType.Fit
	feverIcon.Image = "rbxassetid://79709453122240"
	feverIcon.ZIndex = 12
	feverIcon.Parent = feverContainer
end

local feverText = Instance.new("TextLabel")
feverText.Size = UDim2.new(1, -16, 1, 0)
feverText.Position = UDim2.new(0, 12, 0, 0)
feverText.BackgroundTransparency = 1
feverText.Font = Enum.Font.Bangers
feverText.Text = "FEVER 0%!"
feverText.TextColor3 = Color3.fromRGB(255, 255, 255)
feverText.TextSize = 19
feverText.ZIndex = 11
feverText.Parent = feverContainer
do
	local ftStroke = Instance.new("UIStroke")
	ftStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
	ftStroke.Color = Color3.fromRGB(0, 0, 0)
	ftStroke.Thickness = 2.0
	ftStroke.Parent = feverText
	CosmicUIJuice.ApplyResponsiveText(feverText, 11, 19)
end

-- 4B. BOUTON TÉLÉPORTATION RAPIDE PLACE CENTRALE / STATION + PILULE TOTEM SERVEUR
local shopTickerRefs: { LimitedTitle: TextLabel?, ShopTotemBtn: TextButton? } = {}
local selectedGiftUserId: number? = nil

local function formatHMS(sec: number): string
	local s = math.max(0, math.floor(sec))
	local h = math.floor(s / 3600)
	local m = math.floor((s % 3600) / 60)
	return string.format("%02d:%02d:%02d", h, m, s % 60)
end

local openShopFromHud: (() -> ())? = nil

do
	local shopHudBtn = Instance.new("TextButton")
	shopHudBtn.Name = "ShopRobuxHUDButton"
	shopHudBtn.AnchorPoint = Vector2.new(0, 0)
	shopHudBtn.Size = UDim2.new(0, 78, 0, 78)
	shopHudBtn.Position = UDim2.new(0, 14, 0, 240)
	shopHudBtn.ZIndex = 5
	shopHudBtn.Parent = screenGui
	CosmicUIJuice.StyleCandyTileButton(shopHudBtn, "rbxassetid://139258652734769", "SHOP", "Emerald", 42)

	local totemHudPill = Instance.new("TextLabel")
	totemHudPill.Name = "ServerTotemHUD"
	totemHudPill.AnchorPoint = Vector2.new(0, 0)
	totemHudPill.Size = UDim2.new(0, 166, 0, 24)
	totemHudPill.Position = UDim2.new(0, 14, 0, 520)
	totemHudPill.BackgroundColor3 = Color3.fromRGB(28, 18, 56)
	totemHudPill.Font = Enum.Font.Bangers
	totemHudPill.Text = "TOTEM x2 : 00:00"
	totemHudPill.TextColor3 = Color3.fromRGB(255, 225, 70)
	totemHudPill.TextSize = 15
	totemHudPill.Visible = false
	totemHudPill.Parent = screenGui
	applyComicStyle(totemHudPill, 10, 2.5)
	CosmicUIJuice.ApplyResponsiveText(totemHudPill, 10, 15)

	shopHudBtn.MouseButton1Click:Connect(function()
		CosmicSoundService.PlayUIClick()
		if openShopFromHud then
			openShopFromHud()
		end
	end)

	task.spawn(function()
		while true do
			task.wait(1)
			local now = os.time()
			local rotRem = MonetizationConfig.GetRotationRemainingSeconds(now)
			if shopTickerRefs.LimitedTitle then
				shopTickerRefs.LimitedTitle.Text = "⏳ ROTATION 48H : ÉCLIPSE [" .. formatHMS(rotRem) .. "]"
			end

			local totemEnd = (currentData.ActiveBuffs and currentData.ActiveBuffs.ServerSuperLuckEndTime) or 0
			local totemRem = totemEnd - now
			if totemRem > 0 then
				local m = math.floor(totemRem / 60)
				local s = totemRem % 60
				totemHudPill.Visible = true
				totemHudPill.Text = string.format("TOTEM x2 : %02d:%02d", m, s)
				if shopTickerRefs.SetTotemText then
					shopTickerRefs.SetTotemText(string.format("🔥 ACTIF : %02d:%02d (+10m cumulable) !", m, s), true)
				end
			else
				totemHudPill.Visible = false
				if shopTickerRefs.SetTotemText then
					shopTickerRefs.SetTotemText(nil, false)
				end
			end
		end
	end)
end

-- 5. BOUTON TOGGLE DU DRAWER (BAS CENTRE — PILULE DORÉE GLOSSY CANDY)
local toggleBtn = Instance.new("TextButton")
toggleBtn.Name = "ToggleUpgradesBtn"
toggleBtn.Size = UDim2.new(0, 200, 0, 56)
toggleBtn.Position = UDim2.new(0.5, -100, 1, -68)
toggleBtn.Font = Enum.Font.Bangers
toggleBtn.Text = ""
toggleBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
toggleBtn.TextSize = 30
toggleBtn.ZIndex = 14
toggleBtn.Parent = screenGui
CosmicUIJuice.StyleCandyButton(toggleBtn, "Gold", nil, nil, 16, 3.5)

do
	local menuBagIcon = Instance.new("ImageLabel")
	menuBagIcon.Name = "MenuBagIcon"
	menuBagIcon.Size = UDim2.new(0, 38, 0, 38)
	menuBagIcon.Position = UDim2.new(0, 20, 0.5, -19)
	menuBagIcon.BackgroundTransparency = 1
	menuBagIcon.ScaleType = Enum.ScaleType.Fit
	menuBagIcon.Image = "rbxassetid://134107845728895"
	menuBagIcon.Active = false
	menuBagIcon.ZIndex = 16
	menuBagIcon.Parent = toggleBtn

	local menuTextLbl = Instance.new("TextLabel")
	menuTextLbl.Name = "MenuTextLabel"
	menuTextLbl.Size = UDim2.new(1, -72, 1, -4)
	menuTextLbl.Position = UDim2.new(0, 62, 0, 2)
	menuTextLbl.BackgroundTransparency = 1
	menuTextLbl.Font = Enum.Font.Bangers
	menuTextLbl.Text = "MENU!"
	menuTextLbl.TextColor3 = Color3.fromRGB(255, 255, 255)
	menuTextLbl.TextSize = 30
	menuTextLbl.TextXAlignment = Enum.TextXAlignment.Center
	menuTextLbl.Active = false
	menuTextLbl.ZIndex = 16
	menuTextLbl.Parent = toggleBtn
	local mtStroke = Instance.new("UIStroke")
	mtStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
	mtStroke.Color = Color3.fromRGB(0, 0, 0)
	mtStroke.Thickness = 2.4
	mtStroke.Parent = menuTextLbl
	CosmicUIJuice.ApplyResponsiveText(menuTextLbl, 16, 30)
end

-- 6. LE BOTTOM DRAWER MULTI-ONGLETS (ADAPTATIF)
local drawer = Instance.new("Frame")
drawer.Name = "BottomDrawer"
drawer.AnchorPoint = Vector2.new(0.5, 0.5)
drawer.Size = UDim2.new(0.95, 0, 0.86, 0)
drawer.Position = UDim2.new(0.5, 0, 1.5, 0)
drawer.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
drawer.BackgroundTransparency = 0
drawer.ZIndex = 20
drawer.Parent = screenGui
CosmicUIJuice.StyleModalShell(drawer, Color3.fromRGB(140, 85, 255), "CandyShell")

local drawerSizeConstraint = Instance.new("UISizeConstraint")
drawerSizeConstraint.MinSize = Vector2.new(720, 440)
drawerSizeConstraint.MaxSize = Vector2.new(1440, 820)
drawerSizeConstraint.Parent = drawer

-- Barre d'onglets (Boxes, BlackHoles, Upgrades, Dimensions, Drones, Forge, Shop)
local tabButtonsBar = Instance.new("Frame")
tabButtonsBar.Name = "TabButtonsBar"
tabButtonsBar.Size = UDim2.new(1, -72, 0, 54)
tabButtonsBar.Position = UDim2.new(0, 14, 0, 10)
tabButtonsBar.BackgroundTransparency = 1
tabButtonsBar.ZIndex = 22
tabButtonsBar.Parent = drawer

do
	local tabListLayout = Instance.new("UIListLayout")
	tabListLayout.FillDirection = Enum.FillDirection.Horizontal
	tabListLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	tabListLayout.Padding = UDim.new(0.007, 0)
	tabListLayout.SortOrder = Enum.SortOrder.LayoutOrder
	tabListLayout.Parent = tabButtonsBar
end

local TAB_PALETTES: { [string]: string } = {
	Boxes = "Cyan",
	BlackHoles = "Violet",
	Upgrades = "Gold",
	Dimensions = "Indigo",
	Drones = "Mint",
	Forge = "Orange",
	Shop = "Emerald",
}

local tabOrderCounter = 0
local function createTabBtn(name: string, _posX: number, title: string)
	tabOrderCounter += 1
	local btn = Instance.new("TextButton")
	btn.Name = name .. "TabBtn"
	btn.LayoutOrder = tabOrderCounter
	btn.Size = UDim2.new(if name == "Upgrades" then 0.152 else 0.133, 0, 1, 0)
	btn.Font = Enum.Font.Bangers
	btn.Text = title
	btn.TextColor3 = Color3.fromRGB(255, 255, 255)
	btn.TextSize = 26
	btn.TextScaled = true
	btn.ZIndex = 23
	btn.Parent = tabButtonsBar
	CosmicUIJuice.StyleCandyButton(btn, TAB_PALETTES[name] or "Cyan", nil, nil, 10, (name == "Upgrades") and 3.5 or 2.8)
	local bStroke = btn:FindFirstChild("CandyComicBorder") :: UIStroke?
	if bStroke and name == "Upgrades" then
		bStroke.Color = Color3.fromRGB(255, 255, 255)
	end
	local tp = Instance.new("UIPadding")
	tp.PaddingLeft = UDim.new(0, 4)
	tp.PaddingRight = UDim.new(0, 4)
	tp.Parent = btn
	local tc = Instance.new("UITextSizeConstraint")
	tc.MaxTextSize = 24
	tc.MinTextSize = 10
	tc.Parent = btn
	return btn
end

local boxesTabBtn = createTabBtn("Boxes", 0, "📦 COFFRES")
local blackHolesTabBtn = createTabBtn("BlackHoles", 146, "🕳️ TROUS NOIRS")
local upgradesTabBtn = createTabBtn("Upgrades", 292, "⚡ AMÉLIORATIONS")
local dimensionsTabBtn = createTabBtn("Dimensions", 438, "🌌 MULTIVERSE")
local dronesTabBtn = createTabBtn("Drones", 520, "🤖 DRONES")
local forgeTabBtn = createTabBtn("Forge", 584, "🔥 FORGE")
local shopTabBtn = createTabBtn("Shop", 730, "👑 SHOP R$")

local closeDrawerBtn = Instance.new("TextButton")
closeDrawerBtn.Size = UDim2.new(0, 46, 0, 46)
closeDrawerBtn.Position = UDim2.new(1, -58, 0, 13)
closeDrawerBtn.Font = Enum.Font.Bangers
closeDrawerBtn.Text = "X"
closeDrawerBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
closeDrawerBtn.TextSize = 28
closeDrawerBtn.ZIndex = 25
closeDrawerBtn.Parent = drawer
CosmicUIJuice.StyleCandyButton(closeDrawerBtn, "Red", nil, nil, 12, 3.0)

-- CONTENEURS DE PAGES
local pagesContainer = Instance.new("Frame")
pagesContainer.Name = "PagesContainer"
pagesContainer.Size = UDim2.new(1, -30, 1, -80)
pagesContainer.Position = UDim2.new(0, 15, 0, 68)
pagesContainer.BackgroundTransparency = 1
pagesContainer.Parent = drawer

-- PAGE 1: UPGRADES (CENTRE D'AMÉLIORATIONS OBSERVATOIRE CENTRÉ 2x2)
local upgradesPage = Instance.new("ScrollingFrame")
local totalUpgradeLevelsLbl: TextLabel
local cardElements: { [string]: { LevelLabel: TextLabel, EffectLabel: TextLabel, BuyBtn: TextButton, MilestoneLabel: TextLabel?, MilestoneBar: Frame? } } = {}

do
	upgradesPage.Name = "UpgradesPage"
	upgradesPage.Size = UDim2.new(1, 0, 1, 0)
	upgradesPage.BackgroundTransparency = 1
	upgradesPage.ScrollBarThickness = 6
	upgradesPage.ScrollingDirection = Enum.ScrollingDirection.Y
	upgradesPage.AutomaticCanvasSize = Enum.AutomaticSize.Y
	upgradesPage.CanvasSize = UDim2.new(0, 0, 0, 0)
	upgradesPage.Visible = true
	upgradesPage.Parent = pagesContainer

	local upgPad = Instance.new("UIPadding")
	upgPad.PaddingTop = UDim.new(0, 6)
	upgPad.PaddingBottom = UDim.new(0, 14)
	upgPad.PaddingLeft = UDim.new(0, 10)
	upgPad.PaddingRight = UDim.new(0, 12)
	upgPad.Parent = upgradesPage

	local upgListLayout = Instance.new("UIListLayout")
	upgListLayout.SortOrder = Enum.SortOrder.LayoutOrder
	upgListLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	upgListLayout.Padding = UDim.new(0, 12)
	upgListLayout.Parent = upgradesPage

	local upgradesHero = CosmicUIJuice.CreateCandyBanner(upgradesPage, UDim2.new(0.96, 0, 0, 74), nil, "Indigo", nil, nil, 14, 3.2)
	upgradesHero.Name = "UpgradesHeroBanner"
	upgradesHero.LayoutOrder = 1

	local upgHeroSize = Instance.new("UISizeConstraint")
	upgHeroSize.MaxSize = Vector2.new(1120, 82)
	upgHeroSize.Parent = upgradesHero

	local upgHeroTitle = Instance.new("TextLabel")
	upgHeroTitle.Size = UDim2.new(0.68, -16, 0, 34)
	upgHeroTitle.Position = UDim2.new(0, 18, 0, 8)
	upgHeroTitle.BackgroundTransparency = 1
	upgHeroTitle.Font = Enum.Font.Bangers
	upgHeroTitle.Text = "⚡ CENTRE D'AMÉLIORATIONS DE STATION"
	upgHeroTitle.TextColor3 = Color3.fromRGB(255, 235, 85)
	upgHeroTitle.TextSize = 28
	upgHeroTitle.TextScaled = true
	upgHeroTitle.TextXAlignment = Enum.TextXAlignment.Left
	upgHeroTitle.ZIndex = 3
	upgHeroTitle.Parent = upgradesHero
	local upgHeroTS = Instance.new("UIStroke")
	upgHeroTS.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
	upgHeroTS.Color = Color3.fromRGB(0, 0, 0)
	upgHeroTS.Thickness = 2.4
	upgHeroTS.Parent = upgHeroTitle
	local upgHeroTC = Instance.new("UITextSizeConstraint")
	upgHeroTC.MaxTextSize = 28
	upgHeroTC.MinTextSize = 16
	upgHeroTC.Parent = upgHeroTitle

	local upgHeroSub = Instance.new("TextLabel")
	upgHeroSub.Size = UDim2.new(0.68, -16, 0, 22)
	upgHeroSub.Position = UDim2.new(0, 18, 0, 42)
	upgHeroSub.BackgroundTransparency = 1
	upgHeroSub.Font = Enum.Font.FredokaOne
	upgHeroSub.Text = "Optimisez vos broyeurs, cristaux, chance et surcharge"
	upgHeroSub.TextColor3 = Color3.fromRGB(255, 255, 255)
	upgHeroSub.TextSize = 16
	upgHeroSub.TextXAlignment = Enum.TextXAlignment.Left
	upgHeroSub.TextTruncate = Enum.TextTruncate.AtEnd
	upgHeroSub.ZIndex = 3
	upgHeroSub.Parent = upgradesHero
	local upgSubTS = Instance.new("UIStroke")
	upgSubTS.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
	upgSubTS.Color = Color3.fromRGB(0, 0, 0)
	upgSubTS.Thickness = 1.6
	upgSubTS.Parent = upgHeroSub
	CosmicUIJuice.ApplyResponsiveText(upgHeroSub, 11, 16)

	local totalUpgPill = CosmicUIJuice.CreateCandyBanner(upgradesHero, UDim2.new(0.28, -12, 0, 44), UDim2.new(0.72, 0, 0.5, -22), "Cyan", nil, nil, 12, 2.5)
	totalUpgPill.Name = "TotalUpgradeLevelsPill"
	totalUpgPill.ZIndex = 3

	totalUpgradeLevelsLbl = Instance.new("TextLabel")
	totalUpgradeLevelsLbl.Name = "TotalUpgradeLevelsLabel"
	totalUpgradeLevelsLbl.Size = UDim2.new(1, -10, 1, 0)
	totalUpgradeLevelsLbl.Position = UDim2.new(0, 5, 0, 0)
	totalUpgradeLevelsLbl.BackgroundTransparency = 1
	totalUpgradeLevelsLbl.Font = Enum.Font.Bangers
	totalUpgradeLevelsLbl.Text = "NIVEAU TOTAL : 0"
	totalUpgradeLevelsLbl.TextColor3 = Color3.fromRGB(255, 255, 255)
	totalUpgradeLevelsLbl.TextSize = 22
	totalUpgradeLevelsLbl.TextScaled = true
	totalUpgradeLevelsLbl.ZIndex = 5
	totalUpgradeLevelsLbl.Parent = totalUpgPill
	local totUpgTS = Instance.new("UIStroke")
	totUpgTS.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
	totUpgTS.Color = Color3.fromRGB(0, 0, 0)
	totUpgTS.Thickness = 2.0
	totUpgTS.Parent = totalUpgradeLevelsLbl
	local totUpgTC = Instance.new("UITextSizeConstraint")
	totUpgTC.MaxTextSize = 22
	totUpgTC.MinTextSize = 13
	totUpgTC.Parent = totalUpgradeLevelsLbl

	local upgradesGridFrame = Instance.new("Frame")
	upgradesGridFrame.Name = "UpgradesGridFrame"
	upgradesGridFrame.Size = UDim2.new(0.96, 0, 0, 0)
	upgradesGridFrame.AutomaticSize = Enum.AutomaticSize.Y
	upgradesGridFrame.BackgroundTransparency = 1
	upgradesGridFrame.LayoutOrder = 2
	upgradesGridFrame.Parent = upgradesPage

	local upgGridSize = Instance.new("UISizeConstraint")
	upgGridSize.MaxSize = Vector2.new(1120, 2000)
	upgGridSize.Parent = upgradesGridFrame

	local uiGridLayout = Instance.new("UIGridLayout")
	uiGridLayout.CellSize = UDim2.new(0.485, 0, 0, 224)
	uiGridLayout.CellPadding = UDim2.new(0.025, 0, 0, 14)
	uiGridLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	uiGridLayout.Parent = upgradesGridFrame

	local upgradeOrder = { "PullFrequency", "CrystalCondenser", "AnomalyLuck", "FeverOvercharge" }
	local UPGRADE_ICONS: { [string]: string } = {
		PullFrequency = "rbxassetid://81211907689198",
		CrystalCondenser = "rbxassetid://135429198612063",
		AnomalyLuck = "rbxassetid://114901536995216",
		FeverOvercharge = "rbxassetid://79709453122240",
	}
	local UPGRADE_PALETTES: { [string]: string } = {
		PullFrequency = "Cyan",
		CrystalCondenser = "Emerald",
		AnomalyLuck = "Gold",
		FeverOvercharge = "Orange",
	}

	for _, upgradeId in ipairs(upgradeOrder) do
		local def = UpgradesConfig[upgradeId]
		if not def then continue end
		local palName = UPGRADE_PALETTES[upgradeId] or "Cyan"

		local card = CosmicUIJuice.CreateCandyBanner(upgradesGridFrame, UDim2.new(0, 100, 0, 224), nil, palName, nil, nil, 14, 3.2)
		card.Name = upgradeId .. "Card"

		local iconBadge = Instance.new("Frame")
		iconBadge.Name = "IconBadge"
		iconBadge.Size = UDim2.new(0, 50, 0, 50)
		iconBadge.Position = UDim2.new(0, 12, 0, 10)
		iconBadge.BackgroundColor3 = Color3.fromRGB(20, 14, 46)
		iconBadge.BackgroundTransparency = 0.35
		iconBadge.ZIndex = 3
		iconBadge.Parent = card
		applyComicStyle(iconBadge, 12, 2.2, Color3.fromRGB(255, 255, 255))

		local icon = Instance.new("ImageLabel")
		icon.Size = UDim2.new(1, -6, 1, -6)
		icon.Position = UDim2.new(0, 3, 0, 3)
		icon.BackgroundTransparency = 1
		icon.ScaleType = Enum.ScaleType.Fit
		icon.Image = UPGRADE_ICONS[upgradeId] or "rbxassetid://81211907689198"
		icon.ZIndex = 4
		icon.Parent = iconBadge

		local title = Instance.new("TextLabel")
		title.Size = UDim2.new(1, -78, 0, 26)
		title.Position = UDim2.new(0, 70, 0, 10)
		title.BackgroundTransparency = 1
		title.Font = Enum.Font.Bangers
		title.Text = string.upper(def.Name)
		title.TextColor3 = Color3.fromRGB(255, 255, 255)
		title.TextSize = 23
		title.TextXAlignment = Enum.TextXAlignment.Left
		title.TextTruncate = Enum.TextTruncate.AtEnd
		title.ZIndex = 3
		title.Parent = card
		local tStroke = Instance.new("UIStroke")
		tStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
		tStroke.Color = Color3.fromRGB(0, 0, 0)
		tStroke.Thickness = 2.2
		tStroke.Parent = title

		local levelLabel = Instance.new("TextLabel")
		levelLabel.Size = UDim2.new(1, -78, 0, 20)
		levelLabel.Position = UDim2.new(0, 70, 0, 36)
		levelLabel.BackgroundTransparency = 1
		levelLabel.Font = Enum.Font.FredokaOne
		levelLabel.Text = "Niv. 0 / " .. (def.MaxLevel == math.huge and "∞" or tostring(def.MaxLevel))
		levelLabel.TextColor3 = Color3.fromRGB(255, 245, 140)
		levelLabel.TextSize = 18
		levelLabel.TextXAlignment = Enum.TextXAlignment.Left
		levelLabel.ZIndex = 3
		levelLabel.Parent = card
		local lStroke = Instance.new("UIStroke")
		lStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
		lStroke.Color = Color3.fromRGB(0, 0, 0)
		lStroke.Thickness = 1.8
		lStroke.Parent = levelLabel

		local effectBox = Instance.new("Frame")
		effectBox.Name = "EffectBox"
		effectBox.Size = UDim2.new(1, -24, 0, 44)
		effectBox.Position = UDim2.new(0, 12, 0, 64)
		effectBox.BackgroundColor3 = Color3.fromRGB(16, 10, 38)
		effectBox.BackgroundTransparency = 0.40
		effectBox.ZIndex = 3
		effectBox.Parent = card
		applyComicStyle(effectBox, 10, 2.0, Color3.fromRGB(0, 0, 0))

		local effectLabel = Instance.new("TextLabel")
		effectLabel.Size = UDim2.new(1, -14, 1, -4)
		effectLabel.Position = UDim2.new(0, 7, 0, 2)
		effectLabel.BackgroundTransparency = 1
		effectLabel.Font = Enum.Font.FredokaOne
		effectLabel.Text = def.FormatEffect(def.GetEffect(0))
		effectLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
		effectLabel.TextSize = 16
		effectLabel.TextWrapped = true
		effectLabel.TextXAlignment = Enum.TextXAlignment.Center
		effectLabel.ZIndex = 4
		effectLabel.Parent = effectBox
		local eStroke = Instance.new("UIStroke")
		eStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
		eStroke.Color = Color3.fromRGB(0, 0, 0)
		eStroke.Thickness = 1.6
		eStroke.Parent = effectLabel

		-- Jalon de progression tous les 10 niveaux (PullFrequency)
		local milestoneLabel: TextLabel? = nil
		local milestoneFill: Frame? = nil
		if def.GetMilestoneBonus then
			local milestoneBg = Instance.new("Frame")
			milestoneBg.Name = "MilestoneBg"
			milestoneBg.Size = UDim2.new(1, -24, 0, 12)
			milestoneBg.Position = UDim2.new(0, 12, 0, 113)
			milestoneBg.BackgroundColor3 = Color3.fromRGB(16, 10, 34)
			milestoneBg.BackgroundTransparency = 0.30
			milestoneBg.BorderSizePixel = 0
			milestoneBg.ZIndex = 3
			milestoneBg.Parent = card
			applyComicStyle(milestoneBg, 6, 1.5, Color3.fromRGB(0, 0, 0))

			milestoneFill = Instance.new("Frame")
			milestoneFill.Name = "Fill"
			milestoneFill.Size = UDim2.new(0, 0, 1, 0)
			milestoneFill.BackgroundColor3 = Color3.fromRGB(255, 230, 70)
			milestoneFill.BorderSizePixel = 0
			milestoneFill.ZIndex = 4
			milestoneFill.Parent = milestoneBg
			local mfCorner = Instance.new("UICorner", milestoneFill)
			mfCorner.CornerRadius = UDim.new(1, 0)

			milestoneLabel = Instance.new("TextLabel")
			milestoneLabel.Name = "MilestoneLabel"
			milestoneLabel.Size = UDim2.new(1, -24, 0, 28)
			milestoneLabel.Position = UDim2.new(0, 12, 0, 127)
			milestoneLabel.BackgroundTransparency = 1
			milestoneLabel.Font = Enum.Font.FredokaOne
			milestoneLabel.Text = "Palier Niv. 10 : Évolution Débris"
			milestoneLabel.TextColor3 = Color3.fromRGB(255, 240, 115)
			milestoneLabel.TextSize = 14
			milestoneLabel.TextWrapped = true
			milestoneLabel.TextXAlignment = Enum.TextXAlignment.Center
			milestoneLabel.ZIndex = 3
			milestoneLabel.Parent = card
			local mStroke = Instance.new("UIStroke")
			mStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
			mStroke.Color = Color3.fromRGB(0, 0, 0)
			mStroke.Thickness = 1.6
			mStroke.Parent = milestoneLabel
		end

		local buyBtn = Instance.new("TextButton")
		buyBtn.Size = UDim2.new(1, -24, 0, 48)
		buyBtn.Position = UDim2.new(0, 12, 1, -58)
		buyBtn.Font = Enum.Font.Bangers
		buyBtn.Text = "$" .. NumberFormatter.Format(def.GetCost(0))
		buyBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
		buyBtn.TextSize = 24
		buyBtn.ZIndex = 4
		buyBtn.Parent = card
		CosmicUIJuice.StyleCandyButton(buyBtn, "Buy", nil, nil, 12, 2.8)

		cardElements[upgradeId] = {
			LevelLabel = levelLabel,
			EffectLabel = effectLabel,
			BuyBtn = buyBtn,
			MilestoneLabel = milestoneLabel,
			MilestoneBar = milestoneFill,
		}

		buyBtn.MouseButton1Click:Connect(function()
			CosmicSoundService.PlayUIClick()
			local success = buyUpgradeFunction:InvokeServer(upgradeId, isBuyMax)
			if success then
				CosmicSoundService.PlayPurchaseSuccess()
			end
		end)
	end
end

-- PAGE 2: DIMENSIONS (ASCENSION HERO CARD + CARROUSEL HERO MULTIVERSE)
local dimensionsPage = Instance.new("Frame")
dimensionsPage.Name = "DimensionsPage"
dimensionsPage.Size = UDim2.new(1, 0, 1, 0)
dimensionsPage.BackgroundTransparency = 1
dimensionsPage.Visible = false
dimensionsPage.Parent = pagesContainer

-- HERO CARD : 🌌 ASCENSION MULTIVERSELLE (UNIVERS II+)
local ascensionUI: {
	UniverseLabel: TextLabel,
	BonusLabel: TextLabel,
	ReqDimLabel: TextLabel,
	ReqCodexLabel: TextLabel,
	ReqCashLabel: TextLabel,
	AscendBtn: TextButton,
	ModalOverlay: Frame,
	ModalTitle: TextLabel,
	ModalRewardLabel: TextLabel,
	ModalConfirmBtn: TextButton,
}

do
	local heroCard = CosmicUIJuice.CreateCandyBanner(dimensionsPage, UDim2.new(1, 0, 0, 104), UDim2.new(0, 0, 0, 0), "Purple", nil, nil, 14, 3.2)
	heroCard.Name = "AscensionHeroCard"

	local heroTitle = Instance.new("TextLabel")
	heroTitle.Size = UDim2.new(0.68, -16, 0, 22)
	heroTitle.Position = UDim2.new(0, 14, 0, 4)
	heroTitle.BackgroundTransparency = 1
	heroTitle.Font = Enum.Font.Bangers
	heroTitle.Text = "🌌 ASCENSION MULTIVERSELLE"
	heroTitle.TextColor3 = Color3.fromRGB(255, 235, 90)
	heroTitle.TextSize = 20
	heroTitle.TextXAlignment = Enum.TextXAlignment.Left
	heroTitle.ZIndex = 3
	heroTitle.Parent = heroCard
	local htStroke = Instance.new("UIStroke")
	htStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
	htStroke.Color = Color3.fromRGB(0, 0, 0)
	htStroke.Thickness = 2.2
	htStroke.Parent = heroTitle

	local ascUnivLbl = Instance.new("TextLabel")
	ascUnivLbl.Size = UDim2.new(0.68, -16, 0, 16)
	ascUnivLbl.Position = UDim2.new(0, 14, 0, 26)
	ascUnivLbl.BackgroundTransparency = 1
	ascUnivLbl.Font = Enum.Font.FredokaOne
	ascUnivLbl.Text = "Univers Actuel : U-I • Bonus : ×1.0 GPM | ×1.00 Luck Mutations"
	ascUnivLbl.TextColor3 = Color3.fromRGB(255, 255, 255)
	ascUnivLbl.TextSize = 14
	ascUnivLbl.TextScaled = true
	ascUnivLbl.TextXAlignment = Enum.TextXAlignment.Left
	ascUnivLbl.ZIndex = 3
	ascUnivLbl.Parent = heroCard
	local auStroke = Instance.new("UIStroke")
	auStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
	auStroke.Color = Color3.fromRGB(0, 0, 0)
	auStroke.Thickness = 1.6
	auStroke.Parent = ascUnivLbl
	local ascUnivTc = Instance.new("UITextSizeConstraint")
	ascUnivTc.MinTextSize = 10
	ascUnivTc.MaxTextSize = 14
	ascUnivTc.Parent = ascUnivLbl

	local ascBonusLbl = Instance.new("TextLabel")
	ascBonusLbl.Size = UDim2.new(0.68, -16, 0, 16)
	ascBonusLbl.Position = UDim2.new(0, 14, 0, 43)
	ascBonusLbl.BackgroundTransparency = 1
	ascBonusLbl.Font = Enum.Font.FredokaOne
	ascBonusLbl.Text = "Prochain Univers (U-II) : ×2.0 GPM Permanent | ×1.35 Luck Mutations"
	ascBonusLbl.TextColor3 = Color3.fromRGB(145, 255, 205)
	ascBonusLbl.TextSize = 14
	ascBonusLbl.TextScaled = true
	ascBonusLbl.TextXAlignment = Enum.TextXAlignment.Left
	ascBonusLbl.ZIndex = 3
	ascBonusLbl.Parent = heroCard
	local abStroke = Instance.new("UIStroke")
	abStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
	abStroke.Color = Color3.fromRGB(0, 0, 0)
	abStroke.Thickness = 1.6
	abStroke.Parent = ascBonusLbl
	local ascBonusTc = Instance.new("UITextSizeConstraint")
	ascBonusTc.MinTextSize = 10
	ascBonusTc.MaxTextSize = 14
	ascBonusTc.Parent = ascBonusLbl

	local reqsRow = Instance.new("Frame")
	reqsRow.Size = UDim2.new(0.68, -16, 0, 38)
	reqsRow.Position = UDim2.new(0, 14, 0, 61)
	reqsRow.BackgroundTransparency = 1
	reqsRow.ZIndex = 3
	reqsRow.Parent = heroCard

	local reqLayout = Instance.new("UIListLayout")
	reqLayout.FillDirection = Enum.FillDirection.Horizontal
	reqLayout.Padding = UDim.new(0, 6)
	reqLayout.SortOrder = Enum.SortOrder.LayoutOrder
	reqLayout.Parent = reqsRow

	local function makeReqPill(order: number, defaultText: string): TextLabel
		local lbl = Instance.new("TextLabel")
		lbl.LayoutOrder = order
		lbl.Size = UDim2.new(0.326, 0, 1, 0)
		lbl.BackgroundColor3 = Color3.fromRGB(20, 12, 44)
		lbl.BackgroundTransparency = 0.28
		lbl.Font = Enum.Font.FredokaOne
		lbl.Text = defaultText
		lbl.TextColor3 = Color3.fromRGB(255, 160, 160)
		lbl.TextSize = 16
		lbl.TextWrapped = true
		lbl.ZIndex = 4
		lbl.Parent = reqsRow
		applyComicStyle(lbl, 10, 2.0, Color3.fromRGB(0, 0, 0))
		local pStroke = Instance.new("UIStroke")
		pStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
		pStroke.Color = Color3.fromRGB(0, 0, 0)
		pStroke.Thickness = 1.5
		pStroke.Parent = lbl
		CosmicUIJuice.ApplyResponsiveText(lbl, 11, 16)
		return lbl
	end

	local reqDimLbl = makeReqPill(1, "🔒 Dim 15\n(1 / 15)")
	local reqCodexLbl = makeReqPill(2, "🔒 Codex D15 (75%)\n(0 / 12)")
	local reqCashLbl = makeReqPill(3, "🔒 $25.0Qa\n($0)")

	local ascendBtn = Instance.new("TextButton")
	ascendBtn.Name = "AscendHeroButton"
	ascendBtn.Size = UDim2.new(0.30, -10, 0, 86)
	ascendBtn.Position = UDim2.new(0.69, 4, 0.5, -43)
	ascendBtn.Font = Enum.Font.Bangers
	ascendBtn.Text = "⚡ ASCENSIONNER\n(+250 ⚛️)"
	ascendBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	ascendBtn.TextSize = 22
	ascendBtn.TextWrapped = true
	ascendBtn.ZIndex = 4
	ascendBtn.Parent = heroCard
	CosmicUIJuice.StyleCandyButton(ascendBtn, "Slate", nil, nil, 12, 3.0)
	CosmicUIJuice.ApplyResponsiveText(ascendBtn, 14, 24)

	-- MODALE DE CONFIRMATION ASCENSION (Conservé vs Réinitialisé)
	local modalOverlay = Instance.new("Frame")
	modalOverlay.Name = "AscensionConfirmModal"
	modalOverlay.Size = UDim2.new(1, 0, 1, 0)
	modalOverlay.BackgroundColor3 = Color3.fromRGB(5, 3, 12)
	modalOverlay.BackgroundTransparency = 0.35
	modalOverlay.Active = true
	modalOverlay.Visible = false
	modalOverlay.ZIndex = 280
	modalOverlay.Parent = screenGui

	local modalBox = Instance.new("Frame")
	modalBox.AnchorPoint = Vector2.new(0.5, 0.5)
	modalBox.Size = UDim2.new(0.92, 0, 0.88, 0)
	modalBox.Position = UDim2.new(0.5, 0, 0.5, 0)
	modalBox.Active = true
	modalBox.ZIndex = 281
	modalBox.Parent = modalOverlay
	CosmicUIJuice.StyleModalShell(modalBox, Color3.fromRGB(190, 80, 255), "Purple")
	local modalSizeConstraint = Instance.new("UISizeConstraint")
	modalSizeConstraint.MinSize = Vector2.new(320, 340)
	modalSizeConstraint.MaxSize = Vector2.new(640, 430)
	modalSizeConstraint.Parent = modalBox

	local modalTitle = Instance.new("TextLabel")
	modalTitle.Size = UDim2.new(1, -24, 0, 40)
	modalTitle.Position = UDim2.new(0, 12, 0, 10)
	modalTitle.BackgroundTransparency = 1
	modalTitle.Font = Enum.Font.Bangers
	modalTitle.Text = "🌌 CONFIRMER L'ASCENSION → UNIVERS II"
	modalTitle.TextColor3 = Color3.fromRGB(255, 215, 90)
	modalTitle.TextSize = 28
	modalTitle.ZIndex = 282
	modalTitle.Parent = modalBox
	CosmicUIJuice.ApplyResponsiveText(modalTitle, 14, 28)

	local modalReward = Instance.new("TextLabel")
	modalReward.Size = UDim2.new(1, -24, 0, 34)
	modalReward.Position = UDim2.new(0, 12, 0, 52)
	modalReward.BackgroundColor3 = Color3.fromRGB(45, 18, 78)
	modalReward.Font = Enum.Font.FredokaOne
	modalReward.Text = "+250 ⚛️ Antimatière • ×2.0 GPM Permanent • ×1.35 Luck Mutations"
	modalReward.TextColor3 = Color3.fromRGB(0, 255, 190)
	modalReward.TextSize = 16
	modalReward.ZIndex = 282
	modalReward.Parent = modalBox
	applyComicStyle(modalReward, 8, 2, Color3.fromRGB(0, 220, 170))
	CosmicUIJuice.ApplyResponsiveText(modalReward, 11, 16)

	local keptCol = Instance.new("Frame")
	keptCol.Size = UDim2.new(0.47, 0, 1, -172)
	keptCol.Position = UDim2.new(0.025, 0, 0, 98)
	keptCol.BackgroundColor3 = Color3.fromRGB(12, 34, 28)
	keptCol.ZIndex = 282
	keptCol.Parent = modalBox
	applyComicStyle(keptCol, 10, 2, Color3.fromRGB(0, 230, 150))

	local keptHeader = Instance.new("TextLabel")
	keptHeader.Size = UDim2.new(1, -12, 0, 28)
	keptHeader.Position = UDim2.new(0, 6, 0, 6)
	keptHeader.BackgroundTransparency = 1
	keptHeader.Font = Enum.Font.Bangers
	keptHeader.Text = "✅ CONSERVÉ"
	keptHeader.TextColor3 = Color3.fromRGB(0, 255, 170)
	keptHeader.TextSize = 22
	keptHeader.ZIndex = 283
	keptHeader.Parent = keptCol
	CosmicUIJuice.ApplyResponsiveText(keptHeader, 14, 22)

	local keptBody = Instance.new("TextLabel")
	keptBody.Size = UDim2.new(1, -16, 1, -38)
	keptBody.Position = UDim2.new(0, 8, 0, 34)
	keptBody.BackgroundTransparency = 1
	keptBody.Font = Enum.Font.FredokaOne
	keptBody.Text = "• 📖 Codex, Paliers & Récompenses\n• 📜 Quêtes Histoire & Lore\n• 🤖 Drones & Niveaux Laser\n• 🔮 Éclats & ⚛️ Jetons (+250)\n• 💎 Cristaux (min. 25) & Total Rolls\n• 👑 Passes, Baies VIP/Extra & Cosmétiques\n• 🔥 Streak 7J & Fidélité"
	keptBody.TextColor3 = Color3.fromRGB(220, 255, 235)
	keptBody.TextSize = 17
	keptBody.TextWrapped = true
	keptBody.TextYAlignment = Enum.TextYAlignment.Top
	keptBody.TextXAlignment = Enum.TextXAlignment.Left
	keptBody.ZIndex = 283
	keptBody.Parent = keptCol
	CosmicUIJuice.ApplyResponsiveText(keptBody, 12, 17)

	local resetCol = Instance.new("Frame")
	resetCol.Size = UDim2.new(0.47, 0, 1, -172)
	resetCol.Position = UDim2.new(0.505, 0, 0, 98)
	resetCol.BackgroundColor3 = Color3.fromRGB(40, 14, 24)
	resetCol.ZIndex = 282
	resetCol.Parent = modalBox
	applyComicStyle(resetCol, 10, 2, Color3.fromRGB(255, 90, 90))

	local resetHeader = Instance.new("TextLabel")
	resetHeader.Size = UDim2.new(1, -12, 0, 28)
	resetHeader.Position = UDim2.new(0, 6, 0, 6)
	resetHeader.BackgroundTransparency = 1
	resetHeader.Font = Enum.Font.Bangers
	resetHeader.Text = "🔄 RÉINITIALISÉ"
	resetHeader.TextColor3 = Color3.fromRGB(255, 110, 110)
	resetHeader.TextSize = 22
	resetHeader.ZIndex = 283
	resetHeader.Parent = resetCol
	CosmicUIJuice.ApplyResponsiveText(resetHeader, 14, 22)

	local resetBody = Instance.new("TextLabel")
	resetBody.Size = UDim2.new(1, -16, 1, -38)
	resetBody.Position = UDim2.new(0, 8, 0, 34)
	resetBody.BackgroundTransparency = 1
	resetBody.Font = Enum.Font.FredokaOne
	resetBody.Text = "• 🌀 Dimension ramenée à Dim 1\n• 💵 Cash ramené à $200\n• ⬆️ Améliorations Station à Niv. 0\n• 🎯 Compteurs Pity à 0\n• 🚀 Expéditions actives annulées\n• 🕳️ Inventaire → 1× Fissure T1\n   (Rang A • Pureté 100% en Baie #1)"
	resetBody.TextColor3 = Color3.fromRGB(255, 220, 220)
	resetBody.TextSize = 17
	resetBody.TextWrapped = true
	resetBody.TextYAlignment = Enum.TextYAlignment.Top
	resetBody.TextXAlignment = Enum.TextXAlignment.Left
	resetBody.ZIndex = 283
	resetBody.Parent = resetCol
	CosmicUIJuice.ApplyResponsiveText(resetBody, 12, 17)

	local cancelBtn = Instance.new("TextButton")
	cancelBtn.Size = UDim2.new(0.42, 0, 0, 50)
	cancelBtn.Position = UDim2.new(0.05, 0, 1, -64)
	cancelBtn.Font = Enum.Font.Bangers
	cancelBtn.Text = "❌ ANNULER"
	cancelBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	cancelBtn.TextSize = 22
	cancelBtn.ZIndex = 283
	cancelBtn.Parent = modalBox
	CosmicUIJuice.StyleCandyButton(cancelBtn, "Red", nil, nil, 10, 2.8)
	CosmicUIJuice.ApplyResponsiveText(cancelBtn, 14, 22)

	local confirmBtn = Instance.new("TextButton")
	confirmBtn.Size = UDim2.new(0.46, 0, 0, 50)
	confirmBtn.Position = UDim2.new(0.49, 0, 1, -64)
	confirmBtn.Font = Enum.Font.Bangers
	confirmBtn.Text = "⚡ CONFIRMER L'ASCENSION"
	confirmBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	confirmBtn.TextSize = 22
	confirmBtn.ZIndex = 283
	confirmBtn.Parent = modalBox
	CosmicUIJuice.StyleCandyButton(confirmBtn, "Buy", nil, nil, 10, 2.8)
	CosmicUIJuice.ApplyResponsiveText(confirmBtn, 14, 22)

	ascensionUI = {
		UniverseLabel = ascUnivLbl,
		BonusLabel = ascBonusLbl,
		ReqDimLabel = reqDimLbl,
		ReqCodexLabel = reqCodexLbl,
		ReqCashLabel = reqCashLbl,
		AscendBtn = ascendBtn,
		ModalOverlay = modalOverlay,
		ModalTitle = modalTitle,
		ModalRewardLabel = modalReward,
		ModalConfirmBtn = confirmBtn,
	}

	ascendBtn.MouseButton1Click:Connect(function()
		local curDim = currentData.Dimension or 1
		local d15Status = CodexConfig.CheckDimensionUnlock(AscensionConfig.REQUIRED_DIMENSION, currentData.Codex or {})
		local hasDim = curDim >= AscensionConfig.REQUIRED_DIMENSION
		local hasCodex = d15Status.CanProgress == true
		local hasCash = (currentData.Credits or 0) >= AscensionConfig.ASCENSION_CREDITS_COST
		if not (hasDim and hasCodex and hasCash) then
			CosmicSoundService.PlayUIError()
			if not hasDim then
				showDrawerToast(string.format("🔒 Atteignez d'abord la Dimension %d !", AscensionConfig.REQUIRED_DIMENSION), Color3.fromRGB(255, 100, 100))
			elseif not hasCodex then
				showDrawerToast("🔒 " .. tostring(d15Status.Reason or "Complétez 75% du Codex Dim 15 !"), Color3.fromRGB(255, 100, 100))
			else
				showDrawerToast(string.format("🔒 $%s requis pour Ascensionner !", NumberFormatter.Format(AscensionConfig.ASCENSION_CREDITS_COST)), Color3.fromRGB(255, 100, 100))
			end
			return
		end
		CosmicSoundService.PlayUIClick()
		modalOverlay.Visible = true
	end)

	cancelBtn.MouseButton1Click:Connect(function()
		CosmicSoundService.PlayUIClick()
		modalOverlay.Visible = false
	end)

	local isAscending = false
	confirmBtn.MouseButton1Click:Connect(function()
		if isAscending then return end
		isAscending = true
		CosmicSoundService.PlayUIClick()
		local ok, success, msg = pcall(function()
			return ascendFunction:InvokeServer()
		end)
		isAscending = false
		modalOverlay.Visible = false
		if ok and success then
			CosmicSoundService.PlayPurchaseSuccess()
			showDrawerToast(tostring(msg or "⚡ ASCENSION RÉUSSIE !"), Color3.fromRGB(215, 110, 255))
			refreshUI()
		else
			CosmicSoundService.PlayUIError()
			showDrawerToast("⚠️ " .. tostring((ok and msg) or "Ascension impossible"), Color3.fromRGB(255, 90, 90))
		end
	end)
end

local maxDimCount = DimensionsConfig.GetMaxDimension()
local selectedDimId: number = 1
local userSelectedDim = false
local dimensionsUI: { [string]: any } = {}
local renderDimensionsStage: (slideDir: number?) -> ()

do
	local STEP_X = 246
	local LEFT_PAD = 136
	local TOTAL_ROADMAP_W = LEFT_PAD * 2 + math.max(0, maxDimCount - 1) * STEP_X
	local ODD_Y_SCALE = 0.53
	local EVEN_Y_SCALE = 0.47

	local roadmapShell = CosmicUIJuice.CreateCandyBanner(dimensionsPage, UDim2.new(1, 0, 1, -164), UDim2.new(0, 0, 0, 110), "Indigo", nil, nil, 16, 3.2)
	roadmapShell.Name = "DimensionsRoadmapShell"
	dimensionsUI.Stage = roadmapShell

	local roadmapScroll = Instance.new("ScrollingFrame")
	roadmapScroll.Name = "DimensionsRoadmapScroll"
	roadmapScroll.Size = UDim2.new(1, -12, 1, -12)
	roadmapScroll.Position = UDim2.new(0, 6, 0, 6)
	roadmapScroll.BackgroundTransparency = 1
	roadmapScroll.BorderSizePixel = 0
	roadmapScroll.ScrollingDirection = Enum.ScrollingDirection.X
	roadmapScroll.AutomaticCanvasSize = Enum.AutomaticSize.X
	roadmapScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
	roadmapScroll.ClipsDescendants = true
	roadmapScroll.ScrollBarThickness = 6
	roadmapScroll.ScrollBarImageColor3 = Color3.fromRGB(145, 225, 255)
	roadmapScroll.ZIndex = 4
	roadmapScroll.Parent = roadmapShell
	dimensionsUI.RoadmapScroll = roadmapScroll

	local roadmapContent = Instance.new("Frame")
	roadmapContent.Name = "RoadmapContent"
	roadmapContent.Size = UDim2.new(0, TOTAL_ROADMAP_W, 1, 0)
	roadmapContent.Position = UDim2.new(0, 0, 0, 0)
	roadmapContent.BackgroundTransparency = 1
	roadmapContent.ZIndex = 4
	roadmapContent.Parent = roadmapScroll
	dimensionsUI.RoadmapContent = roadmapContent

	local activeScrollTween: Tween? = nil
	local function scrollToDimension(dimId: number, instant: boolean?)
		local clamped = math.clamp(dimId, 1, maxDimCount)
		local function doScroll()
			if not roadmapScroll.Parent then return end
			local vpW = roadmapScroll.AbsoluteWindowSize.X
			if vpW <= 0 then return end
			local nodeCenterX = LEFT_PAD + (clamped - 1) * STEP_X
			local maxScrollX = math.max(0, TOTAL_ROADMAP_W - vpW)
			local targetX = math.clamp(nodeCenterX - (vpW * 0.5), 0, maxScrollX)
			if activeScrollTween then
				activeScrollTween:Cancel()
				activeScrollTween = nil
			end
			if instant then
				roadmapScroll.CanvasPosition = Vector2.new(targetX, 0)
			else
				local tw = TweenService:Create(
					roadmapScroll,
					TweenInfo.new(0.32, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
					{ CanvasPosition = Vector2.new(targetX, 0) }
				)
				activeScrollTween = tw
				tw:Play()
			end
		end
		if roadmapScroll.AbsoluteWindowSize.X <= 0 then
			task.defer(doScroll)
		else
			doScroll()
		end
	end
	dimensionsUI.ScrollToDimension = scrollToDimension

	-- Glowing dotted Candy progression path between consecutive nodes (1..14)
	local segmentDots: { [number]: { Frame } } = {}
	for i = 1, maxDimCount - 1 do
		local x1 = LEFT_PAD + (i - 1) * STEP_X + 76
		local x2 = LEFT_PAD + i * STEP_X - 76
		local y1 = (i % 2 == 1) and ODD_Y_SCALE or EVEN_Y_SCALE
		local y2 = ((i + 1) % 2 == 1) and ODD_Y_SCALE or EVEN_Y_SCALE
		local dotsList: { Frame } = {}
		local dotCount = 6
		for d = 1, dotCount do
			local alpha = (d - 0.5) / dotCount
			local dot = Instance.new("Frame")
			dot.Name = string.format("PathDot_%d_%d", i, d)
			dot.AnchorPoint = Vector2.new(0.5, 0.5)
			dot.Size = UDim2.new(0, 9, 0, 9)
			dot.Position = UDim2.new(0, math.floor(x1 + (x2 - x1) * alpha + 0.5), y1 + (y2 - y1) * alpha, 0)
			dot.BackgroundColor3 = Color3.fromRGB(140, 145, 195)
			dot.BorderSizePixel = 0
			dot.ZIndex = 4
			dot.Parent = roadmapContent
			Instance.new("UICorner", dot).CornerRadius = UDim.new(1, 0)
			local dStroke = Instance.new("UIStroke")
			dStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
			dStroke.Color = Color3.fromRGB(0, 0, 0)
			dStroke.Thickness = 1.6
			dStroke.Parent = dot
			table.insert(dotsList, dot)
		end
		segmentDots[i] = dotsList
	end
	dimensionsUI.SegmentDots = segmentDots

	-- 15 Dimension Node Cards (D1..D15)
	local nodeCards: { [number]: { [string]: any } } = {}
	local isBuyingDim = false

	local function createBar(parent: GuiObject, name: string, yOffset: number, defaultText: string)
		local barBg = CosmicUIJuice.CreateCandyBanner(parent, UDim2.new(1, 0, 0, 20), UDim2.new(0, 0, 0, yOffset), "DarkCandy", nil, nil, 9, 2.0)
		barBg.Name = name
		barBg.ClipsDescendants = true
		barBg.ZIndex = 7

		local fill = Instance.new("Frame")
		fill.Name = "Fill"
		fill.Size = UDim2.new(0, 0, 1, 0)
		fill.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
		fill.BorderSizePixel = 0
		fill.ZIndex = 8
		fill.Parent = barBg
		Instance.new("UICorner", fill).CornerRadius = UDim.new(0, 7)

		local grad = Instance.new("UIGradient")
		grad.Name = "FillGrad"
		grad.Rotation = 90
		local p = CosmicUIJuice.CANDY_PALETTES.Emerald
		grad.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, p.Top),
			ColorSequenceKeypoint.new(0.5, p.Mid),
			ColorSequenceKeypoint.new(1, p.Bot),
		})
		grad.Parent = fill

		local lbl = Instance.new("TextLabel")
		lbl.Size = UDim2.new(1, -10, 1, -2)
		lbl.Position = UDim2.new(0, 5, 0, 1)
		lbl.BackgroundTransparency = 1
		lbl.Font = Enum.Font.Bangers
		lbl.Text = defaultText
		lbl.TextColor3 = Color3.fromRGB(255, 255, 255)
		lbl.TextSize = 13
		lbl.TextScaled = true
		lbl.ZIndex = 10
		lbl.Parent = barBg
		CosmicUIJuice.ApplyResponsiveText(lbl, 9, 13)
		local stroke = Instance.new("UIStroke")
		stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
		stroke.Color = Color3.fromRGB(0, 0, 0)
		stroke.Thickness = 1.6
		stroke.Parent = lbl

		return barBg, fill, grad, lbl
	end

	for dId = 1, maxDimCount do
		local def = DimensionsConfig.GetDimensionById(dId)
		local nodeX = LEFT_PAD + (dId - 1) * STEP_X
		local nodeYScale = (dId % 2 == 1) and ODD_Y_SCALE or EVEN_Y_SCALE

		local card = CosmicUIJuice.CreateCandyBanner(
			roadmapContent,
			UDim2.new(0, 186, 0.72, 0),
			UDim2.new(0, nodeX, nodeYScale, 0),
			"Slate",
			nil,
			nil,
			16,
			3.0
		)
		card.Name = "DimNodeCard_" .. dId
		card.AnchorPoint = Vector2.new(0.5, 0.5)
		card.ZIndex = 5

		local cPad = Instance.new("UIPadding")
		cPad.PaddingTop = UDim.new(0, 8)
		cPad.PaddingBottom = UDim.new(0, 8)
		cPad.PaddingLeft = UDim.new(0, 10)
		cPad.PaddingRight = UDim.new(0, 10)
		cPad.Parent = card

		-- Title
		local titleLbl = Instance.new("TextLabel")
		titleLbl.Name = "DimTitle"
		titleLbl.Size = UDim2.new(1, 0, 0, 24)
		titleLbl.Position = UDim2.new(0, 0, 0, 0)
		titleLbl.BackgroundTransparency = 1
		titleLbl.Font = Enum.Font.Bangers
		titleLbl.Text = string.format("DIM %d : %s", dId, def and def.Name or ("Dim " .. dId))
		titleLbl.TextColor3 = Color3.fromRGB(255, 255, 255)
		titleLbl.TextSize = 18
		titleLbl.TextScaled = true
		titleLbl.ZIndex = 7
		titleLbl.Parent = card
		CosmicUIJuice.ApplyResponsiveText(titleLbl, 10, 18)
		local tStroke = Instance.new("UIStroke")
		tStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
		tStroke.Color = Color3.fromRGB(0, 0, 0)
		tStroke.Thickness = 2.0
		tStroke.Parent = titleLbl

		-- Portal Icon Container
		local portalHolder = Instance.new("Frame")
		portalHolder.Name = "PortalHolder"
		portalHolder.AnchorPoint = Vector2.new(0.5, 0)
		portalHolder.Size = UDim2.new(0.72, 0, 1, -92)
		portalHolder.Position = UDim2.new(0.5, 0, 0, 24)
		portalHolder.BackgroundTransparency = 1
		portalHolder.ZIndex = 6
		portalHolder.Parent = card

		local portalImg = Instance.new("ImageLabel")
		portalImg.Name = "PortalIcon"
		portalImg.AnchorPoint = Vector2.new(0.5, 0.5)
		portalImg.Size = UDim2.new(1, 0, 1, 0)
		portalImg.Position = UDim2.new(0.5, 0, 0.5, 0)
		portalImg.BackgroundTransparency = 1
		portalImg.ScaleType = Enum.ScaleType.Fit
		portalImg.Image = CosmicUIJuice.GetDimensionIcon(dId)
		portalImg.ZIndex = 7
		portalImg.Parent = portalHolder
		Instance.new("UIAspectRatioConstraint", portalImg).AspectRatio = 1

		-- Lock badge directly over the portal (for Locked Ahead)
		local lockBadge = CosmicUIJuice.CreateCandyBanner(portalHolder, UDim2.new(0.92, 0, 0, 28), UDim2.new(0.5, 0, 0.5, 0), "Red", nil, nil, 10, 2.2)
		lockBadge.Name = "LockBadge"
		lockBadge.AnchorPoint = Vector2.new(0.5, 0.5)
		lockBadge.ZIndex = 10
		lockBadge.Visible = false
		local lockLbl = Instance.new("TextLabel")
		lockLbl.Size = UDim2.new(1, -8, 1, -2)
		lockLbl.Position = UDim2.new(0, 4, 0, 1)
		lockLbl.BackgroundTransparency = 1
		lockLbl.Font = Enum.Font.Bangers
		lockLbl.Text = "🔒 BLOQUÉE"
		lockLbl.TextColor3 = Color3.fromRGB(255, 255, 255)
		lockLbl.TextSize = 15
		lockLbl.TextScaled = true
		lockLbl.ZIndex = 12
		lockLbl.Parent = lockBadge
		CosmicUIJuice.ApplyResponsiveText(lockLbl, 10, 16)
		local lbStroke = Instance.new("UIStroke")
		lbStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
		lbStroke.Color = Color3.fromRGB(0, 0, 0)
		lbStroke.Thickness = 1.8
		lbStroke.Parent = lockLbl

		-- Gold Multiplier Pill (×X.XX)
		local multPill = CosmicUIJuice.CreateCandyBanner(card, UDim2.new(0.62, 0, 0, 22), UDim2.new(0.5, 0, 1, -40), "Gold", nil, nil, 10, 2.2)
		multPill.Name = "MultPill"
		multPill.AnchorPoint = Vector2.new(0.5, 1)
		multPill.ZIndex = 8
		local multLbl = Instance.new("TextLabel")
		multLbl.Size = UDim2.new(1, -8, 1, -2)
		multLbl.Position = UDim2.new(0, 4, 0, 1)
		multLbl.BackgroundTransparency = 1
		multLbl.Font = Enum.Font.Bangers
		multLbl.Text = string.format("×%s", NumberFormatter.Format(def and def.ValueMultiplier or 1))
		multLbl.TextColor3 = Color3.fromRGB(255, 255, 255)
		multLbl.TextSize = 15
		multLbl.TextScaled = true
		multLbl.ZIndex = 10
		multLbl.Parent = multPill
		CosmicUIJuice.ApplyResponsiveText(multLbl, 10, 16)
		local mpStroke = Instance.new("UIStroke")
		mpStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
		mpStroke.Color = Color3.fromRGB(0, 0, 0)
		mpStroke.Thickness = 1.8
		mpStroke.Parent = multLbl

		-- Bottom Section A: Unlocked / Current Status Button
		local statusBtn = Instance.new("TextButton")
		statusBtn.Name = "StatusBtn"
		statusBtn.AnchorPoint = Vector2.new(0.5, 1)
		statusBtn.Size = UDim2.new(1, 0, 0, 34)
		statusBtn.Position = UDim2.new(0.5, 0, 1, 0)
		statusBtn.Font = Enum.Font.Bangers
		statusBtn.Text = "✅ ACTUELLE"
		statusBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
		statusBtn.TextSize = 17
		statusBtn.ZIndex = 8
		statusBtn.Visible = false
		statusBtn.Parent = card
		CosmicUIJuice.StyleCandyButton(statusBtn, "Green", nil, nil, 10, 2.4)
		CosmicUIJuice.ApplyResponsiveText(statusBtn, 11, 18)

		statusBtn.MouseButton1Click:Connect(function()
			CosmicSoundService.PlayUIClick()
			showDrawerToast(string.format("✅ Dimension %d déjà débloquée !", dId), Color3.fromRGB(145, 255, 195))
		end)

		-- Bottom Section B: Next Target (2 Progress Bars + Unlock Button)
		local nextBox = Instance.new("Frame")
		nextBox.Name = "NextTargetBox"
		nextBox.AnchorPoint = Vector2.new(0.5, 1)
		nextBox.Size = UDim2.new(1, 0, 0, 84)
		nextBox.Position = UDim2.new(0.5, 0, 1, 0)
		nextBox.BackgroundTransparency = 1
		nextBox.ZIndex = 7
		nextBox.Visible = false
		nextBox.Parent = card

		local codexBar, codexFill, codexGrad, codexLbl = createBar(nextBox, "CodexBar", 0, "📖 CODEX : 0% / 75%")
		local cashBar, cashFill, cashGrad, cashLbl = createBar(nextBox, "CashBar", 23, "💵 CASH : $0 / $0")
		local pGold = CosmicUIJuice.CANDY_PALETTES.Gold
		cashGrad.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, pGold.Top),
			ColorSequenceKeypoint.new(0.5, pGold.Mid),
			ColorSequenceKeypoint.new(1, pGold.Bot),
		})

		local unlockBtn = Instance.new("TextButton")
		unlockBtn.Name = "UnlockDimBtn"
		unlockBtn.AnchorPoint = Vector2.new(0.5, 1)
		unlockBtn.Size = UDim2.new(1, 0, 0, 34)
		unlockBtn.Position = UDim2.new(0.5, 0, 1, 0)
		unlockBtn.Font = Enum.Font.Bangers
		unlockBtn.Text = "🚀 DÉBLOQUER"
		unlockBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
		unlockBtn.TextSize = 18
		unlockBtn.ZIndex = 9
		unlockBtn.Parent = nextBox
		CosmicUIJuice.StyleCandyButton(unlockBtn, "Buy", nil, nil, 10, 2.6)
		CosmicUIJuice.ApplyResponsiveText(unlockBtn, 11, 18)

		unlockBtn.MouseButton1Click:Connect(function()
			if isBuyingDim then return end
			CosmicSoundService.PlayUIClick()
			isBuyingDim = true
			local ok, success, msg = pcall(function()
				return buyDimensionFunction:InvokeServer(dId)
			end)
			isBuyingDim = false
			if ok and success then
				CosmicSoundService.PlayPurchaseSuccess()
				userSelectedDim = false
				refreshUI()
			else
				CosmicSoundService.PlayUIError()
				local lockMsg = "⚠️ " .. tostring((ok and msg) or "Dimension verrouillée !")
				showDrawerToast(lockMsg, Color3.fromRGB(255, 100, 100))
				showGlobalBanner(lockMsg, Color3.fromRGB(255, 80, 80))
			end
		end)

		-- Bottom Section C: Locked Ahead Footer
		local lockedFooter = Instance.new("TextLabel")
		lockedFooter.Name = "LockedFooter"
		lockedFooter.AnchorPoint = Vector2.new(0.5, 1)
		lockedFooter.Size = UDim2.new(1, 0, 0, 24)
		lockedFooter.Position = UDim2.new(0.5, 0, 1, -4)
		lockedFooter.BackgroundTransparency = 1
		lockedFooter.Font = Enum.Font.Bangers
		lockedFooter.Text = "🔒 CODEX 75% REQUIS"
		lockedFooter.TextColor3 = Color3.fromRGB(230, 235, 255)
		lockedFooter.TextSize = 14
		lockedFooter.TextScaled = true
		lockedFooter.ZIndex = 8
		lockedFooter.Visible = false
		lockedFooter.Parent = card
		CosmicUIJuice.ApplyResponsiveText(lockedFooter, 9, 15)
		local lfStroke = Instance.new("UIStroke")
		lfStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
		lfStroke.Color = Color3.fromRGB(0, 0, 0)
		lfStroke.Thickness = 1.6
		lfStroke.Parent = lockedFooter

		nodeCards[dId] = {
			Card = card,
			NodeX = nodeX,
			NodeYScale = nodeYScale,
			PortalHolder = portalHolder,
			PortalImg = portalImg,
			LockBadge = lockBadge,
			MultPill = multPill,
			StatusBtn = statusBtn,
			NextBox = nextBox,
			CodexBar = codexBar,
			CodexFill = codexFill,
			CodexGrad = codexGrad,
			CodexLbl = codexLbl,
			CashBar = cashBar,
			CashFill = cashFill,
			CashLbl = cashLbl,
			UnlockBtn = unlockBtn,
			LockedFooter = lockedFooter,
		}
	end
	dimensionsUI.NodeCards = nodeCards

	-- Bottom D1..D15 Quick-Jump Timeline Strip
	local timelineBar = CosmicUIJuice.CreateCandyBanner(dimensionsPage, UDim2.new(1, 0, 0, 48), UDim2.new(0, 0, 1, -48), "DarkCandy", nil, nil, 14, 2.8)
	timelineBar.Name = "DimensionsTimelineStrip"
	timelineBar.ClipsDescendants = true
	timelineBar.ZIndex = 6

	local tlPad = Instance.new("UIPadding")
	tlPad.PaddingLeft = UDim.new(0, 8)
	tlPad.PaddingRight = UDim.new(0, 8)
	tlPad.PaddingTop = UDim.new(0, 5)
	tlPad.PaddingBottom = UDim.new(0, 5)
	tlPad.Parent = timelineBar

	local tlLayout = Instance.new("UIListLayout")
	tlLayout.FillDirection = Enum.FillDirection.Horizontal
	tlLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	tlLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	tlLayout.Padding = UDim.new(0, 4)
	tlLayout.SortOrder = Enum.SortOrder.LayoutOrder
	tlLayout.Parent = timelineBar

	local timelinePills: { [number]: TextButton } = {}
	for dIdx = 1, maxDimCount do
		local pillBtn = Instance.new("TextButton")
		pillBtn.Name = "DimJump_" .. dIdx
		pillBtn.LayoutOrder = dIdx
		pillBtn.Size = UDim2.new(1 / maxDimCount, -4, 1, -4)
		pillBtn.Font = Enum.Font.Bangers
		pillBtn.Text = "D" .. dIdx
		pillBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
		pillBtn.TextSize = 15
		pillBtn.ZIndex = 8
		pillBtn.Parent = timelineBar
		local pillSizeC = Instance.new("UISizeConstraint")
		pillSizeC.MinSize = Vector2.new(18, 22)
		pillSizeC.MaxSize = Vector2.new(54, 34)
		pillSizeC.Parent = pillBtn
		CosmicUIJuice.StyleCandyButton(pillBtn, "Slate", nil, nil, 9, 2.0)
		CosmicUIJuice.ApplyResponsiveText(pillBtn, 9, 16)
		timelinePills[dIdx] = pillBtn

		pillBtn.MouseButton1Click:Connect(function()
			CosmicSoundService.PlayUIClick()
			selectedDimId = dIdx
			userSelectedDim = true
			scrollToDimension(dIdx, false)
			if renderDimensionsStage then renderDimensionsStage(nil) end
		end)
	end
	dimensionsUI.TimelinePills = timelinePills
end

local lastAutoCenteredCurDim: number? = nil
renderDimensionsStage = function(_slideDir: number?)
	local curDim = math.clamp(currentData.Dimension or 1, 1, maxDimCount)
	local curCredits = currentData.Credits or 0
	local unlockStatus = CodexConfig.CheckDimensionUnlock(curDim, currentData.Codex or {})
	local nextTargetDim = math.min(maxDimCount, curDim + 1)

	-- Auto-center on next target when dimension changes (e.g. unlock or ascension)
	if lastAutoCenteredCurDim ~= nil and lastAutoCenteredCurDim ~= curDim then
		userSelectedDim = false
		selectedDimId = nextTargetDim
		if dimensionsUI.ScrollToDimension then
			dimensionsUI.ScrollToDimension(nextTargetDim, false)
		end
	end
	lastAutoCenteredCurDim = curDim

	local function setGradPalette(grad: UIGradient, palName: string)
		local p = CosmicUIJuice.CANDY_PALETTES[palName] or CosmicUIJuice.CANDY_PALETTES.Emerald
		grad.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, p.Top),
			ColorSequenceKeypoint.new(0.5, p.Mid),
			ColorSequenceKeypoint.new(1, p.Bot),
		})
	end

	-- Update dotted Candy progression paths
	for i, dotsList in pairs(dimensionsUI.SegmentDots) do
		local dotCol: Color3
		if i < curDim then
			dotCol = Color3.fromRGB(75, 245, 115) -- bright green unlocked
		elseif i == curDim then
			dotCol = Color3.fromRGB(95, 235, 255) -- bright cyan leading to next unlock
		else
			dotCol = Color3.fromRGB(140, 145, 195) -- soft lavender-slate ahead
		end
		for idx, dot in ipairs(dotsList) do
			if i == curDim and (idx % 2 == 0) then
				dot.BackgroundColor3 = Color3.fromRGB(255, 220, 75) -- cyan/gold alternating leading to next
			else
				dot.BackgroundColor3 = dotCol
			end
		end
	end

	-- Update all 15 Dimension Node Cards
	for dId, node in pairs(dimensionsUI.NodeCards) do
		local def = DimensionsConfig.GetDimensionById(dId)
		local isUnlocked = dId <= curDim
		local isCurrent = dId == curDim
		local isNext = dId == (curDim + 1)

		if isUnlocked then
			CosmicUIJuice.SetCandyBannerPalette(node.Card, isCurrent and "Emerald" or "Green")
			node.Card.Size = UDim2.new(0, 186, 0.72, 0)
			node.Card.ZIndex = 5
			node.PortalHolder.Size = UDim2.new(0.72, 0, 1, -92)
			node.PortalImg.ImageColor3 = Color3.fromRGB(255, 255, 255)
			node.PortalImg.ImageTransparency = 0
			node.LockBadge.Visible = false
			node.MultPill.Position = UDim2.new(0.5, 0, 1, -40)

			node.StatusBtn.Visible = true
			node.NextBox.Visible = false
			node.LockedFooter.Visible = false
			if isCurrent then
				node.StatusBtn.Text = "✅ ACTUELLE"
				CosmicUIJuice.SetCandyButtonPalette(node.StatusBtn, "Green")
			else
				node.StatusBtn.Text = "🔓 DÉBLOQUÉE"
				CosmicUIJuice.SetCandyButtonPalette(node.StatusBtn, "Owned")
			end
		elseif isNext and def then
			CosmicUIJuice.SetCandyBannerPalette(node.Card, "Cyan")
			node.Card.Size = UDim2.new(0, 222, 0.82, 0)
			node.Card.ZIndex = 7
			node.PortalHolder.Size = UDim2.new(0.72, 0, 1, -140)
			node.PortalImg.ImageColor3 = Color3.fromRGB(255, 255, 255)
			node.PortalImg.ImageTransparency = 0
			node.LockBadge.Visible = false
			node.MultPill.Position = UDim2.new(0.5, 0, 1, -88)

			node.StatusBtn.Visible = false
			node.NextBox.Visible = true
			node.LockedFooter.Visible = false

			local reqCount = math.max(1, unlockStatus.FlexibleRequired)
			local codexRatio = math.clamp(unlockStatus.TotalUnlocked / reqCount, 0, 1)
			local codexPct = math.floor(codexRatio * 75)
			local isReadyCodex = unlockStatus.CanProgress == true
			if not isReadyCodex and unlockStatus.ThresholdReached and not unlockStatus.AllBaseDiscovered then
				codexRatio = math.min(codexRatio, 0.95)
			end

			node.CodexFill.Size = UDim2.new(codexRatio, 0, 1, 0)
			setGradPalette(node.CodexGrad, isReadyCodex and "Emerald" or "Orange")
			if isReadyCodex then
				node.CodexLbl.Text = string.format("📖 CODEX : %d%% / 75%% OK!", codexPct)
			elseif unlockStatus.ThresholdReached and not unlockStatus.AllBaseDiscovered then
				node.CodexLbl.Text = string.format("📖 NORMALES : %d/%d", unlockStatus.BaseUnlocked or 0, unlockStatus.BaseRequired or 3)
			else
				node.CodexLbl.Text = string.format("📖 CODEX : %d%% / 75%%", codexPct)
			end

			local costVal = math.max(1, def.Cost)
			local cashRatio = math.clamp(curCredits / costVal, 0, 1)
			local hasCash = curCredits >= def.Cost
			node.CashFill.Size = UDim2.new(cashRatio, 0, 1, 0)
			node.CashLbl.Text = string.format("💵 CASH : $%s / $%s", NumberFormatter.Format(curCredits), NumberFormatter.Format(def.Cost))

			local costStr = (def.Cost == 0) and "GRATUITE" or ("$" .. NumberFormatter.Format(def.Cost))
			node.UnlockBtn.Text = string.format("🚀 DÉBLOQUER (%s)", costStr)
			CosmicUIJuice.SetCandyButtonPalette(node.UnlockBtn, (isReadyCodex and hasCash) and "Buy" or "Slate")
		else
			CosmicUIJuice.SetCandyBannerPalette(node.Card, "Slate")
			node.Card.Size = UDim2.new(0, 186, 0.72, 0)
			node.Card.ZIndex = 5
			node.PortalHolder.Size = UDim2.new(0.72, 0, 1, -92)
			node.PortalImg.ImageColor3 = Color3.fromRGB(115, 115, 145)
			node.PortalImg.ImageTransparency = 0.25
			node.LockBadge.Visible = true
			node.MultPill.Position = UDim2.new(0.5, 0, 1, -40)

			node.StatusBtn.Visible = false
			node.NextBox.Visible = false
			node.LockedFooter.Visible = true
		end
	end

	-- Update bottom D1..D15 quick-jump pills
	for dIdx, pillBtn in pairs(dimensionsUI.TimelinePills) do
		if dIdx <= curDim then
			CosmicUIJuice.SetCandyButtonPalette(pillBtn, "Green")
		elseif dIdx == nextTargetDim then
			CosmicUIJuice.SetCandyButtonPalette(pillBtn, "Gold")
		else
			CosmicUIJuice.SetCandyButtonPalette(pillBtn, "Slate")
		end
		local bStroke = pillBtn:FindFirstChild("CandyComicBorder") :: UIStroke?
		if bStroke then
			local isSelected = (dIdx == selectedDimId)
			bStroke.Color = isSelected and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(0, 0, 0)
			bStroke.Thickness = isSelected and 2.8 or 2.0
		end
	end
end

-- PAGE 3: COFFRES / CORE PACKS (MASTER-DETAIL 36% / 62%)
local boxesPage = Instance.new("Frame")
boxesPage.Name = "BoxesPage"
boxesPage.Size = UDim2.new(1, 0, 1, 0)
boxesPage.BackgroundTransparency = 1
boxesPage.Visible = false
boxesPage.Parent = pagesContainer

-- PAGE 3B: TROUS NOIRS / STOCK DE TROUS NOIRS (PLEINE LARGEUR)
local blackHolesPage = Instance.new("Frame")
blackHolesPage.Name = "BlackHolesPage"
blackHolesPage.Size = UDim2.new(1, 0, 1, 0)
blackHolesPage.BackgroundTransparency = 1
blackHolesPage.Visible = false
blackHolesPage.Parent = pagesContainer

local boxOrder = BlackHolesConfig.GetOrderedBoxKeys()
local boxesData = BlackHolesConfig.GetRollBoxes()
local selectedBoxId: string = boxOrder[1] or "C1_Scrap"
local userSelectedBox = false

local boxCards: { [string]: { Card: GuiObject?, StatusBadge: TextLabel?, CostLabel: TextLabel?, Btn1x: TextButton, CrystalCost: number, TriggerRoll: (number) -> () } } = {}
local boxesUI: { [string]: any } = {}

do
	-- HERO CAROUSEL SHELL (Pleine largeur Glossy Candy)
	local carouselShell = CosmicUIJuice.CreateCandyBanner(boxesPage, UDim2.new(1, 0, 1, 0), UDim2.new(0, 0, 0, 0), "Indigo", nil, nil, 16, 3.2)
	carouselShell.Name = "BoxesHeroCarousel"
	boxesUI.Stage = carouselShell

	local stagePad = Instance.new("UIPadding")
	stagePad.PaddingTop = UDim.new(0, 8)
	stagePad.PaddingBottom = UDim.new(0, 8)
	stagePad.PaddingLeft = UDim.new(0, 12)
	stagePad.PaddingRight = UDim.new(0, 12)
	stagePad.Parent = carouselShell

	-- 1. BARRE SUPÉRIEURE : Titre Pill + Coût Cyan Pill + Badge Cible/Dimension
	local topHeaderRow = Instance.new("Frame")
	topHeaderRow.Name = "TopHeaderRow"
	topHeaderRow.Size = UDim2.new(1, 0, 0, 44)
	topHeaderRow.Position = UDim2.new(0, 0, 0, 0)
	topHeaderRow.BackgroundTransparency = 1
	topHeaderRow.ZIndex = 4
	topHeaderRow.Parent = carouselShell

	local titlePill = CosmicUIJuice.CreateCandyBanner(topHeaderRow, UDim2.new(0.46, 0, 1, 0), UDim2.new(0, 0, 0, 0), "Purple", nil, nil, 12, 2.8)
	titlePill.Name = "BoxTitlePill"
	titlePill.ZIndex = 5

	local heroTitle = Instance.new("TextLabel")
	heroTitle.Size = UDim2.new(1, -16, 1, -4)
	heroTitle.Position = UDim2.new(0, 8, 0, 2)
	heroTitle.BackgroundTransparency = 1
	heroTitle.Font = Enum.Font.Bangers
	heroTitle.Text = "COFFRE DE FERRAILLE"
	heroTitle.TextColor3 = Color3.fromRGB(255, 255, 255)
	heroTitle.TextSize = 26
	heroTitle.TextScaled = true
	heroTitle.TextXAlignment = Enum.TextXAlignment.Center
	heroTitle.ZIndex = 7
	heroTitle.Parent = titlePill
	local htStroke = Instance.new("UIStroke")
	htStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
	htStroke.Color = Color3.fromRGB(0, 0, 0)
	htStroke.Thickness = 2.4
	htStroke.Parent = heroTitle
	local htConstraint = Instance.new("UITextSizeConstraint", heroTitle)
	htConstraint.MaxTextSize = 26
	htConstraint.MinTextSize = 13
	boxesUI.HeroTitle = heroTitle

	local costPill = CosmicUIJuice.CreateCandyBanner(topHeaderRow, UDim2.new(0.32, 0, 1, 0), UDim2.new(0.475, 0, 0, 0), "Cyan", nil, nil, 12, 2.8)
	costPill.Name = "BoxCostPill"
	costPill.ZIndex = 5

	local heroCostLbl = Instance.new("TextLabel")
	heroCostLbl.Size = UDim2.new(1, -12, 1, -4)
	heroCostLbl.Position = UDim2.new(0, 6, 0, 2)
	heroCostLbl.BackgroundTransparency = 1
	heroCostLbl.Font = Enum.Font.Bangers
	heroCostLbl.Text = "10 💎 / PACK • Solde : 0 💎"
	heroCostLbl.TextColor3 = Color3.fromRGB(255, 255, 255)
	heroCostLbl.TextSize = 21
	heroCostLbl.TextScaled = true
	heroCostLbl.ZIndex = 7
	heroCostLbl.Parent = costPill
	local hcStroke = Instance.new("UIStroke")
	hcStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
	hcStroke.Color = Color3.fromRGB(0, 0, 0)
	hcStroke.Thickness = 2.2
	hcStroke.Parent = heroCostLbl
	local hcConstraint = Instance.new("UITextSizeConstraint", heroCostLbl)
	hcConstraint.MaxTextSize = 21
	hcConstraint.MinTextSize = 11
	boxesUI.HeroBalance = heroCostLbl

	local statusPill = CosmicUIJuice.CreateCandyBanner(topHeaderRow, UDim2.new(0.19, 0, 1, 0), UDim2.new(0.81, 0, 0, 0), "Emerald", nil, nil, 12, 2.8)
	statusPill.Name = "BoxStatusPill"
	statusPill.ZIndex = 5
	boxesUI.HeroStatusPill = statusPill

	local heroStatusBadge = Instance.new("TextLabel")
	heroStatusBadge.Size = UDim2.new(1, -10, 1, -4)
	heroStatusBadge.Position = UDim2.new(0, 5, 0, 2)
	heroStatusBadge.BackgroundTransparency = 1
	heroStatusBadge.Font = Enum.Font.Bangers
	heroStatusBadge.Text = "🎯 CIBLE HUD"
	heroStatusBadge.TextColor3 = Color3.fromRGB(255, 255, 255)
	heroStatusBadge.TextSize = 20
	heroStatusBadge.TextScaled = true
	heroStatusBadge.ZIndex = 7
	heroStatusBadge.Parent = statusPill
	local hsStroke = Instance.new("UIStroke")
	hsStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
	hsStroke.Color = Color3.fromRGB(0, 0, 0)
	hsStroke.Thickness = 2.0
	hsStroke.Parent = heroStatusBadge
	local hsConstraint = Instance.new("UITextSizeConstraint", heroStatusBadge)
	hsConstraint.MaxTextSize = 20
	hsConstraint.MinTextSize = 11
	boxesUI.HeroStatusBadge = heroStatusBadge

	-- 2. SPOTLIGHT CENTRAL DU CARROUSEL (Peek Gauche + Flèche < + Piédestal Géant + Flèche > + Peek Droit + Strip 1/15)
	local spotlightStage = Instance.new("Frame")
	spotlightStage.Name = "CarouselSpotlightStage"
	spotlightStage.Size = UDim2.new(1, 0, 1, -254)
	spotlightStage.Position = UDim2.new(0, 0, 0, 50)
	spotlightStage.BackgroundTransparency = 1
	spotlightStage.ClipsDescendants = true
	spotlightStage.ZIndex = 4
	spotlightStage.Parent = carouselShell

	-- Peek Gauche (coffre précédent semi-transparent + verrou direct si bloqué)
	local prevPeekBtn = Instance.new("TextButton")
	prevPeekBtn.Name = "PrevPeekCrateBtn"
	prevPeekBtn.AnchorPoint = Vector2.new(0.5, 0.5)
	prevPeekBtn.Size = UDim2.new(0, 108, 0, 108)
	prevPeekBtn.Position = UDim2.new(0.10, 0, 0.44, 0)
	prevPeekBtn.BackgroundColor3 = Color3.fromRGB(52, 36, 130)
	prevPeekBtn.BackgroundTransparency = 0.35
	prevPeekBtn.Text = ""
	prevPeekBtn.ZIndex = 5
	prevPeekBtn.Parent = spotlightStage
	applyComicStyle(prevPeekBtn, 16, 2.2, Color3.fromRGB(25, 18, 65))
	CosmicUIJuice.AttachButtonJuice(prevPeekBtn, 1.06, 0.94)
	boxesUI.PrevPeekBtn = prevPeekBtn

	local prevPeekImg = Instance.new("ImageLabel")
	prevPeekImg.Size = UDim2.new(0.76, 0, 0.76, 0)
	prevPeekImg.Position = UDim2.new(0.12, 0, 0.06, 0)
	prevPeekImg.BackgroundTransparency = 1
	prevPeekImg.ScaleType = Enum.ScaleType.Fit
	prevPeekImg.ImageTransparency = 0.25
	prevPeekImg.ZIndex = 6
	prevPeekImg.Parent = prevPeekBtn
	boxesUI.PrevPeekImg = prevPeekImg

	local prevPeekLockOverlay = Instance.new("Frame")
	prevPeekLockOverlay.Name = "PrevPeekLockOverlay"
	prevPeekLockOverlay.Size = UDim2.new(1, -6, 1, -24)
	prevPeekLockOverlay.Position = UDim2.new(0, 3, 0, 3)
	prevPeekLockOverlay.BackgroundColor3 = Color3.fromRGB(10, 8, 24)
	prevPeekLockOverlay.BackgroundTransparency = 0.38
	prevPeekLockOverlay.Visible = false
	prevPeekLockOverlay.ZIndex = 8
	prevPeekLockOverlay.Parent = prevPeekBtn
	Instance.new("UICorner", prevPeekLockOverlay).CornerRadius = UDim.new(0, 12)
	local prevPeekLockBadge = CosmicUIJuice.CreateCandyBanner(prevPeekLockOverlay, UDim2.new(0.86, 0, 0, 26), UDim2.new(0.5, 0, 0.5, 0), "Red", nil, nil, 8, 1.8)
	prevPeekLockBadge.AnchorPoint = Vector2.new(0.5, 0.5)
	prevPeekLockBadge.ZIndex = 9
	local prevPeekLockLbl = Instance.new("TextLabel")
	prevPeekLockLbl.Size = UDim2.new(1, -6, 1, -2)
	prevPeekLockLbl.Position = UDim2.new(0, 3, 0, 1)
	prevPeekLockLbl.BackgroundTransparency = 1
	prevPeekLockLbl.Font = Enum.Font.Bangers
	prevPeekLockLbl.Text = "🔒 DIM 2"
	prevPeekLockLbl.TextColor3 = Color3.fromRGB(255, 255, 255)
	prevPeekLockLbl.TextSize = 14
	prevPeekLockLbl.TextScaled = true
	prevPeekLockLbl.ZIndex = 11
	prevPeekLockLbl.Parent = prevPeekLockBadge
	local pplConstraint = Instance.new("UITextSizeConstraint", prevPeekLockLbl)
	pplConstraint.MaxTextSize = 15
	pplConstraint.MinTextSize = 9
	local pplStroke = Instance.new("UIStroke")
	pplStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
	pplStroke.Color = Color3.fromRGB(0, 0, 0)
	pplStroke.Thickness = 1.6
	pplStroke.Parent = prevPeekLockLbl
	boxesUI.PrevPeekLockOverlay = prevPeekLockOverlay
	boxesUI.PrevPeekLockLbl = prevPeekLockLbl

	local prevPeekLbl = Instance.new("TextLabel")
	prevPeekLbl.Size = UDim2.new(1, -8, 0, 18)
	prevPeekLbl.Position = UDim2.new(0, 4, 1, -20)
	prevPeekLbl.BackgroundTransparency = 1
	prevPeekLbl.Font = Enum.Font.FredokaOne
	prevPeekLbl.Text = "DIM 15"
	prevPeekLbl.TextColor3 = Color3.fromRGB(210, 225, 255)
	prevPeekLbl.TextTransparency = 0.2
	prevPeekLbl.TextSize = 13
	prevPeekLbl.TextTruncate = Enum.TextTruncate.AtEnd
	prevPeekLbl.ZIndex = 7
	prevPeekLbl.Parent = prevPeekBtn
	boxesUI.PrevPeekLbl = prevPeekLbl

	-- Flèche Gauche Dorée Chunky (<)
	local prevArrowBtn = Instance.new("TextButton")
	prevArrowBtn.Name = "CarouselPrevBtn"
	prevArrowBtn.AnchorPoint = Vector2.new(0.5, 0.5)
	prevArrowBtn.Size = UDim2.new(0, 56, 0, 64)
	prevArrowBtn.Position = UDim2.new(0.24, 0, 0.44, 0)
	prevArrowBtn.Font = Enum.Font.Bangers
	prevArrowBtn.Text = "<"
	prevArrowBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	prevArrowBtn.TextSize = 38
	prevArrowBtn.ZIndex = 16
	prevArrowBtn.Parent = spotlightStage
	CosmicUIJuice.StyleCandyButton(prevArrowBtn, "Gold", nil, nil, 14, 3.2)
	boxesUI.PrevArrowBtn = prevArrowBtn

	-- Scène Centrale Animée (Coulissement horizontal + Starburst + Halo + Coffre Géant + Verrou)
	local heroStageContainer = Instance.new("Frame")
	heroStageContainer.Name = "HeroCrateStage"
	heroStageContainer.AnchorPoint = Vector2.new(0.5, 0.5)
	heroStageContainer.Size = UDim2.new(0.44, 0, 0.88, 0)
	heroStageContainer.Position = UDim2.new(0.5, 0, 0.42, 0)
	heroStageContainer.BackgroundTransparency = 1
	heroStageContainer.ZIndex = 6
	heroStageContainer.Parent = spotlightStage
	local heroStageScale = Instance.new("UIScale")
	heroStageScale.Scale = 1
	heroStageScale.Parent = heroStageContainer
	boxesUI.HeroStageContainer = heroStageContainer
	boxesUI.HeroStageScale = heroStageScale

	-- Halo Central
	local heroHalo = Instance.new("Frame")
	heroHalo.Name = "HeroCrateHalo"
	heroHalo.AnchorPoint = Vector2.new(0.5, 0.5)
	heroHalo.Size = UDim2.new(0.92, 0, 0.92, 0)
	heroHalo.Position = UDim2.new(0.5, 0, 0.5, 0)
	heroHalo.BackgroundColor3 = Color3.fromRGB(0, 220, 255)
	heroHalo.BackgroundTransparency = 0.55
	heroHalo.BorderSizePixel = 0
	heroHalo.ZIndex = 5
	heroHalo.Parent = heroStageContainer
	Instance.new("UICorner", heroHalo).CornerRadius = UDim.new(1, 0)
	Instance.new("UIAspectRatioConstraint", heroHalo).AspectRatio = 1
	boxesUI.HeroIconBg = heroHalo

	-- Rayons Starburst rotatifs teintés avec boxDef.Color
	local heroStarburst = Instance.new("Frame")
	heroStarburst.Name = "HeroStarburst"
	heroStarburst.AnchorPoint = Vector2.new(0.5, 0.5)
	heroStarburst.Size = UDim2.new(1.08, 0, 1.08, 0)
	heroStarburst.Position = UDim2.new(0.5, 0, 0.5, 0)
	heroStarburst.BackgroundTransparency = 1
	heroStarburst.ZIndex = 5
	heroStarburst.Parent = heroStageContainer
	Instance.new("UIAspectRatioConstraint", heroStarburst).AspectRatio = 1
	boxesUI.HeroStarburst = heroStarburst

	local starburstBeams: { Frame } = {}
	for bIdx = 1, 6 do
		local beam = Instance.new("Frame")
		beam.Name = "Ray_" .. bIdx
		beam.AnchorPoint = Vector2.new(0.5, 0.5)
		beam.Size = UDim2.new(1, 0, 0.14, 0)
		beam.Position = UDim2.new(0.5, 0, 0.5, 0)
		beam.Rotation = (bIdx - 1) * 30
		beam.BackgroundColor3 = Color3.fromRGB(0, 220, 255)
		beam.BackgroundTransparency = 0.55
		beam.BorderSizePixel = 0
		beam.ZIndex = 5
		beam.Parent = heroStarburst
		local beamGrad = Instance.new("UIGradient")
		beamGrad.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.3, 0.45),
			NumberSequenceKeypoint.new(0.5, 0.15),
			NumberSequenceKeypoint.new(0.7, 0.45),
			NumberSequenceKeypoint.new(1, 1),
		})
		beamGrad.Parent = beam
		table.insert(starburstBeams, beam)
	end
	boxesUI.StarburstBeams = starburstBeams

	-- Conteneur de flottement (Bobbing + Breathing scale) pour le Coffre Géant
	local heroCrateFloat = Instance.new("Frame")
	heroCrateFloat.Name = "HeroCrateFloat"
	heroCrateFloat.AnchorPoint = Vector2.new(0.5, 0.5)
	heroCrateFloat.Size = UDim2.new(0.88, 0, 0.88, 0)
	heroCrateFloat.Position = UDim2.new(0.5, 0, 0.5, 0)
	heroCrateFloat.BackgroundTransparency = 1
	heroCrateFloat.ZIndex = 7
	heroCrateFloat.Parent = heroStageContainer
	Instance.new("UIAspectRatioConstraint", heroCrateFloat).AspectRatio = 1
	local heroFloatScale = Instance.new("UIScale")
	heroFloatScale.Scale = 1
	heroFloatScale.Parent = heroCrateFloat
	boxesUI.HeroCrateFloat = heroCrateFloat
	boxesUI.HeroFloatScale = heroFloatScale

	local heroIcon = Instance.new("ImageLabel")
	heroIcon.Name = "HeroCrateIcon"
	heroIcon.AnchorPoint = Vector2.new(0.5, 0.5)
	heroIcon.Size = UDim2.new(1, 0, 1, 0)
	heroIcon.Position = UDim2.new(0.5, 0, 0.5, 0)
	heroIcon.BackgroundTransparency = 1
	heroIcon.ScaleType = Enum.ScaleType.Fit
	heroIcon.ZIndex = 7
	heroIcon.Parent = heroCrateFloat
	boxesUI.HeroIcon = heroIcon

	-- Verrou direct (🔒) sur le Coffre Central quand bloqué
	local heroLockOverlay = Instance.new("Frame")
	heroLockOverlay.Name = "HeroLockOverlay"
	heroLockOverlay.AnchorPoint = Vector2.new(0.5, 0.5)
	heroLockOverlay.Size = UDim2.new(0.92, 0, 0.92, 0)
	heroLockOverlay.Position = UDim2.new(0.5, 0, 0.5, 0)
	heroLockOverlay.BackgroundColor3 = Color3.fromRGB(10, 8, 24)
	heroLockOverlay.BackgroundTransparency = 0.42
	heroLockOverlay.Visible = false
	heroLockOverlay.ZIndex = 11
	heroLockOverlay.Parent = heroCrateFloat
	Instance.new("UICorner", heroLockOverlay).CornerRadius = UDim.new(0, 22)
	local heroLockBadge = CosmicUIJuice.CreateCandyBanner(heroLockOverlay, UDim2.new(0.76, 0, 0, 46), UDim2.new(0.5, 0, 0.5, 0), "Red", nil, nil, 12, 2.8)
	heroLockBadge.Name = "HeroLockBadge"
	heroLockBadge.AnchorPoint = Vector2.new(0.5, 0.5)
	heroLockBadge.ZIndex = 12
	local heroLockLbl = Instance.new("TextLabel")
	heroLockLbl.Size = UDim2.new(1, -12, 1, -4)
	heroLockLbl.Position = UDim2.new(0, 6, 0, 2)
	heroLockLbl.BackgroundTransparency = 1
	heroLockLbl.Font = Enum.Font.Bangers
	heroLockLbl.Text = "🔒 DIM 2"
	heroLockLbl.TextColor3 = Color3.fromRGB(255, 255, 255)
	heroLockLbl.TextSize = 24
	heroLockLbl.TextScaled = true
	heroLockLbl.ZIndex = 14
	heroLockLbl.Parent = heroLockBadge
	local hllConstraint = Instance.new("UITextSizeConstraint", heroLockLbl)
	hllConstraint.MaxTextSize = 24
	hllConstraint.MinTextSize = 12
	local hllStroke = Instance.new("UIStroke")
	hllStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
	hllStroke.Color = Color3.fromRGB(0, 0, 0)
	hllStroke.Thickness = 2.2
	hllStroke.Parent = heroLockLbl
	boxesUI.HeroLockOverlay = heroLockOverlay
	boxesUI.HeroLockLbl = heroLockLbl

	-- Étoiles scintillantes autour du coffre
	local sparkles: { { Label: TextLabel, BaseX: number, BaseY: number, Phase: number } } = {}
	local sparkleCoords = {
		{ x = 0.16, y = 0.22, p = 0.0 },
		{ x = 0.84, y = 0.24, p = 1.6 },
		{ x = 0.18, y = 0.78, p = 3.1 },
		{ x = 0.82, y = 0.76, p = 4.7 },
	}
	for sIdx, sp in ipairs(sparkleCoords) do
		local starLbl = Instance.new("TextLabel")
		starLbl.Name = "CrateSparkle_" .. sIdx
		starLbl.AnchorPoint = Vector2.new(0.5, 0.5)
		starLbl.Size = UDim2.new(0, 24, 0, 24)
		starLbl.Position = UDim2.new(sp.x, 0, sp.y, 0)
		starLbl.BackgroundTransparency = 1
		starLbl.Font = Enum.Font.Bangers
		starLbl.Text = "✦"
		starLbl.TextColor3 = Color3.fromRGB(255, 240, 140)
		starLbl.TextSize = 22
		starLbl.ZIndex = 9
		starLbl.Parent = heroStageContainer
		local spStroke = Instance.new("UIStroke")
		spStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
		spStroke.Color = Color3.fromRGB(0, 0, 0)
		spStroke.Thickness = 1.4
		spStroke.Parent = starLbl
		table.insert(sparkles, { Label = starLbl, BaseX = sp.x, BaseY = sp.y, Phase = sp.p })
	end
	boxesUI.Sparkles = sparkles

	-- Animation continue (Rotation Starburst + Flottement + Respiration + Scintillement)
	RunService.Heartbeat:Connect(function()
		if not boxesPage.Visible then return end
		local t = os.clock()
		heroStarburst.Rotation = (t * 26) % 360
		local bobY = math.sin(t * 2.6) * 5.5
		heroCrateFloat.Position = UDim2.new(0.5, 0, 0.5, bobY)
		heroFloatScale.Scale = 1 + 0.032 * math.sin(t * 3.4)
		for _, sp in ipairs(sparkles) do
			local wave = 0.5 + 0.5 * math.sin(t * 3.8 + sp.Phase)
			sp.Label.TextTransparency = 0.1 + 0.65 * (1 - wave)
			sp.Label.TextSize = math.floor(16 + 10 * wave)
			sp.Label.Position = UDim2.new(sp.BaseX, 0, sp.BaseY, math.sin(t * 2.2 + sp.Phase) * 4)
		end
	end)

	local pedestal = CosmicUIJuice.CreateCandyBanner(spotlightStage, UDim2.new(0, 230, 0, 30), UDim2.new(0.5, 0, 0.83, 0), "Cyan", nil, nil, 15, 2.8)
	pedestal.Name = "CandyPedestal"
	pedestal.AnchorPoint = Vector2.new(0.5, 0.5)
	pedestal.ZIndex = 6
	boxesUI.Pedestal = pedestal

	local heroDesc = Instance.new("TextLabel")
	heroDesc.Size = UDim2.new(1, -16, 1, -4)
	heroDesc.Position = UDim2.new(0, 8, 0, 2)
	heroDesc.BackgroundTransparency = 1
	heroDesc.Font = Enum.Font.FredokaOne
	heroDesc.Text = ""
	heroDesc.TextColor3 = Color3.fromRGB(255, 255, 255)
	heroDesc.TextSize = 14
	heroDesc.TextTruncate = Enum.TextTruncate.AtEnd
	heroDesc.ZIndex = 8
	heroDesc.Parent = pedestal
	local hdStroke = Instance.new("UIStroke")
	hdStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
	hdStroke.Color = Color3.fromRGB(0, 0, 0)
	hdStroke.Thickness = 1.6
	hdStroke.Parent = heroDesc
	boxesUI.HeroDesc = heroDesc

	-- Flèche Droite Dorée Chunky (>)
	local nextArrowBtn = Instance.new("TextButton")
	nextArrowBtn.Name = "CarouselNextBtn"
	nextArrowBtn.AnchorPoint = Vector2.new(0.5, 0.5)
	nextArrowBtn.Size = UDim2.new(0, 56, 0, 64)
	nextArrowBtn.Position = UDim2.new(0.76, 0, 0.44, 0)
	nextArrowBtn.Font = Enum.Font.Bangers
	nextArrowBtn.Text = ">"
	nextArrowBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	nextArrowBtn.TextSize = 38
	nextArrowBtn.ZIndex = 16
	nextArrowBtn.Parent = spotlightStage
	CosmicUIJuice.StyleCandyButton(nextArrowBtn, "Gold", nil, nil, 14, 3.2)
	boxesUI.NextArrowBtn = nextArrowBtn

	-- Peek Droit (coffre suivant semi-transparent + verrou direct si bloqué)
	local nextPeekBtn = Instance.new("TextButton")
	nextPeekBtn.Name = "NextPeekCrateBtn"
	nextPeekBtn.AnchorPoint = Vector2.new(0.5, 0.5)
	nextPeekBtn.Size = UDim2.new(0, 108, 0, 108)
	nextPeekBtn.Position = UDim2.new(0.90, 0, 0.44, 0)
	nextPeekBtn.BackgroundColor3 = Color3.fromRGB(52, 36, 130)
	nextPeekBtn.BackgroundTransparency = 0.35
	nextPeekBtn.Text = ""
	nextPeekBtn.ZIndex = 5
	nextPeekBtn.Parent = spotlightStage
	applyComicStyle(nextPeekBtn, 16, 2.2, Color3.fromRGB(25, 18, 65))
	CosmicUIJuice.AttachButtonJuice(nextPeekBtn, 1.06, 0.94)
	boxesUI.NextPeekBtn = nextPeekBtn

	local nextPeekImg = Instance.new("ImageLabel")
	nextPeekImg.Size = UDim2.new(0.76, 0, 0.76, 0)
	nextPeekImg.Position = UDim2.new(0.12, 0, 0.06, 0)
	nextPeekImg.BackgroundTransparency = 1
	nextPeekImg.ScaleType = Enum.ScaleType.Fit
	nextPeekImg.ImageTransparency = 0.25
	nextPeekImg.ZIndex = 6
	nextPeekImg.Parent = nextPeekBtn
	boxesUI.NextPeekImg = nextPeekImg

	local nextPeekLockOverlay = Instance.new("Frame")
	nextPeekLockOverlay.Name = "NextPeekLockOverlay"
	nextPeekLockOverlay.Size = UDim2.new(1, -6, 1, -24)
	nextPeekLockOverlay.Position = UDim2.new(0, 3, 0, 3)
	nextPeekLockOverlay.BackgroundColor3 = Color3.fromRGB(10, 8, 24)
	nextPeekLockOverlay.BackgroundTransparency = 0.38
	nextPeekLockOverlay.Visible = false
	nextPeekLockOverlay.ZIndex = 8
	nextPeekLockOverlay.Parent = nextPeekBtn
	Instance.new("UICorner", nextPeekLockOverlay).CornerRadius = UDim.new(0, 12)
	local nextPeekLockBadge = CosmicUIJuice.CreateCandyBanner(nextPeekLockOverlay, UDim2.new(0.86, 0, 0, 26), UDim2.new(0.5, 0, 0.5, 0), "Red", nil, nil, 8, 1.8)
	nextPeekLockBadge.AnchorPoint = Vector2.new(0.5, 0.5)
	nextPeekLockBadge.ZIndex = 9
	local nextPeekLockLbl = Instance.new("TextLabel")
	nextPeekLockLbl.Size = UDim2.new(1, -6, 1, -2)
	nextPeekLockLbl.Position = UDim2.new(0, 3, 0, 1)
	nextPeekLockLbl.BackgroundTransparency = 1
	nextPeekLockLbl.Font = Enum.Font.Bangers
	nextPeekLockLbl.Text = "🔒 DIM 2"
	nextPeekLockLbl.TextColor3 = Color3.fromRGB(255, 255, 255)
	nextPeekLockLbl.TextSize = 14
	nextPeekLockLbl.TextScaled = true
	nextPeekLockLbl.ZIndex = 11
	nextPeekLockLbl.Parent = nextPeekLockBadge
	local nplConstraint = Instance.new("UITextSizeConstraint", nextPeekLockLbl)
	nplConstraint.MaxTextSize = 15
	nplConstraint.MinTextSize = 9
	local nplStroke = Instance.new("UIStroke")
	nplStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
	nplStroke.Color = Color3.fromRGB(0, 0, 0)
	nplStroke.Thickness = 1.6
	nplStroke.Parent = nextPeekLockLbl
	boxesUI.NextPeekLockOverlay = nextPeekLockOverlay
	boxesUI.NextPeekLockLbl = nextPeekLockLbl

	local nextPeekLbl = Instance.new("TextLabel")
	nextPeekLbl.Size = UDim2.new(1, -8, 0, 18)
	nextPeekLbl.Position = UDim2.new(0, 4, 1, -20)
	nextPeekLbl.BackgroundTransparency = 1
	nextPeekLbl.Font = Enum.Font.FredokaOne
	nextPeekLbl.Text = "DIM 2"
	nextPeekLbl.TextColor3 = Color3.fromRGB(210, 225, 255)
	nextPeekLbl.TextTransparency = 0.2
	nextPeekLbl.TextSize = 13
	nextPeekLbl.TextTruncate = Enum.TextTruncate.AtEnd
	nextPeekLbl.ZIndex = 7
	nextPeekLbl.Parent = nextPeekBtn
	boxesUI.NextPeekLbl = nextPeekLbl

	-- Bandeau compact Quick-Jump Dots + Compteur (1 / 15 -> 15 / 15)
	local dotsBar = Instance.new("Frame")
	dotsBar.Name = "CarouselDotsBar"
	dotsBar.AnchorPoint = Vector2.new(0.5, 1)
	dotsBar.Size = UDim2.new(1, 0, 0, 24)
	dotsBar.Position = UDim2.new(0.5, 0, 1, 0)
	dotsBar.BackgroundTransparency = 1
	dotsBar.ZIndex = 7
	dotsBar.Parent = spotlightStage

	local dotsLayout = Instance.new("UIListLayout")
	dotsLayout.FillDirection = Enum.FillDirection.Horizontal
	dotsLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	dotsLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	dotsLayout.Padding = UDim.new(0, 5)
	dotsLayout.SortOrder = Enum.SortOrder.LayoutOrder
	dotsLayout.Parent = dotsBar

	local indexPill = Instance.new("TextLabel")
	indexPill.Name = "CarouselIndexPill"
	indexPill.LayoutOrder = 0
	indexPill.Size = UDim2.new(0, 68, 0, 22)
	indexPill.BackgroundColor3 = Color3.fromRGB(24, 16, 62)
	indexPill.Font = Enum.Font.Bangers
	indexPill.Text = "1 / 15"
	indexPill.TextColor3 = Color3.fromRGB(255, 225, 70)
	indexPill.TextSize = 15
	indexPill.ZIndex = 8
	indexPill.Parent = dotsBar
	applyComicStyle(indexPill, 8, 1.8, Color3.fromRGB(0, 0, 0))
	boxesUI.IndexPill = indexPill

	local carouselDots: { [string]: TextButton } = {}
	boxesUI.CarouselDots = carouselDots

	-- 3. RANGÉE DES 5 MINI-CARTES DROP-ODDS GLOSSY CANDY (CLASSEMENT & RARETÉ ULTRA LISIBLES)
	local lootCardsRow = Instance.new("Frame")
	lootCardsRow.Name = "DropOddsMiniCardsRow"
	lootCardsRow.Size = UDim2.new(1, 0, 0, 110)
	lootCardsRow.Position = UDim2.new(0, 0, 1, -198)
	lootCardsRow.BackgroundTransparency = 1
	lootCardsRow.ZIndex = 5
	lootCardsRow.Parent = carouselShell
	boxesUI.LootScroll = lootCardsRow

	local lootRowLayout = Instance.new("UIListLayout")
	lootRowLayout.FillDirection = Enum.FillDirection.Horizontal
	lootRowLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	lootRowLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	lootRowLayout.Padding = UDim.new(0, 10)
	lootRowLayout.SortOrder = Enum.SortOrder.LayoutOrder
	lootRowLayout.Parent = lootCardsRow

	-- 4. BARRE FINE GLOSSY CANDY PITY MYTHIQUE (avec sous-texte Pity Rare)
	local mythicBg = CosmicUIJuice.CreateCandyBanner(carouselShell, UDim2.new(1, 0, 0, 26), UDim2.new(0, 0, 1, -80), "DarkCandy", nil, nil, 11, 2.5)
	mythicBg.Name = "MythicPityBar"
	mythicBg.ZIndex = 5

	local mythicFill = Instance.new("Frame")
	mythicFill.Name = "Fill"
	mythicFill.Size = UDim2.new(0, 0, 1, 0)
	mythicFill.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	mythicFill.BorderSizePixel = 0
	mythicFill.ZIndex = 6
	mythicFill.Parent = mythicBg
	Instance.new("UICorner", mythicFill).CornerRadius = UDim.new(0, 9)
	do
		local mfGrad = Instance.new("UIGradient")
		mfGrad.Rotation = 90
		local pPink = CosmicUIJuice.CANDY_PALETTES.Pink
		mfGrad.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, pPink.Top),
			ColorSequenceKeypoint.new(0.5, pPink.Mid),
			ColorSequenceKeypoint.new(1, pPink.Bot),
		})
		mfGrad.Parent = mythicFill
	end
	boxesUI.MythicFill = mythicFill

	local mythicLbl = Instance.new("TextLabel")
	mythicLbl.Size = UDim2.new(0.62, -12, 1, 0)
	mythicLbl.Position = UDim2.new(0, 12, 0, 0)
	mythicLbl.BackgroundTransparency = 1
	mythicLbl.Font = Enum.Font.Bangers
	mythicLbl.Text = "💥 PITY MYTHIQUE : 0 / 250"
	mythicLbl.TextColor3 = Color3.fromRGB(255, 235, 130)
	mythicLbl.TextSize = 17
	mythicLbl.TextXAlignment = Enum.TextXAlignment.Left
	mythicLbl.ZIndex = 8
	mythicLbl.Parent = mythicBg
	local mlStroke = Instance.new("UIStroke")
	mlStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
	mlStroke.Color = Color3.fromRGB(0, 0, 0)
	mlStroke.Thickness = 1.8
	mlStroke.Parent = mythicLbl
	boxesUI.MythicLbl = mythicLbl

	local rareLbl = Instance.new("TextLabel")
	rareLbl.Size = UDim2.new(0.38, -12, 1, 0)
	rareLbl.Position = UDim2.new(0.62, 0, 0, 0)
	rareLbl.BackgroundTransparency = 1
	rareLbl.Font = Enum.Font.FredokaOne
	rareLbl.Text = "🎯 Rare : 0 / 35"
	rareLbl.TextColor3 = Color3.fromRGB(160, 235, 255)
	rareLbl.TextSize = 14
	rareLbl.TextXAlignment = Enum.TextXAlignment.Right
	rareLbl.ZIndex = 8
	rareLbl.Parent = mythicBg
	local rlStroke = Instance.new("UIStroke")
	rlStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
	rlStroke.Color = Color3.fromRGB(0, 0, 0)
	rlStroke.Thickness = 1.5
	rlStroke.Parent = rareLbl
	boxesUI.RareLbl = rareLbl

	-- 5. RANGÉE D'ACTIONS EN BAS : OUVRIR 1x (Vert), OUVRIR 5x (Or), OUVRIR 10x (Violet), PITY MYTHIQUE (Rose)
	local actionsFooter = Instance.new("Frame")
	actionsFooter.Name = "CarouselActionsRow"
	actionsFooter.Size = UDim2.new(1, 0, 0, 48)
	actionsFooter.Position = UDim2.new(0, 0, 1, -48)
	actionsFooter.BackgroundTransparency = 1
	actionsFooter.ZIndex = 5
	actionsFooter.Parent = carouselShell

	local btn1x = Instance.new("TextButton")
	btn1x.Name = "Open1xBtn"
	btn1x.Size = UDim2.new(0.24, 0, 1, 0)
	btn1x.Position = UDim2.new(0, 0, 0, 0)
	btn1x.Font = Enum.Font.Bangers
	btn1x.Text = "OUVRIR 1x (10 💎)"
	btn1x.TextColor3 = Color3.fromRGB(255, 255, 255)
	btn1x.TextSize = 21
	btn1x.ZIndex = 6
	btn1x.Parent = actionsFooter
	CosmicUIJuice.StyleCandyButton(btn1x, "Buy", nil, nil, 12, 2.8)
	CosmicUIJuice.ApplyResponsiveText(btn1x, 12, 21)
	boxesUI.Btn1x = btn1x

	local btn5x = Instance.new("TextButton")
	btn5x.Name = "Open5xBtn"
	btn5x.Size = UDim2.new(0.22, 0, 1, 0)
	btn5x.Position = UDim2.new(0.253, 0, 0, 0)
	btn5x.Font = Enum.Font.Bangers
	btn5x.Text = "OUVRIR 5x"
	btn5x.TextColor3 = Color3.fromRGB(255, 255, 255)
	btn5x.TextSize = 21
	btn5x.ZIndex = 6
	btn5x.Parent = actionsFooter
	CosmicUIJuice.StyleCandyButton(btn5x, "Gold", nil, nil, 12, 2.8)
	CosmicUIJuice.ApplyResponsiveText(btn5x, 12, 21)
	boxesUI.Btn5x = btn5x

	local btn10x = Instance.new("TextButton")
	btn10x.Name = "Open10xBtn"
	btn10x.Size = UDim2.new(0.22, 0, 1, 0)
	btn10x.Position = UDim2.new(0.486, 0, 0, 0)
	btn10x.Font = Enum.Font.Bangers
	btn10x.Text = "OUVRIR 10x"
	btn10x.TextColor3 = Color3.fromRGB(255, 255, 255)
	btn10x.TextSize = 21
	btn10x.ZIndex = 6
	btn10x.Parent = actionsFooter
	CosmicUIJuice.StyleCandyButton(btn10x, "Violet", nil, nil, 12, 2.8)
	CosmicUIJuice.ApplyResponsiveText(btn10x, 12, 21)
	boxesUI.Btn10x = btn10x

	local btnForceMythic = Instance.new("TextButton")
	btnForceMythic.Name = "ForceMythicBtn"
	btnForceMythic.Size = UDim2.new(0.28, 0, 1, 0)
	btnForceMythic.Position = UDim2.new(0.72, 0, 0, 0)
	btnForceMythic.Font = Enum.Font.Bangers
	btnForceMythic.Text = string.format("💥 PITY MYTHIQUE (%d R$)", MonetizationConfig.GetCachedRobuxPrice("ForceAnomaly"))
	btnForceMythic.TextColor3 = Color3.fromRGB(255, 255, 255)
	btnForceMythic.TextSize = 19
	btnForceMythic.ZIndex = 6
	btnForceMythic.Parent = actionsFooter
	CosmicUIJuice.StyleCandyButton(btnForceMythic, "Pink", nil, nil, 12, 2.8)
	CosmicUIJuice.ApplyResponsiveText(btnForceMythic, 11, 19)
	boxesUI.BtnForceMythic = btnForceMythic

	btnForceMythic.MouseButton1Click:Connect(function()
		CosmicSoundService.PlayUIClick()
		local res = promptMonetizationFunction:InvokeServer("ForceAnomaly")
		if res and res.Success then
			if res.Granted then
				CosmicSoundService.PlayPurchaseSuccess()
				showDrawerToast(res.Message or "💥 Pity Mythique à 100% !", Color3.fromRGB(255, 215, 0))
				refreshUI()
			else
				showDrawerToast(res.Message or "🛒 Fenêtre d'achat Roblox ouverte...", Color3.fromRGB(0, 210, 255))
			end
		elseif res and res.Error then
			CosmicSoundService.PlayPurchaseFailed()
			showDrawerToast("⚠️ " .. tostring(res.Error), Color3.fromRGB(255, 110, 90))
		end
	end)
end

local function makeTriggerRoll(boxId: string, boxDef: any, singleCrystalCost: number): (number) -> ()
	return function(count: number)
		if isRolling then
			warn("[DrawerUI] triggerRoll ignoré : un roll est déjà en cours (isRolling = true)")
			return
		end
		count = math.clamp(math.floor(count), 1, 10)
		local passes = currentData.OwnedPasses or {}
		local trialPasses = currentData.TrialPasses or {}
		if count > 5 and not (passes.MultiOpen10x or trialPasses.MultiOpen10x) then
			CosmicSoundService.PlayUIClick()
			local pRes = promptMonetizationFunction:InvokeServer("MultiOpen10x")
			if pRes and pRes.Success then
				if pRes.Granted then
					CosmicSoundService.PlayPurchaseSuccess()
					showDrawerToast(pRes.Message or "🔥 Pass 10x débloqué !", Color3.fromRGB(255, 215, 0))
					refreshUI()
				else
					showDrawerToast(pRes.Message or "🛒 Fenêtre d'achat Roblox ouverte...", Color3.fromRGB(0, 210, 255))
				end
			elseif pRes and pRes.Error then
				CosmicSoundService.PlayPurchaseFailed()
				showDrawerToast("⚠️ " .. tostring(pRes.Error), Color3.fromRGB(255, 110, 90))
			end
			return
		elseif count > 1 and count <= 5 and not (passes.MultiOpen5x or passes.MultiOpen10x or trialPasses.MultiOpen5x or trialPasses.MultiOpen10x) then
			CosmicSoundService.PlayUIClick()
			local pRes = promptMonetizationFunction:InvokeServer("MultiOpen5x")
			if pRes and pRes.Success then
				if pRes.Granted then
					CosmicSoundService.PlayPurchaseSuccess()
					showDrawerToast(pRes.Message or "📦 Pass 5x débloqué !", Color3.fromRGB(255, 215, 0))
					refreshUI()
				else
					showDrawerToast(pRes.Message or "🛒 Fenêtre d'achat Roblox ouverte...", Color3.fromRGB(0, 210, 255))
				end
			elseif pRes and pRes.Error then
				CosmicSoundService.PlayPurchaseFailed()
				showDrawerToast("⚠️ " .. tostring(pRes.Error), Color3.fromRGB(255, 110, 90))
			end
			return
		end

		local totalCrystals = singleCrystalCost * count
		if (currentData.PackCrystals or 0) < totalCrystals then
			CosmicSoundService.PlayUIClick()
			showDrawerToast(string.format("💎 Cristaux insuffisants : %d 💎 requis (Solde : %d 💎) ! Ramassez les cristaux sur l'île ou cliquez sur ⚡ +30 💎 !", totalCrystals, currentData.PackCrystals or 0), Color3.fromRGB(0, 240, 255))
			return
		end

		if clearTutorialHighlight then
			clearTutorialHighlight()
		end
		CosmicSoundService.PlayUIClick()
		isRolling = true
		rollWatchdogSeq += 1
		local mySeq = rollWatchdogSeq

		task.delay(30, function()
			if isRolling and rollWatchdogSeq == mySeq then
				warn("[DrawerUI] Watchdog : réinitialisation de isRolling après timeout")
				isRolling = false
				pcall(function() caseOpeningFinishedEvent:FireServer() end)
				refreshUI()
			end
		end)

		local useTurbo = ((passes.FastAutoRoll == true) or (trialPasses.FastAutoRoll == true)) and (isTurboMode or isAutoRolling)
		local success, res = pcall(function()
			return rollBlackHoleFunction:InvokeServer(boxId, count, useTurbo)
		end)

		if success and res and res.Success and res.Items then
			local openOk, openErr = pcall(function()
				CaseOpeningService.PlayOpening(boxDef, res.Items, function()
					isRolling = false
					caseOpeningFinishedEvent:FireServer()
					refreshUI()
				end, useTurbo)
			end)
			if not openOk then
				warn("[DrawerUI] Erreur CaseOpeningService.PlayOpening :", openErr)
				isRolling = false
				caseOpeningFinishedEvent:FireServer()
				refreshUI()
				showDrawerToast("✅ Coffre décrypté ! Objet(s) ajoutés à votre inventaire.", Color3.fromRGB(0, 255, 170))
			end
		else
			isRolling = false
			caseOpeningFinishedEvent:FireServer()
			refreshUI()
			local errMsg = (res and res.Error) or (not success and tostring(res)) or "Achat impossible"
			showDrawerToast("❌ " .. errMsg, Color3.fromRGB(255, 90, 90))
		end
	end
end

local renderBoxesStage: (slideDir: number?) -> ()

local boxIndexById: { [string]: number } = {}

for index, boxId in ipairs(boxOrder) do
	local boxDef = boxesData[boxId]
	if not boxDef then continue end
	boxIndexById[boxId] = index
	local boxDimNum = tonumber(string.match(boxId, "%d+")) or index
	local singleCrystalCost = MonetizationConfig.GetCrystalPackCost(boxDimNum)

	boxCards[boxId] = {
		Btn1x = boxesUI.Btn1x,
		CrystalCost = singleCrystalCost,
		TriggerRoll = makeTriggerRoll(boxId, boxDef, singleCrystalCost),
	}

	-- Quick-jump dot dans le bandeau du carrousel
	local dotBtn = Instance.new("TextButton")
	dotBtn.Name = "Dot_" .. boxId
	dotBtn.LayoutOrder = index
	dotBtn.Size = UDim2.new(0, 18, 0, 18)
	dotBtn.BackgroundColor3 = Color3.fromRGB(70, 50, 150)
	dotBtn.Font = Enum.Font.Bangers
	dotBtn.Text = tostring(index)
	dotBtn.TextColor3 = Color3.fromRGB(220, 230, 255)
	dotBtn.TextSize = 12
	dotBtn.ZIndex = 8
	dotBtn.Parent = boxesUI.IndexPill.Parent
	applyComicStyle(dotBtn, 9, 1.5, Color3.fromRGB(0, 0, 0))
	boxesUI.CarouselDots[boxId] = dotBtn

	dotBtn.MouseButton1Click:Connect(function()
		CosmicSoundService.PlayUIClick()
		local prevIdx = boxIndexById[selectedBoxId] or 1
		local slideDir = (index > prevIdx) and 1 or ((index < prevIdx) and -1 or 0)
		selectedBoxId = boxId
		userSelectedBox = true
		if renderBoxesStage then renderBoxesStage(slideDir ~= 0 and slideDir or nil) end
		refreshUI()
	end)
end

local function stepCarousel(delta: number)
	if #boxOrder == 0 then return end
	local curIdx = boxIndexById[selectedBoxId] or 1
	local nextIdx = ((curIdx - 1 + delta) % #boxOrder) + 1
	local nextId = boxOrder[nextIdx]
	if nextId then
		CosmicSoundService.PlayUIClick()
		selectedBoxId = nextId
		userSelectedBox = true
		if renderBoxesStage then renderBoxesStage(delta) end
		refreshUI()
	end
end

boxesUI.PrevArrowBtn.MouseButton1Click:Connect(function() stepCarousel(-1) end)
boxesUI.PrevPeekBtn.MouseButton1Click:Connect(function() stepCarousel(-1) end)
boxesUI.NextArrowBtn.MouseButton1Click:Connect(function() stepCarousel(1) end)
boxesUI.NextPeekBtn.MouseButton1Click:Connect(function() stepCarousel(1) end)

local function isBlackHoleDiscoveredInCodex(bhId: string): boolean
	local codex = currentData.Codex
	if type(codex) ~= "table" then return false end
	if codex[bhId .. ":Normal"] == true or codex[bhId] == true then return true end
	local prefix = bhId .. ":"
	for k, v in pairs(codex) do
		if v == true and type(k) == "string" and string.sub(k, 1, #prefix) == prefix then
			return true
		end
	end
	return false
end

local lastStageBoxId = ""
local lastStageCodexCount = -1

renderBoxesStage = function(slideDir: number?)
	local boxId = selectedBoxId
	local boxDef = boxesData[boxId] or boxesData[boxOrder[1]]
	if not boxDef then return end
	local curIdx = boxIndexById[boxId] or 1
	local prevIdx = ((curIdx - 2) % #boxOrder) + 1
	local nextIdx = (curIdx % #boxOrder) + 1
	local prevId = boxOrder[prevIdx]
	local nextId = boxOrder[nextIdx]
	local prevDef = prevId and boxesData[prevId] or nil
	local nextDef = nextId and boxesData[nextId] or nil

	local boxDimNum = tonumber(string.match(boxId, "%d+")) or curIdx
	local curDim = currentData.Dimension or 1
	local isLocked = boxDimNum > curDim
	local singleCrystalCost = MonetizationConfig.GetCrystalPackCost(boxDimNum)
	local curCrystals = currentData.PackCrystals or 0

	-- Top Header Pills
	boxesUI.HeroTitle.Text = string.upper(boxDef.Name)
	boxesUI.HeroBalance.Text = string.format("%d 💎 / PACK • Solde : %d 💎", singleCrystalCost, curCrystals)
	if isLocked then
		boxesUI.HeroStatusBadge.Text = string.format("🔒 DIM %d", boxDimNum)
		CosmicUIJuice.SetCandyBannerPalette(boxesUI.HeroStatusPill, "Red")
	else
		local targetId = (userSelectedBox and selectedBoxId and boxCards[selectedBoxId]) and selectedBoxId or (boxOrder[math.clamp(curDim, 1, #boxOrder)] or boxOrder[1] or boxId)
		boxesUI.HeroStatusBadge.Text = (boxId == targetId) and "🎯 CIBLE HUD" or ("DIM " .. boxDimNum)
		CosmicUIJuice.SetCandyBannerPalette(boxesUI.HeroStatusPill, "Emerald")
	end

	-- Spotlight, Starburst & Direct Lock Overlay
	local boxCol = boxDef.Color or Color3.fromRGB(0, 220, 255)
	boxesUI.HeroIconBg.BackgroundColor3 = boxCol
	boxesUI.HeroIconBg.BackgroundTransparency = isLocked and 0.78 or 0.55
	if boxesUI.StarburstBeams then
		for _, beam in ipairs(boxesUI.StarburstBeams) do
			beam.BackgroundColor3 = boxCol
			beam.BackgroundTransparency = isLocked and 0.85 or 0.52
		end
	end
	boxesUI.HeroIcon.Image = CosmicUIJuice.GetCrateIcon(boxId)
	boxesUI.HeroIcon.ImageColor3 = isLocked and Color3.fromRGB(130, 130, 155) or Color3.fromRGB(255, 255, 255)
	if boxesUI.HeroLockOverlay then
		boxesUI.HeroLockOverlay.Visible = isLocked
		if boxesUI.HeroLockLbl then
			boxesUI.HeroLockLbl.Text = string.format("🔒 DIM %d", boxDimNum)
		end
	end
	boxesUI.HeroDesc.Text = boxDef.Description or ("Dimension " .. boxDimNum)
	boxesUI.IndexPill.Text = string.format("%d / %d", curIdx, #boxOrder)

	-- Peeks + Verrou direct sur les coffres latéraux
	if prevId and prevDef then
		local prevDim = tonumber(string.match(prevId, "%d+")) or prevIdx
		local prevLocked = prevDim > curDim
		boxesUI.PrevPeekImg.Image = CosmicUIJuice.GetCrateIcon(prevId)
		boxesUI.PrevPeekImg.ImageColor3 = prevLocked and Color3.fromRGB(130, 130, 155) or Color3.fromRGB(255, 255, 255)
		boxesUI.PrevPeekLbl.Text = "DIM " .. prevDim
		if boxesUI.PrevPeekLockOverlay then
			boxesUI.PrevPeekLockOverlay.Visible = prevLocked
			if boxesUI.PrevPeekLockLbl then
				boxesUI.PrevPeekLockLbl.Text = "🔒 DIM " .. prevDim
			end
		end
	end
	if nextId and nextDef then
		local nextDim = tonumber(string.match(nextId, "%d+")) or nextIdx
		local nextLocked = nextDim > curDim
		boxesUI.NextPeekImg.Image = CosmicUIJuice.GetCrateIcon(nextId)
		boxesUI.NextPeekImg.ImageColor3 = nextLocked and Color3.fromRGB(130, 130, 155) or Color3.fromRGB(255, 255, 255)
		boxesUI.NextPeekLbl.Text = "DIM " .. nextDim
		if boxesUI.NextPeekLockOverlay then
			boxesUI.NextPeekLockOverlay.Visible = nextLocked
			if boxesUI.NextPeekLockLbl then
				boxesUI.NextPeekLockLbl.Text = "🔒 DIM " .. nextDim
			end
		end
	end

	-- Animation de coulissement horizontal (< / > / Peek / Dot) protégée par séquence
	if slideDir and slideDir ~= 0 and boxesUI.HeroStageContainer and boxesUI.HeroStageScale then
		boxesUI.AnimSeq = (boxesUI.AnimSeq or 0) + 1
		local seq = boxesUI.AnimSeq
		local dir = (slideDir > 0) and 1 or -1

		boxesUI.HeroStageContainer.Position = UDim2.new(0.5 + (dir * 0.24), 0, 0.42, 0)
		boxesUI.HeroStageScale.Scale = 0.72
		boxesUI.HeroIcon.ImageTransparency = 0.35

		local slideTweenInfo = TweenInfo.new(0.24, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
		TweenService:Create(boxesUI.HeroStageContainer, slideTweenInfo, { Position = UDim2.new(0.5, 0, 0.42, 0) }):Play()
		TweenService:Create(boxesUI.HeroStageScale, slideTweenInfo, { Scale = 1 }):Play()
		TweenService:Create(boxesUI.HeroIcon, TweenInfo.new(0.20, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { ImageTransparency = 0 }):Play()

		local peekTweenInfo = TweenInfo.new(0.22, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
		boxesUI.PrevPeekBtn.Position = UDim2.new(0.10 + (dir * 0.06), 0, 0.44, 0)
		boxesUI.NextPeekBtn.Position = UDim2.new(0.90 + (dir * 0.06), 0, 0.44, 0)
		TweenService:Create(boxesUI.PrevPeekBtn, peekTweenInfo, { Position = UDim2.new(0.10, 0, 0.44, 0) }):Play()
		TweenService:Create(boxesUI.NextPeekBtn, peekTweenInfo, { Position = UDim2.new(0.90, 0, 0.44, 0) }):Play()

		task.delay(0.26, function()
			if boxesUI.AnimSeq == seq and boxesUI.HeroStageContainer and boxesUI.HeroStageScale then
				boxesUI.HeroStageContainer.Position = UDim2.new(0.5, 0, 0.42, 0)
				boxesUI.HeroStageScale.Scale = 1
				boxesUI.HeroIcon.ImageTransparency = 0
				boxesUI.PrevPeekBtn.Position = UDim2.new(0.10, 0, 0.44, 0)
				boxesUI.NextPeekBtn.Position = UDim2.new(0.90, 0, 0.44, 0)
			end
		end)
	end

	for bId, dotBtn in pairs(boxesUI.CarouselDots) do
		local bIdx = boxIndexById[bId] or 1
		local bDim = tonumber(string.match(bId, "%d+")) or bIdx
		local bLocked = bDim > curDim
		if bId == boxId then
			dotBtn.BackgroundColor3 = Color3.fromRGB(255, 215, 45)
			dotBtn.TextColor3 = Color3.fromRGB(25, 15, 50)
			dotBtn.Text = bLocked and ("🔒" .. tostring(bIdx)) or tostring(bIdx)
			dotBtn.Size = UDim2.new(0, bLocked and 32 or 24, 0, 22)
		elseif bLocked then
			dotBtn.BackgroundColor3 = Color3.fromRGB(70, 35, 65)
			dotBtn.TextColor3 = Color3.fromRGB(220, 165, 190)
			dotBtn.Text = "🔒" .. tostring(bIdx)
			dotBtn.Size = UDim2.new(0, 28, 0, 18)
		else
			dotBtn.BackgroundColor3 = Color3.fromRGB(65, 95, 225)
			dotBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
			dotBtn.Text = tostring(bIdx)
			dotBtn.Size = UDim2.new(0, 18, 0, 18)
		end
	end

	-- Pity Bar
	local rareThreshold = boxDef.PityRareThreshold or 35
	local mythicThreshold = boxDef.PityMythicThreshold or 250
	local pityRare = (currentData.PityRare and currentData.PityRare[boxId]) or 0
	local pityMythic = (currentData.PityMythic and currentData.PityMythic[boxId]) or (currentData.PityCounters and currentData.PityCounters[boxId]) or 0
	boxesUI.MythicLbl.Text = string.format("💥 PITY MYTHIQUE : %d / %d", pityMythic, mythicThreshold)
	boxesUI.RareLbl.Text = string.format("🎯 Rare : %d / %d", pityRare, rareThreshold)
	boxesUI.MythicFill.Size = UDim2.new(math.clamp(pityMythic / math.max(1, mythicThreshold), 0, 1), 0, 1, 0)

	-- Bottom Action Buttons (état verrouillé explicite)
	local boxPasses = currentData.OwnedPasses or {}
	local boxTrials = currentData.TrialPasses or {}
	local has5xPass = (boxPasses.MultiOpen5x == true or boxTrials.MultiOpen5x == true) or (boxPasses.MultiOpen10x == true or boxTrials.MultiOpen10x == true)
	local has10xPass = (boxPasses.MultiOpen10x == true or boxTrials.MultiOpen10x == true)
	if isLocked then
		boxesUI.Btn1x.Text = string.format("🔒 DIM %d REQUISE", boxDimNum)
		boxesUI.Btn5x.Text = string.format("🔒 DIM %d", boxDimNum)
		boxesUI.Btn10x.Text = string.format("🔒 DIM %d", boxDimNum)
		CosmicUIJuice.SetCandyButtonPalette(boxesUI.Btn1x, "Slate")
		CosmicUIJuice.SetCandyButtonPalette(boxesUI.Btn5x, "Slate")
		CosmicUIJuice.SetCandyButtonPalette(boxesUI.Btn10x, "Slate")
	else
		boxesUI.Btn1x.Text = string.format("OUVRIR 1x (%d 💎)", singleCrystalCost)
		boxesUI.Btn5x.Text = has5xPass and "OUVRIR 5x" or "🔒 OUVRIR 5x"
		boxesUI.Btn10x.Text = has10xPass and "OUVRIR 10x" or "🔒 OUVRIR 10x"
		CosmicUIJuice.SetCandyButtonPalette(boxesUI.Btn1x, (curCrystals >= singleCrystalCost) and "Buy" or "Slate")
		CosmicUIJuice.SetCandyButtonPalette(boxesUI.Btn5x, (has5xPass and curCrystals >= singleCrystalCost * 5) and "Gold" or "Slate")
		CosmicUIJuice.SetCandyButtonPalette(boxesUI.Btn10x, (has10xPass and curCrystals >= singleCrystalCost * 10) and "Violet" or "Slate")
	end
	boxesUI.BtnForceMythic.Text = string.format("💥 PITY MYTHIQUE (%d R$)", MonetizationConfig.GetCachedRobuxPrice("ForceAnomaly"))

	local codexCount = 0
	if type(currentData.Codex) == "table" then
		for _, v in pairs(currentData.Codex) do
			if v == true then codexCount += 1 end
		end
	end

	-- 5 Square Glossy Candy Drop-Odds Mini-Cards (Classement #1 -> #5 et Rareté ultra lisibles)
	if lastStageBoxId ~= boxId or lastStageCodexCount ~= codexCount then
		lastStageBoxId = boxId
		lastStageCodexCount = codexCount
		local lootRow = boxesUI.LootScroll
		for _, child in ipairs(lootRow:GetChildren()) do
			if child:IsA("GuiObject") then child:Destroy() end
		end

		local rankStyles = {
			[1] = { Label = "COMMUN", Color = Color3.fromRGB(165, 182, 210), Top = Color3.fromRGB(66, 78, 108), Mid = Color3.fromRGB(48, 58, 84), Bot = Color3.fromRGB(32, 40, 60) },
			[2] = { Label = "INHABITUEL", Color = Color3.fromRGB(45, 235, 140), Top = Color3.fromRGB(24, 104, 66), Mid = Color3.fromRGB(16, 78, 48), Bot = Color3.fromRGB(10, 52, 32) },
			[3] = { Label = "RARE", Color = Color3.fromRGB(0, 210, 255), Top = Color3.fromRGB(18, 92, 138), Mid = Color3.fromRGB(12, 68, 108), Bot = Color3.fromRGB(8, 46, 76) },
			[4] = { Label = "MYTHIQUE", Color = Color3.fromRGB(205, 75, 255), Top = Color3.fromRGB(106, 30, 148), Mid = Color3.fromRGB(78, 20, 114), Bot = Color3.fromRGB(52, 12, 80) },
			[5] = { Label = "APEX", Color = Color3.fromRGB(255, 195, 40), Top = Color3.fromRGB(152, 62, 22), Mid = Color3.fromRGB(118, 42, 18), Bot = Color3.fromRGB(82, 24, 14) },
		}

		local sortedProbs = {}
		for _, p in ipairs(boxDef.Probabilities or {}) do
			table.insert(sortedProbs, p)
		end
		table.sort(sortedProbs, function(a, b)
			return (a.Weight or 0) > (b.Weight or 0)
		end)

		local cardCount = math.min(5, #sortedProbs)
		for pIdx = 1, cardCount do
			local prob = sortedProbs[pIdx]
			local bhDef = prob.ApexId and BlackHolesConfig.GetBlackHoleById(prob.ApexId) or (prob.TierId and BlackHolesConfig.GetBlackHoleByTier(prob.TierId) or nil)
			if not bhDef then continue end
			local discovered = isBlackHoleDiscoveredInCodex(bhDef.Id)
			local rankKey = bhDef.IsApex and 5 or math.clamp(pIdx, 1, 5)
			local rStyle = rankStyles[rankKey] or rankStyles[1]
			local rCol = rStyle.Color

			local miniCard = CosmicUIJuice.CreateCandyBanner(lootRow, UDim2.new(0.186, 0, 1, 0), nil, "DarkCandy", nil, nil, 12, 3.5)
			miniCard.Name = "LootMiniCard_" .. pIdx
			miniCard.LayoutOrder = pIdx
			CosmicUIJuice.SetCandyBannerPalette(miniCard, rStyle.Top, rStyle.Mid, rStyle.Bot)
			local mcSize = Instance.new("UISizeConstraint")
			mcSize.MaxSize = Vector2.new(158, 114)
			mcSize.Parent = miniCard
			local mcStroke = miniCard:FindFirstChild("CandyComicBorder") :: UIStroke?
			if mcStroke then
				mcStroke.Color = rCol
				mcStroke.Thickness = 3.5
			end

			-- Bandeau Rareté & Classement en haut (#1 COMMUN -> #5 APEX)
			local rarityRibbon = Instance.new("Frame")
			rarityRibbon.Name = "RarityRibbon"
			rarityRibbon.Size = UDim2.new(1, -6, 0, 20)
			rarityRibbon.Position = UDim2.new(0, 3, 0, 3)
			rarityRibbon.BackgroundColor3 = rCol
			rarityRibbon.BorderSizePixel = 0
			rarityRibbon.ZIndex = 9
			rarityRibbon.Parent = miniCard
			applyComicStyle(rarityRibbon, 7, 1.5, Color3.fromRGB(0, 0, 0))

			local ribbonLbl = Instance.new("TextLabel")
			ribbonLbl.Size = UDim2.new(1, -6, 1, 0)
			ribbonLbl.Position = UDim2.new(0, 3, 0, 0)
			ribbonLbl.BackgroundTransparency = 1
			ribbonLbl.Font = Enum.Font.Bangers
			ribbonLbl.Text = string.format("#%d %s", pIdx, rStyle.Label)
			ribbonLbl.TextColor3 = Color3.fromRGB(255, 255, 255)
			ribbonLbl.TextSize = 14
			ribbonLbl.TextScaled = true
			ribbonLbl.ZIndex = 10
			ribbonLbl.Parent = rarityRibbon
			local rbStroke = Instance.new("UIStroke")
			rbStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
			rbStroke.Color = Color3.fromRGB(0, 0, 0)
			rbStroke.Thickness = 1.8
			rbStroke.Parent = ribbonLbl
			local rbConstraint = Instance.new("UITextSizeConstraint", ribbonLbl)
			rbConstraint.MaxTextSize = 14
			rbConstraint.MinTextSize = 10

			-- Glow derrière l'icône
			local bGlow = Instance.new("Frame")
			bGlow.AnchorPoint = Vector2.new(0.5, 0.5)
			bGlow.Size = UDim2.new(0, 48, 0, 48)
			bGlow.Position = UDim2.new(0.5, 0, 0.57, 0)
			bGlow.BackgroundColor3 = rCol
			bGlow.BackgroundTransparency = 0.52
			bGlow.BorderSizePixel = 0
			bGlow.ZIndex = 6
			bGlow.Parent = miniCard
			Instance.new("UICorner", bGlow).CornerRadius = UDim.new(1, 0)

			local bImg = Instance.new("ImageLabel")
			bImg.AnchorPoint = Vector2.new(0.5, 0.5)
			bImg.Size = UDim2.new(0, 46, 0, 46)
			bImg.Position = UDim2.new(0.5, 0, 0.57, 0)
			bImg.BackgroundTransparency = 1
			bImg.ScaleType = Enum.ScaleType.Fit
			bImg.Image = CosmicUIJuice.GetBlackHoleIcon(bhDef.Id)
			bImg.ZIndex = 7
			bImg.Parent = miniCard

			-- Badge % sous le bandeau à gauche
			local wVal = prob.Weight or 0
			local pctText
			if wVal >= 1 and math.abs(wVal - math.floor(wVal + 0.5)) < 0.01 then
				pctText = string.format("%d%%", math.floor(wVal + 0.5))
			elseif wVal >= 1 then
				pctText = string.format("%.1f%%", wVal)
			else
				pctText = string.format("%.2f%%", wVal)
			end
			local pctPill = Instance.new("TextLabel")
			pctPill.Name = "DropPctBadge"
			pctPill.Size = UDim2.new(0, 52, 0, 18)
			pctPill.Position = UDim2.new(0, 5, 0, 26)
			pctPill.BackgroundColor3 = Color3.fromRGB(16, 12, 36)
			pctPill.Font = Enum.Font.Bangers
			pctPill.Text = pctText
			pctPill.TextColor3 = Color3.fromRGB(255, 230, 85)
			pctPill.TextSize = 13
			pctPill.ZIndex = 10
			pctPill.Parent = miniCard
			applyComicStyle(pctPill, 6, 1.5, rCol)

			-- Indicateur Codex ✓ / ? en haut à droite sous le bandeau
			local codexBadge = Instance.new("TextLabel")
			codexBadge.Size = UDim2.new(0, 20, 0, 18)
			codexBadge.Position = UDim2.new(1, -25, 0, 26)
			codexBadge.BackgroundColor3 = discovered and Color3.fromRGB(25, 185, 95) or Color3.fromRGB(48, 36, 82)
			codexBadge.Font = Enum.Font.Bangers
			codexBadge.Text = discovered and "✓" or "?"
			codexBadge.TextColor3 = discovered and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(175, 165, 210)
			codexBadge.TextSize = 13
			codexBadge.ZIndex = 10
			codexBadge.Parent = miniCard
			applyComicStyle(codexBadge, 6, 1.4, Color3.fromRGB(0, 0, 0))

			-- Nom du Trou Noir en bas
			local bName = Instance.new("TextLabel")
			bName.Size = UDim2.new(1, -8, 0, 18)
			bName.Position = UDim2.new(0, 4, 1, -20)
			bName.BackgroundTransparency = 1
			bName.Font = Enum.Font.FredokaOne
			bName.Text = bhDef.Name
			bName.TextColor3 = Color3.fromRGB(255, 255, 255)
			bName.TextSize = 12
			bName.TextTruncate = Enum.TextTruncate.AtEnd
			bName.ZIndex = 8
			bName.Parent = miniCard
			local bnStroke = Instance.new("UIStroke")
			bnStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
			bnStroke.Color = Color3.fromRGB(0, 0, 0)
			bnStroke.Thickness = 1.6
			bnStroke.Parent = bName
		end
	end
end

boxesUI.Btn1x.MouseButton1Click:Connect(function()
	local card = boxCards[selectedBoxId]
	if card and card.TriggerRoll then card.TriggerRoll(1) end
end)
boxesUI.Btn5x.MouseButton1Click:Connect(function()
	local card = boxCards[selectedBoxId]
	if card and card.TriggerRoll then card.TriggerRoll(5) end
end)
boxesUI.Btn10x.MouseButton1Click:Connect(function()
	local card = boxCards[selectedBoxId]
	if card and card.TriggerRoll then card.TriggerRoll(10) end
end)


-- INVENTAIRE DU JOUEUR (VAULT) — PLEINE LARGEUR
local vaultContainer = Instance.new("Frame")
vaultContainer.Name = "VaultContainer"
vaultContainer.Size = UDim2.new(1, 0, 1, 0)
vaultContainer.Position = UDim2.new(0, 0, 0, 0)
vaultContainer.BackgroundTransparency = 1
vaultContainer.Parent = blackHolesPage

local vaultHeader = Instance.new("TextLabel")
vaultHeader.Name = "VaultHeader"
vaultHeader.Size = UDim2.new(1, 0, 0, 26)
vaultHeader.Position = UDim2.new(0, 0, 0, 0)
vaultHeader.BackgroundTransparency = 1
vaultHeader.Font = Enum.Font.Bangers
vaultHeader.Text = "🕳️ STOCK DE TROUS NOIRS • 0 UNITÉS (0/1 BAIES ACTIVES)"
vaultHeader.TextColor3 = Color3.fromRGB(255, 215, 0)
vaultHeader.TextSize = 25
vaultHeader.TextXAlignment = Enum.TextXAlignment.Left
vaultHeader.Parent = vaultContainer
CosmicUIJuice.ApplyResponsiveText(vaultHeader, 12, 24)

-- BARRE D'OUTILS DU VAULT (TRI, FILTRE, RECYCLAGE — COLONNE GAUCHE 64%)
local vaultToolbar = Instance.new("Frame")
vaultToolbar.Name = "VaultToolbar"
vaultToolbar.Size = UDim2.new(0.64, 0, 0, 40)
vaultToolbar.Position = UDim2.new(0, 0, 0, 126)
vaultToolbar.BackgroundTransparency = 1
vaultToolbar.Parent = vaultContainer

do
	local vtLayout = Instance.new("UIListLayout")
	vtLayout.FillDirection = Enum.FillDirection.Horizontal
	vtLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	vtLayout.Padding = UDim.new(0.015, 0)
	vtLayout.SortOrder = Enum.SortOrder.LayoutOrder
	vtLayout.Parent = vaultToolbar
end

local vaultSortBtn = Instance.new("TextButton")
vaultSortBtn.LayoutOrder = 1
vaultSortBtn.Size = UDim2.new(0.32, 0, 0, 36)
vaultSortBtn.Font = Enum.Font.Bangers
vaultSortBtn.Text = "TRI : RARETÉ ▾"
vaultSortBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
vaultSortBtn.TextSize = 20
vaultSortBtn.TextScaled = true
vaultSortBtn.Parent = vaultToolbar
CosmicUIJuice.StyleCandyButton(vaultSortBtn, "Cyan", nil, nil, 8, 2.2)
do
	local vsTc = Instance.new("UITextSizeConstraint")
	vsTc.MaxTextSize = 22
	vsTc.MinTextSize = 12
	vsTc.Parent = vaultSortBtn
end

local vaultFilterBtn = Instance.new("TextButton")
vaultFilterBtn.LayoutOrder = 2
vaultFilterBtn.Size = UDim2.new(0.32, 0, 0, 36)
vaultFilterBtn.Font = Enum.Font.Bangers
vaultFilterBtn.Text = "FILTRE : TOUS ▾"
vaultFilterBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
vaultFilterBtn.TextSize = 20
vaultFilterBtn.TextScaled = true
vaultFilterBtn.Parent = vaultToolbar
CosmicUIJuice.StyleCandyButton(vaultFilterBtn, "Violet", nil, nil, 8, 2.2)
do
	local vfTc = Instance.new("UITextSizeConstraint")
	vfTc.MaxTextSize = 22
	vfTc.MinTextSize = 12
	vfTc.Parent = vaultFilterBtn
end

local vaultRecycleDupsBtn = Instance.new("TextButton")
vaultRecycleDupsBtn.Name = "VaultRecycleDupsBtn"
vaultRecycleDupsBtn.LayoutOrder = 3
vaultRecycleDupsBtn.Size = UDim2.new(0.33, 0, 0, 36)
vaultRecycleDupsBtn.Font = Enum.Font.Bangers
vaultRecycleDupsBtn.Text = "♻️ VENDRE DOUBLONS (0)"
vaultRecycleDupsBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
vaultRecycleDupsBtn.TextSize = 20
vaultRecycleDupsBtn.TextScaled = true
vaultRecycleDupsBtn.Parent = vaultToolbar
CosmicUIJuice.StyleCandyButton(vaultRecycleDupsBtn, "Orange", nil, nil, 8, 2.2)
do
	local vrTc = Instance.new("UITextSizeConstraint")
	vrTc.MaxTextSize = 22
	vrTc.MinTextSize = 12
	vrTc.Parent = vaultRecycleDupsBtn
end

local vaultCurrentSort = "GpmDesc"
local vaultCurrentFilter = "All"

local vSortModes = {
	{ Id = "GpmDesc", Label = "TRI : GPM MAX ▾" },
	{ Id = "TierDesc", Label = "TRI : RARETÉ (T9-T1) ▾" },
	{ Id = "TierAsc", Label = "TRI : RARETÉ (T1-T9) ▾" },
	{ Id = "Luck", Label = "TRI : LUCK ÉLEVÉE ▾" },
	{ Id = "Speed", Label = "TRI : VITESSE MAX ▾" },
}
local vSortIdx = 1

vaultSortBtn.Text = vSortModes[1].Label
vaultSortBtn.MouseButton1Click:Connect(function()
	CosmicSoundService.PlayUIClick()
	vSortIdx = (vSortIdx % #vSortModes) + 1
	vaultCurrentSort = vSortModes[vSortIdx].Id
	vaultSortBtn.Text = vSortModes[vSortIdx].Label
	refreshUI()
end)

local vFilterModes = {
	{ Id = "All", Label = "FILTRE : TOUS ▾" },
	{ Id = "Unequipped", Label = "FILTRE : NON ÉQUIPÉS ▾" },
	{ Id = "Mutated", Label = "FILTRE : MUTÉS ▾" },
	{ Id = "Tier3Plus", Label = "FILTRE : RARES+ (T3+) ▾" },
}
local vFilterIdx = 1

vaultFilterBtn.MouseButton1Click:Connect(function()
	CosmicSoundService.PlayUIClick()
	vFilterIdx = (vFilterIdx % #vFilterModes) + 1
	vaultCurrentFilter = vFilterModes[vFilterIdx].Id
	vaultFilterBtn.Text = vFilterModes[vFilterIdx].Label
	refreshUI()
end)

vaultRecycleDupsBtn.MouseButton1Click:Connect(function()
	CosmicSoundService.PlayUIClick()
	local success, gains, count = scrapDuplicatesFunction:InvokeServer()
	if success and (count or 0) > 0 then
		CosmicSoundService.PlayPurchaseSuccess()
		showDrawerToast(string.format("✅ %d doublons vendus (+ $%s) !", count, NumberFormatter.Format(gains or 0)), Color3.fromRGB(0, 255, 170))
		refreshUI()
	else
		showDrawerToast("ℹ️ Aucun doublon à vendre", Color3.fromRGB(170, 210, 255))
	end
end)

-- BARRE DES SLOTS D'ÉQUIPEMENT (GRILLE 8x1 PLEINE LARGEUR SANS CHEVAUCHEMENT)
local vaultSlotsBar = Instance.new("Frame")
vaultSlotsBar.Name = "VaultSlotsBar"
vaultSlotsBar.Size = UDim2.new(1, 0, 0, 92)
vaultSlotsBar.Position = UDim2.new(0, 0, 0, 28)
vaultSlotsBar.BackgroundColor3 = Color3.fromRGB(18, 10, 32)
vaultSlotsBar.BackgroundTransparency = 0
vaultSlotsBar.Parent = vaultContainer
applyComicStyle(vaultSlotsBar, 8, 2)

local slotsList = Instance.new("Frame")
slotsList.Name = "SlotsList"
slotsList.Size = UDim2.new(1, -172, 1, -10)
slotsList.Position = UDim2.new(0, 6, 0, 5)
slotsList.BackgroundTransparency = 1
slotsList.Parent = vaultSlotsBar

local slotsGrid = Instance.new("UIGridLayout")
slotsGrid.CellSize = UDim2.new(0.118, 0, 1, 0)
slotsGrid.CellPadding = UDim2.new(0.008, 0, 0, 0)
slotsGrid.SortOrder = Enum.SortOrder.LayoutOrder
slotsGrid.Parent = slotsList

local upgradeSlotBtn = Instance.new("TextButton")
upgradeSlotBtn.Name = "UpgradeSlotBtn"
upgradeSlotBtn.Size = UDim2.new(0, 156, 0, 34)
upgradeSlotBtn.Position = UDim2.new(1, -162, 0, 52)
upgradeSlotBtn.BackgroundColor3 = Color3.fromRGB(160, 90, 20)
upgradeSlotBtn.Font = Enum.Font.Bangers
upgradeSlotBtn.Text = string.format("⬆️ SLOT ★x1.5 (%d R$)", MonetizationConfig.GetCachedRobuxPrice("UpgradeBaySlotGold"))
upgradeSlotBtn.TextColor3 = Color3.fromRGB(255, 230, 180)
upgradeSlotBtn.TextSize = 18
upgradeSlotBtn.Parent = vaultSlotsBar
applyComicStyle(upgradeSlotBtn, 5, 1.5)
CosmicUIJuice.ApplyResponsiveText(upgradeSlotBtn, 11, 18)

upgradeSlotBtn.MouseButton1Click:Connect(function()
	CosmicSoundService.PlayUIClick()
	local res = promptMonetizationFunction:InvokeServer("UpgradeBaySlotGold")
	if res and res.Success then
		if res.Granted then
			CosmicSoundService.PlayPurchaseSuccess()
			showDrawerToast(res.Message or "⬆️ Slot de Baie surchargé !", Color3.fromRGB(255, 215, 0))
			refreshUI()
		else
			showDrawerToast(res.Message or "🛒 Fenêtre d'achat Roblox ouverte...", Color3.fromRGB(0, 210, 255))
		end
	elseif res and res.Error then
		CosmicSoundService.PlayPurchaseFailed()
		showDrawerToast("⚠️ " .. tostring(res.Error), Color3.fromRGB(255, 110, 90))
	end
end)

local equipBestBtn = Instance.new("TextButton")
equipBestBtn.Name = "EquipBestBtn"
equipBestBtn.Size = UDim2.new(0, 156, 0, 42)
equipBestBtn.Position = UDim2.new(1, -162, 0, 6)
equipBestBtn.Font = Enum.Font.Bangers
equipBestBtn.Text = "⭐ AUTO ÉQUIPER"
equipBestBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
equipBestBtn.TextSize = 20
equipBestBtn.ZIndex = 4
equipBestBtn.Parent = vaultSlotsBar
CosmicUIJuice.StyleCandyButton(equipBestBtn, "Gold", nil, nil, 8, 2.4)
CosmicUIJuice.ApplyResponsiveText(equipBestBtn, 12, 20)

equipBestBtn.MouseButton1Click:Connect(function()
	CosmicSoundService.PlayUIClick()
	local success, msg = equipBestBlackHolesFunction:InvokeServer()
	if success then
		CosmicSoundService.PlayPurchaseSuccess()
		showDrawerToast("⭐ " .. tostring(msg or "Meilleurs Trous Noirs équipés !"), Color3.fromRGB(0, 255, 170))
		refreshUI()
	else
		showDrawerToast("⚠️ " .. tostring(msg or "Impossible d'auto-équiper"), Color3.fromRGB(255, 100, 100))
	end
end)

local vaultScroll = Instance.new("ScrollingFrame")
vaultScroll.Name = "VaultScroll"
vaultScroll.Size = UDim2.new(0.64, 0, 1, -172)
vaultScroll.Position = UDim2.new(0, 0, 0, 172)
vaultScroll.BackgroundTransparency = 1
vaultScroll.ScrollBarThickness = 5
vaultScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
vaultScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
vaultScroll.Parent = vaultContainer

do
	local vaultPad = Instance.new("UIPadding")
	vaultPad.PaddingBottom = UDim.new(0, 10)
	vaultPad.PaddingRight = UDim.new(0, 6)
	vaultPad.Parent = vaultScroll

	local vaultGrid = Instance.new("UIGridLayout")
	vaultGrid.CellSize = UDim2.new(0.238, 0, 0, 138)
	vaultGrid.CellPadding = UDim2.new(0.015, 0, 0, 8)
	vaultGrid.SortOrder = Enum.SortOrder.LayoutOrder
	vaultGrid.Parent = vaultScroll
end

-- COLONNE DROITE (34%) : INSPECTEUR DÉTAILLÉ DU TROU NOIR SÉLECTIONNÉ
local selectedVaultUid: string? = nil
local vaultUI: { [string]: any } = {}
do
	local insp = CosmicUIJuice.CreateCandyBanner(vaultContainer, UDim2.new(0.34, 0, 1, -126), UDim2.new(0.66, 0, 0, 126), "Violet", nil, nil, 14, 3.0)
	insp.Name = "VaultInspector"
	vaultUI.Inspector = insp

	local inspPad = Instance.new("UIPadding")
	inspPad.PaddingTop = UDim.new(0, 10)
	inspPad.PaddingBottom = UDim.new(0, 10)
	inspPad.PaddingLeft = UDim.new(0, 10)
	inspPad.PaddingRight = UDim.new(0, 10)
	inspPad.Parent = insp

	local emptyLbl = Instance.new("TextLabel")
	emptyLbl.Size = UDim2.new(1, 0, 1, 0)
	emptyLbl.BackgroundTransparency = 1
	emptyLbl.Font = Enum.Font.FredokaOne
	emptyLbl.Text = "🕳️ Sélectionnez un Trou Noir\npour inspecter ses stats."
	emptyLbl.TextColor3 = Color3.fromRGB(160, 150, 185)
	emptyLbl.TextSize = 20
	emptyLbl.TextWrapped = true
	emptyLbl.Parent = insp
	CosmicUIJuice.ApplyResponsiveText(emptyLbl, 12, 20)
	vaultUI.EmptyLbl = emptyLbl

	local content = Instance.new("ScrollingFrame")
	content.Size = UDim2.new(1, 0, 1, 0)
	content.BackgroundTransparency = 1
	content.BorderSizePixel = 0
	content.ScrollBarThickness = 4
	content.ScrollingDirection = Enum.ScrollingDirection.Y
	content.AutomaticCanvasSize = Enum.AutomaticSize.Y
	content.CanvasSize = UDim2.new(0, 0, 0, 0)
	content.Visible = false
	content.Parent = insp
	vaultUI.Content = content

	do
		local cLayout = Instance.new("UIListLayout")
		cLayout.SortOrder = Enum.SortOrder.LayoutOrder
		cLayout.Padding = UDim.new(0, 6)
		cLayout.Parent = content
	end

	local headerRow = Instance.new("Frame")
	headerRow.LayoutOrder = 1
	headerRow.Size = UDim2.new(1, 0, 0, 88)
	headerRow.BackgroundTransparency = 1
	headerRow.Parent = content

	local iconBg = Instance.new("Frame")
	iconBg.Size = UDim2.new(0, 88, 0, 88)
	iconBg.Position = UDim2.new(0, 0, 0, 0)
	iconBg.BackgroundColor3 = Color3.fromRGB(40, 22, 70)
	iconBg.BackgroundTransparency = 0.45
	iconBg.Parent = headerRow
	Instance.new("UICorner", iconBg).CornerRadius = UDim.new(1, 0)
	local iconStroke = Instance.new("UIStroke", iconBg)
	iconStroke.Thickness = 2.5
	iconStroke.Color = Color3.fromRGB(255, 215, 0)
	vaultUI.IconBg = iconBg
	vaultUI.IconStroke = iconStroke

	local iconImg = Instance.new("ImageLabel")
	iconImg.Size = UDim2.new(1, 6, 1, 6)
	iconImg.Position = UDim2.new(0, -3, 0, -3)
	iconImg.BackgroundTransparency = 1
	iconImg.ScaleType = Enum.ScaleType.Fit
	iconImg.Parent = iconBg
	vaultUI.IconImg = iconImg

	local nameLbl = Instance.new("TextLabel")
	nameLbl.Size = UDim2.new(1, -98, 0, 28)
	nameLbl.Position = UDim2.new(0, 98, 0, 2)
	nameLbl.BackgroundTransparency = 1
	nameLbl.Font = Enum.Font.Bangers
	nameLbl.Text = "Trou Noir"
	nameLbl.TextColor3 = Color3.fromRGB(255, 255, 255)
	nameLbl.TextSize = 28
	nameLbl.TextXAlignment = Enum.TextXAlignment.Left
	nameLbl.TextTruncate = Enum.TextTruncate.AtEnd
	nameLbl.Parent = headerRow
	CosmicUIJuice.ApplyResponsiveText(nameLbl, 14, 26)
	vaultUI.NameLbl = nameLbl

	local tierDimLbl = Instance.new("TextLabel")
	tierDimLbl.Size = UDim2.new(1, -98, 0, 22)
	tierDimLbl.Position = UDim2.new(0, 98, 0, 32)
	tierDimLbl.BackgroundTransparency = 1
	tierDimLbl.Font = Enum.Font.FredokaOne
	tierDimLbl.Text = "Tier 1 • Dim 1"
	tierDimLbl.TextColor3 = Color3.fromRGB(185, 180, 210)
	tierDimLbl.TextSize = 20
	tierDimLbl.TextXAlignment = Enum.TextXAlignment.Left
	tierDimLbl.Parent = headerRow
	CosmicUIJuice.ApplyResponsiveText(tierDimLbl, 12, 18)
	vaultUI.TierDimLbl = tierDimLbl

	local mutLbl = Instance.new("TextLabel")
	mutLbl.Size = UDim2.new(1, -98, 0, 22)
	mutLbl.Position = UDim2.new(0, 98, 0, 56)
	mutLbl.BackgroundTransparency = 1
	mutLbl.Font = Enum.Font.FredokaOne
	mutLbl.Text = "Standard"
	mutLbl.TextColor3 = Color3.fromRGB(170, 220, 255)
	mutLbl.TextSize = 20
	mutLbl.TextXAlignment = Enum.TextXAlignment.Left
	mutLbl.TextTruncate = Enum.TextTruncate.AtEnd
	mutLbl.Parent = headerRow
	vaultUI.MutLbl = mutLbl

	local rankLbl = Instance.new("TextLabel")
	rankLbl.LayoutOrder = 2
	rankLbl.Size = UDim2.new(1, 0, 0, 22)
	rankLbl.BackgroundTransparency = 1
	rankLbl.Font = Enum.Font.FredokaOne
	rankLbl.Text = "Rang C • Pureté 100.0%"
	rankLbl.TextColor3 = Color3.fromRGB(220, 210, 240)
	rankLbl.TextSize = 20
	rankLbl.TextXAlignment = Enum.TextXAlignment.Left
	rankLbl.Parent = content
	vaultUI.RankLbl = rankLbl

	local gpmLbl = Instance.new("TextLabel")
	gpmLbl.LayoutOrder = 3
	gpmLbl.Size = UDim2.new(1, 0, 0, 28)
	gpmLbl.BackgroundTransparency = 1
	gpmLbl.Font = Enum.Font.Bangers
	gpmLbl.Text = "+ 0 Or/min"
	gpmLbl.TextColor3 = Color3.fromRGB(0, 255, 170)
	gpmLbl.TextSize = 28
	gpmLbl.TextXAlignment = Enum.TextXAlignment.Left
	gpmLbl.Parent = content
	vaultUI.GpmLbl = gpmLbl

	local traitLbl = Instance.new("TextLabel")
	traitLbl.LayoutOrder = 4
	traitLbl.Size = UDim2.new(1, 0, 0, 34)
	traitLbl.BackgroundTransparency = 1
	traitLbl.Font = Enum.Font.FredokaOne
	traitLbl.Text = "Rôle • Trait"
	traitLbl.TextColor3 = Color3.fromRGB(200, 190, 230)
	traitLbl.TextSize = 20
	traitLbl.TextWrapped = true
	traitLbl.TextXAlignment = Enum.TextXAlignment.Left
	traitLbl.TextYAlignment = Enum.TextYAlignment.Top
	traitLbl.Parent = content
	vaultUI.TraitLbl = traitLbl

	local replaceRow = Instance.new("Frame")
	replaceRow.Name = "ReplaceSlotsRow"
	replaceRow.LayoutOrder = 5
	replaceRow.Size = UDim2.new(1, 0, 0, 32)
	replaceRow.BackgroundTransparency = 1
	replaceRow.Visible = false
	replaceRow.Parent = content
	vaultUI.ReplaceRow = replaceRow
	do
		local rLayout = Instance.new("UIGridLayout")
		rLayout.CellSize = UDim2.new(0.23, 0, 0, 28)
		rLayout.CellPadding = UDim2.new(0.025, 0, 0, 4)
		rLayout.SortOrder = Enum.SortOrder.LayoutOrder
		rLayout.Parent = replaceRow
	end

	local equipBtn = Instance.new("TextButton")
	equipBtn.LayoutOrder = 6
	equipBtn.Size = UDim2.new(1, 0, 0, 44)
	equipBtn.Font = Enum.Font.Bangers
	equipBtn.Text = "⚡ ÉQUIPER"
	equipBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	equipBtn.TextSize = 22
	equipBtn.Active = true
	equipBtn.ZIndex = 12
	equipBtn.Parent = content
	CosmicUIJuice.StyleCandyButton(equipBtn, "Buy", nil, nil, 10, 2.5)
	vaultUI.EquipBtn = equipBtn

	local rerollBtn = Instance.new("TextButton")
	rerollBtn.LayoutOrder = 7
	rerollBtn.Size = UDim2.new(1, 0, 0, 42)
	rerollBtn.Font = Enum.Font.Bangers
	rerollBtn.Text = "🎲 RELANCER STATS (10 ⚛️)"
	rerollBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	rerollBtn.TextSize = 20
	rerollBtn.Active = true
	rerollBtn.ZIndex = 12
	rerollBtn.Parent = content
	CosmicUIJuice.StyleCandyButton(rerollBtn, "Purple", nil, nil, 10, 2.2)
	vaultUI.RerollBtn = rerollBtn

	local recycleBtn = Instance.new("TextButton")
	recycleBtn.LayoutOrder = 8
	recycleBtn.Size = UDim2.new(1, 0, 0, 42)
	recycleBtn.Font = Enum.Font.Bangers
	recycleBtn.Text = "♻️ RECYCLER"
	recycleBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	recycleBtn.TextSize = 20
	recycleBtn.Active = true
	recycleBtn.ZIndex = 12
	recycleBtn.Parent = content
	CosmicUIJuice.StyleCandyButton(recycleBtn, "Red", nil, nil, 10, 2.2)
	vaultUI.RecycleBtn = recycleBtn

	equipBtn.MouseButton1Click:Connect(function()
		if not selectedVaultUid then return end
		if vaultUI.GetExpChamber and vaultUI.GetExpChamber(selectedVaultUid) then
			showDrawerToast("🚀 Ce Trou Noir est en expédition (protégé) !", Color3.fromRGB(0, 220, 255))
			return
		end
		CosmicSoundService.PlayUIClick()
		if vaultUI.GetEquippedSlot and vaultUI.GetEquippedSlot(selectedVaultUid) then
			local ok, msg = unequipBlackHoleFunction:InvokeServer(selectedVaultUid)
			if ok then
				showDrawerToast("✖ Trou Noir déséquipé", Color3.fromRGB(255, 200, 120))
				refreshUI()
			else
				showDrawerToast("⚠️ " .. tostring(msg or "Erreur"), Color3.fromRGB(255, 100, 100))
			end
		elseif (vaultUI.GetEquippedCount and vaultUI.GetEquippedCount() or 0) >= (currentData.MaxEquippedSlots or 1) then
			local targetSlot = ((currentData.MaxEquippedSlots or 1) == 1) and 1 or (vaultUI.GetWeakestSlot and vaultUI.GetWeakestSlot() or 1)
			local ok, msg = equipBlackHoleFunction:InvokeServer(selectedVaultUid, targetSlot)
			if ok then
				CosmicSoundService.PlayPurchaseSuccess()
				showDrawerToast(string.format("🔄 Baie S%d remplacée !", targetSlot), Color3.fromRGB(0, 255, 170))
				refreshUI()
			else
				showDrawerToast("⚠️ " .. tostring(msg or "Erreur"), Color3.fromRGB(255, 100, 100))
			end
		else
			local ok, msg = equipBlackHoleFunction:InvokeServer(selectedVaultUid)
			if ok then
				CosmicSoundService.PlayPurchaseSuccess()
				refreshUI()
			else
				showDrawerToast("⚠️ " .. tostring(msg or "Erreur"), Color3.fromRGB(255, 100, 100))
			end
		end
	end)

	rerollBtn.MouseButton1Click:Connect(function()
		if not selectedVaultUid then return end
		CosmicSoundService.PlayUIClick()
		local ok, msg = rerollBlackHoleStatsFunction:InvokeServer(selectedVaultUid)
		if ok then
			showDrawerToast(msg or "Stats relancées !", Color3.fromRGB(180, 100, 255))
			refreshUI()
		else
			showDrawerToast(msg or "10 Jetons d'Antimatière requis", Color3.fromRGB(255, 100, 100))
		end
	end)

	recycleBtn.MouseButton1Click:Connect(function()
		if not selectedVaultUid then return end
		if vaultUI.GetEquippedSlot and vaultUI.GetEquippedSlot(selectedVaultUid) then
			showDrawerToast("🔒 Déséquipez ce Trou Noir avant de le recycler !", Color3.fromRGB(255, 200, 80))
			return
		end
		if vaultUI.GetExpChamber and vaultUI.GetExpChamber(selectedVaultUid) then
			showDrawerToast("🚀 Ce Trou Noir est en expédition (protégé) !", Color3.fromRGB(0, 220, 255))
			return
		end
		CosmicSoundService.PlayUIClick()
		local ok, res = deleteBlackHoleFunction:InvokeServer(selectedVaultUid)
		if ok then
			CosmicSoundService.PlayPurchaseSuccess()
			showDrawerToast(string.format("♻️ Trou Noir recyclé (+ $%s) !", NumberFormatter.Format(tonumber(res) or 0)), Color3.fromRGB(0, 255, 170))
			selectedVaultUid = nil
			refreshUI()
		else
			showDrawerToast("⚠️ " .. tostring(res or "Impossible de recycler"), Color3.fromRGB(255, 100, 100))
		end
	end)
end

-- PAGE 3C: ESCADRON DE DRONES FOREURS (ACHAT & AMÉLIORATION)
local dronesPage = Instance.new("Frame")
dronesPage.Name = "DronesPage"
dronesPage.Size = UDim2.new(1, 0, 1, 0)
dronesPage.BackgroundTransparency = 1
dronesPage.Visible = false
dronesPage.Parent = pagesContainer

local dronesUI: { [string]: any } = { Cards = {} }
do
	local buyOrEquipDroneFunction = CosmicNetwork:WaitForChild("BuyOrEquipDroneFunction") :: RemoteFunction
	local upgradeDronesFunction = CosmicNetwork:WaitForChild("UpgradeDronesFunction") :: RemoteFunction

	local hero = CosmicUIJuice.CreateCandyBanner(dronesPage, UDim2.new(1, 0, 0, 74), nil, "Cyan", nil, nil, 14, 3.0)
	dronesUI.HeroStroke = hero:FindFirstChild("CandyComicBorder")

	local titleLbl = Instance.new("TextLabel")
	titleLbl.Size = UDim2.new(0.60, -14, 0, 24)
	titleLbl.Position = UDim2.new(0, 12, 0, 6)
	titleLbl.BackgroundTransparency = 1
	titleLbl.Font = Enum.Font.Bangers
	titleLbl.Text = "🤖 ESCADRON : MK-I • FOREUR BASIQUE"
	titleLbl.TextColor3 = Color3.fromRGB(255, 255, 255)
	titleLbl.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
	titleLbl.TextStrokeTransparency = 0.05
	titleLbl.TextSize = 26
	titleLbl.TextScaled = true
	titleLbl.TextXAlignment = Enum.TextXAlignment.Left
	titleLbl.ZIndex = 3
	titleLbl.Parent = hero
	local tc = Instance.new("UITextSizeConstraint")
	tc.MaxTextSize = 26
	tc.MinTextSize = 15
	tc.Parent = titleLbl
	dronesUI.HeroTitle = titleLbl

	local statsLbl = Instance.new("TextLabel")
	statsLbl.Size = UDim2.new(0.60, -14, 0, 18)
	statsLbl.Position = UDim2.new(0, 12, 0, 30)
	statsLbl.BackgroundTransparency = 1
	statsLbl.Font = Enum.Font.FredokaOne
	statsLbl.Text = "🤖 1/4 Drones • ⚡ Auto: 50 DPS • 💥 Crit: 78 DPS"
	statsLbl.TextColor3 = Color3.fromRGB(255, 255, 255)
	statsLbl.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
	statsLbl.TextStrokeTransparency = 0.15
	statsLbl.TextSize = 16
	statsLbl.TextXAlignment = Enum.TextXAlignment.Left
	statsLbl.ZIndex = 3
	statsLbl.Parent = hero
	CosmicUIJuice.ApplyResponsiveText(statsLbl, 11, 16)
	dronesUI.HeroStats = statsLbl

	local upgInfoLbl = Instance.new("TextLabel")
	upgInfoLbl.Size = UDim2.new(0.60, -14, 0, 16)
	upgInfoLbl.Position = UDim2.new(0, 12, 0, 50)
	upgInfoLbl.BackgroundTransparency = 1
	upgInfoLbl.Font = Enum.Font.FredokaOne
	upgInfoLbl.Text = "⬆️ Amélioration Laser : Niv. 0/30 (+0% DPS)"
	upgInfoLbl.TextColor3 = Color3.fromRGB(255, 240, 130)
	upgInfoLbl.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
	upgInfoLbl.TextStrokeTransparency = 0.15
	upgInfoLbl.TextSize = 16
	upgInfoLbl.TextXAlignment = Enum.TextXAlignment.Left
	upgInfoLbl.ZIndex = 3
	upgInfoLbl.Parent = hero
	CosmicUIJuice.ApplyResponsiveText(upgInfoLbl, 11, 16)
	dronesUI.HeroUpgInfo = upgInfoLbl

	local upgBtn = Instance.new("TextButton")
	upgBtn.Size = UDim2.new(0.36, -12, 0, 54)
	upgBtn.Position = UDim2.new(0.64, 0, 0.5, -27)
	upgBtn.Font = Enum.Font.Bangers
	upgBtn.Text = "⬆️ AMÉLIORER (+8% DPS)\n$150"
	upgBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	upgBtn.TextSize = 20
	upgBtn.ZIndex = 4
	upgBtn.Parent = hero
	CosmicUIJuice.StyleCandyButton(upgBtn, "Buy", nil, nil, 10, 2.5)
	CosmicUIJuice.ApplyResponsiveText(upgBtn, 12, 20)
	dronesUI.UpgradeBtn = upgBtn

	upgBtn.MouseButton1Click:Connect(function()
		CosmicSoundService.PlayUIClick()
		local res = upgradeDronesFunction:InvokeServer()
		if res and res.Success then
			CosmicSoundService.PlayPurchaseSuccess()
			showDrawerToast(res.Message or "⬆️ Escadron amélioré !", Color3.fromRGB(0, 255, 170))
			refreshUI()
		elseif res and res.Error then
			CosmicSoundService.PlayUIError()
			showDrawerToast("⚠️ " .. res.Error, Color3.fromRGB(255, 110, 90))
		end
	end)

	local dScroll = Instance.new("ScrollingFrame")
	dScroll.Size = UDim2.new(1, 0, 1, -82)
	dScroll.Position = UDim2.new(0, 0, 0, 82)
	dScroll.BackgroundTransparency = 1
	dScroll.ScrollBarThickness = 6
	dScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	dScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
	dScroll.Parent = dronesPage

	local dPad = Instance.new("UIPadding")
	dPad.PaddingRight = UDim.new(0, 6)
	dPad.PaddingBottom = UDim.new(0, 8)
	dPad.Parent = dScroll

	local dGrid = Instance.new("UIGridLayout")
	dGrid.CellSize = UDim2.new(0.488, 0, 0, 82)
	dGrid.CellPadding = UDim2.new(0.02, 0, 0, 8)
	dGrid.SortOrder = Enum.SortOrder.LayoutOrder
	dGrid.Parent = dScroll

	for _, tDef in ipairs(MiningConfig.GetDroneTiers()) do
		local card = CosmicUIJuice.CreateCandyBanner(dScroll, UDim2.new(0, 100, 0, 82), nil, (tDef.Tier % 2 == 1) and "Indigo" or "Blue", nil, nil, 12, 2.6)
		card.LayoutOrder = tDef.Tier

		local cTitle = Instance.new("TextLabel")
		cTitle.Size = UDim2.new(1, -148, 0, 22)
		cTitle.Position = UDim2.new(0, 10, 0, 6)
		cTitle.BackgroundTransparency = 1
		cTitle.Font = Enum.Font.Bangers
		cTitle.Text = string.format("%s • %s", tDef.Code, tDef.Name)
		cTitle.TextColor3 = tDef.Color
		cTitle.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
		cTitle.TextStrokeTransparency = 0.1
		cTitle.TextSize = 20
		cTitle.TextXAlignment = Enum.TextXAlignment.Left
		cTitle.TextTruncate = Enum.TextTruncate.AtEnd
		cTitle.ZIndex = 3
		cTitle.Parent = card

		local cStats = Instance.new("TextLabel")
		cStats.Size = UDim2.new(1, -148, 0, 18)
		cStats.Position = UDim2.new(0, 10, 0, 30)
		cStats.BackgroundTransparency = 1
		cStats.Font = Enum.Font.FredokaOne
		cStats.Text = string.format("🤖 %d Drone(s) • ⚡ %s DPS base", tDef.DroneCount, NumberFormatter.Format(tDef.BaseDPS))
		cStats.TextColor3 = Color3.fromRGB(255, 255, 255)
		cStats.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
		cStats.TextStrokeTransparency = 0.2
		cStats.TextSize = 16
		cStats.TextXAlignment = Enum.TextXAlignment.Left
		cStats.ZIndex = 3
		cStats.Parent = card

		local cReq = Instance.new("TextLabel")
		cReq.Size = UDim2.new(1, -148, 0, 18)
		cReq.Position = UDim2.new(0, 10, 0, 52)
		cReq.BackgroundTransparency = 1
		cReq.Font = Enum.Font.FredokaOne
		cReq.Text = (tDef.Tier == 1) and "Débloqué au départ" or string.format("Requis : Cond. %d ou Dim. %d", tDef.UnlockCondenser, tDef.UnlockDimension)
		cReq.TextColor3 = Color3.fromRGB(255, 235, 140)
		cReq.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
		cReq.TextStrokeTransparency = 0.2
		cReq.TextSize = 14
		cReq.TextXAlignment = Enum.TextXAlignment.Left
		cReq.ZIndex = 3
		cReq.Parent = card

		local actionBtn = Instance.new("TextButton")
		actionBtn.Size = UDim2.new(0, 128, 0, 48)
		actionBtn.Position = UDim2.new(1, -136, 0.5, -24)
		actionBtn.Font = Enum.Font.Bangers
		actionBtn.Text = "ÉQUIPER"
		actionBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
		actionBtn.TextSize = 18
		actionBtn.TextScaled = true
		actionBtn.ZIndex = 4
		actionBtn.Parent = card
		CosmicUIJuice.StyleCandyButton(actionBtn, "Buy", nil, nil, 10, 2.4)
		local tc = Instance.new("UITextSizeConstraint")
		tc.MaxTextSize = 20
		tc.MinTextSize = 12
		tc.Parent = actionBtn

		actionBtn.MouseButton1Click:Connect(function()
			CosmicSoundService.PlayUIClick()
			local res = buyOrEquipDroneFunction:InvokeServer(tDef.Tier)
			if res and res.Success then
				CosmicSoundService.PlayPurchaseSuccess()
				showDrawerToast(res.Message or "🤖 Drone mis à jour !", Color3.fromRGB(0, 255, 170))
				refreshUI()
			elseif res and res.Error then
				CosmicSoundService.PlayUIError()
				showDrawerToast("⚠️ " .. res.Error, Color3.fromRGB(255, 110, 90))
			end
		end)

		dronesUI.Cards[tDef.Tier] = { Btn = actionBtn, Def = tDef }
	end
end

-- PAGE 4: FORGE À MUTATIONS (FUSION 5 VERS 1)
local forgePage = Instance.new("Frame")
forgePage.Name = "ForgePage"
forgePage.Size = UDim2.new(1, 0, 1, 0)
forgePage.BackgroundTransparency = 1
forgePage.Visible = false
forgePage.Parent = pagesContainer

local forgeHeader = Instance.new("TextLabel")
do
	forgeHeader.Size = UDim2.new(1, 0, 0, 28)
	forgeHeader.Position = UDim2.new(0, 0, 0, 0)
	forgeHeader.BackgroundTransparency = 1
	forgeHeader.Font = Enum.Font.Bangers
	forgeHeader.Text = "🔥 FORGE QUANTIQUE : FUSIONNEZ 5 DOUBLONS (+ COÛT SCRAP) POUR CRÉER LA MUTATION SUPÉRIEURE & PURETÉ 95%+ !"
	forgeHeader.TextColor3 = Color3.fromRGB(255, 170, 0)
	forgeHeader.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
	forgeHeader.TextStrokeTransparency = 0.15
	forgeHeader.TextSize = 22
	forgeHeader.TextScaled = true
	forgeHeader.TextXAlignment = Enum.TextXAlignment.Left
	forgeHeader.Parent = forgePage
	local fTc = Instance.new("UITextSizeConstraint")
	fTc.MaxTextSize = 22
	fTc.MinTextSize = 10
	fTc.Parent = forgeHeader
end

local forgeScroll = Instance.new("ScrollingFrame")
forgeScroll.Name = "ForgeScroll"
forgeScroll.Size = UDim2.new(1, 0, 1, -30)
forgeScroll.Position = UDim2.new(0, 0, 0, 28)
forgeScroll.BackgroundTransparency = 1
forgeScroll.ScrollBarThickness = 6
forgeScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
forgeScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
forgeScroll.Parent = forgePage

local forgePad = Instance.new("UIPadding")
forgePad.PaddingBottom = UDim.new(0, 12)
forgePad.PaddingRight = UDim.new(0, 8)
forgePad.Parent = forgeScroll

local forgeGrid = Instance.new("UIGridLayout")
forgeGrid.CellSize = UDim2.new(0.485, 0, 0, 78)
forgeGrid.CellPadding = UDim2.new(0.02, 0, 0, 10)
forgeGrid.Parent = forgeScroll

-- PAGE 5: BOUTIQUE ROBUX HD A 4 SOUS-ONGLETS (ShopUIBuilder)
local shopUiHandle = ShopUIBuilder.Build({
	PagesContainer = pagesContainer,
	ApplyComicStyle = applyComicStyle,
	CosmicSoundService = CosmicSoundService,
	MonetizationConfig = MonetizationConfig,
	ShowToast = showDrawerToast,
	RefreshUI = function() refreshUI() end,
	SetDrawerOpen = function(open: boolean)
		if setDrawerOpen then setDrawerOpen(open) end
	end,
	GetCurrentData = function() return currentData end,
	ShopTickerRefs = shopTickerRefs,
	Remotes = {
		PromptMonetization = promptMonetizationFunction,
		StartInGameTrial = startInGameTrialFunction,
		ClaimForeverPack = claimForeverPackFunction,
		GiftPassToPlayer = giftPassToPlayerFunction,
		TeleportZone = teleportZoneFunction,
		ClaimBattlePassReward = claimBattlePassRewardFunction,
	},
})
local shopPage = shopUiHandle.ShopPage
refreshShopPage = shopUiHandle.Refresh

-- GESTION DES ONGLETS
local function switchTab(tab: string)
	CosmicSoundService.PlayUIClick()
	currentTab = tab
	upgradesPage.Visible = (tab == "Upgrades")
	dimensionsPage.Visible = (tab == "Dimensions")
	boxesPage.Visible = (tab == "Boxes")
	blackHolesPage.Visible = (tab == "BlackHoles")
	dronesPage.Visible = (tab == "Drones")
	forgePage.Visible = (tab == "Forge")
	shopPage.Visible = (tab == "Shop")
	tabButtonsBar.Size = UDim2.new(1, -72, 0, 54)

	local tabMap: { [string]: TextButton } = {
		Upgrades = upgradesTabBtn,
		Dimensions = dimensionsTabBtn,
		Boxes = boxesTabBtn,
		BlackHoles = blackHolesTabBtn,
		Drones = dronesTabBtn,
		Forge = forgeTabBtn,
		Shop = shopTabBtn,
	}
	for tName, tBtn in pairs(tabMap) do
		local isActive = (tab == tName)
		local bStroke = tBtn:FindFirstChild("CandyComicBorder") :: UIStroke?
		if bStroke then
			bStroke.Color = isActive and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(0, 0, 0)
			bStroke.Thickness = isActive and 3.6 or 2.8
		end
		tBtn.TextColor3 = isActive and Color3.fromRGB(255, 250, 150) or Color3.fromRGB(255, 255, 255)
	end

	if tab == "Upgrades" then
		CosmicUIJuice.AnimateTabSlide(upgradesPage)
	elseif tab == "Dimensions" then
		userSelectedDim = false
		CosmicUIJuice.AnimateTabSlide(dimensionsPage)
		if dimensionsUI.ScrollToDimension then
			local nextTarget = math.min(maxDimCount, (currentData.Dimension or 1) + 1)
			selectedDimId = nextTarget
			task.defer(function()
				dimensionsUI.ScrollToDimension(nextTarget, false)
			end)
		end
	elseif tab == "Boxes" then
		CosmicUIJuice.AnimateTabSlide(boxesPage)
	elseif tab == "BlackHoles" then
		CosmicUIJuice.AnimateTabSlide(blackHolesPage)
	elseif tab == "Drones" then
		CosmicUIJuice.AnimateTabSlide(dronesPage)
	elseif tab == "Forge" then
		CosmicUIJuice.AnimateTabSlide(forgePage)
	elseif tab == "Shop" then
		CosmicUIJuice.AnimateTabSlide(shopPage)
		visitShopEvent:FireServer()
	end

	if tab == "Forge" or tab == "Shop" or tab == "Drones" or tab == "Dimensions" then
		refreshUI()
	end
	if updateTutorialHighlight then
		updateTutorialHighlight()
	end
end

upgradesTabBtn.MouseButton1Click:Connect(function() switchTab("Upgrades") end)
dimensionsTabBtn.MouseButton1Click:Connect(function() switchTab("Dimensions") end)
boxesTabBtn.MouseButton1Click:Connect(function() switchTab("Boxes") end)
blackHolesTabBtn.MouseButton1Click:Connect(function() switchTab("BlackHoles") end)
dronesTabBtn.MouseButton1Click:Connect(function() switchTab("Drones") end)
forgeTabBtn.MouseButton1Click:Connect(function() switchTab("Forge") end)
shopTabBtn.MouseButton1Click:Connect(function() switchTab("Shop") end)

openShopFromHud = function()
	if isDrawerOpen and currentTab == "Shop" then
		if setDrawerOpen then setDrawerOpen(false) end
	else
		if setDrawerOpen then setDrawerOpen(true) end
		switchTab("Shop")
	end
end

-- Onboarding 15s : ouvrir par défaut sur 📦 COFFRES et masquer Drones/Forge tant que non débloqués
do
	currentTab = "Boxes"
	upgradesPage.Visible = false
	boxesPage.Visible = true
	local upgBorder = upgradesTabBtn:FindFirstChild("CandyComicBorder") :: UIStroke?
	if upgBorder then upgBorder.Color = Color3.fromRGB(0, 0, 0); upgBorder.Thickness = 2.8 end
	local boxBorder = boxesTabBtn:FindFirstChild("CandyComicBorder") :: UIStroke?
	if boxBorder then boxBorder.Color = Color3.fromRGB(255, 255, 255); boxBorder.Thickness = 3.6 end
	boxesTabBtn.TextColor3 = Color3.fromRGB(255, 250, 150)
	dronesTabBtn.Visible = false
	forgeTabBtn.Visible = false
	local initWidth = (1.0 - 4 * 0.007) / 5
	local initSize = UDim2.new(initWidth, 0, 1, 0)
	upgradesTabBtn.Size = initSize
	dimensionsTabBtn.Size = initSize
	boxesTabBtn.Size = initSize
	blackHolesTabBtn.Size = initSize
	dronesTabBtn.Size = initSize
	forgeTabBtn.Size = initSize
	shopTabBtn.Size = initSize
end

local lastSlotsKey = ""
local lastVaultKey = ""
local lastForgeKey = ""
local forgeHighlightBtn: TextButton? = nil
local forgeHighlightCanMerge = false

local function getEquippedSlot(uid: string): number?
	if not currentData or not currentData.EquippedUids then return nil end
	for s = 1, 8 do
		local u = currentData.EquippedUids[s] or currentData.EquippedUids[tostring(s)]
		if u == uid then
			return s
		end
	end
	return nil
end
vaultUI.GetEquippedSlot = getEquippedSlot

vaultUI.GetExpChamber = function(uid: string): number?
	if not currentData or not currentData.ActiveExpeditions then return nil end
	for key, exp in pairs(currentData.ActiveExpeditions) do
		if typeof(exp) == "table" and typeof(exp.BlackHoleUids) == "table" then
			for _, u in ipairs(exp.BlackHoleUids) do
				if u == uid then
					return tonumber(exp.ChamberId) or tonumber(key) or 1
				end
			end
		end
	end
	return nil
end

local function getEquippedCount(): number
	local count = 0
	if not currentData or not currentData.EquippedUids then return 0 end
	for s = 1, 8 do
		local u = currentData.EquippedUids[s] or currentData.EquippedUids[tostring(s)]
		if u and u ~= "" then
			count += 1
		end
	end
	return count
end
vaultUI.GetEquippedCount = getEquippedCount

local function getSlotsKey(): string
	local maxSlots = currentData.MaxEquippedSlots or 1
	local parts = { tostring(maxSlots) }
	for slotIdx = 1, 8 do
		local u = (currentData.EquippedUids and (currentData.EquippedUids[slotIdx] or currentData.EquippedUids[tostring(slotIdx)])) or ""
		table.insert(parts, u)
	end
	return table.concat(parts, ":")
end

local function getVaultKey(): string
	local maxSlots = currentData.MaxEquippedSlots or 1
	local eqCount = getEquippedCount()
	local parts = {
		vaultCurrentFilter,
		vaultCurrentSort,
		tostring(eqCount),
		tostring(maxSlots),
		tostring(#(currentData.Inventory or {})),
	}
	for _, it in ipairs(currentData.Inventory or {}) do
		local s = getEquippedSlot(it.Uid) or 0
		local expCh = (vaultUI.GetExpChamber and vaultUI.GetExpChamber(it.Uid)) or 0
		table.insert(parts, string.format("%s:%s:%s:%d:%d", it.Uid, it.Id, it.Mutation or "Normal", s, expCh))
	end
	return table.concat(parts, "|")
end

local function getForgeKey(): string
	local equippedSet: { [string]: boolean } = {}
	if currentData.EquippedUids then
		for s = 1, 8 do
			local u = currentData.EquippedUids[s] or currentData.EquippedUids[tostring(s)]
			if u and u ~= "" then equippedSet[u] = true end
		end
	end
	if currentData.EquippedUid and currentData.EquippedUid ~= "" then
		equippedSet[currentData.EquippedUid] = true
	end

	local duplicateCounts: { [string]: number } = {}
	for _, item in ipairs(currentData.Inventory or {}) do
		if not equippedSet[item.Uid] and not (vaultUI.GetExpChamber and vaultUI.GetExpChamber(item.Uid)) then
			local key = item.Id .. "_" .. (item.Mutation or "Normal")
			duplicateCounts[key] = (duplicateCounts[key] or 0) + 1
		end
	end
	local parts = {}
	for k, v in pairs(duplicateCounts) do
		table.insert(parts, k .. "=" .. tostring(v))
	end
	table.sort(parts)
	return table.concat(parts, ";")
end

vaultUI.GetWeakestSlot = function(): number
	local maxSlots = currentData.MaxEquippedSlots or 1
	local equippedUids = currentData.EquippedUids or {}
	local playerDim = currentData.Dimension or 1
	local invByUid: { [string]: any } = {}
	for _, it in ipairs(currentData.Inventory or {}) do
		invByUid[it.Uid] = it
	end
	local weakestSlot = 1
	local lowestGpm = math.huge
	for slotIdx = 1, maxSlots do
		local u = equippedUids[slotIdx] or equippedUids[tostring(slotIdx)]
		local it = (u and u ~= "") and invByUid[u] or nil
		if not it then
			return slotIdx
		end
		local bh = BlackHolesConfig.GetBlackHoleById(it.Id)
		local originDim = 1
		if bh then
			if bh.OriginBoxId then
				originDim = tonumber(string.match(bh.OriginBoxId, "%d+")) or 1
			else
				originDim = math.clamp(math.ceil((bh.Tier or 1) / 3), 1, 15)
			end
		end
		local _, effGpm = BlackHolesConfig.CalculateBlackHoleGPM(it, currentData)
		local resGravity = DimensionsConfig.GetResistantGravityMultiplier(playerDim, originDim)
		local gpm = effGpm * resGravity
		if gpm < lowestGpm then
			lowestGpm = gpm
			weakestSlot = slotIdx
		end
	end
	return weakestSlot
end

vaultUI.CountSellableDuplicates = function(): number
	local equippedSet: { [string]: boolean } = {}
	if currentData.EquippedUids then
		for s = 1, 8 do
			local u = currentData.EquippedUids[s] or currentData.EquippedUids[tostring(s)]
			if u and u ~= "" then equippedSet[u] = true end
		end
	end
	if currentData.EquippedUid and currentData.EquippedUid ~= "" then
		equippedSet[currentData.EquippedUid] = true
	end
	local keptCounts: { [string]: number } = {}
	local unequipped = {}
	for _, item in ipairs(currentData.Inventory or {}) do
		local isExp = (vaultUI.GetExpChamber and vaultUI.GetExpChamber(item.Uid) ~= nil)
		if equippedSet[item.Uid] or isExp then
			local key = item.Id .. "_" .. (item.Mutation or "Normal")
			keptCounts[key] = (keptCounts[key] or 0) + 1
		else
			table.insert(unequipped, item)
		end
	end
	local dupCount = 0
	for _, item in ipairs(unequipped) do
		local key = item.Id .. "_" .. (item.Mutation or "Normal")
		local cur = keptCounts[key] or 0
		if cur < 1 then
			keptCounts[key] = cur + 1
		else
			dupCount += 1
		end
	end
	return dupCount
end

local renderVault: () -> ()

local function renderSlots()
	for _, child in ipairs(slotsList:GetChildren()) do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end

	local maxSlots = currentData.MaxEquippedSlots or 1
	local equippedUids = currentData.EquippedUids or {}
	local canQuickPlace = (selectedVaultUid ~= nil)
		and (getEquippedSlot(selectedVaultUid) == nil)
		and not (vaultUI.GetExpChamber and vaultUI.GetExpChamber(selectedVaultUid))

	for slotIdx = 1, 8 do
		local sBox = Instance.new("Frame")
		sBox.Name = "SlotBox_" .. slotIdx
		sBox.LayoutOrder = slotIdx
		sBox.Parent = slotsList

		if slotIdx <= maxSlots then
			local eqUid = equippedUids[slotIdx] or equippedUids[tostring(slotIdx)]
			if eqUid and eqUid ~= "" then
				local foundItem = nil
				for _, it in ipairs(currentData.Inventory or {}) do
					if it.Uid == eqUid then foundItem = it; break end
				end
				local bhDef = foundItem and BlackHolesConfig.GetBlackHoleById(foundItem.Id)
				local mutStyle = MutationsModule.GetThemedStyle(foundItem and foundItem.Mutation)

				sBox.BackgroundColor3 = (foundItem and foundItem.Mutation ~= "Normal") and mutStyle.CardBackgroundColor or Color3.fromRGB(32, 16, 50)
				applyComicStyle(sBox, 6, 2)
				local stroke = sBox:FindFirstChildOfClass("UIStroke")
				if stroke then
					if foundItem and foundItem.Mutation ~= "Normal" then
						stroke.Color = mutStyle.StrokeColor
					elseif bhDef then
						stroke.Color = bhDef.RarityColor
					end
				end

				local slotLvl = (currentData.BaySlotLevels and (currentData.BaySlotLevels[tostring(slotIdx)] or currentData.BaySlotLevels[slotIdx])) or 0
				local slotStar = (slotLvl >= 2 and "★★") or (slotLvl == 1 and "★") or ""
				local slotGpm = foundItem and select(1, BlackHolesConfig.CalculateBlackHoleGPM(foundItem, currentData)) or 0

				local sGlow = Instance.new("Frame")
				sGlow.Size = UDim2.new(0, 44, 0, 44)
				sGlow.Position = UDim2.new(0, 4, 0.5, -22)
				sGlow.BackgroundColor3 = (foundItem and foundItem.Mutation ~= "Normal" and mutStyle.PrimaryColor) or (bhDef and (bhDef.AccretionColor or bhDef.RarityColor)) or Color3.fromRGB(160, 200, 255)
				sGlow.BackgroundTransparency = 0.62
				sGlow.Parent = sBox
				Instance.new("UICorner", sGlow).CornerRadius = UDim.new(1, 0)

				local sIcon = Instance.new("ImageLabel")
				sIcon.Size = UDim2.new(0, 44, 0, 44)
				sIcon.Position = UDim2.new(0, 4, 0.5, -22)
				sIcon.BackgroundTransparency = 1
				sIcon.ScaleType = Enum.ScaleType.Fit
				sIcon.Image = foundItem and CosmicUIJuice.GetBlackHoleIcon(foundItem.Id) or ""
				sIcon.Parent = sBox

				local sLabel = Instance.new("TextLabel")
				sLabel.Size = UDim2.new(1, -54, 1, 0)
				sLabel.Position = UDim2.new(0, 50, 0, 0)
				sLabel.BackgroundTransparency = 1
				sLabel.Font = Enum.Font.FredokaOne
				sLabel.Text = string.format("S%d%s\n+%s/m", slotIdx, slotStar, NumberFormatter.Format(slotGpm))
				sLabel.TextColor3 = (slotLvl >= 1 and Color3.fromRGB(255, 215, 0)) or ((foundItem and foundItem.Mutation ~= "Normal") and mutStyle.PrimaryColor or (bhDef and bhDef.RarityColor or Color3.fromRGB(255, 255, 255)))
				sLabel.TextSize = 18
				sLabel.TextXAlignment = Enum.TextXAlignment.Left
				sLabel.TextTruncate = Enum.TextTruncate.AtEnd
				sLabel.Parent = sBox

				local isTouchUI = CosmicUIJuice.IsTouchDevice()
				local inspectSlotBtn = Instance.new("TextButton")
				inspectSlotBtn.Size = UDim2.new(1, isTouchUI and -98 or -28, 1, 0)
				inspectSlotBtn.BackgroundTransparency = 1
				inspectSlotBtn.Text = ""
				inspectSlotBtn.Parent = sBox
				inspectSlotBtn.MouseButton1Click:Connect(function()
					if foundItem then
						CosmicSoundService.PlayUIClick()
						selectedVaultUid = foundItem.Uid
						renderSlots()
						renderVault()
					end
				end)

				local unequipBtn = Instance.new("TextButton")
				unequipBtn.Size = isTouchUI and UDim2.new(0, 44, 0, 44) or UDim2.new(0, 24, 0, 24)
				unequipBtn.Position = isTouchUI and UDim2.new(1, -46, 0.5, -22) or UDim2.new(1, -26, 0, 2)
				unequipBtn.BackgroundColor3 = Color3.fromRGB(220, 50, 50)
				unequipBtn.Font = Enum.Font.Bangers
				unequipBtn.Text = "✖"
				unequipBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
				unequipBtn.TextSize = isTouchUI and 22 or 18
				unequipBtn.ZIndex = 3
				unequipBtn.Parent = sBox
				applyComicStyle(unequipBtn, 4, 1)

				unequipBtn.MouseButton1Click:Connect(function()
					CosmicSoundService.PlayUIClick()
					local success, msg = unequipBlackHoleFunction:InvokeServer(eqUid)
					if success then
						showDrawerToast(string.format("✖ Baie S%d déséquipée", slotIdx), Color3.fromRGB(255, 200, 120))
						refreshUI()
					else
						showDrawerToast("⚠️ " .. tostring(msg or "Erreur"), Color3.fromRGB(255, 100, 100))
					end
				end)

				if canQuickPlace then
					local quickReplaceBtn = Instance.new("TextButton")
					quickReplaceBtn.Size = isTouchUI and UDim2.new(0, 44, 0, 44) or UDim2.new(0, 24, 0, 24)
					quickReplaceBtn.Position = isTouchUI and UDim2.new(1, -94, 0.5, -22) or UDim2.new(1, -26, 1, -26)
					quickReplaceBtn.BackgroundColor3 = Color3.fromRGB(255, 175, 0)
					quickReplaceBtn.Font = Enum.Font.Bangers
					quickReplaceBtn.Text = "🔄"
					quickReplaceBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
					quickReplaceBtn.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
					quickReplaceBtn.TextStrokeTransparency = 0.2
					quickReplaceBtn.TextSize = isTouchUI and 22 or 18
					quickReplaceBtn.ZIndex = 3
					quickReplaceBtn.Parent = sBox
					applyComicStyle(quickReplaceBtn, 4, 1)

					quickReplaceBtn.MouseButton1Click:Connect(function()
						if not selectedVaultUid then return end
						CosmicSoundService.PlayUIClick()
						local ok, msg = equipBlackHoleFunction:InvokeServer(selectedVaultUid, slotIdx)
						if ok then
							CosmicSoundService.PlayPurchaseSuccess()
							showDrawerToast(string.format("🔄 Baie S%d remplacée !", slotIdx), Color3.fromRGB(0, 255, 170))
							refreshUI()
						else
							showDrawerToast("⚠️ " .. tostring(msg or "Erreur"), Color3.fromRGB(255, 100, 100))
						end
					end)
				end
			else
				sBox.BackgroundColor3 = canQuickPlace and Color3.fromRGB(32, 155, 145) or Color3.fromRGB(65, 52, 155)
				applyComicStyle(sBox, 8, canQuickPlace and 2.2 or 1.5)
				if canQuickPlace then
					local st = sBox:FindFirstChildOfClass("UIStroke")
					if st then st.Color = Color3.fromRGB(0, 255, 170) end
				end
				local sLabel = Instance.new("TextLabel")
				sLabel.Size = UDim2.new(1, 0, 1, 0)
				sLabel.BackgroundTransparency = 1
				sLabel.Font = Enum.Font.FredokaOne
				sLabel.Text = canQuickPlace and string.format("S%d\n[+ ÉQUIPER]", slotIdx) or string.format("S%d\n[--]", slotIdx)
				sLabel.TextColor3 = canQuickPlace and Color3.fromRGB(0, 255, 170) or Color3.fromRGB(140, 130, 160)
				sLabel.TextSize = 18
				sLabel.Parent = sBox

				local emptySlotBtn = Instance.new("TextButton")
				emptySlotBtn.Size = UDim2.new(1, 0, 1, 0)
				emptySlotBtn.BackgroundTransparency = 1
				emptySlotBtn.Text = ""
				emptySlotBtn.Parent = sBox
				emptySlotBtn.MouseButton1Click:Connect(function()
					CosmicSoundService.PlayUIClick()
					if canQuickPlace and selectedVaultUid then
						local ok, msg = equipBlackHoleFunction:InvokeServer(selectedVaultUid, slotIdx)
						if ok then
							CosmicSoundService.PlayPurchaseSuccess()
							showDrawerToast(string.format("⚡ Équipé en Baie S%d !", slotIdx), Color3.fromRGB(0, 255, 170))
							refreshUI()
						else
							showDrawerToast("⚠️ " .. tostring(msg or "Erreur"), Color3.fromRGB(255, 100, 100))
						end
					else
						showDrawerToast("💡 Sélectionnez un Trou Noir non équipé dans votre stock pour l'équiper ici.", Color3.fromRGB(170, 220, 255))
					end
				end)
			end
		else
			sBox.BackgroundColor3 = Color3.fromRGB(48, 38, 115)
			applyComicStyle(sBox, 8, 1.5)
			local stroke = sBox:FindFirstChildOfClass("UIStroke")
			if stroke then stroke.Color = (slotIdx >= 7) and Color3.fromRGB(140, 40, 200) or Color3.fromRGB(40, 30, 55) end

			local reqText = "🔒"
			if slotIdx == 2 then reqText = "🔒D3"
			elseif slotIdx == 3 then reqText = "🔒D5"
			elseif slotIdx == 4 then reqText = "🔒D7"
			elseif slotIdx == 5 then reqText = "🔒D10"
			elseif slotIdx == 6 then reqText = "🔒D13"
			elseif slotIdx >= 7 then reqText = "💎VIP"
			end
			local sLabel = Instance.new("TextLabel")
			sLabel.Size = UDim2.new(1, 0, 1, 0)
			sLabel.BackgroundTransparency = 1
			sLabel.Font = Enum.Font.FredokaOne
			sLabel.Text = string.format("S%d\n%s", slotIdx, reqText)
			sLabel.TextColor3 = (slotIdx >= 7) and Color3.fromRGB(200, 100, 255) or Color3.fromRGB(105, 95, 125)
			sLabel.TextSize = 18
			sLabel.Parent = sBox

			local unlockSlotBtn = Instance.new("TextButton")
			unlockSlotBtn.Size = UDim2.new(1, 0, 1, 0)
			unlockSlotBtn.BackgroundTransparency = 1
			unlockSlotBtn.Text = ""
			unlockSlotBtn.Parent = sBox
			unlockSlotBtn.MouseButton1Click:Connect(function()
				CosmicSoundService.PlayUIClick()
				local pKey = (slotIdx >= 7) and "OmegaBays" or "UnlockNextBay"
				local res = promptMonetizationFunction:InvokeServer(pKey)
				if res and res.Success then
					if res.Granted then
						CosmicSoundService.PlayPurchaseSuccess()
						showDrawerToast(res.Message or "🔓 Slot de Baie débloqué !", Color3.fromRGB(0, 255, 170))
						refreshUI()
					else
						showDrawerToast(res.Message or "🛒 Fenêtre d'achat Roblox ouverte...", Color3.fromRGB(0, 210, 255))
					end
				elseif res and res.Error then
					CosmicSoundService.PlayPurchaseFailed()
					showDrawerToast("⚠️ " .. tostring(res.Error), Color3.fromRGB(255, 110, 90))
				end
			end)
		end
	end
end

renderVault = function()
	for _, child in ipairs(vaultScroll:GetChildren()) do
		if child:IsA("GuiObject") and child.Name ~= "UIGridLayout" then
			child:Destroy()
		end
	end

	local vList = {}
	local totalStock = #(currentData.Inventory or {})
	for _, bhItem in ipairs(currentData.Inventory or {}) do
		local bhDef = BlackHolesConfig.GetBlackHoleById(bhItem.Id)
		if not bhDef then continue end
		local pass = true
		if vaultCurrentFilter == "Unequipped" then
			pass = (getEquippedSlot(bhItem.Uid) == nil)
		elseif vaultCurrentFilter == "Mutated" then
			pass = (bhItem.Mutation and bhItem.Mutation ~= "Normal")
		elseif vaultCurrentFilter == "Tier3Plus" then
			pass = (bhDef.Tier >= 3)
		end
		if pass then table.insert(vList, bhItem) end
	end

	table.sort(vList, function(a, b)
		local defA = BlackHolesConfig.GetBlackHoleById(a.Id)
		local defB = BlackHolesConfig.GetBlackHoleById(b.Id)
		local tierA = defA and defA.Tier or 1
		local tierB = defB and defB.Tier or 1
		if vaultCurrentSort == "GpmDesc" then
			local gpmA = select(1, BlackHolesConfig.CalculateBlackHoleGPM(a, currentData))
			local gpmB = select(1, BlackHolesConfig.CalculateBlackHoleGPM(b, currentData))
			if gpmA ~= gpmB then return gpmA > gpmB end
		elseif vaultCurrentSort == "TierDesc" then
			if tierA ~= tierB then return tierA > tierB end
		elseif vaultCurrentSort == "TierAsc" then
			if tierA ~= tierB then return tierA < tierB end
		elseif vaultCurrentSort == "Luck" then
			local luckA = defA and defA.ItemLuckMultiplier or 1.0
			local luckB = defB and defB.ItemLuckMultiplier or 1.0
			if luckA ~= luckB then return luckA > luckB end
		elseif vaultCurrentSort == "Speed" then
			local spdA = defA and defA.SpawnInterval or 2.0
			local spdB = defB and defB.SpawnInterval or 2.0
			if spdA ~= spdB then return spdA < spdB end
		end
		if tierA ~= tierB then return tierA > tierB end
		return tostring(a.Uid) < tostring(b.Uid)
	end)

	local eqCount = getEquippedCount()
	local maxSlots = currentData.MaxEquippedSlots or 1
	if #vList == totalStock then
		vaultHeader.Text = string.format("🕳️ STOCK DE TROUS NOIRS • %d UNITÉS (%d/%d BAIES ACTIVES)", totalStock, eqCount, maxSlots)
	else
		vaultHeader.Text = string.format("🕳️ STOCK DE TROUS NOIRS • %d/%d UNITÉS (%d/%d BAIES ACTIVES)", #vList, totalStock, eqCount, maxSlots)
	end

	local dupCount = vaultUI.CountSellableDuplicates and vaultUI.CountSellableDuplicates() or 0
	if dupCount > 0 then
		vaultRecycleDupsBtn.Text = string.format("♻️ VENDRE DOUBLONS (%d)", dupCount)
		vaultRecycleDupsBtn.BackgroundColor3 = Color3.fromRGB(255, 140, 0)
		vaultRecycleDupsBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
		vaultRecycleDupsBtn.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
		vaultRecycleDupsBtn.TextStrokeTransparency = 0.2
	else
		vaultRecycleDupsBtn.Text = "♻️ VENDRE DOUBLONS (0)"
		vaultRecycleDupsBtn.BackgroundColor3 = Color3.fromRGB(70, 55, 85)
		vaultRecycleDupsBtn.TextColor3 = Color3.fromRGB(160, 150, 180)
	end

	local selectedItem: any = nil
	for _, bhItem in ipairs(vList) do
		if bhItem.Uid == selectedVaultUid then
			selectedItem = bhItem
			break
		end
	end
	if not selectedItem and #vList > 0 then
		selectedItem = vList[1]
		selectedVaultUid = selectedItem.Uid
	end

	for orderIdx, bhItem in ipairs(vList) do
		local bhDef = BlackHolesConfig.GetBlackHoleById(bhItem.Id)
		if not bhDef then continue end
		local mutStyle = MutationsModule.GetThemedStyle(bhItem.Mutation)
		local tierTheme = BlackHolesConfig.GetTierVisualTheme(bhDef.Tier, bhDef.IsApex)
		local eqSlot = getEquippedSlot(bhItem.Uid)
		local isEquipped = (eqSlot ~= nil)
		local isInExp = (vaultUI.GetExpChamber and vaultUI.GetExpChamber(bhItem.Uid) ~= nil)
		local isSelected = (bhItem.Uid == selectedVaultUid)
		local itemBaseGpm, _ = BlackHolesConfig.CalculateBlackHoleGPM(bhItem, currentData)

		local tile = Instance.new("TextButton")
		tile.Name = "BHCard_" .. bhItem.Uid
		tile.LayoutOrder = orderIdx
		tile.Text = ""
		tile.BackgroundColor3 = (bhItem.AnomalyRank == "Z" or bhItem.HaloDore) and Color3.fromRGB(155, 105, 25)
			or (bhItem.Mutation ~= "Normal" and mutStyle.CardBackgroundColor)
			or Color3.fromRGB(68, 54, 165)
		tile.Parent = vaultScroll
		applyComicStyle(tile, 8, isSelected and 3.5 or ((isEquipped or isInExp) and 2.5 or 1.5))

		local stroke = tile:FindFirstChildOfClass("UIStroke")
		if stroke then
			if isSelected then
				stroke.Color = Color3.fromRGB(0, 255, 220)
			elseif isInExp then
				stroke.Color = Color3.fromRGB(0, 195, 255)
			elseif (bhItem.AnomalyRank == "Z" or bhItem.HaloDore) or isEquipped then
				stroke.Color = Color3.fromRGB(255, 215, 0)
			elseif bhItem.Mutation ~= "Normal" then
				stroke.Color = mutStyle.StrokeColor
			else
				stroke.Color = bhDef.RarityColor
			end
		end

		local tBadge = Instance.new("TextLabel")
		tBadge.Size = UDim2.new(0, bhDef.IsApex and 48 or 34, 0, 19)
		tBadge.Position = UDim2.new(0, 4, 0, 4)
		tBadge.BackgroundColor3 = tierTheme.BadgeColor
		tBadge.Font = Enum.Font.Bangers
		tBadge.Text = bhDef.IsApex and "APEX" or ("T" .. tostring(bhDef.Tier))
		tBadge.TextColor3 = tierTheme.BadgeTextColor
		tBadge.TextSize = 18
		tBadge.Parent = tile
		applyComicStyle(tBadge, 4, 1)

		if isEquipped then
			local eqBadge = Instance.new("TextLabel")
			eqBadge.Size = UDim2.new(0, 30, 0, 19)
			eqBadge.Position = UDim2.new(1, -34, 0, 4)
			eqBadge.BackgroundColor3 = Color3.fromRGB(255, 215, 0)
			eqBadge.Font = Enum.Font.Bangers
			eqBadge.Text = "S" .. tostring(eqSlot)
			eqBadge.TextColor3 = Color3.fromRGB(255, 255, 255)
			eqBadge.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
			eqBadge.TextStrokeTransparency = 0.2
			eqBadge.TextSize = 18
			eqBadge.Parent = tile
			applyComicStyle(eqBadge, 4, 1)
		elseif isInExp then
			local expBadge = Instance.new("TextLabel")
			expBadge.Size = UDim2.new(0, 46, 0, 19)
			expBadge.Position = UDim2.new(1, -50, 0, 4)
			expBadge.BackgroundColor3 = Color3.fromRGB(0, 195, 255)
			expBadge.Font = Enum.Font.Bangers
			expBadge.Text = "🚀 EXP"
			expBadge.TextColor3 = Color3.fromRGB(255, 255, 255)
			expBadge.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
			expBadge.TextStrokeTransparency = 0.2
			expBadge.TextSize = 16
			expBadge.Parent = tile
			applyComicStyle(expBadge, 4, 1)
		elseif bhItem.Mutation ~= "Normal" then
			local mutBadge = Instance.new("TextLabel")
			mutBadge.Size = UDim2.new(0, 30, 0, 19)
			mutBadge.Position = UDim2.new(1, -34, 0, 4)
			mutBadge.BackgroundColor3 = mutStyle.BadgeBackgroundColor
			mutBadge.Font = Enum.Font.Bangers
			mutBadge.Text = (mutStyle.Badge ~= "" and mutStyle.Badge) or "M"
			mutBadge.TextColor3 = mutStyle.BadgeTextColor
			mutBadge.TextSize = 18
			mutBadge.Parent = tile
			applyComicStyle(mutBadge, 4, 1)
		end

		local orbGlow = Instance.new("Frame")
		orbGlow.Size = UDim2.new(0, 72, 0, 72)
		orbGlow.Position = UDim2.new(0.5, -36, 0, 24)
		orbGlow.BackgroundColor3 = (bhItem.Mutation ~= "Normal" and mutStyle.PrimaryColor) or bhDef.AccretionColor or bhDef.RarityColor
		orbGlow.BackgroundTransparency = 0.65
		orbGlow.Parent = tile
		Instance.new("UICorner", orbGlow).CornerRadius = UDim.new(1, 0)

		local orbImg = Instance.new("ImageLabel")
		orbImg.Size = UDim2.new(0, 72, 0, 72)
		orbImg.Position = UDim2.new(0.5, -36, 0, 24)
		orbImg.BackgroundTransparency = 1
		orbImg.ScaleType = Enum.ScaleType.Fit
		orbImg.Image = CosmicUIJuice.GetBlackHoleIcon(bhItem.Id)
		orbImg.Parent = tile

		local cardNameLbl = Instance.new("TextLabel")
		cardNameLbl.Size = UDim2.new(1, -8, 0, 18)
		cardNameLbl.Position = UDim2.new(0, 4, 1, -38)
		cardNameLbl.BackgroundTransparency = 1
		cardNameLbl.Font = Enum.Font.FredokaOne
		cardNameLbl.Text = bhDef.Name
		cardNameLbl.TextColor3 = bhDef.RarityColor
		cardNameLbl.TextSize = 18
		cardNameLbl.TextTruncate = Enum.TextTruncate.AtEnd
		cardNameLbl.Parent = tile

		local gpmLbl = Instance.new("TextLabel")
		gpmLbl.Size = UDim2.new(1, -8, 0, 20)
		gpmLbl.Position = UDim2.new(0, 4, 1, -20)
		gpmLbl.BackgroundTransparency = 1
		gpmLbl.Font = Enum.Font.Bangers
		gpmLbl.Text = "+" .. NumberFormatter.Format(itemBaseGpm) .. "/m"
		gpmLbl.TextColor3 = tierTheme.MultiplierColor
		gpmLbl.TextSize = 20
		gpmLbl.TextTruncate = Enum.TextTruncate.AtEnd
		gpmLbl.Parent = tile

		tile.MouseButton1Click:Connect(function()
			CosmicSoundService.PlayUIClick()
			selectedVaultUid = bhItem.Uid
			renderSlots()
			renderVault()
		end)
	end

	-- Mise à jour du panneau Inspecteur (34% droite)
	if selectedItem then
		local bhDef = BlackHolesConfig.GetBlackHoleById(selectedItem.Id)
		if bhDef then
			vaultUI.EmptyLbl.Visible = false
			vaultUI.Content.Visible = true
			local mutStyle = MutationsModule.GetThemedStyle(selectedItem.Mutation)
			local tierTheme = BlackHolesConfig.GetTierVisualTheme(bhDef.Tier, bhDef.IsApex)
			local eqSlot = getEquippedSlot(selectedItem.Uid)
			local isEquipped = (eqSlot ~= nil)
			local canEquip = (eqCount < maxSlots)
			local itemBaseGpm, _ = BlackHolesConfig.CalculateBlackHoleGPM(selectedItem, currentData)
			local originDim = math.clamp(math.ceil(bhDef.Tier / 3), 1, 15)
			local roleDef = BlackHolesConfig.GetSpeciesRole(bhDef)
			local traitDef = selectedItem.Stats and BlackHolesConfig.GetQuantumTrait(selectedItem.Stats.TraitId)

			vaultUI.IconBg.BackgroundColor3 = (selectedItem.Mutation ~= "Normal" and mutStyle.PrimaryColor) or bhDef.AccretionColor
			vaultUI.IconStroke.Color = (selectedItem.Mutation ~= "Normal" and mutStyle.PrimaryColor) or bhDef.RarityColor
			vaultUI.IconImg.Image = CosmicUIJuice.GetBlackHoleIcon(selectedItem.Id)
			vaultUI.NameLbl.Text = bhDef.Name
			vaultUI.NameLbl.TextColor3 = bhDef.RarityColor
			local _, exactOddsStr = BlackHolesConfig.GetExactDropOdds(selectedItem.Id, selectedItem.Mutation, selectedItem.RolledBoxId)
			vaultUI.TierDimLbl.Text = string.format("%s • Dim %d • %s", tierTheme.BadgeText, originDim, exactOddsStr)
			vaultUI.MutLbl.Text = (selectedItem.Mutation ~= "Normal") and mutStyle.TagText or "Mutation : Standard"
			vaultUI.MutLbl.TextColor3 = (selectedItem.Mutation ~= "Normal") and mutStyle.PrimaryColor or Color3.fromRGB(170, 165, 195)
			vaultUI.RankLbl.Text = string.format("Rang %s • Pureté %.1f%%", selectedItem.AnomalyRank or "C", selectedItem.Purity or 100.0)
			vaultUI.RankLbl.TextColor3 = (selectedItem.AnomalyRank == "Z" or selectedItem.HaloDore) and Color3.fromRGB(255, 215, 0) or Color3.fromRGB(220, 210, 240)
			vaultUI.GpmLbl.Text = "+ " .. NumberFormatter.Format(itemBaseGpm) .. " Or/min"
			vaultUI.GpmLbl.TextColor3 = tierTheme.MultiplierColor
			vaultUI.TraitLbl.Text = string.format("%s%s", roleDef.Badge, traitDef and (" • " .. traitDef.Badge) or "")
			vaultUI.TraitLbl.TextColor3 = traitDef and traitDef.Color or roleDef.Color

			if vaultUI.ReplaceRow then
				for _, ch in ipairs(vaultUI.ReplaceRow:GetChildren()) do
					if ch:IsA("GuiObject") then ch:Destroy() end
				end
				vaultUI.ReplaceRow.Visible = false
			end

			if isEquipped then
				vaultUI.EquipBtn.Text = string.format("✖ DÉSÉQUIPER (S%d)", eqSlot)
				CosmicUIJuice.SetCandyButtonPalette(vaultUI.EquipBtn, "Red")
				vaultUI.EquipBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
				vaultUI.RecycleBtn.Text = "🔒 PROTÉGÉ (ÉQUIPÉ)"
				CosmicUIJuice.SetCandyButtonPalette(vaultUI.RecycleBtn, "Slate")
				vaultUI.RecycleBtn.TextColor3 = Color3.fromRGB(220, 215, 240)
			elseif vaultUI.GetExpChamber and vaultUI.GetExpChamber(selectedItem.Uid) then
				vaultUI.EquipBtn.Text = "🚀 EN EXPÉDITION"
				CosmicUIJuice.SetCandyButtonPalette(vaultUI.EquipBtn, "Indigo")
				vaultUI.EquipBtn.TextColor3 = Color3.fromRGB(160, 235, 255)
				vaultUI.RecycleBtn.Text = "🚀 EN EXPÉDITION (PROTÉGÉ)"
				CosmicUIJuice.SetCandyButtonPalette(vaultUI.RecycleBtn, "Indigo")
				vaultUI.RecycleBtn.TextColor3 = Color3.fromRGB(160, 235, 255)
			else
				if canEquip then
					vaultUI.EquipBtn.Text = "⚡ ÉQUIPER"
					CosmicUIJuice.SetCandyButtonPalette(vaultUI.EquipBtn, "Buy")
					vaultUI.EquipBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
				elseif maxSlots == 1 then
					vaultUI.EquipBtn.Text = "🔄 REMPLACER BAIE S1"
					CosmicUIJuice.SetCandyButtonPalette(vaultUI.EquipBtn, "Orange")
					vaultUI.EquipBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
				else
					local weakestSlot = vaultUI.GetWeakestSlot and vaultUI.GetWeakestSlot() or 1
					vaultUI.EquipBtn.Text = string.format("🔄 REMPLACER S%d (PLUS FAIBLE)", weakestSlot)
					CosmicUIJuice.SetCandyButtonPalette(vaultUI.EquipBtn, "Orange")
					vaultUI.EquipBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
					if vaultUI.ReplaceRow then
						local rows = math.max(1, math.ceil(maxSlots / 4))
						vaultUI.ReplaceRow.Size = UDim2.new(1, 0, 0, rows * 32)
						vaultUI.ReplaceRow.Visible = true
						for s = 1, maxSlots do
							local sBtn = Instance.new("TextButton")
							sBtn.LayoutOrder = s
							sBtn.BackgroundColor3 = (s == weakestSlot) and Color3.fromRGB(255, 175, 0) or Color3.fromRGB(55, 35, 85)
							sBtn.Font = Enum.Font.Bangers
							sBtn.Text = "🔄 S" .. s
							sBtn.TextColor3 = (s == weakestSlot) and Color3.fromRGB(0, 0, 0) or Color3.fromRGB(255, 255, 255)
							sBtn.TextSize = 18
							sBtn.Parent = vaultUI.ReplaceRow
							applyComicStyle(sBtn, 5, 1.5)
							sBtn.MouseButton1Click:Connect(function()
								CosmicSoundService.PlayUIClick()
								local ok, msg = equipBlackHoleFunction:InvokeServer(selectedItem.Uid, s)
								if ok then
									CosmicSoundService.PlayPurchaseSuccess()
									showDrawerToast(string.format("🔄 Baie S%d remplacée !", s), Color3.fromRGB(0, 255, 170))
									refreshUI()
								else
									showDrawerToast("⚠️ " .. tostring(msg or "Erreur"), Color3.fromRGB(255, 100, 100))
								end
							end)
						end
					end
				end
				vaultUI.RecycleBtn.Text = "♻️ RECYCLER"
				vaultUI.RecycleBtn.BackgroundColor3 = Color3.fromRGB(235, 65, 65)
				vaultUI.RecycleBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
			end

			local hasTokens = (currentData.AntimatterTokens or 0) >= 10
			vaultUI.RerollBtn.BackgroundColor3 = hasTokens and Color3.fromRGB(140, 60, 255) or Color3.fromRGB(55, 45, 70)
			vaultUI.RerollBtn.TextColor3 = hasTokens and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(150, 140, 170)
		end
	else
		vaultUI.EmptyLbl.Visible = true
		vaultUI.Content.Visible = false
	end
end

local function renderForge()
	forgeHighlightBtn = nil
	forgeHighlightCanMerge = false
	for _, child in ipairs(forgeScroll:GetChildren()) do
		if child:IsA("GuiObject") and child.Name ~= "UIGridLayout" then
			child:Destroy()
		end
	end

	local equippedSet: { [string]: boolean } = {}
	if currentData.EquippedUids then
		for s = 1, 8 do
			local u = currentData.EquippedUids[s] or currentData.EquippedUids[tostring(s)]
			if u and u ~= "" then equippedSet[u] = true end
		end
	end
	if currentData.EquippedUid and currentData.EquippedUid ~= "" then
		equippedSet[currentData.EquippedUid] = true
	end

	local duplicateCounts: { [string]: { BhId: string, Mutation: string, Count: number } } = {}
	for _, item in ipairs(currentData.Inventory or {}) do
		if not equippedSet[item.Uid] and not (vaultUI.GetExpChamber and vaultUI.GetExpChamber(item.Uid)) then
			local key = item.Id .. "_" .. (item.Mutation or "Normal")
			if not duplicateCounts[key] then
				duplicateCounts[key] = { BhId = item.Id, Mutation = item.Mutation or "Normal", Count = 0 }
			end
			duplicateCounts[key].Count += 1
		end
	end

	local forgeItemsList = {}
	for _, info in pairs(duplicateCounts) do
		local nextMut = MutationsModule.GetNextMutation(info.Mutation)
		if nextMut then
			table.insert(forgeItemsList, info)
		end
	end

	table.sort(forgeItemsList, function(a, b)
		local defA = BlackHolesConfig.GetBlackHoleById(a.BhId)
		local defB = BlackHolesConfig.GetBlackHoleById(b.BhId)
		return (defA and defA.Tier or 1) > (defB and defB.Tier or 1)
	end)

	for _, info in ipairs(forgeItemsList) do
		local bhDef = BlackHolesConfig.GetBlackHoleById(info.BhId)
		if not bhDef then continue end
		local curMut = MutationsModule.GetMutationById(info.Mutation) or MutationsModule.GetMutationById("Normal")
		local nextMut = MutationsModule.GetNextMutation(info.Mutation)
		local nextMutDef = nextMut and MutationsModule.GetMutationById(nextMut)
		local scrapCost = (bhDef.ScrapValue or 12) * 3
		if currentData and currentData.ClaimedMilestones and (currentData.ClaimedMilestones[30] == true or currentData.ClaimedMilestones["30"] == true) then
			scrapCost = math.floor(scrapCost * 0.90)
		end
		local canMerge = (info.Count >= 5) and (currentData.Credits >= scrapCost)

		local fCard = CosmicUIJuice.CreateCandyBanner(forgeScroll, UDim2.new(0, 100, 0, 78), nil, canMerge and "Orange" or "Indigo", nil, nil, 12, canMerge and 3.0 or 2.2)
		fCard.Name = "ForgeCard_" .. info.BhId .. "_" .. info.Mutation

		local fGlow = Instance.new("Frame")
		fGlow.Size = UDim2.new(0, 44, 0, 44)
		fGlow.Position = UDim2.new(0, 5, 0, 12)
		fGlow.BackgroundColor3 = bhDef.AccretionColor or bhDef.RarityColor
		fGlow.BackgroundTransparency = 0.55
		fGlow.ZIndex = 3
		fGlow.Parent = fCard
		Instance.new("UICorner", fGlow).CornerRadius = UDim.new(1, 0)

		local fIcon = Instance.new("ImageLabel")
		fIcon.Name = "ForgeIcon"
		fIcon.Size = UDim2.new(0, 44, 0, 44)
		fIcon.Position = UDim2.new(0, 5, 0, 12)
		fIcon.BackgroundTransparency = 1
		fIcon.ScaleType = Enum.ScaleType.Fit
		fIcon.Image = CosmicUIJuice.GetBlackHoleIcon(info.BhId)
		fIcon.ZIndex = 4
		fIcon.Parent = fCard

		local fTitle = Instance.new("TextLabel")
		fTitle.Size = UDim2.new(1, -142, 0, 20)
		fTitle.Position = UDim2.new(0, 54, 0, 6)
		fTitle.BackgroundTransparency = 1
		fTitle.Font = Enum.Font.Bangers
		fTitle.Text = string.format("%s [%s]", bhDef.Name, curMut.Name)
		fTitle.TextColor3 = bhDef.RarityColor
		fTitle.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
		fTitle.TextStrokeTransparency = 0.1
		fTitle.TextSize = 18
		fTitle.TextXAlignment = Enum.TextXAlignment.Left
		fTitle.TextTruncate = Enum.TextTruncate.AtEnd
		fTitle.ZIndex = 3
		fTitle.Parent = fCard

		local fNext = Instance.new("TextLabel")
		fNext.Size = UDim2.new(1, -142, 0, 18)
		fNext.Position = UDim2.new(0, 54, 0, 26)
		fNext.BackgroundTransparency = 1
		fNext.Font = Enum.Font.FredokaOne
		fNext.Text = string.format("➜ %s", nextMutDef and nextMutDef.Name or "???")
		fNext.TextColor3 = Color3.fromRGB(255, 235, 110)
		fNext.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
		fNext.TextStrokeTransparency = 0.15
		fNext.TextSize = 16
		fNext.TextXAlignment = Enum.TextXAlignment.Left
		fNext.ZIndex = 3
		fNext.Parent = fCard

		local fProgress = Instance.new("TextLabel")
		fProgress.Size = UDim2.new(1, -142, 0, 16)
		fProgress.Position = UDim2.new(0, 54, 0, 46)
		fProgress.BackgroundTransparency = 1
		fProgress.Font = Enum.Font.FredokaOne
		fProgress.Text = string.format("Doublons: %d/5 • Coût: $%s", info.Count, NumberFormatter.Format(scrapCost))
		fProgress.TextColor3 = canMerge and Color3.fromRGB(165, 255, 185) or Color3.fromRGB(235, 235, 255)
		fProgress.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
		fProgress.TextStrokeTransparency = 0.2
		fProgress.TextSize = 14
		fProgress.TextXAlignment = Enum.TextXAlignment.Left
		fProgress.ZIndex = 3
		fProgress.Parent = fCard

		local fMergeBtn = Instance.new("TextButton")
		fMergeBtn.Size = UDim2.new(0, 88, 0, 38)
		fMergeBtn.Position = UDim2.new(1, -94, 0.5, -19)
		fMergeBtn.Font = Enum.Font.Bangers
		fMergeBtn.Text = canMerge and "🔥 FUSION" or (info.Count < 5 and "5 REQUIS" or "$ MANQUANT")
		fMergeBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
		fMergeBtn.TextSize = 16
		fMergeBtn.ZIndex = 4
		fMergeBtn.Parent = fCard
		CosmicUIJuice.StyleCandyButton(fMergeBtn, canMerge and "Buy" or "Slate", nil, nil, 8, 2.2)
		if (canMerge and not forgeHighlightCanMerge) or not forgeHighlightBtn then
			forgeHighlightBtn = fMergeBtn
			forgeHighlightCanMerge = canMerge
		end

		fMergeBtn.MouseButton1Click:Connect(function()
			if not canMerge then return end
			CosmicSoundService.PlayUIClick()
			local success, msg = forgeMutationFunction:InvokeServer(info.BhId, info.Mutation)
			if success then
				CosmicSoundService.PlayPurchaseSuccess()
			end
		end)
	end
	if currentTab == "Forge" and updateTutorialHighlight then
		updateTutorialHighlight()
	end
end

-- HUD ACTIONS RAPIDES CRISTAUX, AUTO-RAMASSEUR, INTENSIFICATION & AUTO-ROLL (HAUT-CENTRE — GLOSSY CANDY)
local isTouchHUD = CosmicUIJuice.IsTouchDevice()
local crystalOpenBtnH = isTouchHUD and 44 or 38
local crystalBtnH = crystalOpenBtnH
local crystalHudPanelH = crystalOpenBtnH

local crystalHudPanel = Instance.new("Frame")
crystalHudPanel.Name = "CrystalHudPanel"
crystalHudPanel.Size = UDim2.new(0, 520, 0, crystalHudPanelH)
crystalHudPanel.Position = UDim2.new(0.5, -260, 0, 8)
crystalHudPanel.BackgroundTransparency = 1
crystalHudPanel.ZIndex = 8
crystalHudPanel.Parent = screenGui

local function addHudBtnTextConstraint(btn: TextButton, maxSz: number)
	btn.TextScaled = true
	local tc = Instance.new("UITextSizeConstraint")
	tc.MaxTextSize = maxSz
	tc.MinTextSize = 9
	tc.Parent = btn
end

local quickOpenPackHudBtn = Instance.new("TextButton")
quickOpenPackHudBtn.Name = "QuickOpenPackHUDButton"
quickOpenPackHudBtn.Size = UDim2.new(0.48, 0, 0, crystalOpenBtnH)
quickOpenPackHudBtn.Position = UDim2.new(0, 0, 0, 0)
quickOpenPackHudBtn.Font = Enum.Font.Bangers
quickOpenPackHudBtn.Text = "OUVRIR!"
quickOpenPackHudBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
quickOpenPackHudBtn.TextSize = 22
quickOpenPackHudBtn.ZIndex = 10
quickOpenPackHudBtn.Parent = crystalHudPanel
CosmicUIJuice.StyleCandyButton(quickOpenPackHudBtn, "Green", nil, nil, 14, 3.0)
addHudBtnTextConstraint(quickOpenPackHudBtn, 22)

local function getActiveDimensionBoxId(): string
	if userSelectedBox and selectedBoxId and boxCards[selectedBoxId] then
		return selectedBoxId
	end
	local curDim = math.clamp(currentData.Dimension or 1, 1, 15)
	local ordered = BlackHolesConfig.GetOrderedBoxKeys()
	return ordered[curDim] or ordered[1] or "C1_Scrap"
end

quickOpenPackHudBtn.MouseButton1Click:Connect(function()
	local bId = getActiveDimensionBoxId()
	local card = boxCards[bId]
	if card and card.TriggerRoll then
		card.TriggerRoll(1)
	end
end)

local autoRollHudBtn = Instance.new("TextButton")
autoRollHudBtn.Name = "AfkFarmHUDButton"
autoRollHudBtn.Size = UDim2.new(0.48, 0, 0, crystalBtnH)
autoRollHudBtn.Position = UDim2.new(0.52, 0, 0, 0)
autoRollHudBtn.Font = Enum.Font.Bangers
autoRollHudBtn.Text = string.format("AFK FARM • %d R$", MonetizationConfig.GetCachedRobuxPrice("AFKFactoryBundle"))
autoRollHudBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
autoRollHudBtn.TextSize = 20
autoRollHudBtn.ZIndex = 10
autoRollHudBtn.Parent = crystalHudPanel
CosmicUIJuice.StyleCandyButton(autoRollHudBtn, "Violet", nil, nil, 14, 3.0)
addHudBtnTextConstraint(autoRollHudBtn, 20)

autoRollHudBtn.MouseButton1Click:Connect(function()
	CosmicSoundService.PlayUIClick()
	local passes = currentData.OwnedPasses or {}
	local trials = currentData.TrialPasses or {}
	if not (passes.FastAutoRoll or trials.FastAutoRoll) then
		local res = promptMonetizationFunction:InvokeServer("AFKFactoryBundle")
		if res and res.Success then
			if res.Granted then
				CosmicSoundService.PlayPurchaseSuccess()
				isAutoRolling = true
				isTurboMode = true
				showDrawerToast(res.Message or "🤖 AFK Farm activé !", Color3.fromRGB(0, 255, 170))
				refreshUI()
			else
				showDrawerToast(res.Message or "🛒 Fenêtre d'achat Roblox ouverte...", Color3.fromRGB(0, 210, 255))
			end
		elseif res and res.Error then
			CosmicSoundService.PlayPurchaseFailed()
			showDrawerToast("⚠️ " .. tostring(res.Error), Color3.fromRGB(255, 110, 90))
		end
		return
	end
	isAutoRolling = not isAutoRolling
	isTurboMode = isAutoRolling
	refreshUI()
end)

-- Menu déroulant discret pour afficher/masquer le Chat Roblox & CoreGuis secondaires
local coreGuiDropBtn = Instance.new("TextButton")
do
	coreGuiDropBtn.Name = "CoreGuiDropdownBtn"
	coreGuiDropBtn.AnchorPoint = Vector2.new(0, 1)
	coreGuiDropBtn.Size = UDim2.new(0, 98, 0, 46)
	coreGuiDropBtn.Position = UDim2.new(0.5, -214, 1, -14)
	coreGuiDropBtn.Font = Enum.Font.Bangers
	coreGuiDropBtn.Text = "CHAT ▲"
	coreGuiDropBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	coreGuiDropBtn.TextSize = 18
	coreGuiDropBtn.ZIndex = 14
	coreGuiDropBtn.Parent = screenGui
	CosmicUIJuice.StyleCandyButton(coreGuiDropBtn, "DarkCandy", nil, nil, 14, 2.8)
	CosmicUIJuice.ApplyResponsiveText(coreGuiDropBtn, 11, 18)

	local coreGuiDropMenu = Instance.new("Frame")
	coreGuiDropMenu.Name = "CoreGuiDropdownMenu"
	coreGuiDropMenu.AnchorPoint = Vector2.new(0.5, 1)
	coreGuiDropMenu.Size = UDim2.new(0, 212, 0, 126)
	coreGuiDropMenu.Position = UDim2.new(0.5, 0, 0, -8)
	coreGuiDropMenu.BackgroundColor3 = Color3.fromRGB(68, 52, 165)
	coreGuiDropMenu.Visible = false
	coreGuiDropMenu.ZIndex = 60
	coreGuiDropMenu.Parent = coreGuiDropBtn
	applyComicStyle(coreGuiDropMenu, 10, 2.5)

	local dropLayout = Instance.new("UIListLayout")
	dropLayout.Padding = UDim.new(0, 6)
	dropLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	dropLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	dropLayout.Parent = coreGuiDropMenu

	local coreGuiStates = {
		{ Type = Enum.CoreGuiType.Chat, Label = "💬 Chat Roblox", Enabled = false },
		{ Type = Enum.CoreGuiType.PlayerList, Label = "👥 Joueurs", Enabled = false },
		{ Type = Enum.CoreGuiType.EmotesMenu, Label = "🎭 Emotes", Enabled = false },
	}

	for _, entry in ipairs(coreGuiStates) do
		local rowBtn = Instance.new("TextButton")
		rowBtn.Size = UDim2.new(1, -14, 0, 32)
		rowBtn.BackgroundColor3 = Color3.fromRGB(40, 46, 78)
		rowBtn.Font = Enum.Font.FredokaOne
		rowBtn.Text = entry.Label .. " : OFF"
		rowBtn.TextColor3 = Color3.fromRGB(220, 225, 240)
		rowBtn.TextSize = 15
		rowBtn.ZIndex = 61
		rowBtn.Parent = coreGuiDropMenu
		applyComicStyle(rowBtn, 7, 1.5)
		CosmicUIJuice.ApplyResponsiveText(rowBtn, 11, 15)

		rowBtn.MouseButton1Click:Connect(function()
			CosmicSoundService.PlayUIClick()
			entry.Enabled = not entry.Enabled
			pcall(function()
				StarterGui:SetCoreGuiEnabled(entry.Type, entry.Enabled)
			end)
			rowBtn.Text = entry.Label .. (entry.Enabled and " : ON" or " : OFF")
			rowBtn.BackgroundColor3 = entry.Enabled and Color3.fromRGB(25, 145, 95) or Color3.fromRGB(40, 46, 78)
		end)
	end

	coreGuiDropBtn.MouseButton1Click:Connect(function()
		CosmicSoundService.PlayUIClick()
		local isOpen = not coreGuiDropMenu.Visible
		coreGuiDropMenu.Visible = isOpen
		coreGuiDropBtn.Text = isOpen and "CHAT ▼" or "CHAT ▲"
	end)
end

CosmicUIJuice.OnViewportChanged(function()
	local m = CosmicUIJuice.GetHudLayoutMetrics(screenGui)
	CosmicUIJuice.ClampModalSize(drawerSizeConstraint, m.LogicalVp, 720, 440)

	currencyContainer.Position = UDim2.new(1, -(246 + m.RightMargin), 0, m.TopEdgeY)

	local isNarrowHud = m.LogicalVp.X < 940
	local crystalY = isNarrowHud and (m.TopEdgeY + 170) or m.TopEdgeY
	local panelW: number
	if isNarrowHud then
		panelW = math.clamp(math.floor(m.LogicalVp.X - 32), 260, 400)
	else
		local maxHalfW = math.floor(m.LogicalVp.X * 0.5) - (246 + m.RightMargin + 14)
		panelW = math.clamp(maxHalfW * 2, 300, 400)
	end
	crystalHudPanel.Size = UDim2.new(0, panelW, 0, crystalHudPanelH)
	crystalHudPanel.Position = UDim2.new(0.5, -math.floor(panelW / 2), 0, crystalY)

	local feverW = math.min(340, panelW - 24)
	feverContainer.Size = UDim2.new(0, feverW, 0, 26)
	feverContainer.Position = UDim2.new(0.5, -math.floor(feverW / 2), 0, crystalY + crystalHudPanelH + 6)

	toggleBtn.Position = UDim2.new(0.5, -100, 1, m.IsPhone and -60 or (m.IsTablet and -64 or -68))
	coreGuiDropBtn.Position = UDim2.new(0.5, -206, 1, m.IsPhone and -8 or (m.IsTablet and -12 or -14))

	drawerToastFrame.Size = UDim2.new(0, math.min(480, math.max(300, m.LogicalVp.X - 40)), 0, 42)
	drawerToastFrame.Position = UDim2.new(0.5, 0, 0, isNarrowHud and (crystalY + crystalHudPanelH + 38) or CosmicUIJuice.GetBannerBaseY(screenGui))

	local shopHud = screenGui:FindFirstChild("ShopRobuxHUDButton") :: GuiObject?
	if shopHud then
		shopHud.Size = UDim2.new(0, m.TileSize, 0, m.TileSize)
		shopHud.Position = UDim2.new(0, m.LeftX, 0, m.LeftBaseY)
	end
	local totemPill = screenGui:FindFirstChild("ServerTotemHUD") :: GuiObject?
	if totemPill then
		totemPill.Size = UDim2.new(0, m.GridWidth, 0, 24)
		totemPill.Position = UDim2.new(0, m.LeftX, 0, m.LeftBaseY + m.GridHeight + 36)
	end
end)

task.spawn(function()
	while true do
		task.wait(0.8)
		if isAutoRolling and not isRolling and ((currentData.OwnedPasses and currentData.OwnedPasses.FastAutoRoll) or (currentData.TrialPasses and currentData.TrialPasses.FastAutoRoll)) then
			local bId = getActiveDimensionBoxId()
			local card = boxCards[bId]
			local reqCrystals = (card and card.CrystalCost) or MonetizationConfig.GetCrystalPackCost(math.clamp(currentData.Dimension or 1, 1, 15))
			if (currentData.PackCrystals or 0) >= reqCrystals then
				if card and card.TriggerRoll then
					card.TriggerRoll(1)
				end
			end
		end
	end
end)

-- ACTUALISATION EN TEMPS RÉEL DE L'INTERFACE
refreshUI = function()
	creditsLabel.Text = "$" .. NumberFormatter.Format(currentData.Credits)
	
	local dimDef = DimensionsConfig.GetDimensionById(currentData.Dimension)
	local curUniv = AscensionConfig.ClampUniverse(currentData.Universe)
	if curUniv >= 2 then
		dimBadge.Text = string.format("U-%s • DIM %d: %s", AscensionConfig.FormatRoman(curUniv), currentData.Dimension, dimDef and dimDef.Name or "")
	else
		dimBadge.Text = string.format("DIM %d: %s", currentData.Dimension, dimDef and dimDef.Name or "")
	end

	-- 0. Refresh Live GPM Badge (Calcul GPM total actif)
	local totalPlayerGPM = 0
	local equippedUids = currentData.EquippedUids or (currentData.EquippedUid and { currentData.EquippedUid } or {})
	local playerDim = currentData.Dimension or 1

	for _, uid in ipairs(equippedUids) do
		for _, it in ipairs(currentData.Inventory or {}) do
			if it.Uid == uid then
				local _, effectiveGPM = BlackHolesConfig.CalculateBlackHoleGPM(it, currentData)
				local bhDef = BlackHolesConfig.GetBlackHoleById(it.Id)
				local originDim = 1
				if bhDef and bhDef.OriginBoxId then
					originDim = tonumber(string.match(bhDef.OriginBoxId, "%d+")) or 1
				end
				local dimPenalty = DimensionsConfig.GetResistantGravityMultiplier(playerDim, originDim)
				totalPlayerGPM += (effectiveGPM * dimPenalty)
				break
			end
		end
	end

	local dimDef = DimensionsConfig.GetDimensionById(playerDim)
	local dimMult = (dimDef and dimDef.ValueMultiplier) or 1.0
	dimMult *= AscensionConfig.GetUniverseGpmMultiplier(currentData.Universe)

	local codexMult = 1.0
	if currentData.ClaimedMilestones then
		if currentData.ClaimedMilestones["10"] or currentData.ClaimedMilestones[10] then
			codexMult += 0.05
		end
		if currentData.ClaimedMilestones["30"] or currentData.ClaimedMilestones[30] then
			codexMult += 0.10
		end
		if currentData.ClaimedMilestones["240"] or currentData.ClaimedMilestones[240] then
			codexMult *= 1.50
		end
	end

	local flexCount = (currentData.TopTrophies and #currentData.TopTrophies) or 0
	local flexMult = 1.0 + (math.clamp(flexCount, 0, 3) * 0.05)
	local isFeverActive = (currentData.IsFeverActive == true)
	local feverMult = isFeverActive and 2.5 or 1.0
	local friendCount = (currentData.ActiveBuffs and tonumber(currentData.ActiveBuffs.FriendCount)) or 0
	local friendGpmMult = CoPlayConfig.GetGpmMultiplier(friendCount)

	totalPlayerGPM = math.floor(totalPlayerGPM * dimMult * codexMult * flexMult * feverMult * friendGpmMult)
	if isFeverActive then
		gpmLabel.Text = string.format("×2.5 +$%s/min", NumberFormatter.Format(totalPlayerGPM))
		gpmLabel.TextColor3 = Color3.fromRGB(255, 240, 120)
	else
		gpmLabel.Text = string.format("+$%s/min", NumberFormatter.Format(totalPlayerGPM))
		gpmLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
	end

	-- 1. Refresh Upgrades
	local totalUpgLevels = 0
	for upgradeId, elems in pairs(cardElements) do
		local def = UpgradesConfig[upgradeId]
		local lvl = currentData.Upgrades[upgradeId] or 0
		totalUpgLevels += lvl
		local isMax = lvl >= def.MaxLevel
		elems.LevelLabel.Text = string.format("Niv. %d / %s", lvl, def.MaxLevel == math.huge and "∞" or tostring(def.MaxLevel))
		elems.EffectLabel.Text = def.FormatEffect(def.GetEffect(lvl))

		if elems.MilestoneLabel and elems.MilestoneBar and def.GetMilestoneBonus then
			local step = (upgradeId == "CrystalCondenser") and 9 or 10
			local nextMilestone = (math.floor(lvl / step) + 1) * step
			local prevMilestone = math.floor(lvl / step) * step
			local progress = (lvl - prevMilestone) / step
			elems.MilestoneBar.Size = UDim2.new(math.clamp(progress, 0, 1), 0, 1, 0)

			if upgradeId == "PullFrequency" then
				local nextTier = (math.floor(lvl / 10) + 1) * 10
				local debrisNames = {
					[10] = "Satellite",
					[20] = "Lune",
					[30] = "Planète",
					[40] = "Étoile",
					[50] = "Étoile à Neutrons",
				}
				local dName = debrisNames[nextTier] or "Débris"
				elems.MilestoneLabel.Text = string.format("Palier Niv. %d : Évolution (%s) + 5%% Scrap (%d/10)", nextMilestone, dName, lvl % 10)
			else
				elems.MilestoneLabel.Text = def.GetMilestoneBonus(lvl)
			end
		end

		if isMax then
			elems.BuyBtn.Text = "MAXED"
			CosmicUIJuice.SetCandyButtonPalette(elems.BuyBtn, "Slate")
		else
			local cost = def.GetCost(lvl)
			elems.BuyBtn.Text = (isBuyMax and "MAX: $" or "$") .. NumberFormatter.Format(cost)
			if currentData.Credits >= cost then
				CosmicUIJuice.SetCandyButtonPalette(elems.BuyBtn, isBuyMax and "Gold" or "Buy")
			else
				CosmicUIJuice.SetCandyButtonPalette(elems.BuyBtn, "Slate")
			end
		end
	end
	if totalUpgradeLevelsLbl then
		totalUpgradeLevelsLbl.Text = string.format("NIVEAU TOTAL : %d", totalUpgLevels)
	end

	-- 1b. Refresh Onglet Drones
	do
		local condLvl = (currentData.Upgrades and currentData.Upgrades.CrystalCondenser) or 0
		local curDim = math.max(1, currentData.Dimension or 1)
		local curReb = math.max(0, currentData.Rebirths or 0)
		local droneUpg = currentData.DroneUpgradeLevel or 0
		local eqDroneTier = currentData.EquippedDroneTier or 1
		local ownedDroneTier = currentData.OwnedDroneTier or 1
		local isOverclock = currentData.ActiveBuffs and currentData.ActiveBuffs.OverclockEndTime and (currentData.ActiveBuffs.OverclockEndTime > os.time())
		local autoDPS, critDPS, mTier = MiningConfig.CalculatePlayerDPS(condLvl, curDim, curReb, isOverclock, isFeverActive, droneUpg, eqDroneTier)

		-- Dévoilement progressif Mobile (Drones à partir de Q6 / D2, Forge à partir de D3 / Q15)
		local showDronesTab = (curDim >= 2) or ((currentData.StoryQuestId or 1) >= 6) or (droneUpg > 0) or (ownedDroneTier > 1)
		local showForgeTab = (curDim >= 3) or ((currentData.StoryQuestId or 1) >= 15)
		dronesTabBtn.Visible = showDronesTab
		forgeTabBtn.Visible = showForgeTab
		local visTabs = 5 + (showDronesTab and 1 or 0) + (showForgeTab and 1 or 0)
		local tabWidth = (1.0 - (visTabs - 1) * 0.007) / visTabs
		local tabSize = UDim2.new(tabWidth, 0, 1, 0)
		upgradesTabBtn.Size = tabSize
		dimensionsTabBtn.Size = tabSize
		boxesTabBtn.Size = tabSize
		blackHolesTabBtn.Size = tabSize
		dronesTabBtn.Size = tabSize
		forgeTabBtn.Size = tabSize
		shopTabBtn.Size = tabSize

		if dronesUI and dronesUI.HeroTitle then
			dronesUI.HeroTitle.Text = string.format("🤖 ESCADRON : %s • %s", mTier.Code, string.upper(mTier.Name))
			dronesUI.HeroTitle.TextColor3 = mTier.Color
			dronesUI.HeroStats.Text = string.format("🤖 %d/%d Drones • ⚡ Auto: %s DPS • 💥 Crit: %s DPS", mTier.DroneCount, MiningConfig.MAX_DRONES, NumberFormatter.Format(autoDPS), NumberFormatter.Format(critDPS))
			dronesUI.HeroUpgInfo.Text = string.format("⬆️ Amélioration Laser : Niv. %d/%d (+%d%% DPS)", droneUpg, MiningConfig.MAX_DRONE_UPGRADE_LEVEL, droneUpg * 8)
			if dronesUI.HeroStroke then dronesUI.HeroStroke.Color = mTier.Color end

			if droneUpg >= MiningConfig.MAX_DRONE_UPGRADE_LEVEL then
				dronesUI.UpgradeBtn.Text = "👑 NIVEAU MAX"
				CosmicUIJuice.SetCandyButtonPalette(dronesUI.UpgradeBtn, "Gold")
			else
				local uCost = MiningConfig.GetDroneUpgradeCost(droneUpg)
				dronesUI.UpgradeBtn.Text = string.format("⬆️ AMÉLIORER (+8%% DPS)\n$%s", NumberFormatter.Format(uCost))
				CosmicUIJuice.SetCandyButtonPalette(dronesUI.UpgradeBtn, (currentData.Credits >= uCost) and "Buy" or "Slate")
			end

			for tNum, entry in pairs(dronesUI.Cards) do
				local def = entry.Def
				local btn = entry.Btn
				if tNum == eqDroneTier then
					btn.Text = "✅ ÉQUIPÉ"
					CosmicUIJuice.SetCandyButtonPalette(btn, "Gold")
					btn.TextColor3 = Color3.fromRGB(255, 255, 255)
				elseif tNum <= ownedDroneTier then
					btn.Text = "🔄 ÉQUIPER"
					CosmicUIJuice.SetCandyButtonPalette(btn, "Cyan")
					btn.TextColor3 = Color3.fromRGB(255, 255, 255)
				elseif condLvl >= def.UnlockCondenser or curDim >= def.UnlockDimension then
					btn.Text = "🛒 $" .. NumberFormatter.Format(def.Cost)
					CosmicUIJuice.SetCandyButtonPalette(btn, (currentData.Credits >= def.Cost) and "Buy" or "Slate")
					btn.TextColor3 = Color3.fromRGB(255, 255, 255)
				else
					btn.Text = string.format("🔒 COND %d / DIM %d", def.UnlockCondenser, def.UnlockDimension)
					CosmicUIJuice.SetCandyButtonPalette(btn, "Slate")
					btn.TextColor3 = Color3.fromRGB(220, 215, 240)
				end
			end
		end
	end

	-- 2. Refresh Dimensions & Hero Card Ascension
	do
		local curUniv = AscensionConfig.ClampUniverse(currentData.Universe)
		local nextUniv = curUniv + 1
		local curRoman = AscensionConfig.FormatRoman(curUniv)
		local nextRoman = AscensionConfig.FormatRoman(nextUniv)
		local curGpmMult = AscensionConfig.GetUniverseGpmMultiplier(curUniv)
		local nextGpmMult = AscensionConfig.GetUniverseGpmMultiplier(nextUniv)
		local curLuckMult = AscensionConfig.GetUniverseMutationLuckMultiplier(curUniv)
		local nextLuckMult = AscensionConfig.GetUniverseMutationLuckMultiplier(nextUniv)

		ascensionUI.UniverseLabel.Text = string.format("Univers Actuel : U-%s • Bonus actifs : ×%.0f GPM | ×%.2f Luck Mutations", curRoman, curGpmMult, curLuckMult)
		ascensionUI.BonusLabel.Text = string.format("Prochain (U-%s) : ×%.0f GPM Permanent | ×%.2f Luck Mutations", nextRoman, nextGpmMult, nextLuckMult)
		ascensionUI.ModalTitle.Text = string.format("🌌 CONFIRMER L'ASCENSION → UNIVERS %s", nextRoman)
		ascensionUI.ModalRewardLabel.Text = string.format("+%d ⚛️ Antimatière • ×%.0f GPM Permanent • ×%.2f Luck Mutations", AscensionConfig.ANTIMATTER_REWARD, nextGpmMult, nextLuckMult)

		local curDim = currentData.Dimension or 1
		local hasDim = curDim >= AscensionConfig.REQUIRED_DIMENSION
		ascensionUI.ReqDimLabel.Text = string.format("%s Dim %d\n(%d / %d)", hasDim and "✅" or "🔒", AscensionConfig.REQUIRED_DIMENSION, math.min(curDim, AscensionConfig.REQUIRED_DIMENSION), AscensionConfig.REQUIRED_DIMENSION)
		ascensionUI.ReqDimLabel.TextColor3 = hasDim and Color3.fromRGB(0, 255, 170) or Color3.fromRGB(255, 130, 130)

		local d15Status = CodexConfig.CheckDimensionUnlock(AscensionConfig.REQUIRED_DIMENSION, currentData.Codex or {})
		local hasCodex = d15Status.CanProgress == true
		ascensionUI.ReqCodexLabel.Text = string.format("%s Codex D15 (75%%)\n(%d/%d • N:%d/%d)", hasCodex and "✅" or "🔒", d15Status.TotalUnlocked, d15Status.FlexibleRequired, d15Status.BaseUnlocked, d15Status.BaseRequired)
		ascensionUI.ReqCodexLabel.TextColor3 = hasCodex and Color3.fromRGB(0, 255, 170) or Color3.fromRGB(255, 185, 90)

		local curCredits = currentData.Credits or 0
		local hasCash = curCredits >= AscensionConfig.ASCENSION_CREDITS_COST
		ascensionUI.ReqCashLabel.Text = string.format("%s $%s\n($%s)", hasCash and "✅" or "🔒", NumberFormatter.Format(AscensionConfig.ASCENSION_CREDITS_COST), NumberFormatter.Format(curCredits))
		ascensionUI.ReqCashLabel.TextColor3 = hasCash and Color3.fromRGB(0, 255, 170) or Color3.fromRGB(255, 130, 130)

		local allReady = hasDim and hasCodex and hasCash
		CosmicUIJuice.SetCandyButtonPalette(ascensionUI.AscendBtn, allReady and "Purple" or "Slate")
		ascensionUI.AscendBtn.Text = allReady
			and string.format("⚡ ASCENSIONNER\n(+%d ⚛️ • U-%s)", AscensionConfig.ANTIMATTER_REWARD, nextRoman)
			or string.format("🔒 ASCENSIONNER (+%d ⚛️)", AscensionConfig.ANTIMATTER_REWARD)
	end

	local curDimForStage = math.clamp(currentData.Dimension or 1, 1, maxDimCount)
	if not userSelectedDim then
		selectedDimId = math.min(maxDimCount, curDimForStage + 1)
	end
	if renderDimensionsStage then
		renderDimensionsStage(nil)
	end

	-- 2B. Refresh HUD Jauge de Cristaux & Auto-Ramasseur
	local curCrystals = currentData.PackCrystals or 0
	local curDim = math.clamp(currentData.Dimension or 1, 1, 15)
	local targetBoxId = getActiveDimensionBoxId()
	if not userSelectedBox then
		selectedBoxId = targetBoxId
	end
	local targetCard = boxCards[targetBoxId]
	local reqCrystals = (targetCard and targetCard.CrystalCost) or MonetizationConfig.GetCrystalPackCost(curDim)
	local readyPacks = math.floor(curCrystals / math.max(1, reqCrystals))
	crystalHudLabel.Text = NumberFormatter.Format(curCrystals)

	local ownedPasses = currentData.OwnedPasses or {}
	local trialPasses = currentData.TrialPasses or {}

	CosmicUIJuice.SetCandyButtonPalette(quickOpenPackHudBtn, (readyPacks >= 1) and "Green" or "Slate")
	quickOpenPackHudBtn.Text = (readyPacks >= 1) and string.format("OUVRIR! (%d)", readyPacks) or "OUVRIR!"

	if not (ownedPasses.FastAutoRoll or trialPasses.FastAutoRoll) then
		isAutoRolling = false
		isTurboMode = false
		autoRollHudBtn.Text = string.format("AFK FARM • %d R$", MonetizationConfig.GetCachedRobuxPrice("AFKFactoryBundle"))
		CosmicUIJuice.SetCandyButtonPalette(autoRollHudBtn, "Violet")
		autoRollHudBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	elseif isAutoRolling then
		autoRollHudBtn.Text = "AFK FARM : ON"
		CosmicUIJuice.SetCandyButtonPalette(autoRollHudBtn, "Green")
		autoRollHudBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	else
		autoRollHudBtn.Text = "AFK FARM : OFF"
		CosmicUIJuice.SetCandyButtonPalette(autoRollHudBtn, "Violet")
		autoRollHudBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	end

	if boxesUI and boxesUI.BtnForceMythic then
		boxesUI.BtnForceMythic.Text = string.format("💥 PITY MYTHIQUE (%d R$)", MonetizationConfig.GetCachedRobuxPrice("ForceAnomaly"))
	end

	-- 3. Refresh Black Holes Boxes (Hero Carousel)
	if renderBoxesStage then
		renderBoxesStage()
	end

	-- 4. Refresh Black Holes Vault & Slots (renderVault first so selectedVaultUid is initialized for renderSlots)
	local equippedCount = getEquippedCount()
	local maxSlotsCount = currentData.MaxEquippedSlots or 1
	vaultHeader.Text = string.format("🕳️ STOCK DE TROUS NOIRS • %d UNITÉS (%d/%d BAIES ACTIVES)", #(currentData.Inventory or {}), equippedCount, maxSlotsCount)

	local newVaultKey = getVaultKey()
	if newVaultKey ~= lastVaultKey then
		lastVaultKey = newVaultKey
		renderVault()
	end

	renderSlots()

	do
		local allBaysMaxed = true
		local bayLvls = currentData.BaySlotLevels or {}
		for s = 1, maxSlotsCount do
			if (bayLvls[tostring(s)] or 0) < 2 then
				allBaysMaxed = false
				break
			end
		end
		if allBaysMaxed then
			upgradeSlotBtn.Active = false
			upgradeSlotBtn.AutoButtonColor = false
			upgradeSlotBtn.BackgroundColor3 = Color3.fromRGB(55, 165, 110)
			upgradeSlotBtn.Text = "✅ SLOT ★★MAX"
		else
			upgradeSlotBtn.Active = true
			upgradeSlotBtn.AutoButtonColor = true
			upgradeSlotBtn.BackgroundColor3 = Color3.fromRGB(160, 90, 20)
			upgradeSlotBtn.Text = string.format("⬆️ SLOT ★x1.5 (%d R$)", MonetizationConfig.GetCachedRobuxPrice("UpgradeBaySlotGold"))
		end
	end

	-- 5. Refresh Forge à Mutations & Boutique
	local newForgeKey = getForgeKey()
	if newForgeKey ~= lastForgeKey then
		lastForgeKey = newForgeKey
		renderForge()
	end
	if refreshShopPage then
		refreshShopPage()
	end

	if updateTutorialHighlight then
		updateTutorialHighlight()
	end
end

-- ANIMATION DU BOTTOM DRAWER (OUVERTURE CENTRÉE ET SPACIEUSE)
setDrawerOpen = function(open: boolean)
	isDrawerOpen = open
	LocalPlayer:SetAttribute("IsDrawerOpen", open)
	local targetPos = open and UDim2.new(0.5, 0, 0.54, 0) or UDim2.new(0.5, 0, 1.5, 0)
	local tweenInfo = TweenInfo.new(0.35, Enum.EasingStyle.Back, open and Enum.EasingDirection.Out or Enum.EasingDirection.In)
	local tween = TweenService:Create(drawer, tweenInfo, { Position = targetPos })
	tween:Play()
	toggleBtn.Visible = not open
	feverContainer.Visible = not open
	if updateTutorialHighlight then
		updateTutorialHighlight()
	end
end

-- SYSTÈME DE SURBRILLANCE TUTORIEL (TUTORIAL HIGHLIGHT — attaché directement au bouton cible)
local activeTutorialIndicator: GuiObject? = nil

local tutorialArrow = Instance.new("TextLabel")
tutorialArrow.Name = "TutorialArrow"
tutorialArrow.Size = UDim2.new(0, 220, 0, 28)
tutorialArrow.AnchorPoint = Vector2.new(0.5, 1)
tutorialArrow.Position = UDim2.new(0.5, 0, 0, -6)
tutorialArrow.BackgroundTransparency = 1
tutorialArrow.Font = Enum.Font.Bangers
tutorialArrow.Text = "👆 CLIQUEZ ICI !"
tutorialArrow.TextColor3 = Color3.fromRGB(255, 215, 0)
tutorialArrow.TextSize = 20
tutorialArrow.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
tutorialArrow.TextStrokeTransparency = 0.2
tutorialArrow.Active = false
tutorialArrow.Selectable = false
tutorialArrow.ZIndex = 250
tutorialArrow.Visible = false
tutorialArrow.Parent = screenGui

local tutorialHighlightBox = Instance.new("Frame")
tutorialHighlightBox.Name = "TutorialHighlightBox"
tutorialHighlightBox.Size = UDim2.fromScale(1, 1)
tutorialHighlightBox.Position = UDim2.fromScale(0, 0)
tutorialHighlightBox.BackgroundTransparency = 1
tutorialHighlightBox.Active = false
tutorialHighlightBox.Selectable = false
tutorialHighlightBox.ZIndex = 249
tutorialHighlightBox.Visible = false
tutorialHighlightBox.Parent = screenGui

local tutorialCorner = Instance.new("UICorner")
tutorialCorner.CornerRadius = UDim.new(0, 10)
tutorialCorner.Parent = tutorialHighlightBox

local tutorialHighlightStroke = Instance.new("UIStroke")
tutorialHighlightStroke.Name = "TutorialHighlightStroke"
tutorialHighlightStroke.Thickness = 4
tutorialHighlightStroke.Color = Color3.fromRGB(255, 215, 0)
tutorialHighlightStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
tutorialHighlightStroke.Parent = tutorialHighlightBox

-- Animation de pulsation de l'indicateur tutoriel
task.spawn(function()
	while true do
		local t = tick()
		local sinVal = (math.sin(t * 6.0) + 1) * 0.5
		tutorialHighlightStroke.Color = Color3.fromRGB(255, math.floor(180 + sinVal * 75), 0)
		tutorialHighlightStroke.Thickness = 3.5 + (sinVal * 2.5)
		if tutorialArrow.Visible and activeTutorialIndicator and activeTutorialIndicator.Parent then
			local bob = math.sin(t * 7.0) * 4
			tutorialArrow.Position = UDim2.new(0.5, 0, 0, -6 + bob)
			tutorialHighlightBox.Visible = true
		else
			tutorialHighlightBox.Visible = false
			tutorialArrow.Visible = false
		end
		task.wait(0.03)
	end
end)

local activeTutorialClickConn: RBXScriptConnection? = nil

clearTutorialHighlight = function()
	if activeTutorialClickConn then
		activeTutorialClickConn:Disconnect()
		activeTutorialClickConn = nil
	end
	tutorialHighlightBox.Visible = false
	tutorialArrow.Visible = false
	tutorialHighlightBox.Parent = screenGui
	tutorialArrow.Parent = screenGui
	activeTutorialIndicator = nil
end

local function applyTutorialHighlight(guiObj: GuiObject?, labelText: string?)
	if not guiObj or not guiObj.Parent then
		clearTutorialHighlight()
		return
	end
	if activeTutorialClickConn then
		activeTutorialClickConn:Disconnect()
		activeTutorialClickConn = nil
	end
	activeTutorialIndicator = guiObj
	local targetCorner = guiObj:FindFirstChildOfClass("UICorner")
	tutorialCorner.CornerRadius = targetCorner and targetCorner.CornerRadius or UDim.new(0, 10)
	tutorialHighlightBox.Size = UDim2.fromScale(1, 1)
	tutorialHighlightBox.Position = UDim2.fromScale(0, 0)
	tutorialHighlightBox.Parent = guiObj
	tutorialHighlightBox.Visible = true

	tutorialArrow.Text = labelText or "👆 CLIQUEZ ICI !"
	tutorialArrow.Parent = guiObj
	tutorialArrow.Visible = true

	if guiObj:IsA("GuiButton") then
		activeTutorialClickConn = guiObj.MouseButton1Click:Connect(function()
			clearTutorialHighlight()
		end)
	end
end

updateTutorialHighlight = function()
	-- 0a. Masquer la surbrillance pendant l'animation d'ouverture de coffre ou l'AscensionConfirmModal
	if isRolling or (ascensionUI and ascensionUI.ModalOverlay and ascensionUI.ModalOverlay.Visible) then
		clearTutorialHighlight()
		return
	end

	-- 0b. Priorité absolue : si un dialogue attend la fermeture du menu
	if LocalPlayer:GetAttribute("PendingQuestCinematic") == true and isDrawerOpen then
		applyTutorialHighlight(closeDrawerBtn, "👆 FERMEZ LE MENU")
		return
	end

	-- 0c. Masquer la surbrillance pendant une cinématique ou en attente de l'intro de quête
	if LocalPlayer:GetAttribute("IsInCinematic") == true then
		clearTutorialHighlight()
		return
	end

	local questId = currentData.StoryQuestId or 1
	local qDef = QuestsLoreConfig.GetStoryQuest(questId)
	if not qDef or (currentData.StoryQuestProgress or 0) >= qDef.TargetCount then
		clearTutorialHighlight()
		return
	end

	if qDef.CinematicScene and currentData.StoryQuestIntroSeen == false then
		clearTutorialHighlight()
		return
	end

	local tTarget = qDef.TutorialTarget
	if not tTarget then
		clearTutorialHighlight()
		return
	end

	if tTarget.Type == "HUD" then
		local hudObj = tTarget.ButtonId and (screenGui:FindFirstChild(tTarget.ButtonId) or PlayerGui:FindFirstChild(tTarget.ButtonId, true)) :: GuiObject?
		if hudObj then
			applyTutorialHighlight(hudObj, "👆 CLIQUEZ ICI !")
		else
			clearTutorialHighlight()
		end
		return
	end

	if tTarget.Type ~= "UI" then
		clearTutorialHighlight()
		return
	end

	-- 1. Si le tiroir est fermé, guider vers le bouton d'ouverture
	if not isDrawerOpen then
		applyTutorialHighlight(toggleBtn, "👆 OUVREZ LE MENU !")
		return
	end

	-- 2. Si le tiroir est ouvert mais sur le mauvais onglet, guider vers l'onglet cible
	if tTarget.DrawerTab and tTarget.DrawerTab ~= currentTab then
		if tTarget.DrawerTab == "Upgrades" then
			applyTutorialHighlight(upgradesTabBtn, "👆 ONGLET AMÉLIORATIONS")
		elseif tTarget.DrawerTab == "Boxes" then
			applyTutorialHighlight(boxesTabBtn, "👆 ONGLET COFFRES")
		elseif tTarget.DrawerTab == "BlackHoles" then
			applyTutorialHighlight(blackHolesTabBtn, "👆 ONGLET TROUS NOIRS")
		elseif tTarget.DrawerTab == "Drones" then
			applyTutorialHighlight(dronesTabBtn, "👆 ONGLET DRONES")
		elseif tTarget.DrawerTab == "Dimensions" then
			applyTutorialHighlight(dimensionsTabBtn, "👆 ONGLET MULTIVERSE")
		elseif tTarget.DrawerTab == "Forge" then
			applyTutorialHighlight(forgeTabBtn, "👆 ONGLET FORGE")
		elseif tTarget.DrawerTab == "Shop" then
			applyTutorialHighlight(shopTabBtn, "👆 ONGLET SHOP R$")
		end
		return
	end

	-- 3. Si sur le bon onglet, guider vers le composant cible
	local cleanId = tTarget.ButtonId and string.gsub(tTarget.ButtonId, "Card$", "") or nil
	if currentTab == "Upgrades" then
		if cleanId and cardElements[cleanId] then
			applyTutorialHighlight(cardElements[cleanId].BuyBtn, "👆 ACHETEZ L'AMÉLIORATION")
			return
		end
	elseif currentTab == "Boxes" then
		if cleanId and boxCards[cleanId] then
			if selectedBoxId ~= cleanId then
				selectedBoxId = cleanId
				userSelectedBox = true
				if renderBoxesStage then renderBoxesStage() end
			end
			applyTutorialHighlight(boxCards[cleanId].Btn1x, "👆 DÉCRYPTEZ LE COFFRE")
			return
		end
	elseif currentTab == "BlackHoles" then
		if tTarget.ButtonId == "EquipBtn" then
			local eqTarget = (vaultUI.Content and vaultUI.Content.Visible and vaultUI.EquipBtn) or equipBestBtn
			applyTutorialHighlight(eqTarget, "👆 ÉQUIPEZ OU REMPLACEZ")
			return
		elseif tTarget.ButtonId == "RerollBtn" then
			local rrTarget = (vaultUI.Content and vaultUI.Content.Visible and vaultUI.RerollBtn) or blackHolesTabBtn
			applyTutorialHighlight(rrTarget, "👆 RELANCEZ LES STATS")
			return
		end
	elseif currentTab == "Drones" then
		if (tTarget.ButtonId == "UpgradeDronesBtn" or tTarget.ButtonId == "DroneUpgradeBtn") and dronesUI and dronesUI.UpgradeBtn then
			applyTutorialHighlight(dronesUI.UpgradeBtn, "👆 AMÉLIOREZ LE LASER")
			return
		end
		local tierNum = tonumber(string.match(tTarget.ButtonId or "", "%d+"))
		if tierNum and dronesUI and dronesUI.Cards and dronesUI.Cards[tierNum] then
			applyTutorialHighlight(dronesUI.Cards[tierNum].Btn, "👆 DÉBLOQUEZ LE DRONE")
			return
		end
	elseif currentTab == "Dimensions" then
		if tTarget.ButtonId == "AscensionHeroCard" and ascensionUI and ascensionUI.AscendBtn then
			applyTutorialHighlight(ascensionUI.AscendBtn, "👆 ASCENSION MULTIVERSELLE")
			return
		end
		local dimNum = tonumber(string.match(tTarget.ButtonId or "", "%d+"))
		if dimNum and dimensionsUI and dimensionsUI.NodeCards then
			local clampedDim = math.clamp(dimNum, 1, maxDimCount)
			selectedDimId = clampedDim
			userSelectedDim = true
			if renderDimensionsStage then renderDimensionsStage(nil) end
			if dimensionsUI.ScrollToDimension then
				dimensionsUI.ScrollToDimension(clampedDim, false)
			end
			local node = dimensionsUI.NodeCards[clampedDim]
			local targetBtn = node and (node.NextBox and node.NextBox.Visible and node.UnlockBtn or node.StatusBtn or node.Card)
			if targetBtn then
				applyTutorialHighlight(targetBtn, "👆 DÉBLOQUEZ LA DIMENSION")
				return
			end
		end
	elseif currentTab == "Forge" then
		if forgeHighlightBtn and forgeHighlightBtn.Parent then
			applyTutorialHighlight(forgeHighlightBtn, forgeHighlightCanMerge and "👆 FUSIONNER 5 DOUBLONS" or "👆 ACCUMULEZ 5 DOUBLONS")
		else
			applyTutorialHighlight(forgeTabBtn, "👆 FORGEZ VOS DOUBLONS")
		end
		return
	elseif currentTab == "Shop" then
		applyTutorialHighlight(shopTabBtn, "👆 OUTILS SHOP R$")
		return
	end

	clearTutorialHighlight()
end

LocalPlayer:GetAttributeChangedSignal("PendingQuestCinematic"):Connect(function()
	if updateTutorialHighlight then updateTutorialHighlight() end
end)

LocalPlayer:GetAttributeChangedSignal("TutorialHighlightTick"):Connect(function()
	if updateTutorialHighlight then updateTutorialHighlight() end
end)

toggleBtn.MouseButton1Click:Connect(function()
	CosmicSoundService.PlayUIClick()
	setDrawerOpen(true)
end)

closeDrawerBtn.MouseButton1Click:Connect(function()
	CosmicSoundService.PlayUIClick()
	setDrawerOpen(false)
end)

-- 8. VIGNETTE OVERCHARGE (FEVER MODE)
local feverVignette = Instance.new("Frame")
feverVignette.Name = "FeverVignette"
feverVignette.Size = UDim2.new(1, 0, 1, 0)
feverVignette.Position = UDim2.new(0, 0, 0, 0)
feverVignette.BackgroundTransparency = 1
feverVignette.ZIndex = 40
feverVignette.Visible = false
feverVignette.Parent = screenGui

local feverBorderStroke = Instance.new("UIStroke")
feverBorderStroke.Thickness = 12
feverBorderStroke.Color = Color3.fromRGB(255, 30, 30)
feverBorderStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
feverBorderStroke.Parent = feverVignette

-- 9. BANNIÈRE GLOBALE SERVEUR (TIERS 6 À 9 & ÉVÉNEMENTS)
local globalBanner = Instance.new("Frame")
globalBanner.Name = "GlobalServerBanner"
globalBanner.AnchorPoint = Vector2.new(0.5, 0)
globalBanner.Size = UDim2.new(0.92, 0, 0, 50)
globalBanner.Position = UDim2.new(0.5, 0, 0, -80)
globalBanner.BackgroundColor3 = Color3.fromRGB(20, 10, 35)
globalBanner.Visible = false
globalBanner.ZIndex = 80
globalBanner.Parent = screenGui
applyComicStyle(globalBanner, 10, 4)
do
	local gbConstraint = Instance.new("UISizeConstraint")
	gbConstraint.MaxSize = Vector2.new(600, 50)
	gbConstraint.MinSize = Vector2.new(260, 42)
	gbConstraint.Parent = globalBanner
end

local globalBannerText = Instance.new("TextLabel")
globalBannerText.Size = UDim2.new(1, -20, 1, 0)
globalBannerText.Position = UDim2.new(0, 10, 0, 0)
globalBannerText.BackgroundTransparency = 1
globalBannerText.Font = Enum.Font.FredokaOne
globalBannerText.Text = ""
globalBannerText.TextColor3 = Color3.fromRGB(255, 215, 0)
globalBannerText.TextScaled = true
globalBannerText.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
globalBannerText.TextStrokeTransparency = 0
globalBannerText.Parent = globalBanner
CosmicUIJuice.ApplyResponsiveText(globalBannerText, 12, 20)

local bannerHideToken = 0
showGlobalBanner = function(text: string, color: Color3)
	bannerHideToken += 1
	local myToken = bannerHideToken
	globalBannerText.Text = text
	globalBannerText.TextColor3 = color
	globalBanner.Visible = true
	local bannerY = CosmicUIJuice.GetBannerBaseY(screenGui)
	local slideIn = TweenService:Create(globalBanner, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
		Position = UDim2.new(0.5, 0, 0, bannerY)
	})
	slideIn:Play()
	CosmicSoundService.PlayServerAlert()

	task.delay(5.0, function()
		if myToken ~= bannerHideToken then return end
		local slideOut = TweenService:Create(globalBanner, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
			Position = UDim2.new(0.5, 0, 0, -80)
		})
		slideOut.Completed:Connect(function()
			if myToken == bannerHideToken then
				globalBanner.Visible = false
			end
		end)
		slideOut:Play()
	end)
end

-- 10. POPUP CINÉMATIQUE PLEIN ÉCRAN (TIERS 8 ET 9)
local function initCinematicPopup(): (string, string, Color3) -> ()
	local cinematicPopup = Instance.new("Frame")
	cinematicPopup.Name = "CinematicRollPopup"
	cinematicPopup.Size = UDim2.new(1, 0, 1, 0)
	cinematicPopup.Position = UDim2.new(0, 0, 0, 0)
	cinematicPopup.BackgroundColor3 = Color3.fromRGB(10, 5, 18)
	cinematicPopup.BackgroundTransparency = 0.25
	cinematicPopup.ZIndex = 100
	cinematicPopup.Visible = false
	cinematicPopup.Parent = screenGui

	local cinBox = Instance.new("Frame")
	cinBox.Name = "CinematicBox"
	cinBox.AnchorPoint = Vector2.new(0.5, 0.5)
	cinBox.Size = UDim2.new(0.9, 0, 0.72, 0)
	cinBox.Position = UDim2.new(0.5, 0, 0.5, 0)
	cinBox.BackgroundColor3 = Color3.fromRGB(25, 10, 45)
	cinBox.Parent = cinematicPopup
	applyComicStyle(cinBox, 16, 5)
	do
		local cinConstraint = Instance.new("UISizeConstraint")
		cinConstraint.MaxSize = Vector2.new(520, 320)
		cinConstraint.MinSize = Vector2.new(280, 220)
		cinConstraint.Parent = cinBox
	end

	local cinHeader = Instance.new("TextLabel")
	cinHeader.Size = UDim2.new(1, -20, 0, 50)
	cinHeader.Position = UDim2.new(0, 10, 0, 15)
	cinHeader.BackgroundTransparency = 1
	cinHeader.Font = Enum.Font.Bangers
	cinHeader.Text = "⚡ YOU ROLLED A LEGEND! ⚡"
	cinHeader.TextColor3 = Color3.fromRGB(255, 215, 0)
	cinHeader.TextSize = 37
	cinHeader.Parent = cinBox
	CosmicUIJuice.ApplyResponsiveText(cinHeader, 16, 37)

	local cinItem = Instance.new("TextLabel")
	cinItem.Size = UDim2.new(1, -30, 0, 65)
	cinItem.Position = UDim2.new(0, 15, 0, 75)
	cinItem.BackgroundTransparency = 1
	cinItem.Font = Enum.Font.FredokaOne
	cinItem.Text = "Item Name"
	cinItem.TextColor3 = Color3.fromRGB(0, 255, 220)
	cinItem.TextScaled = true
	cinItem.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
	cinItem.TextStrokeTransparency = 0
	cinItem.Parent = cinBox
	CosmicUIJuice.ApplyResponsiveText(cinItem, 14, 34)

	local cinChance = Instance.new("TextLabel")
	cinChance.Size = UDim2.new(1, -20, 0, 35)
	cinChance.Position = UDim2.new(0, 10, 0, 150)
	cinChance.BackgroundTransparency = 1
	cinChance.Font = Enum.Font.Bangers
	cinChance.Text = "CHANCE: 1 IN 500,000,000"
	cinChance.TextColor3 = Color3.fromRGB(255, 80, 180)
	cinChance.TextSize = 28
	cinChance.Parent = cinBox
	CosmicUIJuice.ApplyResponsiveText(cinChance, 14, 28)

	local cinClaimBtn = Instance.new("TextButton")
	cinClaimBtn.Size = UDim2.new(0, 240, 0, 52)
	cinClaimBtn.Position = UDim2.new(0.5, -120, 1, -68)
	cinClaimBtn.BackgroundColor3 = Color3.fromRGB(0, 255, 170)
	cinClaimBtn.Font = Enum.Font.Bangers
	cinClaimBtn.Text = "CLAIM REWARD"
	cinClaimBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	cinClaimBtn.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
	cinClaimBtn.TextStrokeTransparency = 0.2
	cinClaimBtn.TextSize = 32
	cinClaimBtn.Parent = cinBox
	applyComicStyle(cinClaimBtn, 12, 4)
	CosmicUIJuice.ApplyResponsiveText(cinClaimBtn, 16, 32)

	cinClaimBtn.MouseButton1Click:Connect(function()
		CosmicSoundService.PlayUIClick()
		cinematicPopup.Visible = false
	end)

	return function(itemName: string, chanceStr: string, color: Color3)
		cinItem.Text = itemName
		cinItem.TextColor3 = color
		cinChance.Text = "CHANCE: " .. string.upper(chanceStr)
		cinematicPopup.Visible = true
		CosmicSoundService.PlayBassDrop()
	end
end
local triggerCinematicRoll = initCinematicPopup()

-- RÉCEPTION DE LA SYNCHRONISATION SERVEUR
dataSyncEvent.OnClientEvent:Connect(function(data)
	if data then
		currentData.Credits = data.Credits or 0
		currentData.Rebirths = data.Rebirths or 0
		currentData.AntimatterTokens = data.AntimatterTokens or 0
		currentData.Dimension = data.Dimension or 1
		currentData.Universe = data.Universe or 1
		currentData.Inventory = data.Inventory or {}
		currentData.EquippedUid = data.EquippedUid or ""
		currentData.EquippedUids = data.EquippedUids or (data.EquippedUid and { data.EquippedUid } or {})
		currentData.MaxEquippedSlots = data.MaxEquippedSlots or 2
		currentData.PityCounters = data.PityCounters or {}
		currentData.PityRare = data.PityRare or {}
		currentData.PityMythic = data.PityMythic or {}
		currentData.Codex = data.Codex or {}
		currentData.StoryQuestId = data.StoryQuestId or 1
		currentData.StoryQuestProgress = data.StoryQuestProgress or 0
		currentData.QuantumShards = data.QuantumShards or 0
		currentData.PackCrystals = data.PackCrystals or 0
		currentData.AutoCollectorEnabled = data.AutoCollectorEnabled or false
		currentData.OwnedPasses = data.OwnedPasses or {}
		currentData.TrialPasses = data.TrialPasses or {}
		currentData.UsedAFKTrial = data.UsedAFKTrial == true
		currentData.AFKTrialRemainingSec = tonumber(data.AFKTrialRemainingSec) or 0
		currentData.AFKTrialEndClock = if currentData.AFKTrialRemainingSec > 0 then (os.clock() + currentData.AFKTrialRemainingSec) else 0
		currentData.BaySlotLevels = data.BaySlotLevels or {}
		currentData.BattlePassXP = data.BattlePassXP or 0
		currentData.ForeverPackIndex = data.ForeverPackIndex or 1
		currentData.OwnedDroneTier = data.OwnedDroneTier or 1
		currentData.EquippedDroneTier = data.EquippedDroneTier or 1
		currentData.DroneUpgradeLevel = data.DroneUpgradeLevel or 0
		currentData.ActiveBuffs = data.ActiveBuffs or { ServerSuperLuckEndTime = 0, ServerSuperLuckSponsor = "" }
		currentData.ClaimedBPFree = data.ClaimedBPFree or {}
		currentData.ClaimedBPPremium = data.ClaimedBPPremium or {}
		currentData.StarterPackBought = data.StarterPackBought or false
		currentData.PaidRandomRestricted = data.PaidRandomRestricted or false
		LocalPlayer:SetAttribute("PaidRandomRestricted", currentData.PaidRandomRestricted)
		currentData.ClaimedMilestones = data.ClaimedMilestones or {}
		currentData.IsFeverActive = data.IsFeverActive or false
		currentData.ActiveExpeditions = data.ActiveExpeditions or {}
		if data.Upgrades then
			for k, v in pairs(data.Upgrades) do
				currentData.Upgrades[k] = v
			end
		end

		antimatterLabel.Text = NumberFormatter.Format(currentData.AntimatterTokens)

		local meter = data.FeverMeter or 0
		CosmicUIJuice.TweenProgressFill(feverFill, meter / 100)
		feverText.Text = string.format("FEVER %d%%!", meter)
		LocalPlayer:SetAttribute("CosmicDataSynced", true)
		if not isRolling then
			refreshUI()
		end
	end
end)

-- ANNONCES GLOBALES DU SERVEUR
globalAnnounceEvent.OnClientEvent:Connect(function(data: any, extraColor: Color3?)
	if not data then return end
	if typeof(data) == "string" then
		showGlobalBanner(data, extraColor or Color3.fromRGB(255, 215, 0))
		return
	end
	if typeof(data) == "table" and data.Text then
		local isLocal = (data.PlayerName == LocalPlayer.DisplayName or data.PlayerName == LocalPlayer.Name)
		if isLocal and not data.ShowToAll then return end
		local c = Color3.fromRGB(255, 215, 0)
		if typeof(data.TierColor) == "Color3" then
			c = data.TierColor
		elseif typeof(data.TierColor) == "table" then
			c = Color3.fromRGB(data.TierColor[1] or 255, data.TierColor[2] or 215, data.TierColor[3] or 0)
		end
		showGlobalBanner(data.Text, c)
		return
	end
	local isLocal = (data.PlayerName == LocalPlayer.DisplayName or data.PlayerName == LocalPlayer.Name)
	-- On ne spoil pas le joueur local qui a son propre écran de récapitulatif avec les félicitations et probabilités
	if isLocal then return end

	local color = data.HighlightColor or Color3.fromRGB(255, 215, 0)
	local announcement = string.format("📢 %s a obtenu %s (%s) !", tostring(data.PlayerName), tostring(data.ItemName), tostring(data.Chance or "Rare"))
	showGlobalBanner(announcement, color)
end)

if cosmicEventChangedEvent then
	cosmicEventChangedEvent.OnClientEvent:Connect(function(data: any)
		if not data then return end
		if data.Action == "Started" and data.BannerText then
			showGlobalBanner(data.BannerText, data.ThemeColor or Color3.fromRGB(255, 180, 40))
		end
	end)
end

feverEvent.OnClientEvent:Connect(function(active: boolean, duration: number)
	currentData.IsFeverActive = active
	local fGrad = feverFill:FindFirstChild("FeverGradient") :: UIGradient?
	if active then
		feverFill.Size = UDim2.new(1, 0, 1, 0)
		if fGrad then
			local pRed = CosmicUIJuice.CANDY_PALETTES.Red
			fGrad.Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, pRed.Top),
				ColorSequenceKeypoint.new(0.5, pRed.Mid),
				ColorSequenceKeypoint.new(1, pRed.Bot),
			})
		end
		feverText.Text = string.format("FEVER ×2.5! (%ds)", duration)
		feverVignette.Visible = true
		CosmicSoundService.StartNuclearAlarm()
	else
		feverText.Text = "FEVER 0%!"
		feverFill.Size = UDim2.new(0, 0, 1, 0)
		if fGrad then
			local pOrange = CosmicUIJuice.CANDY_PALETTES.Orange
			fGrad.Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, pOrange.Top),
				ColorSequenceKeypoint.new(0.5, pOrange.Mid),
				ColorSequenceKeypoint.new(1, pOrange.Bot),
			})
		end
		feverVignette.Visible = false
		CosmicSoundService.StopNuclearAlarm()
	end
	refreshUI()
end)

RunService.RenderStepped:Connect(function()
	local t = os.clock()
	for _, child in ipairs(Workspace:GetChildren()) do
		if child:IsA("Model") and (child.Name == "CosmicStation" or string.match(child.Name, "^CosmicStation_%d+$")) then
			local crushers = child:FindFirstChild("Crushers")
			if crushers then
				for _, bay in ipairs(crushers:GetChildren()) do
					local orb = bay:FindFirstChild("BlackHoleOrb") :: BasePart?
					local acc = bay:FindFirstChild("AccretionDisk") :: BasePart?
					if orb and acc and acc.Transparency < 0.9 then
						acc.CFrame = orb.CFrame * CFrame.Angles(0, t * 1.5, math.rad(90))
					end
				end
			end
		elseif child.Name == "CentralPlaza" then
			for _, desc in ipairs(child:GetDescendants()) do
				if desc:IsA("BasePart") and string.sub(desc.Name, 1, 16) == "SpinningDisplay_" then
					desc.CFrame = CFrame.new(desc.Position) * CFrame.Angles(0, t * 1.2, 0)
				end
			end
		end
	end
end)

do
	local ProximityPromptService = game:GetService("ProximityPromptService")
	ProximityPromptService.PromptTriggered:Connect(function(prompt: ProximityPrompt, playerWhoTriggered: Player)
		if playerWhoTriggered ~= LocalPlayer then return end
		local tab = prompt:GetAttribute("OpenDrawerTab")
		if typeof(tab) == "string" and tab ~= "" then
			CosmicSoundService.PlayUIClick()
			if setDrawerOpen then setDrawerOpen(true) end
			switchTab(tab)
			return
		end

		if prompt:GetAttribute("QuickRollCrate") == true then
			if isRolling then return end
			local dim = math.clamp(currentData.Dimension or 1, 1, 15)
			local orderedBoxes = BlackHolesConfig.GetOrderedBoxKeys()
			local boxId = orderedBoxes[dim] or "C1_Scrap"
			local boxDef = BlackHolesConfig.GetRollBox(boxId)
			if not boxDef then return end

			local cost = MonetizationConfig.GetCrystalPackCost(dim)
			if (currentData.PackCrystals or 0) < cost then
				CosmicSoundService.PlayUIClick()
				showDrawerToast(string.format("💎 Cristaux insuffisants : %d 💎 requis (Solde : %d 💎) !", cost, currentData.PackCrystals or 0), Color3.fromRGB(0, 240, 255))
				return
			end

			CosmicSoundService.PlayUIClick()
			isRolling = true
			rollWatchdogSeq += 1
			local mySeq = rollWatchdogSeq
			task.delay(30, function()
				if isRolling and rollWatchdogSeq == mySeq then
					isRolling = false
					pcall(function() caseOpeningFinishedEvent:FireServer() end)
					refreshUI()
				end
			end)

			local hasFastRoll = (currentData.OwnedPasses and currentData.OwnedPasses.FastAutoRoll == true) or (currentData.TrialPasses and currentData.TrialPasses.FastAutoRoll == true)
			local useTurboPrompt = hasFastRoll and isTurboMode
			local success, res = pcall(function()
				return rollBlackHoleFunction:InvokeServer(boxId, 1, useTurboPrompt)
			end)
			if success and res and res.Success and res.Items then
				local openOk = pcall(function()
					CaseOpeningService.PlayOpening(boxDef, res.Items, function()
						isRolling = false
						caseOpeningFinishedEvent:FireServer()
						refreshUI()
					end, useTurboPrompt)
				end)
				if not openOk then
					isRolling = false
					caseOpeningFinishedEvent:FireServer()
					refreshUI()
				end
			else
				isRolling = false
				caseOpeningFinishedEvent:FireServer()
				refreshUI()
				local errMsg = (res and res.Error) or "Décryptage impossible"
				showDrawerToast("❌ " .. tostring(errMsg), Color3.fromRGB(255, 90, 90))
			end
		end
	end)
end

MonetizationConfig.PrewarmAllDynamicPricesAsync(function()
	refreshUI()
end)

refreshUI()
print("[CosmicHUD] Phase 4 Audio-Visual & Black Holes Vault UI Loaded Successfully.")
