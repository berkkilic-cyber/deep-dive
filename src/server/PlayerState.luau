-- Pushes a player's saved data out to attributes and leaderstats, and works out the
-- numbers that depend on many things at once: luck, cash multiplier, cash per second.
-- The client UI reads the attributes (Cash, Lungs, Luck, ...).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Formulas = require(ReplicatedStorage.Shared.Formulas)
local DataService = require(script.Parent.DataService)

local PlayerState = {}

function PlayerState.boostActive(data, name: string): boolean
	return (data.boosts and data.boosts[name] or 0) > os.time()
end

function PlayerState.hasPass(data, name: string): boolean
	return data.passes ~= nil and data.passes[name] == true
end

function PlayerState.tideActive(): boolean
	return (workspace:GetAttribute("TideEnds") or 0) > os.time()
end

-- Everything that multiplies luck, multiplied together.
function PlayerState.luck(player: Player, data): number
	local luck = Formulas.harpoon(data.harpoon).luck
	local bonus = 1 + ((player:GetAttribute("FriendLuck") :: number?) or 0)
	if player:GetAttribute("InGroup") then
		bonus += Config.GROUP_LUCK
	end
	if PlayerState.hasPass(data, "VIP") then
		bonus += Config.VIP_LUCK
	end
	luck *= bonus
	if PlayerState.hasPass(data, "DoubleLuck") then
		luck *= 2
	end
	if PlayerState.boostActive(data, "Luck") then
		luck *= Config.BOOST_LUCK
	end
	if PlayerState.boostActive(data, "Potion") then
		luck *= Config.LUCK_POTION
	end
	if PlayerState.tideActive() then
		luck *= Config.EVENT_LUCK
	end
	return luck
end

-- Everything that multiplies cash you earn (treasure and aquarium).
function PlayerState.cashMult(data): number
	local mult = 1
	if PlayerState.hasPass(data, "DoubleCash") then
		mult *= 2
	end
	if PlayerState.boostActive(data, "Money") then
		mult *= Config.BOOST_MONEY
	end
	local pages = 0
	for _ in data.pages or {} do
		pages += 1
	end
	return mult * (1 + pages * Config.PAGE_BONUS)
end

-- Aquarium creatures' income before multipliers.
function PlayerState.baseIncome(data): number
	local total = 0
	for _, entry in data.aquarium do
		total += entry.income
	end
	return total
end

-- Your aquarium upgrade tier (Config.AQUARIUM_TIERS).
function PlayerState.aquariumTier(data)
	local level = math.clamp(data.aquariumLevel or 1, 1, #Config.AQUARIUM_TIERS)
	return Config.AQUARIUM_TIERS[level], level
end

-- What one creature earns per second with every bonus (cash passes, boosts, book pages, tank).
function PlayerState.creatureIncome(data, entry): number
	return entry.income * PlayerState.cashMult(data) * PlayerState.aquariumTier(data).income
end

function PlayerState.incomePerSecond(data): number
	return PlayerState.baseIncome(data) * PlayerState.cashMult(data) * PlayerState.aquariumTier(data).income
end

function PlayerState.aquariumSlots(data): number
	return Config.AQUARIUM_SLOTS
		+ PlayerState.aquariumTier(data).slots
		+ (if PlayerState.hasPass(data, "BiggerAquarium") then Config.BIGGER_AQUARIUM_SLOTS else 0)
end

-- How many creatures your net holds before you must carry them to your aquarium.
function PlayerState.carryLimit(data): number
	return if PlayerState.hasPass(data, "BigNet") then Config.BIG_NET_LIMIT else Config.CARRY_LIMIT
end

function PlayerState.createLeaderstats(player: Player)
	local stats = Instance.new("Folder")
	stats.Name = "leaderstats"
	for _, name in { "Cash", Config.Text.StatName, "Rebirths" } do
		local value = Instance.new("NumberValue")
		value.Name = name
		value.Parent = stats
	end
	stats.Parent = player
end

function PlayerState.sync(player: Player)
	local data = DataService.get(player)
	if not data then
		return
	end
	player:SetAttribute("Trainer", data.trainer)
	player:SetAttribute("Tank", data.tank)
	player:SetAttribute("Flippers", data.flippers)
	player:SetAttribute("Harpoon", data.harpoon)
	player:SetAttribute("Rebirths", data.rebirths)
	local limit = Formulas.lungLimit(data.rebirths)
	player:SetAttribute("LungLimit", if limit == math.huge then -1 else limit) -- -1 = no limit
	player:SetAttribute("HighestLungs", data.highestLungs)
	player:SetAttribute("TutorialStep", data.tutorialStep or 1)
	player:SetAttribute("Potions", data.potions or 0)
	player:SetAttribute("Deepest", data.stats.deepest or 0)
	player:SetAttribute("Dives", data.stats.dives or 0)
	player:SetAttribute("Caught", data.stats.caught or 0)
	player:SetAttribute("AutoTrain", data.autoTrain == true)
	player:SetAttribute("StarterBought", data.starterBought == true)
	for name in Config.GamePasses do
		player:SetAttribute("Pass_" .. name, PlayerState.hasPass(data, name))
	end
	player:SetAttribute("GroupRewardAt", data.groupRewardAt or 0)
	player:SetAttribute("MoneyBoostEnds", data.boosts.Money or 0)
	player:SetAttribute("LuckBoostEnds", data.boosts.Luck or 0)
	player:SetAttribute("PotionEnds", data.boosts.Potion or 0)
	player:SetAttribute("Luck", PlayerState.luck(player, data))
	player:SetAttribute("CashMult", PlayerState.cashMult(data))
	player:SetAttribute("Lungs", data.lungs)
	player:SetAttribute("CashPerSecond", PlayerState.incomePerSecond(data))
	player:SetAttribute("AquariumLevel", select(2, PlayerState.aquariumTier(data)))
	player:SetAttribute("Carrying", #(data.carry or {}))
	player:SetAttribute("CarryLimit", PlayerState.carryLimit(data))
	player:SetAttribute("Cash", data.cash)

	local stats = player:FindFirstChild("leaderstats")
	if stats then
		local values = {
			Cash = data.cash,
			[Config.Text.StatName] = data.lungs,
			Rebirths = data.rebirths,
		}
		for name, value in values do
			local v = stats:FindFirstChild(name) :: NumberValue?
			if v then
				v.Value = value
			end
		end
	end
end

-- Adds cash (already multiplied) and Lungs safely, respecting the Lung limit.
function PlayerState.addLungs(data, amount: number): number
	local limit = Formulas.lungLimit(data.rebirths)
	local before = data.lungs
	data.lungs = math.min(data.lungs + amount, limit)
	data.highestLungs = math.max(data.highestLungs or 0, data.lungs)
	return data.lungs - before
end

return PlayerState
