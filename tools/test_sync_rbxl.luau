local roblox = require("@lune/roblox")
local fs = require("@lune/fs")

local CFrame = roblox.CFrame
local Vector2 = roblox.Vector2
local Vector3 = roblox.Vector3
local Color3 = roblox.Color3
local UDim2 = roblox.UDim2
local Enum = roblox.Enum
local Font = roblox.Font
local Instance = roblox.Instance

print("Reading Place1.rbxl...")
local fileBytes = fs.readFile("Place1.rbxl")
local game = roblox.deserializePlace(fileBytes)

local repStorage = game:GetService("ReplicatedStorage")
local replicatedFirst = game:GetService("ReplicatedFirst")
local sss = game:GetService("ServerScriptService")
local serverStorage = game:GetService("ServerStorage")
local httpService = game:GetService("HttpService")
httpService.HttpEnabled = false
local playersService = game:GetService("Players")
playersService.MaxPlayers = 6
local starterPlayer = game:GetService("StarterPlayer")
starterPlayer.CharacterWalkSpeed = 16
local starterPlayerScripts = starterPlayer:FindFirstChild("StarterPlayerScripts")
local ws = game:FindFirstChild("Workspace")

local cosmicConfig = repStorage:FindFirstChild("CosmicConfig")
local cosmicEngine = sss:FindFirstChild("CosmicEngine")
local cosmicClient = starterPlayerScripts and starterPlayerScripts:FindFirstChild("CosmicClient")

local cosmicAdminVault = serverStorage:FindFirstChild("CosmicAdminVault")
if cosmicAdminVault then
	cosmicAdminVault:Destroy()
	print("  [SECURITY] Removed ServerStorage.CosmicAdminVault")
end
if cosmicClient then
	local oldAdmin = cosmicClient:FindFirstChild("AdminDashboardController")
	if oldAdmin then
		oldAdmin.Parent = nil
		print("  [SECURITY] Removed public AdminDashboardController from CosmicClient")
	end
end
local oldNet = repStorage:FindFirstChild("CosmicNetwork")
if oldNet then
	for _, oldName in ipairs({ "AdminActionFunction", "BroadcastRareDropFunction", "RebirthFunction" }) do
		local oldRf = oldNet:FindFirstChild(oldName)
		if oldRf then
			oldRf.Parent = nil
			print("  [SECURITY] Removed deprecated/private remote from CosmicNetwork:", oldName)
		end
	end
end

print("Containers found:")
print("  CosmicConfig:", cosmicConfig ~= nil)
print("  CosmicEngine:", cosmicEngine ~= nil)
print("  CosmicClient:", cosmicClient ~= nil)
print("  Workspace:", ws ~= nil)

