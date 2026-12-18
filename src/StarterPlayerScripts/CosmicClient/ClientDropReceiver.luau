--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local UserInputService = game:GetService("UserInputService")
local ProximityPromptService = game:GetService("ProximityPromptService")
local Workspace = game:GetService("Workspace")
local Lighting = game:GetService("Lighting")

local IS_MOBILE = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
local MAX_ACTIVE_DROPS = IS_MOBILE and 12 or 24
local activeDropCount = 0

local LocalPlayer = Players.LocalPlayer
local Camera = Workspace.CurrentCamera
local ComicPopupService = require(script.Parent.ComicPopupService)
local CosmicSoundService = require(script.Parent.CosmicSoundService)
local CosmicUIJuice = require(script.Parent.CosmicUIJuice)
local TrellisAssetMap = require(ReplicatedStorage:WaitForChild("CosmicConfig"):WaitForChild("TrellisAssetMap"))

local cosmicNetwork = ReplicatedStorage:WaitForChild("CosmicNetwork")
local itemDroppedEvent = cosmicNetwork:WaitForChild("ItemDroppedEvent") :: RemoteEvent
local feverEvent = cosmicNetwork:WaitForChild("FeverStateChangedEvent") :: RemoteEvent
local fieldPickupCollectedEvent = cosmicNetwork:WaitForChild("FieldPickupCollectedEvent") :: RemoteEvent
local meteorStrikeEvent = cosmicNetwork:WaitForChild("MeteorStrikeEvent", 10) :: RemoteEvent?
local dataSyncEvent = cosmicNetwork:WaitForChild("DataSyncEvent") :: RemoteEvent
local activateOverclockFunction = cosmicNetwork:WaitForChild("ActivateOverclockFunction") :: RemoteFunction
local overclockTapBusy = false

ProximityPromptService.PromptTriggered:Connect(function(prompt: ProximityPrompt, playerWhoTriggered: Player)
	if playerWhoTriggered == LocalPlayer and prompt.Name == "OverclockPrompt" then
		CosmicSoundService.PlayUIClick()
		local ok, success, msg = pcall(function()
			return activateOverclockFunction:InvokeServer()
		end)
		if ok and success then
			CosmicSoundService.PlayPurchaseSuccess()
			local now = os.time()
			localActiveBuffs.OverclockEndTime = now + 25
			localActiveBuffs.OverclockCooldownEndTime = now + 45
			if ComicPopupService and ComicPopupService.Show then
				ComicPopupService.Show(tostring(msg or "⚡ SURCHARGE ACTIVÉE (+25% Vitesse 25s) !"), Color3.fromRGB(255, 215, 0))
			end
		elseif ok and not success then
			local errMsg = tostring(msg or "Erreur Surcharge")
			warn("[Overclock] Échec prompt :", errMsg)
			if ComicPopupService and ComicPopupService.Show then
				ComicPopupService.Show("⚡ " .. errMsg, Color3.fromRGB(255, 140, 40))
			end
		end
	end
end)

local localActiveBuffs = { OverclockEndTime = 0, OverclockCooldownEndTime = 0 }
local localDimension = 1
local localUniverse = 1
dataSyncEvent.OnClientEvent:Connect(function(data: any)
	if data then
		if data.ActiveBuffs then
			localActiveBuffs = data.ActiveBuffs
		end
		if data.Dimension then
			localDimension = data.Dimension
		end
		if data.Universe then
			localUniverse = data.Universe
		end
	end
end)

-- Suppression défensive d'un éventuel ancien flash plein écran CosmicImpactFlash
local oldFlash = Lighting:FindFirstChild("CosmicImpactFlash")
if oldFlash then
	oldFlash:Destroy()
end

local function getMinRarePopupTier(dim: number, universe: number): number
	if universe >= 2 then return 8 end
	if dim >= 12 then return 7 end
	if dim >= 9 then return 6 end
	if dim >= 6 then return 5 end
	if dim >= 3 then return 4 end
	return 3
end

local rarePopupFrame: Frame? = nil
local rarePopupLabel: TextLabel? = nil
local rarePopupStroke: UIStroke? = nil
local rarePopupToken = 0
local activeRarePopupTier = 0

local function getOrCreateRarePopup(): (Frame?, TextLabel?, UIStroke?)
	if rarePopupFrame and rarePopupFrame.Parent then
		return rarePopupFrame, rarePopupLabel, rarePopupStroke
	end
	local pgui = LocalPlayer and LocalPlayer:FindFirstChild("PlayerGui")
	local hud = pgui and pgui:FindFirstChild("CosmicHUD")
	if not hud then
		return nil, nil, nil
	end

	local f = Instance.new("Frame")
	f.Name = "RareSpawnPopup"
	f.AnchorPoint = Vector2.new(0.5, 0)
	f.Size = UDim2.new(0, 380, 0, 36)
	f.Position = UDim2.new(0.5, 0, 0, 72)
	f.BackgroundColor3 = Color3.fromRGB(16, 12, 32)
	f.BackgroundTransparency = 0.12
	f.Visible = false
	f.ZIndex = 60
	f.Parent = hud

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 10)
	corner.Parent = f

	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 2.5
	stroke.Color = Color3.fromRGB(255, 215, 0)
	stroke.Parent = f

	local lbl = Instance.new("TextLabel")
	lbl.Name = "PopupText"
	lbl.Size = UDim2.new(1, -16, 1, 0)
	lbl.Position = UDim2.new(0, 8, 0, 0)
	lbl.BackgroundTransparency = 1
	lbl.Font = Enum.Font.Bangers
	lbl.Text = ""
	lbl.TextColor3 = Color3.fromRGB(255, 255, 255)
	lbl.TextSize = 18
	lbl.TextScaled = true
	lbl.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
	lbl.TextStrokeTransparency = 0.15
	lbl.ZIndex = 61
	lbl.Parent = f

	local tc = Instance.new("UITextSizeConstraint")
	tc.MaxTextSize = 19
	tc.MinTextSize = 11
	tc.Parent = lbl

	rarePopupFrame = f
	rarePopupLabel = lbl
	rarePopupStroke = stroke

	local function updateRarePopupPos()
		local yPos = CosmicUIJuice.GetBannerBaseY(hud :: ScreenGui)
		local coreBar = hud:FindFirstChild("UnstableCoreTopBar") :: GuiObject?
		if coreBar and coreBar.Visible then
			yPos += 62
		end
		local wildHud = pgui and pgui:FindFirstChild("WildRiftHud")
		local wildBanner = wildHud and wildHud:FindFirstChild("WildSpawnBanner") :: GuiObject?
		if wildBanner and wildBanner.Visible then
			yPos += 62
		end
		f.Position = UDim2.new(0.5, 0, 0, yPos)
	end

	CosmicUIJuice.OnViewportChanged(updateRarePopupPos)
	f:SetAttribute("UpdatePosFn", true)
	updateRarePopupPos()

	return f, lbl, stroke
