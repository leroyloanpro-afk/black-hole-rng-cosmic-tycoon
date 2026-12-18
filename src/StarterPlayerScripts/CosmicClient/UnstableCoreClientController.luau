--!strict
-- UnstableCoreClientController.luau : HUD & VFX dédiés pour l'Événement Co-op "Cœur d'Astéroïde Instable"

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")

local CosmicNetwork = ReplicatedStorage:WaitForChild("CosmicNetwork")
local unstableCoreStateEvent = CosmicNetwork:WaitForChild("UnstableCoreStateEvent") :: RemoteEvent
local unstableCoreVfxEvent = CosmicNetwork:WaitForChild("UnstableCoreVfxEvent") :: RemoteEvent

local CosmicConfig = ReplicatedStorage:WaitForChild("CosmicConfig")
local NumberFormatter = require(CosmicConfig:WaitForChild("NumberFormatter"))
local CosmicSoundService = require(script.Parent:WaitForChild("CosmicSoundService"))
local CosmicUIJuice = require(script.Parent:WaitForChild("CosmicUIJuice"))

-- 1. CONTENEUR HUD COMPACT EN HAUT DE L'ÉCRAN (masqué si BottomDrawer est ouvert)
local screenGui = PlayerGui:WaitForChild("CosmicHUD", 15) :: ScreenGui?
if not screenGui then
	screenGui = Instance.new("ScreenGui")
	screenGui.Name = "UnstableCoreHUD"
	screenGui.ResetOnSpawn = false
	screenGui.IgnoreGuiInset = true
	screenGui.Parent = PlayerGui
	CosmicUIJuice.AttachResponsiveScale(screenGui, 900)
end

local function styleFrame(gui: GuiObject, radius: number, thickness: number, strokeColor: Color3)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius)
	corner.Parent = gui

	local stroke = Instance.new("UIStroke")
	stroke.Thickness = thickness
	stroke.Color = strokeColor
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = gui
end

local hudBar = CosmicUIJuice.CreateCandyBanner(screenGui, UDim2.new(0, 440, 0, 58), UDim2.new(0.5, 0, 0, 128), "Orange", nil, nil, 14, 3.2)
hudBar.Name = "UnstableCoreTopBar"
hudBar.AnchorPoint = Vector2.new(0.5, 0)
hudBar.Visible = false
hudBar.ZIndex = 12

CosmicUIJuice.OnViewportChanged(function()
	local logicalVp = CosmicUIJuice.GetLogicalViewport(screenGui)
	hudBar.Size = UDim2.new(0, math.min(440, math.max(280, logicalVp.X - 40)), 0, 58)
	hudBar.Position = UDim2.new(0.5, 0, 0, CosmicUIJuice.GetBannerBaseY(screenGui))
end)

local titleLbl = Instance.new("TextLabel")
titleLbl.Size = UDim2.new(0.58, 0, 0, 22)
titleLbl.Position = UDim2.new(0, 10, 0, 4)
titleLbl.BackgroundTransparency = 1
titleLbl.Font = Enum.Font.Bangers
titleLbl.Text = "☄️ CŒUR D'ASTÉROÏDE INSTABLE"
titleLbl.TextColor3 = Color3.fromRGB(255, 255, 255)
titleLbl.TextSize = 16
titleLbl.TextXAlignment = Enum.TextXAlignment.Left
titleLbl.ZIndex = 13
titleLbl.Parent = hudBar
do
	local ts = Instance.new("UIStroke")
	ts.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
	ts.Color = Color3.fromRGB(0, 0, 0)
	ts.Thickness = 2.0
	ts.Parent = titleLbl
end
CosmicUIJuice.ApplyResponsiveText(titleLbl, 11, 16)

local timerLbl = Instance.new("TextLabel")
timerLbl.Size = UDim2.new(0, 68, 0, 20)
timerLbl.Position = UDim2.new(0.58, 0, 0, 5)
timerLbl.BackgroundColor3 = Color3.fromRGB(36, 24, 54)
timerLbl.Font = Enum.Font.FredokaOne
timerLbl.Text = "⏱️ 90s"
timerLbl.TextColor3 = Color3.fromRGB(255, 225, 110)
timerLbl.TextSize = 12
timerLbl.ZIndex = 13
timerLbl.Parent = hudBar
styleFrame(timerLbl, 6, 1, Color3.fromRGB(255, 160, 50))
CosmicUIJuice.ApplyResponsiveText(timerLbl, 11, 13)

