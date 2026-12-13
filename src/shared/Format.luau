-- Number formatting: 1234 -> "1.2K"

local Format = {}

local SUFFIXES = { "", "K", "M", "B", "T", "Qa", "Qi", "Sx", "Sp", "Oc", "No", "Dc" }

function Format.number(n: number): string
	n = math.floor(n)
	if n < 1000 then
		return tostring(n)
	end
	local value = n
	local index = 1
	while value >= 1000 and index < #SUFFIXES do
		value /= 1000
		index += 1
	end
	-- two decimals so big numbers still visibly tick up: 1.25K, 3.07M, 12.5B
	local text = string.format("%.2f", value):gsub("0+$", ""):gsub("%.$", "")
	return text .. SUFFIXES[index]
end

function Format.cash(n: number): string
	return "$" .. Format.number(n)
end

-- 754 -> "12:34", 4000 -> "1:06:40"
function Format.time(seconds: number): string
	seconds = math.max(0, math.floor(seconds))
	local h = seconds // 3600
	local m = (seconds % 3600) // 60
	local s = seconds % 60
	if h > 0 then
		return ("%d:%02d:%02d"):format(h, m, s)
	end
	return ("%d:%02d"):format(m, s)
end

return Format
