--!strict
-- AscensionConfig.luau : Configuration partagée Pilier 4 — Ascension Multiverselle (Univers II+) & Encodage Classements Globaux

local AscensionConfig = {}

AscensionConfig.REQUIRED_DIMENSION = 15
AscensionConfig.ASCENSION_CREDITS_COST = 25_000_000_000_000_000 -- $25.0 Qa
AscensionConfig.ANTIMATTER_REWARD = 250
AscensionConfig.MIN_STARTING_CRYSTALS = 25

AscensionConfig.GPM_BONUS_PER_UNIVERSE = 1.0          -- +1.0x par Univers au-delà d'U-I (U1=1.0, U2=2.0, U3=3.0...)
AscensionConfig.MUTATION_LUCK_PER_UNIVERSE = 0.35   -- +0.35x par Univers au-delà d'U-I
AscensionConfig.MUTATION_LUCK_MAX_MULT = 4.50         -- Plafond x4.50 (atteint à U-XI)

AscensionConfig.POWER_SCORE_SCALE = 1_000_000
AscensionConfig.CODEX_UNIVERSE_MOD = 1000
AscensionConfig.EXPLORER_ROLLS_MOD = 100_000_000
AscensionConfig.MAX_CODEX_ENTRIES = 1365

local ROMAN_NUMERALS: { { Value: number, Symbol: string } } = {
	{ Value = 1000, Symbol = "M" },
	{ Value = 900, Symbol = "CM" },
	{ Value = 500, Symbol = "D" },
	{ Value = 400, Symbol = "CD" },
	{ Value = 100, Symbol = "C" },
	{ Value = 90, Symbol = "XC" },
	{ Value = 50, Symbol = "L" },
	{ Value = 40, Symbol = "XL" },
	{ Value = 10, Symbol = "X" },
	{ Value = 9, Symbol = "IX" },
	{ Value = 5, Symbol = "V" },
	{ Value = 4, Symbol = "IV" },
	{ Value = 1, Symbol = "I" },
}

function AscensionConfig.ClampUniverse(universe: number?): number
	local n = tonumber(universe) or 1
	if n ~= n or n == math.huge or n == -math.huge then
		return 1
	end
	return math.max(1, math.floor(n))
end

function AscensionConfig.GetUniverseGpmMultiplier(universe: number?): number
	local u = AscensionConfig.ClampUniverse(universe)
	return 1.0 + (u - 1) * AscensionConfig.GPM_BONUS_PER_UNIVERSE
end

function AscensionConfig.GetUniverseMutationLuckMultiplier(universe: number?): number
	local u = AscensionConfig.ClampUniverse(universe)
	if u <= 1 then
		return 1.0
	end
	return math.min(
		AscensionConfig.MUTATION_LUCK_MAX_MULT,
		1.0 + (u - 1) * AscensionConfig.MUTATION_LUCK_PER_UNIVERSE
	)
end

function AscensionConfig.FormatRoman(universe: number?): string
	local rem = AscensionConfig.ClampUniverse(universe)
	local parts: { string } = {}
	for _, pair in ipairs(ROMAN_NUMERALS) do
		while rem >= pair.Value do
			table.insert(parts, pair.Symbol)
			rem -= pair.Value
		end
	end
	return table.concat(parts)
end

-- Encodage logarithmique 64-bit safe pour OrderedDataStore (supporte jusqu'à $10^300)
function AscensionConfig.EncodePowerScore(gpm: number?): number
	local v = tonumber(gpm) or 0
	if v ~= v or v <= 0 then
		return 0
	end
	if v == math.huge then
		return 308 * AscensionConfig.POWER_SCORE_SCALE
	end
	if v < 1 then
		return 1
	end
	local encoded = math.floor(math.log10(v) * AscensionConfig.POWER_SCORE_SCALE + 0.5)
	return math.max(1, encoded)
end

function AscensionConfig.DecodePowerScore(score: number?): number
	local s = tonumber(score) or 0
	if s ~= s or s <= 0 then
		return 0
	end
	local exp = s / AscensionConfig.POWER_SCORE_SCALE
	if exp > 308 then
		exp = 308
	end
	return 10 ^ exp
end

-- Encodage Codex : codexCount * 1000 + universe
function AscensionConfig.EncodeCodexScore(codexCount: number?, universe: number?): number
	local c = tonumber(codexCount) or 0
	if c ~= c or c < 0 then
		c = 0
	end
	c = math.floor(c)
	local u = math.clamp(AscensionConfig.ClampUniverse(universe), 1, AscensionConfig.CODEX_UNIVERSE_MOD - 1)
	return c * AscensionConfig.CODEX_UNIVERSE_MOD + u
end

function AscensionConfig.DecodeCodexScore(score: number?): (number, number)
	local s = tonumber(score) or 0
	if s ~= s or s < 0 then
		s = 0
	end
	s = math.floor(s)
	local codexCount = math.floor(s / AscensionConfig.CODEX_UNIVERSE_MOD)
	local universe = s % AscensionConfig.CODEX_UNIVERSE_MOD
	if universe < 1 then
		universe = 1
	end
	return codexCount, universe
end

-- Encodage Explorateur : universe * 100_000_000 + totalRolls
function AscensionConfig.EncodeExplorerScore(universe: number?, totalRolls: number?): number
	local u = AscensionConfig.ClampUniverse(universe)
	local r = tonumber(totalRolls) or 0
	if r ~= r or r < 0 then
		r = 0
	end
	local clampedRolls = math.clamp(math.floor(r), 0, AscensionConfig.EXPLORER_ROLLS_MOD - 1)
	return u * AscensionConfig.EXPLORER_ROLLS_MOD + clampedRolls
end

function AscensionConfig.DecodeExplorerScore(score: number?): (number, number)
	local s = tonumber(score) or 0
	if s ~= s or s < 0 then
		s = 0
	end
	s = math.floor(s)
	local universe = math.floor(s / AscensionConfig.EXPLORER_ROLLS_MOD)
	if universe < 1 then
		universe = 1
	end
	local totalRolls = s % AscensionConfig.EXPLORER_ROLLS_MOD
	return universe, totalRolls
end

return table.freeze(AscensionConfig)
