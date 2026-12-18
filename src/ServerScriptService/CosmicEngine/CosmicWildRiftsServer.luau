--!strict
-- CosmicWildRiftsServer.luau : Gestion serveur et validation anti-exploit des Failles Sauvages
local Workspace = game:GetService("Workspace")
local HttpService = game:GetService("HttpService")

local CosmicWildRiftsServer = {}

type WildRiftState = {
	Id: string,
	Model: Model,
	Orb: BasePart,
	TierEntry: any,
	Position: Vector3,
	ExpiresAt: number,
	Captured: boolean,
}

type WildCaptureSession = {
	RiftId: string,
	StartTime: number,
	MinWinDuration: number,
	MaxDuration: number,
}

local activeWildRifts: { [string]: WildRiftState } = {}
local activeWildCaptures: { [Player]: WildCaptureSession } = {}

local function getWildFolder(): Folder
	local f = Workspace:FindFirstChild("WildSingularities") :: Folder?
	if not f then
		f = Instance.new("Folder")
		f.Name = "WildSingularities"
		f.Parent = Workspace
	end
	return f
end

function CosmicWildRiftsServer.CleanupPlayer(player: Player)
	activeWildCaptures[player] = nil
end

function CosmicWildRiftsServer.Init(deps: {
	PlayerDataStore: { [Player]: any },
	Security: any,
	Remotes: any,
	BlackHolesConfig: any,
	WildRiftConfig: any,
	ComputeRankFromPurity: (number) -> (string, boolean),
	OnItemCaptured: (Player, any) -> (),
	SyncPlayer: (Player) -> (),
})
	local PlayerDataStore = deps.PlayerDataStore
	local Security = deps.Security
	local Remotes = deps.Remotes
	local BlackHolesConfig = deps.BlackHolesConfig
	local WildRiftConfig = deps.WildRiftConfig

	local wildRiftSpawnedEvent = Remotes.Events.WildRiftSpawnedEvent :: RemoteEvent
	local globalAnnounceEvent = Remotes.Events.GlobalAnnounceEvent :: RemoteEvent
	local startWildCaptureFunction = Remotes.Functions.StartWildCaptureFunction :: RemoteFunction
	local finishWildCaptureFunction = Remotes.Functions.FinishWildCaptureFunction :: RemoteFunction

	local function resolveWildBlackHoleForPlayer(dim: number, tierEntry: any)
		local clampedDim = math.clamp(dim or 1, 1, 15)
		local orderedBoxes = BlackHolesConfig.GetOrderedBoxKeys()
		local boxId = orderedBoxes[clampedDim] or "C1_Scrap"
		local box = BlackHolesConfig.GetRollBox(boxId)
		if tierEntry.IsApex and box and box.ApexId then
			local apexDef = BlackHolesConfig.GetBlackHoleById(box.ApexId)
			if apexDef then return apexDef end
		end
		local offset = math.clamp(tierEntry.SlotOffset or 1, 1, 3)
		local targetTier = (clampedDim - 1) * 3 + offset
		local byTier = BlackHolesConfig.GetBlackHoleByTier and BlackHolesConfig.GetBlackHoleByTier(targetTier)
		if byTier then return byTier end
		return BlackHolesConfig.GetBlackHoleById("T1_Fissure")
	end

	local function spawnWildRift()
		local posList = WildRiftConfig.SPAWN_POSITIONS
		if not posList or #posList == 0 then return end
		local pos = posList[math.random(1, #posList)]
		local tierEntry = WildRiftConfig.RollWildRift()
		local previewDef = resolveWildBlackHoleForPlayer(1, tierEntry)

		local riftId = HttpService:GenerateGUID(false)
		local folder = getWildFolder()

		local model = Instance.new("Model")
		model.Name = "WildRift_" .. string.sub(riftId, 1, 8)

		local orb = Instance.new("Part")
		orb.Name = "WildRiftOrb"
		orb.Shape = Enum.PartType.Ball
		orb.Size = Vector3.new(4.2, 4.2, 4.2)
		orb.Position = pos
		orb.Anchored = true
		orb.CanCollide = false
		orb.Material = Enum.Material.Neon
		orb.Color = tierEntry.Color
		orb:SetAttribute("BlackHoleId", previewDef.Id)
		orb:SetAttribute("MutationId", if tierEntry.IsApex then "Antimatter" else "Normal")
		orb:SetAttribute("Tier", previewDef.Tier or 3)
		orb:SetAttribute("IsApex", tierEntry.IsApex)
		orb:SetAttribute("Purity", 110.0)
		orb:SetAttribute("AnomalyRank", if tierEntry.IsApex then "Z" else "S")
		orb:SetAttribute("Scale", 1.35)
		orb:SetAttribute("WildRiftId", riftId)
		orb:SetAttribute("RarityKey", tierEntry.RarityKey)
		orb.Parent = model

		local prompt = Instance.new("ProximityPrompt")
		prompt.Name = "WildRiftPrompt"
		prompt.ObjectText = "🌀 Faille Sauvage [" .. string.upper(tierEntry.DisplayName) .. "]"
		prompt.ActionText = "Capturer la Singularité"
		prompt.KeyboardKeyCode = Enum.KeyCode.E
		prompt.HoldDuration = 0
		prompt.MaxActivationDistance = 16
		prompt.RequiresLineOfSight = false
		prompt:SetAttribute("WildRiftId", riftId)
		prompt.Parent = orb

		local bb = Instance.new("BillboardGui")
		bb.Name = "WildRiftBillboard"
		bb.Size = UDim2.new(0, 240, 0, 70)
		bb.StudsOffset = Vector3.new(0, 4.8, 0)
		bb.AlwaysOnTop = false
		bb.MaxDistance = 120
		bb.Parent = orb

		local lbl = Instance.new("TextLabel")
		lbl.Size = UDim2.new(1, 0, 1, 0)
		lbl.BackgroundTransparency = 1
		lbl.Font = Enum.Font.Bangers
		lbl.Text = string.format("🌀 FAILLE SAUVAGE\n★ %s ★\n[E] CAPTURER", string.upper(tierEntry.DisplayName))
		lbl.TextColor3 = tierEntry.Color
		lbl.TextSize = 18
		lbl.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
		lbl.TextStrokeTransparency = 0.1
		lbl.Parent = bb

		model.PrimaryPart = orb
		model.Parent = folder

		activeWildRifts[riftId] = {
			Id = riftId,
			Model = model,
			Orb = orb,
			TierEntry = tierEntry,
			Position = pos,
			ExpiresAt = os.clock() + WildRiftConfig.RIFT_LIFETIME,
			Captured = false,
		}

		wildRiftSpawnedEvent:FireAllClients({
			RiftId = riftId,
			RarityKey = tierEntry.RarityKey,
			DisplayName = tierEntry.DisplayName,
			Color = tierEntry.Color,
			Position = pos,
			Lifetime = WildRiftConfig.RIFT_LIFETIME,
		})

		if tierEntry.AnnounceGlobal then
			globalAnnounceEvent:FireAllClients({
				PlayerName = "COSMOS",
				ItemName = "FAILLE SAUVAGE " .. string.upper(tierEntry.DisplayName),
				TierId = previewDef.Tier or 3,
				Chance = "ÉVÉNEMENT",
				HighlightColor = tierEntry.Color,
			})
		end

		task.delay(WildRiftConfig.RIFT_LIFETIME, function()
			local r = activeWildRifts[riftId]
			if r and not r.Captured then
				local p = r.Orb and r.Orb:FindFirstChildOfClass("ProximityPrompt")
				if p then p.Enabled = false end
				task.delay(6, function()
					local r2 = activeWildRifts[riftId]
					if r2 and not r2.Captured then
						activeWildRifts[riftId] = nil
						if r2.Model and r2.Model.Parent then
							r2.Model:Destroy()
						end
					end
				end)
			end
		end)
	end

	startWildCaptureFunction.OnServerInvoke = function(player: Player, riftId: unknown)
		if not Security.IsSessionReady(player) or not Security.CheckRateLimit(player, "WildCaptureStart", 6, 2) then
			return { Success = false, Error = "Action trop rapide ou profil en chargement" }
		end
		local d = PlayerDataStore[player]
		if not d or typeof(riftId) ~= "string" then
			return { Success = false, Error = "Requête invalide" }
		end

		local rift = activeWildRifts[riftId]
		if not rift or rift.Captured or os.clock() > rift.ExpiresAt or not rift.Model.Parent then
			return { Success = false, Error = "Faille expirée ou déjà capturée" }
		end

		local char = player.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not hrp or (hrp.Position - rift.Position).Magnitude > 35 then
			return { Success = false, Error = "Approchez-vous de la Faille Sauvage !" }
		end

		local targetBh = resolveWildBlackHoleForPlayer(d.Dimension or 1, rift.TierEntry)
		local diff = WildRiftConfig.GetDifficulty(rift.TierEntry.RarityKey)
		local minWinDuration = math.max(1.25, ((1.0 - 0.35) / math.max(0.1, diff.FillRate or 0.35)) - 0.15)
		local maxDuration = (diff.Duration or 4.5) + 8.0

		activeWildCaptures[player] = {
			RiftId = riftId,
			StartTime = os.clock(),
			MinWinDuration = minWinDuration,
			MaxDuration = maxDuration,
		}

		return {
			Success = true,
			RiftId = riftId,
			RarityKey = rift.TierEntry.RarityKey,
			DisplayName = rift.TierEntry.DisplayName,
			Color = rift.TierEntry.Color,
			Difficulty = diff,
			TargetId = targetBh.Id,
			TargetName = targetBh.Name,
		}
	end

	finishWildCaptureFunction.OnServerInvoke = function(player: Player, riftId: unknown, won: unknown)
		if not Security.IsSessionReady(player) or not Security.CheckRateLimit(player, "WildCaptureFinish", 6, 2) then
			return { Success = false, Error = "Action trop rapide ou profil en chargement" }
		end
		local d = PlayerDataStore[player]
		if not d or typeof(riftId) ~= "string" or typeof(won) ~= "boolean" then
			return { Success = false, Error = "Requête invalide" }
		end

		local session = activeWildCaptures[player]
		activeWildCaptures[player] = nil
		if not session or session.RiftId ~= riftId then
			return { Success = false, Error = "Session de capture invalide" }
		end

		local elapsed = os.clock() - session.StartTime
		if elapsed > session.MaxDuration then
			return { Success = false, Error = "Session de capture expirée" }
		end

		local rift = activeWildRifts[riftId]
		if won then
			local char = player.Character
			local hrp = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
			if elapsed < session.MinWinDuration or not rift or not hrp or (hrp.Position - rift.Position).Magnitude > 45 then
				return { Success = false, Won = false, Error = "Validation physique de capture échouée" }
			end
		end

		if won and rift and not rift.Captured and os.clock() <= (rift.ExpiresAt + 6) then
			rift.Captured = true
			activeWildRifts[riftId] = nil
			if rift.Model and rift.Model.Parent then
				rift.Model:Destroy()
			end

			local targetBh = resolveWildBlackHoleForPlayer(d.Dimension or 1, rift.TierEntry)
			local uid = HttpService:GenerateGUID(false)
			local purity = math.round((95.0 + math.random() * 25.0) * 10) / 10
			local rank, halo = deps.ComputeRankFromPurity(purity)
			local mutId = if rift.TierEntry.IsApex then "Antimatter" else "Normal"
			local instStats = BlackHolesConfig.RollInstanceStats(false)

			local newItem = {
				Uid = uid,
				Id = targetBh.Id,
				Mutation = mutId,
				Purity = purity,
				AnomalyRank = rank,
				HaloDore = halo,
				Stats = instStats,
			}
			table.insert(d.Inventory, newItem)
			d.DiscoveredBlackHoles = d.DiscoveredBlackHoles or {}
			d.DiscoveredBlackHoles[targetBh.Id] = true
			d.Codex = d.Codex or {}
			d.Codex[targetBh.Id .. ":" .. mutId] = true

			deps.OnItemCaptured(player, d)

			return {
				Success = true,
				Won = true,
				Item = newItem,
				Message = string.format("🌀 [%s] (%s) CAPTURÉ !", string.upper(targetBh.Name), rank),
			}
		else
			d.PackCrystals = (d.PackCrystals or 0) + 1
			deps.SyncPlayer(player)
			return {
				Success = true,
				Won = false,
				Message = "💨 La Faille Sauvage s'est dissipée ! (+1 💎 consolation)",
			}
		end
	end

	task.spawn(function()
		task.wait(WildRiftConfig.INITIAL_SPAWN_DELAY)
		while true do
			pcall(spawnWildRift)
			task.wait(WildRiftConfig.SPAWN_INTERVAL)
		end
	end)
end

return CosmicWildRiftsServer
