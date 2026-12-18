--!strict
-- BlackHoleVisualBuilder.luau : Moteur 3D des 15 Archétypes de Trous Noirs & Animations Hypnotiques à 60 FPS
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local LocalPlayer = Players.LocalPlayer
local CosmicConfig = ReplicatedStorage:WaitForChild("CosmicConfig")
local BlackHolesConfig = require(CosmicConfig:WaitForChild("BlackHolesConfig"))
local Mutations = require(CosmicConfig:WaitForChild("Mutations"))
local TrellisAssetMap = require(CosmicConfig:WaitForChild("TrellisAssetMap"))

export type VisualRig = {
	Folder: Folder,
	ParentPart: BasePart,
	BlackHoleId: string,
	Archetype: string,
	Scale: number,
	VisualColor: Color3,
	AccretionColor: Color3,
	MutationId: string,
	Purity: number,
	AnomalyRank: string,
	Tier: number,
	IsApex: boolean,
	Elements: { any },
}

local activeRigs: { [BasePart]: VisualRig } = {}

local BlackHoleVisualBuilder = {}

--------------------------------------------------------------------------------
-- 1. HELPER DE CRÉATION DE PIÈCES LÉGÈRES (ZÉRO LAG, ZÉRO PHYSIQUE)
--------------------------------------------------------------------------------
local function makePart(
	name: string,
	shape: Enum.PartType,
	size: Vector3,
	color: Color3,
	material: Enum.Material,
	transparency: number,
	parent: Instance
): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Shape = shape
	p.Size = size
	p.Color = color
	p.Material = material
	p.Transparency = transparency
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

local ARCHETYPE_MESHES: { [string]: string } = {
	ScrapVortex = "Industrial_Gargantua_Black_Hole",
	CyberGrid = "bh_cyber_grid",
	SolarCorona = "bh_solar_corona",
	ToxicSwarm = "bh_toxic_swarm",
	CryoCrystal = "Iced_Gargantua_Black_Hole",
	EclipseHalo = "bh_eclipse_halo",
	BloodHypernova = "bh_blood_hypernova",
	NeutronPulsar = "bh_neutron_pulsar",
	ChronoClockwork = "Chrono_Steampunk_Gyroscope",
	QuasarJet = "bh_quasar_jet",
	PrimordialGenesis = "bh_primordial_genesis",
	AbyssVoid = "bh_abyss_void",
	HorizonInfinite = "bh_horizon_infinite",
	MultiverseWeb = "bh_multiverse_web",
	OmniverseHeart = "bh_omniverse_core",
}

local function attachSculptedCore(
	archetype: string,
	rigFolder: Folder,
	scale: number,
	mutStyle: any,
	mutId: string,
	bhId: string?,
	vColor: Color3?,
	aColor: Color3?
): { [string]: any }
	local meshName = if typeof(bhId) == "string" and bhId ~= ""
		then ("bh_" .. string.lower(bhId))
		else (ARCHETYPE_MESHES[archetype] or "bh_omniverse_core")
	local corePart = makePart(
		"SculptedCore",
		Enum.PartType.Block,
		Vector3.new(1, 1, 1),
		Color3.new(1, 1, 1),
		Enum.Material.SmoothPlastic,
		0,
		rigFolder
	)
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.FileMesh
	mesh.MeshId = TrellisAssetMap.Resolve(meshName .. ".mesh")
	mesh.TextureId = TrellisAssetMap.Resolve(meshName .. "_tex.png")
	local isSixStudGenerated = (string.sub(meshName, 1, 4) == "bh_t" or string.sub(meshName, 1, 8) == "bh_apex_")
	local coreScale = (if isSixStudGenerated then 0.68 else 0.92) * scale
	mesh.Scale = Vector3.new(coreScale, coreScale, coreScale)
	if mutId ~= "Normal" and mutStyle and mutStyle.PrimaryColor then
		local c = mutStyle.PrimaryColor
		mesh.VertexColor = Vector3.new(0.78 + c.R * 0.65, 0.78 + c.G * 0.65, 0.78 + c.B * 0.65)
	elseif vColor or aColor then
		local c = (vColor or Color3.fromRGB(255, 180, 90)):Lerp(aColor or Color3.fromRGB(0, 235, 255), 0.35)
		mesh.VertexColor = Vector3.new(0.84 + c.R * 0.55, 0.84 + c.G * 0.55, 0.84 + c.B * 0.55)
	end
	mesh.Parent = corePart
	return {
		Type = "SculptedCore",
		Part = corePart,
		RotSpeed = 0.45,
	}
end

