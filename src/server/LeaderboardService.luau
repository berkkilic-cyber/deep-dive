-- The big boards in the hub: deepest dive, most rebirths, richest aquarium, most liked aquarium.
-- Uses OrderedDataStores, so they only fill in once the game is published (with Studio API
-- access on to test in Studio). Until then they show a short note.

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Format = require(ReplicatedStorage.Shared.Format)
local DataService = require(script.Parent.DataService)
local PlayerState = require(script.Parent.PlayerState)

local LeaderboardService = {}

local BOARDS = {
	{ key = "Deepest", title = "DEEPEST DIVE", format = function(v)
		return Format.number(v) .. "m"
	end },
	{ key = "Rebirths", title = "MOST REBIRTHS", format = function(v)
		return tostring(v)
	end },
	{ key = "Richest", title = "RICHEST AQUARIUM", format = function(v)
		return Format.cash(v) .. "/s"
	end },
	{ key = "Liked", title = "MOST LIKED AQUARIUM", format = function(v)
		return Format.number(v) .. " likes"
	end },
}

local stores: { [string]: OrderedDataStore } = {}
local lastWrite: { [Player]: number } = {}
local names: { [number]: string } = {}
local WRITE_EVERY = 120
local REFRESH_EVERY = 120

local function nameOf(userId: number): string
	if names[userId] then
		return names[userId]
	end
	local player = Players:GetPlayerByUserId(userId)
	if player then
		names[userId] = player.DisplayName
		return player.DisplayName
	end
	local ok, name = pcall(function()
		return Players:GetNameFromUserIdAsync(userId)
	end)
	names[userId] = if ok then name else "Diver"
	return names[userId]
end

function LeaderboardService.store(key: string): OrderedDataStore?
	if stores[key] then
		return stores[key]
	end
	local ok, store = pcall(function()
		return DataStoreService:GetOrderedDataStore(Config.DATASTORE_NAME .. "_" .. key)
	end)
	if ok then
		stores[key] = store
		return store
	end
	return nil
end

local function makeBoardGui(part: BasePart, title: string)
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 20
	gui.LightInfluence = 0
	local header = Instance.new("TextLabel")
	header.Size = UDim2.new(1, 0, 0.14, 0)
	header.BackgroundColor3 = Color3.fromRGB(20, 110, 180)
	header.Font = Enum.Font.FredokaOne
	header.TextScaled = true
	header.TextColor3 = Color3.fromRGB(255, 230, 90)
	header.TextStrokeTransparency = 0
	header.Text = title
	header.Parent = gui
	local rows = {}
	for i = 1, 10 do
		local row = Instance.new("TextLabel")
		row.Position = UDim2.new(0.04, 0, 0.15 + (i - 1) * 0.084, 0)
		row.Size = UDim2.new(0.92, 0, 0.078, 0)
		row.BackgroundTransparency = 1
		row.Font = Enum.Font.FredokaOne
		row.TextScaled = true
		row.TextXAlignment = Enum.TextXAlignment.Left
		row.TextColor3 = if i == 1 then Color3.fromRGB(255, 215, 60) elseif i <= 3 then Color3.fromRGB(220, 230, 255) else Color3.new(1, 1, 1)
		row.TextStrokeTransparency = 0.3
		row.Text = if i == 1 then "Publish the game to fill the leaderboards" else ""
		row.Parent = gui
		rows[i] = row
	end
	gui.Parent = part
	return rows
end

local function refresh(boards)
	for _, board in BOARDS do
		local rows = boards[board.key]
		local store = LeaderboardService.store(board.key)
		if rows and store then
			local ok, pages = pcall(function()
				return (store :: OrderedDataStore):GetSortedAsync(false, 10)
			end)
			if ok and pages then
				local list = pages:GetCurrentPage()
				for i = 1, 10 do
					local entry = list[i]
					if entry then
						local userId = tonumber(entry.key) or 0
						rows[i].Text = ("#%d  %s  -  %s"):format(i, nameOf(userId), board.format(entry.value))
					else
						rows[i].Text = if i == 1 and #list == 0 then "Be the first!" else ""
					end
				end
			end
		end
	end
end

-- Writes this player's numbers (throttled; called on every save).
local function write(player: Player, data)
	if not DataService.canSave(player) or (lastWrite[player] or 0) > os.clock() - WRITE_EVERY then
		return
	end
	lastWrite[player] = os.clock()
	local values = {
		Deepest = data.stats.deepest or 0,
		Rebirths = data.rebirths,
		Richest = math.floor(math.min(PlayerState.incomePerSecond(data), 9e17)),
	}
	for key, value in values do
		local store = LeaderboardService.store(key)
		if store and value > 0 then
			pcall(function()
				(store :: OrderedDataStore):SetAsync(tostring(player.UserId), value)
			end)
		end
	end
end

function LeaderboardService.init(boardParts)
	local boards = {}
	for _, board in BOARDS do
		local part = boardParts[board.key]
		if part then
			boards[board.key] = makeBoardGui(part, board.title)
		end
	end
	DataService.onSave(write)
	Players.PlayerRemoving:Connect(function(player)
		lastWrite[player] = nil
	end)
	task.spawn(function()
		task.wait(10)
		while true do
			pcall(refresh, boards)
			task.wait(REFRESH_EVERY)
		end
	end)
end

return LeaderboardService
