-- Rebirth: when your Lungs hit the limit for your rebirth level, start over stronger.
-- Resets Lungs, cash and gear. Keeps your aquarium, Luck Potions and collection book.
-- Gives a bigger training multiplier (x2 at 2 rebirths, x4 at 4 ... x10 at the max of 10),
-- a higher Lung limit, and opens the next world.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Formulas = require(ReplicatedStorage.Shared.Formulas)
local Worlds = require(ReplicatedStorage.Shared.Worlds)
local Format = require(ReplicatedStorage.Shared.Format)
local DataService = require(script.Parent.DataService)
local PlayerState = require(script.Parent.PlayerState)
local DiveService = require(script.Parent.DiveService)
local AquariumService = require(script.Parent.AquariumService)

local RebirthService = {}

local remotes
local hubSpawn: CFrame

-- Does the rebirth. `skip` (the SKIP REBIRTH product) doesn't need full Lungs and keeps your
-- cash and gear. Returns ok, message.
function RebirthService.rebirth(player: Player, skip: boolean?): (boolean, string)
	do
		local data = DataService.get(player)
		if not data then
			return false, "Still loading..."
		end
		if data.rebirths >= Config.MAX_REBIRTHS then
			return false, "You're at the max rebirth!"
		end
		if skip then
			data.rebirths += 1
			data.lungs = 0
			data.highestLungs = 0
			PlayerState.sync(player)
			AquariumService.refresh(player)
			remotes.Rebirthed:FireAllClients(player.UserId, data.rebirths)
			return true, ("REBIRTH %d! Training x%s"):format(data.rebirths, tostring(Formulas.rebirthMult(data.rebirths)))
		end
		if DiveService.isDiving(player) then
			return false, "Swim back up first!"
		end
		local limit = Formulas.lungLimit(data.rebirths)
		if data.lungs < limit then
			return false, ("Fill your Lungs to %s first (%s to go)."):format(Format.number(limit), Format.number(limit - data.lungs))
		end
		data.rebirths += 1
		data.lungs = 0
		data.highestLungs = 0
		data.cash = 0
		data.trainer = 1
		data.tank = 1
		data.flippers = 1
		data.harpoon = 1
		PlayerState.sync(player)
		AquariumService.refresh(player)
		DiveService.equip(player)
		local character = player.Character
		if character then
			character:PivotTo(hubSpawn)
		end
		remotes.Rebirthed:FireAllClients(player.UserId, data.rebirths)
		-- which world just became possible?
		for _, world in Worlds.list do
			if world.rebirths == data.rebirths then
				remotes.Notify:FireClient(player, ("%s unlocked! Reach %s Lungs to enter."):format(world.name:upper(), Format.number(world.lungs)), Color3.fromRGB(140, 255, 200))
			end
		end
		for _, other in Players:GetPlayers() do
			if other ~= player then
				remotes.Notify:FireClient(other, player.DisplayName .. " just reached REBIRTH " .. data.rebirths .. "!", Color3.fromRGB(255, 140, 230))
			end
		end
		return true, ("REBIRTH %d! Training x%s"):format(data.rebirths, tostring(Formulas.rebirthMult(data.rebirths)))
	end
end

function RebirthService.init(remoteTable, spawn: CFrame)
	remotes = remoteTable
	hubSpawn = spawn
	remotes.Rebirth.OnServerInvoke = function(player: Player)
		return RebirthService.rebirth(player, false)
	end
end

return RebirthService
