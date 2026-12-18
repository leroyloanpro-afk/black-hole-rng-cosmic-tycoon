--!strict
-- WildRiftClientController.luau : Client HUD & Duel de Capture des Singularités Sauvages (Wild Rogue Singularities)
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")

local CosmicConfig = ReplicatedStorage:WaitForChild("CosmicConfig")
local WildRiftConfig = require(CosmicConfig:WaitForChild("WildRiftConfig"))
local CosmicSoundService = require(script.Parent:WaitForChild("CosmicSoundService"))
local CosmicUIJuice = require(script.Parent:WaitForChild("CosmicUIJuice"))

local CosmicNetwork = ReplicatedStorage:WaitForChild("CosmicNetwork")
local wildRiftSpawnedEvent = CosmicNetwork:WaitForChild("WildRiftSpawnedEvent") :: RemoteEvent
local startWildCaptureFunction = CosmicNetwork:WaitForChild("StartWildCaptureFunction") :: RemoteFunction
local finishWildCaptureFunction = CosmicNetwork:WaitForChild("FinishWildCaptureFunction") :: RemoteFunction

local isDueling = false

local function getOrCreateHud(): ScreenGui
	local hud = PlayerGui:FindFirstChild("WildRiftHud") :: ScreenGui?
	if not hud then
		hud = Instance.new("ScreenGui")
		hud.Name = "WildRiftHud"
		hud.ResetOnSpawn = false
		hud.IgnoreGuiInset = true
		hud.DisplayOrder = 45
		hud.Parent = PlayerGui
		CosmicUIJuice.AttachResponsiveScale(hud, 900)
	end
	return hud
end

local function showSpawnBanner(payload: any)
	if typeof(payload) ~= "table" then return end
	local hud = getOrCreateHud()
	local old = hud:FindFirstChild("WildSpawnBanner")
	if old then old:Destroy() end

	local accentColor = if typeof(payload.Color) == "Color3" then payload.Color else Color3.fromRGB(0, 240, 255)
	local displayName = tostring(payload.DisplayName or "Rare")

	local logicalVp = CosmicUIJuice.GetLogicalViewport(hud)
	local banner = CosmicUIJuice.CreateCandyBanner(
		hud,
		UDim2.new(0, math.min(440, math.max(280, logicalVp.X - 40)), 0, 56),
		UDim2.new(0.5, 0, 0, -70),
		accentColor:Lerp(Color3.new(1, 1, 1), 0.25),
		accentColor,
		accentColor:Lerp(Color3.new(0, 0, 0), 0.35),
		14,
		3.2
	)
	banner.Name = "WildSpawnBanner"
	banner.AnchorPoint = Vector2.new(0.5, 0)
	banner.ZIndex = 50

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.new(1, -20, 1, 0)
	lbl.Position = UDim2.new(0, 10, 0, 0)
	lbl.BackgroundTransparency = 1
	lbl.Font = Enum.Font.Bangers
	lbl.Text = string.format("🌀 FAILLE SAUVAGE [%s] APPARUE SUR LA PLACE !", string.upper(displayName))
	lbl.TextColor3 = Color3.fromRGB(255, 255, 255)
	lbl.TextSize = 21
	lbl.TextWrapped = true
	lbl.ZIndex = 52
	lbl.Parent = banner
	do
		local ts = Instance.new("UIStroke")
		ts.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
		ts.Color = Color3.fromRGB(0, 0, 0)
		ts.Thickness = 2.2
		ts.Parent = lbl
	end
	CosmicUIJuice.ApplyResponsiveText(lbl, 12, 21)

	local targetY = CosmicUIJuice.GetBannerBaseY(hud)
	local cosmicHud = PlayerGui:FindFirstChild("CosmicHUD")
	local coreBar = cosmicHud and cosmicHud:FindFirstChild("UnstableCoreTopBar") :: GuiObject?
	if coreBar and coreBar.Visible then
		targetY += 62
	end
	local rarePopup = cosmicHud and cosmicHud:FindFirstChild("RareSpawnPopup") :: GuiObject?
	if rarePopup and rarePopup.Visible then
		targetY += 44
	end
	TweenService:Create(banner, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
		Position = UDim2.new(0.5, 0, 0, targetY),
	}):Play()

	task.delay(4.5, function()
		if banner and banner.Parent then
			local out = TweenService:Create(banner, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
				Position = UDim2.new(0.5, 0, 0, -70),
			})
			out:Play()
			out.Completed:Connect(function()
				if banner then banner:Destroy() end
			end)
		end
	end)
end

