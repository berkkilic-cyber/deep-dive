-- Training: stand in a training pool and tap TRAIN to grow your Lungs (dive deeper, open new worlds).
-- Lungs per tap = trainer x rebirth multiplier x the training pool you stand at.
-- Away from a pool, TRAIN turns into GO TRAIN, which takes you to your best pool.
-- Every world has its own pool with a bigger bonus (x2 in the Sea at 2 rebirths, x4 in the
-- Ocean at 4, ... x10 in the Lost City at 10). The Auto Train pass taps for you, even mid-dive.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Formulas = require(ReplicatedStorage.Shared.Formulas)
local Worlds = require(ReplicatedStorage.Shared.Worlds)
local DataService = require(script.Parent.DataService)
local PlayerState = require(script.Parent.PlayerState)

local TrainingService = {}

local remotes
local spots = {}
local window: { [Player]: { start: number, count: number } } = {}
local warnedFull: { [Player]: boolean } = {}
local warnedAway: { [Player]: number } = {}

-- The bonus of the training pool you're standing at (0 when you're not at one).
function TrainingService.spotMult(player: Player, data): number
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return 0
	end
	local best = 0
	for _, spot in spots do
		local flat = (root.Position - spot.position) * Vector3.new(1, 0, 1)
		if flat.Magnitude <= Config.TRAINING_SPOT_RADIUS and math.abs(root.Position.Y - spot.position.Y) < 20 then
			local allowed = (not spot.vipOnly) or PlayerState.hasPass(data, "VIP")
			if allowed and spot.mult > best then
				best = spot.mult
			end
		end
	end
	return best
end

function TrainingService.gainPerTap(player: Player, data): number
	return Formulas.lungsPerTap(data.trainer, data.rebirths, TrainingService.spotMult(player, data))
end

-- The best training pool you're allowed to use: its world must be open to you (and VIP for the VIP pool).
function TrainingService.bestSpot(data): { position: Vector3, mult: number, world: string, vipOnly: boolean }?
	local best = nil
	for _, spot in spots do
		local allowed = true
		if spot.vipOnly then
			allowed = PlayerState.hasPass(data, "VIP")
		elseif spot.world ~= "Hub" then
			local world = Worlds.get(spot.world)
			allowed = world ~= nil and Worlds.canEnter(world, data.rebirths, data.lungs, data.highestLungs)
		end
		if allowed and (best == nil or spot.mult > best.mult) then
			best = spot
		end
	end
	return best
end

local function give(player: Player, data, amount: number)
	local added = PlayerState.addLungs(data, amount)
	if added <= 0 then
		if not warnedFull[player] then
			warnedFull[player] = true
			local text = if data.rebirths >= Config.MAX_REBIRTHS then "Max Lungs!" else "Lungs are full! REBIRTH to go further."
			remotes.Notify:FireClient(player, text, Color3.fromRGB(255, 120, 220))
		end
		return
	end
	warnedFull[player] = nil
	PlayerState.sync(player)
end

function TrainingService.train(player: Player)
	local data = DataService.get(player)
	if not data then
		return
	end
	local now = os.clock()
	local w = window[player]
	if not w or now - w.start >= 1 then
		w = { start = now, count = 0 }
		window[player] = w
	end
	if w.count >= Config.MAX_TRAINS_PER_SECOND then
		return
	end
	w.count += 1
	local mult = TrainingService.spotMult(player, data)
	if mult <= 0 then
		if not warnedAway[player] or now - warnedAway[player] > 3 then
			warnedAway[player] = now
			remotes.Notify:FireClient(player, "Stand in a TRAINING POOL to train! Tap GO TRAIN.", Color3.fromRGB(255, 200, 120))
		end
		return
	end
	give(player, data, Formulas.lungsPerTap(data.trainer, data.rebirths, mult))
end

-- Free Lungs (group reward): worth `taps` taps with your current trainer.
function TrainingService.freeLungs(player: Player, data, taps: number): number
	local amount = Formulas.lungsPerTap(data.trainer, data.rebirths, 1) * taps
	local added = PlayerState.addLungs(data, amount)
	PlayerState.sync(player)
	return added
end

function TrainingService.removePlayer(player: Player)
	window[player] = nil
	warnedFull[player] = nil
	warnedAway[player] = nil
end

function TrainingService.init(trainingSpots, remoteTable)
	spots = trainingSpots
	remotes = remoteTable
	remotes.Train.OnServerEvent:Connect(TrainingService.train)
	remotes.SetAutoTrain.OnServerEvent:Connect(function(player, on)
		local data = DataService.get(player)
		if data and typeof(on) == "boolean" then
			data.autoTrain = on and PlayerState.hasPass(data, "AutoTrain")
			player:SetAttribute("AutoTrain", data.autoTrain)
		end
	end)

	-- Auto Train pass: taps for you a few times a second, wherever you are (pool bonus when you're in one)
	task.spawn(function()
		local step = 1 / Config.AUTO_TRAINS_PER_SECOND
		while true do
			task.wait(step)
			for _, player in Players:GetPlayers() do
				local data = DataService.get(player)
				if data and data.autoTrain and PlayerState.hasPass(data, "AutoTrain") then
					local mult = math.max(TrainingService.spotMult(player, data), 1)
					give(player, data, Formulas.lungsPerTap(data.trainer, data.rebirths, mult))
				end
			end
		end
	end)
end

return TrainingService
