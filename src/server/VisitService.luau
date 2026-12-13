-- Visit an aquarium: the VISIT button shows you a random player's saved aquarium (or one of
-- the most liked), even when they're offline. You can LIKE it once a day; the most liked
-- aquariums get featured on the leaderboard and in the TOP visits.
--
-- Every player's aquarium is saved as a small snapshot. In Studio without API access
-- (or before anyone has played) you visit the other players in the server, or a demo tank.

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Format = require(ReplicatedStorage.Shared.Format)
local DataService = require(script.Parent.DataService)
local PlayerState = require(script.Parent.PlayerState)
local LeaderboardService = require(script.Parent.LeaderboardService)

local VisitService = {}

local SNAPSHOT_EVERY = 300 -- seconds between snapshot saves per player
local RECENT_MAX = 150 -- how many recent aquariums to pick random visits from
local LIST_REFRESH = 120

local store: DataStore? = nil
local lastSnapshot: { [Player]: number } = {}
local inRecent: { [Player]: boolean } = {}
local recentCache: { number } = {}
local topCache: { number } = {}
local listsAt = 0
local snapshotCache: { [number]: { at: number, value: any } } = {}

local DEMO = {
	userId = 0,
	name = "Captain Coral (demo)",
	likes = 0,
	income = 0,
	creatures = {
		{ id = "Frog", rarity = "Common", size = "Normal" },
		{ id = "Carp", rarity = "Rare", size = "Big" },
		{ id = "Clownfish", rarity = "Epic", size = "Normal", mutation = "Golden" },
		{ id = "Octopus", rarity = "Legendary", size = "Normal" },
		{ id = "Shark", rarity = "Rare", size = "Giant" },
		{ id = "Jellyfish", rarity = "Mythic", size = "Normal", mutation = "Rainbow" },
		{ id = "SeaDragon", rarity = "Epic", size = "Big", mutation = "Shadow" },
	},
}

-- A small copy of an aquarium, safe to save and send.
local function snapshot(player: Player, data)
	local creatures = {}
	for i, entry in data.aquarium do
		if i > 30 then
			break
		end
		creatures[i] = { id = entry.id, rarity = entry.rarity, size = entry.size, mutation = entry.mutation }
	end
	return {
		userId = player.UserId,
		name = player.DisplayName,
		income = math.floor(PlayerState.incomePerSecond(data)),
		creatures = creatures,
	}
end

local function onSave(player: Player, data)
	if not store or not DataService.canSave(player) or #data.aquarium == 0 then
		return
	end
	if (lastSnapshot[player] or 0) > os.clock() - SNAPSHOT_EVERY then
		return
	end
	lastSnapshot[player] = os.clock()
	local snap = snapshot(player, data)
	pcall(function()
		(store :: DataStore):SetAsync("aq_" .. player.UserId, snap)
	end)
	if not inRecent[player] then
		inRecent[player] = true
		pcall(function()
			(store :: DataStore):UpdateAsync("recent", function(list)
				list = list or {}
				for i, id in list do
					if id == player.UserId then
						table.remove(list, i)
						break
					end
				end
				table.insert(list, 1, player.UserId)
				while #list > RECENT_MAX do
					table.remove(list)
				end
				return list
			end)
		end)
	end
end

local function refreshLists()
	if os.clock() - listsAt < LIST_REFRESH and listsAt > 0 then
		return
	end
	listsAt = os.clock()
	if store then
		local ok, list = pcall(function()
			return (store :: DataStore):GetAsync("recent")
		end)
		if ok and typeof(list) == "table" then
			recentCache = list
		end
	end
	local likes = LeaderboardService.store("Liked")
	if likes then
		local ok, pages = pcall(function()
			return (likes :: OrderedDataStore):GetSortedAsync(false, 20)
		end)
		if ok and pages then
			local top = {}
			for _, entry in pages:GetCurrentPage() do
				table.insert(top, tonumber(entry.key) or 0)
			end
			topCache = top
		end
	end
