--!strict
-- CosmicLocalizationInit.luau : Initialise ou met à jour la LocalizationTable FR -> EN au démarrage du client
local LocalizationService = game:GetService("LocalizationService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local tableName = "CosmicLocalizationTable"
local existing = LocalizationService:FindFirstChild(tableName)
local tbl: LocalizationTable
if existing and existing:IsA("LocalizationTable") then
	tbl = existing
else
	if existing then
		existing:Destroy()
	end
	tbl = Instance.new("LocalizationTable")
	tbl.Name = tableName
	tbl.Parent = LocalizationService
end
tbl.SourceLocaleId = "fr"

local ok, data = pcall(function()
	local cfg = ReplicatedStorage:WaitForChild("CosmicConfig", 5)
	local mod = cfg and cfg:WaitForChild("CosmicLocalizationData", 5)
	return mod and require(mod) or nil
end)
if ok and type(data) == "table" then
	local entries = {}
	local idx = 0
	for src, en in pairs(data) do
		idx += 1
		table.insert(entries, {
			Key = "c" .. tostring(idx),
			Source = src,
			Values = { en = en },
		})
	end
	pcall(function()
		tbl:SetEntries(entries)
	end)
end
