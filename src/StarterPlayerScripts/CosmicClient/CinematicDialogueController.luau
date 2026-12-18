--!strict
-- CinematicDialogueController.luau : Compagnon 3D A.R.C.H.I.V.E. & Dialogues Cinématiques (Style Genshin Impact)
local ENABLE_QUESTS_SYSTEM = true
if not ENABLE_QUESTS_SYSTEM then
	return
end

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local Lighting = game:GetService("Lighting")
local UserInputService = game:GetService("UserInputService")

local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")
local Camera = Workspace.CurrentCamera

local CosmicConfig = ReplicatedStorage:WaitForChild("CosmicConfig")
local QuestsLoreConfig = require(CosmicConfig:WaitForChild("QuestsLoreConfig"))
local NumberFormatter = require(CosmicConfig:WaitForChild("NumberFormatter"))
local CosmicSoundService = require(script.Parent:WaitForChild("CosmicSoundService"))
local CosmicUIJuice = require(script.Parent:WaitForChild("CosmicUIJuice"))

local CosmicNetwork = ReplicatedStorage:WaitForChild("CosmicNetwork")
local questCinematicEvent = CosmicNetwork:WaitForChild("QuestCinematicEvent") :: RemoteEvent
local cinematicFinishedEvent = CosmicNetwork:WaitForChild("CinematicFinishedEvent") :: RemoteEvent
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

--------------------------------------------------------------------------------
-- 1. CRÉATION DU COMPAGNON ROBOTIQUE 3D (A.R.C.H.I.V.E.) DANS LE WORKSPACE
--------------------------------------------------------------------------------

local droneModel = Instance.new("Model")
droneModel.Name = "ARCHIVE_Drone"