--------------------------------------------------------------------------------
-- 2. DÉFINITION & ASSEMBLAGE DES 15 ARCHÉTYPES 3D
--------------------------------------------------------------------------------
local function assembleArchetype(
	archetype: string,
	rigFolder: Folder,
	parentPart: BasePart,
	scale: number,
	vColor: Color3,
	aColor: Color3,
	mutStyle: any,
	isApex: boolean
): { any }
	local elements = {}
	local s = scale
	local primaryCol = if mutStyle.Id ~= "Normal" then mutStyle.PrimaryColor else aColor
	local secondaryCol = if mutStyle.Id ~= "Normal" then mutStyle.SecondaryColor else vColor
	local ringMaterial = if mutStyle.Id == "ComicFoil" then Enum.Material.Foil
		elseif mutStyle.Id == "Inked" then Enum.Material.SmoothPlastic
		else Enum.Material.Neon

	if archetype == "ScrapVortex" then
		-- D1 : Faille de Ferraille (Anneau métallique incliné + fragments irréguliers de scrap en orbite)
		local ring1 = makePart("ScrapRing1", Enum.PartType.Cylinder, Vector3.new(0.20 * s, 8.0 * s, 8.0 * s), primaryCol, ringMaterial, 0.1, rigFolder)
		table.insert(elements, {
			Type = "Ring",
			Part = ring1,
			Tilt = CFrame.Angles(math.rad(22), 0, math.rad(90)),
			RotSpeed = 1.2,
		})

		local ring2 = makePart("ScrapRing2", Enum.PartType.Cylinder, Vector3.new(0.12 * s, 6.2 * s, 6.2 * s), secondaryCol, Enum.Material.SmoothPlastic, 0.08, rigFolder)
		table.insert(elements, {
			Type = "Ring",
			Part = ring2,
			Tilt = CFrame.Angles(math.rad(-18), math.rad(45), math.rad(90)),
			RotSpeed = -1.6,
		})

		for i = 1, 4 do
			local chunkMat = (i % 2 == 0) and Enum.Material.Neon or Enum.Material.SmoothPlastic
			local chunkCol = (i % 2 == 0) and primaryCol or secondaryCol
			local scrap = makePart("ScrapChunk_" .. i, Enum.PartType.Block, Vector3.new(0.55 * s, 0.45 * s, 0.65 * s), chunkCol, chunkMat, 0.05, rigFolder)
			table.insert(elements, {
				Type = "Satellite",
				Part = scrap,
				Radius = (3.2 + i * 0.5) * s,
				Speed = 1.0 + (i * 0.35),
				AngleOffset = i * (math.pi / 2),
				BobAmp = 0.35 * s,
				BobFreq = 2.0 + (i * 0.5),
				SpinSpeed = Vector3.new(1.5, 2.0, 1.2),
			})
		end

	elseif archetype == "CyberGrid" then
		-- D2 : Vortex Cyber (Double anneau orthogonal néon + micro-cubes holographiques)
		local ringH = makePart("CyberRingH", Enum.PartType.Cylinder, Vector3.new(0.15 * s, 8.2 * s, 8.2 * s), primaryCol, Enum.Material.Glass, 0.15, rigFolder)
		table.insert(elements, {
			Type = "Ring",
			Part = ringH,
			Tilt = CFrame.Angles(0, 0, math.rad(90)),
			RotSpeed = 1.8,
		})

		local ringV = makePart("CyberRingV", Enum.PartType.Cylinder, Vector3.new(0.12 * s, 7.8 * s, 7.8 * s), secondaryCol, Enum.Material.Glass, 0.20, rigFolder)
		table.insert(elements, {
			Type = "Ring",
			Part = ringV,
			Tilt = CFrame.Angles(math.rad(90), 0, 0),
			RotSpeed = -1.4,
		})

		for i = 1, 4 do
			local bit = makePart("DataBit_" .. i, Enum.PartType.Block, Vector3.new(0.5 * s, 0.5 * s, 0.5 * s), primaryCol, Enum.Material.Glass, 0.1, rigFolder)
			table.insert(elements, {
				Type = "Satellite",
				Part = bit,
				Radius = 4.0 * s,
				Speed = 2.0,
				AngleOffset = i * (math.pi / 2),
				BobAmp = 0.6 * s,
				BobFreq = 3.0,
				SpinSpeed = Vector3.new(3.0, 3.0, 3.0),
			})
		end

	elseif archetype == "SolarCorona" then
		-- D3 : Singularité Solaire (Couronne solaire rayonnante + 2 anneaux croisés à 45°)
		local ring1 = makePart("SolarRing1", Enum.PartType.Cylinder, Vector3.new(0.22 * s, 8.5 * s, 8.5 * s), primaryCol, Enum.Material.Glass, 0.1, rigFolder)
		table.insert(elements, {
			Type = "Ring",
			Part = ring1,
			Tilt = CFrame.Angles(math.rad(40), 0, math.rad(90)),
			RotSpeed = 2.0,
		})

		local ring2 = makePart("SolarRing2", Enum.PartType.Cylinder, Vector3.new(0.22 * s, 8.5 * s, 8.5 * s), secondaryCol, Enum.Material.Glass, 0.15, rigFolder)
		table.insert(elements, {
			Type = "Ring",
			Part = ring2,
			Tilt = CFrame.Angles(math.rad(-40), 0, math.rad(90)),
			RotSpeed = -2.0,
		})

		for i = 1, 4 do
			local flare = makePart("SolarFlare_" .. i, Enum.PartType.Cylinder, Vector3.new(0.35 * s, 3.2 * s, 3.2 * s), primaryCol, Enum.Material.Glass, 0.25, rigFolder)
			table.insert(elements, {
				Type = "Flare",
				Part = flare,
				BaseRadius = 3.6 * s,
				AngleOffset = i * (math.pi / 2),
				PulseSpeed = 3.5,
				PulseAmp = 0.8 * s,
			})
		end

	elseif archetype == "ToxicSwarm" then
		-- D4 : Nébuleuse Toxique (Anneau vaporeux + 3 sphères isotopes en onde sinusoïdale verticale)
		local ring = makePart("ToxicRing", Enum.PartType.Cylinder, Vector3.new(0.25 * s, 8.0 * s, 8.0 * s), primaryCol, Enum.Material.Glass, 0.2, rigFolder)
		table.insert(elements, {
			Type = "Ring",
			Part = ring,
			Tilt = CFrame.Angles(math.rad(15), 0, math.rad(90)),
			RotSpeed = 1.3,
		})

		for i = 1, 3 do
			local iso = makePart("Isotope_" .. i, Enum.PartType.Ball, Vector3.new(0.9 * s, 0.9 * s, 0.9 * s), secondaryCol, Enum.Material.Glass, 0.1, rigFolder)
			table.insert(elements, {
				Type = "Satellite",
				Part = iso,
				Radius = 4.2 * s,
				Speed = 1.8,
				AngleOffset = i * (math.pi * 2 / 3),
				BobAmp = 1.2 * s,
				BobFreq = 2.8,
				SpinSpeed = Vector3.new(2.0, 1.0, 0),
			})
		end

	elseif archetype == "CryoCrystal" then
		-- D5 : Abîme Cryo-Quantique (Anneau cristallin + 6 éclats de glace hexagonaux)
		local ring = makePart("CryoRing", Enum.PartType.Cylinder, Vector3.new(0.14 * s, 8.4 * s, 8.4 * s), primaryCol, Enum.Material.Glass, 0.35, rigFolder)
		table.insert(elements, {
			Type = "Ring",
			Part = ring,
			Tilt = CFrame.Angles(0, 0, math.rad(90)),
			RotSpeed = 1.0,
		})

		for i = 1, 6 do
			local shard = makePart("IceShard_" .. i, Enum.PartType.Block, Vector3.new(0.4 * s, 1.4 * s, 0.4 * s), primaryCol, Enum.Material.Ice, 0.15, rigFolder)
			table.insert(elements, {
				Type = "Satellite",
				Part = shard,
				Radius = 4.3 * s,
				Speed = 0.9,
				AngleOffset = i * (math.pi / 3),
				BobAmp = 0.4 * s,
				BobFreq = 1.8,
				SpinSpeed = Vector3.new(1.0, 2.5, 1.0),
			})
		end

	elseif archetype == "EclipseHalo" then
		-- D6 : Horizon Éclipse (Halo d'éclipse ultra-fin brillant + grand disque sombre externe)
		local innerHalo = makePart("EclipseHaloInner", Enum.PartType.Cylinder, Vector3.new(0.08 * s, 5.8 * s, 5.8 * s), Color3.fromRGB(255, 255, 255), Enum.Material.Neon, 0.0, rigFolder)
		table.insert(elements, {
			Type = "Ring",
			Part = innerHalo,
			Tilt = CFrame.Angles(0, 0, math.rad(90)),
			RotSpeed = 2.4,
		})

		local outerRing = makePart("EclipseDarkRing", Enum.PartType.Cylinder, Vector3.new(0.18 * s, 9.2 * s, 9.2 * s), primaryCol, ringMaterial, 0.3, rigFolder)
		table.insert(elements, {
			Type = "Ring",
			Part = outerRing,
			Tilt = CFrame.Angles(math.rad(28), 0, math.rad(90)),
			RotSpeed = -1.2,
		})

	elseif archetype == "BloodHypernova" then
		-- D7 : Creuset Sanglant (Disque d'accrétion rouge profond + onde de choc pulsante)
		local ringMain = makePart("BloodRingMain", Enum.PartType.Cylinder, Vector3.new(0.24 * s, 7.5 * s, 7.5 * s), primaryCol, Enum.Material.Glass, 0.1, rigFolder)
		table.insert(elements, {
			Type = "Ring",
			Part = ringMain,
			Tilt = CFrame.Angles(math.rad(18), 0, math.rad(90)),
			RotSpeed = 1.6,
		})

		local shockwave = makePart("BloodShockwave", Enum.PartType.Cylinder, Vector3.new(0.08 * s, 9.2 * s, 9.2 * s), secondaryCol, Enum.Material.Glass, 0.45, rigFolder)
		table.insert(elements, {
			Type = "PulsingRing",
			Part = shockwave,
			BaseSize = Vector3.new(0.08 * s, 9.2 * s, 9.2 * s),
			PulseAmp = 0.22,
			PulseFreq = 2.5,
			Tilt = CFrame.Angles(math.rad(18), 0, math.rad(90)),
			RotSpeed = 1.0,
		})

		for i = 1, 4 do
			local ember = makePart("EmberChunk_" .. i, Enum.PartType.Ball, Vector3.new(0.6 * s, 0.6 * s, 0.6 * s), primaryCol, Enum.Material.Glass, 0.1, rigFolder)
			table.insert(elements, {
				Type = "Satellite",
				Part = ember,
				Radius = 4.8 * s,
				Speed = 2.2,
				AngleOffset = i * (math.pi / 2),
				BobAmp = 0.5 * s,
				BobFreq = 3.2,
				SpinSpeed = Vector3.new(2.0, 2.0, 2.0),
			})
		end

	elseif archetype == "NeutronPulsar" then
		-- D8 : Sphère Neutronique (Axe magnétique incliné + DEUX FAISCEAUX POLAIRES néon en précession)
		local eqRing = makePart("NeutronEqRing", Enum.PartType.Cylinder, Vector3.new(0.12 * s, 7.2 * s, 7.2 * s), primaryCol, Enum.Material.Glass, 0.1, rigFolder)
		table.insert(elements, {
			Type = "Ring",
			Part = eqRing,
			Tilt = CFrame.Angles(0, 0, math.rad(90)),
			RotSpeed = 4.5, -- Rotation ultra-rapide propre aux étoiles à neutrons
		})

		local beamN = makePart("PulsarJetN", Enum.PartType.Cylinder, Vector3.new(6.8 * s, 0.65 * s, 0.65 * s), secondaryCol, Enum.Material.Glass, 0.15, rigFolder)
		local beamS = makePart("PulsarJetS", Enum.PartType.Cylinder, Vector3.new(6.8 * s, 0.65 * s, 0.65 * s), secondaryCol, Enum.Material.Glass, 0.15, rigFolder)
		table.insert(elements, {
			Type = "PrecessingJets",
			JetN = beamN,
			JetS = beamS,
			PrecessionAngle = math.rad(32),
			PrecessionSpeed = 2.2,
			OffsetDist = 3.6 * s,
		})

	elseif archetype == "ChronoClockwork" then
		-- D9 : Continuum Chrono (TRIPLE ANNEAU GYROSCOPIQUE concentrique sur axes X, Y, Z)
		local gyro1 = makePart("GyroZ", Enum.PartType.Cylinder, Vector3.new(0.18 * s, 9.2 * s, 9.2 * s), primaryCol, Enum.Material.Glass, 0.15, rigFolder)
		local gyro2 = makePart("GyroX", Enum.PartType.Cylinder, Vector3.new(0.16 * s, 7.6 * s, 7.6 * s), secondaryCol, Enum.Material.Glass, 0.20, rigFolder)
		local gyro3 = makePart("GyroY", Enum.PartType.Cylinder, Vector3.new(0.14 * s, 6.0 * s, 6.0 * s), Color3.fromRGB(255, 255, 255), Enum.Material.Glass, 0.10, rigFolder)

		table.insert(elements, {
			Type = "Gyroscope",
			Rings = {
				{ Part = gyro1, Axis = Vector3.new(0, 0, 1), Speed = 1.4 },
				{ Part = gyro2, Axis = Vector3.new(1, 0, 0), Speed = -1.8 },
				{ Part = gyro3, Axis = Vector3.new(0, 1, 0), Speed = 2.2 },
			}
		})

	elseif archetype == "QuasarJet" then
		-- D10 : Brasier du Quasar (Disque géant incliné + JET POLAIRE UNIQUE géant jaillissant)
		local qDisk = makePart("QuasarDisk", Enum.PartType.Cylinder, Vector3.new(0.24 * s, 9.6 * s, 9.6 * s), primaryCol, Enum.Material.Glass, 0.15, rigFolder)
		table.insert(elements, {
			Type = "Ring",
			Part = qDisk,
			Tilt = CFrame.Angles(math.rad(30), 0, math.rad(90)),
			RotSpeed = 2.0,
		})

		local quasarBeam = makePart("QuasarBeam", Enum.PartType.Cylinder, Vector3.new(10.0 * s, 1.1 * s, 1.1 * s), Color3.fromRGB(255, 255, 255), Enum.Material.Glass, 0.2, rigFolder)
		table.insert(elements, {
			Type = "VerticalBeam",
			Part = quasarBeam,
			Length = 10.0 * s,
			Direction = 1,
			PulseSpeed = 3.0,
		})

	elseif archetype == "PrimordialGenesis" then
		-- D11 : Berceau Primordial (Double orbe en rotation binaire 'Figure 8' + anneau nébuleux)
		local ring = makePart("PrimordialRing", Enum.PartType.Cylinder, Vector3.new(0.18 * s, 8.8 * s, 8.8 * s), primaryCol, Enum.Material.Glass, 0.2, rigFolder)
		table.insert(elements, {
			Type = "Ring",
			Part = ring,
			Tilt = CFrame.Angles(math.rad(15), 0, math.rad(90)),
			RotSpeed = 1.5,
		})

		local twinA = makePart("TwinSingularityA", Enum.PartType.Ball, Vector3.new(1.1 * s, 1.1 * s, 1.1 * s), secondaryCol, Enum.Material.Glass, 0.05, rigFolder)
		local twinB = makePart("TwinSingularityB", Enum.PartType.Ball, Vector3.new(1.1 * s, 1.1 * s, 1.1 * s), primaryCol, Enum.Material.Glass, 0.05, rigFolder)
		table.insert(elements, {
			Type = "BinaryOrbits",
			PartA = twinA,
			PartB = twinB,
			Radius = 3.6 * s,
			Speed = 2.0,
		})

	elseif archetype == "AbyssVoid" then
		-- D12 : Abîme du Vide (Deux anneaux Moebius aux inclinaisons opposées entrelacées)
		local ringA = makePart("AbyssRingA", Enum.PartType.Cylinder, Vector3.new(0.20 * s, 8.5 * s, 8.5 * s), primaryCol, Enum.Material.Glass, 0.15, rigFolder)
		local ringB = makePart("AbyssRingB", Enum.PartType.Cylinder, Vector3.new(0.20 * s, 8.5 * s, 8.5 * s), secondaryCol, Enum.Material.Glass, 0.25, rigFolder)
		table.insert(elements, {
			Type = "MoebiusPair",
			PartA = ringA,
			PartB = ringB,
			TiltA = math.rad(35),
			TiltB = math.rad(-35),
			Speed = 1.4,
		})

	elseif archetype == "HorizonInfinite" then
		-- D13 : Horizon Infini (Triple disque étagé en cascade gravitationnelle)
		local heights = { -0.6 * s, 0, 0.6 * s }
		local radii = { 9.6 * s, 7.8 * s, 6.0 * s }
		for i = 1, 3 do
			local disk = makePart("HorizonTier_" .. i, Enum.PartType.Cylinder, Vector3.new(0.12 * s, radii[i], radii[i]), i == 2 and primaryCol or secondaryCol, Enum.Material.Glass, 0.15 + (i * 0.08), rigFolder)
			table.insert(elements, {
				Type = "CascadeTier",
				Part = disk,
				OffsetY = heights[i],
				RotSpeed = (i % 2 == 0) and 1.8 or -1.8,
			})
		end

	elseif archetype == "MultiverseWeb" then
		-- D14 : Toile Multiverselle (Cage de 4 anneaux géodésiques entrelacés à 45° + nœuds d'énergie)
		for i = 1, 4 do
			local hoop = makePart("WebHoop_" .. i, Enum.PartType.Cylinder, Vector3.new(0.12 * s, 8.4 * s, 8.4 * s), (i % 2 == 1) and primaryCol or secondaryCol, Enum.Material.Glass, 0.2, rigFolder)
			table.insert(elements, {
				Type = "Ring",
				Part = hoop,
				Tilt = CFrame.Angles(math.rad(i * 45), math.rad(i * 30), math.rad(90)),
				RotSpeed = 1.2 * ((i % 2 == 0) and 1 or -1),
			})

			local node = makePart("WebNode_" .. i, Enum.PartType.Ball, Vector3.new(0.7 * s, 0.7 * s, 0.7 * s), Color3.fromRGB(255, 255, 255), Enum.Material.Glass, 0.05, rigFolder)
			table.insert(elements, {
				Type = "Satellite",
				Part = node,
				Radius = 4.2 * s,
				Speed = 1.5 * ((i % 2 == 0) and 1 or -1),
				AngleOffset = i * (math.pi / 2),
				BobAmp = 0.8 * s,
				BobFreq = 2.0,
				SpinSpeed = Vector3.new(2, 2, 2),
			})
		end

	else
		-- D15 : OmniverseHeart (Cœur de l'Omnivers — 4 Anneaux Gyroscopiques Célestes + Couronne de 8 Shards + Beams Polaires Doubles)
		local gyro1 = makePart("OmniGyro1", Enum.PartType.Cylinder, Vector3.new(0.20 * s, 9.8 * s, 9.8 * s), Color3.fromRGB(255, 215, 0), Enum.Material.Glass, 0.1, rigFolder)
		local gyro2 = makePart("OmniGyro2", Enum.PartType.Cylinder, Vector3.new(0.18 * s, 8.6 * s, 8.6 * s), Color3.fromRGB(255, 255, 255), Enum.Material.Glass, 0.15, rigFolder)
		local gyro3 = makePart("OmniGyro3", Enum.PartType.Cylinder, Vector3.new(0.16 * s, 7.5 * s, 7.5 * s), primaryCol, Enum.Material.Glass, 0.15, rigFolder)
		local gyro4 = makePart("OmniGyro4", Enum.PartType.Cylinder, Vector3.new(0.14 * s, 6.0 * s, 6.0 * s), secondaryCol, Enum.Material.Glass, 0.1, rigFolder)

		table.insert(elements, {
			Type = "Gyroscope",
			Rings = {
				{ Part = gyro1, Axis = Vector3.new(0, 0, 1), Speed = 1.2 },
				{ Part = gyro2, Axis = Vector3.new(1, 0, 0), Speed = -1.6 },
				{ Part = gyro3, Axis = Vector3.new(0, 1, 0), Speed = 2.0 },
				{ Part = gyro4, Axis = Vector3.new(0.7, 0.7, 0), Speed = -2.4 },
			}
		})

		local beamTop = makePart("OmniBeamTop", Enum.PartType.Cylinder, Vector3.new(8.0 * s, 0.8 * s, 0.8 * s), Color3.fromRGB(255, 255, 255), Enum.Material.Glass, 0.15, rigFolder)
		local beamBot = makePart("OmniBeamBot", Enum.PartType.Cylinder, Vector3.new(8.0 * s, 0.8 * s, 0.8 * s), Color3.fromRGB(255, 215, 0), Enum.Material.Glass, 0.15, rigFolder)
		table.insert(elements, {
			Type = "VerticalBeam",
			Part = beamTop,
			Length = 8.0 * s,
			Direction = 1,
			PulseSpeed = 2.5,
		})
		table.insert(elements, {
			Type = "VerticalBeam",
			Part = beamBot,
			Length = 8.0 * s,
			Direction = -1,
			PulseSpeed = 2.5,
		})

		-- Couronne de 8 shards flottants célestes en onde harmonique
		for i = 1, 8 do
			local shard = makePart("OmniShard_" .. i, Enum.PartType.Block, Vector3.new(0.5 * s, 1.2 * s, 0.5 * s), (i % 2 == 0) and Color3.fromRGB(255, 215, 0) or Color3.fromRGB(255, 255, 255), Enum.Material.Glass, 0.1, rigFolder)
			table.insert(elements, {
				Type = "HarmonicCrown",
				Part = shard,
				Radius = 5.0 * s,
				AngleOffset = i * (math.pi / 4),
				Speed = 1.0,
				WaveAmp = 0.7 * s,
				WaveFreq = 3.0,
			})
		end
	end

	return elements
end

local function attachGradeEffects(
	rigFolder: Folder,
	parentPart: BasePart,
	scale: number,
	tier: number,
	isApex: boolean,
	vColor: Color3,
	accColor: Color3,
	mutStyle: any,
	elements: { any }
)
	local s = scale
	local accent = (mutStyle and mutStyle.PrimaryColor and mutStyle.Id ~= "Normal") and mutStyle.PrimaryColor or accColor
	local secondary = (mutStyle and mutStyle.SecondaryColor and mutStyle.Id ~= "Normal") and mutStyle.SecondaryColor or vColor

	-- Palier 1 (Grade >= 3) : Particules stellaires progressives
	if tier >= 3 or isApex then
		local emitter = Instance.new("ParticleEmitter")
		emitter.Name = "GradeAuraEmitter"
		emitter.Texture = "rbxassetid://105733877552604"
		emitter.Color = ColorSequence.new(accent, secondary)
		emitter.LightEmission = 0.85
		emitter.Rate = math.clamp(8 + tier * 1.3 + (isApex and 15 or 0), 8, 65)
		emitter.Lifetime = NumberRange.new(0.45, 0.95)
		emitter.Speed = NumberRange.new(1.5, 3.8 + tier * 0.06)
		emitter.SpreadAngle = Vector2.new(180, 180)
		emitter.Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.18 * s),
			NumberSequenceKeypoint.new(0.5, 0.35 * s),
			NumberSequenceKeypoint.new(1, 0),
		})
		emitter.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.15),
			NumberSequenceKeypoint.new(1, 1),
		})
		emitter.Parent = parentPart
	end

	-- Palier 2 (Grade >= 6) : Anneau énergétique translucide (ForceField pour éviter le bloom blanc)
	if tier >= 6 or isApex then
		local ringSize = Vector3.new(0.08 * s, 3.6 * s, 3.6 * s)
		local ring1 = makePart("GradeRing1", Enum.PartType.Cylinder, ringSize, accent, Enum.Material.ForceField, 0.55, rigFolder)
		table.insert(elements, {
			Type = "PulsingRing",
			Part = ring1,
			BaseSize = ringSize,
			PulseFreq = 2.4,
			PulseAmp = 0.06,
			RotSpeed = 1.1 + tier * 0.03,
			Tilt = CFrame.Angles(math.rad(22), 0, math.rad(90)),
		})
	end

	-- Palier 3 (Grade >= 12) : Second anneau contre-rotatif fin
	if tier >= 12 or isApex then
		local ring2 = makePart("GradeRing2", Enum.PartType.Cylinder, Vector3.new(0.06 * s, 4.1 * s, 4.1 * s), secondary, Enum.Material.ForceField, 0.62, rigFolder)
		table.insert(elements, {
			Type = "Ring",
			Part = ring2,
			RotSpeed = -(1.4 + tier * 0.03),
			Tilt = CFrame.Angles(math.rad(-28), math.rad(15), math.rad(90)),
		})
	end

	-- Palier 4 (Grade >= 20 ou Apex) : Halo externe discret
	if tier >= 20 or isApex then
		local apexCol = isApex and Color3.fromRGB(255, 215, 0) or Color3.fromRGB(255, 110, 255)
		local haloSize = Vector3.new(0.08 * s, 4.5 * s, 4.5 * s)
		local halo = makePart("GradeApexHalo", Enum.PartType.Cylinder, haloSize, apexCol, Enum.Material.ForceField, 0.58, rigFolder)
		table.insert(elements, {
			Type = "PulsingRing",
			Part = halo,
			BaseSize = haloSize,
			PulseFreq = 3.5,
			PulseAmp = 0.07,
			RotSpeed = 2.2,
			Tilt = CFrame.Angles(math.rad(65), math.rad(20), math.rad(90)),
		})
	end
