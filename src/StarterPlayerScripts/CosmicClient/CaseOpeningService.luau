--!strict
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")

local CosmicConfig = ReplicatedStorage:WaitForChild("CosmicConfig")
local BlackHolesConfig = require(CosmicConfig:WaitForChild("BlackHolesConfig"))
local DimensionsConfig = require(CosmicConfig:WaitForChild("DimensionsConfig"))
local MonetizationConfig = require(CosmicConfig:WaitForChild("MonetizationConfig"))
local MutationsModule = require(CosmicConfig:WaitForChild("Mutations"))
local CosmicSoundService = require(script.Parent:WaitForChild("CosmicSoundService"))
local CosmicUIJuice = require(script.Parent:WaitForChild("CosmicUIJuice"))

local CosmicNetwork = ReplicatedStorage:WaitForChild("CosmicNetwork")
local getPlayerDataFunction = CosmicNetwork:WaitForChild("GetPlayerDataFunction") :: RemoteFunction
local equipBlackHoleFunction = CosmicNetwork:WaitForChild("EquipBlackHoleFunction") :: RemoteFunction
local equipBestBlackHolesFunction = CosmicNetwork:WaitForChild("EquipBestBlackHolesFunction") :: RemoteFunction
local scrapBlackHoleFunction = CosmicNetwork:WaitForChild("ScrapBlackHoleFunction") :: RemoteFunction
local scrapDuplicatesFunction = CosmicNetwork:WaitForChild("ScrapDuplicatesFunction") :: RemoteFunction
local promptMonetizationFunction = CosmicNetwork:WaitForChild("PromptMonetizationFunction") :: RemoteFunction
local resolveContainmentFunction = CosmicNetwork:WaitForChild("ResolveContainmentFunction") :: RemoteFunction
local overloadBlackHoleFunction = CosmicNetwork:WaitForChild("OverloadBlackHoleFunction") :: RemoteFunction
local dataSyncEvent = CosmicNetwork:WaitForChild("DataSyncEvent") :: RemoteEvent

local CaseOpeningService = {}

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

-- Helper pour formater les nombres
local function formatNumber(n: number): string
	if n >= 1e12 then return string.format("%.1fT", n / 1e12)
	elseif n >= 1e9 then return string.format("%.1fB", n / 1e9)
	elseif n >= 1e6 then return string.format("%.1fM", n / 1e6)
	elseif n >= 1e3 then return string.format("%.1fK", n / 1e3)
	else return tostring(math.floor(n)) end
end

-- Résolution sécurisée des définitions d'un item
local function resolveItemDef(rawItem: any): any
	if not rawItem then return {} end
	local merged = table.clone(rawItem)
	local bhDef = (rawItem.Id and BlackHolesConfig.GetBlackHoleById(rawItem.Id))
	if bhDef then
		if not merged.Name then merged.Name = bhDef.Name end
		if not merged.Tier then merged.Tier = bhDef.Tier end
		if not merged.RarityName then merged.RarityName = bhDef.RarityName end
		if not merged.RarityColor then merged.RarityColor = bhDef.RarityColor end
		if not merged.SpawnInterval then merged.SpawnInterval = bhDef.SpawnInterval end
		if not merged.ItemLuckMultiplier then merged.ItemLuckMultiplier = bhDef.ItemLuckMultiplier end
		if not merged.DropValueMultiplier then merged.DropValueMultiplier = bhDef.DropValueMultiplier end
		if not merged.VisualColor then merged.VisualColor = bhDef.VisualColor end
		if not merged.AccretionColor then merged.AccretionColor = bhDef.AccretionColor end
		if not merged.ScrapValue then merged.ScrapValue = bhDef.ScrapValue end
	end
	if not merged.Name then merged.Name = tostring(rawItem.Id or "Singularité") end
	if not merged.Tier then merged.Tier = 1 end
	if not merged.RarityColor then merged.RarityColor = Color3.fromRGB(150, 150, 160) end
	if not merged.VisualColor then merged.VisualColor = Color3.fromRGB(20, 20, 20) end
	if not merged.AccretionColor then merged.AccretionColor = Color3.fromRGB(0, 220, 255) end
	if not merged.ScrapValue then
		merged.ScrapValue = BlackHolesConfig.GetScrapValue(merged.Id or "T1_Fissure", merged.Mutation)
	end
	if rawItem.Mutation and not merged.MutationBadge then
		local mutStyle = MutationsModule.GetThemedStyle(rawItem.Mutation)
		merged.MutationBadge = mutStyle.Badge
		merged.MutationName = mutStyle.Name
	end
	if rawItem.ExactOddsStr then
		merged.ExactOddsStr = rawItem.ExactOddsStr
	end
	if rawItem.Chance then
		merged.Chance = rawItem.Chance
		merged.ChanceNum = rawItem.ChanceNum
	elseif bhDef then
		local oddsNum, oddsStr = BlackHolesConfig.GetExactDropOdds(merged.Id, merged.Mutation, merged.RolledBoxId)
		merged.ExactOddsStr = merged.ExactOddsStr or oddsStr
		merged.Chance = oddsStr
		merged.ChanceNum = oddsNum
	else
		merged.Chance = "1 SUR 2"
		merged.ChanceNum = 2
	end
	merged.Purity = rawItem.Purity or 100.0
	merged.AnomalyRank = rawItem.AnomalyRank or "B"
	merged.AnomalyRankName = rawItem.AnomalyRankName or "Stable"
	merged.HaloDore = rawItem.HaloDore or (merged.AnomalyRank == "Z")
	merged.IsApex = rawItem.IsApex or (bhDef and bhDef.IsApex) or false
	if not merged.SolarMass and bhDef then
		local sMass = BlackHolesConfig.GetSolarMassAndPrefix(merged.Id, merged.Purity, merged.AnomalyRank)
		merged.SolarMass = sMass
	end

	local mutStyle = MutationsModule.GetThemedStyle(merged.Mutation)
	local baseMult = merged.DropValueMultiplier or merged.Tier or 1
	local mutMult = mutStyle.Multiplier or 1.0
	local purityFactor = (merged.Purity or 100.0) / 100.0
	merged.MutationMultiplier = rawItem.MutationMultiplier or mutMult
	merged.EffectiveMultiplier = baseMult * mutMult * purityFactor

	return merged
end

local function addComicTextStroke(lbl: TextLabel, thickness: number?)
	local ts = Instance.new("UIStroke")
	ts.Name = "ComicTextStroke"
	ts.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
	ts.Color = Color3.fromRGB(0, 0, 0)
	ts.Thickness = thickness or 2.2
	ts.Parent = lbl
end

-- Création ou réinitialisation de l'overlay plein écran
local function getOrCreateOverlay(): Frame?
	local hud = PlayerGui:WaitForChild("CosmicHUD", 10)
	if not hud then
		warn("[CaseOpeningService] CosmicHUD introuvable après 10s.")
		return nil
	end
	local old = hud:FindFirstChild("CaseOpeningOverlay")
	if old then old:Destroy() end

	local overlay = Instance.new("Frame")
	overlay.Name = "CaseOpeningOverlay"
	overlay.Size = UDim2.new(1, 0, 1, 0)
	overlay.Position = UDim2.new(0, 0, 0, 0)
	overlay.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	overlay.BackgroundTransparency = 0.10
	overlay.ZIndex = 150
	overlay.Parent = hud

	local bgGrad = Instance.new("UIGradient")
	bgGrad.Rotation = 135
	bgGrad.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(115, 72, 245)),
		ColorSequenceKeypoint.new(0.5, Color3.fromRGB(72, 42, 175)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(45, 22, 125)),
	})
	bgGrad.Parent = overlay

	return overlay
end