-- Position de repos sur la station 1 (au-dessus de l'allée)
local HOME_POSITION = Vector3.new(0, 4.2, -86)

-- Corps robotique animé A.R.C.H.I.V.E.
local droneCore = Instance.new("Part")
droneCore.Name = "Core"
droneCore.Shape = Enum.PartType.Ball
droneCore.Size = Vector3.new(2.4, 2.4, 2.4)
droneCore.Position = HOME_POSITION
droneCore.Anchored = true
droneCore.CanCollide = false
droneCore.Material = Enum.Material.SmoothPlastic
droneCore.Color = Color3.fromRGB(220, 230, 255)
droneCore.Parent = droneModel

-- Faisceau holographique animé lors de la parole
local scanBeam = Instance.new("Part")
scanBeam.Name = "HoloScanBeam"
scanBeam.Shape = Enum.PartType.Cylinder
scanBeam.Size = Vector3.new(3.2, 1.4, 1.4)
scanBeam.Anchored = true
scanBeam.CanCollide = false
scanBeam.Material = Enum.Material.Neon
scanBeam.Color = Color3.fromRGB(0, 230, 255)
scanBeam.Transparency = 1
scanBeam.Parent = droneModel

-- Visière avant sombre
local visor = Instance.new("Part")
visor.Name = "Visor"
visor.Shape = Enum.PartType.Cylinder
visor.Size = Vector3.new(0.35, 1.55, 1.55)
visor.Anchored = true
visor.CanCollide = false
visor.Material = Enum.Material.Glass
visor.Color = Color3.fromRGB(10, 14, 24)
visor.Transparency = 0
visor.Parent = droneModel

-- Yeux lumineux expressifs
local leftEye = Instance.new("Part")
leftEye.Name = "LeftEye"
leftEye.Shape = Enum.PartType.Block
leftEye.Size = Vector3.new(0.22, 0.42, 0.12)
leftEye.Anchored = true
leftEye.CanCollide = false
leftEye.Material = Enum.Material.Neon
leftEye.Color = Color3.fromRGB(0, 230, 255)
leftEye.Transparency = 0
leftEye.Parent = droneModel

local rightEye = Instance.new("Part")
rightEye.Name = "RightEye"
rightEye.Shape = Enum.PartType.Block
rightEye.Size = Vector3.new(0.22, 0.42, 0.12)
rightEye.Anchored = true
rightEye.CanCollide = false
rightEye.Material = Enum.Material.Neon
rightEye.Color = Color3.fromRGB(0, 230, 255)
rightEye.Transparency = 0
rightEye.Parent = droneModel

-- Antenne supérieure
local antenna = Instance.new("Part")
antenna.Name = "Antenna"
antenna.Shape = Enum.PartType.Cylinder
antenna.Size = Vector3.new(0.75, 0.1, 0.1)
antenna.Anchored = true
antenna.CanCollide = false
antenna.Material = Enum.Material.Metal
antenna.Color = Color3.fromRGB(180, 195, 220)
antenna.Transparency = 0
antenna.Parent = droneModel

local antennaTip = Instance.new("Part")
antennaTip.Name = "AntennaTip"
antennaTip.Shape = Enum.PartType.Ball
antennaTip.Size = Vector3.new(0.26, 0.26, 0.26)
antennaTip.Anchored = true
antennaTip.CanCollide = false
antennaTip.Material = Enum.Material.Neon
antennaTip.Color = Color3.fromRGB(0, 230, 255)
antennaTip.Transparency = 0
antennaTip.Parent = droneModel

-- Deux stabilisateurs latéraux futuristes
local leftPod = Instance.new("Part")
leftPod.Name = "LeftPod"
leftPod.Shape = Enum.PartType.Block
leftPod.Size = Vector3.new(0.32, 0.9, 0.65)
leftPod.Anchored = true
leftPod.CanCollide = false
leftPod.Material = Enum.Material.Metal
leftPod.Color = Color3.fromRGB(48, 56, 82)
leftPod.Transparency = 0
leftPod.Parent = droneModel

local rightPod = Instance.new("Part")
rightPod.Name = "RightPod"
rightPod.Shape = Enum.PartType.Block
rightPod.Size = Vector3.new(0.32, 0.9, 0.65)
rightPod.Anchored = true
rightPod.CanCollide = false
rightPod.Material = Enum.Material.Metal
rightPod.Color = Color3.fromRGB(48, 56, 82)
rightPod.Transparency = 0
rightPod.Parent = droneModel

-- 4 nœuds orbitaux lumineux (sans disque plein)
local orbitNodes: { Part } = {}
for i = 1, 4 do
	local node = Instance.new("Part")
	node.Name = "OrbitNode_" .. i
	node.Shape = Enum.PartType.Ball
	node.Size = Vector3.new(0.22, 0.22, 0.22)
	node.Anchored = true
	node.CanCollide = false
	node.Material = Enum.Material.Neon
	node.Color = (i % 2 == 0) and Color3.fromRGB(0, 220, 255) or Color3.fromRGB(160, 100, 255)
	node.Parent = droneModel
	table.insert(orbitNodes, node)
end

-- Lumière d'aura
local droneLight = Instance.new("PointLight")
droneLight.Color = Color3.fromRGB(0, 230, 255)
droneLight.Range = 14
droneLight.Brightness = 1.8
droneLight.Parent = droneCore

-- BillboardGui au-dessus de la tête
local droneBillboard = Instance.new("BillboardGui")
droneBillboard.Name = "StatusBillboard"
droneBillboard.Size = UDim2.new(0, 160, 0, 50)
droneBillboard.StudsOffset = Vector3.new(0, 2.2, 0)
droneBillboard.AlwaysOnTop = true
droneBillboard.MaxDistance = 80
droneBillboard.Adornee = droneCore
droneBillboard.Parent = droneModel

local badgeIcon = Instance.new("TextLabel")
badgeIcon.Name = "BadgeIcon"
badgeIcon.Size = UDim2.new(1, 0, 0, 28)
badgeIcon.Position = UDim2.new(0, 0, 0, 0)
badgeIcon.BackgroundTransparency = 1
badgeIcon.Font = Enum.Font.Bangers
badgeIcon.Text = "❗"
badgeIcon.TextColor3 = Color3.fromRGB(255, 215, 0)
badgeIcon.TextSize = 26
badgeIcon.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
badgeIcon.TextStrokeTransparency = 0.2
badgeIcon.Parent = droneBillboard

local badgeName = Instance.new("TextLabel")
badgeName.Name = "BadgeName"
badgeName.Size = UDim2.new(1, 0, 0, 18)
badgeName.Position = UDim2.new(0, 0, 0, 28)
badgeName.BackgroundTransparency = 1
badgeName.Font = Enum.Font.Bangers
badgeName.Text = "A.R.C.H.I.V.E."
badgeName.TextColor3 = Color3.fromRGB(0, 220, 255)
badgeName.TextSize = 12
badgeName.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
badgeName.TextStrokeTransparency = 0.3
badgeName.Parent = droneBillboard

-- ProximityPrompt pour interagir directement avec le robot
local dronePrompt = Instance.new("ProximityPrompt")
dronePrompt.ObjectText = "A.R.C.H.I.V.E."
dronePrompt.ActionText = "Écouter la transmission"
dronePrompt.HoldDuration = 0
dronePrompt.MaxActivationDistance = 12
dronePrompt.RequiresLineOfSight = false
dronePrompt.Parent = droneCore

droneModel.Parent = Workspace

--------------------------------------------------------------------------------
-- 2. INTERFACE CINÉMATIQUE (LETTERBOX, DIALOGUE & CHOIX GENTLEMEN)
--------------------------------------------------------------------------------

local cinematicGui = Instance.new("ScreenGui")
cinematicGui.Name = "CinematicDialogueGUI"
cinematicGui.ResetOnSpawn = false
cinematicGui.IgnoreGuiInset = true
cinematicGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
cinematicGui.DisplayOrder = 100
cinematicGui.Parent = PlayerGui
CosmicUIJuice.AttachResponsiveScale(cinematicGui, 900)
CosmicUIJuice.AutoJuiceButtons(cinematicGui)

-- Bandeaux Noirs Cinématiques (Letterbox 13%)
local topLetterbox = Instance.new("Frame")
topLetterbox.Name = "TopLetterbox"
topLetterbox.Size = UDim2.new(1, 0, 0.13, 0)
topLetterbox.Position = UDim2.new(0, 0, -0.15, 0)
topLetterbox.BackgroundColor3 = Color3.fromRGB(6, 4, 10)
topLetterbox.BorderSizePixel = 0
topLetterbox.ZIndex = 500
topLetterbox.Parent = cinematicGui

local bottomLetterbox = Instance.new("Frame")
bottomLetterbox.Name = "BottomLetterbox"
bottomLetterbox.Size = UDim2.new(1, 0, 0.13, 0)
bottomLetterbox.Position = UDim2.new(0, 0, 1.02, 0)
bottomLetterbox.BackgroundColor3 = Color3.fromRGB(6, 4, 10)
bottomLetterbox.BorderSizePixel = 0
bottomLetterbox.ZIndex = 500
bottomLetterbox.Parent = cinematicGui

-- Bouton "Passer" (Haut-Droit du bandeau supérieur, agrandi et toujours accessible)
local skipBtn = Instance.new("TextButton")
skipBtn.Name = "SkipButton"
skipBtn.Size = CosmicUIJuice.IsTouchDevice() and UDim2.new(0, 152, 0, 44) or UDim2.new(0, 148, 0, 38)
skipBtn.Position = CosmicUIJuice.IsTouchDevice() and UDim2.new(1, -168, 0.5, -22) or UDim2.new(1, -164, 0.5, -19)
skipBtn.BackgroundColor3 = Color3.fromRGB(28, 20, 42)
skipBtn.Font = Enum.Font.Bangers
skipBtn.Text = "⏭️ PASSER"
skipBtn.TextColor3 = Color3.fromRGB(255, 220, 80)
skipBtn.TextSize = 17
skipBtn.ZIndex = 520
skipBtn.Parent = topLetterbox
applyComicStyle(skipBtn, 8, 2, Color3.fromRGB(255, 200, 60))

-- Overlay Cold Boot Cryogénique (Nouveaux Joueurs)
local coldBootOverlay = Instance.new("Frame")
coldBootOverlay.Name = "ColdBootOverlay"
coldBootOverlay.Size = UDim2.new(1, 0, 1, 0)
coldBootOverlay.Position = UDim2.new(0, 0, 0, 0)
coldBootOverlay.BackgroundColor3 = Color3.fromRGB(4, 7, 16)
coldBootOverlay.BackgroundTransparency = 1
coldBootOverlay.BorderSizePixel = 0
coldBootOverlay.Visible = false
coldBootOverlay.ZIndex = 490
coldBootOverlay.Parent = cinematicGui

local scanlinesHolder = Instance.new("Frame")
scanlinesHolder.Name = "Scanlines"
scanlinesHolder.Size = UDim2.new(1, 0, 1, 0)
scanlinesHolder.BackgroundTransparency = 1
scanlinesHolder.ZIndex = 491
scanlinesHolder.Parent = coldBootOverlay

for sIdx = 1, 14 do
	local line = Instance.new("Frame")
	line.Name = "Scanline_" .. sIdx
	line.Size = UDim2.new(1, 0, 0, 2)
	line.Position = UDim2.new(0, 0, sIdx / 15, 0)
	line.BackgroundColor3 = Color3.fromRGB(0, 220, 255)
	line.BackgroundTransparency = 0.9
	line.BorderSizePixel = 0
	line.ZIndex = 491
	line.Parent = scanlinesHolder
end

local coldBootLabel = Instance.new("TextLabel")
coldBootLabel.Name = "ColdBootText"
coldBootLabel.AnchorPoint = Vector2.new(0.5, 0.5)
coldBootLabel.Size = UDim2.new(0.86, 0, 0.44, 0)
coldBootLabel.Position = UDim2.new(0.5, 0, 0.48, 0)
coldBootLabel.BackgroundTransparency = 1
coldBootLabel.Font = Enum.Font.Code
coldBootLabel.Text = ""
coldBootLabel.TextColor3 = Color3.fromRGB(0, 235, 255)
coldBootLabel.TextSize = 26
coldBootLabel.TextScaled = true
coldBootLabel.TextWrapped = true
coldBootLabel.TextTransparency = 1
coldBootLabel.ZIndex = 492
coldBootLabel.Parent = coldBootOverlay

local coldBootTextSize = Instance.new("UISizeConstraint")
coldBootTextSize.MaxSize = Vector2.new(860, 260)
coldBootTextSize.MinSize = Vector2.new(260, 100)
coldBootTextSize.Parent = coldBootLabel

local coldBootTextConstraint = Instance.new("UITextSizeConstraint")
coldBootTextConstraint.MaxTextSize = 30
coldBootTextConstraint.MinTextSize = 15
coldBootTextConstraint.Parent = coldBootLabel

local coldBootSkipBtn = Instance.new("TextButton")
coldBootSkipBtn.Name = "ColdBootSkipButton"
coldBootSkipBtn.AnchorPoint = Vector2.new(1, 1)
coldBootSkipBtn.Size = UDim2.new(0, 140, 0, 42)
coldBootSkipBtn.Position = UDim2.new(1, -24, 1, -22)
coldBootSkipBtn.BackgroundColor3 = Color3.fromRGB(24, 18, 42)
coldBootSkipBtn.Font = Enum.Font.Bangers
coldBootSkipBtn.Text = "⏭️ PASSER"
coldBootSkipBtn.TextColor3 = Color3.fromRGB(255, 220, 80)
coldBootSkipBtn.TextSize = 20
coldBootSkipBtn.ZIndex = 495
coldBootSkipBtn.Parent = coldBootOverlay
applyComicStyle(coldBootSkipBtn, 8, 2, Color3.fromRGB(255, 200, 60))
CosmicUIJuice.ApplyResponsiveText(coldBootSkipBtn, 12, 20)

-- Visière HUD non-bloquante (Joueurs de Retour)
local visorFrame = Instance.new("Frame")
visorFrame.Name = "ReturningVisorBanner"
visorFrame.AnchorPoint = Vector2.new(0.5, 0)
visorFrame.Size = UDim2.new(0.90, 0, 0, 54)
visorFrame.Position = UDim2.new(0.5, 0, 0, 18)
visorFrame.BackgroundColor3 = Color3.fromRGB(10, 16, 30)
visorFrame.BackgroundTransparency = 1
visorFrame.Visible = false
visorFrame.ZIndex = 440
visorFrame.Parent = cinematicGui
applyComicStyle(visorFrame, 10, 2, Color3.fromRGB(0, 220, 255))
local visorSizeCap = Instance.new("UISizeConstraint")
visorSizeCap.MaxSize = Vector2.new(460, 58)
visorSizeCap.Parent = visorFrame

local visorStroke = visorFrame:FindFirstChildOfClass("UIStroke")
if visorStroke then
	visorStroke.Transparency = 1
end

local visorTitle = Instance.new("TextLabel")
visorTitle.Name = "VisorTitle"
visorTitle.Size = UDim2.new(1, -24, 0, 24)
visorTitle.Position = UDim2.new(0, 12, 0, 6)
visorTitle.BackgroundTransparency = 1
visorTitle.Font = Enum.Font.Code
visorTitle.Text = "STRATUM 01 // PROTOCOLE ACTIF"
visorTitle.TextColor3 = Color3.fromRGB(0, 235, 255)
visorTitle.TextSize = 15
visorTitle.TextTransparency = 1
visorTitle.ZIndex = 441
visorTitle.Parent = visorFrame

local visorSub = Instance.new("TextLabel")
visorSub.Name = "VisorSub"
visorSub.Size = UDim2.new(1, -24, 0, 18)
visorSub.Position = UDim2.new(0, 12, 0, 30)
visorSub.BackgroundTransparency = 1
visorSub.Font = Enum.Font.GothamMedium
visorSub.Text = "A.R.C.H.I.V.E. // Télémétrie synchronisée"
visorSub.TextColor3 = Color3.fromRGB(190, 220, 255)
visorSub.TextSize = 12
visorSub.TextTransparency = 1
visorSub.ZIndex = 441
visorSub.Parent = visorFrame

-- Carte Radio Comm Latérale Non-Bloquante (avec Portrait Robot 3D animé)
local radioCommFrame = Instance.new("Frame")
radioCommFrame.Name = "RadioCommCard"
radioCommFrame.AnchorPoint = Vector2.new(1, 0.5)
radioCommFrame.Size = UDim2.new(0, 404, 0, 108)
radioCommFrame.Position = UDim2.new(1, 430, 0.42, 0)
radioCommFrame.BackgroundColor3 = Color3.fromRGB(12, 14, 28)
radioCommFrame.BackgroundTransparency = 0.06
radioCommFrame.Visible = false
radioCommFrame.ZIndex = 460
radioCommFrame.Parent = cinematicGui
applyComicStyle(radioCommFrame, 12, 2.5, Color3.fromRGB(0, 220, 255))

local radioAccentBar = Instance.new("Frame")
radioAccentBar.Name = "AccentBar"
radioAccentBar.Size = UDim2.new(0, 5, 1, -14)
radioAccentBar.Position = UDim2.new(0, 6, 0, 7)
radioAccentBar.BackgroundColor3 = Color3.fromRGB(0, 220, 255)
radioAccentBar.BorderSizePixel = 0
radioAccentBar.ZIndex = 461
radioAccentBar.Parent = radioCommFrame
local radioAccentCorner = Instance.new("UICorner")
radioAccentCorner.CornerRadius = UDim.new(0, 4)
radioAccentCorner.Parent = radioAccentBar

local radioPortraitVp = Instance.new("ViewportFrame")
radioPortraitVp.Name = "RobotPortrait"
radioPortraitVp.AnchorPoint = Vector2.new(0, 0.5)
radioPortraitVp.Size = UDim2.new(0, 80, 0, 82)
radioPortraitVp.Position = UDim2.new(0, 16, 0.5, 0)
radioPortraitVp.BackgroundColor3 = Color3.fromRGB(16, 22, 44)
radioPortraitVp.BackgroundTransparency = 0.05
radioPortraitVp.Ambient = Color3.fromRGB(190, 210, 245)
radioPortraitVp.LightColor = Color3.fromRGB(255, 255, 255)
radioPortraitVp.LightDirection = Vector3.new(-0.5, -0.8, 0.6)
radioPortraitVp.ZIndex = 462
radioPortraitVp.Parent = radioCommFrame
applyComicStyle(radioPortraitVp, 10, 2, Color3.fromRGB(0, 220, 255))

local vpCam = Instance.new("Camera")
vpCam.FieldOfView = 42
vpCam.CFrame = CFrame.lookAt(Vector3.new(0.75, 0.25, -3.55), Vector3.new(0, 0.10, 0))
vpCam.Parent = radioPortraitVp
radioPortraitVp.CurrentCamera = vpCam

local vpDroneModel = Instance.new("Model")
vpDroneModel.Name = "ARCHIVE_Portrait"
vpDroneModel.Parent = radioPortraitVp

local vpCore = Instance.new("Part")
vpCore.Shape = Enum.PartType.Ball
vpCore.Size = Vector3.new(2.2, 2.2, 2.2)
vpCore.Material = Enum.Material.SmoothPlastic
vpCore.Color = Color3.fromRGB(220, 230, 255)
vpCore.Parent = vpDroneModel

local vpVisor = Instance.new("Part")
vpVisor.Shape = Enum.PartType.Cylinder
vpVisor.Size = Vector3.new(0.35, 1.45, 1.45)
vpVisor.Material = Enum.Material.Glass
vpVisor.Color = Color3.fromRGB(10, 14, 24)
vpVisor.Parent = vpDroneModel

local vpLeftEye = Instance.new("Part")
vpLeftEye.Shape = Enum.PartType.Block
vpLeftEye.Size = Vector3.new(0.22, 0.42, 0.12)
vpLeftEye.Material = Enum.Material.Neon
vpLeftEye.Color = Color3.fromRGB(0, 230, 255)
vpLeftEye.Parent = vpDroneModel

local vpRightEye = Instance.new("Part")
vpRightEye.Shape = Enum.PartType.Block
vpRightEye.Size = Vector3.new(0.22, 0.42, 0.12)
vpRightEye.Material = Enum.Material.Neon
vpRightEye.Color = Color3.fromRGB(0, 230, 255)
vpRightEye.Parent = vpDroneModel

local vpAntenna = Instance.new("Part")
vpAntenna.Shape = Enum.PartType.Cylinder
vpAntenna.Size = Vector3.new(0.68, 0.1, 0.1)
vpAntenna.Material = Enum.Material.Metal
vpAntenna.Color = Color3.fromRGB(180, 195, 220)
vpAntenna.Parent = vpDroneModel

local vpAntennaTip = Instance.new("Part")
vpAntennaTip.Shape = Enum.PartType.Ball
vpAntennaTip.Size = Vector3.new(0.24, 0.24, 0.24)
vpAntennaTip.Material = Enum.Material.Neon
vpAntennaTip.Color = Color3.fromRGB(0, 230, 255)
vpAntennaTip.Parent = vpDroneModel

local vpLeftPod = Instance.new("Part")
vpLeftPod.Shape = Enum.PartType.Block
vpLeftPod.Size = Vector3.new(0.30, 0.84, 0.60)
vpLeftPod.Material = Enum.Material.Metal
vpLeftPod.Color = Color3.fromRGB(48, 56, 82)
vpLeftPod.Parent = vpDroneModel

local vpRightPod = Instance.new("Part")
vpRightPod.Shape = Enum.PartType.Block
vpRightPod.Size = Vector3.new(0.30, 0.84, 0.60)
vpRightPod.Material = Enum.Material.Metal
vpRightPod.Color = Color3.fromRGB(48, 56, 82)
vpRightPod.Parent = vpDroneModel

local radioSpeakerLabel = Instance.new("TextLabel")
radioSpeakerLabel.Name = "RadioSpeaker"
radioSpeakerLabel.Size = UDim2.new(1, -116, 0, 18)
radioSpeakerLabel.Position = UDim2.new(0, 106, 0, 8)
radioSpeakerLabel.BackgroundTransparency = 1
radioSpeakerLabel.Font = Enum.Font.Code
radioSpeakerLabel.Text = "📡 A.R.C.H.I.V.E."
radioSpeakerLabel.TextColor3 = Color3.fromRGB(0, 220, 255)
radioSpeakerLabel.TextSize = 11
radioSpeakerLabel.TextXAlignment = Enum.TextXAlignment.Left
radioSpeakerLabel.TextTruncate = Enum.TextTruncate.AtEnd
radioSpeakerLabel.ZIndex = 461
radioSpeakerLabel.Parent = radioCommFrame

local radioTitleLabel = Instance.new("TextLabel")
radioTitleLabel.Name = "RadioTitle"
radioTitleLabel.Size = UDim2.new(1, -116, 0, 20)
radioTitleLabel.Position = UDim2.new(0, 106, 0, 27)
radioTitleLabel.BackgroundTransparency = 1
radioTitleLabel.Font = Enum.Font.Bangers
radioTitleLabel.Text = "Transmission"
radioTitleLabel.TextColor3 = Color3.fromRGB(255, 220, 90)
radioTitleLabel.TextSize = 14
radioTitleLabel.TextXAlignment = Enum.TextXAlignment.Left
radioTitleLabel.TextTruncate = Enum.TextTruncate.AtEnd
radioTitleLabel.ZIndex = 461
radioTitleLabel.Parent = radioCommFrame

local radioMsgLabel = Instance.new("TextLabel")
radioMsgLabel.Name = "RadioMessage"
radioMsgLabel.Size = UDim2.new(1, -116, 0, 50)
radioMsgLabel.Position = UDim2.new(0, 106, 0, 49)
radioMsgLabel.BackgroundTransparency = 1
radioMsgLabel.Font = Enum.Font.Gotham
radioMsgLabel.Text = ""
radioMsgLabel.TextColor3 = Color3.fromRGB(235, 240, 255)
radioMsgLabel.TextSize = 12
radioMsgLabel.TextWrapped = true
radioMsgLabel.TextXAlignment = Enum.TextXAlignment.Left
radioMsgLabel.TextYAlignment = Enum.TextYAlignment.Top
radioMsgLabel.ZIndex = 461
radioMsgLabel.Parent = radioCommFrame

-- Overlay invisible plein écran pour cliquer n'importe où afin d'avancer le dialogue
local advanceOverlay = Instance.new("TextButton")
advanceOverlay.Name = "AdvanceOverlay"
advanceOverlay.Size = UDim2.new(1, 0, 1, 0)
advanceOverlay.Position = UDim2.new(0, 0, 0, 0)
advanceOverlay.BackgroundTransparency = 1
advanceOverlay.Text = ""
advanceOverlay.Visible = false
advanceOverlay.ZIndex = 499
advanceOverlay.Parent = cinematicGui

-- Boîte de Dialogue HD (Centrée en bas)
local dialogueContainer = Instance.new("TextButton")
dialogueContainer.Name = "DialogueContainer"
dialogueContainer.AnchorPoint = Vector2.new(0.5, 1)
dialogueContainer.Size = UDim2.new(0.78, 0, 0, 165)
dialogueContainer.Position = UDim2.new(0.5, 0, 0.86, 0)
dialogueContainer.BackgroundColor3 = Color3.fromRGB(12, 10, 24)
dialogueContainer.BackgroundTransparency = 0.08
dialogueContainer.AutoButtonColor = false
dialogueContainer.Text = ""
dialogueContainer.Visible = false
dialogueContainer.ZIndex = 505
dialogueContainer.Parent = cinematicGui
applyComicStyle(dialogueContainer, 14, 3, Color3.fromRGB(0, 220, 255))

local dConstraint = Instance.new("UISizeConstraint", dialogueContainer)
dConstraint.MaxSize = Vector2.new(1040, 185)
dConstraint.MinSize = Vector2.new(300, 130)

CosmicUIJuice.OnViewportChanged(function()
	local logicalVp = CosmicUIJuice.GetLogicalViewport(cinematicGui)
	local clampedW = math.max(260, math.min(520, math.floor(logicalVp.X - 28)))
	dConstraint.MinSize = Vector2.new(clampedW, 130)
end)

-- Badge d'émotion animé
local emotionBadge = Instance.new("TextLabel")
emotionBadge.Name = "EmotionBadge"
emotionBadge.Size = UDim2.new(0, 118, 0, 22)
emotionBadge.Position = UDim2.new(0, 18, 0, 11)
emotionBadge.BackgroundColor3 = Color3.fromRGB(0, 120, 180)
emotionBadge.Font = Enum.Font.Bangers
emotionBadge.Text = "💠 SALUTATION"
emotionBadge.TextColor3 = Color3.fromRGB(255, 255, 255)
emotionBadge.TextSize = 11
emotionBadge.ZIndex = 507
emotionBadge.Parent = dialogueContainer
applyComicStyle(emotionBadge, 6, 1.5, Color3.fromRGB(0, 230, 255))
CosmicUIJuice.ApplyResponsiveText(emotionBadge, 9, 13)

-- Header Nom du Robot & Sous-titre
local speakerName = Instance.new("TextLabel")
speakerName.Name = "SpeakerName"
speakerName.Size = UDim2.new(0, 180, 0, 26)
speakerName.Position = UDim2.new(0, 144, 0, 9)
speakerName.BackgroundTransparency = 1
speakerName.Font = Enum.Font.Bangers
speakerName.Text = "A.R.C.H.I.V.E."
speakerName.TextColor3 = Color3.fromRGB(255, 215, 0)
speakerName.TextSize = 23
speakerName.TextXAlignment = Enum.TextXAlignment.Left
speakerName.ZIndex = 506
speakerName.Parent = dialogueContainer
CosmicUIJuice.ApplyResponsiveText(speakerName, 14, 23)

local speakerSubtitle = Instance.new("TextLabel")
speakerSubtitle.Name = "SpeakerSubtitle"
speakerSubtitle.Size = UDim2.new(1, -420, 0, 18)
speakerSubtitle.Position = UDim2.new(0, 330, 0, 14)
speakerSubtitle.BackgroundTransparency = 1
speakerSubtitle.Font = Enum.Font.SourceSansItalic
speakerSubtitle.Text = "« Intelligence Artificielle Stationnaire »"
speakerSubtitle.TextColor3 = Color3.fromRGB(0, 220, 255)
speakerSubtitle.TextSize = 14
speakerSubtitle.TextXAlignment = Enum.TextXAlignment.Left
speakerSubtitle.TextTruncate = Enum.TextTruncate.AtEnd
speakerSubtitle.ZIndex = 506
speakerSubtitle.Parent = dialogueContainer
CosmicUIJuice.ApplyResponsiveText(speakerSubtitle, 10, 14)

-- Compteur d'étape (ex: "1 / 2")
local stepCounter = Instance.new("TextLabel")
stepCounter.Name = "StepCounter"
stepCounter.Size = UDim2.new(0, 72, 0, 20)
stepCounter.Position = UDim2.new(1, -88, 0, 12)
stepCounter.BackgroundTransparency = 1
stepCounter.Font = Enum.Font.Code
stepCounter.Text = "1 / 1"
stepCounter.TextColor3 = Color3.fromRGB(160, 210, 255)
stepCounter.TextSize = 13
stepCounter.TextXAlignment = Enum.TextXAlignment.Right
stepCounter.ZIndex = 506
stepCounter.Parent = dialogueContainer

-- Ligne de séparation
local divider = Instance.new("Frame")
divider.Size = UDim2.new(1, -36, 0, 2)
divider.Position = UDim2.new(0, 18, 0, 38)
divider.BackgroundColor3 = Color3.fromRGB(60, 50, 90)
divider.BorderSizePixel = 0
divider.ZIndex = 506
divider.Parent = dialogueContainer

-- Texte du Dialogue (Machine à Écrire)
local dialogueText = Instance.new("TextLabel")
dialogueText.Name = "DialogueText"
dialogueText.Size = UDim2.new(1, -36, 0, 92)
dialogueText.Position = UDim2.new(0, 18, 0, 46)
dialogueText.BackgroundTransparency = 1
dialogueText.Font = Enum.Font.GothamMedium
dialogueText.Text = ""
dialogueText.TextColor3 = Color3.fromRGB(240, 240, 255)
dialogueText.TextSize = 16
dialogueText.TextWrapped = true
dialogueText.TextXAlignment = Enum.TextXAlignment.Left
dialogueText.TextYAlignment = Enum.TextYAlignment.Top
dialogueText.ZIndex = 506
dialogueText.Parent = dialogueContainer

local PROMPT_TYPING_TEXT = CosmicUIJuice.IsTouchDevice() and "▼ Appuyer pour accélérer..." or "▼ Cliquer / [Espace]..."
local PROMPT_CONTINUE_TEXT = CosmicUIJuice.IsTouchDevice() and "▼ Continuer [Appuyer]" or "▼ Continuer [Clic / Espace]"

-- Invite "Cliquer / Espace pour continuer"
local clickPrompt = Instance.new("TextLabel")
clickPrompt.Name = "ClickPrompt"
clickPrompt.Size = UDim2.new(0, 220, 0, 20)
clickPrompt.Position = UDim2.new(1, -234, 1, -24)
clickPrompt.BackgroundTransparency = 1
clickPrompt.Font = Enum.Font.Bangers
clickPrompt.Text = PROMPT_TYPING_TEXT
clickPrompt.TextColor3 = Color3.fromRGB(160, 185, 220)
clickPrompt.TextSize = 12
clickPrompt.TextXAlignment = Enum.TextXAlignment.Right
clickPrompt.ZIndex = 506
clickPrompt.Parent = dialogueContainer

-- Conteneur des Choix de Dialogue (Empilés à droite au-dessus de la boîte de dialogue)
local choicesContainer = Instance.new("Frame")
choicesContainer.Name = "ChoicesContainer"
choicesContainer.AnchorPoint = Vector2.new(1, 1)
choicesContainer.Size = UDim2.new(0, 340, 0, 120)
choicesContainer.Position = UDim2.new(1, 0, 0, -12)
choicesContainer.BackgroundTransparency = 1
choicesContainer.ZIndex = 510
choicesContainer.Parent = dialogueContainer

local choicesLayout = Instance.new("UIListLayout")
choicesLayout.FillDirection = Enum.FillDirection.Vertical
choicesLayout.HorizontalAlignment = Enum.HorizontalAlignment.Right
choicesLayout.VerticalAlignment = Enum.VerticalAlignment.Bottom
choicesLayout.Padding = UDim.new(0, 8)
choicesLayout.Parent = choicesContainer

--------------------------------------------------------------------------------
-- 3. BANNIÈRE D'ANNONCE DE QUÊTE (HAUT DU HUD)
--------------------------------------------------------------------------------

local questBanner = Instance.new("Frame")
questBanner.Name = "QuestAnnouncementBanner"
questBanner.AnchorPoint = Vector2.new(0.5, 0)
questBanner.Size = UDim2.new(0, 460, 0, 64)
questBanner.Position = UDim2.new(0.5, 0, 0, -90)
questBanner.BackgroundColor3 = Color3.fromRGB(18, 12, 32)
questBanner.ZIndex = 450
questBanner.Parent = cinematicGui
applyComicStyle(questBanner, 10, 3, Color3.fromRGB(255, 215, 0))

local bannerHeader = Instance.new("TextLabel")
bannerHeader.Size = UDim2.new(1, 0, 0, 22)
bannerHeader.Position = UDim2.new(0, 0, 0, 8)
bannerHeader.BackgroundTransparency = 1
bannerHeader.Font = Enum.Font.Bangers
bannerHeader.Text = "✨ NOUVELLE QUÊTE D'HISTOIRE"
bannerHeader.TextColor3 = Color3.fromRGB(255, 215, 0)
bannerHeader.TextSize = 16
bannerHeader.ZIndex = 451
bannerHeader.Parent = questBanner

local bannerDesc = Instance.new("TextLabel")
bannerDesc.Size = UDim2.new(1, -20, 0, 24)
bannerDesc.Position = UDim2.new(0, 10, 0, 30)
bannerDesc.BackgroundTransparency = 1
bannerDesc.Font = Enum.Font.Bangers
bannerDesc.Text = "Titre de la quête"
bannerDesc.TextColor3 = Color3.fromRGB(255, 255, 255)
bannerDesc.TextSize = 13
bannerDesc.TextTruncate = Enum.TextTruncate.AtEnd
bannerDesc.ZIndex = 451
bannerDesc.Parent = questBanner

--------------------------------------------------------------------------------
-- 4. LOGIQUE D'ANIMATION IDLE DU DRONE & ÉMOTIONS
--------------------------------------------------------------------------------

local isCinematicActive = false
local isColdBootCameraOverride = false
local currentEmotion = "Greeting" -- "Greeting", "Explain", "Excited", "Warning", "Proud"
local currentCameraFocus = "Robot"
local targetDronePosition = HOME_POSITION
local activeWorldHighlight: Highlight? = nil
local cameraDriftOrigin: CFrame? = nil
local cameraDriftStartAt = 0
local isTypewritingFlag = false

local function clearWorldHighlight()
	if activeWorldHighlight then
		activeWorldHighlight:Destroy()
		activeWorldHighlight = nil
	end
end

local function highlightWorldObject(inst: Instance?, color: Color3?)
	clearWorldHighlight()
	if not inst then return end
	local hl = Instance.new("Highlight")
	hl.Name = "TutorialWorldHighlight"
	hl.FillColor = color or Color3.fromRGB(0, 220, 255)
	hl.FillTransparency = 0.65
	hl.OutlineColor = Color3.fromRGB(255, 215, 0)
	hl.OutlineTransparency = 0.0
	hl.Adornee = inst
	hl.Parent = inst
	activeWorldHighlight = hl
end

local EMOTION_META: { [string]: { Label: string, Color: Color3 } } = {
	Greeting = { Label = "💠 SALUTATION", Color = Color3.fromRGB(0, 220, 255) },
	Explain = { Label = "📡 ANALYSE", Color = Color3.fromRGB(80, 180, 255) },
	Excited = { Label = "⚡ EXALTATION", Color = Color3.fromRGB(255, 215, 0) },
	Warning = { Label = "⚠️ ALERTE", Color = Color3.fromRGB(255, 65, 65) },
	Proud = { Label = "🌟 FIERTÉ", Color = Color3.fromRGB(0, 255, 145) },
}

local function setDroneEmotion(emotion: string)
	currentEmotion = emotion
	local meta = EMOTION_META[emotion] or EMOTION_META.Greeting
	local col = meta.Color
	droneLight.Color = col
	scanBeam.Color = col
	leftEye.Color = col
	rightEye.Color = col
	antennaTip.Color = col
	for i, node in ipairs(orbitNodes) do
		if i % 2 == 0 then
			node.Color = col
		end
	end

	emotionBadge.Text = meta.Label
	emotionBadge.BackgroundColor3 = Color3.new(col.R * 0.35, col.G * 0.35, col.B * 0.35)
	local bStroke = emotionBadge:FindFirstChildOfClass("UIStroke")
	if bStroke then
		bStroke.Color = col
	end
	emotionBadge.Size = UDim2.new(0, 126, 0, 25)
	TweenService:Create(emotionBadge, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
		Size = UDim2.new(0, 118, 0, 22),
	}):Play()