end

local function showRareSpawnPopup(tierId: number, itemName: string, tierName: string, color: Color3)
	local f, lbl, stroke = getOrCreateRarePopup()
	if not f or not lbl or not stroke then return end

	-- Garder l'item le plus rare visible s'il n'a pas encore expiré
	if f.Visible and tierId < activeRarePopupTier then
		return
	end

	activeRarePopupTier = tierId
	rarePopupToken += 1
	local myToken = rarePopupToken

	local pgui = LocalPlayer and LocalPlayer:FindFirstChild("PlayerGui")
	local hud = pgui and pgui:FindFirstChild("CosmicHUD") :: ScreenGui?
	if hud then
		local yPos = CosmicUIJuice.GetBannerBaseY(hud)
		local coreBar = hud:FindFirstChild("UnstableCoreTopBar") :: GuiObject?
		if coreBar and coreBar.Visible then
			yPos += 62
		end
		local wildHud = pgui and pgui:FindFirstChild("WildRiftHud")
		local wildBanner = wildHud and wildHud:FindFirstChild("WildSpawnBanner") :: GuiObject?
		if wildBanner and wildBanner.Visible then
			yPos += 62
		end
		f.Position = UDim2.new(0.5, 0, 0, yPos)
	end

	lbl.Text = string.format("✨ SPAWN RARE : %s [%s]", tostring(itemName), tostring(tierName))
	stroke.Color = color
	f.Visible = true

	task.delay(3.5, function()
		if myToken == rarePopupToken and f.Parent then
			f.Visible = false
			activeRarePopupTier = 0
		end
	end)
end

local function getLocalPlotName(): string
	return (LocalPlayer and LocalPlayer:GetAttribute("PlotName") :: string?) or "CosmicStation"
end

local function getLocalPlotOffset(): Vector3
	return (LocalPlayer and LocalPlayer:GetAttribute("PlotOffset") :: Vector3?) or Vector3.zero
end

local function getBayTrajectory(slotIdx: number?, plotName: string?): (Vector3, Vector3)
	local targetSlot = slotIdx or 1
	local station = Workspace:FindFirstChild(plotName or getLocalPlotName()) or Workspace:FindFirstChild("CosmicStation")
	if station then
		local crushers = station:FindFirstChild("Crushers")
		if crushers then
			local bay = crushers:FindFirstChild("CrusherBay_" .. targetSlot)
			if bay then
				local orb = bay:FindFirstChild("BlackHoleOrb") :: BasePart?
				local pit = bay:FindFirstChild("CrusherPit") :: BasePart?
				if orb and pit then
					local startPos = orb.Position - Vector3.new(0, (orb.Size.Y * 0.45) + 0.2, 0)
					local endPos = pit.Position + Vector3.new(0, 0.8, 0)
					return startPos, endPos
				end
			end
		end
	end
	-- Position de secours (arc central relatif au plot)
	local offset = getLocalPlotOffset()
	return offset + Vector3.new(0, 16, -10), offset + Vector3.new(0, 2.5, -10)
end

local function applyScreenshake(intensity: number)
	if intensity <= 0 or not Camera then return end
	task.spawn(function()
		local duration = 0.18
		local startTime = os.clock()
		while os.clock() - startTime < duration do
			local offset = Vector3.new(
				(math.random() - 0.5) * intensity * 1.5,
				(math.random() - 0.5) * intensity * 1.5,
				0
			)
			Camera.CFrame = Camera.CFrame * CFrame.Angles(
				math.rad(offset.Y),
				math.rad(offset.X),
				0
			)
			task.wait(0.02)
		end
	end)
end

local shockwavePool: { Part } = {}
local pooledSparkParts: { [string]: ParticleEmitter } = {}

local function acquireShockwavePart(): Part
	local ring = table.remove(shockwavePool)
	if ring then
		return ring
	end
	ring = Instance.new("Part")
	ring.Name = "CrushShockwave"
	ring.Shape = Enum.PartType.Cylinder
	ring.CanCollide = false
	ring.CanQuery = false
	ring.CanTouch = false
	ring.Anchored = true
	ring.Material = Enum.Material.Neon
	return ring
end

local function releaseShockwavePart(ring: Part)
	ring.Parent = nil
	if #shockwavePool < 16 then
		table.insert(shockwavePool, ring)
	else
		ring:Destroy()
	end
end

local function spawnCrushShockwave(position: Vector3, color: Color3, tierId: number)
	if IS_MOBILE and activeDropCount > 8 and tierId < 4 then return end

	local ring = acquireShockwavePart()
	ring.Size = Vector3.new(0.4, 2, 2)
	ring.Transparency = 0.25
	ring.CFrame = CFrame.new(position) * CFrame.Angles(0, 0, math.rad(90))
	ring.Color = color
	ring.Parent = Workspace

	local maxRadius = (tierId >= 6) and 22 or 14
	local tween = TweenService:Create(ring, TweenInfo.new(0.28, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = Vector3.new(0.2, maxRadius, maxRadius),
		Transparency = 1,
	})
	tween:Play()
	task.delay(0.30, function()
		releaseShockwavePart(ring)
	end)

	-- Réutiliser un unique ParticleEmitter poolé par zone d'impact (zéro Instance.new/Destroy par choc)
	local bucketKey = string.format("%d_%d", math.round(position.X / 4), math.round(position.Z / 4))
	local sparks = pooledSparkParts[bucketKey]
	if not sparks or not sparks.Parent then
		local emitterPart = Instance.new("Part")
		emitterPart.Name = "CrushSparksPool_" .. bucketKey
		emitterPart.Transparency = 1
		emitterPart.CanCollide = false
		emitterPart.CanQuery = false
		emitterPart.CanTouch = false
		emitterPart.Anchored = true
		emitterPart.Size = Vector3.new(0.5, 0.5, 0.5)
		emitterPart.Position = position + Vector3.new(0, 0.4, 0)
		emitterPart.Parent = Workspace

		sparks = Instance.new("ParticleEmitter")
		sparks.Speed = NumberRange.new(8, 18)
		sparks.SpreadAngle = Vector2.new(60, 60)
		sparks.Lifetime = NumberRange.new(0.25, 0.45)
		sparks.EmissionDirection = Enum.NormalId.Top
		sparks.Rate = 0
		sparks.Parent = emitterPart
		pooledSparkParts[bucketKey] = sparks
	end

	sparks.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, color),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 255, 255)),
	})
	sparks.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, (tierId >= 6) and 1.0 or 0.55),
		NumberSequenceKeypoint.new(1, 0),
	})
	local burstCount = IS_MOBILE and 4 or ((tierId >= 6) and 14 or (tierId >= 4 and 10 or 6))
	sparks:Emit(burstCount)