--------------------------------------------------------------------------------
-- PHASE 1 : SÉQUENCE DE DÉCRYPTAGE 3D CINÉMATIQUE
--------------------------------------------------------------------------------
local function playCapsuleCrack(overlay: Frame, boxDef: any, onDone: () -> ())
	local capsuleContainer = Instance.new("Frame")
	capsuleContainer.Name = "CapsuleContainer"
	capsuleContainer.Size = UDim2.new(1, 0, 1, 0)
	capsuleContainer.BackgroundTransparency = 1
	capsuleContainer.ZIndex = 152
	capsuleContainer.Parent = overlay

	local boxCol = boxDef.Color or Color3.fromRGB(0, 230, 255)

	local header = Instance.new("TextLabel")
	header.Size = UDim2.new(1, 0, 0, 48)
	header.Position = UDim2.new(0, 0, 0, 28)
	header.BackgroundTransparency = 1
	header.Font = Enum.Font.Bangers
	header.Text = "✨ OUVERTURE : " .. string.upper(boxDef.Name)
	header.TextColor3 = Color3.fromRGB(255, 255, 255)
	header.TextSize = 40
	header.ZIndex = 155
	header.Parent = capsuleContainer
	local hStroke = Instance.new("UIStroke")
	hStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
	hStroke.Color = Color3.fromRGB(0, 0, 0)
	hStroke.Thickness = 3.2
	hStroke.Parent = header

	local pityPill = CosmicUIJuice.CreateCandyBanner(capsuleContainer, UDim2.new(0, 520, 0, 34), UDim2.new(0.5, 0, 0, 82), "Indigo", nil, nil, 12, 2.5)
	pityPill.AnchorPoint = Vector2.new(0.5, 0)
	pityPill.ZIndex = 155

	local pityHeader = Instance.new("TextLabel")
	pityHeader.Size = UDim2.new(1, -16, 1, 0)
	pityHeader.Position = UDim2.new(0, 8, 0, 0)
	pityHeader.BackgroundTransparency = 1
	pityHeader.Font = Enum.Font.FredokaOne
	local pityThreshold = boxDef.PityMythicThreshold or 100
	local epicThreshold = boxDef.PityEpicThreshold or 25
	pityHeader.Text = string.format("🎯 PITY : Épique ≤%d tirages • Mythique ≤%d tirages", epicThreshold, pityThreshold)
	pityHeader.TextColor3 = Color3.fromRGB(255, 235, 110)
	pityHeader.TextSize = 18
	pityHeader.ZIndex = 157
	pityHeader.Parent = pityPill
	local phStroke = Instance.new("UIStroke")
	phStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
	phStroke.Color = Color3.fromRGB(0, 0, 0)
	phStroke.Thickness = 1.6
	phStroke.Parent = pityHeader

	local hint = Instance.new("TextLabel")
	hint.AnchorPoint = Vector2.new(0.5, 1)
	hint.Size = UDim2.new(0, 380, 0, 28)
	hint.Position = UDim2.new(0.5, 0, 1, -28)
	hint.BackgroundTransparency = 1
	hint.Font = Enum.Font.FredokaOne
	hint.Text = "Cliquez pour accélérer l'ouverture !"
	hint.TextColor3 = Color3.fromRGB(220, 245, 255)
	hint.TextSize = 19
	hint.ZIndex = 155
	hint.Parent = capsuleContainer

	-- Halo radial vibrant aux couleurs du coffre
	local outerGlow = Instance.new("Frame")
	outerGlow.AnchorPoint = Vector2.new(0.5, 0.5)
	outerGlow.Size = UDim2.new(0, 340, 0, 340)
	outerGlow.Position = UDim2.new(0.5, 0, 0.5, 10)
	outerGlow.BackgroundColor3 = boxCol
	outerGlow.BackgroundTransparency = 0.48
	outerGlow.BorderSizePixel = 0
	outerGlow.ZIndex = 153
	outerGlow.Parent = capsuleContainer
	Instance.new("UICorner", outerGlow).CornerRadius = UDim.new(1, 0)

	local chargeRing = Instance.new("Frame")
	chargeRing.AnchorPoint = Vector2.new(0.5, 0.5)
	chargeRing.Size = UDim2.new(0, 230, 0, 230)
	chargeRing.Position = UDim2.new(0.5, 0, 0.5, 10)
	chargeRing.BackgroundColor3 = boxCol:Lerp(Color3.new(1, 1, 1), 0.42)
	chargeRing.BackgroundTransparency = 0.28
	chargeRing.ZIndex = 154
	chargeRing.Parent = capsuleContainer
	local crCorner = Instance.new("UICorner", chargeRing)
	crCorner.CornerRadius = UDim.new(1, 0)
	local crStroke = Instance.new("UIStroke", chargeRing)
	crStroke.Thickness = 4.0
	crStroke.Color = Color3.fromRGB(255, 255, 255)
	crStroke.Transparency = 0.15

	-- Conteneur 3D centré avec UIScale pour un squash & stretch fluide
	local orb = Instance.new("Frame")
	orb.Name = "SingularityOrb"
	orb.AnchorPoint = Vector2.new(0.5, 0.5)
	orb.Size = UDim2.new(0, 210, 0, 210)
	orb.Position = UDim2.new(0.5, 0, 0.5, 10)
	orb.BackgroundTransparency = 1
	orb.ZIndex = 156
	orb.Parent = capsuleContainer

	local orbScale = Instance.new("UIScale")
	orbScale.Scale = 0.85
	orbScale.Parent = orb
	TweenService:Create(orbScale, TweenInfo.new(0.28, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
		Scale = 1.0,
	}):Play()

	local crateImg = Instance.new("ImageLabel")
	crateImg.Name = "CrateIcon"
	crateImg.Size = UDim2.new(1, 0, 1, 0)
	crateImg.Position = UDim2.new(0, 0, 0, 0)
	crateImg.BackgroundTransparency = 1
	crateImg.ScaleType = Enum.ScaleType.Fit
	crateImg.Image = CosmicUIJuice.GetCrateIcon(boxDef and boxDef.Id)
	crateImg.ZIndex = 157
	crateImg.Parent = orb

	local tiltAmp = 4.5
	local crateSpinConn: RBXScriptConnection? = nil
	local elapsed = 0
	crateSpinConn = RunService.RenderStepped:Connect(function(dt: number)
		if not crateImg.Parent then
			if crateSpinConn then crateSpinConn:Disconnect() end
			return
		end
		elapsed += dt
		local bobY = math.sin(elapsed * 4.0) * 6
		orb.Position = UDim2.new(0.5, 0, 0.5, 10 + bobY)
		crateImg.Rotation = math.sin(elapsed * 5.0) * tiltAmp
	end)

	local ringPulse = TweenService:Create(chargeRing, TweenInfo.new(0.45, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), {
		Size = UDim2.new(0, 232, 0, 232),
		BackgroundTransparency = 0.72,
	})
	ringPulse:Play()

	local isCracked = false
	local function triggerBreak()
		if isCracked then return end
		isCracked = true
		ringPulse:Cancel()
		tiltAmp = 10.0

		CosmicSoundService.PlayBassDrop()

		-- Squash puis pop élastique du coffre
		TweenService:Create(orbScale, TweenInfo.new(0.10, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Scale = 0.84,
		}):Play()
		task.delay(0.10, function()
			if orbScale.Parent then
				TweenService:Create(orbScale, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
					Scale = 1.24,
				}):Play()
			end
		end)

		-- Double onde de choc néon propre
		for idx = 1, 2 do
			local shockRing = Instance.new("Frame")
			shockRing.AnchorPoint = Vector2.new(0.5, 0.5)
			shockRing.Size = UDim2.new(0, 120, 0, 120)
			shockRing.Position = UDim2.new(0.5, 0, 0.5, 10)
			shockRing.BackgroundTransparency = 1
			shockRing.ZIndex = 160
			shockRing.Parent = capsuleContainer
			local srCorner = Instance.new("UICorner", shockRing)
			srCorner.CornerRadius = UDim.new(1, 0)
			local srStroke = Instance.new("UIStroke", shockRing)
			srStroke.Thickness = (idx == 1) and 4 or 2.5
			srStroke.Color = (idx == 1) and boxCol or Color3.fromRGB(255, 255, 255)
			local targetSz = (idx == 1) and 460 or 340
			local dur = (idx == 1) and 0.34 or 0.26
			TweenService:Create(shockRing, TweenInfo.new(dur, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				Size = UDim2.new(0, targetSz, 0, targetSz),
			}):Play()
			TweenService:Create(srStroke, TweenInfo.new(dur, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				Transparency = 1,
			}):Play()
		end

		-- 16 particules festives rayonnantes (étoiles + confettis Candy)
		local confettiColors = {
			boxCol,
			Color3.fromRGB(255, 225, 65),
			Color3.fromRGB(0, 240, 255),
			Color3.fromRGB(255, 90, 185),
			Color3.fromRGB(120, 255, 130),
		}
		for i = 1, 16 do
			local ang = (i - 1) * (math.pi / 8)
			local isStar = (i % 2 == 1)
			local dist = isStar and 210 or 165
			if isStar then
				local spark = Instance.new("ImageLabel")
				spark.AnchorPoint = Vector2.new(0.5, 0.5)
				spark.Size = UDim2.new(0, 30, 0, 30)
				spark.Position = UDim2.new(0.5, 0, 0.5, 10)
				spark.BackgroundTransparency = 1
				spark.Image = "rbxassetid://105733877552604"
				spark.ImageColor3 = confettiColors[((i - 1) % #confettiColors) + 1]
				spark.ZIndex = 161
				spark.Parent = capsuleContainer
				TweenService:Create(spark, TweenInfo.new(0.36, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
					Position = UDim2.new(0.5, math.cos(ang) * dist, 0.5, 10 + math.sin(ang) * dist),
					Size = UDim2.new(0, 10, 0, 10),
					Rotation = 120,
					ImageTransparency = 1,
				}):Play()
			else
				local dot = Instance.new("Frame")
				dot.AnchorPoint = Vector2.new(0.5, 0.5)
				dot.Size = UDim2.new(0, 14, 0, 14)
				dot.Position = UDim2.new(0.5, 0, 0.5, 10)
				dot.BackgroundColor3 = confettiColors[((i - 1) % #confettiColors) + 1]
				dot.ZIndex = 161
				dot.Parent = capsuleContainer
				Instance.new("UICorner", dot).CornerRadius = UDim.new(1, 0)
				TweenService:Create(dot, TweenInfo.new(0.34, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
					Position = UDim2.new(0.5, math.cos(ang) * dist, 0.5, 10 + math.sin(ang) * dist),
					Size = UDim2.new(0, 4, 0, 4),
					BackgroundTransparency = 1,
				}):Play()
			end
		end

		-- Flash doux aux couleurs de la boîte vers la roulette
		local flashFrame = Instance.new("Frame")
		flashFrame.Size = UDim2.new(1, 0, 1, 0)
		flashFrame.BackgroundColor3 = boxCol
		flashFrame.BackgroundTransparency = 0.65
		flashFrame.ZIndex = 166
		flashFrame.Parent = overlay
		TweenService:Create(flashFrame, TweenInfo.new(0.28, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			BackgroundTransparency = 1,
		}):Play()
		task.delay(0.30, function()
			if flashFrame.Parent then flashFrame:Destroy() end
		end)

		task.wait(0.32)
		if crateSpinConn then crateSpinConn:Disconnect() end
		capsuleContainer:Destroy()
		onDone()
	end

	local clickDetector = Instance.new("TextButton")
	clickDetector.Size = UDim2.new(1, 0, 1, 0)
	clickDetector.BackgroundTransparency = 1
	clickDetector.Text = ""
	clickDetector.ZIndex = 165
	clickDetector.Parent = capsuleContainer
	clickDetector.MouseButton1Click:Connect(triggerBreak)

	task.delay(0.55, function()
		if not isCracked then triggerBreak() end
	end)
end

--------------------------------------------------------------------------------
-- PHASE 2 : ROULETTES HORIZONTALES AVEC SCROLLINGFRAME VERTICAL
--------------------------------------------------------------------------------
local function playHorizontalRoulettes(
	overlay: Frame,
	boxDef: any,
	wonItems: { any },
	onCompleted: () -> (),
	totalBatchCount: number?
)
	local isSkipped = false

	-- Bouton SKIP / FAST ROLL
	local skipBtn = Instance.new("TextButton")
	skipBtn.Size = CosmicUIJuice.IsTouchDevice() and UDim2.new(0, 156, 0, 44) or UDim2.new(0, 150, 0, 36)
	skipBtn.Position = UDim2.new(1, -170, 0, 18)
	skipBtn.BackgroundColor3 = Color3.fromRGB(255, 50, 80)
	skipBtn.Font = Enum.Font.Bangers
	skipBtn.Text = "⚡ FAST ROLL / SKIP"
	skipBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	skipBtn.TextSize = 20
	skipBtn.ZIndex = 180
	skipBtn.Parent = overlay
	applyComicStyle(skipBtn, 8, 3)

	local vp = CosmicUIJuice.GetLogicalViewport()
	local isSingle = (#wonItems == 1)
	local lanesMaxW = math.clamp(math.floor(vp.X * 0.96), 540, 1520)
	local availH = math.max(240, vp.Y - 96)

	local header = Instance.new("TextLabel")
	header.Size = UDim2.new(1, -360, 0, 44)
	header.Position = UDim2.new(0, 180, 0, 16)
	header.BackgroundTransparency = 1
	header.Font = Enum.Font.Bangers
	header.Text = if totalBatchCount and totalBatchCount > #wonItems
		then string.format("TOP %d SHOWCASE (%dx %s)...", #wonItems, totalBatchCount, string.upper(boxDef.Name))
		else string.format("OUVERTURE DE %d %s...", #wonItems, string.upper(boxDef.Name))
	header.TextColor3 = boxDef.Color
	header.TextSize = 38
	header.ZIndex = 170
	header.Parent = overlay
	addComicTextStroke(header, 3.0)
	CosmicUIJuice.ApplyResponsiveText(header, 20, 38)

	local laneHeight = isSingle
		and math.clamp(math.floor(availH * 0.72), 260, 440)
		or math.clamp(math.floor((availH - (#wonItems - 1) * 10) / math.max(1, #wonItems)), 96, 220)
	local cardWidth = isSingle
		and math.clamp(math.floor(laneHeight * 0.76), 190, 320)
		or math.clamp(math.floor(laneHeight * 0.85), 88, 200)
	local cardPadding = isSingle and 16 or 10
	local step = cardWidth + cardPadding
	local winningIndex = 34
	local totalCards = 42

	local function attachCard3DVisual(parentCard: Frame, bh: any, orbSz: number, yPos: number, use3D: boolean, mutStyle: any)
		local rCol = (mutStyle and mutStyle.PrimaryColor) or bh.RarityColor or Color3.fromRGB(180, 180, 200)
		local glowRing = Instance.new("Frame")
		glowRing.Size = UDim2.new(0, orbSz + 10, 0, orbSz + 10)
		glowRing.Position = UDim2.new(0.5, -(orbSz + 10) / 2, 0, yPos - 5)
		glowRing.BackgroundColor3 = rCol
		glowRing.BackgroundTransparency = 0.60
		glowRing.ZIndex = 165
		glowRing.Parent = parentCard
		local grCorner = Instance.new("UICorner", glowRing)
		grCorner.CornerRadius = UDim.new(1, 0)

		local bhImg = Instance.new("ImageLabel")
		bhImg.Size = UDim2.new(0, orbSz + 6, 0, orbSz + 6)
		bhImg.Position = UDim2.new(0.5, -(orbSz + 6) / 2, 0, yPos - 3)
		bhImg.BackgroundTransparency = 1
		bhImg.ScaleType = Enum.ScaleType.Fit
		bhImg.Image = CosmicUIJuice.GetBlackHoleIcon(bh.Id)
		bhImg.ZIndex = 166
		bhImg.Parent = parentCard

		if bh.Tier then
			local gradeLbl = Instance.new("TextLabel")
			gradeLbl.Size = UDim2.new(0, isSingle and 42 or 30, 0, isSingle and 16 or 12)
			gradeLbl.Position = UDim2.new(0, 4, 0, 4)
			gradeLbl.BackgroundColor3 = Color3.fromRGB(12, 16, 30)
			gradeLbl.BackgroundTransparency = 0.2
			gradeLbl.Font = Enum.Font.FredokaOne
			gradeLbl.Text = bh.IsApex and "APEX" or ("G" .. tostring(bh.Tier))
			gradeLbl.TextColor3 = rCol
			gradeLbl.TextSize = isSingle and 14 or 12
			gradeLbl.ZIndex = 167
			gradeLbl.Parent = parentCard
			local gCorner = Instance.new("UICorner", gradeLbl)
			gCorner.CornerRadius = UDim.new(0, 4)
		end
	end

	-- CONTENEUR SCROLLABLE CENTRÉ : occupe quasiment tout l'écran au milieu
	local totalLanesH = #wonItems * (laneHeight + 10)
	local startY = math.max(8, math.floor((availH - totalLanesH) / 2))
	local lanesContainer = Instance.new("ScrollingFrame")
	lanesContainer.Name = "LanesContainer"
	lanesContainer.AnchorPoint = Vector2.new(0.5, 0.5)
	lanesContainer.Size = UDim2.new(0, lanesMaxW, 0, availH)
	lanesContainer.Position = UDim2.new(0.5, 0, 0.53, 0)
	lanesContainer.BackgroundTransparency = 1
	lanesContainer.ScrollBarThickness = 8
	lanesContainer.ScrollBarImageColor3 = Color3.fromRGB(255, 215, 0)
	lanesContainer.ScrollingDirection = Enum.ScrollingDirection.Y
	lanesContainer.ClipsDescendants = true
	lanesContainer.ZIndex = 160
	lanesContainer.CanvasSize = UDim2.new(0, 0, 0, math.max(availH, totalLanesH + 20))
	lanesContainer.Parent = overlay

	local lanesConstraint = Instance.new("UISizeConstraint")
	lanesConstraint.MaxSize = Vector2.new(lanesMaxW, availH)
	lanesConstraint.Parent = lanesContainer

	local catalog = (BlackHolesConfig.GetBlackHoles and BlackHolesConfig.GetBlackHoles())
		or (BlackHolesConfig.GetCatalog and BlackHolesConfig.GetCatalog())
		or {}
	local boxProbabilities = (boxDef and boxDef.Probabilities) or {}
	local boxTeasers = {}
	for _, p in ipairs(boxProbabilities) do
		if p.TierId then
			local bList = BlackHolesConfig.GetBlackHolesByTier and BlackHolesConfig.GetBlackHolesByTier(p.TierId)
			if bList and #bList > 0 then
				for _, b in ipairs(bList) do
					table.insert(boxTeasers, b)
				end
			else
				local b = BlackHolesConfig.GetBlackHoleByTier(p.TierId)
				if b then table.insert(boxTeasers, b) end
			end
		elseif p.ApexId then
			local b = BlackHolesConfig.GetBlackHoleById(p.ApexId)
			if b then table.insert(boxTeasers, b) end
		end
	end
	if #boxTeasers == 0 then
		for _, b in pairs(catalog) do
			table.insert(boxTeasers, b)
		end
	end

	local tweensToFinish = {}
	local tickConn: RBXScriptConnection? = nil

	local function cleanupRoulette()
		if tickConn then
			tickConn:Disconnect()
			tickConn = nil
		end
		for _, tw in ipairs(tweensToFinish) do
			tw:Cancel()
		end
	end

	skipBtn.MouseButton1Click:Connect(function()
		if isSkipped then return end
		isSkipped = true
		cleanupRoulette()
		onCompleted()
	end)

	local primaryStrip: Frame? = nil
	local primaryNeedle: Frame? = nil

	local reelCenterPx = (lanesMaxW - 14) / 2
	for laneIdx, item in ipairs(wonItems) do
		local laneY = startY + (laneIdx - 1) * (laneHeight + 10)

		local reelWindow = Instance.new("Frame")
		reelWindow.Name = "ReelWindow_" .. laneIdx
		reelWindow.Size = UDim2.new(1, -14, 0, laneHeight)
		reelWindow.Position = UDim2.new(0, 0, 0, laneY)
		reelWindow.BackgroundColor3 = Color3.fromRGB(22, 14, 54)
		reelWindow.ClipsDescendants = true
		reelWindow.ZIndex = 162
		reelWindow.Parent = lanesContainer
		applyComicStyle(reelWindow, 12, 3.5)

		-- Viseur / Needle centrale style CS:GO
		local needle = Instance.new("Frame")
		needle.Size = UDim2.new(0, 6, 1, 8)
		needle.Position = UDim2.new(0.5, -3, 0, -4)
		needle.BackgroundColor3 = Color3.fromRGB(255, 215, 0)
		needle.ZIndex = 168
		needle.Parent = reelWindow
		local nCorner = Instance.new("UICorner", needle)
		nCorner.CornerRadius = UDim.new(0, 3)

		local topPin = Instance.new("TextLabel")
		topPin.Size = UDim2.new(0, 28, 0, 22)
		topPin.Position = UDim2.new(0.5, -14, 0, -2)
		topPin.BackgroundTransparency = 1
		topPin.Font = Enum.Font.FredokaOne
		topPin.Text = "▼"
		topPin.TextColor3 = Color3.fromRGB(255, 225, 40)
		topPin.TextSize = 24
		topPin.ZIndex = 169
		topPin.Parent = reelWindow

		-- Ruban horizontal
		local strip = Instance.new("Frame")
		strip.Name = "Strip"
		strip.Size = UDim2.new(0, totalCards * step, 1, 0)
		strip.Position = UDim2.new(0, 0, 0, 0)
		strip.BackgroundTransparency = 1
		strip.ZIndex = 163
		strip.Parent = reelWindow
		if laneIdx == 1 then
			primaryStrip = strip
			primaryNeedle = needle
		end

		for i = 1, totalCards do
			local bh: any
			if i == winningIndex then
				bh = item
			elseif i == winningIndex + 1 and #boxTeasers >= 2 then
				-- Effet Near-Miss Dopamine : place un Mythique/Rare juste à droite de l'aiguille
				bh = boxTeasers[math.max(1, #boxTeasers - 1)] or item
			else
				local pick = boxTeasers[math.random(1, #boxTeasers)]
				bh = pick or item
			end

			local c = Instance.new("Frame")
			c.Size = UDim2.new(0, cardWidth, 1, -8)
			c.Position = UDim2.new(0, (i - 1) * step + 4, 0, 4)
			local isWinMut = (i == winningIndex and bh.Mutation and bh.Mutation ~= "Normal")
			local winMutStyle = isWinMut and MutationsModule.GetThemedStyle(bh.Mutation) or nil

			c.BackgroundColor3 = winMutStyle and winMutStyle.CardBackgroundColor or Color3.fromRGB(36, 26, 86)
			c.ZIndex = 164
			c.Parent = strip
			applyComicStyle(c, 8, isWinMut and 3 or 2)
			CosmicUIJuice.ApplyGlossGradient(c)

			local cStroke = c:FindFirstChildOfClass("UIStroke")
			if cStroke then
				cStroke.Color = winMutStyle and winMutStyle.StrokeColor or (bh.RarityColor or Color3.fromRGB(150, 150, 150))
			end

			local orbSz = math.floor(cardWidth * (isSingle and 0.66 or 0.58))
			local use3D = isSingle or (#wonItems <= 4) or (i == winningIndex) or (i == winningIndex + 1) or ((bh.Tier or 1) >= 4)
			attachCard3DVisual(c, bh, orbSz, math.floor(laneHeight * 0.14), use3D, winMutStyle)

			local tLabel = Instance.new("TextLabel")
			tLabel.Size = UDim2.new(1, -8, 0, isSingle and 42 or 24)
			tLabel.Position = UDim2.new(0, 4, 1, isSingle and -46 or -26)
			tLabel.BackgroundTransparency = 1
			tLabel.Font = Enum.Font.FredokaOne
			local mutPrefix = (winMutStyle and winMutStyle.Badge ~= "") and (winMutStyle.Badge .. " ") or ""
			tLabel.Text = mutPrefix .. (bh.Name or "Singularité")
			tLabel.TextColor3 = winMutStyle and winMutStyle.PrimaryColor or (bh.RarityColor or Color3.fromRGB(255, 255, 255))
			tLabel.TextScaled = true
			tLabel.ZIndex = 165
			tLabel.Parent = c
		end

		-- Animation de défilement horizontal fluide style CS:GO (Quint.Out + léger décalage réaliste)
		local winningCenterPx = (winningIndex - 1) * step + (cardWidth / 2) + 4
		local subOffset = math.random(-math.floor(cardWidth * 0.22), math.floor(cardWidth * 0.22))
		local targetX = reelCenterPx - winningCenterPx + subOffset
		local duration = isSingle and 4.3 or (3.4 + (laneIdx * 0.04))

		local tweenInfo = TweenInfo.new(duration, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
		local tween = TweenService:Create(strip, tweenInfo, {
			Position = UDim2.new(0, targetX, 0, 0)
		})
		table.insert(tweensToFinish, tween)
		tween:Play()
	end

	-- Tick CS:GO synchronisé image par image sur le passage réel des cartes sous l'aiguille
	local lastTickCardIdx = -1
	tickConn = RunService.RenderStepped:Connect(function()
		if isSkipped or not primaryStrip or not primaryStrip.Parent then
			if tickConn then
				tickConn:Disconnect()
				tickConn = nil
			end
			return
		end
		local curX = primaryStrip.Position.X.Offset
		local curCardIdx = math.floor((reelCenterPx - curX) / step) + 1
		if curCardIdx ~= lastTickCardIdx and curCardIdx >= 1 then
			lastTickCardIdx = curCardIdx
			CosmicSoundService.PlayCaseTick()
			if primaryNeedle and primaryNeedle.Parent then
				primaryNeedle.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
				primaryNeedle.Size = UDim2.new(0, 10, 1, 12)
				TweenService:Create(primaryNeedle, TweenInfo.new(0.08, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
					BackgroundColor3 = Color3.fromRGB(255, 215, 0),
					Size = UDim2.new(0, 6, 1, 8),
				}):Play()
			end
		end
	end)

	task.delay(isSingle and 4.45 or (3.6 + #wonItems * 0.04), function()
		if not isSkipped then
			cleanupRoulette()
			CosmicSoundService.PlayPurchaseSuccess()
			onCompleted()
		end
	end)
end

--------------------------------------------------------------------------------
-- PHASE 2B : CINÉMATIQUE BRISURE D'ÉCRAN (SCREEN-SHATTER) POUR RARETÉS ÉLEVÉES
--------------------------------------------------------------------------------
local function playScreenShatterCutscene(overlay: Frame, item: any, onDone: () -> ())
	overlay:ClearAllChildren()
	local accentColor = item.RarityColor or Color3.fromRGB(255, 215, 0)

	local bg = Instance.new("Frame")
	bg.Size = UDim2.new(1, 0, 1, 0)
	bg.BackgroundColor3 = Color3.fromRGB(4, 4, 10)
	bg.BackgroundTransparency = 0.05
	bg.ZIndex = 200
	bg.Parent = overlay

	-- Flash blanc initial
	local flash = Instance.new("Frame")
	flash.Size = UDim2.new(1, 0, 1, 0)
	flash.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	flash.BackgroundTransparency = 0.1
	flash.ZIndex = 220
	flash.Parent = overlay
	CosmicSoundService.PlayCaseOpen()
	TweenService:Create(flash, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		BackgroundTransparency = 1,
	}):Play()

	-- Éclats de verre / espace-temps qui explosent vers l'extérieur
	local shards: { Frame } = {}
	for i = 1, 14 do
		local shard = Instance.new("Frame")
		shard.AnchorPoint = Vector2.new(0.5, 0.5)
		shard.Size = UDim2.new(0, math.random(70, 160), 0, math.random(40, 110))
		shard.Position = UDim2.new(0.5 + (math.random() - 0.5) * 0.25, 0, 0.5 + (math.random() - 0.5) * 0.25, 0)
		shard.Rotation = math.random(-65, 65)
		shard.BackgroundColor3 = accentColor
		shard.BackgroundTransparency = 0.35
		shard.ZIndex = 205
		shard.Parent = bg

		local sStroke = Instance.new("UIStroke")
		sStroke.Thickness = 2.5
		sStroke.Color = Color3.fromRGB(255, 255, 255)
		sStroke.Parent = shard

		local angle = (i / 14) * math.pi * 2 + (math.random() - 0.5) * 0.3
		local targetX = 0.5 + math.cos(angle) * 0.85
		local targetY = 0.5 + math.sin(angle) * 0.85
		TweenService:Create(shard, TweenInfo.new(1.15, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out), {
			Position = UDim2.new(targetX, 0, targetY, 0),
			Rotation = shard.Rotation + math.random(-90, 90),
			BackgroundTransparency = 1,
		}):Play()
		table.insert(shards, shard)
	end

	local oddsStr = tostring(item.ExactOddsStr or item.Chance or "1 SUR 100")
	local massVal = item.SolarMass or 120
	local massStr = if massVal >= 100 then tostring(math.floor(massVal)) else string.format("%.1f", massVal)

	local oddsLbl = Instance.new("TextLabel")
	oddsLbl.AnchorPoint = Vector2.new(0.5, 0.5)
	oddsLbl.Size = UDim2.new(0.9, 0, 0, 64)
	oddsLbl.Position = UDim2.new(0.5, 0, 0.42, 0)
	oddsLbl.BackgroundTransparency = 1
	oddsLbl.Font = Enum.Font.Bangers
	oddsLbl.Text = string.format("★ %s • %s ★", string.upper(tostring(item.RarityName or "MYTHIQUE")), oddsStr)
	oddsLbl.TextColor3 = Color3.fromRGB(255, 255, 255)
	oddsLbl.TextSize = 44
	oddsLbl.TextStrokeColor3 = accentColor
	oddsLbl.TextStrokeTransparency = 0.1
	oddsLbl.ZIndex = 215
	oddsLbl.Parent = bg

	local nameLbl = Instance.new("TextLabel")
	nameLbl.AnchorPoint = Vector2.new(0.5, 0.5)
	nameLbl.Size = UDim2.new(0.9, 0, 0, 54)
	nameLbl.Position = UDim2.new(0.5, 0, 0.53, 0)
	nameLbl.BackgroundTransparency = 1
	nameLbl.Font = Enum.Font.Bangers
	nameLbl.Text = string.format("%s [%s] • 🪐 %s M☉", string.upper(tostring(item.Name or "SINGULARITÉ")), tostring(item.AnomalyRank or "S"), massStr)
	nameLbl.TextColor3 = accentColor
	nameLbl.TextSize = 32
	nameLbl.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
	nameLbl.TextStrokeTransparency = 0.1
	nameLbl.ZIndex = 215
	nameLbl.Parent = bg

	pcall(function()
		oddsLbl.TextSize = 54
		TweenService:Create(oddsLbl, TweenInfo.new(0.28, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
			TextSize = 44,
		}):Play()
		CosmicSoundService.PlayPurchaseSuccess()
	end)

	task.delay(1.55, function()
		if bg and bg.Parent then
			bg:Destroy()
		end
		if flash and flash.Parent then
			flash:Destroy()
		end
		onDone()
	end)
end

--------------------------------------------------------------------------------
-- PHASE 2C : MINI-JEU FISCH GRAVITY CONTAINMENT BAR
--------------------------------------------------------------------------------
local function playGravityContainment(overlay: Frame, item: any, onDone: () -> (), wonItems: { any }?)
	overlay:ClearAllChildren()
	local accentColor = item.RarityColor or Color3.fromRGB(255, 80, 140)

	local panel = Instance.new("Frame")
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Size = UDim2.new(0, 520, 0, 230)
	panel.Position = UDim2.new(0.5, 0, 0.5, 0)
	panel.BackgroundColor3 = Color3.fromRGB(16, 16, 28)
	panel.ZIndex = 205
	panel.Parent = overlay
	applyComicStyle(panel, 14, 3)

	local title = Instance.new("TextLabel")
	title.Size = UDim2.new(1, -24, 0, 36)
	title.Position = UDim2.new(0, 12, 0, 10)
	title.BackgroundTransparency = 1
	title.Font = Enum.Font.Bangers
	title.Text = string.format("⚡ CONFINEMENT GRAVITATIONNEL : %s", string.upper(tostring(item.Name or "SINGULARITÉ")))
	title.TextColor3 = accentColor
	title.TextSize = 23
	title.ZIndex = 206
	title.Parent = panel

	local sub = Instance.new("TextLabel")
	sub.Size = UDim2.new(1, -24, 0, 24)
	sub.Position = UDim2.new(0, 12, 0, 44)
	sub.BackgroundTransparency = 1
	sub.Font = Enum.Font.Bangers
	sub.Text = CosmicUIJuice.IsTouchDevice()
		and "MAINTIENS [APPUYER] (>= 65%) pour stabiliser (Rang A/S/Z + 20% Mutation) ou PERDS l'anomalie !"
		or "MAINTIENS [CLIC / ESPACE] (>= 65%) pour stabiliser (Rang A/S/Z + 20% Mutation) ou PERDS l'anomalie !"
	sub.TextColor3 = Color3.fromRGB(220, 235, 255)
	sub.TextSize = 13
	sub.ZIndex = 206
	sub.Parent = panel

	local track = Instance.new("Frame")
	track.Size = UDim2.new(1, -40, 0, 44)
	track.Position = UDim2.new(0, 20, 0, 84)
	track.BackgroundColor3 = Color3.fromRGB(8, 10, 18)
	track.ZIndex = 206
	track.Parent = panel
	applyComicStyle(track, 8, 2)

	local zoneWidth = if item.IsApex then 0.28 else 0.35
	local zone = Instance.new("Frame")
	zone.Size = UDim2.new(zoneWidth, 0, 1, -6)
	zone.Position = UDim2.new(0.5 - zoneWidth * 0.5, 0, 0, 3)
	zone.BackgroundColor3 = Color3.fromRGB(0, 230, 170)
	zone.BackgroundTransparency = 0.25
	zone.ZIndex = 207
	zone.Parent = track
	local zCorner = Instance.new("UICorner")
	zCorner.CornerRadius = UDim.new(0, 6)
	zCorner.Parent = zone

	local core = Instance.new("Frame")
	core.AnchorPoint = Vector2.new(0.5, 0.5)
	core.Size = UDim2.new(0, 18, 0, 34)
	core.Position = UDim2.new(0.5, 0, 0.5, 0)
	core.BackgroundColor3 = accentColor
	core.ZIndex = 208
	core.Parent = track
	applyComicStyle(core, 6, 2)

	local progBg = Instance.new("Frame")
	progBg.Size = UDim2.new(1, -40, 0, 22)
	progBg.Position = UDim2.new(0, 20, 0, 146)
	progBg.BackgroundColor3 = Color3.fromRGB(10, 10, 18)
	progBg.ZIndex = 206
	progBg.Parent = panel
	applyComicStyle(progBg, 6, 1.5)

	local progFill = Instance.new("Frame")
	progFill.Size = UDim2.new(0.40, 0, 1, 0)
	progFill.BackgroundColor3 = Color3.fromRGB(255, 215, 0)
	progFill.ZIndex = 207
	progFill.Parent = progBg
	local pfCorner = Instance.new("UICorner")
	pfCorner.CornerRadius = UDim.new(0, 6)
	pfCorner.Parent = progFill

	local timerLbl = Instance.new("TextLabel")
	timerLbl.Size = UDim2.new(1, -40, 0, 24)
	timerLbl.Position = UDim2.new(0, 20, 0, 180)
	timerLbl.BackgroundTransparency = 1
	timerLbl.Font = Enum.Font.Bangers
	timerLbl.Text = "CONFINEMENT : 40%  •  5.4s"
	timerLbl.TextColor3 = Color3.fromRGB(255, 230, 120)
	timerLbl.TextSize = 18
	timerLbl.ZIndex = 206
	timerLbl.Parent = panel

	local holding = false
	local inBegan = UserInputService.InputBegan:Connect(function(input, gp)
		if input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch
			or input.KeyCode == Enum.KeyCode.Space
			or input.KeyCode == Enum.KeyCode.ButtonA then
			if gp and input.KeyCode == Enum.KeyCode.Space then
				if UserInputService:GetFocusedTextBox() then return end
			end
			holding = true
		end
	end)
	local inEnded = UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch
			or input.KeyCode == Enum.KeyCode.Space
			or input.KeyCode == Enum.KeyCode.ButtonA then
			holding = false
		end
	end)

	local duration = 5.4
	local zonePos = 0.5 - zoneWidth * 0.5
	local zoneVel = 0.0
	local corePos = 0.5
	local coreDir = if math.random() < 0.5 then 1 else -1
	local coreSpeed = if item.IsApex then 1.05 else 0.78
	local progress = 0.40
	local nextFlipCooldown = 0.55
	local elapsed = 0
	local finished = false

	local conn: RBXScriptConnection
	conn = RunService.RenderStepped:Connect(function(dt: number)
		if finished or not overlay.Parent then
			if not finished and not overlay.Parent and item.Uid then
				finished = true
				task.spawn(function()
					pcall(function()
						resolveContainmentFunction:InvokeServer(item.Uid, false)
					end)
				end)
			end
			if conn then conn:Disconnect() end
			inBegan:Disconnect()
			inEnded:Disconnect()
			return
		end
		elapsed += dt

		if (holding and zoneVel < 0) or (not holding and zoneVel > 0) then
			zoneVel *= math.max(0, 1 - dt * 10)
		end
		local accel = if holding then 3.2 else -3.0
		zoneVel = math.clamp(zoneVel + accel * dt, -1.05, 1.05)
		zonePos += zoneVel * dt
		if zonePos < 0 then
			zonePos = 0
			zoneVel = math.max(0, -zoneVel * 0.25)
		elseif zonePos > (1 - zoneWidth) then
			zonePos = 1 - zoneWidth
			zoneVel = math.min(0, -zoneVel * 0.25)
		end

		nextFlipCooldown -= dt
		if nextFlipCooldown <= 0 and math.random() < dt * 0.85 then
			coreDir = -coreDir
			nextFlipCooldown = 0.45
		end
		corePos += (coreDir * 0.40 * coreSpeed + math.sin(elapsed * 2.5 * coreSpeed) * 0.14) * dt
		if corePos < 0.06 then
			corePos = 0.06
			coreDir = 1
			nextFlipCooldown = 0.35
		elseif corePos > 0.94 then
			corePos = 0.94
			coreDir = -1
			nextFlipCooldown = 0.35
		end

		local inside = corePos >= zonePos and corePos <= (zonePos + zoneWidth)
		if inside then
			progress = math.min(1.0, progress + 0.48 * dt)
			zone.BackgroundColor3 = Color3.fromRGB(0, 255, 170)
		elseif elapsed > 0.55 then
			progress = math.max(0.0, progress - 0.15 * dt)
			zone.BackgroundColor3 = Color3.fromRGB(255, 80, 95)
		else
			zone.BackgroundColor3 = Color3.fromRGB(255, 215, 70)
		end

		zone.Position = UDim2.new(zonePos, 0, 0, 3)
		core.Position = UDim2.new(corePos, 0, 0.5, 0)
		progFill.Size = UDim2.new(progress, 0, 1, 0)
		timerLbl.Text = string.format("CONFINEMENT : %d%%  •  %.1fs", math.floor(progress * 100), math.max(0, duration - elapsed))

		if progress >= 1.0 or elapsed >= duration then
			finished = true
			conn:Disconnect()
			inBegan:Disconnect()
			inEnded:Disconnect()

			local won = progress >= 0.65
			local lostTriggered = false
			if item.Uid then
				local ok, res = pcall(function()
					return resolveContainmentFunction:InvokeServer(item.Uid, won)
				end)
				if ok and res and res.Success then
					if res.Lost == true then
						lostTriggered = true
						local lostSet: { [string]: boolean } = {}
						for _, lUid in ipairs(res.LostUids or { item.Uid }) do
							lostSet[lUid] = true
						end
						if wonItems then
							for idx = #wonItems, 1, -1 do
								if wonItems[idx] and lostSet[wonItems[idx].Uid] then
									table.remove(wonItems, idx)
								end
							end
						end
						timerLbl.Text = string.format("💥 CONFINEMENT ÉCHOUÉ ! +%d Shards • +%d 💎", res.ConsolationShards or 3, res.ConsolationCrystals or 2)
						timerLbl.TextColor3 = Color3.fromRGB(255, 90, 90)
					else
						local updatedMap = res.UpdatedItems or {}
						if wonItems then
							for _, it in ipairs(wonItems) do
								local uInfo = updatedMap[it.Uid]
								if uInfo then
									it.Purity = uInfo.Purity or it.Purity
									it.AnomalyRank = uInfo.AnomalyRank or it.AnomalyRank
									it.HaloDore = uInfo.HaloDore
									if uInfo.Mutation then
										it.Mutation = uInfo.Mutation
										it.MutationId = uInfo.MutationId or uInfo.Mutation
										it.MutationName = uInfo.MutationName or it.MutationName
										it.MutationBadge = uInfo.MutationBadge or it.MutationBadge
										it.MutationMultiplier = uInfo.MutationMultiplier or it.MutationMultiplier
									end
									if uInfo.SolarMass then it.SolarMass = uInfo.SolarMass end
									if uInfo.SizePrefix then it.SizePrefix = uInfo.SizePrefix end
									if uInfo.QuirkLabel then it.QuirkLabel = uInfo.QuirkLabel end
									if uInfo.ExactOddsStr then
										it.ExactOddsStr = uInfo.ExactOddsStr
										it.Chance = uInfo.Chance
										it.ChanceNum = uInfo.ChanceNum
									end
									local baseMult = it.DropValueMultiplier or it.Tier or 1
									local mutMult = it.MutationMultiplier or 1.0
									it.EffectiveMultiplier = baseMult * mutMult * ((it.Purity or 100.0) / 100.0)
								end
							end
						end
						item.Purity = res.Purity or item.Purity
						item.AnomalyRank = res.AnomalyRank or item.AnomalyRank
						item.HaloDore = res.HaloDore
						if res.SolarMass then item.SolarMass = res.SolarMass end
						if res.SizePrefix then item.SizePrefix = res.SizePrefix end
						if res.QuirkLabel then item.QuirkLabel = res.QuirkLabel end
					end
				end
			end
			if won and not lostTriggered then
				CosmicSoundService.PlayPurchaseSuccess()
				onDone()
			elseif lostTriggered then
				task.delay(1.1, onDone)
			else
				onDone()
			end
		end
	end)
end

--------------------------------------------------------------------------------
-- PHASE 3 : ÉCRAN RÉCAPITULATIF CLASSÉ AVEC TRI, FILTRES & RECYCLAGE DYNAMIQUE
--------------------------------------------------------------------------------
local function getCandyPaletteForItem(item: any): string
	if not item then
		return "Slate"
	end
	if item.IsApex then
		return "Red"
	end
	if item.HaloDore or item.AnomalyRank == "Z" then
		return "Gold"
	end
	if item.Mutation == "Antimatter" then
		return "Antimatter"
	end
	local rName = string.lower(tostring(item.RarityName or ""))
	if string.find(rName, "apex") then
		return "Red"
	elseif string.find(rName, "myth") or string.find(rName, "légend") or string.find(rName, "legend") then
		return "Gold"
	elseif string.find(rName, "épique") or string.find(rName, "epique") or string.find(rName, "epic") then
		return "Violet"
	elseif string.find(rName, "rare") then
		return "Blue"
	elseif string.find(rName, "inhabit") or string.find(rName, "uncommon") then
		return "Cyan"
	end
	local t = item.Tier or 1
	if t >= 25 then
		return "Red"
	elseif t >= 18 then
		return "Gold"
	elseif t >= 12 then
		return "Orange"
	elseif t >= 8 then
		return "Pink"
	elseif t >= 5 then
		return "Violet"
	elseif t >= 3 then
		return "Blue"
	elseif t >= 2 then
		return "Cyan"
	end
	return "Slate"
end

local function createBlackHoleCenterpiece(
	parent: GuiObject,
	item: any,
	sizeOrPx: number | UDim2,
	pos: UDim2?,
	anchor: Vector2?,
	zBase: number,
	withRaysAndPulse: boolean
): Frame
	local mutStyle = MutationsModule.GetThemedStyle(item.Mutation)
	local hasMut = (item.Mutation and item.Mutation ~= "Normal")
	local auraColor = (item.HaloDore or item.AnomalyRank == "Z") and Color3.fromRGB(255, 215, 0)
		or (hasMut and mutStyle.PrimaryColor)
		or item.AccretionColor
		or item.RarityColor
		or Color3.fromRGB(0, 220, 255)

	local holder = Instance.new("Frame")
	holder.Name = "BlackHoleCenterpiece"
	holder.AnchorPoint = anchor or Vector2.new(0.5, 0.5)
	if typeof(sizeOrPx) == "UDim2" then
		holder.Size = sizeOrPx
	else
		holder.Size = UDim2.new(0, sizeOrPx :: number, 0, sizeOrPx :: number)
	end
	if pos then
		holder.Position = pos
	end
	holder.BackgroundTransparency = 1
	holder.ZIndex = zBase
	holder.Parent = parent

	if withRaysAndPulse then
		local raysContainer = Instance.new("Frame")
		raysContainer.Name = "StarburstRays"
		raysContainer.AnchorPoint = Vector2.new(0.5, 0.5)
		raysContainer.Position = UDim2.new(0.5, 0, 0.5, 0)
		raysContainer.Size = UDim2.new(1.32, 0, 1.32, 0)
		raysContainer.BackgroundTransparency = 1
		raysContainer.ZIndex = zBase
		raysContainer.Parent = holder

		local rayCount = 6
		for i = 1, rayCount do
			local ray = Instance.new("Frame")
			ray.AnchorPoint = Vector2.new(0.5, 0.5)
			ray.Position = UDim2.new(0.5, 0, 0.5, 0)
			ray.Size = UDim2.new(0.16, 0, 1, 0)
			ray.Rotation = (i - 1) * (180 / rayCount)
			ray.BackgroundColor3 = (i % 2 == 0) and Color3.fromRGB(255, 255, 255) or auraColor
			ray.BackgroundTransparency = 0.68
			ray.BorderSizePixel = 0
			ray.ZIndex = zBase
			ray.Parent = raysContainer
			local rGrad = Instance.new("UIGradient")
			rGrad.Rotation = 90
			rGrad.Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 1),
				NumberSequenceKeypoint.new(0.25, 0.45),
				NumberSequenceKeypoint.new(0.5, 0.15),
				NumberSequenceKeypoint.new(0.75, 0.45),
				NumberSequenceKeypoint.new(1, 1),
			})
			rGrad.Parent = ray
		end

		TweenService:Create(
			raysContainer,
			TweenInfo.new(9, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut, -1),
			{ Rotation = 360 }
		):Play()
	end

	local auraRing = Instance.new("Frame")
	auraRing.Name = "AuraRing"
	auraRing.AnchorPoint = Vector2.new(0.5, 0.5)
	auraRing.Position = UDim2.new(0.5, 0, 0.5, 0)
	auraRing.Size = UDim2.new(0.92, 0, 0.92, 0)
	auraRing.BackgroundColor3 = auraColor
	auraRing.BackgroundTransparency = 0.62
	auraRing.BorderSizePixel = 0
	auraRing.ZIndex = zBase + 1
	auraRing.Parent = holder
	local auraCorner = Instance.new("UICorner")
	auraCorner.CornerRadius = UDim.new(1, 0)
	auraCorner.Parent = auraRing
	local auraStroke = Instance.new("UIStroke")
	auraStroke.Thickness = withRaysAndPulse and 3.5 or 2.5
	auraStroke.Color = auraColor
	auraStroke.Transparency = 0.1
	auraStroke.Parent = auraRing

	local innerCore = Instance.new("Frame")
	innerCore.AnchorPoint = Vector2.new(0.5, 0.5)
	innerCore.Position = UDim2.new(0.5, 0, 0.5, 0)
	innerCore.Size = UDim2.new(0.78, 0, 0.78, 0)
	innerCore.BackgroundColor3 = Color3.fromRGB(12, 8, 26)
	innerCore.BackgroundTransparency = 0.25
	innerCore.BorderSizePixel = 0
	innerCore.ZIndex = zBase + 2
	innerCore.Parent = holder
	local coreCorner = Instance.new("UICorner")
	coreCorner.CornerRadius = UDim.new(1, 0)
	coreCorner.Parent = innerCore

	local orbImg = Instance.new("ImageLabel")
	orbImg.Name = "OrbImage"
	orbImg.AnchorPoint = Vector2.new(0.5, 0.5)
	orbImg.Position = UDim2.new(0.5, 0, 0.5, 0)
	orbImg.Size = UDim2.new(1.18, 0, 1.18, 0)
	orbImg.BackgroundTransparency = 1
	orbImg.ScaleType = Enum.ScaleType.Fit
	orbImg.Image = CosmicUIJuice.GetBlackHoleIcon(item.Id)
	orbImg.ZIndex = zBase + 3
	orbImg.Parent = holder

	if withRaysAndPulse then
		TweenService:Create(
			orbImg,
			TweenInfo.new(1.6, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
			{
				Size = UDim2.new(1.26, 0, 1.26, 0),
				Position = UDim2.new(0.5, 0, 0.48, 0),
			}
		):Play()
		TweenService:Create(
			auraRing,
			TweenInfo.new(1.6, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
			{
				Size = UDim2.new(0.98, 0, 0.98, 0),
				BackgroundTransparency = 0.45,
			}
		):Play()
	end

	return holder
end

local function showRecapScreen(
	overlay: Frame,
	boxDef: any,
	rawWonItems: { any },
	onFinished: (() -> ())?
)
	overlay:ClearAllChildren()

	local wonItems = {}
	for _, it in ipairs(rawWonItems) do
		table.insert(wonItems, resolveItemDef(it))
	end

	local okData, cachedPlayerData = pcall(function()
		return getPlayerDataFunction:InvokeServer()
	end)
	local pDataForBest = (okData and type(cachedPlayerData) == "table") and cachedPlayerData or nil
	local playerDimForBest = (pDataForBest and pDataForBest.Dimension) or 1

	local function getItemEffectiveGPM(it: any): number
		local bh = it and it.Id and BlackHolesConfig.GetBlackHoleById(it.Id)
		local originDim = 1
		if bh then
			if bh.OriginBoxId then
				originDim = tonumber(string.match(bh.OriginBoxId, "%d+")) or 1
			else
				originDim = math.clamp(math.ceil((bh.Tier or 1) / 3), 1, 15)
			end
		end
		local _, effGpm = BlackHolesConfig.CalculateBlackHoleGPM(it, pDataForBest)
		local resGravity = DimensionsConfig.GetResistantGravityMultiplier(playerDimForBest, originDim)
		return effGpm * resGravity
	end

	local function compareRarityDesc(a: any, b: any): boolean
		local apexA = (a.IsApex == true)
		local apexB = (b.IsApex == true)
		if apexA ~= apexB then
			return apexA
		end
		local tA = a.Tier or 1
		local tB = b.Tier or 1
		if tA ~= tB then
			return tA > tB
		end
		local mA = a.MutationMultiplier or 1.0
		local mB = b.MutationMultiplier or 1.0
		if mA ~= mB then
			return mA > mB
		end
		local gpmA = getItemEffectiveGPM(a)
		local gpmB = getItemEffectiveGPM(b)
		if gpmA ~= gpmB then
			return gpmA > gpmB
		end
		return (a.Purity or 100.0) > (b.Purity or 100.0)
	end

	-- Trier d'office par rareté descendante (IsApex -> Tier -> MutationMultiplier -> EffectiveGPM)
	table.sort(wonItems, compareRarityDesc)

	local function getBestItem(): any?
		if #wonItems == 0 then
			return nil
		end
		local best = wonItems[1]
		for i = 2, #wonItems do
			if compareRarityDesc(wonItems[i], best) then
				best = wonItems[i]
			end
		end
		return best
	end

	local updateEquipBestBtn: () -> () = function() end

	-- États de tri et de filtrage
	local currentSort = "TierDesc" -- "TierDesc", "TierAsc", "GPM", "Chance", "IsNew"
	local currentFilter = "All"    -- "All", "Mutated", "NewOnly"

	local bestItem = getBestItem()
	local bestTier = bestItem and (bestItem.Tier or 1) or 1
	local bestColor = bestItem and bestItem.RarityColor or Color3.fromRGB(255, 215, 0)

	-- Effet de flash plein écran et son de fanfare adapté à la rareté max obtenue
	if bestTier >= 6 or (bestItem and bestItem.IsApex) then
		CosmicSoundService.PlayBassDrop()
		local bigFlash = Instance.new("Frame")
		bigFlash.Size = UDim2.new(1, 0, 1, 0)
		bigFlash.BackgroundColor3 = bestColor
		bigFlash.BackgroundTransparency = 0.35
		bigFlash.ZIndex = 195
		bigFlash.Parent = overlay
		local flashTween = TweenService:Create(bigFlash, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			BackgroundTransparency = 1
		})
		flashTween:Play()
		task.delay(0.52, function()
			bigFlash:Destroy()
		end)
	else
		CosmicSoundService.PlayPurchaseSuccess()
	end

	local boxColGlow = (boxDef and boxDef.Color) or Color3.fromRGB(0, 230, 255)
	local recapGlow = Instance.new("Frame")
	recapGlow.Name = "RecapRadialGlow"
	recapGlow.AnchorPoint = Vector2.new(0.5, 0.5)
	recapGlow.Size = UDim2.new(0.96, 0, 0.96, 0)
	recapGlow.Position = UDim2.new(0.5, 0, 0.5, 0)
	recapGlow.BackgroundColor3 = boxColGlow
	recapGlow.BackgroundTransparency = 0.65
	recapGlow.BorderSizePixel = 0
	recapGlow.ZIndex = 183
	recapGlow.Parent = overlay
	Instance.new("UICorner", recapGlow).CornerRadius = UDim.new(0, 28)

	local recapBox = Instance.new("Frame")
	recapBox.Name = "RecapBox"
	recapBox.AnchorPoint = Vector2.new(0.5, 0.5)
	recapBox.Size = UDim2.new(0.92, 0, 0.92, 0)
	recapBox.Position = UDim2.new(0.5, 0, 0.5, 0)
	recapBox.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	recapBox.ZIndex = 185
	recapBox.Parent = overlay
	CosmicUIJuice.StyleModalShell(recapBox, boxColGlow, "CandyShell")
	local rbStroke = recapBox:FindFirstChildOfClass("UIStroke")
	if rbStroke then
		rbStroke.Color = Color3.fromRGB(0, 0, 0)
		rbStroke.Thickness = 4.0
	end
	CosmicUIJuice.AnimateModalOpen(overlay, recapBox, 0.08)

	-- Particules festives autour de la carte de révélation
	for pIdx = 1, 12 do
		local ang = (pIdx - 1) * (math.pi / 6)
		local star = Instance.new("ImageLabel")
		star.AnchorPoint = Vector2.new(0.5, 0.5)
		star.Size = UDim2.new(0, 28, 0, 28)
		star.Position = UDim2.new(0.5, 0, 0.5, 0)
		star.BackgroundTransparency = 1
		star.Image = "rbxassetid://105733877552604"
		star.ImageColor3 = (pIdx % 3 == 0) and Color3.fromRGB(255, 225, 65) or ((pIdx % 2 == 0) and boxColGlow or Color3.fromRGB(255, 110, 210))
		star.ZIndex = 194
		star.Parent = overlay
		TweenService:Create(star, TweenInfo.new(0.65, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Position = UDim2.new(0.5 + math.cos(ang) * 0.45, 0, 0.5 + math.sin(ang) * 0.45, 0),
			Size = UDim2.new(0, 10, 0, 10),
			Rotation = 180,
			ImageTransparency = 1,
		}):Play()
		task.delay(0.68, function()
			if star.Parent then star:Destroy() end
		end)
	end

	local sizeConstraint = Instance.new("UISizeConstraint", recapBox)
	sizeConstraint.MaxSize = Vector2.new(1180, 740)
	CosmicUIJuice.ClampModalSize(sizeConstraint, CosmicUIJuice.GetLogicalViewport(), 700, 440)

	local isTouchRecap = CosmicUIJuice.IsTouchDevice()
	local isSingleMode = (#wonItems == 1)

	local title = Instance.new("TextLabel")
	title.AnchorPoint = Vector2.new(0.5, 0)
	title.Size = UDim2.new(1, -120, 0, 34)
	title.Position = UDim2.new(0.5, 0, 0, 10)
	title.BackgroundTransparency = 1
	title.Font = Enum.Font.Bangers
	title.Text = isSingleMode and "✨ RÉVÉLATION SINGULARITÉ" or "🎉 SINGULARITY LOOT REPORT"
	title.TextColor3 = Color3.fromRGB(255, 225, 70)
	title.TextSize = 32
	title.TextScaled = true
	title.TextXAlignment = Enum.TextXAlignment.Center
	title.ZIndex = 188
	title.Parent = recapBox
	addComicTextStroke(title, 2.5)
	local titleConstraint = Instance.new("UITextSizeConstraint", title)
	titleConstraint.MaxTextSize = 32
	titleConstraint.MinTextSize = 15

	local subtitle = Instance.new("TextLabel")
	subtitle.Name = "Subtitle"
	subtitle.AnchorPoint = Vector2.new(0.5, 0)
	subtitle.Size = UDim2.new(1, -120, 0, 22)
	subtitle.Position = UDim2.new(0.5, 0, 0, 44)
	subtitle.BackgroundTransparency = 1
	subtitle.Font = Enum.Font.FredokaOne
	subtitle.Text = string.format("%d orbe(s) obtenue(s) depuis %s", #wonItems, (boxDef and boxDef.Name) or "Capsule")
	subtitle.TextColor3 = Color3.fromRGB(245, 245, 255)
	subtitle.TextSize = 18
	subtitle.TextScaled = true
	subtitle.TextXAlignment = Enum.TextXAlignment.Center
	subtitle.ZIndex = 188
	subtitle.Parent = recapBox
	addComicTextStroke(subtitle, 1.8)
	local subConstraint = Instance.new("UITextSizeConstraint", subtitle)
	subConstraint.MaxTextSize = 18
	subConstraint.MinTextSize = 11

	-- Bouton Fermer (X) Glossy Candy en haut à droite
	local closeRecapBtn = Instance.new("TextButton")
	closeRecapBtn.Name = "CloseRecapBtn"
	closeRecapBtn.Size = isTouchRecap and UDim2.new(0, 44, 0, 44) or UDim2.new(0, 40, 0, 40)
	closeRecapBtn.Position = UDim2.new(1, isTouchRecap and -56 or -52, 0, 12)
	closeRecapBtn.Font = Enum.Font.Bangers
	closeRecapBtn.Text = "X"
	closeRecapBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	closeRecapBtn.TextSize = 26
	closeRecapBtn.ZIndex = 192
	closeRecapBtn.Parent = recapBox
	CosmicUIJuice.StyleCandyButton(closeRecapBtn, "Red", nil, nil, 10, 2.8)

	closeRecapBtn.MouseButton1Click:Connect(function()
		CosmicSoundService.PlayUIClick()
		overlay:Destroy()
		if onFinished then onFinished() end
	end)

	-- Déclaration anticipée des contrôles dynamiques
	local renderView: () -> () = function() end
	local singleEquipBtn: TextButton? = nil
	local singleSellBtn: TextButton? = nil

	-- Zone de contenu principale (Single Hero Reveal OU Multi-Roll Spotlight + Sort/Filter Pills + Grid)
	local contentTopY = 68
	local contentBottomReserve = 96

	local singleHeroContainer = Instance.new("Frame")
	singleHeroContainer.Name = "SingleHeroContainer"
	singleHeroContainer.AnchorPoint = Vector2.new(0.5, 0)
	singleHeroContainer.Size = UDim2.new(1, -24, 1, -(contentTopY + contentBottomReserve))
	singleHeroContainer.Position = UDim2.new(0.5, 0, 0, contentTopY)
	singleHeroContainer.BackgroundTransparency = 1
	singleHeroContainer.Visible = isSingleMode
	singleHeroContainer.ZIndex = 186
	singleHeroContainer.Parent = recapBox

	-- Barre de pills Tri + Filtres Glossy Candy (Multi-Roll)
	local pillsBarH = isTouchRecap and 40 or 34
	local pillsBar = Instance.new("ScrollingFrame")
	pillsBar.Name = "CandyPillsBar"
	pillsBar.AnchorPoint = Vector2.new(0.5, 0)
	pillsBar.Size = UDim2.new(1, -24, 0, pillsBarH)
	pillsBar.Position = UDim2.new(0.5, 0, 0, contentTopY)
	pillsBar.BackgroundTransparency = 1
	pillsBar.BorderSizePixel = 0
	pillsBar.ScrollBarThickness = 0
	pillsBar.ScrollingDirection = Enum.ScrollingDirection.X
	pillsBar.AutomaticCanvasSize = Enum.AutomaticSize.X
	pillsBar.CanvasSize = UDim2.new(0, 0, 0, 0)
	pillsBar.Visible = not isSingleMode
	pillsBar.ZIndex = 188
	pillsBar.Parent = recapBox

	local pillsLayout = Instance.new("UIListLayout")
	pillsLayout.FillDirection = Enum.FillDirection.Horizontal
	pillsLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	pillsLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	pillsLayout.Padding = UDim.new(0, 6)
	pillsLayout.SortOrder = Enum.SortOrder.LayoutOrder
	pillsLayout.Parent = pillsBar

	local sortDefs = {
		{ Id = "TierDesc", Label = "✨ RARETÉ ↓" },
		{ Id = "TierAsc", Label = "✨ RARETÉ ↑" },
		{ Id = "GPM", Label = "⚡ GPM" },
		{ Id = "Chance", Label = "🍀 CHANCE" },
		{ Id = "IsNew", Label = "🆕 NOUVEAU" },
	}
	local filterDefs = {
		{ Id = "All", Label = "TOUS" },
		{ Id = "Mutated", Label = "MUTÉS" },
		{ Id = "NewOnly", Label = "NOUVEAUX" },
	}

	local sortButtons: { [string]: TextButton } = {}
	local filterButtons: { [string]: TextButton } = {}

	local function refreshPillStyles()
		for id, btn in pairs(sortButtons) do
			if id == currentSort then
				CosmicUIJuice.SetCandyButtonPalette(btn, "Cyan")
			else
				CosmicUIJuice.SetCandyButtonPalette(btn, "Slate")
			end
		end
		for id, btn in pairs(filterButtons) do
			if id == currentFilter then
				CosmicUIJuice.SetCandyButtonPalette(btn, "Gold")
			else
				CosmicUIJuice.SetCandyButtonPalette(btn, "Slate")
			end
		end
	end

	for idx, sDef in ipairs(sortDefs) do
		local pill = Instance.new("TextButton")
		pill.Name = "Sort_" .. sDef.Id
		pill.Size = UDim2.new(0, isTouchRecap and 104 or 96, 0, pillsBarH - 4)
		pill.Font = Enum.Font.Bangers
		pill.Text = sDef.Label
		pill.TextColor3 = Color3.fromRGB(255, 255, 255)
		pill.TextSize = 15
		pill.LayoutOrder = idx
		pill.ZIndex = 189
		pill.Parent = pillsBar
		CosmicUIJuice.StyleCandyButton(pill, sDef.Id == currentSort and "Cyan" or "Slate", nil, nil, 10, 2.2)
		CosmicUIJuice.ApplyResponsiveText(pill, 11, 15)
		sortButtons[sDef.Id] = pill

		pill.MouseButton1Click:Connect(function()
			CosmicSoundService.PlayUIClick()
			currentSort = sDef.Id
			refreshPillStyles()
			renderView()
		end)
	end

	local sep = Instance.new("Frame")
	sep.Size = UDim2.new(0, 3, 0, pillsBarH - 12)
	sep.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	sep.BackgroundTransparency = 0.5
	sep.BorderSizePixel = 0
	sep.LayoutOrder = 50
	sep.ZIndex = 188
	sep.Parent = pillsBar
	Instance.new("UICorner", sep).CornerRadius = UDim.new(1, 0)

	for idx, fDef in ipairs(filterDefs) do
		local pill = Instance.new("TextButton")
		pill.Name = "Filter_" .. fDef.Id
		pill.Size = UDim2.new(0, isTouchRecap and 92 or 84, 0, pillsBarH - 4)
		pill.Font = Enum.Font.Bangers
		pill.Text = fDef.Label
		pill.TextColor3 = Color3.fromRGB(255, 255, 255)
		pill.TextSize = 15
		pill.LayoutOrder = 60 + idx
		pill.ZIndex = 189
		pill.Parent = pillsBar
		CosmicUIJuice.StyleCandyButton(pill, fDef.Id == currentFilter and "Gold" or "Slate", nil, nil, 10, 2.2)
		CosmicUIJuice.ApplyResponsiveText(pill, 11, 15)
		filterButtons[fDef.Id] = pill

		pill.MouseButton1Click:Connect(function()
			CosmicSoundService.PlayUIClick()
			currentFilter = fDef.Id
			refreshPillStyles()
			renderView()
		end)
	end

	-- Spotlight du Meilleur Drop (#1) en mode Multi-Roll
	local spotlightH = isTouchRecap and 112 or 136
	local spotlightContainer = Instance.new("Frame")
	spotlightContainer.Name = "BestDropSpotlight"
	spotlightContainer.AnchorPoint = Vector2.new(0.5, 0)
	spotlightContainer.Size = UDim2.new(1, -24, 0, spotlightH)
	spotlightContainer.Position = UDim2.new(0.5, 0, 0, contentTopY + pillsBarH + 6)
	spotlightContainer.BackgroundTransparency = 1
	spotlightContainer.Visible = not isSingleMode
	spotlightContainer.ZIndex = 186
	spotlightContainer.Parent = recapBox

	-- Grille défilante des items obtenus (s'arrête proprement au-dessus de DopamineBar)
	local gridTopY = contentTopY + pillsBarH + spotlightH + 10
	local scroll = Instance.new("ScrollingFrame")
	scroll.Name = "LootScroll"
	scroll.AnchorPoint = Vector2.new(0.5, 0)
	scroll.Size = UDim2.new(1, -24, 1, -(gridTopY + contentBottomReserve))
	scroll.Position = UDim2.new(0.5, 0, 0, gridTopY)
	scroll.BackgroundTransparency = 1
	scroll.ScrollBarThickness = 6
	scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	scroll.CanvasSize = UDim2.new(0, 0, 0, 0)
	scroll.Visible = not isSingleMode
	scroll.ZIndex = 186
	scroll.Parent = recapBox

	local emptyStateBanner = CosmicUIJuice.CreateCandyBanner(
		recapBox,
		UDim2.new(1, -24, 0, 64),
		UDim2.new(0.5, 0, 0, gridTopY),
		"Slate",
		nil,
		nil,
		12,
		2.5
	)
	emptyStateBanner.Name = "EmptyStateBanner"
	emptyStateBanner.AnchorPoint = Vector2.new(0.5, 0)
	emptyStateBanner.Visible = false
	emptyStateBanner.ZIndex = 187
	local emptyStateTxt = Instance.new("TextLabel")
	emptyStateTxt.Size = UDim2.new(1, -16, 1, 0)
	emptyStateTxt.Position = UDim2.new(0, 8, 0, 0)
	emptyStateTxt.BackgroundTransparency = 1
	emptyStateTxt.Font = Enum.Font.Bangers
	emptyStateTxt.Text = "Aucun trou noir ne correspond à ce filtre."
	emptyStateTxt.TextColor3 = Color3.fromRGB(255, 255, 255)
	emptyStateTxt.TextSize = 20
	emptyStateTxt.ZIndex = 189
	emptyStateTxt.Parent = emptyStateBanner
	addComicTextStroke(emptyStateTxt, 2.0)

	local lootPad = Instance.new("UIPadding")
	lootPad.PaddingBottom = UDim.new(0, 8)
	lootPad.PaddingLeft = UDim.new(0, 4)
	lootPad.PaddingRight = UDim.new(0, 4)
	lootPad.Parent = scroll

	local grid = Instance.new("UIGridLayout")
	local vpWidth = CosmicUIJuice.GetLogicalViewport().X
	local useTwoCols = isTouchRecap or vpWidth < 760
	grid.HorizontalAlignment = Enum.HorizontalAlignment.Center
	grid.CellSize = useTwoCols and UDim2.new(0.48, 0, 0, isTouchRecap and 222 or 236) or UDim2.new(0.318, 0, 0, 236)
	grid.CellPadding = UDim2.new(0.015, 0, 0, 10)
	grid.SortOrder = Enum.SortOrder.LayoutOrder
	grid.Parent = scroll

	local cardMap: { [string]: Frame } = {}

	local function buildSingleHeroReveal(item: any)
		singleHeroContainer:ClearAllChildren()
		local mutStyle = MutationsModule.GetThemedStyle(item.Mutation)
		local hasMut = (item.Mutation and item.Mutation ~= "Normal")
		local tierTheme = BlackHolesConfig.GetTierVisualTheme(item.Tier or 1, item.IsApex)
		local palette = getCandyPaletteForItem(item)

		local heroCard = CosmicUIJuice.CreateCandyBanner(
			singleHeroContainer,
			UDim2.new(1, 0, 1, 0),
			UDim2.new(0, 0, 0, 0),
			palette,
			nil,
			nil,
			16,
			4.0
		)
		heroCard.Name = "HeroRevealCard"
		heroCard.ZIndex = 187

		-- Conteneur centré verticalement et horizontalement (aucun vide mort)
		local centerStack = Instance.new("Frame")
		centerStack.Name = "CenterHeroStack"
		centerStack.AnchorPoint = Vector2.new(0.5, 0.5)
		centerStack.Size = UDim2.new(1, -24, 1, -16)
		centerStack.Position = UDim2.new(0.5, 0, 0.5, 0)
		centerStack.BackgroundTransparency = 1
		centerStack.ZIndex = 189
		centerStack.Parent = heroCard

		local centerLayout = Instance.new("UIListLayout")
		centerLayout.FillDirection = Enum.FillDirection.Vertical
		centerLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
		centerLayout.VerticalAlignment = Enum.VerticalAlignment.Center
		centerLayout.Padding = UDim.new(0, 6)
		centerLayout.SortOrder = Enum.SortOrder.LayoutOrder
		centerLayout.Parent = centerStack

		if item.IsNew then
			local newPill = CosmicUIJuice.CreateCandyBanner(
				centerStack,
				UDim2.new(0, 128, 0, isTouchRecap and 22 or 26),
				nil,
				"Mint",
				nil,
				nil,
				8,
				2.0
			)
			newPill.LayoutOrder = 1
			newPill.ZIndex = 195
			local newLbl = Instance.new("TextLabel")
			newLbl.Size = UDim2.new(1, 0, 1, 0)
			newLbl.BackgroundTransparency = 1
			newLbl.Font = Enum.Font.Bangers
			newLbl.Text = "★ NOUVEAU !"
			newLbl.TextColor3 = Color3.fromRGB(255, 255, 255)
			newLbl.TextSize = 16
			newLbl.TextXAlignment = Enum.TextXAlignment.Center
			newLbl.ZIndex = 196
			newLbl.Parent = newPill
			addComicTextStroke(newLbl, 1.8)
		end

		-- Énorme Trou Noir proportionnel à la hauteur (0.52 H) via un slot wrapper (évite le collapse 0x0 de UIListLayout + UIAspectRatioConstraint)
		local bhSlot = Instance.new("Frame")
		bhSlot.Name = "BlackHoleSlot"
		bhSlot.Size = UDim2.new(1, 0, 0.52, 0)
		bhSlot.BackgroundTransparency = 1
		bhSlot.LayoutOrder = 2
		bhSlot.ZIndex = 190
		bhSlot.Parent = centerStack

		local bhHolder = createBlackHoleCenterpiece(
			bhSlot,
			item,
			UDim2.new(1, 0, 1, 0),
			UDim2.new(0.5, 0, 0.5, 0),
			Vector2.new(0.5, 0.5),
			190,
			true
		)
		local bhAspect = Instance.new("UIAspectRatioConstraint")
		bhAspect.AspectRatio = 1
		bhAspect.AspectType = Enum.AspectType.FitWithinMaxSize
		bhAspect.Parent = bhHolder

		-- 1. Ruban Rareté centré (TIER • RARITY)
		local rarityLabelStr = string.upper(item.RarityName or tierTheme.PowerTitle or ("TIER " .. tostring(item.Tier or 1)))
		local rarityRibbon = CosmicUIJuice.CreateCandyBanner(
			centerStack,
			UDim2.new(0, isTouchRecap and 250 or 310, 0, isTouchRecap and 22 or 28),
			nil,
			item.IsApex and "Red" or (item.HaloDore and "Gold" or "Indigo"),
			nil,
			nil,
			10,
			2.5
		)
		rarityRibbon.LayoutOrder = 3
		rarityRibbon.ZIndex = 194

		local rarityTxt = Instance.new("TextLabel")
		rarityTxt.Size = UDim2.new(1, -12, 1, 0)
		rarityTxt.Position = UDim2.new(0, 6, 0, 0)
		rarityTxt.BackgroundTransparency = 1
		rarityTxt.Font = Enum.Font.Bangers
		rarityTxt.Text = string.format("%s • %s", tierTheme.BadgeText, rarityLabelStr)
		rarityTxt.TextColor3 = Color3.fromRGB(255, 255, 255)
		rarityTxt.TextSize = 17
		rarityTxt.TextXAlignment = Enum.TextXAlignment.Center
		rarityTxt.ZIndex = 196
		rarityTxt.Parent = rarityRibbon
		addComicTextStroke(rarityTxt, 2.0)
		CosmicUIJuice.ApplyResponsiveText(rarityTxt, 11, 17)

		-- 2. Nom du Trou Noir centré
		local heroName = Instance.new("TextLabel")
		heroName.Size = UDim2.new(1, -16, 0, isTouchRecap and 28 or 38)
		heroName.BackgroundTransparency = 1
		heroName.Font = Enum.Font.Bangers
		local prefixBadge = (hasMut and mutStyle.Badge ~= "") and (mutStyle.Badge .. " ") or ""
		heroName.Text = prefixBadge .. (item.Name or "Singularité")
		heroName.TextColor3 = Color3.fromRGB(255, 255, 255)
		heroName.TextSize = 36
		heroName.TextXAlignment = Enum.TextXAlignment.Center
		heroName.TextTruncate = Enum.TextTruncate.AtEnd
		heroName.LayoutOrder = 4
		heroName.ZIndex = 191
		heroName.Parent = centerStack
		addComicTextStroke(heroName, 2.8)
		CosmicUIJuice.ApplyResponsiveText(heroName, 18, 36)

		-- 3. Badge Mutation / Rôle & Trait quantique centré
		local roleDef = BlackHolesConfig.GetSpeciesRole(item)
		local traitDef = item.Stats and BlackHolesConfig.GetQuantumTrait(item.Stats.TraitId)
		local traitTxt = traitDef and (" • " .. traitDef.Badge) or ""
		local mutRolePill = CosmicUIJuice.CreateCandyBanner(
			centerStack,
			UDim2.new(0, isTouchRecap and 330 or 440, 0, isTouchRecap and 22 or 28),
			nil,
			hasMut and "Purple" or ((item.AnomalyRank == "Z" or item.HaloDore) and "Gold" or "DarkCandy"),
			nil,
			nil,
			10,
			2.2
		)
		mutRolePill.LayoutOrder = 5
		mutRolePill.ZIndex = 191
		local mutRoleTxt = Instance.new("TextLabel")
		mutRoleTxt.Size = UDim2.new(1, -16, 1, 0)
		mutRoleTxt.Position = UDim2.new(0, 8, 0, 0)
		mutRoleTxt.BackgroundTransparency = 1
		mutRoleTxt.Font = Enum.Font.FredokaOne
		if hasMut then
			mutRoleTxt.Text = string.format("%s • %s%s", mutStyle.TagText, roleDef.Badge, traitTxt)
		else
			mutRoleTxt.Text = string.format("%s%s", roleDef.Badge, traitTxt)
		end
		mutRoleTxt.TextColor3 = Color3.fromRGB(255, 255, 255)
		mutRoleTxt.TextSize = 16
		mutRoleTxt.TextXAlignment = Enum.TextXAlignment.Center
		mutRoleTxt.ZIndex = 193
		mutRoleTxt.Parent = mutRolePill
		addComicTextStroke(mutRoleTxt, 1.8)
		CosmicUIJuice.ApplyResponsiveText(mutRoleTxt, 11, 16)

		-- 4. Bandeau horizontal centré de pills (+GPM, 1 SUR X, Rang & Pureté)
		local pillsStrip = Instance.new("Frame")
		pillsStrip.Name = "HeroPillsStrip"
		pillsStrip.Size = UDim2.new(1, -16, 0, isTouchRecap and 28 or 36)
		pillsStrip.BackgroundTransparency = 1
		pillsStrip.LayoutOrder = 6
		pillsStrip.ZIndex = 191
		pillsStrip.Parent = centerStack

		local stripLayout = Instance.new("UIListLayout")
		stripLayout.FillDirection = Enum.FillDirection.Horizontal
		stripLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
		stripLayout.VerticalAlignment = Enum.VerticalAlignment.Center
		stripLayout.Padding = UDim.new(0, isTouchRecap and 6 or 10)
		stripLayout.SortOrder = Enum.SortOrder.LayoutOrder
		stripLayout.Parent = pillsStrip

		local pillH = isTouchRecap and 28 or 36
		local baseGpm, _ = BlackHolesConfig.CalculateBlackHoleGPM(item)
		local gpmPill = CosmicUIJuice.CreateCandyBanner(
			pillsStrip,
			UDim2.new(0, isTouchRecap and 146 or 184, 0, pillH),
			nil,
			"Emerald",
			nil,
			nil,
			10,
			2.2
		)
		gpmPill.LayoutOrder = 1
		gpmPill.ZIndex = 191
		local gpmTxt = Instance.new("TextLabel")
		gpmTxt.Size = UDim2.new(1, -12, 1, 0)
		gpmTxt.Position = UDim2.new(0, 6, 0, 0)
		gpmTxt.BackgroundTransparency = 1
		gpmTxt.Font = Enum.Font.Bangers
		gpmTxt.Text = "⚡ +" .. formatNumber(baseGpm) .. " Or/min"
		gpmTxt.TextColor3 = Color3.fromRGB(255, 255, 255)
		gpmTxt.TextSize = 18
		gpmTxt.TextXAlignment = Enum.TextXAlignment.Center
		gpmTxt.ZIndex = 193
		gpmTxt.Parent = gpmPill
		addComicTextStroke(gpmTxt, 2.0)
		CosmicUIJuice.ApplyResponsiveText(gpmTxt, 11, 18)

		local oddsStr = item.ExactOddsStr or item.Chance or "1 SUR 2"
		local oddsPill = CosmicUIJuice.CreateCandyBanner(
			pillsStrip,
			UDim2.new(0, isTouchRecap and 120 or 154, 0, pillH),
			nil,
			"Indigo",
			nil,
			nil,
			10,
			2.2
		)
		oddsPill.LayoutOrder = 2
		oddsPill.ZIndex = 191
		local oddsTxt = Instance.new("TextLabel")
		oddsTxt.Size = UDim2.new(1, -12, 1, 0)
		oddsTxt.Position = UDim2.new(0, 6, 0, 0)
		oddsTxt.BackgroundTransparency = 1
		oddsTxt.Font = Enum.Font.Bangers
		oddsTxt.Text = "🎯 " .. string.upper(oddsStr)
		oddsTxt.TextColor3 = Color3.fromRGB(255, 235, 110)
		oddsTxt.TextSize = 18
		oddsTxt.TextXAlignment = Enum.TextXAlignment.Center
		oddsTxt.ZIndex = 193
		oddsTxt.Parent = oddsPill
		addComicTextStroke(oddsTxt, 2.0)
		CosmicUIJuice.ApplyResponsiveText(oddsTxt, 11, 18)

		local rankPill = CosmicUIJuice.CreateCandyBanner(
			pillsStrip,
			UDim2.new(0, isTouchRecap and 140 or 178, 0, pillH),
			nil,
			(item.AnomalyRank == "Z" or item.HaloDore) and "Gold" or "DarkCandy",
			nil,
			nil,
			10,
			2.2
		)
		rankPill.LayoutOrder = 3
		rankPill.ZIndex = 191
		local rankTxt = Instance.new("TextLabel")
		rankTxt.Size = UDim2.new(1, -12, 1, 0)
		rankTxt.Position = UDim2.new(0, 6, 0, 0)
		rankTxt.BackgroundTransparency = 1
		rankTxt.Font = Enum.Font.FredokaOne
		rankTxt.Text = string.format("👑 Rang %s • %.1f%%", item.AnomalyRank or "B", item.Purity or 100.0)
		rankTxt.TextColor3 = Color3.fromRGB(255, 255, 255)
		rankTxt.TextSize = 16
		rankTxt.TextXAlignment = Enum.TextXAlignment.Center
		rankTxt.ZIndex = 193
		rankTxt.Parent = rankPill
		addComicTextStroke(rankTxt, 1.8)
		CosmicUIJuice.ApplyResponsiveText(rankTxt, 11, 16)
	end

	local function buildMultiSpotlight(spotlightItem: any?)
		spotlightContainer:ClearAllChildren()
		if not spotlightItem then
			return
		end

		local mutStyle = MutationsModule.GetThemedStyle(spotlightItem.Mutation)
		local hasMut = (spotlightItem.Mutation and spotlightItem.Mutation ~= "Normal")
		local tierTheme = BlackHolesConfig.GetTierVisualTheme(spotlightItem.Tier or 1, spotlightItem.IsApex)
		local palette = getCandyPaletteForItem(spotlightItem)

		local spotCard = CosmicUIJuice.CreateCandyBanner(
			spotlightContainer,
			UDim2.new(1, 0, 1, 0),
			UDim2.new(0, 0, 0, 0),
			palette,
			nil,
			nil,
			14,
			3.5
		)
		spotCard.Name = "BestDropCard"
		spotCard.ZIndex = 187

		-- Trou Noir #1 agrandi et centré en X = 0.5
		local spotOrbPx = isTouchRecap and 120 or 136
		createBlackHoleCenterpiece(
			spotCard,
			spotlightItem,
			spotOrbPx,
			UDim2.new(0.5, 0, 0.43, 0),
			Vector2.new(0.5, 0.5),
			189,
			true
		)

		local rarityLabelStr = string.upper(spotlightItem.RarityName or tierTheme.PowerTitle or ("TIER " .. tostring(spotlightItem.Tier or 1)))
		local spotRibbon = CosmicUIJuice.CreateCandyBanner(
			spotCard,
			UDim2.new(0, spotOrbPx + 36, 0, 22),
			UDim2.new(0.5, 0, 1, -14),
			spotlightItem.IsApex and "Red" or (spotlightItem.HaloDore and "Gold" or "Indigo"),
			nil,
			nil,
			8,
			2.0
		)
		spotRibbon.AnchorPoint = Vector2.new(0.5, 0.5)
		spotRibbon.ZIndex = 194
		local spotRibbonTxt = Instance.new("TextLabel")
		spotRibbonTxt.Size = UDim2.new(1, -8, 1, 0)
		spotRibbonTxt.Position = UDim2.new(0, 4, 0, 0)
		spotRibbonTxt.BackgroundTransparency = 1
		spotRibbonTxt.Font = Enum.Font.Bangers
		spotRibbonTxt.Text = string.format("%s • %s", tierTheme.BadgeText, rarityLabelStr)
		spotRibbonTxt.TextColor3 = Color3.fromRGB(255, 255, 255)
		spotRibbonTxt.TextSize = 13
		spotRibbonTxt.TextXAlignment = Enum.TextXAlignment.Center
		spotRibbonTxt.ZIndex = 196
		spotRibbonTxt.Parent = spotRibbon
		addComicTextStroke(spotRibbonTxt, 1.8)
		CosmicUIJuice.ApplyResponsiveText(spotRibbonTxt, 9, 13)

		-- Aile Gauche (Titre + Nom + Rôle centrés)
		local wingWidthOffset = spotOrbPx * 0.5 + 26
		local spotLeftInfo = Instance.new("Frame")
		spotLeftInfo.Size = UDim2.new(0.5, -wingWidthOffset, 1, -12)
		spotLeftInfo.AnchorPoint = Vector2.new(0, 0.5)
		spotLeftInfo.Position = UDim2.new(0, 12, 0.5, 0)
		spotLeftInfo.BackgroundTransparency = 1
		spotLeftInfo.ZIndex = 190
		spotLeftInfo.Parent = spotCard

		local topTag = Instance.new("TextLabel")
		topTag.Size = UDim2.new(1, 0, 0, 22)
		topTag.Position = UDim2.new(0, 0, 0, isTouchRecap and 6 or 12)
		topTag.BackgroundTransparency = 1
		topTag.Font = Enum.Font.Bangers
		topTag.Text = string.format("🏆 MEILLEUR DROP #1%s", spotlightItem.IsNew and " • ★ NOUVEAU !" or "")
		topTag.TextColor3 = Color3.fromRGB(255, 240, 110)
		topTag.TextSize = 16
		topTag.TextXAlignment = Enum.TextXAlignment.Center
		topTag.TextTruncate = Enum.TextTruncate.AtEnd
		topTag.ZIndex = 191
		topTag.Parent = spotLeftInfo
		addComicTextStroke(topTag, 1.8)
		CosmicUIJuice.ApplyResponsiveText(topTag, 11, 16)

		local spotName = Instance.new("TextLabel")
		spotName.Size = UDim2.new(1, 0, 0, 34)
		spotName.Position = UDim2.new(0, 0, 0, isTouchRecap and 30 or 38)
		spotName.BackgroundTransparency = 1
		spotName.Font = Enum.Font.Bangers
		local prefixB = (hasMut and mutStyle.Badge ~= "") and (mutStyle.Badge .. " ") or ""
		spotName.Text = prefixB .. (spotlightItem.Name or "Singularité")
		spotName.TextColor3 = Color3.fromRGB(255, 255, 255)
		spotName.TextSize = 26
		spotName.TextXAlignment = Enum.TextXAlignment.Center
		spotName.TextTruncate = Enum.TextTruncate.AtEnd
		spotName.ZIndex = 191
		spotName.Parent = spotLeftInfo
		addComicTextStroke(spotName, 2.4)
		CosmicUIJuice.ApplyResponsiveText(spotName, 14, 26)

		local roleDef = BlackHolesConfig.GetSpeciesRole(spotlightItem)
		local traitDef = spotlightItem.Stats and BlackHolesConfig.GetQuantumTrait(spotlightItem.Stats.TraitId)
		local traitTxt = traitDef and (" • " .. traitDef.Badge) or ""
		local spotRole = Instance.new("TextLabel")
		spotRole.Size = UDim2.new(1, 0, 0, 22)
		spotRole.Position = UDim2.new(0, 0, 0, isTouchRecap and 66 or 78)
		spotRole.BackgroundTransparency = 1
		spotRole.Font = Enum.Font.FredokaOne
		spotRole.Text = string.format("%s%s", roleDef.Badge, traitTxt)
		spotRole.TextColor3 = Color3.fromRGB(235, 245, 255)
		spotRole.TextSize = 14
		spotRole.TextXAlignment = Enum.TextXAlignment.Center
		spotRole.TextTruncate = Enum.TextTruncate.AtEnd
		spotRole.ZIndex = 191
		spotRole.Parent = spotLeftInfo
		addComicTextStroke(spotRole, 1.5)
		CosmicUIJuice.ApplyResponsiveText(spotRole, 10, 14)

		-- Aile Droite (Stats + Bouton Équiper centrés)
		local spotRightInfo = Instance.new("Frame")
		spotRightInfo.Size = UDim2.new(0.5, -wingWidthOffset, 1, -12)
		spotRightInfo.AnchorPoint = Vector2.new(1, 0.5)
		spotRightInfo.Position = UDim2.new(1, -12, 0.5, 0)
		spotRightInfo.BackgroundTransparency = 1
		spotRightInfo.ZIndex = 190
		spotRightInfo.Parent = spotCard

		local baseGpm, _ = BlackHolesConfig.CalculateBlackHoleGPM(spotlightItem)
		local mutTxt = hasMut and (mutStyle.TagText .. " • ") or ""
		local oddsStr = spotlightItem.ExactOddsStr or spotlightItem.Chance or "1 SUR 2"
		local spotStats = Instance.new("TextLabel")
		spotStats.AnchorPoint = Vector2.new(0.5, 0)
		spotStats.Size = UDim2.new(1, 0, 0, isTouchRecap and 34 or 42)
		spotStats.Position = UDim2.new(0.5, 0, 0, isTouchRecap and 4 or 8)
		spotStats.BackgroundTransparency = 1
		spotStats.Font = Enum.Font.FredokaOne
		spotStats.Text = string.format("%sRang %s • %.1f%%  |  ⚡ +%s Or/min  |  🎯 %s", mutTxt, spotlightItem.AnomalyRank or "B", spotlightItem.Purity or 100.0, formatNumber(baseGpm), oddsStr)
		spotStats.TextColor3 = Color3.fromRGB(255, 255, 255)
		spotStats.TextSize = 15
		spotStats.TextWrapped = true
		spotStats.TextXAlignment = Enum.TextXAlignment.Center
		spotStats.TextTruncate = Enum.TextTruncate.AtEnd
		spotStats.ZIndex = 191
		spotStats.Parent = spotRightInfo
		addComicTextStroke(spotStats, 1.6)
		CosmicUIJuice.ApplyResponsiveText(spotStats, 10, 15)

		-- Bouton rapide Équiper le #1 centré dans l'aile droite
		local equipBtnW = isTouchRecap and 140 or 176
		local spotEquipBtn = Instance.new("TextButton")
		spotEquipBtn.Name = "SpotlightEquipBtn"
		spotEquipBtn.AnchorPoint = Vector2.new(0.5, 0)
		spotEquipBtn.Size = UDim2.new(0, equipBtnW, 0, isTouchRecap and 38 or 44)
		spotEquipBtn.Position = UDim2.new(0.5, 0, 0, isTouchRecap and 44 or 54)
		spotEquipBtn.Font = Enum.Font.Bangers
		spotEquipBtn.Text = "⚡ ÉQUIPER"
		spotEquipBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
		spotEquipBtn.TextSize = 18
		spotEquipBtn.ZIndex = 192
		spotEquipBtn.Parent = spotRightInfo
		CosmicUIJuice.StyleCandyButton(spotEquipBtn, "Emerald", nil, nil, 10, 2.5)
		CosmicUIJuice.ApplyResponsiveText(spotEquipBtn, 12, 18)

		spotEquipBtn.MouseButton1Click:Connect(function()
			CosmicSoundService.PlayUIClick()
			local ok, msg = equipBlackHoleFunction:InvokeServer(spotlightItem.Uid)
			if ok then
				CosmicSoundService.PlayPurchaseSuccess()
				spotEquipBtn.Text = "✅ ÉQUIPÉ !"
				CosmicUIJuice.SetCandyButtonPalette(spotEquipBtn, "Owned")
			else
				CosmicSoundService.PlayPurchaseFailed()
				spotEquipBtn.Text = "⚠️ " .. tostring(msg or "ERREUR")
				CosmicUIJuice.SetCandyButtonPalette(spotEquipBtn, "Red")
			end
		end)
	end

	-- Fonction de rendu réactive (Single Hero OU Multi Spotlight + Grille Candy)
	renderView = function()
		if #wonItems == 0 then
			singleHeroContainer.Visible = false
			pillsBar.Visible = false
			spotlightContainer.Visible = false
			scroll.Visible = false
			emptyStateBanner.Position = UDim2.new(0.5, 0, 0, contentTopY)
			emptyStateTxt.Text = "Tous les trous noirs ont été recyclés ou effondrés !"
			emptyStateBanner.Visible = true
			if singleSellBtn then
				singleSellBtn.Active = false
				CosmicUIJuice.SetCandyButtonPalette(singleSellBtn, "Slate")
			end
			if singleEquipBtn then
				singleEquipBtn.Active = false
				CosmicUIJuice.SetCandyButtonPalette(singleEquipBtn, "Slate")
			end
			return
		end

		if #wonItems == 1 then
			singleHeroContainer.Visible = true
			pillsBar.Visible = false
			spotlightContainer.Visible = false
			scroll.Visible = false
			emptyStateBanner.Visible = false
			buildSingleHeroReveal(wonItems[1])
			return
		end

		singleHeroContainer.Visible = false
		pillsBar.Visible = (#wonItems > 1)
		spotlightContainer.Visible = (#wonItems > 1)
		scroll.Visible = true
		emptyStateBanner.Visible = false

		-- 1. Nettoyer les cartes existantes
		for _, child in ipairs(scroll:GetChildren()) do
			if child:IsA("GuiObject") and child.Name ~= "UIGridLayout" then
				child:Destroy()
			end
		end
		cardMap = {}

		-- 2. Spotlight sur le meilleur drop global
		local currentBest = getBestItem()
		buildMultiSpotlight(currentBest)

		-- 3. Filtrer
		local displayList = {}
		for _, it in ipairs(wonItems) do
			local pass = true
			if currentFilter == "Mutated" then
				pass = (it.Mutation and it.Mutation ~= "Normal")
			elseif currentFilter == "NewOnly" then
				pass = (it.IsNew == true)
			end
			if pass then table.insert(displayList, it) end
		end

		-- 4. Trier
		table.sort(displayList, function(a, b)
			if currentSort == "TierDesc" then
				return compareRarityDesc(a, b)
			elseif currentSort == "TierAsc" then
				local apexA = (a.IsApex == true)
				local apexB = (b.IsApex == true)
				if apexA ~= apexB then
					return not apexA
				end
				if (a.Tier or 1) ~= (b.Tier or 1) then
					return (a.Tier or 1) < (b.Tier or 1)
				end
				if (a.MutationMultiplier or 1.0) ~= (b.MutationMultiplier or 1.0) then
					return (a.MutationMultiplier or 1.0) < (b.MutationMultiplier or 1.0)
				end
				return getItemEffectiveGPM(a) < getItemEffectiveGPM(b)
			elseif currentSort == "GPM" then
				local gA = getItemEffectiveGPM(a)
				local gB = getItemEffectiveGPM(b)
				if gA ~= gB then
					return gA > gB
				end
				return compareRarityDesc(a, b)
			elseif currentSort == "Chance" then
				local cA = a.ChanceNum or 1
				local cB = b.ChanceNum or 1
				if cA ~= cB then
					return cA > cB
				end
				return compareRarityDesc(a, b)
			elseif currentSort == "IsNew" then
				if (a.IsNew == true) ~= (b.IsNew == true) then
					return a.IsNew == true
				end
				return compareRarityDesc(a, b)
			end
			return compareRarityDesc(a, b)
		end)

		if #displayList == 0 then
			emptyStateBanner.Position = UDim2.new(0.5, 0, 0, gridTopY)
			emptyStateTxt.Text = "Aucun trou noir ne correspond à ce filtre."
			emptyStateBanner.Visible = true
			return
		end

		-- 5. Construire les cartes Glossy Candy avec GROS Trou Noir centré en haut
		local cardOrbPx = isTouchRecap and 108 or 122
		for rankIdx, item in ipairs(displayList) do
			local mutStyle = MutationsModule.GetThemedStyle(item.Mutation)
			local hasMut = (item.Mutation and item.Mutation ~= "Normal")
			local tierTheme = BlackHolesConfig.GetTierVisualTheme(item.Tier or 1, item.IsApex)
			local cardPalette = getCandyPaletteForItem(item)

			local card = CosmicUIJuice.CreateCandyBanner(
				scroll,
				UDim2.new(1, 0, 1, 0),
				nil,
				cardPalette,
				nil,
				nil,
				12,
				(item.AnomalyRank == "Z" or item.HaloDore or item.IsApex) and 3.5 or 3.0
			)
			card.Name = "Card_" .. tostring(item.Uid)
			card.LayoutOrder = rankIdx
			card.ZIndex = 187

			-- Badge Rang (#1, #2, #3...) en haut à gauche
			local rankPill = Instance.new("TextLabel")
			rankPill.Size = UDim2.new(0, 34, 0, 20)
			rankPill.Position = UDim2.new(0, 8, 0, 6)
			rankPill.BackgroundColor3 = (rankIdx == 1) and Color3.fromRGB(255, 200, 30) or Color3.fromRGB(25, 20, 45)
			rankPill.Font = Enum.Font.Bangers
			rankPill.Text = "#" .. tostring(rankIdx)
			rankPill.TextColor3 = Color3.fromRGB(255, 255, 255)
			rankPill.TextSize = 14
			rankPill.TextXAlignment = Enum.TextXAlignment.Center
			rankPill.ZIndex = 191
			rankPill.Parent = card
			applyComicStyle(rankPill, 6, 1.5)
			addComicTextStroke(rankPill, 1.6)

			-- Badge TIER en haut à droite
			local tBadge = Instance.new("TextLabel")
			tBadge.AnchorPoint = Vector2.new(1, 0)
			tBadge.Size = UDim2.new(0, item.IsApex and 62 or 48, 0, 20)
			tBadge.Position = UDim2.new(1, -8, 0, 6)
			tBadge.BackgroundColor3 = tierTheme.BadgeColor
			tBadge.Font = Enum.Font.Bangers
			tBadge.Text = tierTheme.BadgeText
			tBadge.TextColor3 = Color3.fromRGB(255, 255, 255)
			tBadge.TextSize = 14
			tBadge.TextXAlignment = Enum.TextXAlignment.Center
			tBadge.ZIndex = 191
			tBadge.Parent = card
			applyComicStyle(tBadge, 6, 1.5)
			addComicTextStroke(tBadge, 1.6)

			if item.IsNew then
				local newBadge = Instance.new("TextLabel")
				newBadge.Size = UDim2.new(0, 46, 0, 18)
				newBadge.Position = UDim2.new(0, 8, 0, 28)
				newBadge.BackgroundColor3 = Color3.fromRGB(0, 230, 190)
				newBadge.Font = Enum.Font.Bangers
				newBadge.Text = "★ NEW"
				newBadge.TextColor3 = Color3.fromRGB(255, 255, 255)
				newBadge.TextSize = 12
				newBadge.TextXAlignment = Enum.TextXAlignment.Center
				newBadge.ZIndex = 191
				newBadge.Parent = card
				applyComicStyle(newBadge, 5, 1.5)
				addComicTextStroke(newBadge, 1.5)
			end

			-- GROS Trou Noir centré proéminent (96-110px)
			createBlackHoleCenterpiece(
				card,
				item,
				cardOrbPx,
				UDim2.new(0.5, 0, 0, 8 + cardOrbPx * 0.5),
				Vector2.new(0.5, 0.5),
				189,
				false
			)

			-- Ruban Rareté centré sous le Trou Noir
			local cardRarityStr = string.upper(item.RarityName or tierTheme.PowerTitle or ("TIER " .. tostring(item.Tier or 1)))
			local cardRibbon = CosmicUIJuice.CreateCandyBanner(
				card,
				UDim2.new(0, math.min(cardOrbPx + 34, 156), 0, 18),
				UDim2.new(0.5, 0, 0, cardOrbPx - 2),
				item.IsApex and "Red" or (item.HaloDore and "Gold" or "Indigo"),
				nil,
				nil,
				7,
				1.8
			)
			cardRibbon.AnchorPoint = Vector2.new(0.5, 0)
			cardRibbon.ZIndex = 192
			local cardRibbonTxt = Instance.new("TextLabel")
			cardRibbonTxt.Size = UDim2.new(1, -8, 1, 0)
			cardRibbonTxt.Position = UDim2.new(0, 4, 0, 0)
			cardRibbonTxt.BackgroundTransparency = 1
			cardRibbonTxt.Font = Enum.Font.Bangers
			cardRibbonTxt.Text = cardRarityStr
			cardRibbonTxt.TextColor3 = Color3.fromRGB(255, 255, 255)
			cardRibbonTxt.TextSize = 11
			cardRibbonTxt.TextXAlignment = Enum.TextXAlignment.Center
			cardRibbonTxt.ZIndex = 193
			cardRibbonTxt.Parent = cardRibbon
			addComicTextStroke(cardRibbonTxt, 1.5)
			CosmicUIJuice.ApplyResponsiveText(cardRibbonTxt, 8, 11)

			-- Nom du Trou Noir centré
			local nameY = cardOrbPx + 18
			local nameLabel = Instance.new("TextLabel")
			nameLabel.AnchorPoint = Vector2.new(0.5, 0)
			nameLabel.Size = UDim2.new(1, -14, 0, 22)
			nameLabel.Position = UDim2.new(0.5, 0, 0, nameY)
			nameLabel.BackgroundTransparency = 1
			nameLabel.Font = Enum.Font.Bangers
			local b = (hasMut and mutStyle.Badge ~= "") and (mutStyle.Badge .. " ") or ""
			nameLabel.Text = b .. (item.Name or "Singularité")
			nameLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
			nameLabel.TextSize = 19
			nameLabel.TextXAlignment = Enum.TextXAlignment.Center
			nameLabel.TextTruncate = Enum.TextTruncate.AtEnd
			nameLabel.ZIndex = 190
			nameLabel.Parent = card
			addComicTextStroke(nameLabel, 2.0)

			-- Mutation / Rang & Pureté centré
			local tagLabel = Instance.new("TextLabel")
			tagLabel.AnchorPoint = Vector2.new(0.5, 0)
			tagLabel.Size = UDim2.new(1, -14, 0, 18)
			tagLabel.Position = UDim2.new(0.5, 0, 0, nameY + 22)
			tagLabel.BackgroundTransparency = 1
			tagLabel.Font = Enum.Font.FredokaOne
			tagLabel.TextSize = 13
			tagLabel.TextXAlignment = Enum.TextXAlignment.Center
			tagLabel.TextTruncate = Enum.TextTruncate.AtEnd
			tagLabel.ZIndex = 190
			if hasMut then
				tagLabel.Text = string.format("%s • %s %.0f%%", mutStyle.TagText, item.AnomalyRank or "B", item.Purity or 100.0)
			else
				tagLabel.Text = string.format("Rang %s • %.1f%%", item.AnomalyRank or "B", item.Purity or 100.0)
			end
			tagLabel.TextColor3 = Color3.fromRGB(245, 245, 255)
			tagLabel.Parent = card
			addComicTextStroke(tagLabel, 1.5)

			-- +GPM & Odds centré
			local baseGpm, _ = BlackHolesConfig.CalculateBlackHoleGPM(item)
			local oddsStr = item.ExactOddsStr or item.Chance or "1/2"
			local statsLabel = Instance.new("TextLabel")
			statsLabel.AnchorPoint = Vector2.new(0.5, 0)
			statsLabel.Size = UDim2.new(1, -14, 0, 18)
			statsLabel.Position = UDim2.new(0.5, 0, 0, nameY + 40)
			statsLabel.BackgroundTransparency = 1
			statsLabel.Font = Enum.Font.Bangers
			statsLabel.Text = string.format("+%s Or/min  •  %s", formatNumber(baseGpm), oddsStr)
			statsLabel.TextColor3 = Color3.fromRGB(255, 235, 95)
			statsLabel.TextSize = 15
			statsLabel.TextXAlignment = Enum.TextXAlignment.Center
			statsLabel.TextTruncate = Enum.TextTruncate.AtEnd
			statsLabel.ZIndex = 190
			statsLabel.Parent = card
			addComicTextStroke(statsLabel, 1.8)

			-- Bouton Glossy Candy Vendre individuel centré
			local scrapVal = item.ScrapValue or 80
			local sellBtn = Instance.new("TextButton")
			sellBtn.AnchorPoint = Vector2.new(0.5, 0)
			sellBtn.Size = UDim2.new(1, -16, 0, 30)
			sellBtn.Position = UDim2.new(0.5, 0, 1, -36)
			sellBtn.Font = Enum.Font.Bangers
			sellBtn.Text = "♻️ VENDRE : +$" .. formatNumber(scrapVal)
			sellBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
			sellBtn.TextSize = 16
			sellBtn.TextXAlignment = Enum.TextXAlignment.Center
			sellBtn.ZIndex = 191
			sellBtn.Parent = card
			CosmicUIJuice.StyleCandyButton(sellBtn, "Orange", nil, nil, 8, 2.2)

			sellBtn.MouseButton1Click:Connect(function()
				CosmicSoundService.PlayUIClick()
				local success = scrapBlackHoleFunction:InvokeServer(item.Uid)
				if success then
					CosmicSoundService.PlayPurchaseSuccess()
					for idx, it in ipairs(wonItems) do
						if it.Uid == item.Uid then
							table.remove(wonItems, idx)
							break
						end
					end
					updateEquipBestBtn()
					local tw = TweenService:Create(card, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
						Size = UDim2.new(0, 0, 0, 0),
						BackgroundTransparency = 1,
					})
					tw:Play()
					tw.Completed:Connect(function()
						renderView()
					end)
				end
			end)

			cardMap[item.Uid] = card
		end
	end

	renderView()

	-- BARRE DOPAMINE CONTEXTUELLE (OPTIONS ACCESSOIRES GLOSSY CANDY)
	local dopamineBar = Instance.new("Frame")
	dopamineBar.Name = "DopamineBar"
	dopamineBar.AnchorPoint = Vector2.new(0.5, 0)
	dopamineBar.Size = UDim2.new(1, -24, 0, 30)
	dopamineBar.Position = UDim2.new(0.5, 0, 1, -90)
	dopamineBar.BackgroundTransparency = 1
	dopamineBar.ZIndex = 190
	dopamineBar.Parent = recapBox

	local function applyDopaminePadding(btn: TextButton)
		local pad = Instance.new("UIPadding")
		pad.PaddingLeft = UDim.new(0, 6)
		pad.PaddingRight = UDim.new(0, 6)
		pad.Parent = btn
		CosmicUIJuice.ApplyResponsiveText(btn, 9, 14)
	end

	local nearMissBtn = Instance.new("TextButton")
	nearMissBtn.Size = UDim2.new(0.24, -4, 1, 0)
	nearMissBtn.Position = UDim2.new(0, 0, 0, 0)
	nearMissBtn.Font = Enum.Font.Bangers
	nearMissBtn.Text = string.format("⏪ MYTHIQUE VOISIN (%d R$)", MonetizationConfig.GetCachedRobuxPrice("NearMissSecondChance"))
	nearMissBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	nearMissBtn.TextSize = 14
	nearMissBtn.TextScaled = true
	nearMissBtn.ZIndex = 191
	nearMissBtn.Parent = dopamineBar
	CosmicUIJuice.StyleCandyButton(nearMissBtn, "Red", nil, nil, 8, 2.2)
	applyDopaminePadding(nearMissBtn)

	local rerollSZBtn = Instance.new("TextButton")
	rerollSZBtn.Size = UDim2.new(0.24, -4, 1, 0)
	rerollSZBtn.Position = UDim2.new(0.24, 2, 0, 0)
	rerollSZBtn.Font = Enum.Font.Bangers
	rerollSZBtn.Text = string.format("🎲 RANG S/Z (%d R$)", MonetizationConfig.GetCachedRobuxPrice("RerollRankSZ"))
	rerollSZBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	rerollSZBtn.TextSize = 14
	rerollSZBtn.TextScaled = true
	rerollSZBtn.ZIndex = 191
	rerollSZBtn.Parent = dopamineBar
	CosmicUIJuice.StyleCandyButton(rerollSZBtn, "Gold", nil, nil, 8, 2.2)
	applyDopaminePadding(rerollSZBtn)

	local antimatterBtn = Instance.new("TextButton")
	antimatterBtn.Size = UDim2.new(0.26, -4, 1, 0)
	antimatterBtn.Position = UDim2.new(0.48, 2, 0, 0)
	antimatterBtn.Font = Enum.Font.Bangers
	antimatterBtn.Text = string.format("✨ ANTIMATIÈRE (%d R$)", MonetizationConfig.GetCachedRobuxPrice("InstantAntimatter"))
	antimatterBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	antimatterBtn.TextSize = 14
	antimatterBtn.TextScaled = true
	antimatterBtn.ZIndex = 191
	antimatterBtn.Parent = dopamineBar
	CosmicUIJuice.StyleCandyButton(antimatterBtn, "Purple", nil, nil, 8, 2.2)
	applyDopaminePadding(antimatterBtn)

	local overloadBtn = Instance.new("TextButton")
	overloadBtn.Name = "OverloadGambleBtn"
	overloadBtn.Size = UDim2.new(0.26, -2, 1, 0)
	overloadBtn.Position = UDim2.new(0.74, 2, 0, 0)
	overloadBtn.Font = Enum.Font.Bangers
	overloadBtn.Text = "⚡ 50/50 SURCHARGE (GRATUIT)"
	overloadBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	overloadBtn.TextSize = 14
	overloadBtn.TextScaled = true
	overloadBtn.ZIndex = 191
	overloadBtn.Parent = dopamineBar
	CosmicUIJuice.StyleCandyButton(overloadBtn, "Orange", nil, nil, 8, 2.2)
	applyDopaminePadding(overloadBtn)

	local pendingLiveAction: string? = nil
	local pendingLiveTargetUid: string? = nil
	local recapSyncConn: RBXScriptConnection? = nil
	recapSyncConn = dataSyncEvent.OnClientEvent:Connect(function(syncData)
		if not recapBox.Parent then
			if recapSyncConn then
				recapSyncConn:Disconnect()
				recapSyncConn = nil
			end
			return
		end
		if not pendingLiveAction or not syncData or typeof(syncData.Inventory) ~= "table" then
			return
		end
		if pendingLiveAction == "NearMissSecondChance" then
			pendingLiveAction = nil
			CosmicSoundService.PlayPurchaseSuccess()
			nearMissBtn.Text = "✅ MYTHIQUE VOISIN CAPTURÉ !"
			CosmicUIJuice.SetCandyButtonPalette(nearMissBtn, "Emerald")
			subtitle.Text = "⏪ Seconde chance livrée dans votre Vault !"
		elseif (pendingLiveAction == "RerollRankSZ" or pendingLiveAction == "InstantAntimatter") and pendingLiveTargetUid then
			for _, invItem in ipairs(syncData.Inventory) do
				if invItem.Uid == pendingLiveTargetUid then
					local best = getBestItem()
					if best and best.Uid == pendingLiveTargetUid then
						if pendingLiveAction == "RerollRankSZ" and (invItem.AnomalyRank == "S" or invItem.AnomalyRank == "Z") then
							pendingLiveAction = nil
							best.AnomalyRank = invItem.AnomalyRank
							best.Purity = invItem.Purity
							best.HaloDore = invItem.HaloDore
							CosmicSoundService.PlayPurchaseSuccess()
							rerollSZBtn.Text = string.format("👑 RANG %s ACTIVÉ !", tostring(invItem.AnomalyRank))
							CosmicUIJuice.SetCandyButtonPalette(rerollSZBtn, "Emerald")
							subtitle.Text = string.format("🎲 Pureté %.1f%% (Rang %s) confirmée !", tonumber(invItem.Purity) or 105, tostring(invItem.AnomalyRank))
							renderView()
						elseif pendingLiveAction == "InstantAntimatter" and invItem.Mutation == "Antimatter" then
							pendingLiveAction = nil
							best.Mutation = "Antimatter"
							best.MutationId = "Antimatter"
							best.MutationName = "Antimatière"
							best.MutationMultiplier = MutationsModule.GetThemedStyle("Antimatter").Multiplier
							CosmicSoundService.PlayPurchaseSuccess()
							antimatterBtn.Text = "🌌 ANTIMATIÈRE ACTIVE !"
							CosmicUIJuice.SetCandyButtonPalette(antimatterBtn, "Emerald")
							subtitle.Text = "✨ Transmutation Antimatière confirmée !"
							renderView()
						end
					end
					break
				end
			end
		end
	end)
	recapBox.Destroying:Connect(function()
		if recapSyncConn then
			recapSyncConn:Disconnect()
			recapSyncConn = nil
		end
	end)

	nearMissBtn.MouseButton1Click:Connect(function()
		CosmicSoundService.PlayUIClick()
		local res = promptMonetizationFunction:InvokeServer("NearMissSecondChance")
		if res and res.Success then
			if res.Granted then
				CosmicSoundService.PlayPurchaseSuccess()
				nearMissBtn.Text = "✅ MYTHIQUE VOISIN CAPTURÉ !"
				CosmicUIJuice.SetCandyButtonPalette(nearMissBtn, "Emerald")
				subtitle.Text = res.Message or "Mythique voisin ajouté au Vault !"
			else
				pendingLiveAction = "NearMissSecondChance"
				subtitle.Text = res.Message or "🛒 Fenêtre d'achat Roblox ouverte..."
			end
		elseif res and res.Error then
			CosmicSoundService.PlayPurchaseFailed()
			subtitle.Text = "⚠️ " .. tostring(res.Error)
		end
	end)

	if LocalPlayer:GetAttribute("PaidRandomRestricted") == true then
		rerollSZBtn.Active = false
		rerollSZBtn.AutoButtonColor = false
		CosmicUIJuice.SetCandyButtonPalette(rerollSZBtn, "Slate")
		rerollSZBtn.Text = "🚫 RESTREINT"
	end

	rerollSZBtn.MouseButton1Click:Connect(function()
		if LocalPlayer:GetAttribute("PaidRandomRestricted") == true then
			CosmicSoundService.PlayPurchaseFailed()
			subtitle.Text = "🚫 Achats aléatoires restreints dans votre région (PolicyService)."
			return
		end
		CosmicSoundService.PlayUIClick()
		local best = getBestItem()
		local targetUid = best and best.Uid or nil
		local res = promptMonetizationFunction:InvokeServer("RerollRankSZ", targetUid)
		if res and res.Success then
			if res.Granted then
				CosmicSoundService.PlayPurchaseSuccess()
				if best then
					best.AnomalyRank = "Z"
					best.Purity = 120.0
					best.HaloDore = true
				end
				rerollSZBtn.Text = "👑 RANG Z ACTIVÉ !"
				CosmicUIJuice.SetCandyButtonPalette(rerollSZBtn, "Emerald")
				renderView()
			else
				pendingLiveAction = "RerollRankSZ"
				pendingLiveTargetUid = targetUid
				subtitle.Text = res.Message or "🛒 Fenêtre d'achat Roblox ouverte..."
			end
		elseif res and res.Error then
			CosmicSoundService.PlayPurchaseFailed()
			subtitle.Text = "⚠️ " .. tostring(res.Error)
		end
	end)

	antimatterBtn.MouseButton1Click:Connect(function()
		CosmicSoundService.PlayUIClick()
		local best = getBestItem()
		local targetUid = best and best.Uid or nil
		local res = promptMonetizationFunction:InvokeServer("InstantAntimatter", targetUid)
		if res and res.Success then
			if res.Granted then
				CosmicSoundService.PlayPurchaseSuccess()
				if best then
					best.Mutation = "Antimatter"
					best.MutationId = "Antimatter"
					best.MutationName = "Antimatière"
					best.MutationMultiplier = MutationsModule.GetThemedStyle("Antimatter").Multiplier
				end
				antimatterBtn.Text = "🌌 ANTIMATIÈRE ACTIVE !"
				CosmicUIJuice.SetCandyButtonPalette(antimatterBtn, "Emerald")
				renderView()
			else
				pendingLiveAction = "InstantAntimatter"
				pendingLiveTargetUid = targetUid
				subtitle.Text = res.Message or "🛒 Fenêtre d'achat Roblox ouverte..."
			end
		elseif res and res.Error then
			CosmicSoundService.PlayPurchaseFailed()
			subtitle.Text = "⚠️ " .. tostring(res.Error)
		end
	end)

	local overloadBusy = false
	overloadBtn.MouseButton1Click:Connect(function()
		if overloadBusy then return end
		local best = getBestItem()
		if not best or not best.Uid or best.Overloaded then
			overloadBtn.Text = "INDISPONIBLE"
			return
		end
		overloadBusy = true
		CosmicSoundService.PlayUIClick()
		overloadBtn.Text = "⚡ SURCHARGE EN COURS..."
		CosmicUIJuice.SetCandyButtonPalette(overloadBtn, "Gold")

		task.delay(0.55, function()
			local ok, res = pcall(function()
				return overloadBlackHoleFunction:InvokeServer(best.Uid)
			end)
			overloadBusy = false
			if ok and res and res.Success then
				if res.Won then
					CosmicSoundService.PlayPurchaseSuccess()
					best.Overloaded = true
					best.Purity = res.Purity or best.Purity
					best.AnomalyRank = res.AnomalyRank or best.AnomalyRank
					best.HaloDore = res.HaloDore
					if res.Mutation then
						best.Mutation = res.Mutation
						best.MutationId = res.MutationId or res.Mutation
						best.MutationName = res.MutationName or best.MutationName
						best.MutationBadge = res.MutationBadge or best.MutationBadge
						best.MutationMultiplier = res.MutationMultiplier or MutationsModule.GetThemedStyle(res.Mutation).Multiplier
					end
					if res.SolarMass then best.SolarMass = res.SolarMass end
					if res.SizePrefix then best.SizePrefix = res.SizePrefix end
					if res.Chance then best.Chance = res.Chance end
					overloadBtn.Text = "👑 SURCHARGE RÉUSSIE !"
					CosmicUIJuice.SetCandyButtonPalette(overloadBtn, "Emerald")
					subtitle.Text = res.Message or "⚡ Surcharge 50/50 réussie !"
				else
					CosmicSoundService.PlayUIClick()
					for i = #wonItems, 1, -1 do
						if wonItems[i].Uid == best.Uid then
							table.remove(wonItems, i)
							break
						end
					end
					overloadBtn.Text = "💥 EFFONDREMENT !"
					CosmicUIJuice.SetCandyButtonPalette(overloadBtn, "Red")
					subtitle.Text = res.Message or "💥 Effondrement ! Ressources récupérées."
					updateEquipBestBtn()
				end
				renderView()
			else
				overloadBtn.Text = "⚠️ " .. tostring((res and res.Error) or "ERREUR")
				CosmicUIJuice.SetCandyButtonPalette(overloadBtn, "Slate")
			end
		end)
	end)

	-- BARRE D'ACTIONS INFÉRIEURE (100% GLOSSY CANDY)
	local bottomBar = Instance.new("Frame")
	bottomBar.Name = "BottomBar"
	bottomBar.Size = UDim2.new(1, -24, 0, 50)
	bottomBar.Position = UDim2.new(0, 12, 1, -56)
	bottomBar.BackgroundTransparency = 1
	bottomBar.ZIndex = 186
	bottomBar.Parent = recapBox

	if isSingleMode then
		local singleItem = wonItems[1]
		local scrapVal = singleItem and (singleItem.ScrapValue or 80) or 80

		local sellSingleBtn = Instance.new("TextButton")
		sellSingleBtn.Name = "SellSingleBtn"
		sellSingleBtn.Size = UDim2.new(0.28, -4, 0, 44)
		sellSingleBtn.Position = UDim2.new(0, 0, 0, 3)
		sellSingleBtn.Font = Enum.Font.Bangers
		sellSingleBtn.Text = "♻️ VENDRE (+$" .. formatNumber(scrapVal) .. ")"
		sellSingleBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
		sellSingleBtn.TextSize = 18
		sellSingleBtn.ZIndex = 188
		sellSingleBtn.Parent = bottomBar
		CosmicUIJuice.StyleCandyButton(sellSingleBtn, "Orange", nil, nil, 10, 2.8)
		CosmicUIJuice.ApplyResponsiveText(sellSingleBtn, 12, 18)
		singleSellBtn = sellSingleBtn

		local equipSingleBtn = Instance.new("TextButton")
		equipSingleBtn.Name = "EquipSingleBtn"
		equipSingleBtn.AnchorPoint = Vector2.new(0.5, 0)
		equipSingleBtn.Size = UDim2.new(0.34, -4, 0, 44)
		equipSingleBtn.Position = UDim2.new(0.45, 0, 0, 3)
		equipSingleBtn.Font = Enum.Font.Bangers
		equipSingleBtn.Text = "⚡ ÉQUIPER"
		equipSingleBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
		equipSingleBtn.TextSize = 20
		equipSingleBtn.ZIndex = 188
		equipSingleBtn.Parent = bottomBar
		CosmicUIJuice.StyleCandyButton(equipSingleBtn, "Emerald", nil, nil, 10, 2.8)
		CosmicUIJuice.ApplyResponsiveText(equipSingleBtn, 13, 20)
		singleEquipBtn = equipSingleBtn

		local continueBtn = Instance.new("TextButton")
		continueBtn.Name = "ContinueBtn"
		continueBtn.AnchorPoint = Vector2.new(1, 0)
		continueBtn.Size = UDim2.new(0.36, 0, 0, 46)
		continueBtn.Position = UDim2.new(1, 0, 0, 2)
		continueBtn.Font = Enum.Font.Bangers
		continueBtn.Text = "✅ CONTINUER"
		continueBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
		continueBtn.TextSize = 22
		continueBtn.ZIndex = 188
		continueBtn.Parent = bottomBar
		CosmicUIJuice.StyleCandyButton(continueBtn, "Gold", nil, nil, 10, 3.0)
		CosmicUIJuice.ApplyResponsiveText(continueBtn, 14, 22)

		sellSingleBtn.MouseButton1Click:Connect(function()
			local target = wonItems[1]
			if not target then return end
			CosmicSoundService.PlayUIClick()
			local success = scrapBlackHoleFunction:InvokeServer(target.Uid)
			if success then
				CosmicSoundService.PlayPurchaseSuccess()
				table.remove(wonItems, 1)
				sellSingleBtn.Text = "✅ VENDU (+$" .. formatNumber(scrapVal) .. ")"
				CosmicUIJuice.SetCandyButtonPalette(sellSingleBtn, "Slate")
				if singleEquipBtn then
					singleEquipBtn.Active = false
					CosmicUIJuice.SetCandyButtonPalette(singleEquipBtn, "Slate")
				end
				task.delay(0.35, function()
					if overlay and overlay.Parent then
						overlay:Destroy()
						if onFinished then onFinished() end
					end
				end)
			end
		end)

		equipSingleBtn.MouseButton1Click:Connect(function()
			local target = wonItems[1]
			if not target then return end
			CosmicSoundService.PlayUIClick()
			local ok, msg = equipBlackHoleFunction:InvokeServer(target.Uid)
			if ok then
				CosmicSoundService.PlayPurchaseSuccess()
				equipSingleBtn.Text = "✅ ÉQUIPÉ !"
				CosmicUIJuice.SetCandyButtonPalette(equipSingleBtn, "Owned")
			else
				CosmicSoundService.PlayPurchaseFailed()
				equipSingleBtn.Text = "⚠️ " .. tostring(msg or "ERREUR")
				CosmicUIJuice.SetCandyButtonPalette(equipSingleBtn, "Red")
			end
		end)

		continueBtn.MouseButton1Click:Connect(function()
			CosmicSoundService.PlayUIClick()
			overlay:Destroy()
			if onFinished then onFinished() end
		end)
	else
		-- 1. Bouton Recycler Doublons
		local scrapDupsBtn = Instance.new("TextButton")
		scrapDupsBtn.Name = "RecycleBtn"
		scrapDupsBtn.Size = UDim2.new(0.25, 0, 0, 40)
		scrapDupsBtn.Position = UDim2.new(0, 0, 0, 5)
		scrapDupsBtn.Font = Enum.Font.Bangers
		scrapDupsBtn.Text = "♻️ DOUBLONS"
		scrapDupsBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
		scrapDupsBtn.TextSize = 18
		scrapDupsBtn.ZIndex = 188
		scrapDupsBtn.Parent = bottomBar
		CosmicUIJuice.StyleCandyButton(scrapDupsBtn, "Orange", nil, nil, 10, 2.5)
		CosmicUIJuice.ApplyResponsiveText(scrapDupsBtn, 11, 18)

		scrapDupsBtn.MouseButton1Click:Connect(function()
			CosmicSoundService.PlayUIClick()
			local success, totalGains, count, scrappedUids = scrapDuplicatesFunction:InvokeServer()
			if success and count > 0 and scrappedUids then
				CosmicSoundService.PlayPurchaseSuccess()
				scrapDupsBtn.Text = string.format("✅ VENDU %d (+%s)", count, formatNumber(totalGains))
				CosmicUIJuice.SetCandyButtonPalette(scrapDupsBtn, "Slate")

				local scrappedSet = {}
				for _, u in ipairs(scrappedUids) do scrappedSet[u] = true end

				local remaining = {}
				for _, it in ipairs(wonItems) do
					if not scrappedSet[it.Uid] then
						table.insert(remaining, it)
					end
				end
				wonItems = remaining

				subtitle.Text = string.format("%d orbe(s) conservée(s) • %d doublon(s) recyclé(s) (+%s)", #wonItems, count, formatNumber(totalGains))
				renderView()
				updateEquipBestBtn()
			else
				scrapDupsBtn.Text = "AUCUN DOUBLON"
			end
		end)

		-- 2. Bouton Équiper le Meilleur
		local equipBestBtn = Instance.new("TextButton")
		equipBestBtn.Name = "EquipBestBtn"
		equipBestBtn.AnchorPoint = Vector2.new(0.5, 0)
		equipBestBtn.Size = UDim2.new(0.33, 0, 0, 44)
		equipBestBtn.Position = UDim2.new(0.435, 0, 0, 3)
		equipBestBtn.Font = Enum.Font.Bangers
		equipBestBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
		equipBestBtn.TextSize = 20
		equipBestBtn.ZIndex = 188
		equipBestBtn.Parent = bottomBar
		CosmicUIJuice.StyleCandyButton(equipBestBtn, "Emerald", nil, nil, 10, 2.8)
		CosmicUIJuice.ApplyResponsiveText(equipBestBtn, 12, 20)

		updateEquipBestBtn = function()
			local best = getBestItem()
			if best then
				equipBestBtn.Text = string.format("👑 ÉQUIPER MEILLEUR (T%d)", best.Tier or 1)
				equipBestBtn.AutoButtonColor = true
				CosmicUIJuice.SetCandyButtonPalette(equipBestBtn, "Emerald")
			else
				equipBestBtn.Text = "AUCUN OBJET DISPONIBLE"
				equipBestBtn.AutoButtonColor = false
				CosmicUIJuice.SetCandyButtonPalette(equipBestBtn, "Slate")
			end
		end
		updateEquipBestBtn()

		equipBestBtn.MouseButton1Click:Connect(function()
			CosmicSoundService.PlayUIClick()
			local success, msg = equipBestBlackHolesFunction:InvokeServer()
			if success then
				CosmicSoundService.PlayPurchaseSuccess()
				equipBestBtn.Text = "✅ " .. tostring(msg or "MEILLEURS ÉQUIPÉS !")
				CosmicUIJuice.SetCandyButtonPalette(equipBestBtn, "Owned")
			else
				equipBestBtn.Text = "⚠️ " .. tostring(msg or "ERREUR")
				CosmicUIJuice.SetCandyButtonPalette(equipBestBtn, "Red")
			end
		end)

		-- 3. Bouton Tout Récupérer (PRIMAIRE XL)
		local collectAllBtn = Instance.new("TextButton")
		collectAllBtn.Name = "CollectAllBtn"
		collectAllBtn.AnchorPoint = Vector2.new(1, 0)
		collectAllBtn.Size = UDim2.new(0.38, 0, 0, 46)
		collectAllBtn.Position = UDim2.new(1, 0, 0, 2)
		collectAllBtn.Font = Enum.Font.Bangers
		collectAllBtn.Text = "✅ TOUT CONSERVER"
		collectAllBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
		collectAllBtn.TextSize = 24
		collectAllBtn.ZIndex = 188
		collectAllBtn.Parent = bottomBar
		CosmicUIJuice.StyleCandyButton(collectAllBtn, "Gold", nil, nil, 10, 3.0)
		CosmicUIJuice.ApplyResponsiveText(collectAllBtn, 14, 24)

		collectAllBtn.MouseButton1Click:Connect(function()
			CosmicSoundService.PlayUIClick()
			overlay:Destroy()
			if onFinished then onFinished() end
		end)
	end
end

--------------------------------------------------------------------------------
-- API PRINCIPALE DU SERVICE D'OUVERTURE
--------------------------------------------------------------------------------
function CaseOpeningService.PlayOpening(
	boxDef: any,
	rawWonItems: { any },
	onFinished: (() -> ())?,
	isTurbo: boolean?
)
	local overlay = getOrCreateOverlay()
	if not overlay then
		if onFinished then onFinished() end
		return
	end
	local wonItems = {}
	for _, it in ipairs(rawWonItems) do
		table.insert(wonItems, resolveItemDef(it))
	end

	local finishedCalled = false
	local function finishOnce()
		if finishedCalled then return end
		finishedCalled = true
		if onFinished then onFinished() end
	end

	overlay.Destroying:Connect(finishOnce)

	if isTurbo then
		showRecapScreen(overlay, boxDef, wonItems, finishOnce)
		task.delay(1.1, function()
			if overlay and overlay.Parent then
				overlay:Destroy()
				finishOnce()
			end
		end)
		return
	end

	-- Pour les ouvertures massives (> 10 packs), jouer la fracture puis un Top-6 Showcase
	local rouletteItems = wonItems
	if #wonItems > 10 then
		local sorted = table.clone(wonItems)
		table.sort(sorted, function(a, b)
			if (a.IsApex == true) ~= (b.IsApex == true) then
				return a.IsApex == true
			end
			if (a.Tier or 1) ~= (b.Tier or 1) then
				return (a.Tier or 1) > (b.Tier or 1)
			end
			return (a.EffectiveMultiplier or 1) > (b.EffectiveMultiplier or 1)
		end)
		rouletteItems = {}
		for i = 1, math.min(6, #sorted) do
			table.insert(rouletteItems, sorted[i])
		end
	end

	-- Détecter dès le début s'il y a un item nécessitant confinement, pour que toute fermeture
	-- prématurée de l'overlay (même pendant CapsuleCrack ou Roulettes) résolve le confinement en échec.
	local containmentItem: any = nil
	for _, it in ipairs(wonItems) do
		if it.RequiresContainment == true then
			if not containmentItem or (it.IsApex and not containmentItem.IsApex) or ((it.Tier or 1) > (containmentItem.Tier or 1) and not containmentItem.IsApex) then
				containmentItem = it
			end
		end
	end
	local containmentStarted = false
	local containmentDone = false
	if containmentItem and containmentItem.Uid then
		overlay.Destroying:Connect(function()
			if not containmentDone and not containmentStarted then
				containmentDone = true
				task.spawn(function()
					pcall(function()
						resolveContainmentFunction:InvokeServer(containmentItem.Uid, false)
					end)
				end)
			end
		end)
	end

	-- 1. Phase de fracture de la capsule (1 seule capsule même pour 10x–50x)
	playCapsuleCrack(overlay, boxDef, function()
		-- 2. Phase des roulettes horizontales en parallèle
		playHorizontalRoulettes(overlay, boxDef, rouletteItems, function()
			-- 2B & 2C : Screen-Shatter Cutscene & Fisch Gravity Containment Bar si applicable
			local bestItem = wonItems[1]
			for _, it in ipairs(wonItems) do
				if (it.IsApex and not bestItem.IsApex) or ((it.Tier or 1) > (bestItem.Tier or 1) and not bestItem.IsApex) then
					bestItem = it
				end
			end

			local shouldShatter = bestItem and (bestItem.IsApex == true or (bestItem.SlotIndex or 1) >= 4 or (bestItem.ChanceNum or 1) >= 100)

			local function proceedToRecap()
				containmentDone = true
				showRecapScreen(overlay, boxDef, wonItems, finishOnce)
			end

			local function proceedToContainment()
				if containmentItem then
					containmentStarted = true
					playGravityContainment(overlay, containmentItem, proceedToRecap, wonItems)
				else
					proceedToRecap()
				end
			end

			if shouldShatter then
				playScreenShatterCutscene(overlay, bestItem, proceedToContainment)
			else
				proceedToContainment()
			end
		end, #wonItems)
	end)
end

-- Rétrocompatibilité avec les signatures précédentes
function CaseOpeningService.PlaySingleSpin(boxDef: any, rawWonItem: any, onFinished: (() -> ())?)
	CaseOpeningService.PlayOpening(boxDef, { rawWonItem }, onFinished)
end

function CaseOpeningService.PlayMultiSpin(boxDef: any, rawWonItems: { any }, onFinished: (() -> ())?)
	CaseOpeningService.PlayOpening(boxDef, rawWonItems, onFinished)
end

return table.freeze(CaseOpeningService)