end

-- Boucle RenderStepped : Flottaison, faisceau holographique, nœuds orbitaux et drift caméra cinématique
RunService.RenderStepped:Connect(function(dt: number)
	local t = tick()

	-- Flottaison douce
	local bobOffset = math.sin(t * 2.5) * 0.35
	if currentEmotion == "Excited" then
		bobOffset = math.sin(t * 6.0) * 0.55 -- Sauts rapides
	end

	-- Interpolation de position vers la cible (repos ou vol cinématique)
	local curPos = droneCore.Position
	local desiredPos = targetDronePosition + Vector3.new(0, bobOffset, 0)
	local newPos = curPos:Lerp(desiredPos, math.clamp(dt * 8, 0, 1))

	-- Direction de regard : vers le joueur si proche ou face au centre
	local lookTarget = HOME_POSITION - Vector3.new(0, 0, 10)
	local char = LocalPlayer.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if hrp then
		lookTarget = hrp.Position
	end
	local forward = (lookTarget - newPos)
	forward = Vector3.new(forward.X, 0, forward.Z).Unit
	if forward.Magnitude < 0.1 then forward = Vector3.new(0, 0, -1) end

	local coreCFrame = CFrame.lookAt(newPos, newPos + forward)
	droneCore.CFrame = coreCFrame

	-- Mise à jour des éléments procéduraux (visière, yeux, antenne, pods, nœuds orbitaux, faisceau)
	visor.CFrame = coreCFrame * CFrame.new(0, 0.05, -0.95) * CFrame.Angles(0, math.rad(90), 0)
	local blinkScale = (math.sin(t * 1.4) > 0.96) and 0.15 or 1.0
	local eyeH = (currentEmotion == "Excited" and 0.52 or 0.42) * blinkScale
	leftEye.Size = Vector3.new(0.22, eyeH, 0.12)
	rightEye.Size = Vector3.new(0.22, eyeH, 0.12)
	leftEye.CFrame = coreCFrame * CFrame.new(-0.34, 0.08, -1.12)
	rightEye.CFrame = coreCFrame * CFrame.new(0.34, 0.08, -1.12)
	antenna.CFrame = coreCFrame * CFrame.new(0, 1.38, 0) * CFrame.Angles(0, 0, math.rad(90))
	antennaTip.CFrame = coreCFrame * CFrame.new(0, 1.82, 0)
	local podBob = math.sin(t * 3.2) * 0.08
	leftPod.CFrame = coreCFrame * CFrame.new(-1.32, podBob, 0.05) * CFrame.Angles(0, 0, math.rad(8))
	rightPod.CFrame = coreCFrame * CFrame.new(1.32, -podBob, 0.05) * CFrame.Angles(0, 0, math.rad(-8))
	for i, node in ipairs(orbitNodes) do
		local ang = t * 1.8 + (i - 1) * (math.pi / 2)
		node.CFrame = coreCFrame * CFrame.new(math.cos(ang) * 1.65, math.sin(ang * 2) * 0.25, math.sin(ang) * 1.65)
	end

	-- Faisceau holographique animé lorsque A.R.C.H.I.V.E. parle ou est en cinématique
	if isTypewritingFlag or isCinematicActive then
		local pulse = 0.62 + math.sin(t * 9.0) * 0.14
		scanBeam.Transparency = pulse
		scanBeam.CFrame = coreCFrame * CFrame.new(0, -1.65, -0.35) * CFrame.Angles(0, 0, math.rad(90)) * CFrame.Angles(math.sin(t * 2.2) * 0.12, 0, 0)
	else
		scanBeam.Transparency = 1
	end

	-- Animation en direct du portrait 3D dans l'encadré Radio latéral
	if radioCommFrame.Visible then
		local vpBase = CFrame.new(0, math.sin(t * 5.0) * 0.08, 0)
			* CFrame.Angles(math.sin(t * 7.5) * 0.04, math.sin(t * 2.2) * 0.16, 0)
		vpCore.CFrame = vpBase
		vpVisor.CFrame = vpBase * CFrame.new(0, 0.05, -0.88) * CFrame.Angles(0, math.rad(90), 0)
		local vpEyeH = 0.36 + math.abs(math.sin(t * 10.0)) * 0.18
		vpLeftEye.Size = Vector3.new(0.22, vpEyeH, 0.12)
		vpRightEye.Size = Vector3.new(0.22, vpEyeH, 0.12)
		vpLeftEye.CFrame = vpBase * CFrame.new(-0.31, 0.08, -1.03)
		vpRightEye.CFrame = vpBase * CFrame.new(0.31, 0.08, -1.03)
		vpAntenna.CFrame = vpBase * CFrame.new(0, 1.28, 0) * CFrame.Angles(0, 0, math.rad(90))
		vpAntennaTip.CFrame = vpBase * CFrame.new(0, 1.66, 0)
		local vpPodBob = math.sin(t * 3.8) * 0.07
		vpLeftPod.CFrame = vpBase * CFrame.new(-1.22, vpPodBob, 0.04) * CFrame.Angles(0, 0, math.rad(8))
		vpRightPod.CFrame = vpBase * CFrame.new(1.22, -vpPodBob, 0.04) * CFrame.Angles(0, 0, math.rad(-8))
	end

	-- Verrouillage, cadrage et léger mouvement dolly/orbite continu sur chaque plan cinématique
	if isCinematicActive and not isColdBootCameraOverride then
		local cam = Workspace.CurrentCamera
		if cam then
			if cam.CameraType ~= Enum.CameraType.Scriptable then
				cam.CameraType = Enum.CameraType.Scriptable
			end
			if currentCameraFocus == "Robot" then
				local orbitDrift = math.sin(t * 0.75) * 0.45
				local vertDrift = math.cos(t * 0.6) * 0.14
				local camPos = newPos + (forward * 3.2) + (coreCFrame.RightVector * (1.15 + orbitDrift)) + Vector3.new(0, 0.55 + vertDrift, 0)
				cam.CFrame = cam.CFrame:Lerp(CFrame.lookAt(camPos, newPos + Vector3.new(0, 0.15, 0)), math.clamp(dt * 8, 0, 1))
			elseif cameraDriftOrigin then
				local elapsed = t - cameraDriftStartAt
				if elapsed > 0.95 then
					local driftX = math.sin(elapsed * 0.45) * 0.85
					local driftY = math.cos(elapsed * 0.35) * 0.3
					local driftZ = math.sin(elapsed * 0.25) * 0.45
					local drifted = cameraDriftOrigin * CFrame.new(driftX, driftY, driftZ)
					cam.CFrame = cam.CFrame:Lerp(drifted, math.clamp(dt * 4, 0, 1))
				end
			end
		end
	end
end)