local function showResultToast(text: string, color: Color3)
	local hud = getOrCreateHud()
	local toast = Instance.new("Frame")
	toast.Name = "WildResultToast"
	toast.AnchorPoint = Vector2.new(0.5, 0.5)
	toast.Size = UDim2.new(0.88, 0, 0, 72)
	toast.Position = UDim2.new(0.5, 0, 0.35, 0)
	toast.BackgroundColor3 = Color3.fromRGB(16, 16, 26)
	toast.ZIndex = 70
	toast.Parent = hud
	local tConstraint = Instance.new("UISizeConstraint")
	tConstraint.MaxSize = Vector2.new(420, 72)
	tConstraint.MinSize = Vector2.new(260, 60)
	tConstraint.Parent = toast

	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, 12)
	c.Parent = toast

	local s = Instance.new("UIStroke")
	s.Thickness = 3
	s.Color = color
	s.Parent = toast

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.new(1, -20, 1, -10)
	lbl.Position = UDim2.new(0, 10, 0, 5)
	lbl.BackgroundTransparency = 1
	lbl.Font = Enum.Font.Bangers
	lbl.Text = text
	lbl.TextColor3 = color
	lbl.TextSize = 23
	lbl.TextWrapped = true
	lbl.ZIndex = 71
	lbl.Parent = toast
	CosmicUIJuice.ApplyResponsiveText(lbl, 13, 23)

	CosmicUIJuice.Pop(toast, 1.08, 0.2)
	task.delay(2.8, function()
		if toast and toast.Parent then
			toast:Destroy()
		end
	end)
end