end

local function attachEscalationEffects(
	rigFolder: Folder,
	scale: number,
	tier: number,
	purity: number,
	anomalyRank: string,
	isApex: boolean,
	vColor: Color3,
	accColor: Color3,
	mutStyle: any,
	elements: { any }
)
	local s = scale
	local accent = (mutStyle and mutStyle.PrimaryColor and mutStyle.Id ~= "Normal") and mutStyle.PrimaryColor or accColor
	local secondary = (mutStyle and mutStyle.SecondaryColor and mutStyle.Id ~= "Normal") and mutStyle.SecondaryColor or vColor
	local isLegMythOrSZ = (tier >= 7) or anomalyRank == "S" or anomalyRank == "Z" or purity >= 105

	-- Legendary / Mythic / Rank S-Z : Débris en orbite autour du cœur (sans disques Neon aveuglants)
	if isLegMythOrSZ or isApex then
		for i = 1, 4 do
			local chunkMat = (i % 2 == 0) and Enum.Material.Neon or Enum.Material.SmoothPlastic
			local chunkCol = (i % 2 == 0) and accent or secondary
			local chunk = makePart("ShreddedDebris_" .. i, Enum.PartType.Block, Vector3.new(0.28 * s, 0.22 * s, 0.34 * s), chunkCol, chunkMat, 0.05, rigFolder)
			table.insert(elements, {
				Type = "Satellite",
				Part = chunk,
				Radius = (2.9 + i * 0.28) * s,
				Speed = 2.4 + i * 0.35,
				AngleOffset = i * (math.pi / 2),
				BobAmp = 0.55 * s,
				BobFreq = 3.2,
				SpinSpeed = Vector3.new(3.0, 3.8, 2.2),
			})
		end
	end

	-- Apex : Faisceau Quasar fin et semi-transparent + couronne de nœuds discrets
	if isApex then
		local beamColor = Color3.fromRGB(255, 225, 110)
		local beam = makePart("ApexQuasarBeam", Enum.PartType.Cylinder, Vector3.new(45, 0.32 * s, 0.32 * s), beamColor, Enum.Material.Glass, 0.65, rigFolder)
		table.insert(elements, {
			Type = "VerticalBeam",
			Part = beam,
			Direction = 1,
			Length = 45,
			PulseSpeed = 4.0,
		})

		for i = 1, 6 do
			local crown = makePart("ApexHarmonicCrown_" .. i, Enum.PartType.Block, Vector3.new(0.22 * s, 0.45 * s, 0.22 * s), beamColor, Enum.Material.Glass, 0.35, rigFolder)
			table.insert(elements, {
				Type = "HarmonicCrown",
				Part = crown,
				Radius = 3.2 * s,
				AngleOffset = i * (math.pi / 3),
				Speed = 1.9,
				WaveAmp = 0.45 * s,
				WaveFreq = 4.0,
			})
		end
	end