end

local dropPool: { Part } = {}

local function acquireDropPart(): Part
	local p = table.remove(dropPool)
	if p then
		return p
	end
	p = Instance.new("Part")
	p.Name = "DroppingCosmicItem"
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false

	local att0 = Instance.new("Attachment", p)
	att0.Name = "TrailAtt0"
	att0.Position = Vector3.new(0, 1.0, 0)
	local att1 = Instance.new("Attachment", p)
	att1.Name = "TrailAtt1"
	att1.Position = Vector3.new(0, -1.0, 0)
	local trail = Instance.new("Trail")
	trail.Name = "DropTrail"
	trail.Attachment0 = att0
	trail.Attachment1 = att1
	trail.Lifetime = 0.22
	trail.Transparency = NumberSequence.new(0.25, 1)
	trail.Enabled = false
	trail.Parent = p
	return p
end

local function releaseDropPart(p: Part)
	local trail = p:FindFirstChild("DropTrail") :: Trail?
	if trail then trail.Enabled = false end
	local mesh = p:FindFirstChildOfClass("SpecialMesh")
	if mesh then mesh:Destroy() end
	p.Parent = nil
	if #dropPool < 120 then
		table.insert(dropPool, p)
	else
		p:Destroy()
	end
end

local function spawnFallingItem(data: any)
	local isLocalStation = (not data.PlotName) or (data.PlotName == getLocalPlotName())
	local isStress = (data.IsStressTest == true)
	local startPos, endPos = getBayTrajectory(data.SlotIdx, data.PlotName)
	local tierId = data.TierId or 1
	local isHighTier = tierId >= 4
	local color = data.HighlightColor or Color3.fromRGB(0, 255, 170)
	local mutationId = data.MutationId or "Normal"
	local rawOrbsCount = math.clamp(data.OrbsCount or 1, 1, 10)
	local orbsCount = if isStress then (isLocalStation and 2 or 1) else (IS_MOBILE and 1 or math.min(rawOrbsCount, 3))
	local effectiveCap = isStress and (IS_MOBILE and 64 or 120) or MAX_ACTIVE_DROPS
	local isCrit = (data.IsCrit == true)
	local isCorrupted = (data.IsCorrupted == true)
	local debrisStage = data.DebrisStage or 0

	-- Budget strict PC (24, ou 120 en Stress Test) / Mobile (12, ou 64 en Stress Test)
	if activeDropCount >= effectiveCap then
		if isLocalStation then
			local slotIdx = data.SlotIdx or 1
			local finalCash = data.FinalValue or 0
			local comicWord = isCrit and "CRIT! ⚡" or (isHighTier and "💥 KABOOOM! 💥" or ComicPopupService.GetRandomWord())
			ComicPopupService.ShowCrushPopup(slotIdx, endPos, comicWord, finalCash, color, isHighTier)
		end
		return
	end

	-- Son d'apparition pour les Tiers 6+ (Bass Drop immédiat !)
	if isLocalStation and tierId >= 6 then
		CosmicSoundService.PlayBassDrop()
	end

	-- Génération plafonnée à 1-3 orbes visuels simultanés (tous les gains restent crédités)
	for orbIdx = 1, orbsCount do
		if activeDropCount >= effectiveCap then break end
		activeDropCount += 1

		local offsetVector = Vector3.new(
			(orbIdx - 1) * 0.4 - ((orbsCount - 1) * 0.2),
			(orbIdx % 2 == 0) and 0.3 or 0,
			(orbIdx % 3 == 0) and 0.3 or 0
		)
		local currentStart = startPos + offsetVector
		local currentEnd = endPos + offsetVector

		local item = acquireDropPart()

		local SATELLITE_MESHES = {
			"sat_quantum_spark",
			"sat_white_dwarf",
			"sat_neon_pulsar",
			"sat_solar_magnetar",
			"sat_symbiote_core",
			"sat_glitch_hypercube",
			"sat_quasar_apex",
		}

		local defaultMaterial = Enum.Material.Slate
		local customMeshName: string? = nil
		if debrisStage == 0 then
			item.Shape = Enum.PartType.Block
			defaultMaterial = Enum.Material.Slate
			customMeshName = "meteor_omega_impact_v2"
		elseif debrisStage == 1 then
			item.Shape = Enum.PartType.Block
			defaultMaterial = Enum.Material.SmoothPlastic
			local satIdx = math.clamp(tierId, 1, #SATELLITE_MESHES)
			customMeshName = SATELLITE_MESHES[satIdx]
		elseif debrisStage == 2 then
			item.Shape = Enum.PartType.Ball
			defaultMaterial = Enum.Material.Rock
		elseif debrisStage == 3 then
			item.Shape = Enum.PartType.Ball
			defaultMaterial = Enum.Material.SmoothPlastic
		else
			item.Shape = Enum.PartType.Ball
			defaultMaterial = Enum.Material.Neon
		end
		item.Material = defaultMaterial
		item.Size = Vector3.new(2.4, 2.4, 2.4)
		item.Position = currentStart
		item.Parent = Workspace

		if customMeshName then
			local mesh = Instance.new("SpecialMesh")
			mesh.MeshType = Enum.MeshType.FileMesh
			mesh.MeshId = TrellisAssetMap.Resolve(customMeshName .. ".mesh")
			mesh.TextureId = TrellisAssetMap.Resolve(customMeshName .. "_tex.png")
			local s = debrisStage == 0 and 0.42 or 0.95
			mesh.Scale = Vector3.new(s, s, s)
			local baseOff = if debrisStage == 0 then Vector3.new(0, -1.25, 0) else Vector3.zero
			local finalOff = baseOff + TrellisAssetMap.GetCenterOffset(customMeshName .. ".mesh", mesh.Scale)
			if finalOff ~= Vector3.zero then
				mesh.Offset = finalOff
			end
			mesh.Parent = item
		end

		-- Zéro PointLight / Highlight par orbe éphémère (évite la saturation GPU >31 Highlights)
		if mutationId == "ComicFoil" then
			item.Material = Enum.Material.Foil
			item.Color = Color3.fromRGB(255, 215, 0)
		elseif mutationId == "Glitch" then
			item.Material = Enum.Material.Neon
			item.Color = Color3.fromRGB(0, 255, 255)
		elseif mutationId == "Inked" then
			item.Material = Enum.Material.SmoothPlastic
			item.Color = Color3.new(1, 1, 1)
		elseif mutationId == "Ionized" then
			item.Material = Enum.Material.Neon
			item.Color = Color3.fromRGB(0, 230, 255)
		elseif mutationId == "Antimatter" then
			item.Material = Enum.Material.Neon
			item.Color = Color3.fromRGB(160, 40, 255)
		else
			item.Material = Enum.Material.SmoothPlastic
			item.Color = color
		end

		local trail = item:FindFirstChild("DropTrail") :: Trail?
		if trail then
			trail.Color = ColorSequence.new(color)
			trail.Enabled = isLocalStation and (not IS_MOBILE) and (activeDropCount <= 16)
		end

		local fallTime = isStress and 0.60 or 0.85
		local tweenInfo = TweenInfo.new(fallTime, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		local fallTween = TweenService:Create(item, tweenInfo, {
			Position = currentEnd,
			Orientation = Vector3.new(math.random(-180, 180), math.random(-180, 180), math.random(-180, 180)),
		})

		fallTween:Play()
		fallTween.Completed:Connect(function()
			activeDropCount = math.max(0, activeDropCount - 1)
			releaseDropPart(item)
			if isLocalStation or (not isStress) then
				spawnCrushShockwave(currentEnd, color, tierId)
			end

			-- Design sonore à l'impact & pop-up rare (seulement pour la station locale, le 1er orbe et hors cinématique)
			if isLocalStation and orbIdx == 1 then
				if (not isStress) and tierId >= getMinRarePopupTier(localDimension, localUniverse) then
					showRareSpawnPopup(tierId, data.ItemName or "Anomalie Rare", data.TierName or ("Tier " .. tostring(tierId)), color)
				end
				if LocalPlayer:GetAttribute("IsInCinematic") ~= true then
					if isCrit then
						CosmicSoundService.PlayBassDrop()
					elseif tierId < 4 then
						CosmicSoundService.PlayScrapHit()
					elseif tierId < 6 then
						CosmicSoundService.PlayCashRegister()
					end
				end

				local comicWord = ComicPopupService.GetRandomWord()
				if isCrit then
					comicWord = "CRIT! ⚡"
				elseif isCorrupted then
					comicWord = "CORROMPU! 🌌"
				elseif tierId >= 6 then
					comicWord = "💥 KABOOOM! 💥"
				elseif mutationId == "Inked" then
					comicWord = "✒️ INKED! ✒️"
				elseif mutationId == "Glitch" then
					comicWord = "👾 GLITCH! 👾"
				elseif mutationId == "ComicFoil" then
					comicWord = "✨ FOIL! ✨"
				elseif mutationId == "Ionized" then
					comicWord = "⚡ IONISÉ! ⚡"
				elseif mutationId == "Antimatter" then
					comicWord = "🌌 ANTIMATIÈRE! 🌌"
				end

				local slotIdx = data.SlotIdx or 1
				local finalCash = data.FinalValue or 0
				ComicPopupService.ShowCrushPopup(slotIdx, currentEnd, comicWord, finalCash, color, isHighTier)

				if data.ShakeIntensity and data.ShakeIntensity > 0 then
					applyScreenshake(data.ShakeIntensity)
				end
			end
		end)
	end
end

itemDroppedEvent.OnClientEvent:Connect(function(data)
	spawnFallingItem(data)
end)

feverEvent.OnClientEvent:Connect(function(isActive: boolean, duration: number)
	if isActive then
		applyScreenshake(0.35)
	end
end)

-- Réception du ramassage d'un cristal/débris au sol (avec animation d'aspiration magnétique Auto-Ramasseur)
fieldPickupCollectedEvent.OnClientEvent:Connect(function(data: any)
	if not data then return end
	if LocalPlayer:GetAttribute("IsInCinematic") ~= true then
		CosmicSoundService.PlayCrystalPickup()
	end

	local pos = data.Position or Vector3.new(0, 3, 0)
	local isPrismatic = (data.PickupType == "PrismaticCore")
	local isGolden = (data.PickupType == "GoldenFragment")
	local crystals = data.Crystals or (isPrismatic and 10 or (isGolden and 3 or 1))
	local comicWord = isPrismatic and string.format("💎 +%d PRISMATIQUES!", crystals)
		or (isGolden and string.format("🔸 +%d 💎 CRISTAUX!", crystals) or string.format("🔹 +%d 💎 CRISTAL!", crystals))
	local color = isPrismatic and Color3.fromRGB(220, 70, 255) or (isGolden and Color3.fromRGB(255, 215, 0) or Color3.fromRGB(0, 240, 255))

	local char = LocalPlayer.Character
	local hrp = char and (char:FindFirstChild("HumanoidRootPart") :: BasePart?)
	if data.AutoCollected and hrp then
		local flyPart = Instance.new("Part")
		flyPart.Name = "MagnetFlyingCrystal"
		flyPart.Shape = Enum.PartType.Ball
		flyPart.Size = Vector3.new(1.3, 1.3, 1.3)
		flyPart.Material = Enum.Material.Neon
		flyPart.Color = color
		flyPart.Anchored = true
		flyPart.CanCollide = false
		flyPart.Position = pos
		flyPart.Parent = Workspace

		local tw = TweenService:Create(flyPart, TweenInfo.new(0.28, Enum.EasingStyle.Back, Enum.EasingDirection.In), {
			Position = hrp.Position + Vector3.new(0, 1.5, 0),
			Size = Vector3.new(0.4, 0.4, 0.4),
		})
		tw:Play()
		tw.Completed:Connect(function()
			flyPart:Destroy()
			ComicPopupService.ShowCrushPopup(99, hrp.Position + Vector3.new(0, 2.5, 0), comicWord, data.Cash, color, isGolden or isPrismatic)
		end)
	else
		ComicPopupService.ShowCrushPopup(99, pos, comicWord, data.Cash, color, isGolden or isPrismatic)
	end
end)

if meteorStrikeEvent then
	meteorStrikeEvent.OnClientEvent:Connect(function(targetPos: Vector3, isGolden: boolean)
		if not targetPos then return end
		local meteorColor = isGolden and Color3.fromRGB(255, 200, 40) or Color3.fromRGB(255, 120, 30)

		local meteor = Instance.new("Part")
		meteor.Name = "FallingMeteor"
		meteor.Shape = Enum.PartType.Block
		meteor.Size = Vector3.new(3.2, 3.2, 3.2)
		local entryOffset = Vector3.new(math.random(-16, 16), 54, math.random(-16, 16))
		meteor.CFrame = CFrame.lookAt(targetPos + entryOffset, targetPos)
		meteor.Anchored = true
		meteor.CanCollide = false
		meteor.Material = Enum.Material.SmoothPlastic
		meteor.Color = Color3.new(1, 1, 1)
		meteor.Parent = Workspace

		local mMesh = Instance.new("SpecialMesh")
		mMesh.MeshType = Enum.MeshType.FileMesh
		mMesh.MeshId = TrellisAssetMap.Resolve("meteor_omega_impact_v2.mesh")
		mMesh.TextureId = TrellisAssetMap.Resolve("meteor_omega_impact_v2_tex.png")
		mMesh.Scale = Vector3.new(0.65, 0.65, 0.65)
		mMesh.Offset = Vector3.new(0, -1.95, 0) + TrellisAssetMap.GetCenterOffset("meteor_omega_impact_v2.mesh", mMesh.Scale)
		mMesh.VertexColor = isGolden and Vector3.new(1.22, 1.08, 0.85) or Vector3.new(1.05, 0.96, 0.92)
		mMesh.Parent = meteor

		local ember = Instance.new("ParticleEmitter")
		ember.Color = ColorSequence.new(meteorColor, Color3.fromRGB(95, 95, 105))
		ember.Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1.2),
			NumberSequenceKeypoint.new(1, 0.1),
		})
		ember.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.2),
			NumberSequenceKeypoint.new(1, 1),
		})
		ember.Lifetime = NumberRange.new(0.25, 0.45)
		ember.Rate = 48
		ember.Speed = NumberRange.new(2, 5)
		ember.Parent = meteor

		local mLight = Instance.new("PointLight")
		mLight.Color = meteorColor
		mLight.Range = 16
		mLight.Brightness = 1.6
		mLight.Parent = meteor

		local fallTween = TweenService:Create(meteor, TweenInfo.new(0.55, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
			Position = targetPos + Vector3.new(0, 1.5, 0),
		})
		fallTween:Play()
		fallTween.Completed:Connect(function()
			ember.Enabled = false
			meteor:Destroy()
			spawnCrushShockwave(targetPos, meteorColor, 4)
		end)
	end)