local rankBadge = Instance.new("TextLabel")
rankBadge.Size = UDim2.new(0, 106, 0, 20)
rankBadge.Position = UDim2.new(1, -114, 0, 5)
rankBadge.BackgroundColor3 = Color3.fromRGB(40, 30, 65)
rankBadge.Font = Enum.Font.Bangers
rankBadge.Text = "RANG - (0)"
rankBadge.TextColor3 = Color3.fromRGB(220, 220, 240)
rankBadge.TextSize = 13
rankBadge.ZIndex = 13
rankBadge.Parent = hudBar
styleFrame(rankBadge, 6, 1.2, Color3.fromRGB(120, 100, 180))
CosmicUIJuice.ApplyResponsiveText(rankBadge, 11, 14)

local hpBg = Instance.new("Frame")
hpBg.Size = UDim2.new(1, -20, 0, 20)
hpBg.Position = UDim2.new(0, 10, 0, 30)
hpBg.BackgroundColor3 = Color3.fromRGB(12, 10, 22)
hpBg.BorderSizePixel = 0
hpBg.ZIndex = 13
hpBg.Parent = hudBar
styleFrame(hpBg, 6, 1.2, Color3.fromRGB(255, 110, 40))

local hpFill = Instance.new("Frame")
hpFill.Size = UDim2.new(1, 0, 1, 0)
hpFill.BackgroundColor3 = Color3.fromRGB(255, 120, 40)
hpFill.BorderSizePixel = 0
hpFill.ZIndex = 14
hpFill.Parent = hpBg
local hpFillCorner = Instance.new("UICorner")
hpFillCorner.CornerRadius = UDim.new(0, 6)
hpFillCorner.Parent = hpFill

local hpText = Instance.new("TextLabel")
hpText.Size = UDim2.new(1, 0, 1, 0)
hpText.BackgroundTransparency = 1
hpText.Font = Enum.Font.Bangers
hpText.Text = "0 / 0 PV"
hpText.TextColor3 = Color3.fromRGB(255, 255, 255)
hpText.TextSize = 11
hpText.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
hpText.TextStrokeTransparency = 0.2
hpText.ZIndex = 15
hpText.Parent = hpBg
CosmicUIJuice.ApplyResponsiveText(hpText, 11, 13)

local statusPill = Instance.new("TextLabel")
statusPill.Size = UDim2.new(0, 210, 0, 22)
statusPill.AnchorPoint = Vector2.new(0.5, 0)
statusPill.Position = UDim2.new(0.5, 0, 1, 4)
statusPill.BackgroundColor3 = Color3.fromRGB(20, 35, 55)
statusPill.Font = Enum.Font.Bangers
statusPill.Text = ""
statusPill.TextColor3 = Color3.fromRGB(0, 255, 180)
statusPill.TextSize = 13
statusPill.Visible = false
statusPill.ZIndex = 13
statusPill.Parent = hudBar
styleFrame(statusPill, 8, 1.5, Color3.fromRGB(0, 240, 255))
CosmicUIJuice.ApplyResponsiveText(statusPill, 11, 14)

-- Bannière de récompense en fin d'événement
local rewardBanner = Instance.new("TextLabel")
rewardBanner.Name = "UnstableCoreRewardBanner"
rewardBanner.AnchorPoint = Vector2.new(0.5, 0)
rewardBanner.Position = UDim2.new(0.5, 0, 0, 108)
rewardBanner.Size = UDim2.new(0, 480, 0, 52)
rewardBanner.BackgroundColor3 = Color3.fromRGB(22, 16, 40)
rewardBanner.Font = Enum.Font.Bangers
rewardBanner.Text = ""
rewardBanner.TextColor3 = Color3.fromRGB(255, 220, 80)
rewardBanner.TextSize = 16
rewardBanner.TextWrapped = true
rewardBanner.Visible = false
rewardBanner.ZIndex = 16
rewardBanner.Parent = screenGui
styleFrame(rewardBanner, 12, 2.5, Color3.fromRGB(255, 215, 0))

local isEventActive = false
local bannerSeq = 0

