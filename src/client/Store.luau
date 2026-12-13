-- The Robux SHOP (the SHOP button on the left): game passes on one tab, cash packs and
-- boosts on the other, plus a pulsing offer card and the free group reward button.
-- Items whose ID is still 0 in Config show "SOON" and can't be bought yet.
-- (Gear for in-game cash is sold at the DIVE SHOP stall in the hub: see Shop.luau.)

local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Format = require(Shared:WaitForChild("Format"))
local Formulas = require(Shared:WaitForChild("Formulas"))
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

function Store.init(player: Player, hud, remotes: Folder, storeButton: TextButton, groupButton: TextButton)
	local purchased = remotes:WaitForChild("Purchased") :: RemoteEvent
	local claimGroup = remotes:WaitForChild("ClaimGroupReward") :: RemoteFunction
	local travel = remotes:WaitForChild("Travel") :: RemoteFunction
	local GREY = Color3.fromRGB(110, 110, 120)

	local function ownsPass(name: string): boolean
		return player:GetAttribute("Pass_" .. name) == true
	end
	local function soon()
		hud.toast("Coming soon!", Color3.fromRGB(255, 200, 120))
	end
	local function buyPass(name: string)
		if Config.GamePasses[name] == 0 then
			soon()
			return
		end
		MarketplaceService:PromptGamePassPurchase(player, Config.GamePasses[name])
	end
	local function buyProduct(key: string)
		if Config.Products[key].id == 0 then
			soon()
			return
		end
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
				if Config.GamePasses[name] ~= 0 and not ownsPass(name) then -- only real, buyable offers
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
	-- SHOP panel: two tabs
	------------------------------------------------------------------------
	local panel = UiKit.panel(hud.screen, "SHOP", Vector2.new(640, 560), GREEN)
	local tabs = UiKit.new("Frame", { Size = UDim2.new(1, 0, 0, 46), BackgroundTransparency = 1, ZIndex = 31, Parent = panel.body })
	UiKit.new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), Parent = tabs })
	local listHolder = UiKit.new("Frame", { Position = UDim2.fromOffset(0, 54), Size = UDim2.new(1, 0, 1, -112), BackgroundTransparency = 1, ZIndex = 31, Parent = panel.body })
	local list = UiKit.scroll(listHolder)
	-- gear for cash lives at the stall: a shortcut there
	local gearButton = UiKit.button({
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, 0),
		Size = UDim2.new(1, -12, 0, 48),
		Text = "⚓ Gear for cash: GO TO THE DIVE SHOP",
		BackgroundColor3 = Color3.fromRGB(40, 150, 255),
		ZIndex = 32,
		Parent = panel.body,
	})
	gearButton.Activated:Connect(function()
		panel.toggle()
		local ok, message = travel:InvokeServer("Shop")
		if not ok and message and message ~= "" then
			hud.toast(message, Color3.fromRGB(255, 120, 120))
		end
	end)

	local currentTab = "items"
	local tabButtons = {}
	local function render()
		UiKit.clear(list)
		local rows = {}
		local order = 0
		if currentTab == "items" then
			for _, key in Config.PRODUCT_ORDER do
				local product = Config.Products[key]
				local hidden = (key == "StarterPack" and player:GetAttribute("StarterBought") == true)
					or (key == "SkipRebirth" and (player:GetAttribute("Rebirths") or 0) >= Config.MAX_REBIRTHS)
				if not hidden then
					order += 1
					local info = product.info
					if product.minCash then
						local amount = Formulas.cashPack(product, player:GetAttribute("CashPerSecond") or 0, player:GetAttribute("Rebirths") or 0)
						info = "+" .. Format.cash(amount) .. " right now. " .. info
					end
					local forSale = product.id ~= 0
					local row = UiKit.row(list, order, product.text, info, if forSale then "..." else "SOON", if forSale then GREEN else GREY, product.icon or "💎", Color3.fromRGB(255, 190, 40))
					row.button.Activated:Connect(function()
						buyProduct(key)
					end)
					if forSale then
						table.insert(rows, { button = row.button, id = product.id, infoType = Enum.InfoType.Product })
					end
				end
			end
		else
			for _, name in Config.PASS_ORDER do
				local id = Config.GamePasses[name]
				order += 1
				local owned = ownsPass(name)
				local forSale = id ~= 0
				local text = if owned then "OWNED" elseif forSale then "..." else "SOON"
				local row = UiKit.row(list, order, Config.GamePassText[name], Config.GamePassInfo[name], text, if owned or not forSale then GREY else GREEN, Config.GamePassIcon[name] or "⭐", Color3.fromRGB(170, 90, 255))
				if not owned then
					row.button.Activated:Connect(function()
						buyPass(name)
					end)
					if forSale then
						table.insert(rows, { button = row.button, id = id, infoType = Enum.InfoType.GamePass })
					end
				end
			end
		end
		for key, b in tabButtons do
			b.BackgroundColor3 = if key == currentTab then GREEN else Color3.fromRGB(60, 70, 100)
		end
		task.spawn(function()
			for _, r in rows do
				local text = price(r.id, r.infoType)
				if r.button.Parent then
					r.button.Text = text
				end
			end
		end)
	end
	for _, tab in { { key = "items", title = "💰 CASH & BOOSTS" }, { key = "passes", title = "⭐ PASSES (forever)" } } do
		local b = UiKit.button({ Size = UDim2.new(0.5, -3, 1, 0), Text = tab.title, ZIndex = 32, Parent = tabs })
		UiKit.tabPadding(b)
		tabButtons[tab.key] = b
		b.Activated:Connect(function()
			currentTab = tab.key
			render()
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