end

-- Nettoyage défensif d'éventuels météores orphelins
for _, obj in ipairs(Workspace:GetChildren()) do
	if obj.Name == "FallingMeteor" then
		obj:Destroy()
	end
end

-- Animation fluide des cristaux au sol (rotation + flottaison) et console de surcharge
local RunService = game:GetService("RunService")
local cachedStation: Instance? = nil
local cachedPickupsFolder: Instance? = nil
local cachedConsole: Instance? = nil

local cachedSkyObj: Sky? = nil

-- Nettoyer d'éventuelles anciennes plaques/galaxies superposées et forcer l'heure diurne pour la Skybox Nébuleuse
do
	local oldDome = Workspace:FindFirstChild("AnimatedNebulaDome")
	if oldDome then
		oldDome:Destroy()
	end
	local oldGal = Workspace:FindFirstChild("AnimatedSkyGalaxies")
	if oldGal then
		oldGal:Destroy()
	end
	Lighting.ClockTime = 14
	Lighting.TimeOfDay = "14:00:00"
end

RunService.RenderStepped:Connect(function(dt: number)
	if not cachedSkyObj or not cachedSkyObj.Parent then
		cachedSkyObj = Lighting:FindFirstChildOfClass("Sky")
	end
	local tSky = os.clock()
	if cachedSkyObj then
		-- Dérive ultra-douce sans tangage (zéro mal des transports)
		cachedSkyObj.SkyboxOrientation = Vector3.new(0, (tSky * 0.25) % 360, 0)
	end

	local targetPlot = getLocalPlotName()
	if not cachedStation or not cachedStation.Parent or cachedStation.Name ~= targetPlot then
		cachedStation = Workspace:FindFirstChild(targetPlot) or Workspace:FindFirstChild("CosmicStation")
		cachedPickupsFolder = nil
		cachedConsole = nil
	end
	local station = cachedStation
	if not station then return end

	local t = tick()

	-- 1. Animation des Pickups au sol
	if not cachedPickupsFolder or not cachedPickupsFolder.Parent then
		cachedPickupsFolder = station:FindFirstChild("FieldPickups")
	end
	local pickupsFolder = cachedPickupsFolder
	if pickupsFolder then
		local rotAngle = math.rad((t * 60) % 360)
		local bobY = math.sin(t * 3.0) * 0.25

		for _, p in ipairs(pickupsFolder:GetChildren()) do
			if p:IsA("BasePart") then
				local basePos = p.Position
				p.CFrame = CFrame.new(basePos.X, 1.8 + bobY, basePos.Z) * CFrame.Angles(0, rotAngle, math.rad(15))
			end
		end
	end

	-- 2. Animation dynamique de la Console de Surcharge
	if not cachedConsole or not cachedConsole.Parent then
		cachedConsole = station:FindFirstChild("OverclockConsole")
	end
	local console = cachedConsole
	if console then
		local coil = console:FindFirstChild("OverclockCoil") :: BasePart?
		local light = coil and coil:FindFirstChild("CoilLight") :: PointLight?
		local bb = (console:FindFirstChild("ConsoleBillboard") or LocalPlayer:WaitForChild("PlayerGui"):FindFirstChild("StationConsoleBillboard_" .. console:GetFullName())) :: BillboardGui?
		local titleLbl = bb and bb:FindFirstChild("ConsoleTitle") :: TextLabel?
		local subLbl = bb and bb:FindFirstChild("ConsoleSubtitle") :: TextLabel?

		if bb then
			bb.AlwaysOnTop = true
			bb.MaxDistance = 75
			bb.Size = UDim2.new(0, 240, 0, 62)
			bb.StudsOffset = Vector3.new(0, 3.6, 0)
			bb.Active = true
			if not bb.Adornee and coil then
				bb.Adornee = coil
			end
			local pGui = LocalPlayer:FindFirstChild("PlayerGui")
			if pGui and bb.Parent ~= pGui then
				bb.Name = "StationConsoleBillboard_" .. console:GetFullName()
				bb.Parent = pGui
			end
			if not bb:FindFirstChild("ConsoleTapBtn") then
				local tapBtn = Instance.new("TextButton")
				tapBtn.Name = "ConsoleTapBtn"
				tapBtn.Size = UDim2.new(1, 0, 1, 0)
				tapBtn.BackgroundTransparency = 1
				tapBtn.Text = ""
				tapBtn.ZIndex = 10
				tapBtn.Parent = bb
				tapBtn.MouseButton1Click:Connect(function()
					if overclockTapBusy then return end
					overclockTapBusy = true
					CosmicSoundService.PlayUIClick()
					local ok, success, msg = pcall(function()
						return activateOverclockFunction:InvokeServer()
					end)
					if ok and success then
						CosmicSoundService.PlayPurchaseSuccess()
						local now = os.time()
						localActiveBuffs.OverclockEndTime = now + 25
						localActiveBuffs.OverclockCooldownEndTime = now + 45
						if ComicPopupService and ComicPopupService.Show then
							ComicPopupService.Show(tostring(msg or "⚡ SURCHARGE ACTIVÉE (+25% Vitesse 25s) !"), Color3.fromRGB(255, 215, 0))
						end
					else
						local errMsg = (ok and tostring(msg)) or tostring(success or "Erreur Surcharge")
						warn("[Overclock] Échec activation :", errMsg)
						if ComicPopupService and ComicPopupService.Show then
							ComicPopupService.Show("⚡ " .. errMsg, Color3.fromRGB(255, 140, 40))
						end
					end
					task.delay(0.4, function()
						overclockTapBusy = false
					end)
				end)
			end
		end
		if titleLbl then
			titleLbl.Text = IS_MOBILE and "⚡ RECHARGE SURCHARGE [TOUCHER]" or "⚡ RECHARGE SURCHARGE [E]"
			titleLbl.TextSize = 18
		end

		local consoleHl = console:FindFirstChild("ConsoleReadyHighlight") :: Highlight?
		if not consoleHl then
			consoleHl = Instance.new("Highlight")
			consoleHl.Name = "ConsoleReadyHighlight"
			consoleHl.DepthMode = Enum.HighlightDepthMode.Occluded
			consoleHl.Adornee = console
			consoleHl.Parent = console
		end

		local readyRing = console:FindFirstChild("ReadyEnergyRing") :: Part?
		if not readyRing and coil then
			readyRing = Instance.new("Part")
			readyRing.Name = "ReadyEnergyRing"
			readyRing.Shape = Enum.PartType.Cylinder
			readyRing.Size = Vector3.new(0.22, 6.2, 6.2)
			readyRing.CFrame = CFrame.new(coil.Position - Vector3.new(0, 1.4, 0)) * CFrame.Angles(0, 0, math.rad(90))
			readyRing.Anchored = true
			readyRing.CanCollide = false
			readyRing.CanQuery = false
			readyRing.CanTouch = false
			readyRing.Material = Enum.Material.Neon
			readyRing.Parent = console
		end

		local now = os.time()
		local inOverclock = localActiveBuffs.OverclockEndTime and (localActiveBuffs.OverclockEndTime > now)
		local inCooldown = localActiveBuffs.OverclockCooldownEndTime and (localActiveBuffs.OverclockCooldownEndTime > now)

		if coil and light and subLbl then
			if inOverclock then
				local rem = (localActiveBuffs.OverclockEndTime or 0) - now
				coil.Color = Color3.fromRGB(255, 215, 0)
				coil.Transparency = 0.20 + math.sin(t * 7) * 0.10
				light.Color = Color3.fromRGB(255, 215, 0)
				light.Brightness = 2.6 + (math.sin(t * 8) * 0.8)
				subLbl.Text = string.format("⚡ SURCHARGE ACTIVE (%02ds)", rem)
				subLbl.TextColor3 = Color3.fromRGB(255, 215, 0)
				if consoleHl then
					consoleHl.Enabled = true
					consoleHl.OutlineColor = Color3.fromRGB(255, 215, 0)
					consoleHl.FillColor = Color3.fromRGB(255, 190, 0)
					consoleHl.FillTransparency = 0.72
					consoleHl.OutlineTransparency = 0.1
				end
				if readyRing then
					readyRing.Color = Color3.fromRGB(255, 215, 0)
					readyRing.Transparency = 0.20 + math.sin(t * 7) * 0.12
				end
			elseif inCooldown then
				local rem = (localActiveBuffs.OverclockCooldownEndTime or 0) - now
				coil.Color = Color3.fromRGB(255, 120, 0)
				coil.Transparency = 0.70
				light.Color = Color3.fromRGB(255, 120, 0)
				light.Brightness = 1.0
				subLbl.Text = string.format("⏳ REFROIDISSEMENT (%02ds)", rem)
				subLbl.TextColor3 = Color3.fromRGB(255, 140, 40)
				if consoleHl then
					consoleHl.Enabled = false
				end
				if readyRing then
					readyRing.Color = Color3.fromRGB(255, 120, 0)
					readyRing.Transparency = 0.85
				end
			else
				coil.Color = Color3.fromRGB(0, 240, 255)
				coil.Transparency = 0.25 + math.sin(t * 4) * 0.15
				light.Color = Color3.fromRGB(0, 230, 255)
				light.Brightness = 2.2 + (math.sin(t * 4) * 0.5)
				subLbl.Text = IS_MOBILE and "👉 [TOUCHER] PRÊTE • +25% VITESSE (25s)" or "👉 [E] PRÊTE • +25% VITESSE (25s)"
				subLbl.TextColor3 = Color3.fromRGB(0, 255, 200)
				if consoleHl then
					consoleHl.Enabled = true
					consoleHl.OutlineColor = Color3.fromRGB(0, 245, 255)
					consoleHl.FillColor = Color3.fromRGB(0, 200, 255)
					consoleHl.FillTransparency = 0.72
					consoleHl.OutlineTransparency = 0.10
				end
				if readyRing then
					readyRing.Color = Color3.fromRGB(0, 245, 255)
					readyRing.Transparency = 0.25 + math.sin(t * 4) * 0.15
				end
			end
		end
	end
end)