local function refreshHudVisibility()
	local drawerOpen = (LocalPlayer:GetAttribute("IsDrawerOpen") == true)
	hudBar.Visible = isEventActive and (not drawerOpen)
	if drawerOpen then
		rewardBanner.Visible = false
	end
end

LocalPlayer:GetAttributeChangedSignal("IsDrawerOpen"):Connect(refreshHudVisibility)

local RANK_COLORS: { [string]: Color3 } = {
	S = Color3.fromRGB(255, 215, 0),
	A = Color3.fromRGB(185, 95, 255),
	B = Color3.fromRGB(0, 225, 255),
	None = Color3.fromRGB(180, 180, 200),
}

unstableCoreStateEvent.OnClientEvent:Connect(function(data: any)
	if typeof(data) ~= "table" then return end

	if data.Active then
		isEventActive = true
		rewardBanner.Visible = false
		local hp = math.max(0, data.HP or 0)
		local maxHP = math.max(1, data.MaxHP or 1)
		local ratio = math.clamp(hp / maxHP, 0, 1)
		local timeLeft = math.max(0, math.ceil(data.TimeLeft or 0))
		local rank = tostring(data.Rank or "None")
		local score = math.floor(data.Score or 0)

		hpFill.Size = UDim2.new(ratio, 0, 1, 0)
		hpText.Text = string.format("%s / %s PV", NumberFormatter.Format(hp), NumberFormatter.Format(maxHP))
		timerLbl.Text = string.format("⏱️ %ds", timeLeft)
		timerLbl.TextColor3 = (timeLeft <= 15) and Color3.fromRGB(255, 90, 90) or Color3.fromRGB(255, 225, 110)

		local rankLabel = (rank == "None") and "-" or rank
		rankBadge.Text = string.format("RANG %s (%d)", rankLabel, score)
		rankBadge.TextColor3 = RANK_COLORS[rank] or RANK_COLORS.None

		local dodgeLeft = data.DodgeBuffLeft or 0
		local empLeft = data.EmpLeft or 0
		if empLeft > 0 then
			statusPill.Visible = true
			statusPill.Text = string.format("⚠️ EMP DRONES (%.1fs)", empLeft)
			statusPill.TextColor3 = Color3.fromRGB(255, 95, 95)
			statusPill.BackgroundColor3 = Color3.fromRGB(55, 18, 28)
		elseif dodgeLeft > 0 then
			statusPill.Visible = true
			statusPill.Text = string.format("⚡ ESQUIVE PARFAITE ×1.5 DPS (%.1fs)", dodgeLeft)
			statusPill.TextColor3 = Color3.fromRGB(0, 255, 180)
			statusPill.BackgroundColor3 = Color3.fromRGB(15, 45, 40)
		else
			statusPill.Visible = false
		end

		refreshHudVisibility()
	else
		isEventActive = false
		refreshHudVisibility()

		if data.Ended and data.Rewards and data.Rank and data.Rank ~= "None" then
			local r = data.Rewards
			local header = data.Victory and "☄️ CŒUR EXTRAIT!" or "⏱️ TEMPS ÉCOULÉ (PARTIEL)"
			local tokenTxt = (r.AntimatterTokens and r.AntimatterTokens > 0) and string.format(" • +%d ⚛️", r.AntimatterTokens) or ""
			rewardBanner.Text = string.format(
				"%s [RANG %s] +%d 💎 • +%d Éclats%s • +$%s",
				header,
				tostring(data.Rank),
				r.Crystals or 0,
				r.QuantumShards or 0,
				tokenTxt,
				NumberFormatter.Format(r.Cash or 0)
			)
			bannerSeq += 1
			local mySeq = bannerSeq
			rewardBanner.Visible = (LocalPlayer:GetAttribute("IsDrawerOpen") ~= true)
			task.delay(6.0, function()
				if bannerSeq == mySeq then
					rewardBanner.Visible = false
				end
			end)
		end
	end
end)