--------------------------------------------------------------------------------
-- 5. MACHINE À ÉCRIRE & CONTRÔLE DE CAMÉRA CINÉMATIQUE
--------------------------------------------------------------------------------

local currentTypewriterThread: thread? = nil
local isTextTyping = false
local currentFullText = ""
local currentOnDoneCallback: (() -> ())? = nil
local advanceSignal = Instance.new("BindableEvent")
local isSkipped = false

local function typewriteText(label: TextLabel, fullText: string, onDone: () -> ())
	if currentTypewriterThread then
		task.cancel(currentTypewriterThread)
		currentTypewriterThread = nil
	end

	currentFullText = fullText
	currentOnDoneCallback = onDone
	label.Text = ""
	isTextTyping = true
	isTypewritingFlag = true
	clickPrompt.Text = PROMPT_TYPING_TEXT

	currentTypewriterThread = task.spawn(function()
		local len = utf8.len(fullText) or #fullText
		for i = 1, len do
			if not isTextTyping then break end
			local byteStart = utf8.offset(fullText, i) or i
			local byteEnd = utf8.offset(fullText, i + 1)
			local ch = byteEnd and string.sub(fullText, byteStart, byteEnd - 1) or string.sub(fullText, byteStart)
			label.Text = byteEnd and string.sub(fullText, 1, byteEnd - 1) or fullText
			if i % 5 == 1 and ch:match("%w") then
				CosmicSoundService.PlayRobotBlip()
			end
			task.wait(0.022)
		end
		label.Text = fullText
		isTextTyping = false
		isTypewritingFlag = false
		currentTypewriterThread = nil
		clickPrompt.Text = PROMPT_CONTINUE_TEXT
		local cb = currentOnDoneCallback
		currentOnDoneCallback = nil
		if cb then cb() end
	end)