-- ============================================================================
-- ☄️ VFX & AUDIO DES GÉODES & MÉTÉORES CASSABLES (STEP 1/4)
-- ============================================================================
local breakableHitEvent = cosmicNetwork:WaitForChild("BreakableHitEvent") :: RemoteEvent
local breakableDestroyedEvent = cosmicNetwork:WaitForChild("BreakableDestroyedEvent") :: RemoteEvent

local function spawnFloatingDamage(targetPos: Vector3, damage: number, isCrit: boolean, color: Color3)
	local anchor = Instance.new("Part")
	anchor.Name = "DmgNumAnchor"
	anchor.Size = Vector3.new(0.2, 0.2, 0.2)
	anchor.Transparency = 1
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.Position = targetPos + Vector3.new((math.random() - 0.5) * 3.5, 2.5 + math.random() * 1.5, (math.random() - 0.5) * 3.5)
	anchor.Parent = Workspace

	local bb = Instance.new("BillboardGui")
	bb.Size = isCrit and UDim2.new(0, 120, 0, 44) or UDim2.new(0, 90, 0, 32)
	bb.AlwaysOnTop = true
	bb.MaxDistance = 85
	bb.Adornee = anchor
	bb.Parent = anchor

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.new(1, 0, 1, 0)
	lbl.BackgroundTransparency = 1
	lbl.Font = Enum.Font.Bangers
	lbl.Text = isCrit and string.format("💥 -%d!", damage) or string.format("-%d", damage)
	lbl.TextColor3 = isCrit and Color3.fromRGB(255, 215, 0) or color
	lbl.TextSize = isCrit and 22 or 16
	lbl.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
	lbl.TextStrokeTransparency = 0.1
	lbl.Parent = bb

	local tw = TweenService:Create(anchor, TweenInfo.new(0.55, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Position = anchor.Position + Vector3.new(0, isCrit and 4.2 or 2.8, 0),
	})
	tw:Play()
	TweenService:Create(lbl, TweenInfo.new(0.55, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
		TextTransparency = 1,
		TextStrokeTransparency = 1,
	}):Play()

	task.delay(0.6, function()
		if anchor and anchor.Parent then anchor:Destroy() end
	end)
