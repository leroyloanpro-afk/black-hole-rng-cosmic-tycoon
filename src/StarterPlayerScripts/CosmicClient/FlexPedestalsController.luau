--!strict
-- FlexPedestalsController.luau : Animation locale fluide des Piédestaux Holographiques sur toutes les Stations
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local pedestals = {}
local registeredPedestals: { [Instance]: boolean } = {}
local observedStations: { [Instance]: boolean } = {}

local function isStationModel(inst: Instance): boolean
	return inst:IsA("Model") and (inst.Name == "CosmicStation" or string.match(inst.Name, "^CosmicStation_%d+$") ~= nil)
end

local function registerStationPedestals(station: Instance)
	if not isStationModel(station) then return end
	if not observedStations[station] then
		observedStations[station] = true
		station.DescendantAdded:Connect(function(desc)
			if desc.Name == "TrophyOrb" or desc.Name == "TrophyAccretion" or string.sub(desc.Name, 1, 13) == "FlexPedestal_" then
				task.defer(registerStationPedestals, station)
			end
		end)
	end
	for i = 1, 3 do
		local ped = station:FindFirstChild("FlexPedestal_" .. i)
		if ped and not registeredPedestals[ped] then
			local orb = ped:FindFirstChild("TrophyOrb") :: BasePart?
			local acc = ped:FindFirstChild("TrophyAccretion") :: BasePart?
			if orb and acc then
				registeredPedestals[ped] = true
				table.insert(pedestals, {
					Pedestal = ped,
					Orb = orb,
					Accretion = acc,
					BaseY = orb.Position.Y,
					InitialAngle = i * (math.pi * 2 / 3),
				})
			end
		end
	end
end

for _, child in ipairs(Workspace:GetChildren()) do
	registerStationPedestals(child)
end

Workspace.ChildAdded:Connect(function(child)
	if isStationModel(child) then
		task.delay(0.25, function()
			registerStationPedestals(child)
		end)
	end
end)

task.spawn(function()
	local firstStation = Workspace:WaitForChild("CosmicStation", 10)
	if firstStation then
		registerStationPedestals(firstStation)
	end
end)

local elapsed = 0
RunService.RenderStepped:Connect(function(dt: number)
	elapsed += dt
	for idx = #pedestals, 1, -1 do
		local item = pedestals[idx]
		if not item.Pedestal.Parent or not item.Orb or not item.Orb.Parent or not item.Accretion or not item.Accretion.Parent then
			registeredPedestals[item.Pedestal] = nil
			table.remove(pedestals, idx)
		else
			local bob = math.sin(elapsed * 2 + item.InitialAngle) * 0.25
			local currentPos = Vector3.new(item.Orb.Position.X, item.BaseY + bob, item.Orb.Position.Z)
			item.Orb.Position = currentPos

			-- Rotation fluide du disque d'accrétion de base si actif
			if item.Accretion.Transparency < 0.9 then
				local rotCFrame = CFrame.new(currentPos)
					* CFrame.Angles(0, elapsed * 1.5 + item.InitialAngle, 0)
					* CFrame.Angles(0, 0, math.rad(90))
				item.Accretion.CFrame = rotCFrame
			end
		end
	end
end)

return true