-- 2. POPUPS FLOTTANTS AU-DESSUS DU JOUEUR OU DU CŒUR
local function spawnFloatingBanner(worldPos: Vector3, text: string, color: Color3, duration: number?)
	local anchor = Instance.new("Part")
	anchor.Name = "CorePopupAnchor"
	anchor.Size = Vector3.new(0.2, 0.2, 0.2)
	anchor.Transparency = 1
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.Position = worldPos
	anchor.Parent = Workspace

	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.new(0, 260, 0, 48)
	bb.AlwaysOnTop = true
	bb.MaxDistance = 120
	bb.Adornee = anchor
	bb.Parent = anchor

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.new(1, 0, 1, 0)
	lbl.BackgroundTransparency = 1
	lbl.Font = Enum.Font.Bangers
	lbl.Text = text
	lbl.TextColor3 = color
	lbl.TextSize = 20
	lbl.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
	lbl.TextStrokeTransparency = 0.1
	lbl.Parent = bb

	local dur = duration or 1.2
	TweenService:Create(anchor, TweenInfo.new(dur, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Position = worldPos + Vector3.new(0, 5.0, 0),
	}):Play()
	TweenService:Create(lbl, TweenInfo.new(dur, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
		TextTransparency = 1,
		TextStrokeTransparency = 1,
	}):Play()

	task.delay(dur + 0.05, function()
		if anchor and anchor.Parent then
			anchor:Destroy()
		end
	end)
end

-- 3. RÉCEPTION DES VFX SISMIQUES, POINTS FAIBLES & EXPLOSION
local function resolveGroundY(origin: Vector3): number
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local excludes: { Instance } = {}
	if LocalPlayer.Character then
		table.insert(excludes, LocalPlayer.Character)
	end
	local breakables = Workspace:FindFirstChild("LunarBreakables")
	if breakables then
		table.insert(excludes, breakables)
	end
	params.FilterDescendantsInstances = excludes
	local hit = Workspace:Raycast(Vector3.new(origin.X, origin.Y + 12, origin.Z), Vector3.new(0, -40, 0), params)
	return hit and hit.Position.Y or -0.60
end