end

local function spawnMiningLaserBeam(fromPos: Vector3, toPos: Vector3, beamColor: Color3, isCrit: boolean)
	local dist = (toPos - fromPos).Magnitude
	if dist < 0.5 or dist > 90 then return end

	local beam = Instance.new("Part")
	beam.Name = "MiningLaserBeam"
	beam.Anchored = true
	beam.CanCollide = false
	beam.Material = Enum.Material.Neon
	beam.Color = isCrit and Color3.fromRGB(255, 230, 80) or beamColor
	beam.Transparency = 0.15
	beam.Size = Vector3.new(isCrit and 0.45 or 0.25, isCrit and 0.45 or 0.25, dist)
	beam.CFrame = CFrame.lookAt(fromPos, toPos) * CFrame.new(0, 0, -dist / 2)
	beam.Parent = Workspace

	local tw = TweenService:Create(beam, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Transparency = 1,
		Size = Vector3.new(0.05, 0.05, dist),
	})
	tw:Play()
	task.delay(0.24, function()
		if beam and beam.Parent then beam:Destroy() end
	end)
end

breakableHitEvent.OnClientEvent:Connect(function(data: any)
	if typeof(data) ~= "table" then return end
	local target = data.Target :: BasePart?
	if not target or not target.Parent then return end

	local dmg = data.Damage or 0
	local isCrit = not not data.IsCrit
	local attacker = data.Attacker :: Player?
	local beamColor = data.BeamColor or Color3.fromRGB(0, 220, 255)

	-- 1. Lasers de forage en rafale décalée depuis l'Escadron de Drones Foreurs (EngineerMiningDrone_1..4)
	if attacker and attacker.Character then
		local droneOrigins: { Vector3 } = {}
		for i = 1, 4 do
			local dPart = attacker.Character:FindFirstChild("EngineerMiningDrone_" .. i) :: BasePart?
			if dPart then
				table.insert(droneOrigins, dPart.Position)
			end
		end
		if #droneOrigins == 0 then
			local legacyDrone = attacker.Character:FindFirstChild("EngineerMiningDrone") :: BasePart?
			local root = attacker.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
			local fallbackPos = legacyDrone and legacyDrone.Position or (root and (root.Position + Vector3.new(0, 1.5, 0)))
			if fallbackPos then
				table.insert(droneOrigins, fallbackPos)
			end
		end
		for idx, originPos in ipairs(droneOrigins) do
			if idx == 1 then
				spawnMiningLaserBeam(originPos, target.Position, beamColor, isCrit)
			else
				local capturedOrigin = originPos
				local capturedTargetPos = target.Position
				task.delay((idx - 1) * 0.055, function()
					spawnMiningLaserBeam(capturedOrigin, capturedTargetPos, beamColor, isCrit)
				end)
			end
		end
	end

	-- 2. Micro-secousse + flash sur la géode
	local origPos = target:GetAttribute("OrigPos") :: Vector3?
	if not origPos then
		origPos = target.Position
		target:SetAttribute("OrigPos", origPos)
	end
	target.Position = origPos + Vector3.new((math.random() - 0.5) * 0.45, (math.random() - 0.5) * 0.25, (math.random() - 0.5) * 0.45)
	task.delay(0.06, function()
		if target and target.Parent and origPos then
			target.Position = origPos
		end
	end)

	-- 3. Dégâts flottants
	spawnFloatingDamage(target.Position, dmg, isCrit, beamColor)

	-- 4. Audio de frappe si attaquant local (hors cinématique)
	if attacker == LocalPlayer and LocalPlayer:GetAttribute("IsInCinematic") ~= true then
		if isCrit then
			CosmicSoundService.PlayCashRegister()
		else
			CosmicSoundService.PlayScrapHit()
		end
	end
end)

