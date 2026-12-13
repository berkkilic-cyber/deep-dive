-- The luck rolls every catch makes: rarity, size and (sometimes) a mutation.
-- Their value multipliers stack: a Giant Rainbow Mythic = 250 x 5 x 10 = 12,500x a normal Common.
-- Luck multiplies the chance of everything better than Common / Normal / no mutation.

local Rolls = {}

Rolls.Rarities = {
	{ id = "Common", chance = 70, mult = 1, color = Color3.fromRGB(200, 200, 200) },
	{ id = "Uncommon", chance = 20, mult = 2, color = Color3.fromRGB(90, 220, 90) },
	{ id = "Rare", chance = 7, mult = 5, color = Color3.fromRGB(70, 150, 255) },
	{ id = "Epic", chance = 2.5, mult = 15, color = Color3.fromRGB(190, 90, 255) },
	{ id = "Legendary", chance = 0.45, mult = 50, color = Color3.fromRGB(255, 190, 30) },
	{ id = "Mythic", chance = 0.05, mult = 250, color = Color3.fromRGB(255, 60, 120) },
}

-- scale: how big the creature looks
Rolls.Sizes = {
	{ id = "Tiny", chance = 15, mult = 0.5, scale = 0.6, lucky = false },
	{ id = "Normal", chance = 70, mult = 1, scale = 1, lucky = false },
	{ id = "Big", chance = 12, mult = 2, scale = 1.5, lucky = true },
	{ id = "Giant", chance = 3, mult = 5, scale = 2.2, lucky = true },
}

Rolls.MUTATION_CHANCE = 2 -- percent, before luck
Rolls.MUTATION_MAX_CHANCE = 40 -- luck can't push it past this
Rolls.Mutations = {
	{ id = "Golden", chance = 50, mult = 3, color = Color3.fromRGB(255, 205, 40) },
	{ id = "Glowing", chance = 30, mult = 5, color = Color3.fromRGB(120, 255, 200) },
	{ id = "Rainbow", chance = 15, mult = 10, color = Color3.fromRGB(255, 120, 255) },
	{ id = "Shadow", chance = 5, mult = 25, color = Color3.fromRGB(70, 40, 110) },
}

local byId = {}
for _, group in { Rolls.Rarities, Rolls.Sizes, Rolls.Mutations } do
	for _, entry in group do
		byId[entry.id] = entry
	end
end

function Rolls.get(id: string?)
	return if id then byId[id] else nil
end

function Rolls.rarityIndex(id: string): number
	for i, r in Rolls.Rarities do
		if r.id == id then
			return i
		end
	end
	return 1
end

-- Picks one entry; `boost(entry)` returns how much luck multiplies its chance.
local function pick(list, boost: (any) -> number, rng: Random)
	local total = 0
	for _, entry in list do
		total += entry.chance * boost(entry)
	end
	local roll = rng:NextNumber() * total
	for _, entry in list do
		roll -= entry.chance * boost(entry)
		if roll <= 0 then
			return entry
		end
	end
	return list[#list]
end

-- "1 in 1,234" odds of this exact roll at this luck (for the catch card).
local function chanceOf(list, entry, boost: (any) -> number): number
	local total = 0
	for _, e in list do
		total += e.chance * boost(e)
	end
	return entry.chance * boost(entry) / total
end

-- Rolls a catch. Returns { rarity, size, mutation?, mult, oneIn }.
function Rolls.roll(luck: number, rng: Random?, withMutation: boolean?)
	local r = rng or Random.new()
	local rarityBoost = function(entry)
		return if entry.id == "Common" then 1 else luck
	end
	local sizeBoost = function(entry)
		return if entry.lucky then luck else 1
	end
	local rarity = pick(Rolls.Rarities, rarityBoost, r)
	local size = pick(Rolls.Sizes, sizeBoost, r)
	local chance = chanceOf(Rolls.Rarities, rarity, rarityBoost) * chanceOf(Rolls.Sizes, size, sizeBoost)
	local mutation = nil
	if withMutation ~= false then
		local mutationChance = math.min(Rolls.MUTATION_CHANCE * luck, Rolls.MUTATION_MAX_CHANCE)
		if r:NextNumber() * 100 < mutationChance then
			mutation = pick(Rolls.Mutations, function()
				return 1
			end, r)
			chance *= mutationChance / 100 * chanceOf(Rolls.Mutations, mutation, function()
				return 1
			end)
		else
			chance *= 1 - mutationChance / 100
		end
	end
	local mult = rarity.mult * size.mult * (if mutation then mutation.mult else 1)
	return {
		rarity = rarity.id,
		size = size.id,
		mutation = mutation and mutation.id,
		mult = mult,
		oneIn = math.max(1, math.floor(1 / math.max(chance, 1e-9) + 0.5)),
	}
end

-- "Giant Rainbow Mythic Carp"
function Rolls.title(name: string, rarity: string, size: string?, mutation: string?): string
	local parts = {}
	if size and size ~= "Normal" then
		table.insert(parts, size)
	end
	if mutation then
		table.insert(parts, mutation)
	end
	table.insert(parts, rarity)
	table.insert(parts, name)
	return table.concat(parts, " ")
end

return Rolls