end

--------------------------------------------------------------------------------
-- 3. INTERFACE PUBLIQUE : CONSTRUCTION & DESTRUCTION DU RIG
--------------------------------------------------------------------------------

function BlackHoleVisualBuilder.Clear(parentPart: BasePart)
	local existingRig = activeRigs[parentPart]
	if existingRig then
		if existingRig.Folder and existingRig.Folder.Parent then
			existingRig.Folder:Destroy()
		end
		activeRigs[parentPart] = nil
	end

	local oldFolder = parentPart:FindFirstChild("CosmicVisualRig")
	if oldFolder then
		oldFolder:Destroy()
	end
	local oldEmitter = parentPart:FindFirstChild("GradeAuraEmitter")
	if oldEmitter then
		oldEmitter:Destroy()
	end

	local origTrans = parentPart:GetAttribute("_OrigTransparency")
	if typeof(origTrans) == "number" then
		parentPart.Transparency = origTrans
	end
end

function BlackHoleVisualBuilder.Build(
	parentPart: BasePart,
	bhId: string,
	mutId: string?,
	customScale: number?
): VisualRig?
	if not parentPart or not parentPart.Parent then return nil end
	BlackHoleVisualBuilder.Clear(parentPart)

	if not bhId or bhId == "" then return nil end

	local bhDef = BlackHolesConfig.GetBlackHoleById(bhId)
	if not bhDef then return nil end

	local mId = mutId or "Normal"
	local mutStyle = Mutations.GetThemedStyle(mId)
	local attrTier = parentPart:GetAttribute("Tier")
	local attrPurity = parentPart:GetAttribute("Purity")
	local attrRank = parentPart:GetAttribute("AnomalyRank")
	local attrIsApex = parentPart:GetAttribute("IsApex")

	local tier = (typeof(attrTier) == "number" and attrTier) or bhDef.Tier or 1
	local purity = (typeof(attrPurity) == "number" and attrPurity) or 100.0
	local anomalyRank = (typeof(attrRank) == "string" and attrRank ~= "" and attrRank) or "B"
	local isApex = (attrIsApex == true) or (bhDef.IsApex == true)

	local isHologramPreview = (parentPart:GetAttribute("IsHologramPreview") == true) or (parentPart.Name == "ChaseHologramOrb")
	local isTrophyPedestal = (parentPart.Name == "TrophyOrb")
	local baseScale = (customScale or bhDef.Scale or 1.0)
	local scale = if isHologramPreview
		then math.clamp(baseScale, 0.25, 0.42)
		elseif isTrophyPedestal then math.clamp(baseScale * 0.58, 0.42, 0.80)
		else math.clamp(baseScale * math.clamp(1.0 + (tier - 1) * 0.008, 1.0, 1.25) * (isApex and 1.12 or 1.0), 0.85, 1.28)
	local archetype = BlackHolesConfig.GetVisualArchetype(bhId)

	local rigFolder = Instance.new("Folder")
	rigFolder.Name = "CosmicVisualRig"
	rigFolder.Parent = parentPart

	-- Masquer le disque d'accrétion plat par défaut du template s'il existe pour éviter le clipping
	local defaultAcc = parentPart.Parent and parentPart.Parent:FindFirstChild("AccretionDisk") :: BasePart?
	if defaultAcc then
		defaultAcc.Transparency = 1
	end
	local trophyAcc = parentPart.Parent and parentPart.Parent:FindFirstChild("TrophyAccretion") :: BasePart?
	if trophyAcc then
		trophyAcc.Transparency = 1
	end

	if parentPart:GetAttribute("_OrigTransparency") == nil then
		parentPart:SetAttribute("_OrigTransparency", parentPart.Transparency)
	end
	parentPart.Transparency = 1

	local elements = {}
	local sculptedCore = attachSculptedCore(archetype, rigFolder, scale, mutStyle, mId, bhId, bhDef.VisualColor, bhDef.AccretionColor)
	table.insert(elements, 1, sculptedCore)

	local rig: VisualRig = {
		Folder = rigFolder,
		ParentPart = parentPart,
		BlackHoleId = bhId,
		Archetype = archetype,
		Scale = scale,
		VisualColor = bhDef.VisualColor,
		AccretionColor = bhDef.AccretionColor,
		MutationId = mId,
		Purity = purity,
		AnomalyRank = anomalyRank,
		Tier = tier,
		IsApex = isApex,
		Elements = elements,
	}

	activeRigs[parentPart] = rig
	return rig