breakableDestroyedEvent.OnClientEvent:Connect(function(data: any)
	if typeof(data) ~= "table" then return end
	local origin = data.Position :: Vector3?
	if not origin then return end
	local color = data.Color or Color3.fromRGB(0, 220, 255)
	local tierId = data.TierId or "QuantumGeode"
	local count = math.clamp(data.CrystalCount or 8, 6, 16)

	-- 1. Onde de choc piñata
	local ring = Instance.new("Part")
	ring.Name = "PinataShockwave"
	ring.Shape = Enum.PartType.Cylinder
	ring.Anchored = true
	ring.CanCollide = false
	ring.Material = Enum.Material.Neon
	ring.Color = color
	ring.Transparency = 0.2
	ring.Size = Vector3.new(0.4, 2, 2)
	ring.CFrame = CFrame.new(origin) * CFrame.Angles(0, 0, math.rad(90))
	ring.Parent = Workspace

	local SHOCKWAVE_DIAMS: { [string]: number } = {
		CommonQuartz = 10,
		RareQuantumGeode = 13,
		EpicSolarCluster = 16,
		LegendaryCryoMonolith = 20,
		MythicHypernova = 24,
		ExoticAntimatterCore = 28,
		CosmicOmegaMeteor = 36,
		QuantumGeode = 15,
		GoldenCluster = 22,
		PrismaticMeteor = 34,
	}
	local maxDiam = SHOCKWAVE_DIAMS[tierId] or 16
	TweenService:Create(ring, TweenInfo.new(0.42, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = Vector3.new(0.15, maxDiam, maxDiam),
		Transparency = 1,
	}):Play()
	task.delay(0.45, function()
		if ring and ring.Parent then ring:Destroy() end
	end)

	-- 2. Fontaine parabolique de cristaux visuels
	for i = 1, count do
		local shard = Instance.new("Part")
		shard.Name = "PinataShardVFX"
		shard.Size = Vector3.new(0.7, 1.1, 0.7)
		shard.Anchored = true
		shard.CanCollide = false
		shard.Material = Enum.Material.Neon
		shard.Color = color
		shard.Position = origin
		shard.Parent = Workspace

		local angle = (i / count) * math.pi * 2 + math.random() * 0.4
		local dist = math.random(5, 13)
		local peakHeight = math.random(7, 14)
		local endPos = Vector3.new(origin.X + math.cos(angle) * dist, 0.65, origin.Z + math.sin(angle) * dist)

		task.spawn(function()
			local steps = 14
			for s = 1, steps do
				local t = s / steps
				local arcY = 4 * peakHeight * t * (1 - t)
				local curPos = origin:Lerp(endPos, t) + Vector3.new(0, arcY, 0)
				if shard and shard.Parent then
					shard.CFrame = CFrame.new(curPos) * CFrame.Angles(t * 6, t * 8, 0)
				end
				task.wait(0.025)
			end
			if shard and shard.Parent then shard:Destroy() end
		end)
	end

	-- 3. Audio d'explosion piñata
	if LocalPlayer:GetAttribute("IsInCinematic") ~= true then
		if tierId == "PrismaticMeteor" then
			CosmicSoundService.PlayBassDrop()
		else
			CosmicSoundService.PlayCashRegister()
		end
	end
end)

