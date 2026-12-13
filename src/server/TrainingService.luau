-- Training: the training area in the hub has 8 stations side by side (Config.STATIONS).
-- Stand on a station you've opened and you train by yourself, a few times a second.
-- Each station opens at a number of rebirths (x1 free, x2 at 2, x4 at 4, x8 at 6, x16 at 8)
-- or with a game pass (x25, x50, x100).
-- While you train, bonus bubbles (x2, x4, x10) pop up on your screen: click one for a boost.
-- Lungs per train = trainer x rebirth multiplier x station.
-- The Auto Train pass trains you anywhere at x1 (even mid-dive).

local Players = game:GetService("Players")
local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")

local Config = require(ReplicatedStorage.Shared.Config)
local Formulas = require(ReplicatedStorage.Shared.Formulas)
local DataService = require(script.Parent.DataService)
local PlayerState = require(script.Parent.PlayerState)

local TrainingService = {}

type Station = { index: number, position: Vector3, mult: number, rebirths: number, pass: string? }

local remotes
local stations: { Station } = {}
local warnedFull: { [Player]: number } = {}
local lockedNotice: { [Player]: { [number]: number } } = {}
local bubbles: { [Player]: { [string]: { mult: number, expires: number } } } = {}
local nextBubble: { [Player]: number } = {}
local rng = Random.new()

local PAD_HALF = 6.5 -- the station is 12 studs wide; a bit of slack around it

function TrainingService.isOpen(data, station: Station): boolean
	if station.pass then
		return PlayerState.hasPass(data, station.pass)
	end
	return data.rebirths >= station.rebirths
end

-- The station you're standing on, or nil.
function TrainingService.stationAt(player: Player): Station?
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return nil
	end
	for _, station in stations do
		local offset = root.Position - station.position
		if math.abs(offset.X) <= PAD_HALF and math.abs(offset.Z) <= PAD_HALF and offset.Y > -4 and offset.Y < 12 then
			return station
		end
	end
	return nil
end

-- The strongest station you've opened (where the TRAIN button takes you).
function TrainingService.bestSpot(data): Station?
	local best = nil
	for _, station in stations do
		if TrainingService.isOpen(data, station) and (best == nil or station.mult > best.mult) then
			best = station
		end
	end
	return best
end

local function give(player: Player, data, amount: number)
	local added = PlayerState.addLungs(data, amount)
	if added <= 0 then
		if (warnedFull[player] or 0) < os.clock() then
			warnedFull[player] = os.clock() + 6 -- remind every few seconds, it's easy to miss
			local text = if data.rebirths >= Config.MAX_REBIRTHS then "Max Lungs!" else "Lungs are full! REBIRTH to go further."
			remotes.Notify:FireClient(player, text, Color3.fromRGB(255, 120, 220))
		end
		return
	end
	warnedFull[player] = nil
	PlayerState.sync(player)
end

local function perTrain(data, mult: number): number
	return Formulas.lungsPerTap(data.trainer, data.rebirths, mult, if PlayerState.hasPass(data, "DoubleLungs") then 2 else 1)
end

-- Stepped on a station you haven't opened: say what opens it (or offer the pass).
local function lockedStation(player: Player, station: Station)
	local seen = lockedNotice[player]
	if not seen then
		seen = {}
		lockedNotice[player] = seen
	end
	local now = os.clock()
	if (seen[station.index] or 0) > now then
		return
	end
	seen[station.index] = now + 8
	if station.pass then
		local id = Config.GamePasses[station.pass] or 0
		if id ~= 0 then
			MarketplaceService:PromptGamePassPurchase(player, id)
		else
			remotes.Notify:FireClient(player, ("The x%d station isn't for sale yet."):format(station.mult), Color3.fromRGB(255, 200, 120))
		end
	else
		remotes.Notify:FireClient(player, ("The x%d station opens at %d rebirths!"):format(station.mult, station.rebirths), Color3.fromRGB(255, 120, 120))
	end
end

local function pickBubble(): number
	local total = 0
	for _, b in Config.BUBBLES do
		total += b.weight
	end
	local roll = rng:NextNumber(0, total)
	for _, b in Config.BUBBLES do
		roll -= b.weight
		if roll <= 0 then
			return b.mult
		end
	end
	return Config.BUBBLES[1].mult
