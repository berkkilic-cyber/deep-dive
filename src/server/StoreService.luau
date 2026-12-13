-- Selling things for Robux: game passes (bought once, kept forever) and developer
-- products (Luck Potion, Air Refill, the one-time Starter Pack). Also the free group reward.
-- IDs live in Config.GamePasses / Config.Products; anything at 0 is switched off and hidden.

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Format = require(ReplicatedStorage.Shared.Format)
local DataService = require(script.Parent.DataService)
local PlayerState = require(script.Parent.PlayerState)
local DiveService = require(script.Parent.DiveService)
local AquariumService = require(script.Parent.AquariumService)
local RewardsService = require(script.Parent.RewardsService)
local TrainingService = require(script.Parent.TrainingService)
local RebirthService = require(script.Parent.RebirthService)
local Formulas = require(ReplicatedStorage.Shared.Formulas)

local StoreService = {}

local remotes
local MAX_RECEIPTS = 100

local function passNameFor(id: number): string?
	for name, passId in Config.GamePasses do
		if passId ~= 0 and passId == id then
			return name
		end
	end
	return nil
end

local function productFor(id: number): (string?, any)
	for key, product in Config.Products do
		if product.id ~= 0 and product.id == id then
			return key, product
		end
	end
	return nil, nil
end

-- Things a pass changes right away.
local function passGranted(player: Player, name: string)
	if name == "BiggerAquarium" or name == "DoubleCash" then
		AquariumService.refresh(player)
	end
	PlayerState.sync(player)
end

-- Ask Roblox which passes this player owns (they may have bought them on the website).
function StoreService.checkPasses(player: Player, data)
	for name, id in Config.GamePasses do
		if id ~= 0 and not data.passes[name] then
			local ok, owns = pcall(function()
				return MarketplaceService:UserOwnsGamePassAsync(player.UserId, id)
			end)
			if ok and owns then
				data.passes[name] = true
			end
		end
	end
end

local function grantProduct(player: Player, data, key: string): string
	if key == "LuckPotion" then
		RewardsService.addBoost(data, "Potion", Config.LUCK_POTION_MINUTES)
		return ("x%d LUCK for %d minutes!"):format(Config.LUCK_POTION, Config.LUCK_POTION_MINUTES)
	elseif key == "AirRefill" then
		if DiveService.refill(player) then
			return "AIR REFILLED! Your loot is safe!"
		end
		data.refills += 1
		return "AIR REFILL saved for your next dive!"
	elseif key == "MoneyBoost" then
		RewardsService.addBoost(data, "Money", Config.MONEY_BOOST_MINUTES)
		return ("x%d CASH for %d minutes!"):format(Config.BOOST_MONEY, Config.MONEY_BOOST_MINUTES)
	elseif key == "SkipRebirth" then
		local ok, message = RebirthService.rebirth(player, true)
		if ok then
			return message
		end
		-- already at the max: give a Treasure Vault instead, so the purchase is never wasted
		local amount = Formulas.cashPack(Config.Products.CashHuge, PlayerState.incomePerSecond(data), data.rebirths)
		data.cash += amount
		return "MAX REBIRTH already! You got " .. Format.cash(amount) .. " instead."
	elseif Config.Products[key] and Config.Products[key].minCash then
		local amount = Formulas.cashPack(Config.Products[key], PlayerState.incomePerSecond(data), data.rebirths)
		data.cash += amount
		return "+" .. Format.cash(amount) .. "!"
	elseif key == "StarterPack" then
		local pack = Config.STARTER_PACK
		data.starterBought = true
		data.tank = math.max(data.tank, pack.tank)
		data.cash += pack.cash
		data.potions += pack.potions
		DiveService.equip(player)
		return "STARTER PACK! Better tank, " .. Format.cash(pack.cash) .. " and a Luck Potion!"
	end
	return "Thanks!"
end

-- Roblox calls this for every developer product purchase, and again if we fail,
-- so we remember receipts and never pay twice.
local function processReceipt(receipt)
	local player = Players:GetPlayerByUserId(receipt.PlayerId)
	local data = player and DataService.get(player)
	if not player or not data then
		return Enum.ProductPurchaseDecision.NotProcessedYet -- try again when they're back
	end
	if data.receipts[receipt.PurchaseId] then
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end
	local key = productFor(receipt.ProductId)
	if not key then
		warn("[StoreService] Unknown product " .. tostring(receipt.ProductId))
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local text = grantProduct(player, data, key)
	data.receipts[receipt.PurchaseId] = os.time()
	-- keep the receipt list small: drop the oldest
	local count = 0
	local oldestId, oldestTime = nil, math.huge
	for id, at in data.receipts do
		count += 1
		if at < oldestTime then
			oldestId, oldestTime = id, at
		end
	end
	if count > MAX_RECEIPTS and oldestId then
		data.receipts[oldestId] = nil
	end
	PlayerState.sync(player)
	DataService.save(player) -- save right away: they paid real money
	remotes.Purchased:FireClient(player, text)
	return Enum.ProductPurchaseDecision.PurchaseGranted
end

local function claimGroupReward(player: Player)
	local data = DataService.get(player)
	if not data then
		return false, "Still loading, try again in a second."
	end
	if Config.GROUP_ID == 0 then
		return false, "No group yet."
	end
	local now = os.time()
	if (data.groupRewardAt or 0) > now then
		return false, "Next free Lungs in " .. Format.time(data.groupRewardAt - now)
	end
	local ok, inGroup = pcall(function()
		return player:IsInGroupAsync(Config.GROUP_ID)
	end)
	if not ok or not inGroup then
		return false, "Join the group (and like the game) for free Lungs and +5% luck!"
	end
	local added = TrainingService.freeLungs(player, data, Config.GROUP_REWARD_TRAINS)
	data.groupRewardAt = now + Config.GROUP_REWARD_MINUTES * 60
	PlayerState.sync(player)
	if added <= 0 then
		return true, "Your Lungs are full! REBIRTH, then come back."
	end
	return true, "+" .. Format.number(added) .. " FREE LUNGS!"
end

function StoreService.init(remoteTable)
	remotes = remoteTable
	MarketplaceService.ProcessReceipt = processReceipt
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, purchased)
		local name = passNameFor(passId)
		local data = DataService.get(player)
		if not purchased or not name or not data then
			return
		end
		data.passes[name] = true
		passGranted(player, name)
		DataService.save(player)
		remotes.Purchased:FireClient(player, (Config.GamePassText[name] or name) .. "!")
	end)
	remotes.ClaimGroupReward.OnServerInvoke = claimGroupReward
end

return StoreService
