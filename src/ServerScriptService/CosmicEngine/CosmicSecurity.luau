--!strict
-- CosmicSecurity.luau : Sécurité serveur, Leaky Bucket & PolicyService Fail-Closed
local PolicyService = game:GetService("PolicyService")
local HttpService = game:GetService("HttpService")

local CosmicSecurity = {
	JobId = (game.JobId ~= "" and game.JobId) or HttpService:GenerateGUID(false),
	LoadState = {} :: { [Player]: "Loading" | "Loaded" | "NewProfile" | "Failed" },
	PolicyState = {} :: { [Player]: "Pending" | "Restricted" | "Allowed" },
	SessionToken = {} :: { [Player]: string },
	SessionGeneration = {} :: { [Player]: number },
	RateBuckets = {} :: { [Player]: { [string]: { Tokens: number, LastTime: number } } },
}

function CosmicSecurity.IsFiniteNumber(v: unknown): boolean
	return typeof(v) == "number" and v == v and math.abs(v) ~= math.huge
end

function CosmicSecurity.InitPlayer(player: Player)
	CosmicSecurity.LoadState[player] = "Loading"
	CosmicSecurity.PolicyState[player] = "Pending"
	CosmicSecurity.SessionToken[player] = HttpService:GenerateGUID(false)
	CosmicSecurity.SessionGeneration[player] = 0
end

function CosmicSecurity.IsSessionReady(player: Player): boolean
	local st = CosmicSecurity.LoadState[player]
	return st == "Loaded" or st == "NewProfile"
end

function CosmicSecurity.ResolvePolicyAsync(player: Player, onUpdated: ((Player) -> ())?): boolean
	local resolved = false
	for attempt = 1, 2 do
		local okPol, polInfo = pcall(function()
			return PolicyService:GetPolicyInfoForPlayerAsync(player)
		end)
		if okPol and type(polInfo) == "table" then
			if CosmicSecurity.PolicyState[player] == "Pending" or CosmicSecurity.PolicyState[player] == nil then
				CosmicSecurity.PolicyState[player] = if polInfo.ArePaidRandomItemsRestricted == true then "Restricted" else "Allowed"
			end
			resolved = true
			break
		end
		if attempt < 2 then
			task.wait(0.5)
		end
	end

	if not resolved then
		if CosmicSecurity.PolicyState[player] == "Pending" or CosmicSecurity.PolicyState[player] == nil then
			if RunService:IsStudio() then
				CosmicSecurity.PolicyState[player] = "Allowed"
			else
				-- Fail-Closed en production si PolicyService ne répond pas, avec retry exponentiel en arrière-plan
				CosmicSecurity.PolicyState[player] = "Restricted"
				task.spawn(function()
					for _, delaySec in ipairs({ 5, 15, 30, 60 }) do
						task.wait(delaySec)
						if not player.Parent then
							return
						end
						local okRetry, polRetry = pcall(function()
							return PolicyService:GetPolicyInfoForPlayerAsync(player)
						end)
						if okRetry and type(polRetry) == "table" then
							CosmicSecurity.PolicyState[player] = if polRetry.ArePaidRandomItemsRestricted == true then "Restricted" else "Allowed"
							if onUpdated then
								pcall(onUpdated, player)
							end
							return
						end
					end
				end)
			end
		end
	end
	return CosmicSecurity.PolicyState[player] == "Restricted"
end

function CosmicSecurity.IsPaidRandomRestricted(player: Player): boolean
	-- Fail-Closed : tant que "Pending" ou "Restricted", retourne true
	return CosmicSecurity.PolicyState[player] ~= "Allowed"
end

function CosmicSecurity.WaitAndIsPaidRandomRestricted(player: Player, maxWaitSec: number?): boolean
	local limit = maxWaitSec or 2.0
	local startAt = os.clock()
	while CosmicSecurity.PolicyState[player] == "Pending" and (os.clock() - startAt < limit) do
		task.wait(0.05)
	end
	return CosmicSecurity.PolicyState[player] ~= "Allowed"
end

function CosmicSecurity.CheckRateLimit(player: Player, actionKey: string, maxTokens: number, refillPerSec: number): boolean
	local buckets = CosmicSecurity.RateBuckets[player]
	if not buckets then
		buckets = {}
		CosmicSecurity.RateBuckets[player] = buckets
	end
	local now = os.clock()
	local b = buckets[actionKey]
	if not b then
		b = { Tokens = maxTokens - 1, LastTime = now }
		buckets[actionKey] = b
		return true
	end
	local elapsed = math.max(0, now - b.LastTime)
	b.Tokens = math.min(maxTokens, b.Tokens + elapsed * refillPerSec)
	b.LastTime = now
	if b.Tokens < 1 then
		return false
	end
	b.Tokens -= 1
	return true
end

function CosmicSecurity.CleanupPlayer(player: Player)
	CosmicSecurity.LoadState[player] = nil
	CosmicSecurity.PolicyState[player] = nil
	CosmicSecurity.SessionToken[player] = nil
	CosmicSecurity.SessionGeneration[player] = nil
	CosmicSecurity.RateBuckets[player] = nil
end

return CosmicSecurity