end

local function likesOf(userId: number): number
	local likes = LeaderboardService.store("Liked")
	if not likes or userId == 0 then
		return 0
	end
	local ok, value = pcall(function()
		return (likes :: OrderedDataStore):GetAsync(tostring(userId))
	end)
	return if ok and typeof(value) == "number" then value else 0
end

local function load(userId: number)
	local live = Players:GetPlayerByUserId(userId)
	local data = live and DataService.get(live)
	if live and data then
		return snapshot(live, data)
	end
	local cached = snapshotCache[userId]
	if cached and os.clock() - cached.at < 60 then
		return cached.value
	end
	if not store then
		return nil
	end
	local ok, value = pcall(function()
		return (store :: DataStore):GetAsync("aq_" .. userId)
	end)
	if ok and typeof(value) == "table" then
		snapshotCache[userId] = { at = os.clock(), value = value }
		return value
	end
	return nil
end

local function visit(player: Player, mode)
	refreshLists()
	local candidates = {}
	local seen = {}
	local function addCandidate(userId: number)
		if userId ~= player.UserId and userId ~= 0 and not seen[userId] then
			seen[userId] = true
			table.insert(candidates, userId)
		end
	end
	if mode == "top" then
		for _, id in topCache do
			addCandidate(id)
		end
	end
	if #candidates == 0 then
		for _, id in recentCache do
			addCandidate(id)
		end
		for _, other in Players:GetPlayers() do
			local data = DataService.get(other)
			if data and #data.aquarium > 0 then
				addCandidate(other.UserId)
			end
		end
	end
	local rng = Random.new()
	for _ = 1, 4 do
		if #candidates == 0 then
			break
		end
		local index = rng:NextInteger(1, #candidates)
		local userId = table.remove(candidates, index) :: number
		local snap = load(userId)
		if snap and snap.creatures and #snap.creatures > 0 then
			local result = table.clone(snap)
			result.likes = likesOf(userId)
			return result, ""
		end
	end
	return DEMO, "No other aquariums yet, here's a demo one!"
end

local function like(player: Player, userId)
	local data = DataService.get(player)
	if not data or typeof(userId) ~= "number" then
		return false, "Still loading...", 0
	end
	if userId == 0 then
		return false, "That's a demo aquarium!", 0
	end
	if userId == player.UserId then
		return false, "You can't like your own aquarium!", 0
	end
	local day = os.time() // 86400
	if data.liked.day ~= day then
		data.liked = { day = day, owners = {} }
	end
	local key = tostring(userId)
	if data.liked.owners[key] then
		return false, "You already liked this one today!", likesOf(userId)
	end
	data.liked.owners[key] = true
	local likes = LeaderboardService.store("Liked")
	local total = 1
	if likes then
		local ok, value = pcall(function()
			return (likes :: OrderedDataStore):IncrementAsync(key, 1)
		end)
		if ok and typeof(value) == "number" then
			total = value
		end
	end
	local owner = Players:GetPlayerByUserId(userId)
	if owner then
		ReplicatedStorage.Remotes.Notify:FireClient(owner, player.DisplayName .. " liked your aquarium! (" .. Format.number(total) .. " likes)", Color3.fromRGB(255, 120, 180))
	end
	return true, "Liked!", total
end

function VisitService.init(remotes)
	local ok, result = pcall(function()
		return DataStoreService:GetDataStore(Config.DATASTORE_NAME .. "_Aquariums")
	end)
	if ok then
		store = result
	end
	DataService.onSave(onSave)
	Players.PlayerRemoving:Connect(function(player)
		lastSnapshot[player] = nil
		inRecent[player] = nil
	end)
	remotes.VisitAquarium.OnServerInvoke = visit
	remotes.LikeAquarium.OnServerInvoke = like
end

return VisitService