end

local function fastForwardTypewriter()
	if isTextTyping then
		isTextTyping = false
		isTypewritingFlag = false
		if currentTypewriterThread then
			task.cancel(currentTypewriterThread)
			currentTypewriterThread = nil
		end
		dialogueText.Text = currentFullText
		clickPrompt.Text = PROMPT_CONTINUE_TEXT
		local cb = currentOnDoneCallback
		currentOnDoneCallback = nil
		if cb then cb() end
	else
		advanceSignal:Fire()
	end
end

dialogueContainer.MouseButton1Click:Connect(fastForwardTypewriter)
advanceOverlay.MouseButton1Click:Connect(fastForwardTypewriter)

UserInputService.InputBegan:Connect(function(input: InputObject, gameProcessedEvent: boolean)
	if gameProcessedEvent then return end
	if input.KeyCode == Enum.KeyCode.Space and isCinematicActive and dialogueContainer.Visible then
		fastForwardTypewriter()
	end
end)

-- Définition des points de focus caméra cinématique, FOV & DepthOfField
local activeCameraTween: Tween? = nil
local activeFovTween: Tween? = nil
local activeDofEffect: DepthOfFieldEffect? = nil
local activeColdBootThread: thread? = nil
local activeColdBootTweens: { Tween } = {}

local function enableCinematicDOF()
	if activeDofEffect and activeDofEffect.Parent then return end
	local dof = Instance.new("DepthOfFieldEffect")
	dof.Name = "CinematicDialogueDOF"
	dof.FarIntensity = 0.25
	dof.NearIntensity = 0.08
	dof.FocusDistance = 14
	dof.InFocusRadius = 20
	dof.Parent = Lighting
	activeDofEffect = dof
end