-- ============================================================================
-- 🌠 EFFETS CIEL PVP NÉBULEUSE : ÉTOILES FILANTES & MÉTÉORES AMBIANTS
-- ============================================================================
do
	local skyFxFolder = Workspace:FindFirstChild("AmbientCosmicSkyFX") :: Folder?
	if not skyFxFolder then
		skyFxFolder = Instance.new("Folder")
		skyFxFolder.Name = "AmbientCosmicSkyFX"
		skyFxFolder.Parent = Workspace
	end

	local STAR_COLORS = {
		Color3.fromRGB(0, 240, 255),
		Color3.fromRGB(255, 225, 110),
		Color3.fromRGB(255, 125, 245),
		Color3.fromRGB(255, 255, 255),
	}

	local function createSkyStreak(size: number, color: Color3, startPos: Vector3, endPos: Vector3, duration: number, trailLifetime: number, onEnd: ((Part) -> ())?)
		local part = Instance.new("Part")
		part.Name = "SkyStreakVFX"
		part.Shape = Enum.PartType.Ball
		part.Size = Vector3.new(size, size, size)
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.Material = Enum.Material.Neon
		part.Color = color
		part.Position = startPos
		part.Parent = skyFxFolder

		local att0 = Instance.new("Attachment")
		att0.Position = Vector3.new(0, size * 0.45, 0)
		att0.Parent = part
		local att1 = Instance.new("Attachment")
		att1.Position = Vector3.new(0, -size * 0.45, 0)
		att1.Parent = part

		local trail = Instance.new("Trail")
		trail.Attachment0 = att0
		trail.Attachment1 = att1
		trail.LightEmission = 1
		trail.Lifetime = trailLifetime
		trail.MinLength = 0.05
		trail.FaceCamera = true
		trail.Color = ColorSequence.new(Color3.new(1, 1, 1), color)
		trail.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.05),
			NumberSequenceKeypoint.new(0.6, 0.45),
			NumberSequenceKeypoint.new(1, 1),
		})
		trail.WidthScale = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1.0),
			NumberSequenceKeypoint.new(1, 0.05),
		})
		trail.Parent = part

		local tw = TweenService:Create(part, TweenInfo.new(duration, Enum.EasingStyle.Linear), { Position = endPos })
		tw:Play()
		tw.Completed:Connect(function()
			if onEnd and part.Parent then
				onEnd(part)
			end
		end)
		Debris:AddItem(part, duration + trailLifetime + 0.4)
	end

	local function spawnShootingStar()
		local angle = math.random() * math.pi * 2
		local r = math.random(150, 260)
		local startY = math.random(115, 200)
		local startPos = Vector3.new(math.cos(angle) * r, startY, math.sin(angle) * r)
		local tangent = Vector3.new(-math.sin(angle), 0, math.cos(angle))
		local dir = (tangent * (math.random() < 0.5 and 1 or -1) + Vector3.new(0, -0.35, 0)).Unit
		local endPos = startPos + dir * math.random(140, 220)
		local col = STAR_COLORS[math.random(1, #STAR_COLORS)]
		createSkyStreak(1.5, col, startPos, endPos, 0.7 + math.random() * 0.5, 0.75, nil)
	end

	local function spawnAmbientMeteor()
		local angle = math.random() * math.pi * 2
		local r = math.random(165, 265)
		local startPos = Vector3.new(math.cos(angle) * r, math.random(185, 220), math.sin(angle) * r)
		local tangent = Vector3.new(-math.sin(angle), 0, math.cos(angle))
		local endPos = Vector3.new(
			startPos.X + tangent.X * math.random(70, 120),
			math.random(45, 75),
			startPos.Z + tangent.Z * math.random(70, 120)
		)
		local col = STAR_COLORS[math.random(1, 3)]
		createSkyStreak(3.0, col, startPos, endPos, 1.4 + math.random() * 0.5, 1.25, function(p)
			TweenService:Create(p, TweenInfo.new(0.28, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				Size = Vector3.new(8, 8, 8),
				Transparency = 1,
			}):Play()
		end)
	end

	-- Particules scintillantes flottantes dans la nébuleuse (étoiles vivantes)
	task.spawn(function()
		local starCount = IS_MOBILE and 14 or 26
		for i = 1, starCount do
			local angle = (i / starCount) * math.pi * 2 + math.random() * 0.25
			local r = math.random(130, 250)
			local s = Instance.new("Part")
			s.Name = "TwinkleStarVFX"
			s.Shape = Enum.PartType.Ball
			local sz = 0.8 + math.random() * 1.1
			s.Size = Vector3.new(sz, sz, sz)
			s.Anchored = true
			s.CanCollide = false
			s.CanQuery = false
			s.CanTouch = false
			s.Material = Enum.Material.Neon
			s.Color = STAR_COLORS[((i - 1) % #STAR_COLORS) + 1]
			s.Position = Vector3.new(math.cos(angle) * r, math.random(75, 175), math.sin(angle) * r)
			s.Parent = skyFxFolder

			local tw = TweenService:Create(
				s,
				TweenInfo.new(1.1 + math.random() * 1.4, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
				{ Transparency = 0.85, Size = Vector3.new(sz * 1.6, sz * 1.6, sz * 1.6) }
			)
			tw:Play()
		end
	end)

	task.spawn(function()
		while true do
			task.wait((IS_MOBILE and 1.3 or 0.8) + math.random() * 0.8)
			pcall(spawnShootingStar)
		end
	end)

	task.spawn(function()
		while true do
			task.wait((IS_MOBILE and 4.5 or 3.0) + math.random() * 1.5)
			pcall(spawnAmbientMeteor)
		end
	end)
end
