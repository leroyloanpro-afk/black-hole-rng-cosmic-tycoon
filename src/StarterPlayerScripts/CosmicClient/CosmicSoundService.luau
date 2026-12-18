--!strict
local SoundService = game:GetService("SoundService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ContentProvider = game:GetService("ContentProvider")

local CosmicConfig = ReplicatedStorage:WaitForChild("CosmicConfig")
local SoundAssets = require(CosmicConfig:WaitForChild("SoundAssets"))

local CosmicSoundService = {}

-- Groupe audio principal pour un mixage propre
local soundGroup = Instance.new("SoundGroup")
soundGroup.Name = "CosmicSFX"
soundGroup.Volume = 0.72
soundGroup.Parent = SoundService

-- Musique de fond cosmique douce en boucle
local musicGroup = Instance.new("SoundGroup")
musicGroup.Name = "CosmicMusic"
musicGroup.Volume = 0.22
musicGroup.Parent = SoundService

local ambientMusic = Instance.new("Sound")
ambientMusic.Name = "CosmicAmbientLoop"
ambientMusic.SoundId = SoundAssets.AmbientCosmic
ambientMusic.Volume = 1.0
ambientMusic.Looped = true
ambientMusic.SoundGroup = musicGroup
ambientMusic.Parent = SoundService
task.defer(function()
	pcall(function()
		ambientMusic:Play()
	end)
end)

local activeLoops: { [string]: Sound } = {}
local soundPool: { Sound } = {}
local POOL_SIZE = 12
local poolIndex = 1

for i = 1, POOL_SIZE do
	local s = Instance.new("Sound")
	s.Name = "PooledSFX_" .. i
	s.SoundGroup = soundGroup
	s.Parent = SoundService
	soundPool[i] = s
end

-- Préchargement asynchrone des sons pour éviter tout micro-freeze au premier déclenchement
task.spawn(function()
	local preloadList = {}
	for _, assetId in pairs(SoundAssets) do
		if typeof(assetId) == "string" and assetId ~= "" then
			local s = Instance.new("Sound")
			s.SoundId = assetId
			table.insert(preloadList, s)
		end
	end
	pcall(function()
		ContentProvider:PreloadAsync(preloadList)
	end)
	for _, s in ipairs(preloadList) do
		s:Destroy()
	end
end)

function CosmicSoundService.Play(soundId: string, baseVolume: number?, modulatePitch: boolean?): Sound
	local sound = soundPool[poolIndex]
	poolIndex = (poolIndex % POOL_SIZE) + 1

	sound.SoundId = soundId
	sound.Volume = baseVolume or 0.65

	if modulatePitch ~= false then
		-- Pitch modulé aléatoirement entre 0.85 et 1.15 pour éviter la fatigue auditive
		sound.PlaybackSpeed = math.random(85, 115) / 100
	else
		sound.PlaybackSpeed = 1.0
	end

	sound:Play()
	return sound
end

local lastScrapHitAt = 0
function CosmicSoundService.PlayScrapHit()
	local now = os.clock()
	if now - lastScrapHitAt < 0.15 then return end
	lastScrapHitAt = now
	local sounds = { SoundAssets.MetalClang, SoundAssets.ScrapHit }
	local pick = sounds[math.random(1, #sounds)]
	CosmicSoundService.Play(pick, 0.16, true)
end

function CosmicSoundService.PlayCrystalPickup()
	CosmicSoundService.Play(SoundAssets.CrystalPickup, 0.30, true)
end

function CosmicSoundService.PlayCaseOpen()
	CosmicSoundService.Play(SoundAssets.CaseOpen, 0.45, false)
end

function CosmicSoundService.PlayCashRegister()
	CosmicSoundService.Play(SoundAssets.CashRegister, 0.38, true)
end

function CosmicSoundService.PlayBassDrop()
	CosmicSoundService.Play(SoundAssets.BassDrop, 0.55, false)
end

function CosmicSoundService.PlayUIClick()
	CosmicSoundService.Play(SoundAssets.ButtonClick, 0.30, true)
end

function CosmicSoundService.PlayCaseTick()
	local sound = soundPool[poolIndex]
	poolIndex = (poolIndex % POOL_SIZE) + 1
	sound.SoundId = SoundAssets.CaseTick
	sound.Volume = 0.22
	sound.PlaybackSpeed = math.random(96, 105) / 100
	sound:Play()
end

local lastRobotBlipAt = 0
function CosmicSoundService.PlayRobotBlip()
	local now = os.clock()
	if now - lastRobotBlipAt < 0.085 then return end
	lastRobotBlipAt = now
	local sound = soundPool[poolIndex]
	poolIndex = (poolIndex % POOL_SIZE) + 1
	sound.SoundId = SoundAssets.RobotBlip
	sound.Volume = 0.28
	sound.PlaybackSpeed = math.random(94, 108) / 100
	sound:Play()
end

function CosmicSoundService.PlayServerAlert()
	CosmicSoundService.Play(SoundAssets.ServerAlert, 0.55, false)
end

function CosmicSoundService.PlayPurchaseSuccess()
	CosmicSoundService.Play(SoundAssets.PurchaseSuccess, 0.5, true)
end

function CosmicSoundService.PlayPurchaseFailed()
	CosmicSoundService.Play(SoundAssets.PurchaseFailed, 0.45, false)
end

function CosmicSoundService.PlayRebirthBoom()
	CosmicSoundService.Play(SoundAssets.RebirthBoom, 1.0, false)
end

function CosmicSoundService.StartNuclearAlarm()
	if activeLoops["NuclearAlarm"] then return end
	local loop = Instance.new("Sound")
	loop.Name = "NuclearAlarmLoop"
	loop.SoundId = SoundAssets.NuclearAlarm
	loop.Volume = 0.45
	loop.Looped = true
	loop.PlaybackSpeed = 1.15
	loop.SoundGroup = soundGroup
	loop.Parent = SoundService
	loop:Play()
	activeLoops["NuclearAlarm"] = loop
end

function CosmicSoundService.StopNuclearAlarm()
	local loop = activeLoops["NuclearAlarm"]
	if loop then
		loop:Stop()
		loop:Destroy()
		activeLoops["NuclearAlarm"] = nil
	end
end

return table.freeze(CosmicSoundService)