local function disableCinematicDOF()
	if activeDofEffect then
		activeDofEffect:Destroy()
		activeDofEffect = nil
	end
	local stray = Lighting:FindFirstChild("CinematicDialogueDOF")
	if stray then
		stray:Destroy()
	end
end

local function setCameraFOV(targetFov: number, duration: number?)
	local cam = Workspace.CurrentCamera
	if not cam then return end
	if activeFovTween then
		activeFovTween:Cancel()
		activeFovTween = nil
	end
	local tw = TweenService:Create(cam, TweenInfo.new(duration or 0.9, Enum.EasingStyle.Cubic, Enum.EasingDirection.Out), {
		FieldOfView = targetFov,
	})
	activeFovTween = tw
	tw:Play()
end

local function restorePlayerCamera()
	if activeCameraTween then
		activeCameraTween:Cancel()
		activeCameraTween = nil
	end
	if activeFovTween then
		activeFovTween:Cancel()
		activeFovTween = nil
	end
	cameraDriftOrigin = nil
	isColdBootCameraOverride = false
	disableCinematicDOF()
	local cam = Workspace.CurrentCamera
	if cam then
		cam.FieldOfView = 70
		cam.CameraType = Enum.CameraType.Custom
		local char = LocalPlayer.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if hum then
			cam.CameraSubject = hum
		end
	end
end

local function tweenCameraTo(targetCFrame: CFrame)
	local cam = Workspace.CurrentCamera
	if not cam then return end
	if activeCameraTween then
		activeCameraTween:Cancel()
		activeCameraTween = nil
	end
	cameraDriftOrigin = targetCFrame
	cameraDriftStartAt = tick()
	local tw = TweenService:Create(cam, TweenInfo.new(1.0, Enum.EasingStyle.Cubic, Enum.EasingDirection.Out), {
		CFrame = targetCFrame,
	})
	activeCameraTween = tw
	tw:Play()
end

local function setCameraFocus(focusType: string?)
	currentCameraFocus = focusType or "Robot"
	cameraDriftOrigin = nil
	local char = LocalPlayer.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?

	local plotName = (LocalPlayer:GetAttribute("PlotName") :: string?) or "CosmicStation"
	local plotOffset = (LocalPlayer:GetAttribute("PlotOffset") :: Vector3?) or Vector3.zero
	local station = Workspace:FindFirstChild(plotName) or Workspace:FindFirstChild("CosmicStation")
	local pBase = station and station:FindFirstChild("PlotBase") :: BasePart?
	local sCF = pBase and pBase.CFrame or CFrame.new(plotOffset)

	if currentCameraFocus == "Robot" then
		clearWorldHighlight()
		if activeCameraTween then
			activeCameraTween:Cancel()
			activeCameraTween = nil
		end
		setCameraFOV(56, 0.85)
		if hrp then
			targetDronePosition = hrp.Position + (hrp.CFrame.LookVector * 5.0) + Vector3.new(0, 1.2, 0)
		else
			targetDronePosition = HOME_POSITION
		end
		if (droneCore.Position - targetDronePosition).Magnitude > 16 then
			droneCore.Position = targetDronePosition
		end
	elseif currentCameraFocus == "Crusher" then
		setCameraFOV(56, 0.9)
		local crushers = station and station:FindFirstChild("Crushers")
		local bay1 = crushers and crushers:FindFirstChild("CrusherBay_1")
		local pit = bay1 and bay1:FindFirstChild("CrusherPit") :: BasePart?
		clearWorldHighlight()
		if pit then
			local camPos = pit.Position + Vector3.new(12, 6.5, 13)
			tweenCameraTo(CFrame.lookAt(camPos, pit.Position + Vector3.new(0, 2.5, 0)))
		else
			tweenCameraTo(CFrame.lookAt((sCF * CFrame.new(12, 8.5, 16)).Position, (sCF * CFrame.new(0, 2.5, -6)).Position))
		end
	elseif currentCameraFocus == "OverclockConsole" then
		setCameraFOV(56, 0.9)
		local console = station and station:FindFirstChild("OverclockConsole")
		local screen = console and (console:FindFirstChild("ConsoleScreen") or console:FindFirstChild("ConsoleBase")) :: BasePart?
		if screen then
			highlightWorldObject(console, Color3.fromRGB(255, 200, 0))
			local camPos = screen.Position + Vector3.new(4.2, 2.8, 4.8)
			tweenCameraTo(CFrame.lookAt(camPos, screen.Position))
		else
			clearWorldHighlight()
			tweenCameraTo(CFrame.lookAt((sCF * CFrame.new(6, 5, 10)).Position, (sCF * CFrame.new(0, 2, 0)).Position))
		end
	elseif currentCameraFocus == "FieldCrystal" then
		setCameraFOV(56, 0.9)
		local pickups = station and station:FindFirstChild("FieldPickups")
		local crystal = pickups and pickups:GetChildren()[1] :: BasePart?
		if crystal then
			highlightWorldObject(crystal, Color3.fromRGB(0, 220, 255))
			local camPos = crystal.Position + Vector3.new(3.8, 2.4, 3.8)
			tweenCameraTo(CFrame.lookAt(camPos, crystal.Position))
		else
			clearWorldHighlight()
			tweenCameraTo(CFrame.lookAt((sCF * CFrame.new(0, 12, 18)).Position, (sCF * CFrame.new(0, 1.5, 0)).Position))
		end
	elseif currentCameraFocus == "Pedestals" then
		setCameraFOV(68, 0.9)
		local ped1 = station and station:FindFirstChild("FlexPedestal_1") :: BasePart?
		highlightWorldObject(ped1)
		tweenCameraTo(CFrame.lookAt((sCF * CFrame.new(-8, 6, 12)).Position, (sCF * CFrame.new(-21, 2.5, 4)).Position))
	elseif currentCameraFocus == "LunarCraters" then
		setCameraFOV(68, 1.0)
		clearWorldHighlight()
		local breakables = Workspace:FindFirstChild("LunarBreakables")
		local firstBreakable = breakables and breakables:GetChildren()[1]
		local targetPart = if firstBreakable and firstBreakable:IsA("BasePart")
			then firstBreakable
			elseif firstBreakable and firstBreakable:IsA("Model") then firstBreakable:FindFirstChildWhichIsA("BasePart")
			else nil
		if targetPart then
			highlightWorldObject(firstBreakable, Color3.fromRGB(255, 160, 40))
			tweenCameraTo(CFrame.lookAt(targetPart.Position + Vector3.new(14, 9, 14), targetPart.Position))
		else
			tweenCameraTo(CFrame.lookAt((sCF * CFrame.new(60, 22, 60)).Position, (sCF * CFrame.new(115, 2, 115)).Position))
		end
	elseif currentCameraFocus == "ExpeditionTerminal" then
		setCameraFOV(56, 0.9)
		local kiosk = station and station:FindFirstChild("StationCrateKiosk")
		local targetPart = kiosk and (kiosk:FindFirstChild("ActiveDimensionCrate") or kiosk:FindFirstChildWhichIsA("BasePart")) :: BasePart?
		if targetPart then
			highlightWorldObject(kiosk, Color3.fromRGB(0, 220, 255))
			tweenCameraTo(CFrame.lookAt(targetPart.Position + Vector3.new(6.5, 3.8, 7.5), targetPart.Position))
		else
			clearWorldHighlight()
			tweenCameraTo(CFrame.lookAt((sCF * CFrame.new(-10, 5.5, 12)).Position, (sCF * CFrame.new(0, 2, 0)).Position))
		end
	elseif currentCameraFocus == "DroneSquadron" then
		setCameraFOV(56, 0.9)
		local drone1 = char and char:FindFirstChild("EngineerMiningDrone_1") :: BasePart?
		if drone1 then
			highlightWorldObject(drone1, Color3.fromRGB(0, 255, 180))
			tweenCameraTo(CFrame.lookAt(drone1.Position + Vector3.new(4.5, 2.2, 5.5), drone1.Position))
		elseif hrp then
			clearWorldHighlight()
			tweenCameraTo(CFrame.lookAt(hrp.Position + (hrp.CFrame.LookVector * 6) + Vector3.new(3, 2.8, 0), hrp.Position + Vector3.new(0, 1.5, 0)))
		else
			clearWorldHighlight()
			tweenCameraTo(CFrame.lookAt((sCF * CFrame.new(8, 6, 12)).Position, (sCF * CFrame.new(0, 2.5, 0)).Position))
		end
	elseif currentCameraFocus == "StationOverview" then
		setCameraFOV(68, 1.0)
		clearWorldHighlight()
		tweenCameraTo(CFrame.lookAt((sCF * CFrame.new(0, 19, 28)).Position, (sCF * CFrame.new(0, 2, 0)).Position))
	end
end

--------------------------------------------------------------------------------
-- 6. EXÉCUTION D'UNE SCÈNE CINÉMATIQUE COMPLÈTE
--------------------------------------------------------------------------------

local function clearChoices()
	for _, child in ipairs(choicesContainer:GetChildren()) do
		if child:IsA("GuiObject") and child.Name ~= "UIListLayout" then
			child:Destroy()
		end
	end
end

local function showQuestBanner(title: string, desc: string, isVictory: boolean?)
	bannerHeader.Text = isVictory and "🎉 QUÊTE ACCOMPLIE !" or "✨ NOUVELLE QUÊTE D'HISTOIRE"
	bannerHeader.TextColor3 = isVictory and Color3.fromRGB(0, 255, 160) or Color3.fromRGB(255, 215, 0)
	bannerDesc.Text = string.format("%s — %s", title, desc)

	local stroke = questBanner:FindFirstChildOfClass("UIStroke")
	if stroke then
		stroke.Color = isVictory and Color3.fromRGB(0, 255, 160) or Color3.fromRGB(255, 215, 0)
	end

	questBanner.Position = UDim2.new(0.5, 0, 0, -90)
	TweenService:Create(questBanner, TweenInfo.new(0.6, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
		Position = UDim2.new(0.5, 0, 0, 24)
	}):Play()

	CosmicSoundService.PlayServerAlert()

	task.delay(4.5, function()
		TweenService:Create(questBanner, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
			Position = UDim2.new(0.5, 0, 0, -90)
		}):Play()
	end)