end

--------------------------------------------------------------------------------
-- 4. OBSERVATEUR D'ATTRIBUTS DU WORKSPACE (BAIES BROYEUR & PIÉDESTAUX)
--------------------------------------------------------------------------------
local observedOrbs: { [BasePart]: boolean } = {}

local function observeOrb(orb: BasePart)
	if observedOrbs[orb] then return end
	observedOrbs[orb] = true

	local function updateFromAttributes()
		local bhId = orb:GetAttribute("BlackHoleId")
		local mutId = orb:GetAttribute("MutationId")
		local scale = orb:GetAttribute("Scale")
		local purity = orb:GetAttribute("Purity")
		local rank = orb:GetAttribute("AnomalyRank")
		local tier = orb:GetAttribute("Tier")
		local isApex = orb:GetAttribute("IsApex")

		if typeof(bhId) == "string" and bhId ~= "" then
			local resolvedMut = typeof(mutId) == "string" and mutId or "Normal"
			local resolvedPurity = typeof(purity) == "number" and purity or 100.0
			local resolvedRank = (typeof(rank) == "string" and rank ~= "" and rank) or "B"
			local curRig = activeRigs[orb]
			if not curRig
				or curRig.BlackHoleId ~= bhId
				or curRig.MutationId ~= resolvedMut
				or math.abs(curRig.Purity - resolvedPurity) > 0.05
				or curRig.AnomalyRank ~= resolvedRank
				or (typeof(tier) == "number" and curRig.Tier ~= tier)
				or (typeof(isApex) == "boolean" and curRig.IsApex ~= isApex)
			then
				BlackHoleVisualBuilder.Build(orb, bhId, resolvedMut, typeof(scale) == "number" and scale or nil)
			else
				orb.Transparency = 1
			end
		else
			BlackHoleVisualBuilder.Clear(orb)
		end
	end

	orb:GetPropertyChangedSignal("Transparency"):Connect(function()
		if activeRigs[orb] and orb.Transparency < 1 then
			orb.Transparency = 1
			local parentModel = orb.Parent
			local defaultAcc = parentModel and parentModel:FindFirstChild("AccretionDisk") :: BasePart?
			if defaultAcc and defaultAcc.Transparency < 1 then
				defaultAcc.Transparency = 1
			end
			local trophyAcc = parentModel and parentModel:FindFirstChild("TrophyAccretion") :: BasePart?
			if trophyAcc and trophyAcc.Transparency < 1 then
				trophyAcc.Transparency = 1
			end
		end
	end)

	orb:GetAttributeChangedSignal("BlackHoleId"):Connect(updateFromAttributes)
	orb:GetAttributeChangedSignal("MutationId"):Connect(updateFromAttributes)
	orb:GetAttributeChangedSignal("Purity"):Connect(updateFromAttributes)
	orb:GetAttributeChangedSignal("AnomalyRank"):Connect(updateFromAttributes)
	orb:GetAttributeChangedSignal("Tier"):Connect(updateFromAttributes)
	orb:GetAttributeChangedSignal("IsApex"):Connect(updateFromAttributes)
	orb.AncestryChanged:Connect(function()
		if not orb.Parent then
			observedOrbs[orb] = nil
			BlackHoleVisualBuilder.Clear(orb)
		end
	end)

	-- Initialisation immédiate si l'attribut est déjà posé
	updateFromAttributes()
