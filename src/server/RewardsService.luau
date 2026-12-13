-- Reasons to come back: offline earnings, a 7 day daily reward streak, timed boosts,
-- Luck Potions, codes, and the server-wide TREASURE TIDE (x2 luck for everyone, every hour).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Format = require(ReplicatedStorage.Shared.Format)
local DataService = require(script.Parent.DataService)
local PlayerState = require(script.Parent.PlayerState)

local RewardsService = {}

local remotes
local pendingOffline: { [Player]: number } = {}

local function today(): number
	return os.time() // 86400
end

function RewardsService.addBoost(data, name: string, minutes: number)
	local now = os.time()
	data.boosts[name] = math.max(data.boosts[name] or 0, now) + minutes * 60
end

-- Which streak day (1..7) you'd get if you claimed now, and whether you can claim.
local function dailyStatus(data): (number, boolean)
	local day = today()
	local canClaim = data.dailyDay < day
	local streak = data.dailyStreak or 0
	if data.dailyDay ~= day - 1 and data.dailyDay ~= day then
		streak = 0 -- missed a day: back to day 1
	end
	local nextDay = if canClaim then (streak % #Config.DAILY_REWARDS) + 1 else math.max(streak, 1)
	return nextDay, canClaim
end

local function rewardCash(data, reward): number
	if not reward.cashMinutes then
		return 0
	end
	return math.max(reward.minCash or 0, math.floor(PlayerState.incomePerSecond(data) * 60 * reward.cashMinutes))
end

local function rewardText(reward, cash: number): string
	local parts = {}
	if cash > 0 then
		table.insert(parts, Format.cash(cash))
	end
	if reward.boost then
		table.insert(parts, ("x2 %s %dm"):format(if reward.boost == "Money" then "CASH" else "LUCK", reward.boostMinutes))
	end
	if reward.potions then
		table.insert(parts, ("%d LUCK POTION"):format(reward.potions))
	end
	return table.concat(parts, " + ")
end

-- Gives a bundle of rewards: { cash, lungs, potions, boost + boostMinutes }.
function RewardsService.give(player: Player, data, reward, cash: number?)
	data.cash += cash or reward.cash or 0
	if reward.potions then
		data.potions += reward.potions
	end
	if reward.boost then
		RewardsService.addBoost(data, reward.boost, reward.boostMinutes or 15)
	end
	PlayerState.sync(player)
end

local function dailyInfo(data)
	local nextDay, canClaim = dailyStatus(data)
	local days = {}
	for i, reward in Config.DAILY_REWARDS do
		days[i] = rewardText(reward, rewardCash(data, reward))
	end
	return { day = nextDay, canClaim = canClaim, days = days }
end

local function claimDaily(player: Player)
	local data = DataService.get(player)
	if not data then
		return false, "Still loading, try again in a second."
	end
	local nextDay, canClaim = dailyStatus(data)
	if not canClaim then
		return false, "Come back tomorrow for day " .. ((nextDay % #Config.DAILY_REWARDS) + 1) .. "!"
	end
	local reward = Config.DAILY_REWARDS[nextDay]
	local cash = rewardCash(data, reward)
	RewardsService.give(player, data, reward, cash)
	data.dailyDay = today()
	data.dailyStreak = nextDay
	return true, ("Day %d: %s"):format(nextDay, rewardText(reward, cash))
end

local function claimOffline(player: Player)
	local data = DataService.get(player)
	local amount = pendingOffline[player]
	if not data or not amount then
		return false, "Nothing to collect."
	end
	pendingOffline[player] = nil
	-- (the cash was already added when you joined, so it's never lost if you leave first)
	return true, "Collected " .. Format.cash(amount) .. "!"
end

local function usePotion(player: Player)
	local data = DataService.get(player)
	if not data then
		return false, "Still loading..."
	end
	if data.potions <= 0 then
		return false, "No Luck Potions left."
	end
	data.potions -= 1
	RewardsService.addBoost(data, "Potion", Config.LUCK_POTION_MINUTES)
	PlayerState.sync(player)
	return true, ("LUCK POTION! x%d luck for %d minutes!"):format(Config.LUCK_POTION, Config.LUCK_POTION_MINUTES)
end

local function redeemCode(player: Player, code)
	local data = DataService.get(player)
	if not data then
		return false, "Still loading..."
	end
	if typeof(code) ~= "string" or #code > 40 then
		return false, "That code doesn't work."
	end
	code = (code:upper():gsub("%s", ""))
	local reward = Config.Codes[code]
	if not reward then
		return false, "That code doesn't work."
	end
	if data.codes[code] then
		return false, "You already used that code."
	end
	data.codes[code] = true
	RewardsService.give(player, data, reward)
	return true, reward.text or "Code redeemed!"
end

-- Call right after a player's data loads.
function RewardsService.onJoin(player: Player, data)
	if data.lastSeen and data.lastSeen > 0 then
		local away = math.min(os.time() - data.lastSeen, Config.OFFLINE_MAX_HOURS * 3600)
		local amount = math.floor(away * PlayerState.incomePerSecond(data) * Config.OFFLINE_RATE)
		if away >= 60 and amount > 0 then
			data.cash += amount
			PlayerState.sync(player)
			pendingOffline[player] = amount
			remotes.OfflineEarnings:FireClient(player, { amount = amount, seconds = away })
		end
	end
	local info = dailyInfo(data)
	if info.canClaim then
		remotes.DailyReward:FireClient(player, info)
	end
end

function RewardsService.removePlayer(player: Player)
	pendingOffline[player] = nil
end

function RewardsService.init(remoteTable)
	remotes = remoteTable
	remotes.ClaimDaily.OnServerInvoke = claimDaily
	remotes.ClaimOffline.OnServerInvoke = claimOffline
	remotes.UsePotion.OnServerInvoke = usePotion
	remotes.RedeemCode.OnServerInvoke = redeemCode

	-- TREASURE TIDE: quiet for most of the hour, then x2 luck for everyone
	task.spawn(function()
		while true do
			local quietUntil = os.time() + (Config.EVENT_EVERY_MINUTES - Config.EVENT_MINUTES) * 60
			workspace:SetAttribute("TideStarts", quietUntil)
			task.wait(quietUntil - os.time())
			workspace:SetAttribute("TideEnds", os.time() + Config.EVENT_MINUTES * 60)
			for _, player in Players:GetPlayers() do
				remotes.Notify:FireClient(player, "TREASURE TIDE! x2 luck for everyone!", Color3.fromRGB(255, 215, 80))
				PlayerState.sync(player)
			end
			task.wait(Config.EVENT_MINUTES * 60)
			for _, player in Players:GetPlayers() do
				PlayerState.sync(player)
			end
		end
	end)

	-- boosts running out change your luck and $/s, so keep the numbers fresh
	task.spawn(function()
		while true do
			task.wait(5)
			for player, data in DataService.all() do
				for name, ends in data.boosts do
					if ends > 0 and ends <= os.time() then
						data.boosts[name] = nil
						PlayerState.sync(player)
					end
				end
			end
		end
	end)
end

return RewardsService