end

local function abortAllCinematics()
	isSkipped = true
	isTextTyping = false
	isTypewritingFlag = false
	currentOnDoneCallback = nil
	if currentTypewriterThread then
		task.cancel(currentTypewriterThread)
		currentTypewriterThread = nil
	end
	if activeColdBootThread then
		task.cancel(activeColdBootThread)
		activeColdBootThread = nil
	end
	for _, tw in ipairs(activeColdBootTweens) do
		pcall(function() tw:Cancel() end)
	end
	table.clear(activeColdBootTweens)

	coldBootOverlay.Visible = false
	coldBootOverlay.BackgroundTransparency = 1
	coldBootLabel.TextTransparency = 1

	clearChoices()
	dialogueContainer.Visible = false
	advanceOverlay.Visible = false
	dronePrompt.Enabled = true

	TweenService:Create(topLetterbox, TweenInfo.new(0.45, Enum.EasingStyle.Quint, Enum.EasingDirection.In), {
		Position = UDim2.new(0, 0, -0.15, 0)
	}):Play()
	TweenService:Create(bottomLetterbox, TweenInfo.new(0.45, Enum.EasingStyle.Quint, Enum.EasingDirection.In), {
		Position = UDim2.new(0, 0, 1.02, 0)
	}):Play()

	clearWorldHighlight()
	restorePlayerCamera()
	targetDronePosition = HOME_POSITION
	setDroneEmotion("Greeting")
	isCinematicActive = false
	LocalPlayer:SetAttribute("IsInCinematic", false)
	advanceSignal:Fire()
	cinematicFinishedEvent:FireServer()
	LocalPlayer:SetAttribute("TutorialHighlightTick", os.clock())
end

local function playCinematicScene(lines: { QuestsLoreConfig.DialogueLine }, onComplete: (() -> ())?, alreadyInCinematic: boolean?)
	if #lines == 0 then
		if alreadyInCinematic then
			abortAllCinematics()
		else
			cinematicFinishedEvent:FireServer()
		end
		if onComplete then onComplete() end
		return
	end
	if not alreadyInCinematic then
		while isCinematicActive do
			task.wait(0.1)
		end
		isCinematicActive = true
		LocalPlayer:SetAttribute("IsInCinematic", true)
		isSkipped = false
		dronePrompt.Enabled = false
		enableCinematicDOF()

		-- 1. Animation d'entrée des bandeaux noirs (Letterbox)
		topLetterbox.Position = UDim2.new(0, 0, -0.15, 0)
		bottomLetterbox.Position = UDim2.new(0, 0, 1.02, 0)
		TweenService:Create(topLetterbox, TweenInfo.new(0.5, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
			Position = UDim2.new(0, 0, 0, 0)
		}):Play()
		TweenService:Create(bottomLetterbox, TweenInfo.new(0.5, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
			Position = UDim2.new(0, 0, 0.87, 0)
		}):Play()

		local cam = Workspace.CurrentCamera
		if cam then
			cam.CameraType = Enum.CameraType.Scriptable
		end
	end

	advanceOverlay.Visible = true
	dialogueContainer.Visible = true
	clearChoices()

	-- Bouton Skip
	local skipConn: RBXScriptConnection? = nil
	skipConn = skipBtn.MouseButton1Click:Connect(function()
		isSkipped = true
		isTextTyping = false
		isTypewritingFlag = false
		currentOnDoneCallback = nil
		if currentTypewriterThread then
			task.cancel(currentTypewriterThread)
			currentTypewriterThread = nil
		end
		advanceSignal:Fire()
	end)

	-- 2. Défilement des répliques
	local totalLines = #lines
	for lineIdx, line in ipairs(lines) do
		if isSkipped then break end

		speakerName.Text = line.Speaker or "A.R.C.H.I.V.E."
		speakerSubtitle.Text = line.Subtitle or "« Intelligence Artificielle Stationnaire »"
		stepCounter.Text = string.format("%d / %d", lineIdx, totalLines)
		setDroneEmotion(line.Emotion or "Explain")
		setCameraFocus(line.CameraFocus or "Robot")
		clearChoices()

		local hasChoices = (line.Choices and #line.Choices > 0)
		local choicesChosen = false

		typewriteText(dialogueText, line.Text, function()
			if hasChoices and not isSkipped then
				clickPrompt.Text = "▲ Choisissez une réponse"
				-- Créer les boutons de choix façon Genshin Impact
				for _, choice in ipairs(line.Choices or {}) do
					local choiceBtn = Instance.new("TextButton")
					choiceBtn.Name = "ChoiceBtn"
					choiceBtn.Size = UDim2.new(0, 310, 0, 38)
					choiceBtn.BackgroundColor3 = Color3.fromRGB(22, 16, 36)
					choiceBtn.Font = Enum.Font.Bangers
					choiceBtn.Text = "  💬 " .. choice.Text
					choiceBtn.TextColor3 = Color3.fromRGB(255, 230, 120)
					choiceBtn.TextSize = 13
					choiceBtn.TextXAlignment = Enum.TextXAlignment.Left
					choiceBtn.ZIndex = 512
					choiceBtn.Parent = choicesContainer
					applyComicStyle(choiceBtn, 8, 2, Color3.fromRGB(255, 200, 0))

					choiceBtn.MouseButton1Click:Connect(function()
						CosmicSoundService.PlayUIClick()
						clearChoices()
						if choice.ReplyText then
							setDroneEmotion(choice.ReplyEmotion or "Proud")
							typewriteText(dialogueText, choice.ReplyText, function()
								choicesChosen = true
							end)
						else
							choicesChosen = true
							advanceSignal:Fire()
						end
					end)
				end
			end
		end)

		-- Attendre le signal pour passer à la réplique suivante
		if not isSkipped then
			if hasChoices then
				-- Attendre le choix du joueur
				while not choicesChosen and not isSkipped do
					advanceSignal.Event:Wait()
				end
				-- Une fois le choix répondu, un clic supplémentaire valide la réplique
				if not isSkipped then
					advanceSignal.Event:Wait()
				end
			else
				advanceSignal.Event:Wait()
			end
		end
	end

	if skipConn then skipConn:Disconnect() end

	-- 3. Sortie de la cinématique
	clearChoices()
	dialogueContainer.Visible = false
	advanceOverlay.Visible = false
	dronePrompt.Enabled = true

	TweenService:Create(topLetterbox, TweenInfo.new(0.5, Enum.EasingStyle.Quint, Enum.EasingDirection.In), {
		Position = UDim2.new(0, 0, -0.15, 0)
	}):Play()
	TweenService:Create(bottomLetterbox, TweenInfo.new(0.5, Enum.EasingStyle.Quint, Enum.EasingDirection.In), {
		Position = UDim2.new(0, 0, 1.02, 0)
	}):Play()

	-- Restauration garantie de la caméra joueur (CameraType, FOV = 70, DOF détruit)
	clearWorldHighlight()
	restorePlayerCamera()
	targetDronePosition = HOME_POSITION
	setDroneEmotion("Greeting")
	isCinematicActive = false
	LocalPlayer:SetAttribute("IsInCinematic", false)
	cinematicFinishedEvent:FireServer()
	LocalPlayer:SetAttribute("TutorialHighlightTick", os.clock())

	if onComplete then
		onComplete()
	end
end

local radioCommGeneration = 0
local function showRadioComm(payload: any)
	if typeof(payload) ~= "table" then return end
	radioCommGeneration += 1
	local myGen = radioCommGeneration

	local accent = typeof(payload.AccentColor) == "Color3" and payload.AccentColor or Color3.fromRGB(0, 220, 255)
	radioSpeakerLabel.Text = "📡 " .. tostring(payload.Speaker or "A.R.C.H.I.V.E.")
	radioSpeakerLabel.TextColor3 = accent
	radioTitleLabel.Text = tostring(payload.Title or "Transmission")
	radioMsgLabel.Text = tostring(payload.Message or "")
	radioAccentBar.BackgroundColor3 = accent
	local rStroke = radioCommFrame:FindFirstChildOfClass("UIStroke")
	if rStroke then
		rStroke.Color = accent
	end
	local vpStroke = radioPortraitVp:FindFirstChildOfClass("UIStroke")
	if vpStroke then
		vpStroke.Color = accent
	end
	vpLeftEye.Color = accent
	vpRightEye.Color = accent
	vpAntennaTip.Color = accent

	radioCommFrame.Visible = true
	radioCommFrame.Position = UDim2.new(1, 430, 0.42, 0)
	TweenService:Create(radioCommFrame, TweenInfo.new(0.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
		Position = UDim2.new(1, -18, 0.42, 0),
	}):Play()

	pcall(function()
		CosmicSoundService.PlayRobotBlip()
	end)

	task.delay(5.2, function()
		if radioCommGeneration ~= myGen then return end
		local outTw = TweenService:Create(radioCommFrame, TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
			Position = UDim2.new(1, 430, 0.42, 0),
		})
		outTw:Play()
		outTw.Completed:Connect(function()
			if radioCommGeneration == myGen then
				radioCommFrame.Visible = false
			end
		end)
	end)
end