-- =========================================================================
-- 1. SYNCHRONISATION / BAKE DU MODÈLE 3D DE LA STATION SPATIALE DANS WORKSPACE
-- =========================================================================
if ws then
	print("Baking 3D CosmicStation into Workspace...")
	ws.AllowThirdPartySales = false
	ws.FallenPartsDestroyHeight = -150
	local streamOk = pcall(function()
		ws.StreamingEnabled = true
	end)
	print("  [PERF] Workspace.StreamingEnabled = true ->", streamOk)

	local oldBounds = ws:FindFirstChild("BoundaryWalls")
	if oldBounds then
		oldBounds.Parent = nil
	end
	local boundsFolder = Instance.new("Folder")
	boundsFolder.Name = "BoundaryWalls"
	boundsFolder.Parent = ws
	local R_BOUND = 235
	for i = 1, 8 do
		local angle = ((i - 1) / 8) * math.pi * 2
		local pos = Vector3.new(math.cos(angle) * R_BOUND, 40, math.sin(angle) * R_BOUND)
		local wall = Instance.new("Part")
		wall.Name = "BoundaryWall_" .. tostring(i)
		wall.Anchored = true
		wall.CanCollide = true
		wall.Transparency = 1
		wall.CastShadow = false
		wall.Size = Vector3.new(210, 140, 6)
		wall.CFrame = CFrame.lookAt(pos, Vector3.new(0, 40, 0))
		wall.Parent = boundsFolder
	end
	print("  [SECURITY] Baked 8 octagonal BoundaryWalls (R=235)")

	-- Nettoyer les SpawnLocation orphelins à la racine
	for _, child in ipairs(ws:GetChildren()) do
		if child.ClassName == "SpawnLocation" and child.Name ~= "StationSpawn" then
			child.Parent = nil
			print("  [CLEANUP] Supprimé SpawnLocation racine orphelin")
		end
	end

	-- Nettoyer les anciens modèles pré-bakés
	for _, mName in ipairs({ "CosmicStation", "CosmicStation_2", "CosmicStation_3", "CosmicStation_4", "CosmicStation_5", "CosmicStation_6", "CentralPlaza" }) do
		local oldM = ws:FindFirstChild(mName)
		if oldM then
			oldM.Parent = nil
		end
	end

	local function attachTrellisMesh(part, meshName, scale, vertexColor, offset)
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.FileMesh
		local okMap, assetMap = pcall(function()
			return require("../src/ReplicatedStorage/CosmicConfig/TrellisAssetMap")
		end)
		local effScale = scale or Vector3.new(1, 1, 1)
		mesh.MeshId = if okMap and assetMap then assetMap.Resolve(meshName .. ".mesh") else ("rbxasset://trellis/" .. meshName .. ".mesh")
		mesh.TextureId = if okMap and assetMap then assetMap.Resolve(meshName .. "_tex.png") else ("rbxasset://trellis/" .. meshName .. "_tex.png")
		mesh.Scale = effScale
		if vertexColor then
			mesh.VertexColor = vertexColor
		end
		local centerY = if okMap and assetMap and assetMap.GetCenterOffsetY
			then assetMap.GetCenterOffsetY(meshName .. ".mesh", effScale.Y)
			else 0
		local finalOffset = (offset or Vector3.new(0, 0, 0)) + Vector3.new(0, centerY, 0)
		if finalOffset ~= Vector3.new(0, 0, 0) then
			mesh.Offset = finalOffset
		end
		mesh.Parent = part
		return mesh
	end

	local PLOT_DEFS = {}
	for i = 1, 6 do
		local theta = math.rad((i - 1) * 60)
		local ox = math.round(-90 * math.sin(theta) * 100) / 100
		local oz = math.round(-90 * math.cos(theta) * 100) / 100
		table.insert(PLOT_DEFS, {
			Index = i,
			Name = i == 1 and "CosmicStation" or ("CosmicStation_" .. i),
			Offset = Vector3.new(ox, 0, oz),
			RotY = theta,
		})
	end
	local p1CF = CFrame.new(PLOT_DEFS[1].Offset) * CFrame.Angles(0, PLOT_DEFS[1].RotY, 0)

	local station = Instance.new("Model")
	station.Name = "CosmicStation"
	station:SetAttribute("PlotIndex", 1)

	-- PlotBase
	local base = Instance.new("Part")
	base.Name = "PlotBase"
	base.Size = Vector3.new(92, 1, 64)
	base.CFrame = p1CF
	base.Anchored = true
	base.Material = Enum.Material.DiamondPlate
	base.Color = Color3.fromRGB(36, 40, 48)
	base.Parent = station

	-- Garde-corps / Margelles Titane sur le pourtour de la station (ouverture centrale 12 studs pour le pont)
	local curbSpecs = {
		{ Name = "StationCurb_Left", Size = Vector3.new(0.8, 1.1, 64), Offset = Vector3.new(-45.6, 0.85, 0) },
		{ Name = "StationCurb_Right", Size = Vector3.new(0.8, 1.1, 64), Offset = Vector3.new(45.6, 0.85, 0) },
		{ Name = "StationCurb_Back", Size = Vector3.new(92, 1.1, 0.8), Offset = Vector3.new(0, 0.85, -31.6) },
		{ Name = "StationCurb_FrontL", Size = Vector3.new(40, 1.1, 0.8), Offset = Vector3.new(-26, 0.85, 31.6) },
		{ Name = "StationCurb_FrontR", Size = Vector3.new(40, 1.1, 0.8), Offset = Vector3.new(26, 0.85, 31.6) },
	}
	for _, cs in ipairs(curbSpecs) do
		local curb = Instance.new("Part")
		curb.Name = cs.Name
		curb.Size = cs.Size
		curb.CFrame = p1CF * CFrame.new(cs.Offset)
		curb.Anchored = true
		curb.CanCollide = true
		curb.Material = Enum.Material.Metal
		curb.Color = Color3.fromRGB(128, 136, 150)
		curb.Parent = station
	end

	-- Arche d'Entrée & Panneau Propriétaire au bout du pont (Z = +29.5, couloir central libre, face avant vers Plaza)
	local archCF = p1CF * CFrame.new(0, 0.5, 29.5) * CFrame.Angles(0, math.pi, 0)
	local ownerArch = Instance.new("Part")
	ownerArch.Name = "OwnerArchMesh"
	ownerArch.Size = Vector3.new(19.0, 14.6, 5.2)
	ownerArch.Anchored = true
	ownerArch.CanCollide = false
	ownerArch.CFrame = archCF
	attachTrellisMesh(ownerArch, "owner_sign_arch_v2", Vector3.new(2.35, 2.25, 1.25))
	ownerArch.Parent = station

	local archColliders = {
		{ Name = "OwnerArchCollider_Left", Size = Vector3.new(6.2, 12.8, 4.2), Offset = Vector3.new(-6.0, 6.4, 0) },
		{ Name = "OwnerArchCollider_Right", Size = Vector3.new(6.2, 12.8, 4.2), Offset = Vector3.new(6.0, 6.4, 0) },
		{ Name = "OwnerArchCollider_Top", Size = Vector3.new(18.8, 4.4, 4.2), Offset = Vector3.new(0, 12.4, 0) },
	}
	for _, ac in ipairs(archColliders) do
		local col = Instance.new("Part")
		col.Name = ac.Name
		col.Size = ac.Size
		col.CFrame = archCF * CFrame.new(ac.Offset)
		col.Anchored = true
		col.CanCollide = true
		col.CanQuery = false
		col.CanTouch = false
		col.Transparency = 1
		col.Parent = station
	end

	local ownerScreen = Instance.new("Part")
	ownerScreen.Name = "OwnerScreenPlate"
	ownerScreen.Size = Vector3.new(9.8, 3.3, 0.16)
	ownerScreen.CFrame = archCF * CFrame.new(0, 12.15, -1.25)
	ownerScreen.Anchored = true
	ownerScreen.CanCollide = false
	ownerScreen.Material = Enum.Material.SmoothPlastic
	ownerScreen.Color = Color3.fromRGB(16, 20, 28)
	ownerScreen.Parent = station

	local ownerSGui = Instance.new("SurfaceGui")
	ownerSGui.Name = "OwnerSurfaceGui"
	ownerSGui.Face = Enum.NormalId.Front
	ownerSGui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	ownerSGui.CanvasSize = Vector2.new(640, 220)
	ownerSGui.LightInfluence = 0.1
	ownerSGui.Parent = ownerScreen

	local ownerSLbl = Instance.new("TextLabel")
	ownerSLbl.Name = "SignText"
	ownerSLbl.Size = UDim2.new(1, 0, 1, 0)
	ownerSLbl.BackgroundColor3 = Color3.fromRGB(16, 20, 28)
	ownerSLbl.FontFace = Font.fromEnum(Enum.Font.Bangers)
	ownerSLbl.Text = "🛰️ STATION LIBRE"
	ownerSLbl.TextColor3 = Color3.fromRGB(255, 215, 0)
	ownerSLbl.TextScaled = true
	ownerSLbl.TextWrapped = true
	ownerSLbl.Parent = ownerSGui

	local signPart = Instance.new("Part")
	signPart.Name = "OwnerSignPart"
	signPart.Size = Vector3.new(1, 1, 1)
	signPart.Transparency = 1
	signPart.CanCollide = false
	signPart.Anchored = true
	signPart.CFrame = p1CF * CFrame.new(0, 16.5, 29.5)
	signPart.Parent = station

	local signBb = Instance.new("BillboardGui")
	signBb.Name = "OwnerSignGui"
	signBb.Size = UDim2.new(0, 300, 0, 44)
	signBb.AlwaysOnTop = false
	signBb.MaxDistance = 55
	signBb.Adornee = signPart
	signBb.Parent = signPart

	local signLbl = Instance.new("TextLabel")
	signLbl.Name = "SignText"
	signLbl.Size = UDim2.new(1, 0, 1, 0)
	signLbl.BackgroundColor3 = Color3.fromRGB(16, 10, 30)
	signLbl.BackgroundTransparency = 0.25
	signLbl.FontFace = Font.fromEnum(Enum.Font.Bangers)
	signLbl.Text = "🛰️ STATION LIBRE"
	signLbl.TextColor3 = Color3.fromRGB(255, 215, 0)
	signLbl.TextSize = 18
	signLbl.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
	signLbl.TextStrokeTransparency = 0.2
	signLbl.Parent = signBb

	-- StationSpawn (Octagonal 3D Pad)
	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "StationSpawn"
	spawn.Size = Vector3.new(8, 0.5, 8)
	spawn.CFrame = p1CF * CFrame.new(0, 0.55, 18)
	spawn.Anchored = true
	spawn.Neutral = true
	spawn.Duration = 0
	attachTrellisMesh(spawn, "station_spawn_pad", Vector3.new(6.5, 3.5, 6.5), nil, Vector3.new(0, -0.05, 0))
	spawn.Parent = station

	-- Crushers Folder (8 Baies)
	local crushersFolder = Instance.new("Folder")
	crushersFolder.Name = "Crushers"
	crushersFolder.Parent = station

	local crusherSlots = {
		{ Id = 1, CFrame = p1CF * CFrame.new(-38.5, 0.5, -8.5) * CFrame.Angles(0, math.rad(24), 0) },
		{ Id = 2, CFrame = p1CF * CFrame.new(-28.0, 0.5, -13.8) * CFrame.Angles(0, math.rad(17), 0) },
		{ Id = 3, CFrame = p1CF * CFrame.new(-17.0, 0.5, -18.2) * CFrame.Angles(0, math.rad(10), 0) },
		{ Id = 4, CFrame = p1CF * CFrame.new(-5.8, 0.5, -21.5) * CFrame.Angles(0, math.rad(3), 0) },
		{ Id = 5, CFrame = p1CF * CFrame.new(5.8, 0.5, -21.5) * CFrame.Angles(0, math.rad(-3), 0) },
		{ Id = 6, CFrame = p1CF * CFrame.new(17.0, 0.5, -18.2) * CFrame.Angles(0, math.rad(-10), 0) },
		{ Id = 7, CFrame = p1CF * CFrame.new(28.0, 0.5, -13.8) * CFrame.Angles(0, math.rad(-17), 0) },
		{ Id = 8, CFrame = p1CF * CFrame.new(38.5, 0.5, -8.5) * CFrame.Angles(0, math.rad(-24), 0) },
	}

	for _, slotDef in ipairs(crusherSlots) do
		local bay = Instance.new("Model")
		bay.Name = "CrusherBay_" .. slotDef.Id
		bay.Parent = crushersFolder

		local basePart = Instance.new("Part")
		basePart.Name = "CrusherBase"
		basePart.Size = Vector3.new(13.0, 1.4, 13.0)
		basePart.CFrame = slotDef.CFrame * CFrame.new(0, 0.7, 0)
		basePart.Anchored = true
		basePart.CanCollide = true
		basePart.Transparency = 1
		basePart.Parent = bay

		local archMesh = Instance.new("Part")
		archMesh.Name = "CrusherArchMesh"
		archMesh.Size = Vector3.new(13.8, 18.2, 12.6)
		archMesh.CFrame = slotDef.CFrame * CFrame.new(0, 0, 0)
		archMesh.Anchored = true
		archMesh.CanCollide = false
		attachTrellisMesh(archMesh, "crusher_bay_arch", Vector3.new(1.42, 1.46, 1.42))
		archMesh.Parent = bay

		local crusherColliders = {
			{ Name = "CrusherPillar_Left", Size = Vector3.new(3.8, 17.0, 5.6), Offset = Vector3.new(-5.4, 8.5, 0) },
			{ Name = "CrusherPillar_Right", Size = Vector3.new(3.8, 17.0, 5.6), Offset = Vector3.new(5.4, 8.5, 0) },
			{ Name = "CrusherArchTopCollider", Size = Vector3.new(14.6, 3.2, 5.6), Offset = Vector3.new(0, 16.6, 0) },
		}
		for _, cc in ipairs(crusherColliders) do
			local col = Instance.new("Part")
			col.Name = cc.Name
			col.Size = cc.Size
			col.CFrame = slotDef.CFrame * CFrame.new(cc.Offset)
			col.Anchored = true
			col.CanCollide = true
			col.CanQuery = false
			col.CanTouch = false
			col.Transparency = 1
			col.Parent = bay
		end

		local pit = Instance.new("Part")
		pit.Name = "CrusherPit"
		pit.Size = Vector3.new(9.0, 0.4, 9.0)
		pit.CFrame = slotDef.CFrame * CFrame.new(0, 1.45, 0)
		pit.Anchored = true
		pit.CanCollide = false
		pit.Transparency = 1
		pit.Material = Enum.Material.Neon
		pit.Color = Color3.fromRGB(0, 255, 180)
		pit.Parent = bay

		local beamTop = Instance.new("Part")
		beamTop.Name = "BeamTop"
		beamTop.Size = Vector3.new(11.8, 0.9, 0.9)
		beamTop.CFrame = slotDef.CFrame * CFrame.new(0, 18.0, 0)
		beamTop.Anchored = true
		beamTop.CanCollide = false
		beamTop.Transparency = 1
		beamTop.Material = Enum.Material.Metal
		beamTop.Color = Color3.fromRGB(20, 18, 28)
		beamTop.Parent = bay

		local PREVIEW_BH_MESHES = {
			"Industrial_Gargantua_Black_Hole",
			"bh_cyber_grid",
			"bh_solar_corona",
			"bh_toxic_swarm",
			"Iced_Gargantua_Black_Hole",
			"bh_eclipse_halo",
			"bh_blood_hypernova",
			"bh_omniverse_core",
		}
		local bhOrb = Instance.new("Part")
		bhOrb.Name = "BlackHoleOrb"
		bhOrb.Shape = Enum.PartType.Ball
		bhOrb.Size = Vector3.new(4.8, 4.8, 4.8)
		bhOrb.CFrame = slotDef.CFrame * CFrame.new(0, 10.2, 0)
		bhOrb.Anchored = true
		bhOrb.CanCollide = false
		bhOrb.Material = Enum.Material.SmoothPlastic
		bhOrb.Color = Color3.fromRGB(255, 255, 255)
		attachTrellisMesh(bhOrb, PREVIEW_BH_MESHES[slotDef.Id] or "Industrial_Gargantua_Black_Hole", Vector3.new(1.15, 1.15, 1.15))
		bhOrb.Parent = bay

		local accDisk = Instance.new("Part")
		accDisk.Name = "AccretionDisk"
		accDisk.Shape = Enum.PartType.Cylinder
		accDisk.Size = Vector3.new(0.25, 9.6, 9.6)
		accDisk.CFrame = slotDef.CFrame * CFrame.new(0, 10.2, 0) * CFrame.Angles(0, 0, math.rad(90))
		accDisk.Anchored = true
		accDisk.CanCollide = false
		accDisk.Transparency = 1
		accDisk.Material = Enum.Material.Neon
		accDisk.Color = Color3.fromRGB(0, 230, 255)
		accDisk.Parent = bay

		local energyStream = Instance.new("Part")
		energyStream.Name = "EnergyStream"
		energyStream.Shape = Enum.PartType.Cylinder
		energyStream.Size = Vector3.new(8.6, 0.5, 0.5)
		energyStream.CFrame = slotDef.CFrame * CFrame.new(0, 5.8, 0) * CFrame.Angles(math.rad(90), 0, 0)
		energyStream.Anchored = true
		energyStream.CanCollide = false
		energyStream.Material = Enum.Material.Neon
		energyStream.Color = Color3.fromRGB(0, 255, 180)
		energyStream.Transparency = 0.8
		energyStream.Parent = bay

		local forcefield = Instance.new("Part")
		forcefield.Name = "Forcefield"
		forcefield.Size = Vector3.new(12.2, 16.0, 12.2)
		forcefield.CFrame = slotDef.CFrame * CFrame.new(0, 9.2, 0)
		forcefield.Anchored = true
		forcefield.CanCollide = false
		forcefield.Material = Enum.Material.ForceField
		forcefield.Color = (slotDef.Id >= 7) and Color3.fromRGB(180, 50, 255) or Color3.fromRGB(255, 50, 50)
		forcefield.Transparency = 1
		forcefield.Parent = bay

		if slotDef.Id >= 7 then
			local vipChains = Instance.new("Part")
			vipChains.Name = "VipChains"
			vipChains.Size = Vector3.new(12.4, 13.5, 12.4)
			vipChains.CFrame = slotDef.CFrame * CFrame.new(0, 9.2, 0)
			vipChains.Anchored = true
			vipChains.CanCollide = false
			vipChains.Material = Enum.Material.Neon
			vipChains.Color = Color3.fromRGB(200, 80, 255)
			vipChains.Transparency = 1
			vipChains.Parent = bay
		end

		local bb = Instance.new("BillboardGui")
		bb.Name = "StatusBillboard"
		bb.Size = UDim2.new(0, 210, 0, 52)
		bb.StudsOffset = Vector3.new(0, 5.2, 0)
		bb.AlwaysOnTop = false
		bb.MaxDistance = 40
		bb.Parent = beamTop

		local lblOdds = Instance.new("TextLabel")
		lblOdds.Name = "OddsLabel"
		lblOdds.Size = UDim2.new(1, 0, 0, 14)
		lblOdds.Position = UDim2.new(0, 0, 0, 0)
		lblOdds.BackgroundTransparency = 1
		lblOdds.FontFace = Font.fromEnum(Enum.Font.Bangers)
		lblOdds.Text = ""
		lblOdds.TextColor3 = Color3.fromRGB(255, 255, 255)
		lblOdds.TextSize = 11
		lblOdds.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
		lblOdds.TextStrokeTransparency = 0.15
		lblOdds.Parent = bb

		local oddsGrad = Instance.new("UIGradient")
		oddsGrad.Name = "RarityGradient"
		oddsGrad.Parent = lblOdds

		local lblTitle = Instance.new("TextLabel")
		lblTitle.Name = "SlotTitle"
		lblTitle.Size = UDim2.new(1, 0, 0, 20)
		lblTitle.Position = UDim2.new(0, 0, 0, 15)
		lblTitle.BackgroundTransparency = 1
		lblTitle.FontFace = Font.fromEnum(Enum.Font.Bangers)
		lblTitle.Text = "SLOT " .. slotDef.Id
		lblTitle.TextColor3 = Color3.fromRGB(255, 255, 255)
		lblTitle.TextSize = 14
		lblTitle.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
		lblTitle.TextStrokeTransparency = 0.2
		lblTitle.Parent = bb

		local lblSub = Instance.new("TextLabel")
		lblSub.Name = "Subtitle"
		lblSub.Size = UDim2.new(1, 0, 0, 15)
		lblSub.Position = UDim2.new(0, 0, 0, 36)
		lblSub.BackgroundTransparency = 1
		lblSub.FontFace = Font.fromEnum(Enum.Font.FredokaOne)
		lblSub.Text = "[VIDE]"
		lblSub.TextColor3 = Color3.fromRGB(180, 180, 200)
		lblSub.TextSize = 10
		lblSub.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
		lblSub.TextStrokeTransparency = 0.35
		lblSub.Parent = bb
	end

	-- 3 Piédestaux Holographiques du Musée Flex (Aile Gauche dégagée des baies)
	local pedestalDefs = {
		{ Pos = Vector3.new(-26, 1.2, 21), Rank = "🥇 TOP 1", Color = Color3.fromRGB(255, 215, 0) },
		{ Pos = Vector3.new(-26, 1.2, 13), Rank = "🥈 TOP 2", Color = Color3.fromRGB(200, 210, 230) },
		{ Pos = Vector3.new(-26, 1.2, 5), Rank = "🥉 TOP 3", Color = Color3.fromRGB(205, 127, 50) },
	}

	for i, pDef in ipairs(pedestalDefs) do
		local ped = Instance.new("Part")
		ped.Name = "FlexPedestal_" .. i
		ped.Shape = Enum.PartType.Cylinder
		ped.Size = Vector3.new(2.2, 5, 5)
		ped.CFrame = p1CF * CFrame.new(pDef.Pos.X, 1.6, pDef.Pos.Z) * CFrame.Angles(0, 0, math.rad(90))
		ped.Anchored = true
		ped.CanCollide = true
		ped.Transparency = 1
		ped.Parent = station

		local pedMesh = Instance.new("Part")
		pedMesh.Name = "PedestalMeshVisual"
		pedMesh.Size = Vector3.new(4.8, 2.2, 4.8)
		pedMesh.CFrame = p1CF * CFrame.new(pDef.Pos.X, 0.5, pDef.Pos.Z)
		pedMesh.Anchored = true
		pedMesh.CanCollide = false
		attachTrellisMesh(pedMesh, "flex_pedestal", Vector3.new(1.85, 1.0, 1.85))
		pedMesh.Parent = ped

		local orb = Instance.new("Part")
		orb.Name = "TrophyOrb"
		orb.Shape = Enum.PartType.Ball
		orb.Size = Vector3.new(2.4, 2.4, 2.4)
		orb.CFrame = p1CF * CFrame.new(pDef.Pos + Vector3.new(0, 4.0, 0))
		orb.Anchored = true
		orb.CanCollide = false
		orb.Material = Enum.Material.Neon
		orb.Color = pDef.Color
		orb.Transparency = 0.8
		orb.Parent = ped

		local acc = Instance.new("Part")
		acc.Name = "TrophyAccretion"
		acc.Shape = Enum.PartType.Cylinder
		acc.Size = Vector3.new(0.18, 4.6, 4.6)
		acc.CFrame = p1CF * CFrame.new(pDef.Pos + Vector3.new(0, 4.0, 0)) * CFrame.Angles(0, 0, math.rad(90))
		acc.Anchored = true
		acc.CanCollide = false
		acc.Material = Enum.Material.Neon
		acc.Color = pDef.Color
		acc.Transparency = 0.8
		acc.Parent = ped

		local bb = Instance.new("BillboardGui")
		bb.Name = "TrophyBillboard"
		bb.Size = UDim2.new(0, 210, 0, 52)
		bb.StudsOffset = Vector3.new(0, 6.4, 0)
		bb.AlwaysOnTop = false
		bb.MaxDistance = 32
		bb.Parent = ped

		local lblOdds = Instance.new("TextLabel")
		lblOdds.Name = "OddsLabel"
		lblOdds.Size = UDim2.new(1, 0, 0, 14)
		lblOdds.Position = UDim2.new(0, 0, 0, 0)
		lblOdds.BackgroundTransparency = 1
		lblOdds.FontFace = Font.fromEnum(Enum.Font.Bangers)
		lblOdds.Text = pDef.Rank
		lblOdds.TextColor3 = Color3.fromRGB(255, 255, 255)
		lblOdds.TextSize = 11
		lblOdds.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
		lblOdds.TextStrokeTransparency = 0.2
		lblOdds.Parent = bb

		local trophyGrad = Instance.new("UIGradient")
		trophyGrad.Name = "RarityGradient"
		trophyGrad.Parent = lblOdds

		local lblRank = Instance.new("TextLabel")
		lblRank.Name = "SlotTitle"
		lblRank.Size = UDim2.new(1, 0, 0, 20)
		lblRank.Position = UDim2.new(0, 0, 0, 15)
		lblRank.BackgroundTransparency = 1
		lblRank.FontFace = Font.fromEnum(Enum.Font.Bangers)
		lblRank.Text = pDef.Rank
		lblRank.TextColor3 = pDef.Color
		lblRank.TextSize = 14
		lblRank.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
		lblRank.TextStrokeTransparency = 0.2
		lblRank.Parent = bb

		local lblInfo = Instance.new("TextLabel")
		lblInfo.Name = "Subtitle"
		lblInfo.Size = UDim2.new(1, 0, 0, 15)
		lblInfo.Position = UDim2.new(0, 0, 0, 36)
		lblInfo.BackgroundTransparency = 1
		lblInfo.FontFace = Font.fromEnum(Enum.Font.FredokaOne)
		lblInfo.Text = "[EMPLACEMENT VIDE]"
		lblInfo.TextColor3 = Color3.fromRGB(180, 180, 200)
		lblInfo.TextSize = 10
		lblInfo.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
		lblInfo.TextStrokeTransparency = 0.4
		lblInfo.Parent = bb
	end

	-- Console de Surcharge Manuelle (Aile Droite symétrique au Musée Flex)
	local consoleModel = Instance.new("Model")
	consoleModel.Name = "OverclockConsole"

	local consoleBase = Instance.new("Part")
	consoleBase.Name = "ConsoleBase"
	consoleBase.Size = Vector3.new(5.2, 5.5, 3.8)
	consoleBase.CFrame = p1CF * CFrame.new(26, 0.5 + 2.75, 7) * CFrame.Angles(0, math.rad(-90), 0)
	consoleBase.Anchored = true
	consoleBase.CanCollide = true
	consoleBase.Transparency = 1
	consoleBase.Parent = consoleModel
	consoleModel.PrimaryPart = consoleBase

	local consoleMeshPart = Instance.new("Part")
	consoleMeshPart.Name = "ConsoleMeshVisual"
	consoleMeshPart.Size = Vector3.new(5.0, 5.5, 3.8)
	consoleMeshPart.CFrame = p1CF * CFrame.new(26, 0.5, 7) * CFrame.Angles(0, math.rad(-90), 0)
	consoleMeshPart.Anchored = true
	consoleMeshPart.CanCollide = false
	attachTrellisMesh(consoleMeshPart, "overclock_console", Vector3.new(1, 1, 1))
	consoleMeshPart.Parent = consoleModel

	local consoleScreen = Instance.new("Part")
	consoleScreen.Name = "ConsoleScreen"
	consoleScreen.Size = Vector3.new(4.6, 0.35, 2.4)
	consoleScreen.CFrame = p1CF * CFrame.new(26, 2.95, 7) * CFrame.Angles(0, math.rad(-90), 0) * CFrame.Angles(math.rad(22), 0, 0)
	consoleScreen.Anchored = true
	consoleScreen.CanCollide = false
	consoleScreen.Transparency = 1
	consoleScreen.Material = Enum.Material.Neon
	consoleScreen.Color = Color3.fromRGB(0, 220, 255)
	consoleScreen.Parent = consoleModel

	local consoleCoil = Instance.new("Part")
	consoleCoil.Name = "OverclockCoil"
	consoleCoil.Shape = Enum.PartType.Cylinder
	consoleCoil.Size = Vector3.new(2.2, 2.0, 2.0)
	consoleCoil.CFrame = p1CF * CFrame.new(26, 4.4, 7) * CFrame.Angles(0, 0, math.rad(90))
	consoleCoil.Anchored = true
	consoleCoil.CanCollide = false
	consoleCoil.Transparency = 1
	consoleCoil.Material = Enum.Material.Neon
	consoleCoil.Color = Color3.fromRGB(0, 240, 255)
	consoleCoil.Parent = consoleModel

	local coilLight = Instance.new("PointLight")
	coilLight.Name = "CoilLight"
	coilLight.Color = Color3.fromRGB(0, 230, 255)
	coilLight.Range = 16
	coilLight.Brightness = 2.5
	coilLight.Parent = consoleCoil

	local consoleBb = Instance.new("BillboardGui")
	consoleBb.Name = "ConsoleBillboard"
	consoleBb.Size = UDim2.new(0, 220, 0, 56)
	consoleBb.StudsOffset = Vector3.new(0, 2.8, 0)
	consoleBb.AlwaysOnTop = false
	consoleBb.MaxDistance = 36
	consoleBb.Parent = consoleModel

	local lblConsoleTitle = Instance.new("TextLabel")
	lblConsoleTitle.Name = "ConsoleTitle"
	lblConsoleTitle.Size = UDim2.new(1, 0, 0, 24)
	lblConsoleTitle.BackgroundTransparency = 1
	lblConsoleTitle.FontFace = Font.fromEnum(Enum.Font.Bangers)
	lblConsoleTitle.Text = "⚡ BOBINES DE SURCHARGE"
	lblConsoleTitle.TextColor3 = Color3.fromRGB(255, 215, 0)
	lblConsoleTitle.TextSize = 16
	lblConsoleTitle.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
	lblConsoleTitle.TextStrokeTransparency = 0.2
	lblConsoleTitle.Parent = consoleBb

	local lblConsoleSub = Instance.new("TextLabel")
	lblConsoleSub.Name = "ConsoleSubtitle"
	lblConsoleSub.Size = UDim2.new(1, 0, 0, 20)
	lblConsoleSub.Position = UDim2.new(0, 0, 0, 24)
	lblConsoleSub.BackgroundTransparency = 1
	lblConsoleSub.FontFace = Font.fromEnum(Enum.Font.FredokaOne)
	lblConsoleSub.Text = "[PRÊTE • +25% VITESSE 25s]"
	lblConsoleSub.TextColor3 = Color3.fromRGB(0, 240, 255)
	lblConsoleSub.TextSize = 12
	lblConsoleSub.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
	lblConsoleSub.TextStrokeTransparency = 0.3
	lblConsoleSub.Parent = consoleBb

	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "OverclockPrompt"
	prompt.ObjectText = "Bobines Gravitationnelles"
	prompt.ActionText = "Surcharger (+25% Vitesse 25s)"
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 16
	prompt.ClickablePrompt = true
	prompt.RequiresLineOfSight = false
	prompt.Parent = consoleCoil

	local clickDet = Instance.new("ClickDetector")
	clickDet.Name = "OverclockClickDetector"
	clickDet.MaxActivationDistance = 18
	clickDet.Parent = consoleBase

	consoleModel.Parent = station

	-- Kiosque Socle de Caisse Dimensionnelle Active (Aile Droite, devant l'allée)
	local crateKiosk = Instance.new("Model")
	crateKiosk.Name = "StationCrateKiosk"
	crateKiosk.Parent = station

	local cratePed = Instance.new("Part")
	cratePed.Name = "CratePedestal"
	cratePed.Size = Vector3.new(4.8, 2.2, 4.8)
	cratePed.CFrame = p1CF * CFrame.new(26, 1.6, 19)
	cratePed.Anchored = true
	cratePed.CanCollide = true
	attachTrellisMesh(cratePed, "flex_pedestal", Vector3.new(1.85, 1.0, 1.85), nil, Vector3.new(0, -1.1, 0))
	cratePed.Parent = crateKiosk

	local activeCrate = Instance.new("Part")
	activeCrate.Name = "ActiveDimensionCrate"
	activeCrate.Size = Vector3.new(3.0, 3.0, 3.0)
	activeCrate.CFrame = p1CF * CFrame.new(26, 3.95, 19)
	activeCrate.Anchored = true
	activeCrate.CanCollide = true
	attachTrellisMesh(activeCrate, "crate_c1_scrap", Vector3.new(0.85, 0.85, 0.85))
	activeCrate.Parent = crateKiosk

	local chaseOrb = Instance.new("Part")
	chaseOrb.Name = "ChaseHologramOrb"
	chaseOrb.Shape = Enum.PartType.Ball
	chaseOrb.Size = Vector3.new(2.2, 2.2, 2.2)
	chaseOrb.CFrame = p1CF * CFrame.new(26, 7.6, 19)
	chaseOrb.Anchored = true
	chaseOrb.CanCollide = false
	chaseOrb.Material = Enum.Material.Neon
	chaseOrb.Color = Color3.fromRGB(255, 200, 0)
	chaseOrb.Transparency = 0.25
	chaseOrb.Parent = crateKiosk

	local quickRollPrompt = Instance.new("ProximityPrompt")
	quickRollPrompt.Name = "QuickRollPrompt"
	quickRollPrompt.ObjectText = "🎲 Caisse Dimensionnelle"
	quickRollPrompt.ActionText = "Décrypter Caisse D1"
	quickRollPrompt.KeyboardKeyCode = Enum.KeyCode.E
	quickRollPrompt.HoldDuration = 0
	quickRollPrompt.MaxActivationDistance = 12
	quickRollPrompt.RequiresLineOfSight = false
	quickRollPrompt:SetAttribute("QuickRollCrate", true)
	quickRollPrompt.Parent = activeCrate

	local crateBb = Instance.new("BillboardGui")
	crateBb.Name = "CrateBillboard"
	crateBb.Size = UDim2.new(0, 320, 0, 64)
	crateBb.StudsOffset = Vector3.new(0, 5.4, 0)
	crateBb.MaxDistance = 38
	crateBb.Adornee = activeCrate
	crateBb.Parent = activeCrate

	local crateLbl = Instance.new("TextLabel")
	crateLbl.Name = "CrateLabel"
	crateLbl.Size = UDim2.new(1, 0, 1, 0)
	crateLbl.BackgroundTransparency = 1
	crateLbl.FontFace = Font.fromEnum(Enum.Font.Bangers)
	crateLbl.Text = "🔥 JACKPOT D1 : ANOMALIE APEX\n🎯 PITY MYTHIQUE : 0 / 250  •  RARE : 0 / 30"
	crateLbl.TextColor3 = Color3.fromRGB(255, 215, 80)
	crateLbl.TextSize = 15
	crateLbl.TextStrokeTransparency = 0.2
	crateLbl.Parent = crateBb

	-- Dossier FieldPickups avec 2 cristaux initiaux
	local pickupsFolder = Instance.new("Folder")
	pickupsFolder.Name = "FieldPickups"
	pickupsFolder.Parent = station

	-- Cristal 1 (Cyan)
	local c1 = Instance.new("Part")
	c1.Name = "Pickup_EnergyCrystal"
	c1.Size = Vector3.new(1.5, 2.0, 1.5)
	c1.CFrame = p1CF * CFrame.new(-6, 1.8, 10)
	c1.Anchored = true
	c1.CanCollide = false
	c1.Material = Enum.Material.Neon
	c1.Color = Color3.fromRGB(0, 240, 255)
	attachTrellisMesh(c1, "cosmic_crystal_pickup", Vector3.new(0.75, 0.85, 0.75))
	c1:SetAttribute("PickupType", "EnergyCrystal")

	local l1 = Instance.new("PointLight")
	l1.Color = c1.Color
	l1.Range = 10
	l1.Brightness = 2.0
	l1.Parent = c1

	local bb1 = Instance.new("BillboardGui")
	bb1.Name = "PickupBillboard"
	bb1.Size = UDim2.new(0, 150, 0, 36)
	bb1.StudsOffset = Vector3.new(0, 2.2, 0)
	bb1.AlwaysOnTop = false
	bb1.MaxDistance = 35
	bb1.Parent = c1

	local lbl1 = Instance.new("TextLabel")
	lbl1.Size = UDim2.new(1, 0, 1, 0)
	lbl1.BackgroundTransparency = 1
	lbl1.FontFace = Font.fromEnum(Enum.Font.Bangers)
	lbl1.Text = "⚡ CRISTAL CYAN (+6s)"
	lbl1.TextColor3 = c1.Color
	lbl1.TextSize = 13
	lbl1.Parent = bb1

	local pr1 = Instance.new("ProximityPrompt")
	pr1.ObjectText = "Cristal d'Énergie"
	pr1.ActionText = "Ramasser"
	pr1.HoldDuration = 0
	pr1.MaxActivationDistance = 9
	pr1.RequiresLineOfSight = false
	pr1.Parent = c1

	c1.Parent = pickupsFolder

	-- Cristal 2 (Or)
	local c2 = Instance.new("Part")
	c2.Name = "Pickup_GoldenFragment"
	c2.Size = Vector3.new(1.8, 2.4, 1.8)
	c2.CFrame = p1CF * CFrame.new(6, 1.8, 10)
	c2.Anchored = true
	c2.CanCollide = false
	c2.Material = Enum.Material.Neon
	c2.Color = Color3.fromRGB(255, 205, 30)
	attachTrellisMesh(c2, "cosmic_crystal_pickup", Vector3.new(0.95, 1.0, 0.95), Vector3.new(1.8, 1.35, 0.25))
	c2:SetAttribute("PickupType", "GoldenFragment")

	local l2 = Instance.new("PointLight")
	l2.Color = c2.Color
	l2.Range = 14
	l2.Brightness = 2.0
	l2.Parent = c2

	local bb2 = Instance.new("BillboardGui")
	bb2.Name = "PickupBillboard"
	bb2.Size = UDim2.new(0, 150, 0, 36)
	bb2.StudsOffset = Vector3.new(0, 2.2, 0)
	bb2.AlwaysOnTop = false
	bb2.MaxDistance = 35
	bb2.Parent = c2

	local lbl2 = Instance.new("TextLabel")
	lbl2.Size = UDim2.new(1, 0, 1, 0)
	lbl2.BackgroundTransparency = 1
	lbl2.FontFace = Font.fromEnum(Enum.Font.Bangers)
	lbl2.Text = "💎 FRAGMENT DORÉ (+15s & 💎)"
	lbl2.TextColor3 = c2.Color
	lbl2.TextSize = 13
	lbl2.Parent = bb2

	local pr2 = Instance.new("ProximityPrompt")
	pr2.ObjectText = "Fragment Doré"
	pr2.ActionText = "Ramasser"
	pr2.HoldDuration = 0
	pr2.MaxActivationDistance = 9
	pr2.RequiresLineOfSight = false
	pr2.Parent = c2

	c2.Parent = pickupsFolder

	station.Parent = ws

	-- Cloner et orienter Plots 2 à 6 pour qu'ils soient visibles et éditables directement dans Studio
	for i = 2, 6 do
		local def = PLOT_DEFS[i]
		local plotCF = CFrame.new(def.Offset) * CFrame.Angles(0, def.RotY, 0)
		local clone = station:Clone()
		clone.Name = def.Name
		clone:SetAttribute("PlotIndex", i)
		local fp = clone:FindFirstChild("FieldPickups")
		if fp then
			fp:ClearAllChildren()
		end
		for _, desc in ipairs(clone:GetDescendants()) do
			if desc:IsA("BasePart") then
				local rel = p1CF:ToObjectSpace(desc.CFrame)
				desc.CFrame = plotCF * rel
			end
		end
		local sSpawn = clone:FindFirstChild("StationSpawn")
		if sSpawn then
			sSpawn.Enabled = false
		end
		clone.Parent = ws
	end

	-- Pré-baker CentralPlaza Circulaire (Observatoire Spatial Réaliste, rayon 52 studs) + Passerelles Titane (R=55) + 4 Kiosques
	local plaza = Instance.new("Model")
	plaza.Name = "CentralPlaza"

	local plazaBase = Instance.new("Part")
	plazaBase.Name = "PlazaBase"
	plazaBase.Shape = Enum.PartType.Cylinder
	plazaBase.Size = Vector3.new(1.0, 104, 104)
	plazaBase.CFrame = CFrame.new(0, 0, 0) * CFrame.Angles(0, 0, math.rad(90))
	plazaBase.Anchored = true
	plazaBase.Material = Enum.Material.Slate
	plazaBase.Color = Color3.fromRGB(72, 62, 145)
	plazaBase.Parent = plaza

	local plazaRim = Instance.new("Part")
	plazaRim.Name = "PlazaOuterRim"
	plazaRim.Shape = Enum.PartType.Cylinder
	plazaRim.Size = Vector3.new(0.32, 105.8, 105.8)
	plazaRim.CFrame = CFrame.new(0, -0.20, 0) * CFrame.Angles(0, 0, math.rad(90))
	plazaRim.Anchored = true
	plazaRim.CanCollide = false
	plazaRim.Material = Enum.Material.Neon
	plazaRim.Color = Color3.fromRGB(115, 225, 255)
	plazaRim.Transparency = 0
	plazaRim.Parent = plaza

	local bridges = Instance.new("Folder")
	bridges.Name = "Bridges"
	bridges.Parent = plaza

	for i = 1, 6 do
		local theta = math.rad((i - 1) * 60)
		local b = Instance.new("Part")
		b.Name = "NeonBridge_" .. i
		b.Size = Vector3.new(10, 0.8, 10)
		b.CFrame = CFrame.new(-55 * math.sin(theta), 0.1, -55 * math.cos(theta)) * CFrame.Angles(0, theta, 0)
		b.Anchored = true
		b.Material = Enum.Material.DiamondPlate
		b.Color = Color3.fromRGB(88, 76, 175)
		b.Transparency = 0
		b.Parent = bridges

		for _, railSide in ipairs({ -4.85, 4.85 }) do
			local rail = Instance.new("Part")
			rail.Name = "BridgeRail_" .. i
			rail.Size = Vector3.new(0.28, 0.35, 9.8)
			rail.CFrame = b.CFrame * CFrame.new(railSide, 0.45, 0)
			rail.Anchored = true
			rail.CanCollide = false
			rail.Material = Enum.Material.Neon
			rail.Color = Color3.fromRGB(255, 210, 95)
			rail.Parent = bridges
		end
	end

	local function makeKioskZoneRing(name: string, pos: Vector3, color: Color3, radius: number, parentModel: Instance)
		local r = Instance.new("Part")
		r.Name = name
		r.Shape = Enum.PartType.Cylinder
		r.Size = Vector3.new(0.22, radius * 2, radius * 2)
		r.CFrame = CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(90))
		r.Anchored = true
		r.CanCollide = false
		r.Material = Enum.Material.Metal
		r.Color = Color3.fromRGB(58, 64, 76):Lerp(color, 0.25)
		r.Transparency = 0.15
		r.Parent = parentModel
		return r
	end

	-- Centre (0, 0.6, 0) : Chambre AFK Cosmique (rayon 10, parvis central dégagé)
	local afkRing = Instance.new("Part")
	afkRing.Name = "AFKChamberRing"
	afkRing.Shape = Enum.PartType.Cylinder
	afkRing.Size = Vector3.new(0.35, 20, 20)
	afkRing.CFrame = CFrame.new(0, 0.6, 0) * CFrame.Angles(0, 0, math.rad(90))
	afkRing.Anchored = true
	afkRing.CanCollide = false
	afkRing.Material = Enum.Material.Glass
	afkRing.Color = Color3.fromRGB(205, 185, 130)
	afkRing.Transparency = 0.48
	afkRing.Parent = plaza

	local afkBb = Instance.new("BillboardGui")
	afkBb.Name = "AFKBillboard"
	afkBb.Size = UDim2.new(0, 280, 0, 56)
	afkBb.StudsOffset = Vector3.new(0, 5, 0)
	afkBb.AlwaysOnTop = false
	afkBb.MaxDistance = 50
	afkBb.Adornee = afkRing
	afkBb.Parent = afkRing

	local afkTitle = Instance.new("TextLabel")
	afkTitle.Size = UDim2.new(1, 0, 0, 26)
	afkTitle.BackgroundTransparency = 1
	afkTitle.FontFace = Font.fromEnum(Enum.Font.Bangers)
	afkTitle.Text = "🌙 CHAMBRE AFK COSMIQUE"
	afkTitle.TextColor3 = Color3.fromRGB(0, 255, 230)
	afkTitle.TextSize = 20
	afkTitle.TextStrokeTransparency = 0.2
	afkTitle.Parent = afkBb

	local afkSub = Instance.new("TextLabel")
	afkSub.Size = UDim2.new(1, 0, 0, 22)
	afkSub.Position = UDim2.new(0, 0, 0, 26)
	afkSub.BackgroundTransparency = 1
	afkSub.FontFace = Font.fromEnum(Enum.Font.FredokaOne)
	afkSub.Text = "+2 💎 & +12 XP / 10s (👑 Premium : +3 💎)"
	afkSub.TextColor3 = Color3.fromRGB(255, 220, 80)
	afkSub.TextSize = 13
	afkSub.TextStrokeTransparency = 0.25
	afkSub.Parent = afkBb

	-- KIOSQUE 1 (SECTEUR LIBRE 330° NORD-EST : 15, 0.5, -26) : BOUTIQUE VIP & COSMÉTIQUES 3D
	local shopKiosk = Instance.new("Model")
	shopKiosk.Name = "Kiosk_BoutiqueVIP"
	shopKiosk.Parent = plaza
	makeKioskZoneRing("ShopZoneRing", Vector3.new(15, 0.55, -26), Color3.fromRGB(255, 210, 40), 7.5, shopKiosk)

	local shopPed = Instance.new("Part")
	shopPed.Name = "ShopCenterPedestal"
	shopPed.Size = Vector3.new(5.2, 2.2, 5.2)
	shopPed.CFrame = CFrame.new(15, 1.6, -26)
	shopPed.Anchored = true
	shopPed.CanCollide = true
	attachTrellisMesh(shopPed, "flex_pedestal", Vector3.new(2.0, 1.0, 2.0), nil, Vector3.new(0, -1.1, 0))
	shopPed.Parent = shopKiosk

	local plazaChest = Instance.new("Part")
	plazaChest.Name = "CosmicLootChestLandmark"
	plazaChest.Size = Vector3.new(4.1, 3.9, 4.1)
	plazaChest.CFrame = CFrame.lookAt(Vector3.new(15, 2.7 + 1.95, -26), Vector3.new(0, 2.7 + 1.95, 0))
	plazaChest.Anchored = true
	plazaChest.CanCollide = true
	attachTrellisMesh(plazaChest, "cosmic_loot_chest", Vector3.new(1.15, 1.15, 1.15), nil, Vector3.new(0, -1.95, 0))
	plazaChest.Parent = shopKiosk

	local chestLight = Instance.new("PointLight")
	chestLight.Color = Color3.fromRGB(255, 220, 150)
	chestLight.Range = 14
	chestLight.Brightness = 0.9
	chestLight.Parent = plazaChest

	local chestBb = Instance.new("BillboardGui")
	chestBb.Size = UDim2.new(0, 240, 0, 48)
	chestBb.StudsOffset = Vector3.new(0, 3.8, 0)
	chestBb.MaxDistance = 45
	chestBb.Adornee = plazaChest
	chestBb.Parent = plazaChest

	local chestLbl = Instance.new("TextLabel")
	chestLbl.Size = UDim2.new(1, 0, 1, 0)
	chestLbl.BackgroundTransparency = 1
	chestLbl.FontFace = Font.fromEnum(Enum.Font.Bangers)
	chestLbl.Text = "💎 BOUTIQUE VIP & COSMÉTIQUES\n[TOUCHE E • PACKS & PASSES]"
	chestLbl.TextColor3 = Color3.fromRGB(255, 215, 0)
	chestLbl.TextSize = 16
	chestLbl.TextStrokeTransparency = 0.2
	chestLbl.Parent = chestBb

	local shopPrompt = Instance.new("ProximityPrompt")
	shopPrompt.Name = "ShopKioskPrompt"
	shopPrompt.ObjectText = "💎 Boutique VIP & Packs"
	shopPrompt.ActionText = "Ouvrir la Boutique"
	shopPrompt.HoldDuration = 0
	shopPrompt.MaxActivationDistance = 14
	shopPrompt.RequiresLineOfSight = false
	shopPrompt:SetAttribute("OpenDrawerTab", "Shop")
	shopPrompt.Parent = shopPed

	local showcaseCosmetics = {
		{ Name = "SpinningDisplay_Crown", Mesh = "cosmetic_vip_crown", Offset = Vector3.new(-4.8, 3.2, -1.5), Scale = Vector3.new(0.85, 0.85, 0.85) },
		{ Name = "SpinningDisplay_Wings", Mesh = "cosmetic_tachyon_wings", Offset = Vector3.new(4.8, 3.2, -1.5), Scale = Vector3.new(0.8, 0.8, 0.8) },
		{ Name = "SpinningDisplay_Halo", Mesh = "cosmetic_horizon_halo", Offset = Vector3.new(-4.8, 3.2, 3.2), Scale = Vector3.new(0.8, 0.8, 0.8) },
		{ Name = "SpinningDisplay_Omega", Mesh = "cosmetic_omega_drone", Offset = Vector3.new(4.8, 3.2, 3.2), Scale = Vector3.new(0.85, 0.85, 0.85) },
	}
	for _, sc in ipairs(showcaseCosmetics) do
		local dp = Instance.new("Part")
		dp.Name = sc.Name
		dp.Size = Vector3.new(1.8, 1.8, 1.8)
		dp.CFrame = CFrame.new(Vector3.new(15, 0, -26) + sc.Offset)
		dp.Anchored = true
		dp.CanCollide = false
		attachTrellisMesh(dp, sc.Mesh, sc.Scale)
		dp.Parent = shopKiosk
	end

	-- KIOSQUE 2 (SECTEUR LIBRE 210° SUD-EST : 15, 0.5, 26) : FORGE & FUSION 5->1
	local forgeKiosk = Instance.new("Model")
	forgeKiosk.Name = "Kiosk_Forge"
	forgeKiosk.Parent = plaza
	makeKioskZoneRing("ForgeZoneRing", Vector3.new(15, 0.55, 26), Color3.fromRGB(255, 110, 40), 7.0, forgeKiosk)

	local forgePed = Instance.new("Part")
	forgePed.Name = "ForgePedestal"
	forgePed.Size = Vector3.new(5.6, 2.4, 5.6)
	forgePed.CFrame = CFrame.new(15, 1.7, 26)
	forgePed.Anchored = true
	forgePed.CanCollide = true
	attachTrellisMesh(forgePed, "flex_pedestal", Vector3.new(2.2, 1.1, 2.2), nil, Vector3.new(0, -1.2, 0))
	forgePed.Parent = forgeKiosk

	local forgeCore = Instance.new("Part")
	forgeCore.Name = "SpinningDisplay_ForgeCore"
	forgeCore.Size = Vector3.new(5.2, 6.0, 5.2)
	forgeCore.CFrame = CFrame.new(15, 2.9, 26)
	forgeCore.Anchored = true
	forgeCore.CanCollide = false
	attachTrellisMesh(forgeCore, "kiosk_forge_reactor", Vector3.new(0.95, 0.95, 0.95))
	forgeCore.Parent = forgeKiosk

	local forgeCollider = Instance.new("Part")
	forgeCollider.Name = "ForgeCoreCollider"
	forgeCollider.Size = Vector3.new(5.2, 6.1, 5.2)
	forgeCollider.CFrame = CFrame.new(15, 2.9 + 3.05, 26)
	forgeCollider.Anchored = true
	forgeCollider.CanCollide = true
	forgeCollider.CanQuery = false
	forgeCollider.CanTouch = false
	forgeCollider.Transparency = 1
	forgeCollider.Parent = forgeKiosk

	local forgeLight = Instance.new("PointLight")
	forgeLight.Color = Color3.fromRGB(255, 185, 120)
	forgeLight.Range = 14
	forgeLight.Brightness = 0.9
	forgeLight.Parent = forgeCore

	local forgeBb = Instance.new("BillboardGui")
	forgeBb.Size = UDim2.new(0, 240, 0, 48)
	forgeBb.StudsOffset = Vector3.new(0, 3.8, 0)
	forgeBb.MaxDistance = 45
	forgeBb.Adornee = forgeCore
	forgeBb.Parent = forgeCore

	local forgeLbl = Instance.new("TextLabel")
	forgeLbl.Size = UDim2.new(1, 0, 1, 0)
	forgeLbl.BackgroundTransparency = 1
	forgeLbl.FontFace = Font.fromEnum(Enum.Font.Bangers)
	forgeLbl.Text = "⚒️ FORGE QUANTIQUE (FUSION 5→1)\n[TOUCHE E • MUTATIONS & PURETÉ]"
	forgeLbl.TextColor3 = Color3.fromRGB(255, 165, 60)
	forgeLbl.TextSize = 16
	forgeLbl.TextStrokeTransparency = 0.2
	forgeLbl.Parent = forgeBb

	local forgePrompt = Instance.new("ProximityPrompt")
	forgePrompt.Name = "ForgeKioskPrompt"
	forgePrompt.ObjectText = "⚒️ Forge & Fusion 5→1"
	forgePrompt.ActionText = "Ouvrir la Forge"
	forgePrompt.HoldDuration = 0
	forgePrompt.MaxActivationDistance = 14
	forgePrompt.RequiresLineOfSight = false
	forgePrompt:SetAttribute("OpenDrawerTab", "Forge")
	forgePrompt.Parent = forgePed

	-- KIOSQUE 3 (SECTEUR LIBRE 150° SUD-OUEST : -15, 0.5, 26) : PORTAIL DIMENSIONNEL & ASCENSION
	local portalKiosk = Instance.new("Model")
	portalKiosk.Name = "Kiosk_Portal"
	portalKiosk.Parent = plaza
	makeKioskZoneRing("PortalZoneRing", Vector3.new(-15, 0.55, 26), Color3.fromRGB(160, 70, 255), 7.0, portalKiosk)

	local portalCF = CFrame.lookAt(Vector3.new(-15, 0.5, 26), Vector3.new(0, 0.5, 0))
	local portalFrame = Instance.new("Part")
	portalFrame.Name = "PortalGateMesh"
	portalFrame.Size = Vector3.new(10.6, 10.5, 6.2)
	portalFrame.CFrame = portalCF
	portalFrame.Anchored = true
	portalFrame.CanCollide = false
	attachTrellisMesh(portalFrame, "kiosk_dimension_portal", Vector3.new(1.75, 1.75, 1.75))
	portalFrame.Parent = portalKiosk

	local portalColliders = {
		{ Name = "PortalBaseCollider", Size = Vector3.new(10.6, 1.8, 6.2), Offset = Vector3.new(0, 0.9, 0) },
		{ Name = "PortalPillarCollider_Left", Size = Vector3.new(2.0, 8.0, 2.0), Offset = Vector3.new(-4.2, 5.8, 0) },
		{ Name = "PortalPillarCollider_Right", Size = Vector3.new(2.0, 8.0, 2.0), Offset = Vector3.new(4.2, 5.8, 0) },
		{ Name = "PortalTopCollider", Size = Vector3.new(7.0, 1.8, 2.0), Offset = Vector3.new(0, 9.7, 0) },
		{ Name = "PortalCoreCollider", Size = Vector3.new(3.6, 3.6, 3.6), Offset = Vector3.new(0, 5.5, 0) },
	}
	for _, pc in ipairs(portalColliders) do
		local col = Instance.new("Part")
		col.Name = pc.Name
		col.Size = pc.Size
		col.CFrame = portalCF * CFrame.new(pc.Offset)
		col.Anchored = true
		col.CanCollide = true
		col.CanQuery = false
		col.CanTouch = false
		col.Transparency = 1
		col.Parent = portalKiosk
	end

	local portalCore = Instance.new("Part")
	portalCore.Name = "SpinningDisplay_PortalCore"
	portalCore.Size = Vector3.new(3.8, 3.8, 3.8)
	portalCore.CFrame = portalCF * CFrame.new(0, 5.5, 0)
	portalCore.Anchored = true
	portalCore.CanCollide = false
	attachTrellisMesh(portalCore, "bh_multiverse_web", Vector3.new(0.85, 0.85, 0.85))
	portalCore.Parent = portalKiosk

	local portalLight = Instance.new("PointLight")
	portalLight.Color = Color3.fromRGB(190, 165, 235)
	portalLight.Range = 14
	portalLight.Brightness = 0.9
	portalLight.Parent = portalCore

	local portalBb = Instance.new("BillboardGui")
	portalBb.Size = UDim2.new(0, 240, 0, 48)
	portalBb.StudsOffset = Vector3.new(0, 5.8, 0)
	portalBb.MaxDistance = 45
	portalBb.Adornee = portalCore
	portalBb.Parent = portalCore

	local portalLbl = Instance.new("TextLabel")
	portalLbl.Size = UDim2.new(1, 0, 1, 0)
	portalLbl.BackgroundTransparency = 1
	portalLbl.FontFace = Font.fromEnum(Enum.Font.Bangers)
	portalLbl.Text = "🌌 PORTAIL DES 15 DIMENSIONS\n[TOUCHE E • VOYAGER]"
	portalLbl.TextColor3 = Color3.fromRGB(190, 120, 255)
	portalLbl.TextSize = 16
	portalLbl.TextStrokeTransparency = 0.2
	portalLbl.Parent = portalBb

	local portalPrompt = Instance.new("ProximityPrompt")
	portalPrompt.Name = "PortalKioskPrompt"
	portalPrompt.ObjectText = "🌌 Portail des Dimensions"
	portalPrompt.ActionText = "Ouvrir le Portail"
	portalPrompt.HoldDuration = 0
	portalPrompt.MaxActivationDistance = 14
	portalPrompt.RequiresLineOfSight = false
	portalPrompt:SetAttribute("OpenDrawerTab", "Dimensions")
	portalPrompt.Parent = portalCore

	-- KIOSQUE 4 (SECTEUR LIBRE 30° NORD-OUEST : -15, 0.5, -26) : TOTEM x2 LUCK
	makeKioskZoneRing("TotemZoneRing", Vector3.new(-15, 0.55, -26), Color3.fromRGB(165, 130, 210), 6.0, plaza)
	local totem = Instance.new("Part")
	totem.Name = "ServerLuckTotem"
	totem.Size = Vector3.new(5.4, 10.0, 5.4)
	totem.CFrame = CFrame.new(-15, 5.5, -26)
	totem.Anchored = true
	totem.CanCollide = true
	totem.Material = Enum.Material.SmoothPlastic
	totem.Color = Color3.fromRGB(165, 130, 210)
	attachTrellisMesh(totem, "server_luck_totem", Vector3.new(0.85, 1.0, 0.85), nil, Vector3.new(0, -5.0, 0))
	totem.Parent = plaza

	local tBb = Instance.new("BillboardGui")
	tBb.Name = "TotemBillboard"
	tBb.Size = UDim2.new(0, 260, 0, 56)
	tBb.StudsOffset = Vector3.new(0, 5.8, 0)
	tBb.AlwaysOnTop = false
	tBb.MaxDistance = 45
	tBb.Adornee = totem
	tBb.Parent = totem

	local tLbl = Instance.new("TextLabel")
	tLbl.Name = "StatusLabel"
	tLbl.Size = UDim2.new(1, 0, 1, 0)
	tLbl.BackgroundTransparency = 1
	tLbl.FontFace = Font.fromEnum(Enum.Font.Bangers)
	local monSrc = fs.isFile("src/ReplicatedStorage/CosmicConfig/MonetizationConfig.luau")
		and fs.readFile("src/ReplicatedStorage/CosmicConfig/MonetizationConfig.luau")
		or ""
	local totemPriceStr = string.match(monSrc, "ServerSuperLuckTotem%s*=%s*.-PriceRobux%s*=%s*(%d+)")
	local totemPrice = tonumber(totemPriceStr) or 149
	tLbl.Text = string.format("🗿 TOTEM SERVEUR (%d R$)\nx2 LUCK & CRISTAUX (10 MIN)", totemPrice)
	tLbl.TextColor3 = Color3.fromRGB(255, 215, 0)
	tLbl.TextSize = 16
	tLbl.TextStrokeTransparency = 0.2
	tLbl.Parent = tBb

	local tPrompt = Instance.new("ProximityPrompt")
	tPrompt.Name = "TotemPrompt"
	tPrompt.ObjectText = "🗿 Totem Serveur x2 Luck"
	tPrompt.ActionText = string.format("Activer x2 Serveur 10m (%d R$)", totemPrice)
	tPrompt.HoldDuration = 0.2
	tPrompt.MaxActivationDistance = 14
	tPrompt.RequiresLineOfSight = false
	tPrompt.Parent = totem

	local sFrameCF = CFrame.lookAt(Vector3.new(42, 0.5, 0), Vector3.new(0, 0.5, 0))
	local boardMesh = Instance.new("Part")
	boardMesh.Name = "LeaderboardFrameMesh"
	boardMesh.Size = Vector3.new(15.2, 11.7, 4.1)
	boardMesh.CFrame = sFrameCF
	boardMesh.Anchored = true
	boardMesh.CanCollide = false
	attachTrellisMesh(boardMesh, "leaderboard_frame_v2", Vector3.new(1.18, 1.06, 1.0))
	boardMesh.Parent = plaza

	local boardCol = Instance.new("Part")
	boardCol.Name = "ServerLeaderboardBoard_Collider"
	boardCol.Size = Vector3.new(15.2, 11.6, 2.0)
	boardCol.CFrame = sFrameCF * CFrame.new(0, 5.8, 0.55)
	boardCol.Anchored = true
	boardCol.CanCollide = true
	boardCol.CanQuery = false
	boardCol.CanTouch = false
	boardCol.Transparency = 1
	boardCol.Parent = plaza

	local board = Instance.new("Part")
	board.Name = "ServerLeaderboardBoard"
	board.Size = Vector3.new(10.0, 5.8, 0.16)
	board.CFrame = sFrameCF * CFrame.new(0, 6.52, -0.58)
	board.Anchored = true
	board.CanCollide = false
	board.Transparency = 0.05
	board.Material = Enum.Material.SmoothPlastic
	board.Color = Color3.fromRGB(16, 10, 28)
	board.Parent = plaza

	local sGui = Instance.new("SurfaceGui")
	sGui.Name = "BoardGui"
	sGui.Face = Enum.NormalId.Front
	sGui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	sGui.LightInfluence = 0.1
	sGui.CanvasSize = Vector2.new(460, 340)
	sGui.Parent = board

	local sBg = Instance.new("Frame")
	sBg.Size = UDim2.new(1, 0, 1, 0)
	sBg.BackgroundColor3 = Color3.fromRGB(16, 10, 28)
	sBg.Parent = sGui

	local sTitle = Instance.new("TextLabel")
	sTitle.Size = UDim2.new(1, 0, 0, 48)
	sTitle.BackgroundColor3 = Color3.fromRGB(45, 22, 80)
	sTitle.FontFace = Font.fromEnum(Enum.Font.Bangers)
	sTitle.Text = "🏆 CLASSEMENT SERVEUR (OR/MIN)"
	sTitle.TextColor3 = Color3.fromRGB(255, 215, 0)
	sTitle.TextSize = 26
	sTitle.Parent = sBg

	local sBody = Instance.new("TextLabel")
	sBody.Name = "RowsLabel"
	sBody.Size = UDim2.new(1, -24, 1, -56)
	sBody.Position = UDim2.new(0, 12, 0, 52)
	sBody.BackgroundTransparency = 1
	sBody.FontFace = Font.fromEnum(Enum.Font.FredokaOne)
	sBody.Text = "En attente de joueurs...\nRejoignez une station pour apparaître ici !"
	sBody.TextColor3 = Color3.fromRGB(235, 230, 255)
	sBody.TextSize = 20
	sBody.TextYAlignment = Enum.TextYAlignment.Top
	sBody.TextXAlignment = Enum.TextXAlignment.Left
	sBody.Parent = sBg

	-- 3 Panneaux Panoramiques Globaux (Galerie Ouest 90° dégagée : arc sans chevauchement)
	local globalBoardDefs = {
		{
			Name = "GlobalLeaderboard_Power",
			Pos = Vector3.new(-40, 6.8, -16),
			Title = "🏆 TOP PUISSANCE (GPM)",
			TitleColor = Color3.fromRGB(255, 215, 0),
			HeaderBg = Color3.fromRGB(60, 42, 10),
		},
		{
			Name = "GlobalLeaderboard_Codex",
			Pos = Vector3.new(-44, 6.8, 0),
			Title = "📖 TOP CODEX / 1365",
			TitleColor = Color3.fromRGB(0, 240, 255),
			HeaderBg = Color3.fromRGB(14, 48, 72),
		},
		{
			Name = "GlobalLeaderboard_Explorer",
			Pos = Vector3.new(-40, 6.8, 16),
			Title = "🌌 TOP EXPLORATEURS",
			TitleColor = Color3.fromRGB(210, 120, 255),
			HeaderBg = Color3.fromRGB(52, 20, 88),
		},
	}

	for _, gbDef in ipairs(globalBoardDefs) do
		local frameCF = CFrame.lookAt(Vector3.new(gbDef.Pos.X, 0.5, gbDef.Pos.Z), Vector3.new(0, 0.5, 0))
		local gbMesh = Instance.new("Part")
		gbMesh.Name = gbDef.Name .. "_FrameMesh"
		gbMesh.Size = Vector3.new(14.0, 11.7, 4.1)
		gbMesh.CFrame = frameCF
		gbMesh.Anchored = true
		gbMesh.CanCollide = false
		attachTrellisMesh(gbMesh, "leaderboard_frame_v2", Vector3.new(1.08, 1.06, 1.0))
		gbMesh.Parent = plaza

		local gbCol = Instance.new("Part")
		gbCol.Name = gbDef.Name .. "_Collider"
		gbCol.Size = Vector3.new(14.0, 11.6, 2.0)
		gbCol.CFrame = frameCF * CFrame.new(0, 5.8, 0.55)
		gbCol.Anchored = true
		gbCol.CanCollide = true
		gbCol.CanQuery = false
		gbCol.CanTouch = false
		gbCol.Transparency = 1
		gbCol.Parent = plaza

		local gb = Instance.new("Part")
		gb.Name = gbDef.Name
		gb.Size = Vector3.new(9.2, 5.8, 0.16)
		gb.CFrame = frameCF * CFrame.new(0, 6.52, -0.58)
		gb.Anchored = true
		gb.CanCollide = false
		gb.Transparency = 0.05
		gb.Material = Enum.Material.SmoothPlastic
		gb.Color = Color3.fromRGB(14, 18, 26)
		gb.Parent = plaza

		local gbGui = Instance.new("SurfaceGui")
		gbGui.Name = "BoardGui"
		gbGui.Face = Enum.NormalId.Front
		gbGui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
		gbGui.LightInfluence = 0.1
		gbGui.CanvasSize = Vector2.new(440, 360)
		gbGui.Parent = gb

		local gbBg = Instance.new("Frame")
		gbBg.Size = UDim2.new(1, 0, 1, 0)
		gbBg.BackgroundColor3 = Color3.fromRGB(14, 10, 26)
		gbBg.Parent = gbGui

		local gbTitle = Instance.new("TextLabel")
		gbTitle.Name = "TitleLabel"
		gbTitle.Size = UDim2.new(1, 0, 0, 50)
		gbTitle.BackgroundColor3 = gbDef.HeaderBg
		gbTitle.FontFace = Font.fromEnum(Enum.Font.Bangers)
		gbTitle.Text = gbDef.Title
		gbTitle.TextColor3 = gbDef.TitleColor
		gbTitle.TextSize = 26
		gbTitle.Parent = gbBg

		local gbStatus = Instance.new("TextLabel")
		gbStatus.Name = "StatusLabel"
		gbStatus.Size = UDim2.new(1, -16, 0, 22)
		gbStatus.Position = UDim2.new(0, 8, 0, 52)
		gbStatus.BackgroundTransparency = 1
		gbStatus.FontFace = Font.fromEnum(Enum.Font.FredokaOne)
		gbStatus.Text = "🌐 CLASSEMENT MONDIAL (TOP 8)"
		gbStatus.TextColor3 = Color3.fromRGB(170, 220, 255)
		gbStatus.TextSize = 14
		gbStatus.Parent = gbBg

		local gbBody = Instance.new("TextLabel")
		gbBody.Name = "RowsLabel"
		gbBody.Size = UDim2.new(1, -24, 1, -80)
		gbBody.Position = UDim2.new(0, 12, 0, 76)
		gbBody.BackgroundTransparency = 1
		gbBody.FontFace = Font.fromEnum(Enum.Font.FredokaOne)
		gbBody.Text = "Connexion au classement mondial...\nTop 8 joueurs affichés ici."
		gbBody.TextColor3 = Color3.fromRGB(235, 230, 255)
		gbBody.TextSize = 18
		gbBody.LineHeight = 1.24
		gbBody.TextTruncate = Enum.TextTruncate.AtEnd
		gbBody.TextYAlignment = Enum.TextYAlignment.Top
		gbBody.TextXAlignment = Enum.TextXAlignment.Left
		gbBody.Parent = gbBg
	end

	local archivePed = Instance.new("Part")
	archivePed.Name = "ArchiveDronePedestal"
	archivePed.Size = Vector3.new(4.2, 1.87, 4.2)
	archivePed.CFrame = CFrame.new(35, 0.5 + 0.935, -11)
	archivePed.Anchored = true
	archivePed.CanCollide = true
	attachTrellisMesh(archivePed, "flex_pedestal", Vector3.new(1.6, 0.85, 1.6), nil, Vector3.new(0, -0.935, 0))
	archivePed.Parent = plaza

	local archiveCol = Instance.new("Part")
	archiveCol.Name = "ArchiveDroneCollider"
	archiveCol.Size = Vector3.new(2.8, 2.3, 2.8)
	archiveCol.CFrame = CFrame.new(35, 4.0 + 1.15, -11)
	archiveCol.Anchored = true
	archiveCol.CanCollide = true
	archiveCol.CanQuery = false
	archiveCol.CanTouch = false
	archiveCol.Transparency = 1
	archiveCol.Parent = plaza

	local archiveDrone = Instance.new("Part")
	archiveDrone.Name = "SpinningDisplay_ArchiveDrone"
	archiveDrone.Size = Vector3.new(2.4, 2.4, 2.4)
	archiveDrone.CFrame = CFrame.new(35, 4.0, -11)
	archiveDrone.Anchored = true
	archiveDrone.CanCollide = false
	attachTrellisMesh(archiveDrone, "archive_drone", Vector3.new(0.95, 0.95, 0.95))
	archiveDrone.Parent = plaza

	local archBb = Instance.new("BillboardGui")
	archBb.Size = UDim2.new(0, 220, 0, 44)
	archBb.StudsOffset = Vector3.new(0, 2.8, 0)
	archBb.MaxDistance = 45
	archBb.Adornee = archiveDrone
	archBb.Parent = archiveDrone

	local archLbl = Instance.new("TextLabel")
	archLbl.Size = UDim2.new(1, 0, 1, 0)
	archLbl.BackgroundTransparency = 1
	archLbl.FontFace = Font.fromEnum(Enum.Font.Bangers)
	archLbl.Text = "📖 ARCHIVES DU CODEX\n[TOUCHE E • RÉCOMPENSES]"
	archLbl.TextColor3 = Color3.fromRGB(0, 255, 210)
	archLbl.TextSize = 15
	archLbl.TextStrokeTransparency = 0.2
	archLbl.Parent = archBb

	local codexPrompt = Instance.new("ProximityPrompt")
	codexPrompt.Name = "CodexKioskPrompt"
	codexPrompt.ObjectText = "📖 Archives du Codex"
	codexPrompt.ActionText = "Ouvrir le Codex"
	codexPrompt.HoldDuration = 0
	codexPrompt.MaxActivationDistance = 12
	codexPrompt.RequiresLineOfSight = false
	codexPrompt:SetAttribute("OpenModal", "Codex")
	codexPrompt.Parent = archivePed

	local expPed = Instance.new("Part")
	expPed.Name = "ExpeditionsTerminalPedestal"
	expPed.Size = Vector3.new(4.2, 1.87, 4.2)
	expPed.CFrame = CFrame.new(35, 0.5 + 0.935, 11)
	expPed.Anchored = true
	expPed.CanCollide = true
	attachTrellisMesh(expPed, "flex_pedestal", Vector3.new(1.6, 0.85, 1.6), nil, Vector3.new(0, -0.935, 0))
	expPed.Parent = plaza

	local expCol = Instance.new("Part")
	expCol.Name = "ExpeditionsBeaconCollider"
	expCol.Size = Vector3.new(2.8, 2.3, 2.8)
	expCol.CFrame = CFrame.new(35, 4.0 + 1.15, 11)
	expCol.Anchored = true
	expCol.CanCollide = true
	expCol.CanQuery = false
	expCol.CanTouch = false
	expCol.Transparency = 1
	expCol.Parent = plaza

	local expBeacon = Instance.new("Part")
	expBeacon.Name = "SpinningDisplay_ExpeditionsBeacon"
	expBeacon.Size = Vector3.new(2.4, 2.4, 2.4)
	expBeacon.CFrame = CFrame.new(35, 4.0, 11)
	expBeacon.Anchored = true
	expBeacon.CanCollide = false
	attachTrellisMesh(expBeacon, "archive_drone", Vector3.new(0.95, 0.95, 0.95), Vector3.new(0.3, 0.85, 1.0))
	expBeacon.Parent = plaza

	local expBb = Instance.new("BillboardGui")
	expBb.Size = UDim2.new(0, 230, 0, 44)
	expBb.StudsOffset = Vector3.new(0, 2.8, 0)
	expBb.MaxDistance = 45
	expBb.Adornee = expBeacon
	expBb.Parent = expBeacon

	local expLbl = Instance.new("TextLabel")
	expLbl.Size = UDim2.new(1, 0, 1, 0)
	expLbl.BackgroundTransparency = 1
	expLbl.FontFace = Font.fromEnum(Enum.Font.Bangers)
	expLbl.Text = "🚀 EXPÉDITIONS SPATIALES\n[TOUCHE E • RÉSONANCE]"
	expLbl.TextColor3 = Color3.fromRGB(0, 225, 255)
	expLbl.TextSize = 15
	expLbl.TextStrokeTransparency = 0.2
	expLbl.Parent = expBb

	local expPrompt = Instance.new("ProximityPrompt")
	expPrompt.Name = "ExpeditionsKioskPrompt"
	expPrompt.ObjectText = "🚀 Terminal d'Expéditions"
	expPrompt.ActionText = "Ouvrir les Expéditions"
	expPrompt.HoldDuration = 0
	expPrompt.MaxActivationDistance = 12
	expPrompt.RequiresLineOfSight = false
	expPrompt:SetAttribute("OpenModal", "Expeditions")
	expPrompt.Parent = expPed

	plaza.Parent = ws
	for _, persistName in ipairs({ "CosmicStation", "CosmicStation_2", "CosmicStation_3", "CosmicStation_4", "CosmicStation_5", "CosmicStation_6", "CentralPlaza" }) do
		local m = ws:FindFirstChild(persistName)
		if m then
			pcall(function()
				m.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
			end)
		end
	end
	print("  [OK] Hexagonal 6 CosmicStations + 4 Kiosks CentralPlaza baked successfully!")

	-- =========================================================================
	-- 1B. TERRAIN LUNAIRE SPATIAL SOLIDE (1000x1000) & SKYBOX ESPACE PROFOND
	-- =========================================================================
	local oldBaseplate = ws:FindFirstChild("Baseplate")
	if oldBaseplate then
		oldBaseplate.Parent = nil
	end
	local oldLunar = ws:FindFirstChild("SpatialLunarTerrain")
	if oldLunar then
		oldLunar.Parent = nil
	end

	local lunarModel = Instance.new("Model")
	lunarModel.Name = "SpatialLunarTerrain"

	local lunarPart = Instance.new("Part")
	lunarPart.Name = "Island_Spatial_LunarHub_Terrain"
	lunarPart.Anchored = true
	lunarPart.CanCollide = false
	lunarPart.CanQuery = false
	lunarPart.Locked = true
	lunarPart.Size = Vector3.new(2, 2, 2)
	lunarPart.CFrame = CFrame.new(0, -57.75, 0)
	lunarPart.Material = Enum.Material.SmoothPlastic
	lunarPart.Color = Color3.fromRGB(235, 230, 255)

	local lunarMesh = Instance.new("SpecialMesh")
	lunarMesh.MeshType = Enum.MeshType.FileMesh
	local okLunarMap, lunarAssetMap = pcall(function()
		return require("../src/ReplicatedStorage/CosmicConfig/TrellisAssetMap")
	end)
	lunarMesh.MeshId = if okLunarMap and lunarAssetMap
		then lunarAssetMap.Resolve("island_spatial_lunarhub_terrain.mesh")
		else "rbxassetid://98638264399626"
	lunarMesh.TextureId = if okLunarMap and lunarAssetMap
		then lunarAssetMap.Resolve("island_spatial_lunarhub_atlas.png")
		else "rbxassetid://113160347963524"
	lunarMesh.Scale = Vector3.new(0.72, 0.72, 0.72)
	local lunarCenterY = if okLunarMap and lunarAssetMap and lunarAssetMap.GetCenterOffsetY
		then lunarAssetMap.GetCenterOffsetY("island_spatial_lunarhub_terrain.mesh", lunarMesh.Scale.Y)
		else 51.2419
	lunarMesh.Offset = Vector3.new(0, lunarCenterY, 0)
	lunarMesh.Parent = lunarPart
	lunarPart.Parent = lunarModel

	-- Surface solide sous le plateau central (310x2x310, top à Y=-0.60 juste sous le visuel 4K à Y=-0.50)
	local lunarCollider = Instance.new("Part")
	lunarCollider.Name = "LunarHubCollider"
	lunarCollider.Anchored = true
	lunarCollider.CanCollide = true
	lunarCollider.CanQuery = true
	lunarCollider.Locked = false
	lunarCollider.Transparency = 0
	lunarCollider.Material = Enum.Material.Slate
	lunarCollider.Color = Color3.fromRGB(195, 198, 225)
	lunarCollider.Size = Vector3.new(310, 2, 310)
	lunarCollider.CFrame = CFrame.new(0, -1.60, 0)
	lunarCollider.Parent = lunarModel

	-- Coque de collision 3D invisible sur les cratères & monts extérieurs (720x720)
	local shellFolder = Instance.new("Folder")
	shellFolder.Name = "TerrainColliderShell"
	shellFolder.Parent = lunarModel

	local outerSlices = require("./lunar_colliders")
	for idx, sl in ipairs(outerSlices) do
		local p = Instance.new("Part")
		p.Name = "TerrainSlice_" .. idx
		p.Anchored = true
		p.CanCollide = true
		p.CanQuery = true
		p.Locked = false
		p.Transparency = 1
		p.Material = Enum.Material.Slate
		p.Color = Color3.fromRGB(148, 154, 166)
		local wy = (sl[2] + 78.80) * 0.72 - 57.61
		p.CFrame = CFrame.new(sl[1] * 0.72, wy, sl[3] * 0.72)
		p.Size = Vector3.new(sl[4] * 0.72, sl[5] * 0.72, sl[6] * 0.72)
		p.Parent = shellFolder
	end

	lunarModel.Parent = ws
	print("  [OK] SpatialLunarTerrain compact (0.72x, " .. (#outerSlices + 1) .. " colliders) baked into Workspace!")

	-- =========================================================================
	-- 1C. DÉCORS DU LORE (AN 3042) : PYLÔNES, BALISES, RELAIS & CRISTAUX
	-- =========================================================================
	local oldDecor = ws:FindFirstChild("LoreDecor")
	if oldDecor then
		oldDecor.Parent = nil
	end
	local decorModel = Instance.new("Model")
	decorModel.Name = "LoreDecor"

	-- 6 Pylônes Stabilisateurs d'Observatoire dans les 6 secteurs libres (R = 78)
	for i = 1, 6 do
		local theta = math.rad(30 + (i - 1) * 60)
		local pos = Vector3.new(-78 * math.sin(theta), -0.60 + 7.0, -78 * math.cos(theta))
		local pylon = Instance.new("Part")
		pylon.Name = "GravityPylon_" .. i
		pylon.Size = Vector3.new(7.4, 14.0, 7.4)
		pylon.CFrame = CFrame.lookAt(pos, Vector3.new(0, -0.60 + 7.0, 0))
		pylon.Anchored = true
		pylon.CanCollide = true
		attachTrellisMesh(pylon, "decor_gravity_pylon", Vector3.new(1, 1, 1), nil, Vector3.new(0, -7.0, 0))
		pylon.Parent = decorModel

		local pl = Instance.new("PointLight")
		pl.Color = Color3.fromRGB(255, 225, 180)
		pl.Range = 16
		pl.Brightness = 0.65
		pl.Parent = pylon
	end

	-- 12 Balises d'Ingénieur 3042 bordant les 6 ponts sur la Plaza (R = 51.5, Y = 0.5, ±6.6)
	for i = 1, 6 do
		local theta = math.rad((i - 1) * 60)
		local bridgeEdgeCF = CFrame.new(-51.5 * math.sin(theta), 0, -51.5 * math.cos(theta)) * CFrame.Angles(0, theta, 0)
		for sideIdx, side in ipairs({ -6.6, 6.6 }) do
			local lampIdx = (i - 1) * 2 + sideIdx
			local lamp = Instance.new("Part")
			lamp.Name = "EngineerLamp_" .. lampIdx
			lamp.Size = Vector3.new(2.6, 13.8, 3.0)
			lamp.CFrame = bridgeEdgeCF * CFrame.new(side, 0.5 + 6.9, 0) * CFrame.Angles(0, side < 0 and math.rad(90) or math.rad(-90), 0)
			lamp.Anchored = true
			lamp.CanCollide = true
			attachTrellisMesh(lamp, "decor_space_lamp_v2", Vector3.new(1.85, 1.85, 1.85), nil, Vector3.new(0, -6.9, 0))
			lamp.Parent = decorModel

			local lampPostCol = Instance.new("Part")
			lampPostCol.Name = "EngineerLamp_" .. lampIdx .. "_PostCollider"
			lampPostCol.Size = Vector3.new(2.6, 13.8, 2.6)
			lampPostCol.CFrame = lamp.CFrame * CFrame.new(0, 0, -1.3)
			lampPostCol.Anchored = true
			lampPostCol.CanCollide = true
			lampPostCol.CanQuery = false
			lampPostCol.CanTouch = false
			lampPostCol.Transparency = 1
			lampPostCol.Parent = decorModel

			local ll = Instance.new("PointLight")
			ll.Color = Color3.fromRGB(255, 228, 185)
			ll.Range = 22
			ll.Brightness = 0.85
			ll.Parent = lamp
		end
	end

	-- 4 Relais d'Écoute A.R.C.H.I.V.E. sur les cratères extérieurs (R = 152, entre axes des stations)
	local radarAngles = { 30, 150, 210, 330 }
	for idx, deg in ipairs(radarAngles) do
		local rad = math.rad(deg)
		local pos = Vector3.new(-152 * math.sin(rad), -0.60 + 5.0, -152 * math.cos(rad))
		local dish = Instance.new("Part")
		dish.Name = "ArchiveRadarDish_" .. idx
		dish.Size = Vector3.new(7.5, 10.0, 6.5)
		dish.CFrame = CFrame.lookAt(pos, Vector3.new(0, -0.60 + 5.0, 0))
		dish.Anchored = true
		dish.CanCollide = true
		attachTrellisMesh(dish, "decor_radar_dish", Vector3.new(1, 1, 1), nil, Vector3.new(0, -5.0, 0))
		dish.Parent = decorModel
	end

	-- 12 Amas de Rochers Lunaires (2 par secteur libre à R = 128..144)
	for i = 1, 12 do
		local sectorAngle = 30 + math.floor((i - 1) / 2) * 60
		local offsetDeg = (i % 2 == 0) and 11 or -11
		local rad = math.rad(sectorAngle + offsetDeg)
		local rDist = (i % 2 == 0) and 128 or 144
		local sc = (i % 3 == 0) and 1.3 or 1.0
		local halfH = 2.75 * sc
		local pos = Vector3.new(-rDist * math.sin(rad), -0.60 + halfH, -rDist * math.cos(rad))
		local rock = Instance.new("Part")
		rock.Name = "LunarCrystalCluster_" .. i
		rock.Size = Vector3.new(5.5 * sc, 5.5 * sc, 3.5 * sc)
		rock.CFrame = CFrame.new(pos) * CFrame.Angles(0, rad + math.rad(i * 47), 0)
		rock.Anchored = true
		rock.CanCollide = true
		attachTrellisMesh(rock, "decor_lunar_rock_cluster", Vector3.new(sc, sc, sc), nil, Vector3.new(0, -halfH, 0))
		rock.Parent = decorModel
	end

	decorModel.Parent = ws
	print("  [OK] LoreDecor (6 Pylônes, 12 Balises, 4 Radars, 12 Rochers) baked into Workspace!")

	local lighting = game:GetService("Lighting")
	if lighting then
		lighting.ClockTime = 14
		lighting.TimeOfDay = "14:00:00"
		lighting.Brightness = 2.2
		lighting.Ambient = Color3.fromRGB(135, 130, 185)
		lighting.OutdoorAmbient = Color3.fromRGB(155, 150, 210)
		lighting.ColorShift_Top = Color3.fromRGB(185, 215, 255)
		lighting.ColorShift_Bottom = Color3.fromRGB(120, 90, 210)
		lighting.FogEnd = 100000

		for _, lc in ipairs(lighting:GetChildren()) do
			if lc.ClassName == "Sky" or lc.ClassName == "Atmosphere" or lc.ClassName == "ColorCorrectionEffect" or lc.Name == "LunarBloom" or lc.Name == "SpaceContrast" then
				lc.Parent = nil
			end
		end

		local sky = Instance.new("Sky")
		sky.Name = "DeepSpaceSky"
		sky.SkyboxBk = "rbxassetid://71736637920613"
		sky.SkyboxDn = "rbxassetid://99306027887153"
		sky.SkyboxFt = "rbxassetid://82701233962246"
		sky.SkyboxLf = "rbxassetid://106766469955178"
		sky.SkyboxRt = "rbxassetid://135318306260461"
		sky.SkyboxUp = "rbxassetid://106217212562488"
		sky.StarCount = 6000
		sky.CelestialBodiesShown = true
		sky.MoonAngularSize = 14
		sky.Parent = lighting

		local bloom = Instance.new("BloomEffect")
		bloom.Name = "LunarBloom"
		bloom.Intensity = 0.28
		bloom.Size = 20
		bloom.Threshold = 1.15
		bloom.Parent = lighting

		local cc = Instance.new("ColorCorrectionEffect")
		cc.Name = "SpaceContrast"
		cc.Contrast = 0.12
		cc.Saturation = 0.28
		cc.Brightness = 0.05
		cc.TintColor = Color3.fromRGB(248, 244, 255)
		cc.Parent = lighting

		print("  [OK] Nébuleuse Galactique Lumineuse (Sky + Atmosphere + Lighting Candy) baked!")
	end
end

-- =========================================================================
-- 2. SYNCHRONISATION DES SCRIPTS LUAU
-- =========================================================================
local files = {
	-- Configs
	{ dir = cosmicConfig, name = "DimensionsConfig", path = "src/ReplicatedStorage/CosmicConfig/DimensionsConfig.luau" },
	{ dir = cosmicConfig, name = "CodexConfig", path = "src/ReplicatedStorage/CosmicConfig/CodexConfig.luau" },
	{ dir = cosmicConfig, name = "Mutations", path = "src/ReplicatedStorage/CosmicConfig/Mutations.luau" },
	{ dir = cosmicConfig, name = "NumberFormatter", path = "src/ReplicatedStorage/CosmicConfig/NumberFormatter.luau" },
	{ dir = cosmicConfig, name = "RarityTiers", path = "src/ReplicatedStorage/CosmicConfig/RarityTiers.luau" },
	{ dir = cosmicConfig, name = "SatellitesConfig", path = "src/ReplicatedStorage/CosmicConfig/SatellitesConfig.luau" },
	{ dir = cosmicConfig, name = "SoundAssets", path = "src/ReplicatedStorage/CosmicConfig/SoundAssets.luau" },
	{ dir = cosmicConfig, name = "UpgradesConfig", path = "src/ReplicatedStorage/CosmicConfig/UpgradesConfig.luau" },
	{ dir = cosmicConfig, name = "BlackHolesConfig", path = "src/ReplicatedStorage/CosmicConfig/BlackHolesConfig.luau", class = "ModuleScript" },
	{ dir = cosmicConfig, name = "PlaytimeConfig", path = "src/ReplicatedStorage/CosmicConfig/PlaytimeConfig.luau", class = "ModuleScript" },
	{ dir = cosmicConfig, name = "MonetizationConfig", path = "src/ReplicatedStorage/CosmicConfig/MonetizationConfig.luau", class = "ModuleScript" },
	{ dir = cosmicConfig, name = "QuestsLoreConfig", path = "src/ReplicatedStorage/CosmicConfig/QuestsLoreConfig.luau", class = "ModuleScript" },
	{ dir = cosmicConfig, name = "CosmicEventsConfig", path = "src/ReplicatedStorage/CosmicConfig/CosmicEventsConfig.luau", class = "ModuleScript" },
	{ dir = cosmicConfig, name = "MiningConfig", path = "src/ReplicatedStorage/CosmicConfig/MiningConfig.luau", class = "ModuleScript" },
	{ dir = cosmicConfig, name = "UnstableCoreConfig", path = "src/ReplicatedStorage/CosmicConfig/UnstableCoreConfig.luau", class = "ModuleScript" },
	{ dir = cosmicConfig, name = "ProgressionSimulator", path = "src/ReplicatedStorage/CosmicConfig/ProgressionSimulator.luau", class = "ModuleScript" },
	{ dir = cosmicConfig, name = "ExpeditionsConfig", path = "src/ReplicatedStorage/CosmicConfig/ExpeditionsConfig.luau", class = "ModuleScript" },
	{ dir = cosmicConfig, name = "WildRiftConfig", path = "src/ReplicatedStorage/CosmicConfig/WildRiftConfig.luau", class = "ModuleScript" },
	{ dir = cosmicConfig, name = "CoPlayConfig", path = "src/ReplicatedStorage/CosmicConfig/CoPlayConfig.luau", class = "ModuleScript" },
	{ dir = cosmicConfig, name = "DailyStreakConfig", path = "src/ReplicatedStorage/CosmicConfig/DailyStreakConfig.luau", class = "ModuleScript" },
	{ dir = cosmicConfig, name = "AscensionConfig", path = "src/ReplicatedStorage/CosmicConfig/AscensionConfig.luau", class = "ModuleScript" },
	{ dir = cosmicConfig, name = "TrellisAssetMap", path = "src/ReplicatedStorage/CosmicConfig/TrellisAssetMap.luau", class = "ModuleScript" },
	{ dir = cosmicConfig, name = "CosmicLocalizationData", path = "src/ReplicatedStorage/CosmicConfig/CosmicLocalizationData.luau", class = "ModuleScript" },
	-- Server
	{ dir = cosmicEngine, name = "CosmicSecurity", path = "src/ServerScriptService/CosmicEngine/CosmicSecurity.luau", class = "ModuleScript" },
	{ dir = cosmicEngine, name = "CosmicRemotes", path = "src/ServerScriptService/CosmicEngine/CosmicRemotes.luau", class = "ModuleScript" },
	{ dir = cosmicEngine, name = "CosmicWildRiftsServer", path = "src/ServerScriptService/CosmicEngine/CosmicWildRiftsServer.luau", class = "ModuleScript" },
	{ dir = cosmicEngine, name = "CosmicGameServer", path = "src/ServerScriptService/CosmicEngine/CosmicGameServer.luau", class = "Script" },
	-- Client Modules & Scripts
	{ dir = cosmicClient, name = "CosmicSoundService", path = "src/StarterPlayerScripts/CosmicClient/CosmicSoundService.luau", class = "ModuleScript" },
	{ dir = cosmicClient, name = "CosmicUIJuice", path = "src/StarterPlayerScripts/CosmicClient/CosmicUIJuice.luau", class = "ModuleScript" },
	{ dir = cosmicClient, name = "ComicPopupService", path = "src/StarterPlayerScripts/CosmicClient/ComicPopupService.luau", class = "ModuleScript" },
	{ dir = cosmicClient, name = "CaseOpeningService", path = "src/StarterPlayerScripts/CosmicClient/CaseOpeningService.luau", class = "ModuleScript" },
	{ dir = cosmicClient, name = "ClientDropReceiver", path = "src/StarterPlayerScripts/CosmicClient/ClientDropReceiver.luau", class = "LocalScript" },
	{ dir = cosmicClient, name = "DrawerUIController", path = "src/StarterPlayerScripts/CosmicClient/DrawerUIController.luau", class = "LocalScript" },
	{ dir = cosmicClient, name = "ShopUIBuilder", path = "src/StarterPlayerScripts/CosmicClient/ShopUIBuilder.luau", class = "ModuleScript" },
	{ dir = cosmicClient, name = "CodexUIController", path = "src/StarterPlayerScripts/CosmicClient/CodexUIController.luau", class = "LocalScript" },
	{ dir = cosmicClient, name = "PlaytimeUIController", path = "src/StarterPlayerScripts/CosmicClient/PlaytimeUIController.luau", class = "LocalScript" },
	{ dir = cosmicClient, name = "FlexPedestalsController", path = "src/StarterPlayerScripts/CosmicClient/FlexPedestalsController.luau", class = "LocalScript" },
	{ dir = cosmicClient, name = "QuestsUIController", path = "src/StarterPlayerScripts/CosmicClient/QuestsUIController.luau", class = "LocalScript" },
	{ dir = cosmicClient, name = "CinematicDialogueController", path = "src/StarterPlayerScripts/CosmicClient/CinematicDialogueController.luau", class = "LocalScript" },
	{ dir = cosmicClient, name = "BlackHoleVisualBuilder", path = "src/StarterPlayerScripts/CosmicClient/BlackHoleVisualBuilder.luau", class = "ModuleScript" },
	{ dir = cosmicClient, name = "ExpeditionsUIController", path = "src/StarterPlayerScripts/CosmicClient/ExpeditionsUIController.luau", class = "LocalScript" },
	{ dir = cosmicClient, name = "UnstableCoreClientController", path = "src/StarterPlayerScripts/CosmicClient/UnstableCoreClientController.luau", class = "LocalScript" },
	{ dir = cosmicClient, name = "WildRiftClientController", path = "src/StarterPlayerScripts/CosmicClient/WildRiftClientController.luau", class = "LocalScript" },
	{ dir = cosmicClient, name = "FriendsUIController", path = "src/StarterPlayerScripts/CosmicClient/FriendsUIController.luau", class = "LocalScript" },
	{ dir = cosmicClient, name = "CosmicLocalizationInit", path = "src/StarterPlayerScripts/CosmicClient/CosmicLocalizationInit.luau", class = "LocalScript" },
	-- ReplicatedFirst
	{ dir = replicatedFirst, name = "CosmicLoadingScreen", path = "src/ReplicatedFirst/CosmicLoadingScreen.luau", class = "LocalScript" },
}

local updatedCount = 0
for _, item in ipairs(files) do
	if item.dir then
		local target = item.dir:FindFirstChild(item.name)
		if not target then
			target = roblox.Instance.new(item.class or "ModuleScript")
			target.Name = item.name
			target.Parent = item.dir
			print(string.format("  [CREATED] %s (%s) in %s", item.name, item.class or "ModuleScript", item.dir.Name))
		end

		if target and target:IsA("LuaSourceContainer") then
			if fs.isFile(item.path) then
				local scriptContent = fs.readFile(item.path)
				target.Source = scriptContent
				updatedCount = updatedCount + 1
				print(string.format("  [OK] Updated %s (%d chars)", item.name, #scriptContent))
			else
				print(string.format("  [WARN] File not found: %s", item.path))
			end
		else
			print(string.format("  [MISSING INSTANCE] %s in %s", item.name, item.dir.Name))
		end
	end
end

print(string.format("Updated %d scripts.", updatedCount))

-- =========================================================================
-- 3. SAUVEGARDE DANS PLACE1.RBXL
-- =========================================================================
local serialized = roblox.serializePlace(game)
print(string.format("Serialized place size: %d bytes", #serialized))
fs.writeFile("Place1.rbxl", serialized)
print("Saved to Place1.rbxl successfully!")
