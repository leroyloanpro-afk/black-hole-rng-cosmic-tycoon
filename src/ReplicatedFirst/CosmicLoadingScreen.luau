--!strict
-- CosmicLoadingScreen.luau : Écran de chargement immédiat (ReplicatedFirst) + masquage des HUDs pendant le chargement
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local Players = game:GetService("Players")
local ContentProvider = game:GetService("ContentProvider")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local LocalPlayer = Players.LocalPlayer
if not LocalPlayer then return end

LocalPlayer:SetAttribute("IsLoadingScreenActive", true)

local playerGui = LocalPlayer:WaitForChild("PlayerGui", 10) :: PlayerGui?
if not playerGui then
	LocalPlayer:SetAttribute("IsLoadingScreenActive", false)
	return
end

-- Masquer tous les autres ScreenGuis pendant le chargement pour éviter que le jeu ne s'affiche en même temps
local suppressedGuis: { [ScreenGui]: boolean } = {}
local function suppressOtherGui(inst: Instance)
	if inst:IsA("ScreenGui") and inst.Name ~= "CosmicLoadingScreenGui" and inst.Name ~= "TouchGui" then
		if suppressedGuis[inst] == nil then
			suppressedGuis[inst] = inst.Enabled
		end
		inst.Enabled = false
	end
end

for _, child in ipairs(playerGui:GetChildren()) do
	suppressOtherGui(child)
end
local guiAddedConn = playerGui.ChildAdded:Connect(function(child)
	if LocalPlayer:GetAttribute("IsLoadingScreenActive") == true then
		suppressOtherGui(child)
	end
end)

local loadingGui = Instance.new("ScreenGui")
loadingGui.Name = "CosmicLoadingScreenGui"
loadingGui.IgnoreGuiInset = true
loadingGui.ResetOnSpawn = false
loadingGui.DisplayOrder = 1000
loadingGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
loadingGui.Parent = playerGui

-- Attendre la 1re frame avant de retirer l'écran natif Roblox pour éviter tout trou visuel
task.wait()
pcall(function()
	ReplicatedFirst:RemoveDefaultLoadingScreen()
end)

local bg = Instance.new("Frame")
bg.Name = "Background"
bg.Size = UDim2.new(1, 0, 1, 0)
bg.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
bg.BorderSizePixel = 0
bg.Parent = loadingGui

local bgGrad = Instance.new("UIGradient")
bgGrad.Color = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(95, 52, 210)),
	ColorSequenceKeypoint.new(0.5, Color3.fromRGB(58, 78, 215)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(32, 138, 235)),
})
bgGrad.Rotation = 135
bgGrad.Parent = bg

-- Étoiles décoratives légères en arrière-plan
local starPositions = {
	{ 0.12, 0.18, 5 }, { 0.24, 0.12, 3 }, { 0.78, 0.15, 6 }, { 0.88, 0.26, 4 },
	{ 0.15, 0.78, 4 }, { 0.28, 0.86, 5 }, { 0.74, 0.82, 4 }, { 0.86, 0.74, 6 },
	{ 0.48, 0.14, 3 }, { 0.55, 0.88, 3 }, { 0.08, 0.48, 5 }, { 0.92, 0.52, 4 },
}
local starDots: { Frame } = {}
for _, sp in ipairs(starPositions) do
	local dot = Instance.new("Frame")
	dot.Size = UDim2.new(0, sp[3], 0, sp[3])
	dot.Position = UDim2.new(sp[1], 0, sp[2], 0)
	dot.BackgroundColor3 = Color3.fromRGB(170, 235, 255)
	dot.BackgroundTransparency = 0.35
	dot.BorderSizePixel = 0
	dot.Parent = bg
	local dc = Instance.new("UICorner")
	dc.CornerRadius = UDim.new(1, 0)
	dc.Parent = dot
	table.insert(starDots, dot)
end

local centerCard = Instance.new("Frame")
centerCard.Name = "CenterCard"
centerCard.AnchorPoint = Vector2.new(0.5, 0.5)
centerCard.Position = UDim2.new(0.5, 0, 0.5, 0)
centerCard.Size = UDim2.new(0.86, 0, 0, 250)
centerCard.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
centerCard.BackgroundTransparency = 0
centerCard.BorderSizePixel = 0
centerCard.Parent = bg

local sizeConstraint = Instance.new("UISizeConstraint")
sizeConstraint.MaxSize = Vector2.new(560, 260)
sizeConstraint.MinSize = Vector2.new(280, 210)
sizeConstraint.Parent = centerCard

local cardCorner = Instance.new("UICorner")
cardCorner.CornerRadius = UDim.new(0, 20)
cardCorner.Parent = centerCard

local cardStroke = Instance.new("UIStroke")
cardStroke.Color = Color3.fromRGB(0, 0, 0)
cardStroke.Thickness = 4
cardStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
cardStroke.Parent = centerCard

local cardGrad = Instance.new("UIGradient")
cardGrad.Color = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(145, 105, 255)),
	ColorSequenceKeypoint.new(0.55, Color3.fromRGB(98, 58, 225)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(62, 32, 165)),
})
cardGrad.Rotation = 135
cardGrad.Parent = centerCard

