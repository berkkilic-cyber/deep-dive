-- The dive shop: buy the next trainer, air tank, flippers or harpoon with cash.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Gear = require(ReplicatedStorage.Shared.Gear)
local Format = require(ReplicatedStorage.Shared.Format)
local DataService = require(script.Parent.DataService)
local PlayerState = require(script.Parent.PlayerState)
local DiveService = require(script.Parent.DiveService)

local ShopService = {}

local function buy(player: Player, kind, level)
	local data = DataService.get(player)
	if not data then
		return false, "Still loading, try again in a second."
	end
	local list = typeof(kind) == "string" and Gear.list(kind)
	if not list or typeof(level) ~= "number" then
		return false, "That's not for sale."
	end
	local current = data[kind]
	if level <= current then
		return false, "You already have that."
	end
	if level ~= current + 1 then
		return false, "Buy " .. list[current + 1].name .. " first."
	end
	local item = list[level]
	if not item then
		return false, "That's the best one!"
	end
	if data.cash < item.price then
		return false, "You need " .. Format.cash(item.price - data.cash) .. " more."
	end
	data.cash -= item.price
	data[kind] = level
	PlayerState.sync(player)
	if kind == "tank" or kind == "harpoon" then
		DiveService.equip(player)
	end
	return true, "Bought " .. item.name .. "!"
end

function ShopService.init(remotes)
	remotes.BuyGear.OnServerInvoke = buy
end

return ShopService