local function showReturningVisor(dimId: number)
	local dimLore = QuestsLoreConfig.GetDimensionLore(dimId)
	visorTitle.Text = string.format("STRATUM %02d // PROTOCOLE ACTIF", math.max(1, dimId))
	visorSub.Text = dimLore and string.format("%s — Systèmes synchronisés", dimLore.Title) or "A.R.C.H.I.V.E. // Télémétrie synchronisée"
	local vCol = (dimLore and dimLore.Color) or Color3.fromRGB(0, 220, 255)
	visorTitle.TextColor3 = vCol
	if visorStroke then
		visorStroke.Color = vCol
	end

	visorFrame.Visible = true
	visorFrame.BackgroundTransparency = 1
	visorTitle.TextTransparency = 1
	visorSub.TextTransparency = 1
	if visorStroke then visorStroke.Transparency = 1 end

	TweenService:Create(visorFrame, TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { BackgroundTransparency = 0.18 }):Play()
	TweenService:Create(visorTitle, TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { TextTransparency = 0 }):Play()
	TweenService:Create(visorSub, TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { TextTransparency = 0 }):Play()
	if visorStroke then
		TweenService:Create(visorStroke, TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Transparency = 0 }):Play()
	end

	task.delay(2.0, function()
		TweenService:Create(visorFrame, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { BackgroundTransparency = 1 }):Play()
		TweenService:Create(visorTitle, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { TextTransparency = 1 }):Play()
		local outSub = TweenService:Create(visorSub, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { TextTransparency = 1 })
		outSub:Play()
		if visorStroke then
			TweenService:Create(visorStroke, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Transparency = 1 }):Play()
		end
		outSub.Completed:Connect(function()
			visorFrame.Visible = false
		end)
	end)
end

local function playColdBootSequence(payload: any)
	local loadTimeout = os.clock() + 5
	while LocalPlayer:GetAttribute("IsLoadingScreenActive") == true and os.clock() < loadTimeout do
		task.wait(0.05)
	end

	local firstBoot = typeof(payload) == "table" and payload.FirstBoot == true
	local dimId = typeof(payload) == "table" and (tonumber(payload.Dimension) or 1) or 1
	local storyQuestId = typeof(payload) == "table" and (tonumber(payload.StoryQuestId) or 1) or 1

	if not firstBoot then
		showReturningVisor(dimId)
		return
	end

	while isCinematicActive do
		task.wait(0.1)
	end

	isCinematicActive = true
	isColdBootCameraOverride = false
	LocalPlayer:SetAttribute("IsInCinematic", true)
	isSkipped = false
	dronePrompt.Enabled = false

	local skipConn: RBXScriptConnection? = nil
	local radioFired = false
	local function finishIntroToRadio()
		if radioFired then return end
		radioFired = true
		isSkipped = true
		if skipConn then
			skipConn:Disconnect()
			skipConn = nil
		end
		isColdBootCameraOverride = false
		if coroutine.running() == activeColdBootThread then
			activeColdBootThread = nil
		end
		coldBootOverlay.Visible = false
		abortAllCinematics()

		local char = LocalPlayer.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
		if hrp then
			local finalDronePos = hrp.Position + (hrp.CFrame.LookVector * 5.0) + Vector3.new(0, 1.4, 0)
			droneCore.Position = finalDronePos + Vector3.new(0, 6.0, 0)
			targetDronePosition = finalDronePos
		end
		setDroneEmotion("Excited")

		local qDef = QuestsLoreConfig.GetStoryQuest(storyQuestId)
		showRadioComm({
			Speaker = "A.R.C.H.I.V.E.",
			Title = "⚡ RÉACTEUR EN LIGNE",
			Message = (qDef and qDef.Dialogue) or "20 💎 Cristaux prêts : ouvrez votre 1er Coffre C1 !",
			AccentColor = Color3.fromRGB(0, 235, 255),
		})
		if qDef then
			showQuestBanner(qDef.Title, qDef.RewardDescription, false)
		end
	end

	skipConn = coldBootSkipBtn.MouseButton1Click:Connect(function()
		finishIntroToRadio()
	end)

	activeColdBootThread = task.spawn(function()
		local function typeColdBootMessage(msg: string, typeDuration: number)
			coldBootLabel.Text = ""
			local len = utf8.len(msg) or #msg
			local stepWait = typeDuration / math.max(1, len)
			for i = 1, len do
				if isSkipped then break end
				local byteEnd = utf8.offset(msg, i + 1)
				coldBootLabel.Text = byteEnd and string.sub(msg, 1, byteEnd - 1) or msg
				task.wait(stepWait)
			end
			if not isSkipped then
				coldBootLabel.Text = msg
			end
		end

		-- Réveil cryogénique plein écran fluide (sans bandes noires ni long plan caméra)
		coldBootOverlay.BackgroundColor3 = Color3.fromRGB(6, 8, 18)
		coldBootOverlay.Visible = true
		coldBootOverlay.BackgroundTransparency = 1
		coldBootLabel.TextTransparency = 0
		TweenService:Create(coldBootOverlay, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { BackgroundTransparency = 0.04 }):Play()
		pcall(function()
			CosmicSoundService.PlayBassDrop()
		end)

		local bootMsg = "STATION LUNAIRE-101 // ANNÉE 3042\nSYSTÈME CRYOGÉNIQUE : RÉVEIL D'URGENCE\nPROTOCOLE OUROBOROS : STRATE 1 / 15"
		typeColdBootMessage(bootMsg, 1.2)
		if not isSkipped then
			task.wait(2.6)
		end
		if isSkipped then
			finishIntroToRadio()
			return
		end

		local fadeBg = TweenService:Create(coldBootOverlay, TweenInfo.new(0.65, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { BackgroundTransparency = 1 })
		local fadeTxt = TweenService:Create(coldBootLabel, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { TextTransparency = 1 })
		table.insert(activeColdBootTweens, fadeBg)
		table.insert(activeColdBootTweens, fadeTxt)
		fadeBg:Play()
		fadeTxt:Play()
		task.wait(0.68)
		if not isSkipped then
			coldBootOverlay.Visible = false
		end

		-- Arrivée directe sur la station avec A.R.C.H.I.V.E. et Radio latérale
		finishIntroToRadio()
	end)
end

local function isAnyMenuOpen(): boolean
	return LocalPlayer:GetAttribute("IsDrawerOpen") == true
		or LocalPlayer:GetAttribute("IsQuestsMenuOpen") == true
		or LocalPlayer:GetAttribute("IsCodexOpen") == true
		or LocalPlayer:GetAttribute("IsPlaytimeOpen") == true
end

local function waitForMenusToClose(maxWaitSeconds: number?)
	if not isAnyMenuOpen() then return end
	LocalPlayer:SetAttribute("PendingQuestCinematic", true)
	local timeout = os.clock() + (maxWaitSeconds or 10)
	while isAnyMenuOpen() and os.clock() < timeout do
		task.wait(0.1)
	end
	LocalPlayer:SetAttribute("PendingQuestCinematic", false)
end

--------------------------------------------------------------------------------
-- 7. ÉCOUTEURS D'ÉVÉNEMENTS RÉSEAU (SERVEUR -> CLIENT)
--------------------------------------------------------------------------------

questCinematicEvent.OnClientEvent:Connect(function(action: string, payload: any)
	if action == "ColdBoot" then
		playColdBootSequence(payload)
	elseif action == "RadioComm" then
		showRadioComm(payload)
	elseif action == "PlayIntro" then
		local questId = tonumber(payload) or 1
		local qDef = QuestsLoreConfig.GetStoryQuest(questId)
		if qDef and qDef.CinematicScene then
			waitForMenusToClose(10)
			playCinematicScene(qDef.CinematicScene, function()
				showQuestBanner(qDef.Title, qDef.RewardDescription, false)
			end)
		else
			cinematicFinishedEvent:FireServer()
			if qDef then
				showQuestBanner(qDef.Title, qDef.RewardDescription, false)
			end
		end
	elseif action == "TargetReached" then
		local questId = tonumber(payload) or 1
		local qDef = QuestsLoreConfig.GetStoryQuest(questId)
		if qDef then
			setDroneEmotion("Proud")
			badgeIcon.Text = "🎁"
			badgeIcon.TextColor3 = Color3.fromRGB(0, 255, 160)
			showQuestBanner(qDef.Title, "Objectif terminé ! Réclamez votre récompense 🎁", true)
			if qDef.OutroScene and qDef.OutroScene[1] then
				showRadioComm({
					Speaker = qDef.OutroScene[1].Speaker or "A.R.C.H.I.V.E.",
					Title = qDef.OutroScene[1].Subtitle or ("✅ " .. qDef.Title),
					Message = qDef.OutroScene[1].Text,
					AccentColor = Color3.fromRGB(0, 255, 170),
				})
			end
		end
	elseif action == "QuestClaimed" then
		badgeIcon.Text = "❗"
		badgeIcon.TextColor3 = Color3.fromRGB(255, 215, 0)
		CosmicSoundService.PlayBassDrop()
		if typeof(payload) == "table" and payload.Cash then
			showQuestBanner("RÉCOMPENSES REÇUES", string.format("+$%s Cash • +%d%% Fever", NumberFormatter.Format(payload.Cash), payload.Fever or 0), true)
		end
	elseif action == "DimensionUnlocked" then
		local dimId = tonumber(payload) or 2
		local cinematicLines = QuestsLoreConfig.GetDimensionUnlockCinematic(dimId)
		if cinematicLines then
			waitForMenusToClose()
			CosmicSoundService.PlayBassDrop()
			playCinematicScene(cinematicLines, function()
				local dimLore = QuestsLoreConfig.GetDimensionLore(dimId)
				local title = dimLore and dimLore.Title or ("Dimension " .. dimId)
				showQuestBanner("NOUVELLE STRATE DIMENSIONNELLE", title, true)
			end)
		end
	end
end)

-- Interaction avec le ProximityPrompt du drone sur la station
dronePrompt.Triggered:Connect(function()
	CosmicSoundService.PlayUIClick()
	requestQuestDialogueFunction:InvokeServer()
end)

LocalPlayer.CharacterAdded:Connect(function()
	abortAllCinematics()
	LocalPlayer:SetAttribute("IsInCinematic", false)
	LocalPlayer:SetAttribute("PendingQuestCinematic", false)
	local cam = Workspace.CurrentCamera
	if cam then
		cam.CameraType = Enum.CameraType.Custom
	end
end)

print(">>> [CinematicDialogueController] Compagnon 3D A.R.C.H.I.V.E. et Cinématiques Genshin prêts ! <<<")