local cardGloss = Instance.new("Frame")
cardGloss.Name = "TopGloss"
cardGloss.Size = UDim2.new(1, -12, 0.30, 0)
cardGloss.Position = UDim2.new(0, 6, 0, 5)
cardGloss.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
cardGloss.BackgroundTransparency = 0.84
cardGloss.BorderSizePixel = 0
cardGloss.ZIndex = 0
cardGloss.Parent = centerCard
local cgCorner = Instance.new("UICorner")
cgCorner.CornerRadius = UDim.new(0, 16)
cgCorner.Parent = cardGloss

local badgeLbl = Instance.new("TextLabel")
badgeLbl.Name = "Badge"
badgeLbl.AnchorPoint = Vector2.new(0.5, 0)
badgeLbl.Position = UDim2.new(0.5, 0, 0, 16)
badgeLbl.Size = UDim2.new(0, 224, 0, 26)
badgeLbl.BackgroundColor3 = Color3.fromRGB(35, 200, 255)
badgeLbl.Font = Enum.Font.FredokaOne
badgeLbl.Text = "OBSERVATOIRE SPATIAL 3042"
badgeLbl.TextColor3 = Color3.fromRGB(255, 255, 255)
badgeLbl.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
badgeLbl.TextStrokeTransparency = 0.1
badgeLbl.TextSize = 13
badgeLbl.Parent = centerCard
local badgeCorner = Instance.new("UICorner")
badgeCorner.CornerRadius = UDim.new(1, 0)
badgeCorner.Parent = badgeLbl
local badgeStroke = Instance.new("UIStroke")
badgeStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
badgeStroke.Color = Color3.fromRGB(0, 0, 0)
badgeStroke.Thickness = 2.2
badgeStroke.Parent = badgeLbl

local titleLbl = Instance.new("TextLabel")
titleLbl.Name = "Title"
titleLbl.Size = UDim2.new(1, -24, 0, 58)
titleLbl.Position = UDim2.new(0, 12, 0, 46)
titleLbl.BackgroundTransparency = 1
titleLbl.Font = Enum.Font.Bangers
titleLbl.Text = "🌌 BLACK HOLES"
titleLbl.TextColor3 = Color3.fromRGB(255, 225, 80)
titleLbl.TextScaled = true
titleLbl.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
titleLbl.TextStrokeTransparency = 0.1
titleLbl.Parent = centerCard

local titleConstraint = Instance.new("UITextSizeConstraint")
titleConstraint.MaxTextSize = 48
titleConstraint.MinTextSize = 24
titleConstraint.Parent = titleLbl

local subtitleLbl = Instance.new("TextLabel")
subtitleLbl.Name = "Subtitle"
subtitleLbl.Size = UDim2.new(1, -24, 0, 28)
subtitleLbl.Position = UDim2.new(0, 12, 0, 110)
subtitleLbl.BackgroundTransparency = 1
subtitleLbl.Font = Enum.Font.FredokaOne
subtitleLbl.Text = "Initialisation de l'Observatoire..."
subtitleLbl.TextColor3 = Color3.fromRGB(185, 240, 255)
subtitleLbl.TextScaled = true
subtitleLbl.Parent = centerCard

local subConstraint = Instance.new("UITextSizeConstraint")
subConstraint.MaxTextSize = 20
subConstraint.MinTextSize = 12
subConstraint.Parent = subtitleLbl

local barTrack = Instance.new("Frame")
barTrack.Name = "ProgressTrack"
barTrack.AnchorPoint = Vector2.new(0.5, 0)
barTrack.Position = UDim2.new(0.5, 0, 0, 152)
barTrack.Size = UDim2.new(0.84, 0, 0, 28)
barTrack.BackgroundColor3 = Color3.fromRGB(22, 14, 52)
barTrack.BorderSizePixel = 0
barTrack.Parent = centerCard

local trackCorner = Instance.new("UICorner")
trackCorner.CornerRadius = UDim.new(1, 0)
trackCorner.Parent = barTrack

local trackStroke = Instance.new("UIStroke")
trackStroke.Color = Color3.fromRGB(0, 0, 0)
trackStroke.Thickness = 2.8
trackStroke.Parent = barTrack

local barFill = Instance.new("Frame")
barFill.Name = "ProgressFill"
barFill.Size = UDim2.new(0.08, 0, 1, 0)
barFill.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
barFill.BorderSizePixel = 0
barFill.Parent = barTrack

local fillCorner = Instance.new("UICorner")
fillCorner.CornerRadius = UDim.new(1, 0)
fillCorner.Parent = barFill

local fillGrad = Instance.new("UIGradient")
fillGrad.Rotation = 90
fillGrad.Color = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(175, 255, 75)),
	ColorSequenceKeypoint.new(0.5, Color3.fromRGB(75, 235, 75)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(25, 185, 65)),
})
fillGrad.Parent = barFill