unstableCoreVfxEvent.OnClientEvent:Connect(function(data: any)
	if typeof(data) ~= "table" then return end
	local vfxType = data.Type

	if vfxType == "ShockwaveTelegraph" then
		local origin = data.Origin :: Vector3?
		if not origin then return end
		local maxDiam = (data.RadiusMax or 36) * 2
		local dur = data.TelegraphDuration or 1.2
		local groundY = resolveGroundY(origin)

		local warnRing = Instance.new("Part")
		warnRing.Name = "CoreShockwaveTelegraph"
		warnRing.Shape = Enum.PartType.Cylinder
		warnRing.Anchored = true
		warnRing.CanCollide = false
		warnRing.CanQuery = false
		warnRing.Material = Enum.Material.Neon
		warnRing.Color = Color3.fromRGB(255, 65, 40)
		warnRing.Transparency = 0.78
		warnRing.Size = Vector3.new(0.2, maxDiam, maxDiam)
		warnRing.CFrame = CFrame.new(origin.X, groundY + 0.25, origin.Z) * CFrame.Angles(0, 0, math.rad(90))
		warnRing.Parent = Workspace

		TweenService:Create(warnRing, TweenInfo.new(dur, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), {
			Transparency = 0.45,
		}):Play()

		task.delay(dur, function()
			if warnRing and warnRing.Parent then
				warnRing:Destroy()
			end
		end)

	elseif vfxType == "ShockwaveExpand" then
		local origin = data.Origin :: Vector3?
		if not origin then return end
		local minDiam = (data.RadiusMin or 4) * 2
		local maxDiam = (data.RadiusMax or 36) * 2
		local groundY = resolveGroundY(origin)

		local ring = Instance.new("Part")
		ring.Name = "CoreShockwaveExpand"
		ring.Shape = Enum.PartType.Cylinder
		ring.Anchored = true
		ring.CanCollide = false
		ring.CanQuery = false
		ring.Material = Enum.Material.Neon
		ring.Color = Color3.fromRGB(255, 145, 40)
		ring.Transparency = 0.15
		ring.Size = Vector3.new(0.45, minDiam, minDiam)
		ring.CFrame = CFrame.new(origin.X, groundY + 0.4, origin.Z) * CFrame.Angles(0, 0, math.rad(90))
		ring.Parent = Workspace

		TweenService:Create(ring, TweenInfo.new(0.55, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Size = Vector3.new(0.18, maxDiam, maxDiam),
			Transparency = 1,
		}):Play()

		task.delay(0.58, function()
			if ring and ring.Parent then
				ring:Destroy()
			end
		end)

	elseif vfxType == "DodgeSuccess" then
		local char = LocalPlayer.Character
		local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root then
			spawnFloatingBanner(root.Position + Vector3.new(0, 3.5, 0), "⚡ ESQUIVE PARFAITE! (×1.5 DPS)", Color3.fromRGB(0, 255, 180), 1.4)
		end
		if LocalPlayer:GetAttribute("IsInCinematic") ~= true then
			CosmicSoundService.PlayCashRegister()
		end

	elseif vfxType == "ShockwaveHit" then
		local char = LocalPlayer.Character
		local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
		local origin = data.Origin :: Vector3?
		if root then
			if origin then
				local away = Vector3.new(root.Position.X - origin.X, 0, root.Position.Z - origin.Z)
				local dir = (away.Magnitude > 0.1) and away.Unit or Vector3.new(1, 0, 0)
				root.AssemblyLinearVelocity = dir * 32 + Vector3.new(0, 18, 0)
			end
			spawnFloatingBanner(root.Position + Vector3.new(0, 3.5, 0), "⚠️ ONDE SISMIQUE! EMP DRONES (2.5s)", Color3.fromRGB(255, 85, 85), 1.4)
		end
		if LocalPlayer:GetAttribute("IsInCinematic") ~= true then
			CosmicSoundService.PlayScrapHit()
		end

	elseif vfxType == "WeakSpotSpawn" then
		local wsPart = data.Part :: BasePart?
		if wsPart and wsPart.Parent then
			local pulse = TweenService:Create(wsPart, TweenInfo.new(0.45, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), {
				Size = Vector3.new(4.2, 4.2, 4.2),
			})
			pulse:Play()
		end

	elseif vfxType == "WeakSpotHit" then
		local pos = data.Position :: Vector3?
		if pos then
			spawnFloatingBanner(pos + Vector3.new(0, 2.5, 0), "💥 FRACTURE -5% PV! (+3 💎)", Color3.fromRGB(255, 70, 140), 1.35)
		end
		if data.Attacker == LocalPlayer and LocalPlayer:GetAttribute("IsInCinematic") ~= true then
			CosmicSoundService.PlayCashRegister()
		end

	elseif vfxType == "CoreExplosion" then
		local origin = data.Origin :: Vector3?
		if not origin then return end

		local boomRing = Instance.new("Part")
		boomRing.Name = "CoreExplosionRing"
		boomRing.Shape = Enum.PartType.Cylinder
		boomRing.Anchored = true
		boomRing.CanCollide = false
		boomRing.CanQuery = false
		boomRing.Material = Enum.Material.Neon
		boomRing.Color = Color3.fromRGB(255, 190, 60)
		boomRing.Transparency = 0.1
		boomRing.Size = Vector3.new(0.6, 6, 6)
		boomRing.CFrame = CFrame.new(origin) * CFrame.Angles(0, 0, math.rad(90))
		boomRing.Parent = Workspace

		TweenService:Create(boomRing, TweenInfo.new(0.65, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Size = Vector3.new(0.2, 54, 54),
			Transparency = 1,
		}):Play()
		task.delay(0.68, function()
			if boomRing and boomRing.Parent then
				boomRing:Destroy()
			end
		end)

		local shardCount = 16
		for i = 1, shardCount do
			local shard = Instance.new("Part")
			shard.Name = "CoreExplosionShard"
			shard.Size = Vector3.new(1.0, 1.5, 1.0)
			shard.Anchored = true
			shard.CanCollide = false
			shard.Material = Enum.Material.Neon
			shard.Color = (i % 2 == 0) and Color3.fromRGB(255, 160, 40) or Color3.fromRGB(0, 235, 255)
			shard.Position = origin
			shard.Parent = Workspace

			local angle = (i / shardCount) * math.pi * 2
			local targetPos = origin + Vector3.new(math.cos(angle) * math.random(10, 20), math.random(4, 10), math.sin(angle) * math.random(10, 20))
			TweenService:Create(shard, TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				Position = targetPos,
				Transparency = 1,
				Size = Vector3.new(0.2, 0.2, 0.2),
			}):Play()
			task.delay(0.62, function()
				if shard and shard.Parent then
					shard:Destroy()
				end
			end)
		end

		if LocalPlayer:GetAttribute("IsInCinematic") ~= true then
			CosmicSoundService.PlayCashRegister()
		end
	end
end)