local function runDuelMinigame(riftId: string, startInfo: any)
	local hud = getOrCreateHud()
	local old = hud:FindFirstChild("WildDuelOverlay")
	if old then old:Destroy() end

	local diff = startInfo.Difficulty or WildRiftConfig.GetDifficulty(tostring(startInfo.RarityKey or "Rare"))
	local accentColor = if typeof(startInfo.Color) == "Color3" then startInfo.Color else Color3.fromRGB(0, 240, 255)
	local duration = diff.Duration or 4.5
	local coreSpeed = diff.CoreSpeed or 1.1
	local zoneWidth = math.clamp(diff.ZoneWidth or 0.24, 0.10, 0.45)
	local fillRate = diff.FillRate or 0.40
	local drainRate = diff.DrainRate or 0.25
	local winThreshold = diff.WinThreshold or 0.75

	local overlay = Instance.new("Frame")
	overlay.Name = "WildDuelOverlay"
	overlay.Size = UDim2.new(1, 0, 1, 0)
	overlay.BackgroundColor3 = Color3.fromRGB(5, 5, 12)
	overlay.BackgroundTransparency = 0.45
	overlay.ZIndex = 60
	overlay.Parent = hud

	local panel = Instance.new("Frame")
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Size = UDim2.new(0.92, 0, 0, 220)
	panel.Position = UDim2.new(0.5, 0, 0.52, 0)
	panel.BackgroundColor3 = Color3.fromRGB(16, 18, 30)
	panel.ZIndex = 61
	panel.Parent = overlay
	local panelConstraint = Instance.new("UISizeConstraint")
	panelConstraint.MaxSize = Vector2.new(520, 220)
	panelConstraint.MinSize = Vector2.new(280, 190)
	panelConstraint.Parent = panel

	local pCorner = Instance.new("UICorner")
	pCorner.CornerRadius = UDim.new(0, 14)
	pCorner.Parent = panel

	local pStroke = Instance.new("UIStroke")
	pStroke.Thickness = 3
	pStroke.Color = accentColor
	pStroke.Parent = panel

	local title = Instance.new("TextLabel")
	title.Size = UDim2.new(1, -24, 0, 34)
	title.Position = UDim2.new(0, 12, 0, 10)
	title.BackgroundTransparency = 1
	title.Font = Enum.Font.Bangers
	title.Text = string.format("🌀 CAPTURE SAUVAGE : %s [%s]", string.upper(tostring(startInfo.TargetName or "SINGULARITÉ")), string.upper(tostring(startInfo.DisplayName or "RARE")))
	title.TextColor3 = accentColor
	title.TextSize = 23
	title.ZIndex = 62
	title.Parent = panel
	CosmicUIJuice.ApplyResponsiveText(title, 14, 23)

	local hint = Instance.new("TextLabel")
	hint.Size = UDim2.new(1, -24, 0, 22)
	hint.Position = UDim2.new(0, 12, 0, 44)
	hint.BackgroundTransparency = 1
	hint.Font = Enum.Font.Bangers
	hint.Text = CosmicUIJuice.IsTouchDevice()
		and "MAINTIENS [APPUYER] pour aligner le champ de gravité sur le cœur !"
		or "MAINTIENS [CLIC / ESPACE] pour aligner le champ de gravité sur le cœur !"
	hint.TextColor3 = Color3.fromRGB(220, 230, 255)
	hint.TextSize = 13
	hint.ZIndex = 62
	hint.Parent = panel
	CosmicUIJuice.ApplyResponsiveText(hint, 11, 14)

	-- Track horizontal
	local track = Instance.new("Frame")
	track.Size = UDim2.new(1, -40, 0, 42)
	track.Position = UDim2.new(0, 20, 0, 82)
	track.BackgroundColor3 = Color3.fromRGB(10, 10, 18)
	track.ZIndex = 62
	track.Parent = panel

	local tCorner = Instance.new("UICorner")
	tCorner.CornerRadius = UDim.new(0, 8)
	tCorner.Parent = track
	local tStroke = Instance.new("UIStroke")
	tStroke.Thickness = 2
	tStroke.Color = Color3.fromRGB(60, 70, 100)
	tStroke.Parent = track

	local zone = Instance.new("Frame")
	zone.Size = UDim2.new(zoneWidth, 0, 1, -6)
	zone.Position = UDim2.new(0.5 - zoneWidth * 0.5, 0, 0, 3)
	zone.BackgroundColor3 = Color3.fromRGB(0, 220, 160)
	zone.BackgroundTransparency = 0.28
	zone.ZIndex = 63
	zone.Parent = track
	local zCorner = Instance.new("UICorner")
	zCorner.CornerRadius = UDim.new(0, 6)
	zCorner.Parent = zone

	local core = Instance.new("Frame")
	core.AnchorPoint = Vector2.new(0.5, 0.5)
	core.Size = UDim2.new(0, 18, 0, 34)
	core.Position = UDim2.new(0.5, 0, 0.5, 0)
	core.BackgroundColor3 = accentColor
	core.ZIndex = 64
	core.Parent = track
	local cCorner = Instance.new("UICorner")
	cCorner.CornerRadius = UDim.new(0, 6)
	cCorner.Parent = core
	local cStroke = Instance.new("UIStroke")
	cStroke.Thickness = 2
	cStroke.Color = Color3.fromRGB(255, 255, 255)
	cStroke.Parent = core

	-- Progress bar
	local progBg = Instance.new("Frame")
	progBg.Size = UDim2.new(1, -40, 0, 22)
	progBg.Position = UDim2.new(0, 20, 0, 142)
	progBg.BackgroundColor3 = Color3.fromRGB(12, 12, 20)
	progBg.ZIndex = 62
	progBg.Parent = panel
	local pbCorner = Instance.new("UICorner")
	pbCorner.CornerRadius = UDim.new(0, 6)
	pbCorner.Parent = progBg

	local progFill = Instance.new("Frame")
	progFill.Size = UDim2.new(0.35, 0, 1, 0)
	progFill.BackgroundColor3 = Color3.fromRGB(255, 215, 0)
	progFill.ZIndex = 63
	progFill.Parent = progBg
	local pfCorner = Instance.new("UICorner")
	pfCorner.CornerRadius = UDim.new(0, 6)
	pfCorner.Parent = progFill

	local timerLbl = Instance.new("TextLabel")
	timerLbl.Size = UDim2.new(1, -40, 0, 24)
	timerLbl.Position = UDim2.new(0, 20, 0, 174)
	timerLbl.BackgroundTransparency = 1
	timerLbl.Font = Enum.Font.Bangers
	timerLbl.Text = string.format("STABILITÉ : 35%%  •  TEMPS : %.1fs", duration)
	timerLbl.TextColor3 = Color3.fromRGB(255, 230, 120)
	timerLbl.TextSize = 18
	timerLbl.ZIndex = 62
	timerLbl.Parent = panel

	local holding = false
	local inputBeganConn = UserInputService.InputBegan:Connect(function(input, gp)
		if gp then return end
		if input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch
			or input.KeyCode == Enum.KeyCode.Space then
			holding = true
		end
	end)
	local inputEndedConn = UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch
			or input.KeyCode == Enum.KeyCode.Space then
			holding = false
		end
	end)

	local zonePos = 0.5 - zoneWidth * 0.5
	local zoneVel = 0.0
	local corePos = 0.5
	local coreDir = (math.random() < 0.5) and 1 or -1
	local progress = 0.35
	local elapsed = 0
	local finished = false

	local renderConn: RBXScriptConnection
	local charConn: RBXScriptConnection? = nil
	charConn = LocalPlayer.CharacterAdded:Connect(function()
		if finished then return end
		finished = true
		if charConn then charConn:Disconnect() end
		renderConn:Disconnect()
		inputBeganConn:Disconnect()
		inputEndedConn:Disconnect()
		if overlay and overlay.Parent then
			overlay:Destroy()
		end
		isDueling = false
	end)

	renderConn = RunService.RenderStepped:Connect(function(dt: number)
		if finished then return end
		elapsed += dt

		-- Zone physics (Fisch-style inertia)
		local accel = holding and 2.8 or -2.6
		zoneVel = math.clamp(zoneVel + accel * dt, -1.35, 1.35)
		zonePos += zoneVel * dt
		if zonePos < 0 then
			zonePos = 0
			zoneVel = math.max(0, -zoneVel * 0.3)
		elseif zonePos > (1 - zoneWidth) then
			zonePos = 1 - zoneWidth
			zoneVel = math.min(0, -zoneVel * 0.3)
		end

		-- Core chaotic motion
		if math.random() < dt * 1.4 then
			coreDir = -coreDir
		end
		local wave = math.sin(elapsed * 3.7 * coreSpeed) * 0.25
		corePos += (coreDir * 0.55 * coreSpeed + wave) * dt
		if corePos < 0.04 then
			corePos = 0.04
			coreDir = 1
		elseif corePos > 0.96 then
			corePos = 0.96
			coreDir = -1
		end

		local inside = corePos >= zonePos and corePos <= (zonePos + zoneWidth)
		if inside then
			progress = math.min(1.0, progress + fillRate * dt)
			zone.BackgroundColor3 = Color3.fromRGB(0, 255, 170)
		else
			progress = math.max(0.0, progress - drainRate * dt)
			zone.BackgroundColor3 = Color3.fromRGB(255, 80, 95)
		end

		zone.Position = UDim2.new(zonePos, 0, 0, 3)
		core.Position = UDim2.new(corePos, 0, 0.5, 0)
		progFill.Size = UDim2.new(progress, 0, 1, 0)
		progFill.BackgroundColor3 = if progress >= winThreshold then Color3.fromRGB(0, 255, 160) else Color3.fromRGB(255, 200, 40)
		timerLbl.Text = string.format("STABILITÉ : %d%% (Cible %d%%)  •  %.1fs", math.floor(progress * 100), math.floor(winThreshold * 100), math.max(0, duration - elapsed))

		if progress >= 1.0 or elapsed >= duration then
			finished = true
			if charConn then charConn:Disconnect() end
			renderConn:Disconnect()
			inputBeganConn:Disconnect()
			inputEndedConn:Disconnect()
			if overlay and overlay.Parent then
				overlay:Destroy()
			end

			local won = progress >= winThreshold
			local ok, res = pcall(function()
				return finishWildCaptureFunction:InvokeServer(riftId, won)
			end)
			isDueling = false

			if ok and res and res.Won then
				CosmicSoundService.PlayPurchaseSuccess()
				showResultToast(tostring(res.Message or "🌀 SINGULARITÉ SAUVAGE CAPTURÉE !"), Color3.fromRGB(0, 255, 170))
			else
				CosmicSoundService.PlayUIClick()
				showResultToast(tostring((res and res.Message) or "💨 La Faille Sauvage s'est dissipée..."), Color3.fromRGB(255, 95, 110))
			end
		end
	end)
end

wildRiftSpawnedEvent.OnClientEvent:Connect(function(payload: any)
	CosmicSoundService.PlayUIClick()
	showSpawnBanner(payload)
end)

ProximityPromptService.PromptTriggered:Connect(function(prompt: ProximityPrompt, playerWhoTriggered: Player)
	if playerWhoTriggered ~= LocalPlayer then return end
	local riftId = prompt:GetAttribute("WildRiftId")
	if typeof(riftId) ~= "string" or riftId == "" then return end
	if isDueling then return end

	isDueling = true
	CosmicSoundService.PlayUIClick()
	local ok, startInfo = pcall(function()
		return startWildCaptureFunction:InvokeServer(riftId)
	end)
	if not ok or not startInfo or not startInfo.Success then
		isDueling = false
		showResultToast(tostring((startInfo and startInfo.Error) or "⚠️ Faille indisponible."), Color3.fromRGB(255, 120, 80))
		return
	end

	runDuelMinigame(riftId, startInfo)
end)