end

local observedStations: { [Instance]: boolean } = {}

local function isStationModel(inst: Instance): boolean
	return inst:IsA("Model") and (inst.Name == "CosmicStation" or string.match(inst.Name, "^CosmicStation_%d+$") ~= nil)
end

local function isStationOrb(inst: Instance): boolean
	return inst:IsA("BasePart")
		and (inst.Name == "BlackHoleOrb" or inst.Name == "TrophyOrb" or inst.Name == "ChaseHologramOrb")
end

local function observeStationModel(station: Instance)
	if observedStations[station] or not isStationModel(station) then return end
	observedStations[station] = true

	for _, desc in ipairs(station:GetDescendants()) do
		if isStationOrb(desc) then
			observeOrb(desc :: BasePart)
		end
	end

	station.DescendantAdded:Connect(function(desc)
		if isStationOrb(desc) then
			observeOrb(desc :: BasePart)
		end
	end)
end

local function observeWildFolder(folder: Instance)
	for _, desc in ipairs(folder:GetDescendants()) do
		if desc.Name == "WildRiftOrb" and desc:IsA("BasePart") then
			observeOrb(desc)
		end
	end
	folder.DescendantAdded:Connect(function(desc)
		if desc.Name == "WildRiftOrb" and desc:IsA("BasePart") then
			observeOrb(desc)
		end
	end)