end

-- One step of training for one player (runs STATION_TRAINS_PER_SECOND times a second).
local function stepPlayer(player: Player, now: number)
	do
		local data = DataService.get(player)
		if not data then
			return
		end
		local station = if player:GetAttribute("Diving") then nil else TrainingService.stationAt(player)
		local open = station ~= nil and TrainingService.isOpen(data, station)
		if station and open then
			if (player:GetAttribute("Station") or 0) ~= station.mult then
				remotes.Notify:FireClient(player, ("TRAINING x%d! Stay on the station."):format(station.mult), Color3.fromRGB(140, 255, 180))
			end
			player:SetAttribute("Station", station.mult)
			player:SetAttribute("StationLocked", 0)
			player:SetAttribute("StationRate", perTrain(data, station.mult) * Config.STATION_TRAINS_PER_SECOND)
			give(player, data, perTrain(data, station.mult))
			-- bonus bubbles
			if not nextBubble[player] then
				nextBubble[player] = now + rng:NextNumber(Config.BUBBLE_EVERY[1], Config.BUBBLE_EVERY[2])
			elseif now >= nextBubble[player] then
				nextBubble[player] = now + rng:NextNumber(Config.BUBBLE_EVERY[1], Config.BUBBLE_EVERY[2])
				local id = HttpService:GenerateGUID(false)
				local mult = pickBubble()
				bubbles[player] = bubbles[player] or {}
				bubbles[player][id] = { mult = mult, expires = now + Config.BUBBLE_LIFETIME + 0.5 }
				remotes.TrainBubble:FireClient(player, id, mult)
			end
		else
			player:SetAttribute("Station", 0)
			player:SetAttribute("StationLocked", if station then station.index else 0)
			nextBubble[player] = nil
			if station and not open then
				lockedStation(player, station)
			elseif data.autoTrain and PlayerState.hasPass(data, "AutoTrain") then
				-- Auto Train pass: x1 anywhere
				give(player, data, perTrain(data, 1) * Config.AUTO_TRAINS_PER_SECOND / Config.STATION_TRAINS_PER_SECOND)
			end
		end
		-- forget old bubbles
		local list = bubbles[player]
		if list then
			for id, b in list do
				if b.expires < now then
					list[id] = nil
				end
			end
		end
	end
end

local function step(now: number)
	for _, player in Players:GetPlayers() do
		local ok, err = pcall(stepPlayer, player, now)
		if not ok then
			warn("[Training] " .. player.Name .. ": " .. tostring(err))
		end
	end
end

local function popBubble(player: Player, id)
	local list = bubbles[player]
	local bubble = typeof(id) == "string" and list and list[id]
	if not bubble then
		return
	end
	list[id] = nil
	local data = DataService.get(player)
	local station = TrainingService.stationAt(player)
	if not data or not station or not TrainingService.isOpen(data, station) then
		return
	end
	give(player, data, perTrain(data, station.mult) * Config.BUBBLE_TRAINS * bubble.mult)
end

-- Free Lungs (group reward): worth `taps` trains at x1 with your current trainer.
function TrainingService.freeLungs(player: Player, data, taps: number): number
	local amount = perTrain(data, 1) * taps
	local added = PlayerState.addLungs(data, amount)
	PlayerState.sync(player)
	return added
end

function TrainingService.removePlayer(player: Player)
	warnedFull[player] = nil
	lockedNotice[player] = nil
	bubbles[player] = nil
	nextBubble[player] = nil
end

function TrainingService.init(stationList, remoteTable)
	stations = stationList
	remotes = remoteTable
	remotes.PopBubble.OnServerEvent:Connect(popBubble)
	remotes.SetAutoTrain.OnServerEvent:Connect(function(player, on)
		local data = DataService.get(player)
		if data and typeof(on) == "boolean" then
			data.autoTrain = on and PlayerState.hasPass(data, "AutoTrain")
			player:SetAttribute("AutoTrain", data.autoTrain)
		end
	end)
	task.spawn(function()
		local wait = 1 / Config.STATION_TRAINS_PER_SECOND
		while true do
			task.wait(wait)
			local ok, err = pcall(step, os.clock())
			if not ok then
				warn("[Training] " .. tostring(err))
			end
		end
	end)
end

return TrainingService
