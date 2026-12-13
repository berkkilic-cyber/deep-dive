-- All the game math in one place, shared by the server (which decides) and the UI (which shows it).

local Config = require(script.Parent.Config)
local Gear = require(script.Parent.Gear)
local Rolls = require(script.Parent.Rolls)

local Formulas = {}

-- Rebirth table (from the game plan). Index = rebirths + 1.
-- mult: training multiplier. limit: most Lungs you can have (math.huge = no limit).
Formulas.Rebirths = {
	{ mult = 1, limit = 1000 }, -- 0 rebirths: Lake
	{ mult = 1.5, limit = 2500 }, -- 1: River
	{ mult = 2, limit = 6000 }, -- 2: Sea
	{ mult = 3, limit = 15000 },
	{ mult = 4, limit = 40000 }, -- 4: Ocean
	{ mult = 5, limit = 100000 },
	{ mult = 6, limit = 250000 }, -- 6: Deep Ocean
	{ mult = 7, limit = 600000 },
	{ mult = 8, limit = 1500000 }, -- 8: Abyss
	{ mult = 9, limit = 4000000 },
	{ mult = 10, limit = math.huge }, -- 10 (max): Lost City
}

function Formulas.rebirthInfo(rebirths: number)
	return Formulas.Rebirths[math.clamp(rebirths, 0, #Formulas.Rebirths - 1) + 1]
end

function Formulas.rebirthMult(rebirths: number): number
	return Formulas.rebirthInfo(rebirths).mult
end

function Formulas.lungLimit(rebirths: number): number
	return Formulas.rebirthInfo(rebirths).limit
end

-- Lungs per tap = trainer power x rebirth multiplier x training spot bonus x extra
function Formulas.lungsPerTap(trainerLevel: number, rebirths: number, spotMult: number, extra: number?): number
	local trainer = Gear.Trainers[math.clamp(trainerLevel, 1, #Gear.Trainers)]
	return math.max(1, math.floor(trainer.power * Formulas.rebirthMult(rebirths) * spotMult * (extra or 1)))
end

-- Seconds of air for a full tank.
function Formulas.airSeconds(tankLevel: number): number
	local tank = Gear.Tanks[math.clamp(tankLevel, 1, #Gear.Tanks)]
	return Config.BASE_AIR + tank.air
end

-- Air used per second at a depth (0 at the surface .. 1 at the bottom).
function Formulas.airDrain(depthShare: number): number
	return 1 + math.clamp(depthShare, 0, 1) * (Config.DEEP_AIR_DRAIN - 1)
end

function Formulas.swimSpeed(flippersLevel: number): number
	local flippers = Gear.Flippers[math.clamp(flippersLevel, 1, #Gear.Flippers)]
	return Config.BASE_SWIM_SPEED * flippers.speed
end

function Formulas.harpoon(level: number)
	return Gear.Harpoons[math.clamp(level, 1, #Gear.Harpoons)]
end

-- How deep (studs below the surface) your Lungs let you go in a world.
function Formulas.depthLimit(world, lungs: number): number
	local share = math.clamp(lungs / world.fullDepthLungs, 0, 1)
	share = Config.MIN_DEPTH_SHARE + (1 - Config.MIN_DEPTH_SHARE) * math.sqrt(share)
	return world.depth * share
end

-- The depth shown to players and on the leaderboard ("1,234m"): deeper worlds start deeper.
function Formulas.meters(world, depthStuds: number): number
	return math.floor(world.baseMeters + math.max(depthStuds, 0))
end

-- Harpoon taps needed to catch a creature.
function Formulas.tapsNeeded(creature, harpoonLevel: number): number
	local taps = math.ceil(creature.toughness / Formulas.harpoon(harpoonLevel).power)
	return math.clamp(taps, 1, Config.MAX_TAPS)
end

-- Value bonus for loot found deep down (x1 at the surface, x3 at the bottom).
function Formulas.depthBonus(depthShare: number): number
	return 1 + math.clamp(depthShare, 0, 1) * 2
end

-- Cash per second a caught creature earns in the aquarium (before pass / boost bonuses).
function Formulas.creatureIncome(creature, world, roll, depthShare: number): number
	return creature.income * world.lootMult * roll.mult * Formulas.depthBonus(depthShare)
end

-- Instant cash for a treasure (before pass / boost bonuses).
function Formulas.treasureValue(treasure, world, rarity: string, depthShare: number): number
	local r = Rolls.get(rarity)
	return math.floor(treasure.value * world.lootMult * (if r then r.mult else 1) * Formulas.depthBonus(depthShare))
end

-- What a cash pack (Config.Products.Cash...) is worth for this player right now:
-- `minutes` of their cash per second, never less than minCash x their best world's loot.
function Formulas.cashPack(pack, cashPerSecond: number, rebirths: number): number
	local Worlds = require(script.Parent.Worlds)
	local lootMult = 1
	for _, world in Worlds.list do
		if rebirths >= world.rebirths then
			lootMult = math.max(lootMult, world.lootMult)
		end
	end
	return math.floor(math.max(pack.minCash * lootMult, cashPerSecond * pack.minutes * 60))
end

return Formulas