end

local function initStationObservers()
	for _, child in ipairs(Workspace:GetChildren()) do
		if isStationModel(child) then
			task.spawn(observeStationModel, child)
		elseif child.Name == "WildSingularities" then
			task.spawn(observeWildFolder, child)
		end
	end

	Workspace.ChildAdded:Connect(function(child)
		if isStationModel(child) then
			task.spawn(observeStationModel, child)
		elseif child.Name == "WildSingularities" then
			task.spawn(observeWildFolder, child)
		end
	end)

	local mainStation = Workspace:WaitForChild("CosmicStation", 10) :: Model?
	if mainStation then
		observeStationModel(mainStation)
	end
end

task.spawn(initStationObservers)

--------------------------------------------------------------------------------
-- 5. BOUCLE D'ANIMATION UNIFIÉE À 60 FPS (BATCHING HYPNOTIQUE SANS PHYSIQUE)
--------------------------------------------------------------------------------
local elapsed = 0
local frameCounter = 0
local UserInputService = game:GetService("UserInputService")
local IS_MOBILE = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled

local function setRigFxEnabled(parentPart: BasePart, rig: any, enabled: boolean)
	if rig._fxEnabled == enabled then return end
	rig._fxEnabled = enabled
	for _, d in ipairs(parentPart:GetChildren()) do
		if d:IsA("ParticleEmitter") then
			d.Enabled = enabled
		elseif d:IsA("PointLight") and IS_MOBILE then
			d.Enabled = enabled
		end
	end
end

