-- Loads and saves player progress with DataStoreService.
-- If loading fails we never save that session, so a hiccup can't wipe real progress.
-- (Later: switch to ProfileStore for session locking if trading is ever added.)

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)

local DataService = {}

local profiles: { [Player]: any } = {}
local canSave: { [Player]: boolean } = {}
local store: DataStore? = nil
-- Hooks other services add to run just before every save (leaderboards, aquarium snapshots).
local beforeSave: { (Player, any) -> () } = {}

local function defaultData()
	return {
		version = 1,
		cash = 0,
		lungs = 0,
		highestLungs = 0, -- most Lungs reached since the last rebirth (keeps worlds open)
		rebirths = 0,
		trainer = 1, -- gear levels (see Gear.luau); all reset on rebirth
		tank = 1,
		flippers = 1,
		harpoon = 1,
		aquarium = {}, -- { { id = creatureId, rarity, size, mutation?, income } }, best first
		carry = {}, -- creatures in your net, not yet carried to your aquarium (same shape as aquarium)
		aquariumLevel = 1, -- aquarium upgrade tier (Config.AQUARIUM_TIERS), kept on rebirth
		discovered = {}, -- [creatureId] = true (collection book)
		mutations = {}, -- [creatureId] = { [mutation] = true }
		pages = {}, -- [worldId] = true when that collection book page is finished
		potions = 0, -- Luck Potions waiting to be used
		refills = 0, -- Air Refills bought while not diving (used automatically next time)
		world = "Lake", -- the last world you were in
		tutorialStep = 1, -- first-time tutorial progress (see client/Tutorial.luau)
		lastSeen = 0, -- os.time() of the last save (for offline earnings)
		dailyDay = 0, -- the day number (os.time() // 86400) of the last daily reward claimed
		dailyStreak = 0, -- how many days in a row (1..7)
		boosts = {}, -- [boostName] = os.time() when it runs out ("Money", "Luck", "Potion")
		passes = {}, -- [passName] = true for game passes you own (checked again on every join)
		receipts = {}, -- developer product receipts already granted (so a retry never pays twice)
		starterBought = false,
		groupRewardAt = 0, -- os.time() when the next group reward can be claimed
		codes = {}, -- [CODE] = true once redeemed
		liked = { day = 0, owners = {} }, -- aquariums you liked today
		autoTrain = false,
		stats = { dives = 0, deepest = 0, caught = 0, treasures = 0, blackouts = 0 },
	}
end

local function reconcile(data: any)
	for key, value in defaultData() do
		if data[key] == nil then
			data[key] = value
		end
	end
	for key, value in defaultData().stats do
		if data.stats[key] == nil then
			data.stats[key] = value
		end
	end
	return data
end

local function keyFor(player: Player): string
	return "player_" .. player.UserId
end

function DataService.init()
	local ok, result = pcall(function()
		return DataStoreService:GetDataStore(Config.DATASTORE_NAME)
	end)
	if ok then
		store = result
	else
		warn("[DataService] DataStores unavailable, progress will not save:", result)
	end

	task.spawn(function()
		while true do
			task.wait(Config.AUTOSAVE_SECONDS)
			for player in profiles do
				task.spawn(DataService.save, player)
			end
		end
	end)

	game:BindToClose(function()
		local pending = 0
		for player in profiles do
			pending += 1
			task.spawn(function()
				DataService.save(player)
				pending -= 1
			end)
		end
		local started = os.clock()
		while pending > 0 and os.clock() - started < 25 do
			task.wait(0.1)
		end
	end)
end

-- Yields. Returns nil if the player left while loading.
function DataService.load(player: Player): any
	local data = nil
	local loaded = false
	if store then
		for attempt = 1, 3 do
			local ok, result = pcall(function()
				return (store :: DataStore):GetAsync(keyFor(player))
			end)
			if ok then
				data = result
				loaded = true
				break
			end
			warn(("[DataService] Load attempt %d failed for %s: %s"):format(attempt, player.Name, tostring(result)))
			task.wait(attempt)
		end
	end

	if not loaded then
		warn("[DataService] Could not load data for " .. player.Name .. "; this session will not be saved.")
	end

	if player.Parent ~= Players then
		return nil
	end

	data = reconcile(data or defaultData())
	profiles[player] = data
	canSave[player] = loaded
	return data
end

function DataService.get(player: Player): any
	return profiles[player]
end

function DataService.all(): { [Player]: any }
	return profiles
end

function DataService.save(player: Player)
	local data = profiles[player]
	if not data or not canSave[player] or not store then
		return
	end
	data.lastSeen = os.time()
	for _, callback in beforeSave do
		task.spawn(callback, player, data)
	end
	for attempt = 1, 3 do
		local ok, err = pcall(function()
			(store :: DataStore):UpdateAsync(keyFor(player), function()
				return data
			end)
		end)
		if ok then
			return
		end
		warn(("[DataService] Save attempt %d failed for %s: %s"):format(attempt, player.Name, tostring(err)))
		task.wait(attempt)
	end
end

function DataService.onSave(callback: (Player, any) -> ())
	table.insert(beforeSave, callback)
end

function DataService.canSave(player: Player): boolean
	return canSave[player] == true and store ~= nil
end

function DataService.release(player: Player)
	DataService.save(player)
	profiles[player] = nil
	canSave[player] = nil
end

return DataService
