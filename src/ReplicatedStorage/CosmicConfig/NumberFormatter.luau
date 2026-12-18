--!strict
local NumberFormatter = {}

local SUFFIXES = {
	"", "K", "M", "B", "T", "Qa", "Qi", "Sx", "Sp", "Oc", "No", "Dc"
}

function NumberFormatter.Format(n: number): string
	if n < 0 then
		return "-" .. NumberFormatter.Format(-n)
	end
	if n < 1000 then
		return string.format("%d", math.floor(n))
	end
	
	local tier = math.floor(math.log10(n) / 3)
	if tier >= #SUFFIXES then
		tier = #SUFFIXES - 1
	end
	
	local scaled = n / (10 ^ (tier * 3))
	local suffix = SUFFIXES[tier + 1]
	
	if scaled >= 100 then
		return string.format("%.0f%s", scaled, suffix)
	elseif scaled >= 10 then
		return string.format("%.1f%s", scaled, suffix)
	else
		return string.format("%.2f%s", scaled, suffix)
	end
end

return table.freeze(NumberFormatter)
