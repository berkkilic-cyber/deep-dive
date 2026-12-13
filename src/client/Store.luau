-- Robux store: a pulsing offer card (Starter Pack, or 2x LUCK once that's bought), a STORE
-- panel with every game pass and product, and the free group reward button.
-- Items whose ID is still 0 in Config are hidden, so nothing shows until you set them up.

local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Format = require(Shared:WaitForChild("Format"))
local UiKit = require(script.Parent.UiKit)
local Juice = require(script.Parent.Juice)

local Store = {}

local GREEN = Color3.fromRGB(60, 180, 75)
local GOLD = Color3.fromRGB(255, 200, 40)

local priceCache = {}
local function price(id: number, infoType: Enum.InfoType): string
	if priceCache[id] then
		return priceCache[id]
	end
	local ok, info = pcall(function()
		return MarketplaceService:GetProductInfo(id, infoType)
	end)
	local text = if ok and info and info.PriceInRobux then "R$ " .. info.PriceInRobux else "BUY"
	priceCache[id] = text
	return text
end

function Store.anyForSale(): boolean
	for _, id in Config.GamePasses do
		if id ~= 0 then
			return true
		end
	end
	for _, p in Config.Products do
		if p.id ~= 0 then
			return true
		end
	end
	return false
end

function Store.init(player: Player, hud, remotes: Folder, storeButton: TextButton, groupButton: TextButton)
	local purchased = remotes:WaitForChild("Purchased") :: RemoteEvent
	local claimGroup = remotes:WaitForChild("ClaimGroupReward") :: RemoteFunction
	storeButton.Visible = Store.anyForSale()

	local function ownsPass(name: string): boolean
		return player:GetAttribute("Pass_" .. name) == true
	end
	local function buyPass(name: string)
		MarketplaceService:PromptGamePassPurchase(player, Config.GamePasses[name])
	end
	local function buyProduct(key: string)
		MarketplaceService:PromptProductPurchase(player, Config.Products[key].id)
	end

	------------------------------------------------------------------------
	-- Featured offer card (left side, next to the buttons)
	------------------------------------------------------------------------
	local card = UiKit.button({
		Position = UDim2.new(0, 300, 0, 170),
		Size = UDim2.fromOffset(150, 64),
		Text = "",
		BackgroundColor3 = Color3.fromRGB(230, 70, 70),
		Visible = false,
		Parent = hud.screen,
	})
	local tag = UiKit.label({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, 0), Size = UDim2.fromOffset(120, 22), Text = "", TextColor3 = GOLD, ZIndex = 3, Parent = card })
	TweenService:Create(tag, TweenInfo.new(0.6, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Rotation = 6 }):Play()
	local featured: (() -> ())? = nil
	local function refreshCard()
		featured = nil
		if Config.Products.StarterPack.id ~= 0 and player:GetAttribute("StarterBought") ~= true then
			card.Text = "STARTER PACK"
			tag.Text = "ONE TIME!"
			featured = function()
				buyProduct("StarterPack")
			end
		else
			for _, name in Config.PASS_ORDER do
				if Config.GamePasses[name] ~= 0 and not ownsPass(name) then
					card.Text = Config.GamePassText[name]
					tag.Text = "FOREVER!"
					featured = function()
						buyPass(name)
					end
					break
				end
			end
		end
		card.Visible = featured ~= nil
	end
	card.Activated:Connect(function()
		if featured then
			featured()
		end
	end)
	player:GetAttributeChangedSignal("StarterBought"):Connect(refreshCard)
	for name in Config.GamePasses do
		player:GetAttributeChangedSignal("Pass_" .. name):Connect(refreshCard)
	end
	refreshCard()

	------------------------------------------------------------------------
	-- STORE panel
	------------------------------------------------------------------------
	local panel = UiKit.panel(hud.screen, "STORE", Vector2.new(540, 480), GREEN)
	local list = UiKit.scroll(panel.body)
	local function render()
		UiKit.clear(list)
		local rows = {}
		local order = 0
		for _, key in Config.PRODUCT_ORDER do
			local product = Config.Products[key]
			local hidden = product.id == 0 or (key == "StarterPack" and player:GetAttribute("StarterBought") == true)
			if not hidden then
				order += 1
				local row = UiKit.row(list, order, product.text, product.info, "...", GREEN)
				row.button.Activated:Connect(function()
					buyProduct(key)
				end)
				table.insert(rows, { button = row.button, id = product.id, infoType = Enum.InfoType.Product, owned = false })
			end
		end
		for _, name in Config.PASS_ORDER do
			local id = Config.GamePasses[name]
			if id ~= 0 then
				order += 1
				local owned = ownsPass(name)
				local row = UiKit.row(list, order, Config.GamePassText[name], Config.GamePassInfo[name], if owned then "OWNED" else "...", if owned then Color3.fromRGB(110, 110, 110) else GREEN)
				if not owned then
					row.button.Activated:Connect(function()
						buyPass(name)
					end)
				end
				table.insert(rows, { button = row.button, id = id, infoType = Enum.InfoType.GamePass, owned = owned })
			end
		end
		task.spawn(function()
			for _, r in rows do
				if not r.owned then
					r.button.Text = price(r.id, r.infoType)
				end
			end
		end)
	end
	panel.opened:Connect(render)
	storeButton.Activated:Connect(panel.toggle)

	purchased.OnClientEvent:Connect(function(text: string)
		Juice.bigText(text, GOLD, { y = 0.3, hold = 1.6, width = 700 })
		Juice.confetti(70)
		Juice.flash(GOLD, 0.5)
		Juice.shake(0.6)
		Juice.play("Ping", 0.9, 1.3)
		if panel.frame.Visible then
			render()
		end
	end)

	------------------------------------------------------------------------
	-- Free group reward (only if Config.GROUP_ID is set)
	------------------------------------------------------------------------
	groupButton.Visible = Config.GROUP_ID ~= 0
	if Config.GROUP_ID ~= 0 then
		groupButton.Activated:Connect(function()
			local ok, message = claimGroup:InvokeServer()
			hud.toast(message, if ok then Color3.fromRGB(120, 255, 120) else Color3.fromRGB(255, 200, 120))
			if ok then
				Juice.bigText(message, Color3.fromRGB(140, 220, 255), { y = 0.3, hold = 1.2 })
				Juice.confetti(40)
			end
		end)
		task.spawn(function()
			while true do
				local left = (player:GetAttribute("GroupRewardAt") or 0) - os.time()
				groupButton.Text = if left > 0 then "FREE " .. Format.time(left) else "FREE LUNGS!"
				task.wait(1)
			end
		end)
	end
end

return Store