local pctLbl = Instance.new("TextLabel")
pctLbl.Name = "PercentText"
pctLbl.Size = UDim2.new(1, 0, 0, 26)
pctLbl.Position = UDim2.new(0, 0, 0, 188)
pctLbl.BackgroundTransparency = 1
pctLbl.Font = Enum.Font.Bangers
pctLbl.Text = "8%"
pctLbl.TextColor3 = Color3.fromRGB(255, 255, 255)
pctLbl.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
pctLbl.TextStrokeTransparency = 0.2
pctLbl.TextSize = 22
pctLbl.Parent = centerCard

local function setProgress(frac: number, statusText: string)
	local clamped = math.clamp(frac, 0.05, 1)
	subtitleLbl.Text = statusText
	pctLbl.Text = string.format("%d%%", math.floor(clamped * 100))
	TweenService:Create(barFill, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = UDim2.new(clamped, 0, 1, 0),
	}):Play()
end

task.spawn(function()
	setProgress(0.20, "Chargement du moteur spatial...")
	if not game:IsLoaded() then
		game.Loaded:Wait()
	end
	task.wait()
	-- Démarrer le timer minimum APRÈS game.Loaded et le montage dans PlayerGui
	-- pour garantir l'affichage de l'écran de chargement à chaque lancement
	local loadStart = os.clock()

	setProgress(0.45, "Préchargement des singularités & interfaces...")
	local preloadDone = false
	task.spawn(function()
		local criticalAssets = {
			"rbxassetid://81065895367797",
			"rbxassetid://109572193076115",
			"rbxassetid://96685546699925",
			"rbxassetid://91671073937419",
			"rbxassetid://103845677065397",
			"rbxassetid://139258652734769",
		}
		pcall(function()
			ContentProvider:PreloadAsync(criticalAssets)
		end)
		preloadDone = true
	end)

	local preloadStart = os.clock()
	while not preloadDone and (os.clock() - preloadStart) < 2.2 do
		task.wait(0.05)
	end

	setProgress(0.65, "Matérialisation de la station...")
	local charStart = os.clock()
	while (os.clock() - charStart) < 3.5 do
		local char = LocalPlayer.Character
		if char and char:FindFirstChild("HumanoidRootPart") then
			break
		end
		task.wait(0.05)
	end

	setProgress(0.85, "Synchronisation du profil observateur...")
	local syncStart = os.clock()
	while LocalPlayer:GetAttribute("CosmicDataSynced") ~= true and (os.clock() - syncStart) < 10.0 do
		task.wait(0.05)
	end

	-- Durée minimale d'affichage visible (2.0s) après montage & game.Loaded
	while (os.clock() - loadStart) < 2.0 do
		task.wait(0.05)
	end

	setProgress(1.0, "Observatoire prêt !")
	task.wait(0.3)

	LocalPlayer:SetAttribute("IsLoadingScreenActive", false)
	if guiAddedConn then
		guiAddedConn:Disconnect()
	end
	for gui, wasEnabled in pairs(suppressedGuis) do
		if gui and gui.Parent then
			gui.Enabled = wasEnabled
		end
	end

	local function fireClientReady()
		local cosmicNet = ReplicatedStorage:FindFirstChild("CosmicNetwork") or ReplicatedStorage:WaitForChild("CosmicNetwork", 5)
		local readyEvent = cosmicNet and cosmicNet:FindFirstChild("ClientReadyEvent") :: RemoteEvent?
		if readyEvent then
			readyEvent:FireServer()
		end
	end

	if LocalPlayer:GetAttribute("CosmicDataSynced") == true then
		fireClientReady()
	else
		task.spawn(function()
			local waitStart = os.clock()
			while LocalPlayer:GetAttribute("CosmicDataSynced") ~= true and (os.clock() - waitStart) < 15.0 do
				task.wait(0.1)
			end
			if LocalPlayer:GetAttribute("CosmicDataSynced") == true then
				fireClientReady()
			end
		end)
	end

	TweenService:Create(bg, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		BackgroundTransparency = 1,
	}):Play()
	for _, dot in ipairs(starDots) do
		TweenService:Create(dot, TweenInfo.new(0.3), { BackgroundTransparency = 1 }):Play()
	end
	TweenService:Create(centerCard, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		BackgroundTransparency = 1,
	}):Play()
	TweenService:Create(cardStroke, TweenInfo.new(0.35), { Transparency = 1 }):Play()
	TweenService:Create(badgeLbl, TweenInfo.new(0.35), { BackgroundTransparency = 1, TextTransparency = 1 }):Play()
	TweenService:Create(titleLbl, TweenInfo.new(0.35), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
	TweenService:Create(subtitleLbl, TweenInfo.new(0.35), { TextTransparency = 1 }):Play()
	TweenService:Create(pctLbl, TweenInfo.new(0.35), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
	TweenService:Create(barTrack, TweenInfo.new(0.35), { BackgroundTransparency = 1 }):Play()
	TweenService:Create(trackStroke, TweenInfo.new(0.35), { Transparency = 1 }):Play()
	TweenService:Create(barFill, TweenInfo.new(0.35), { BackgroundTransparency = 1 }):Play()
	task.wait(0.5)
	loadingGui:Destroy()
end)