RunService.RenderStepped:Connect(function(dt: number)
	local isFever = LocalPlayer and LocalPlayer:GetAttribute("IsFeverActive") == true
	local isOverclock = LocalPlayer and LocalPlayer:GetAttribute("IsOverclockActive") == true
	local speedMult = if isFever then 2.5 elseif isOverclock then 1.8 else 1.0
	local pulseMult = if isFever then 2.2 elseif isOverclock then 1.5 else 1.0

	elapsed += dt * speedMult
	frameCounter += 1

	local cam = Workspace.CurrentCamera
	local camPos = cam and cam.CFrame.Position
	local rigIdx = 0

	for parentPart, rig in pairs(activeRigs) do
		if not parentPart.Parent or not rig.Folder.Parent then
			activeRigs[parentPart] = nil
			continue
		end
		rigIdx += 1

		local centerCFrame = parentPart.CFrame
		if camPos then
			local delta = centerCFrame.Position - camPos
			local distSq = delta.X * delta.X + delta.Y * delta.Y + delta.Z * delta.Z
			if distSq > 57600 then -- > 240 studs : pause complète
				setRigFxEnabled(parentPart, rig, false)
				continue
			elseif distSq > 8100 then -- 90..240 studs : LOD 15 Hz + particules coupées
				setRigFxEnabled(parentPart, rig, false)
				if (frameCounter + rigIdx) % 4 ~= 0 then
					continue
				end
			else
				setRigFxEnabled(parentPart, rig, true)
			end
		end

		local t = elapsed

		for _, elem in ipairs(rig.Elements) do
			local eType = elem.Type

			if eType == "SculptedCore" then
				elem.Part.CFrame = centerCFrame * CFrame.Angles(0, t * elem.RotSpeed, 0)

			elseif eType == "Ring" then
				local rot = CFrame.Angles(0, t * elem.RotSpeed, 0)
				elem.Part.CFrame = centerCFrame * rot * elem.Tilt

			elseif eType == "PulsingRing" then
				-- Pas de mutation .Size chaque frame (évite rebuild AABB), rotation fluide + léger tilt
				local rot = CFrame.Angles(0, t * elem.RotSpeed, 0)
				local cf = centerCFrame
				if elem.OffsetY then
					cf = cf + Vector3.new(0, elem.OffsetY, 0)
				end
				elem.Part.CFrame = cf * rot * elem.Tilt

			elseif eType == "Satellite" then
				local angle = (t * elem.Speed) + elem.AngleOffset
				local x = math.cos(angle) * elem.Radius
				local z = math.sin(angle) * elem.Radius
				local y = math.sin((t * elem.BobFreq) + elem.AngleOffset) * elem.BobAmp
				local satPos = centerCFrame.Position + Vector3.new(x, y, z)
				local spin = CFrame.Angles(t * elem.SpinSpeed.X, t * elem.SpinSpeed.Y, t * elem.SpinSpeed.Z)
				elem.Part.CFrame = CFrame.new(satPos) * spin

			elseif eType == "Flare" then
				local pulse = math.sin((t * elem.PulseSpeed) + elem.AngleOffset) * elem.PulseAmp * pulseMult
				local r = elem.BaseRadius + pulse
				local angle = elem.AngleOffset + (t * 0.8)
				local pos = centerCFrame.Position + Vector3.new(math.cos(angle) * r, 0, math.sin(angle) * r)
				elem.Part.CFrame = CFrame.lookAt(pos, centerCFrame.Position) * CFrame.Angles(0, math.rad(90), 0)

			elseif eType == "PrecessingJets" then
				-- Faisceaux de pulsar tournoyant avec angle de précession magnétique
				local precAngle = math.sin(t * elem.PrecessionSpeed) * elem.PrecessionAngle
				local rotY = CFrame.Angles(0, t * 4.0, 0)
				local tiltCFrame = CFrame.Angles(precAngle, 0, 0) * rotY

				local dirN = (tiltCFrame * Vector3.new(0, 1, 0)).Unit
				local posN = centerCFrame.Position + (dirN * elem.OffsetDist)
				elem.JetN.CFrame = CFrame.lookAt(posN, posN + dirN) * CFrame.Angles(math.rad(90), 0, 0)

				local dirS = -dirN
				local posS = centerCFrame.Position + (dirS * elem.OffsetDist)
				elem.JetS.CFrame = CFrame.lookAt(posS, posS + dirS) * CFrame.Angles(math.rad(90), 0, 0)

			elseif eType == "Gyroscope" then
				for _, gRing in ipairs(elem.Rings) do
					local axisAngle = t * gRing.Speed
					local rot = if gRing.Axis.Z == 1 then CFrame.Angles(axisAngle, 0, math.rad(90))
						elseif gRing.Axis.X == 1 then CFrame.Angles(math.rad(90), axisAngle, 0)
						elseif gRing.Axis.Y == 1 then CFrame.Angles(0, axisAngle, math.rad(90))
						else CFrame.Angles(axisAngle * 0.7, axisAngle * 0.7, math.rad(90))
					gRing.Part.CFrame = centerCFrame * rot
				end

			elseif eType == "VerticalBeam" then
				local dir = elem.Direction
				local pulse = 1.0 + (math.sin(t * elem.PulseSpeed) * 0.12 * pulseMult)
				local h = (elem.Length / 2) * pulse
				local pos = centerCFrame.Position + Vector3.new(0, dir * (parentPart.Size.Y / 2 + h), 0)
				elem.Part.CFrame = CFrame.new(pos) * CFrame.Angles(math.rad(90), 0, 0)

			elseif eType == "BinaryOrbits" then
				local angleA = t * elem.Speed
				local angleB = angleA + math.pi
				local posA = centerCFrame.Position + Vector3.new(math.cos(angleA) * elem.Radius, math.sin(angleA * 2) * 0.5, math.sin(angleA) * elem.Radius)
				local posB = centerCFrame.Position + Vector3.new(math.cos(angleB) * elem.Radius, math.sin(angleB * 2) * 0.5, math.sin(angleB) * elem.Radius)
				elem.PartA.CFrame = CFrame.new(posA) * CFrame.Angles(t * 2, t * 2, 0)
				elem.PartB.CFrame = CFrame.new(posB) * CFrame.Angles(-t * 2, -t * 2, 0)

			elseif eType == "MoebiusPair" then
				local rotA = CFrame.Angles(elem.TiltA, t * elem.Speed, math.rad(90))
				local rotB = CFrame.Angles(elem.TiltB, -t * elem.Speed, math.rad(90))
				elem.PartA.CFrame = centerCFrame * rotA
				elem.PartB.CFrame = centerCFrame * rotB

			elseif eType == "CascadeTier" then
				local rot = CFrame.Angles(0, t * elem.RotSpeed, math.rad(90))
				elem.Part.CFrame = (centerCFrame + Vector3.new(0, elem.OffsetY, 0)) * rot

			elseif eType == "HarmonicCrown" then
				local angle = elem.AngleOffset + (t * elem.Speed)
				local x = math.cos(angle) * elem.Radius
				local z = math.sin(angle) * elem.Radius
				local y = math.sin((t * elem.WaveFreq) + elem.AngleOffset) * elem.WaveAmp
				local pos = centerCFrame.Position + Vector3.new(x, y, z)
				elem.Part.CFrame = CFrame.lookAt(pos, centerCFrame.Position) * CFrame.Angles(0, t * 2, 0)
			end
		end
	end
end)

return BlackHoleVisualBuilder